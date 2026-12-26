class_name Tutorial
extends RefCounted

# The first-days guide: one small goal at a time, from starting the first day to selling the first garden salad and picking the first crop. It watches
# the land, so whoever does a step does it for everyone, and there's nothing to click through. The host checks the step
# that's showing about once a second, and moves it on with a "tutorial" change, so it saves and syncs like anything else.
#
# Each step is a short list of tasks to tick off. A box ticks when its task's really been done, by anyone, and stays ticked while
# its step shows, even if what was gathered is spent.
#
# state.tutorial is {step, ticks, done, skipped, seeded, controls, shack, piles, from, sold, made_salad, sold_salad}, only on land started with
# the guide on. Old saves have none, and never get one. step counts from 1. ticks is the ids of this step's tasks done so far. done is
# for good, finished or skipped. seeded is once Dot's seeds have been given, which they are from the start when they're in the crate by
# the shack. sold, made_salad, sold_salad and picked are set by the
# changes that show them (see Homestead.apply), so they're never missed and never undone. controls is there on land that knows
# about the controls list, which each person does for themselves (CONTROLS): person.knows_controls is once they have. shack is
# whether the land has the old shack to mend (Shack). Without it the two steps about it are never seen. piles is whether step counts the
# one about stockpiles, which older guides didn't have, and early_pile whether it counts it straight after the workbench, not ninth. from is the first id a build
# put up since this step began can have.

# How often the host looks.
const CHECK_SECONDS := 1.0
# The seeds Dot leaves the first to arrive, so the garden steps don't need a trip to town on day 1. With the old shack, they're in the
# crate beside it instead (Shack.LEFT_BEHIND).
const SEEDS := {"lettuce_seeds": 4, "tomato_seeds": 4, "radish_seeds": 4}
static var ALL_SEEDS: int = SEEDS.values().reduce(func(sum, many): return sum + many)
# The first wood's for the workbench and the stockpile, with some spare to put in it. The rest, for mending the old shack, a fire
# and a seat, comes once it has somewhere to go. What's spare covers Ctrl and a click too, which asks for 11 lots
# of planks: making that twice is 6 more than it all takes. The stone's for all of it, as there's so little.
const SPARE_WOOD := 6
static var FIRST_BUILDS: Array = [Things.BUILDS.workbench.cost, Things.BUILDS[Things.BLANK_PILE].cost]
static var LATER: Array = [Things.BUILDS.campfire.cost, Things.BUILDS.stump.cost]
static var WOOD: int = _takes("wood", FIRST_BUILDS) + SPARE_WOOD
static var STONE: int = _takes("stone", FIRST_BUILDS) + _takes("stone", LATER)
static var SHACK_WOOD: int = _wood_for(Shack.planks())
# Game hours a new hand has to work before "Let them work" is done, so it's seen, not skipped past the moment they're hired.
const WORKED := 0.5
const KITCHEN := ["bell", "prep_table", "fridge"]
const CROPS := ["lettuces", "tomatoes", "radishes"]
# Bev's standard delivery: the next morning at this hour.
static var GLASS_COMES := "%d am the next day" % int(Pages.BUSINESSES.glass.standard.hour)
const SALAD := "garden_salad"
const FINISHED := "That's the start"
const FINISHED_WORDS := "You've got the hang of it. The rest of the place is yours to build."

# Words name keys as {action id}, which whoever shows them fills in with that PC's own keys (see Keys.ACTIONS). {tool:axe} is the
# hotbar key for wherever that person keeps their axe, and any other name in brackets is a key as it is, like {Ctrl}.
#
# about is what a step is for, in a sentence or two. Each task is {id, words, of, needs, mark, tip}: of is how many, for one that's
# counted, and item what's counted, if that isn't the id; needs is the tasks before it that must have been done if it has been; mark is what GuideMarks points out in the world or
# on the screen, or nothing for one that's only waiting; and tip is a handy trick to know by then, shown under the list while
# nothing's wrong. optional is for one that's good to know but nothing waits on: the guide points out the one after it as well.
# mine is for one everyone ticks for themselves, on their own PC (GuideCard.watch_placing), so it's optional too.
# Ids are never used twice.
static var STEPS: Array[Dictionary] = [
	{"id": "start", "title": "Start your first day", "about": "Welcome to your patch of highway. When one of you starts the day, it starts for everyone.", "tasks": [
		{"id": "named", "words": "Give your stop a name"},
		{"id": "started", "words": "Press Start day", "needs": ["named"], "mark": {"does": "start_day"}}]},
	{"id": "gather", "title": "Gather wood and stone", "about": "Your tools are in the crate by the shack. Then hold the mouse on a tree or a boulder to hit it.", "tasks": [
		{"id": "tools", "words": "Open the crate by the shack and take everything", "mark": {"does": "take_tools"}},
		{"id": "wood", "words": "Axe {tool:axe} on trees, for wood", "of": WOOD, "mark": {"does": "hit", "wild": ["gum", "wattle", "log"], "with": Things.AXE}},
		{"id": "stone", "words": "Pickaxe {tool:pickaxe} on boulders, for stone", "of": STONE, "mark": {"does": "hit", "wild": ["boulder"], "with": Things.PICKAXE}}]},
	{"id": "workbench", "title": "Build a workbench", "about": "Most things are made at one.", "tasks": [
		{"id": "bench_down", "words": "Press {build_mode} and put down a workbench, from Making", "mark": {"does": "build", "what": "workbench"},
			"tip": "{turn} turns what you're placing. Right click lets go of it."},
		{"id": "bench_built", "words": "Let your character build it", "needs": ["bench_down"], "mark": {"does": "build", "what": "workbench"},
			"tip": "Wrong spot? In build mode, click it, then drag it to move it. {delete_picked} takes it down and gives everything back."}]},
	{"id": "stockpile", "title": "Start a stockpile", "about": "A stockpile holds heaps of one bulky thing, like wood. Building and the workbench use what's in it, so you don't have to carry it all.", "tasks": [
		{"id": "pile", "words": "Build a stockpile by the workbench, from Storage", "mark": {"does": "build", "what": Things.BLANK_PILE}},
		{"id": "pile_for", "words": "Choose what goes in it, when it asks or by clicking it. Wood's a good start", "needs": ["pile"], "mark": {"does": "choose_pile"},
			"tip": "You can change what it's for whenever it's empty."},
		{"id": "piled", "words": "With some on you, hold {use_facing} at it to put it all in", "needs": ["pile_for"], "mark": {"does": "pile_up"},
			"tip": "Drivers can't buy from a stockpile, so what's in it stays yours."}]},
	{"id": "fix_shack", "title": "Fix up the old shack", "about": "Someone left a shack by the water tank. Patch it up and it's yours.", "tasks": [
		{"id": "shack_wood", "words": "Axe more trees, for planks, a fire and a seat", "of": SHACK_WOOD, "mark": {"does": "hit", "wild": ["gum", "wattle", "log"], "with": Things.AXE},
			"tip": "Hold {use_facing} at the stockpile to drop off what you've got. It all counts."},
		{"id": "shack_planks", "words": "Press {craft} at the workbench, queue up planks, then saw them", "of": Shack.planks(), "item": "planks", "needs": ["shack_wood"], "mark": {"does": "make", "item": "planks"},
			"tip": "{Ctrl} + click on + adds 10, {Shift} 100. A wood makes %d planks. Drag the saw as fast or as slow as you like." % Things.RECIPES.planks.gives},
		{"id": "shack_floor", "words": "Press {build_mode}, pick Floor, then hold {Shift} and drag over the hole to fill it all at once", "mark": {"does": "mend", "what": "timber_floor"},
			"tip": "Without {Shift}, it goes down a tile at a time, wherever you drag."},
		{"id": "shack_walls", "words": "Pick Wall, then hold {Shift} and drag along each gap for a straight line of them", "mark": {"does": "mend", "what": "timber_wall"},
			"tip": "{Ctrl} + {Shift} and drag puts walls all the way round a rectangle."},
		{"id": "shack_roof", "words": "Press Roof, click the shack and put one on", "mark": {"does": "roof"}},
		{"id": "shack_joined", "words": "Press Pipes in build mode, then drag from the building to the water tank", "needs": ["shack_roof"], "mark": {"does": "join"},
			"tip": "Rain off the roof goes down the pipe and fills the tank. Pipes are free and go under anything."}]},
	{"id": "make_yours", "title": "Make it yours", "about": "A fire and somewhere to sit. Seats and other comforts can go exactly where you want them, at any angle.", "tasks": [
		{"id": "fire", "words": "Press {build_mode} and build a campfire, from Seats", "mark": {"does": "build", "what": "campfire"}},
		{"id": "off_grid", "words": "Pick a stump seat, then tap {place_freely} so it can go anywhere", "mine": true, "optional": true},
		{"id": "turned", "words": "Hold {turn} and slide the mouse to turn it", "mine": true, "optional": true},
		{"id": "seat", "words": "Put it down just where you want it, by the fire", "needs": ["fire"], "mark": {"does": "seat"},
			"tip": "Tap {place_freely} again to line things back up."}]},
	{"id": "plant", "title": "Plant Dot's seeds", "about": "Dot left you lettuce, tomato and radish seeds. Each takes a bed of its own.", "tasks": [
		{"id": "dug", "words": "Click bare ground with the hoe {tool:hoe} to dig a bed", "mark": {"does": "dig"}},
		{"id": "planted", "words": "Pick some seeds and click a bed. Dig more until every seed's in", "of": ALL_SEEDS, "needs": ["dug"], "mark": {"does": "plant"},
			"tip": "Dug the wrong spot? Click it with the pickaxe {tool:pickaxe} before you plant, and it's grass again."}]},
	{"id": "water", "title": "Water the seeds", "about": "Seeds go in dry. Water them today, and every day after: a dry day sets them back, and too many kill them.", "tasks": [
		{"id": "filled", "words": "Click the water tank with the watering can {tool:watering_can}", "mark": {"does": "fill"}},
		{"id": "watered", "words": "Click the planted beds with the can until they're all dark", "needs": ["filled"], "mark": {"does": "water"},
			"tip": "Hold {Shift} and drag to water a whole row. An empty can fills up at the tank again."}]},
	{"id": "sell", "title": "Make your first sale", "about": "Drivers stop if there's a sign and something to buy. They pay at the box.", "tasks": [
		{"id": "sign", "words": "Build a road sign by the highway", "mark": {"does": "build", "what": "sign"}},
		{"id": "box", "words": "Build an honesty box", "mark": {"does": "build", "what": Tills.BOX}},
		{"id": "box_sells", "words": "Choose what the box sells, when it asks or in Business {business}", "needs": ["box"], "mark": {"does": "choose"}},
		{"id": "kept", "words": "Keep some for yourselves: in Business {business}, press + on what the box sells", "needs": ["box_sells"], "optional": true,
			"tip": "Drivers leave that many for you. If the box sells everything here, add the thing by itself first, then press +."},
		{"id": "crate", "words": "Build a crate near the box", "needs": ["box"], "mark": {"does": "build", "what": "crate"}},
		{"id": "stocked", "words": "With wood or stone in hand, right click the crate", "needs": ["box_sells", "crate"], "mark": {"does": "stock"}},
		{"id": "sold", "words": "Wait for a driver to buy something", "needs": ["sign", "stocked"],
			"tip": "Hold {use_facing} at the crate to put in more of what's there. Keep holding and it does storage nearby too."}]},
	{"id": "hire", "title": "Hire a hand", "about": "Staff work while you do something else. They cost $%d an hour, paid each night. There's room for one to start with, and one more each chapter." % Staff.WAGE, "tasks": [
		{"id": "help_wanted", "words": "Build a Help Wanted sign, from Shopfront", "mark": {"does": "build", "what": "help_wanted"}},
		{"id": "came", "words": "Wait for someone to come by, 7 am to 6 pm", "needs": ["help_wanted"],
			"tip": "With storage open, a click moves a whole stack. Right click moves one."},
		{"id": "hired", "words": "Click them to talk, and hire them", "needs": ["came"], "mark": {"does": "applicant"}}]},
	{"id": "work", "title": "Let them work", "about": "They do whatever's needed. Staff, in Business {business}, has their job and hours.", "tasks": [
		{"id": "working", "words": "See them get started", "mark": {"does": "staff"}},
		{"id": "worked", "words": "Give them half an hour at it", "needs": ["working"],
			"tip": "In your backpack {backpack}, {Shift} + click sends a stack to the hotbar, or back."}]},
	{"id": "kitchen", "title": "Set up a kitchen", "about": "Salads are made at a prep table, kept in a fridge and sold at a bell.", "tasks": [
		{"id": "bell", "words": "Build a service bell, from Kitchen", "mark": {"does": "build", "what": "bell"}},
		{"id": "prep_table", "words": "Build a prep table near the bell", "mark": {"does": "build", "what": "prep_table"},
			"tip": "Choose what the bell sells when it asks, or later in Business {business}."},
		{"id": "glass", "words": "Order glass from Bev's on your phone {phone}", "mark": {"does": "order", "from": "glass", "item": "glass"}},
		{"id": "fridge", "words": "Build a fridge near the bell", "needs": ["glass"], "mark": {"does": "build", "what": "fridge"},
			"tip": "Hold {use_facing} at a pallet to unpack it all."}]},
	{"id": "farmer", "title": "Something to start with", "about": "Your crops need a few days yet. Someone's heard you've got a kitchen, and has some to spare.", "tasks": [
		{"id": "farmer_came", "words": "Wait for a farmer to come by, 7 am to 6 pm"},
		{"id": "farmer_met", "words": "Click them to talk", "needs": ["farmer_came"], "mark": {"does": "farmer"},
			"tip": "Keep what they give you on you, or in the fridge. The shop could sell it from a crate."}]},
	{"id": "salad", "title": "Make a garden salad", "about": "One of each crop makes %d salads. They go in the fridge." % Dishes.RECIPES[SALAD].gives, "tasks": [
		{"id": "begun", "words": "Click the prep table and pick Garden salad", "mark": {"does": "use", "what": "prep_table"}},
		{"id": "made", "words": "Follow the steps to make it", "needs": ["begun"], "mark": {"does": "use", "what": "prep_table"}}]},
	{"id": "serve", "title": "Sell a salad", "about": "Hungry drivers order at the bell. What's sold there is in Business {business}.", "tasks": [
		{"id": "carried", "words": "Click the fridge and take a salad", "mark": {"does": "use", "what": "fridge"}},
		{"id": "ordered", "words": "Stand behind the bell till a driver orders one", "needs": ["carried"], "mark": {"does": "behind_bell"}},
		{"id": "served", "words": "Click the bell to serve it", "needs": ["ordered"], "mark": {"does": "use", "what": "bell"}}]},
	{"id": "pick", "title": "Pick your own crop", "about": "From here on you grow your own. Water them every day, and radishes are ready first.", "tasks": [
		{"id": "picked", "words": "Click a ripe crop to pick it", "mark": {"does": "pick"},
			"tip": "Salad vegies last twice as long in the fridge."}]},
]

# The controls, before the crew's list, once the day's started and there's something to control. Everyone does their own, on
# their own PC (GuideCard ticks them), and nobody waits: the crew's steps go on underneath.
const CONTROLS := {"title": "Find your feet", "about": "A quick go at the controls. Take your time.", "tasks": [
	{"id": "walk", "words": "Walk around with {walk_keys}"},
	{"id": "turn", "words": "Turn the view both ways {turn_left} {turn_right}"},
	{"id": "zoom", "words": "Zoom in and out: {Ctrl} + scroll, or {zoom_in} {zoom_out}"},
	{"id": "hotbar", "words": "Pick a hotbar slot: scroll, or {hotbar_1} to {hotbar_9}"},
	{"id": "backpack", "words": "Open your backpack {backpack}"},
	{"id": "map", "words": "Open the map {map}"}]}

var _land: WeakRef
var _until := 0.0


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


# Whether this land has the guide going: started with it, and not finished or skipped.
static func is_on(state: Dictionary) -> bool:
	var guide: Variant = state.get("tutorial")
	return guide is Dictionary and not guide.get("done", false)


# Which step has this id, from 1. Nothing else names a step by its number, as more can be added.
static func step_at(id: String) -> int:
	return STEPS.find_custom(func(one): return one.id == id) + 1


# The step showing, from 1.
static func step_of(state: Dictionary) -> int:
	return clampi(int(state.get("tutorial", {}).get("step", 1)), 1, STEPS.size())


# A save that's been tampered with, or broken, loses its guide rather than showing nonsense. Nothing is added.
static func drop_bad(state: Dictionary) -> void:
	var guide: Variant = state.get("tutorial")
	if state.has("tutorial") and not (guide is Dictionary and guide.get("step", 1) is int and guide.get("done", false) is bool and guide.get("shack", false) is bool and guide.get("piles", false) is bool and guide.get("early_pile", false) is bool and guide.get("picked", false) is bool):
		state.erase("tutorial")
	elif guide is Dictionary and not (guide.get("ticks", []) is Array and guide.get("ticks", []).all(func(id): return id is String)):
		guide.erase("ticks")
	elif guide is Dictionary and not guide.get("from", 0) is int:
		guide.erase("from")


# Which step the stockpile was, before it came straight after the workbench.
const PILE_WAS_AT := 9


# A guide from before there were lists to tick (0.9.0 and 0.10.0) carries on from its step, with what's been done already
# ticked. Whoever was in it past its second step knows the controls by now. Anyone new to it still gets a go at them.
static func fill_in(state: Dictionary) -> void:
	if not is_on(state):
		return
	var guide: Dictionary = state.tutorial
	# From before the old shack: past the workbench, the same step's further on by the two about the shack. Having shack at all says
	# it's been done, so it's only ever once.
	if not guide.has("shack"):
		guide.shack = false
		if step_of(state) > step_at("workbench"):
			guide.step = mini(guide.step + SHACK_STEPS.size(), STEPS.size())
	# From before the step about stockpiles: past the first sale, the same step's one further on.
	if not guide.has("piles"):
		guide.piles = true
		if step_of(state) >= PILE_WAS_AT:
			guide.step = mini(guide.step + 1, STEPS.size())
	# From when that came after the first sale: the steps before it are one further on. Whoever's still on the shack starts a
	# stockpile first, and whoever was on the stockpile goes on to what came after it.
	if not guide.has("early_pile"):
		guide.early_pile = true
		if step_of(state) > step_at("stockpile") and step_of(state) <= PILE_WAS_AT:
			guide.step = step_of(state) + 1
	# From before the farmer came by, when picking came before the first salad.
	if not guide.has("picked"):
		guide.picked = step_of(state) > step_at("farmer") or CROPS.any(func(item): return have(state, item) > 0)
	if not guide.has("ticks"):
		# Whether there's a farmer still to come isn't known yet (Farmer.fill_in).
		guide.ticks = [] if step_of(state) == step_at("farmer") else ticked(state, step_of(state))
	if not guide.has("controls"):
		guide.controls = true
		if step_of(state) > step_at("gather"):
			for person: Dictionary in state.people.values():
				person.knows_controls = true


# Whether someone has the controls list to do before they see the crew's. The first day has to have started, as nothing moves
# until then.
static func needs_controls(state: Dictionary, name: String) -> bool:
	return is_on(state) and step_of(state) > step_at("start") and not state.people.get(name, {}).get("knows_controls", false)


# Run on the host, after the day's started. New ticks are sent, and a list that's full has its moment before the next one
# comes. Steps met already, by someone who ran ahead, go by in one go.
func step(seconds: float) -> void:
	var home := _home()
	if not is_on(home.state):
		return
	_until -= seconds
	if _until > 0.0:
		return
	_until = CHECK_SECONDS
	var now := step_of(home.state)
	var ticks := ticked(home.state, now)
	if ticks.size() > kept(home.state).size():
		home.change({"do": "tutorial", "ticks": ticks})
		return
	# One change for all of them, so there's one line saying so.
	var next := now
	while next <= STEPS.size() and is_met(home.state, next):
		next += 1
	if next == now:
		return
	# Nothing's said about steps this land never had.
	var passed := range(now, next).filter(func(one): return has_step(home.state, one))
	if next > STEPS.size():
		home.change({"do": "tutorial", "done": true, "passed": passed})
	else:
		home.change({"do": "tutorial", "step": next, "passed": passed})
	# What the next step needs opens at once (Unlocks).
	home.progress.check()


# Anyone can end it, for everyone.
func skip(name: String) -> String:
	var home := _home()
	if is_on(home.state):
		home.change({"do": "tutorial", "done": true, "skipped": true, "by": name})
	return ""


# What Dot leaves the first person to arrive, once: {item: how many}, or {} with no guide or once it's given.
static func gift(state: Dictionary) -> Dictionary:
	if not is_on(state) or state.tutorial.get("seeded", false):
		return {}
	return SEEDS.duplicate()


# The two about the old shack, only for land that has one.
const SHACK_STEPS := ["fix_shack", "make_yours"]
const SHACK_KITCHEN := "Salads are made at a prep table, kept in a fridge and sold at a bell. The old shack's a good place: the bell on its window ledge, the rest inside."


static func has_step(state: Dictionary, step: int) -> bool:
	if STEPS[step - 1].id == "farmer":
		return state.has("farmer")
	return state.get("tutorial", {}).get("shack", false) or not STEPS[step - 1].id in SHACK_STEPS


# What a step's for. The kitchen could go anywhere, but the old shack's ready for one once it's mended.
static func about_of(state: Dictionary, step: int) -> String:
	return SHACK_KITCHEN if STEPS[step - 1].id == "kitchen" and GuideSpots.has_shack_kitchen(state) else STEPS[step - 1].about


# The ids of a step's tasks, in order, without those everyone ticks for themselves.
static func ids_of(step: int) -> Array:
	return STEPS[step - 1].tasks.filter(func(task): return not task.get("mine", false)).map(func(task): return task.id)


# What the host's kept as ticked on the step that's showing.
static func kept(state: Dictionary) -> Array:
	var ticks: Array = state.get("tutorial", {}).get("ticks", [])
	return ids_of(step_of(state)).filter(func(id): return id in ticks)


# Which of a step's tasks are done, in order: what's been kept, what's done now, and whatever either of those needed first. All
# of them once the step's met, so the list and the step never disagree.
static func ticked(state: Dictionary, step: int) -> Array:
	var ids := ids_of(step)
	if is_met(state, step):
		return ids
	var out := kept(state) if step == step_of(state) else []
	var tasks: Array = STEPS[step - 1].tasks
	# From the last back, as a task only ever needs ones before it.
	for i in range(tasks.size() - 1, -1, -1):
		if not tasks[i].id in ids:
			continue
		if not tasks[i].id in out and is_done(state, tasks[i].id):
			out.append(tasks[i].id)
		if tasks[i].id in out:
			for need: String in tasks[i].get("needs", []):
				if not need in out:
					out.append(need)
	return ids.filter(func(id): return id in out)


# The first task still to do on the step that's showing, or {} when they're all done. Never one that's optional, so whoever
# leaves it is still shown the rest.
static func next_task(state: Dictionary) -> Dictionary:
	var step := step_of(state)
	var ticks := ticked(state, step)
	for task: Dictionary in STEPS[step - 1].tasks:
		if not task.id in ticks and not task.get("optional", false):
			return task
	return {}


# Whether what's next is only waiting, with nothing to point out, so the arrow's free for a delivery.
static func is_waiting(state: Dictionary) -> bool:
	var task := next_task(state)
	return not task.is_empty() and not task.has("mark")


# Whether keeping some back is still to be tried, and there's a box selling something to try it on.
static func wants_kept(state: Dictionary) -> bool:
	if STEPS[step_of(state) - 1].id != "sell":
		return false
	var ticks := ticked(state, step_of(state))
	return "box_sells" in ticks and not "kept" in ticks


# How far along a counted task is.
static func count_of(state: Dictionary, task: Dictionary) -> int:
	if task.id == "planted":
		return clampi(maxi(_planted(state), ALL_SEEDS - _seeds_left(state)), 0, ALL_SEEDS) if _planted(state) > 0 else 0
	# So does wood that's been made into planks for it.
	if task.id == "shack_wood":
		return clampi(task.of - maxi(0, _wood_for(Shack.still_takes(state) - have(state, "planks")) - have(state, "wood")), 0, task.of)
	# Planks that have gone into the shack still count.
	var used: int = task.of - Shack.still_takes(state) if task.id == "shack_planks" else 0
	return clampi(have(state, task.get("item", task.id)) + used, 0, task.of)


# Who's got the seeds, when I've none.
static func _seeds_line(state: Dictionary, name: String) -> String:
	var has_some := func(one: String) -> bool: return Things.SEEDS.any(func(item): return Carry.count(state.people[one], item) > 0)
	if not state.people.has(name) or has_some.call(name):
		return ""
	for one: String in state.people:
		if state.people[one].get("here", false) and has_some.call(one):
			return "%s has the seeds." % one
	return ""


static func _planted(state: Dictionary) -> int:
	return state.soil.values().filter(func(soil): return Garden.is_planted(soil)).size()


# How many of the kinds Dot left are still to plant, not counting any on someone who isn't here.
static func _seeds_left(state: Dictionary) -> int:
	var out := 0
	for item: String in SEEDS:
		out += have(state, item)
		for person: Dictionary in state.people.values():
			if not person.get("here", false):
				out -= Carry.count(person, item)
	return out


# Whether a task's done, going by the land as it is now.
static func is_done(state: Dictionary, id: String) -> bool:
	match id:
		"named":
			return state.get("place_name", "") != ""
		"wood":
			return have(state, "wood") >= WOOD
		"stone":
			return have(state, "stone") >= STONE
		"tools":
			return not state.builds.values().any(Shack.has_tools)
		"bench_down":
			return stands(state, "workbench")
		# Or one of their own, closed in with a roof on, and the shack can wait.
		"shack_wood":
			return have(state, "wood") >= _wood_for(Shack.still_takes(state) - have(state, "planks")) or Shack.is_any_roofed(state)
		"shack_planks":
			return have(state, "planks") >= Shack.still_takes(state) or Shack.is_any_roofed(state)
		"shack_floor":
			return Shack.where(state) != null and Shack.floor_gaps(state).is_empty() or Shack.is_any_roofed(state)
		"shack_walls":
			return Shack.where(state) != null and Shack.wall_gaps(state).is_empty() or Shack.is_any_roofed(state)
		"shack_roof":
			return Shack.is_mended(state) or Shack.is_any_roofed(state)
		"shack_joined":
			return is_done(state, "shack_roof") and (Pipes.net(state).roof > 0 or Water.tank_in(state) == 0)
		"fire":
			return _is_built(state, "campfire")
		"seat":
			return not seats(state).is_empty() and seats(state).any(func(build): return build.has("at"))
		"dug":
			return not state.soil.is_empty()
		"planted":
			# As many as Dot left, or all there are, if some were lost or sold.
			return _planted(state) >= ALL_SEEDS or _planted(state) > 0 and _seeds_left(state) == 0
		"filled":
			return state.people.values().any(func(person): return person.get("water", 0) > 0) \
				or state.soil.values().any(func(soil): return Garden.is_planted(soil) and soil.get("watered", Garden.NEVER) > soil.get("from", 0))
		"watered":
			return "filled" in kept(state) and has_crops(state) and not is_thirsty(state)
		"sign", "help_wanted", "bell", "prep_table", "fridge":
			return _is_built(state, id)
		"box":
			return _is_built(state, Tills.BOX)
		"crate":
			return is_crate_by_box(state)
		"box_sells":
			return state.builds.keys().any(func(id): return Tills.is_box(state.builds[id]) and state.builds[id].left <= 0 and lists_something(state, id))
		"kept":
			return state.get("keeps", {}).values().any(func(many): return many > 0) and is_done(state, "box_sells")
		"stocked":
			return not Homestead.on_offer(state).is_empty()
		"pile":
			return _is_built(state, Things.BLANK_PILE)
		"pile_for":
			return not piled_goods(state).is_empty()
		"piled":
			return state.builds.values().any(func(build): return Things.is_stockpile(build.what) and not Bag.is_empty(build.slots))
		"came":
			return not state.get("applicant", {}).is_empty()
		"working":
			return state.get("staff", {}).values().any(func(one): return one.get("worked", 0.0) > 0.0)
		"glass":
			return have(state, "glass") > 0 or is_coming(state, "glass")
		"farmer_came":
			return Farmer.waiting_id(state) != 0
		"picked":
			return state.get("tutorial", {}).get("picked", false)
		"begun":
			return state.get("prepping", {}).values().any(func(job): return job.get("dish", "") == SALAD)
		"carried":
			return state.people.values().any(func(person): return SALAD in Plates.dishes(person))
		"ordered":
			return state.builds.values().any(func(build): return build.get("ticket") is Dictionary and build.ticket.get("dish", "") == SALAD)
	# The rest are what meets their step (is_met): by then the whole list's ticked.
	return false


# Whether anything's been chosen for a till to sell.
static func lists_something(state: Dictionary, id: int) -> bool:
	var list := Tills.list_of(state, id)
	return Zones.zone_of(state, id) != 0 and (list.get("everything", false) or not list.get("items", []).is_empty())


# Whether a crate, or anything else that sells, is in an honesty box's shop.
static func is_crate_by_box(state: Dictionary) -> bool:
	return state.builds.keys().any(func(id):
		return Tills.is_box(state.builds[id]) and state.builds[id].left <= 0 and not Tills.shop_storage(state, Zones.zone_of(state, id)).is_empty())


# Whether a step's done: what passes it. Each is checked only while it shows, and once it's passed it stays passed. A list
# that's all ticked passes too, however long ago each of them was.
static func is_met(state: Dictionary, step: int) -> bool:
	var guide: Dictionary = state.get("tutorial", {})
	if step == step_of(state) and kept(state).size() == ids_of(step).size():
		return true
	if not has_step(state, step):
		return true
	var made: bool = guide.get("made_salad", false) or guide.get("sold_salad", false)
	match STEPS[step - 1].id:
		"start":
			return not state.get("awaits_start", false)
		"gather":
			# What's been ticked off stays done, whatever's been used since.
			return have(state, "wood") >= WOOD and have(state, "stone") >= STONE or _is_built(state, "workbench") \
				or "wood" in kept(state) and "stone" in kept(state)
		"workbench":
			return _is_built(state, "workbench")
		"fix_shack":
			return is_done(state, "shack_joined")
		"make_yours":
			# Several steps can go by at once, and this one's never met before it's shown.
			return step == step_of(state) and is_done(state, "fire") and is_done(state, "seat")
		"plant":
			return is_done(state, "planted") or is_done(state, "picked")
		"water":
			return is_done(state, "picked") or is_done(state, "watered") or state.soil.values().any(func(soil): return Garden.is_ripe(soil, state.day))
		"sell":
			return guide.get("sold", false) or state.get("takings", {}).get("paid", 0) > 0
		"stockpile":
			return is_done(state, "piled")
		"hire":
			return not state.get("staff", {}).is_empty()
		"work":
			return state.get("staff", {}).values().any(func(one): return one.get("worked", 0.0) >= WORKED)
		"kitchen":
			return KITCHEN.all(func(what): return _is_built(state, what))
		"farmer":
			# Whoever's made a salad already doesn't have to wait for them. They still come.
			return Farmer.has_been(state) or made
		"pick":
			return is_done(state, "picked")
		"salad":
			return made or have(state, SALAD) > 0
		"serve":
			return guide.get("sold_salad", false)
	return false


# What's in the way of the next task for whoever's called name, in a line, or "" when nothing is. Never what the boxes say
# already.
static func help_line(state: Dictionary, name: String) -> String:
	var task := next_task(state)
	if task.is_empty():
		return ""
	var line := _task_line(state, task, name)
	return line if line != "" else _garden_line(state, STEPS[step_of(state) - 1].id)


# The stump seats put up since the step that's showing began.
static func seats(state: Dictionary) -> Array:
	var from: int = state.get("tutorial", {}).get("from", 0)
	return state.builds.keys().filter(func(id): return id >= from and state.builds[id].what == "stump" and state.builds[id].left <= 0).map(func(id): return state.builds[id])


# Whether someone has all the first tools, as everyone does who came with their own.
static func has_tools(state: Dictionary, name: String) -> bool:
	return Things.TOOLS.all(func(kind): return Carry.has_tool(state.people.get(name, {"bar": []}), kind))


static func _task_line(state: Dictionary, task: Dictionary, name: String) -> String:
	# One's down, but lined up with the grid like everything else.
	if task.id == "seat" and not seats(state).is_empty():
		return SQUARE_ON
	if task.id == "tools" and has_tools(state, name):
		return NOT_YOURS
	var mark: Dictionary = task.get("mark", {})
	match mark.get("does", ""):
		"build":
			return _build_line(state, mark.what, name)
		"mend", "roof":
			return _shack_line(state, task.id, name)
		"join":
			# It can come off again before there's a pipe to it.
			return "" if is_done(state, "shack_roof") else ROOF_FIRST
		"make":
			if is_being_made(state, mark.item):
				return _waiting_line(state, mark.item)
			var short := lacks(state, Things.RECIPES[mark.item].takes)
			# A counted one says what it takes to make all of them, so it's one trip.
			if not short.is_empty() and task.has("of"):
				var times := ceili(float(task.of - count_of(state, task)) / Things.RECIPES[mark.item].gives)
				for item: String in short:
					short[item] += Things.RECIPES[mark.item].takes[item] * (times - 1)
			return _reach_line(state, Things.RECIPES[mark.item].takes, name) if short.is_empty() else "You need %s." % _some(short)
		"hit":
			return _hand_line(state, [mark.with], name)
		"water" when not has_crops(state):
			# Dug up again, or dead.
			var line := _hand_line(state, Things.SEEDS, name)
			return line if line != "" else "Nothing's growing. Plant some seeds first."
		"dig", "fill", "water":
			return _hand_line(state, HAND_FOR[mark.does], name)
		"plant":
			if has_empty_bed(state):
				var in_hand := _hand_line(state, Things.SEEDS, name)
				return in_hand if in_hand != "" else _seeds_line(state, name)
			var line := _hand_line(state, [Things.HOE], name)
			return line if line != "" else "The soil's gone rough. Hoe it again." if has_rough_bed(state) else "Dig another bed."
	match task.id:
		"stocked", "sold":
			if state.get("is_closed", false):
				return CLOSED
			if task.id == "sold" and not _is_built(state, "sign"):
				return "There's no road sign now, so nobody stops."
			if Homestead.on_offer(state).is_empty():
				if _is_kept_back(state):
					return "You're keeping all of that back. Put in more, or keep less in Business {business}."
				if _is_stocked(state):
					return "The box isn't set to sell what's in the crate. Change that in Business {business}."
				if task.id == "sold":
					return "The crate's empty. Put more in."
			if task.id == "sold" and _is_dark(state):
				return QUIET
			if task.id == "stocked":
				return _hand_line(state, STOCK, name)
		"pile_for", "piled":
			var goods := piled_goods(state)
			if not has_pile(state):
				return "There's no stockpile now. Build another."
			if not _is_built(state, Things.BLANK_PILE):
				return ""
			if task.id == "piled" and goods.is_empty():
				return "It's not for anything yet. Click it and choose."
			if task.id == "piled" and not is_carried(state, goods):
				return "You need some %s to put in it. Or click it to change what it's for." % _word(goods[0])
		"came":
			if not _is_built(state, "help_wanted"):
				return "There's no Help Wanted sign now. Build another."
			if state.hour < Staff.APPLIES_FROM.x:
				return "It's early. Someone will come after %d am." % int(Staff.APPLIES_FROM.x)
			if state.hour >= Staff.APPLIES_FROM.y:
				return "It's late. Sleep, and someone will come tomorrow."
		"hired":
			if state.get("applicant", {}).is_empty():
				return "They've gone. Someone else will come by."
		"working", "worked":
			if state.get("staff", {}).is_empty():
				return "Nobody works here now. Hire someone at the Help Wanted sign."
		"glass":
			if state.money < glass_cost():
				return "Glass costs $%d, delivered. Click the honesty box to bank its money." % glass_cost()
		"farmer_came", "farmer_met":
			if Farmer.waiting_id(state) != 0:
				return ""
			if not _is_built(state, "fridge"):
				return "They won't come till you've got a fridge."
			if state.hour < Staff.APPLIES_FROM.x:
				return "It's early. They'll come after %d am." % int(Staff.APPLIES_FROM.x)
			if state.hour >= Staff.APPLIES_FROM.y:
				return "It's late. Sleep, and they'll come tomorrow."
			if task.id == "farmer_met":
				return Farmer.GONE
		"picked":
			return _crop_line(state)
		"begun", "made":
			for item in CROPS:
				if have(state, item) == 0:
					return "You're out of %s. Pick or order more." % Things.ITEMS[item].name.to_lower()
			for what in ["prep_table", "fridge"]:
				if not _is_built(state, what):
					return "You need a %s first." % Things.BUILDS[what].name.to_lower()
		"carried", "ordered", "served":
			var line := _bell_line(state)
			# Whoever ordered can give up and go before anyone gets to the bell.
			return "Wait for the next driver." if line == "" and task.id == "served" and not is_done(state, "ordered") else line
	return ""


# Whether there's anything at all in an honesty box's shop, for sale or not.
static func _is_stocked(state: Dictionary) -> bool:
	return state.builds.keys().any(func(id):
		return Tills.is_box(state.builds[id]) and Tills.shop_storage(state, Zones.zone_of(state, id)).any(func(store): return not Bag.is_empty(state.builds[store].slots)))


# Whether there's something in a box's shop that it sells, but no more than what's kept back.
static func _is_kept_back(state: Dictionary) -> bool:
	return state.builds.keys().any(func(id):
		return Tills.is_box(state.builds[id]) and state.builds[id].left <= 0 and Tills.sells(state, id).any(func(item):
			var held := Tills.stock_in(state, Zones.zone_of(state, id), item)
			return held > 0 and held <= state.get("keeps", {}).get(item, 0)))


const NOT_YOURS := "You've got your own. Those are for whoever was here first."
const SQUARE_ON := "That one's lined up with the grid. Click it in build mode and drag it, and tap {place_freely} or hold {turn} while you do."
const SHACK_GONE := "The shack's not here to mend now. Any building will do, closed in with a roof on."
const ROOF_FIRST := "It needs a roof on first."
const LEFT_A_GAP := "There's a gap in the shack. Close it in first, floor and walls."
const IN_THE_GAP := "Something's in the way there. Move it or clear it first."


# What mending the old shack is waiting on.
static func _shack_line(state: Dictionary, task: String, name: String) -> String:
	if Shack.where(state) == null:
		return SHACK_GONE
	var gaps := shack_gaps(state, task)
	if Shack.blocked(state, gaps) != null:
		return IN_THE_GAP
	if task == "shack_roof" and not gaps.is_empty():
		return LEFT_A_GAP
	var cost := shack_cost(state, task)
	var short := lacks(state, cost)
	if not short.is_empty():
		return _planks_line(state, short)
	# A floor or wall's paid for a piece at a time, by whoever builds it. The roof's all paid for by one person.
	return _reach_line(state, cost if task == "shack_roof" else {"planks": Shack.floor_planks() if task == "shack_floor" else Shack.wall_planks()}, name)


# What's still open for one of the shack's tasks. There's no roof till all of it's closed in.
static func shack_gaps(state: Dictionary, task: String) -> Array[Vector2i]:
	match task:
		"shack_floor":
			return Shack.floor_gaps(state)
		"shack_walls":
			return Shack.wall_gaps(state)
	return Shack.floor_gaps(state) + Shack.wall_gaps(state)


# What's still to pay for one of them.
static func shack_cost(state: Dictionary, task: String) -> Dictionary:
	match task:
		"shack_floor":
			return {"planks": Shack.floor_gaps(state).size() * Shack.floor_planks()}
		"shack_walls":
			return {"planks": Shack.wall_gaps(state).size() * Shack.wall_planks()}
	return {"planks": Shack.roof_planks(state)}


const SHORT_OF_PLANKS := "You need %s. Make planks at the workbench {craft}."
const PLANKS_COMING := "You need %s. Planks are being made now."
const NOBODY_ON_IT := "It's queued up. Click the %s to work at it."
const CLOSED := "We're closed, so nobody buys. Click CLOSED in Business {business}."
const QUIET := "Not many drive at night. Sleep, and they'll come in the morning."


# What a build's waiting on, if it's something it takes.
static func _build_line(state: Dictionary, what: String, name: String) -> String:
	# Half built, it's been paid for.
	if state.builds.values().any(func(build): return is_a(build.what, what) and build.get("left", 0) > 0):
		return ""
	if what == "crate" and state.builds.values().any(func(build): return build.what == "crate" and not build.get("is_gift", false)):
		return "That crate's too far off. It goes within %d tiles of the box." % int(Homestead.SELLS_WITHIN)
	var short := lacks(state, Things.BUILDS[what].cost)
	if short.is_empty():
		return _reach_line(state, Things.BUILDS[what].cost, name)
	if short.keys() == ["glass"]:
		return "The glass comes at %s." % GLASS_COMES if is_coming(state, "glass") else "You need a pane of glass. Order it from Bev's {phone}."
	short.erase("glass")
	return _planks_line(state, short) if short.has("planks") else "You need %s." % _some(short)


# What to do about being short of planks and maybe more: make some, or get on with what's queued.
static func _planks_line(state: Dictionary, short: Dictionary) -> String:
	if queued_at(state, "planks") == 0:
		return SHORT_OF_PLANKS % _some(short)
	var waiting := _waiting_line(state, "planks")
	return waiting if waiting != "" else PLANKS_COMING % _some(short)


# What there isn't enough of, anywhere at the stop: {item: how many more}.
static func lacks(state: Dictionary, cost: Dictionary) -> Dictionary:
	var out := {}
	for item: String in cost:
		var short: int = cost[item] - have(state, item)
		if short > 0:
			out[item] = short
	return out


static func _some(goods: Dictionary, between := "more ") -> String:
	return Things.names(goods.keys().map(func(item): return Things.some(item, goods[item], between)))


# What one person can't get enough of, though the stop has it, as one person pays for a build or a job: {item: how many it
# takes}. What's in storage they can go and get, but not what's in someone else's pockets, or not taken from a workbench yet.
static func out_of_reach(state: Dictionary, cost: Dictionary, name: String) -> Dictionary:
	var out := {}
	if not state.people.has(name):
		return out
	for item: String in cost:
		var many := Carry.count(state.people[name], item)
		for build: Dictionary in state.builds.values():
			if build.get("slots") is Array:
				many += Bag.count(build.slots, item)
		if many < cost[item]:
			out[item] = cost[item]
	return out


# The workbench where some of this is made and waiting to be taken, or 0.
static func waits_at(state: Dictionary, item: String) -> int:
	for id: Variant in state.get("work", {}):
		if id is int and state.builds.has(id) and state.work[id].get("ready", {}).get(item, 0) > 0:
			return id
	return 0


# Somebody else here who's carrying all of a cost, or "".
static func who_has(state: Dictionary, cost: Dictionary, name: String) -> String:
	for other: String in state.people:
		if other != name and state.people[other].get("here", false) and cost.keys().all(func(item): return Carry.count(state.people[other], item) >= cost[item]):
			return other
	return ""


# There's enough at the stop, but not where this person can use it.
static func _reach_line(state: Dictionary, cost: Dictionary, name: String) -> String:
	var short := out_of_reach(state, cost, name)
	if short.is_empty():
		return ""
	for item: String in short:
		if waits_at(state, item) != 0:
			return _take_first(state, item)
	var other := who_has(state, cost, name)
	if other != "":
		return "%s has enough for it." % other
	var is_alone: bool = not state.people.keys().any(func(one): return one != name and state.people[one].get("here", false))
	return ("You need %s." if is_alone else "Put it together: one of you needs %s.") % _some(short, "")


const TAKE_FIRST := "Take your %s first, at the %s {craft}."
# What has to be in hand to dig, to fill a can and to water, and what the first crate's stocked with.
const HAND_FOR := {"dig": [Things.HOE], "fill": Things.CANS, "water": Things.CANS}
const STOCK := ["wood", "stone"]


static func _take_first(state: Dictionary, item: String) -> String:
	return TAKE_FIRST % [_word(item), Things.BUILDS[state.builds[waits_at(state, item)].what].name.to_lower()]


static func _word(item: String) -> String:
	return Things.ITEMS[item].name.to_lower()


# Whether anything's growing that isn't dead.
static func has_crops(state: Dictionary) -> bool:
	return state.soil.values().any(func(soil): return Garden.is_growing(soil, state.day))


# Whether any crop wants water today.
static func is_thirsty(state: Dictionary) -> bool:
	return state.soil.keys().any(func(cell): return Water.needs_water(state, cell))


# Whether there's a bed that's ready for seeds.
static func has_empty_bed(state: Dictionary) -> bool:
	return state.soil.values().any(func(soil): return Garden.can_plant(soil))


# Whether there's one that only needs the hoe again.
static func has_rough_bed(state: Dictionary) -> bool:
	return state.soil.keys().any(func(cell): return Farming.is_too_rough(state, cell))


# Whether anyone here has any of these on them.
static func is_carried(state: Dictionary, items: Array) -> bool:
	return state.people.values().any(func(person): return person.get("here", false) and items.any(func(item): return Carry.count(person, item) > 0))


# What's in the way of having one of these in hand: it's in my backpack, or nobody here has one any more.
static func _hand_line(state: Dictionary, items: Array, name: String) -> String:
	var me: Dictionary = state.people.get(name, {})
	if items.any(func(item): return Bag.count(me.get("bar", []), item) > 0):
		return ""
	if items.any(func(item): return Bag.count(me.get("pack", []), item) > 0):
		return "It's in your backpack {backpack}. {Shift} + click sends it to the hotbar."
	# There's always more wood and stone, and the guide points out where.
	if items == STOCK or is_carried(state, items):
		return ""
	for item: String in items:
		if waits_at(state, item) != 0:
			return _take_first(state, item)
	var is_seeds: bool = items == Things.SEEDS
	if state.builds.values().any(func(build): return build.get("slots") is Array and items.any(func(item): return Bag.count(build.slots, item) > 0)):
		return "Nobody has %s on them. Look in storage." % ("any seeds" if is_seeds else _a(items[0]))
	if is_seeds:
		if items.any(func(item): return is_coming(state, item)):
			return "The seeds are on their way."
		var dots: Dictionary = Pages.BUSINESSES.seeds
		var least: int = items.map(func(item): return dots.sells.get(item, 1 << 20)).min() + dots.standard.fee
		if state.money < least:
			return "Seeds cost $%d from Dot's, delivered. Sell some wood first: a road sign, an honesty box and a crate." % least
		return "Nobody here has any seeds. Order some from Dot's {phone}."
	if not Things.RECIPES.has(items[0]):
		return ""
	if is_being_made(state, items[0]):
		return _waiting_line(state, items[0])
	var at := Things.made_at(items[0])
	if not _is_built(state, at):
		return "Nobody here has %s now. It takes %s to make one." % [_a(items[0]), _an(Things.BUILDS[at].name)]
	var short := lacks(state, Things.RECIPES[items[0]].takes)
	if not short.is_empty():
		return "Nobody here has %s now. To make one you need %s." % [_a(items[0]), _some(short)]
	return "Nobody here has %s now. Make one at the %s {craft}." % [_a(items[0]), Things.BUILDS[at].name.to_lower()]


static func _a(item: String) -> String:
	return _an(_word(item))


static func _an(name: String) -> String:
	var word := name.to_lower()
	return ("an " if word[0] in "aeiou" else "a ") + word


static func is_being_made(state: Dictionary, item: String) -> bool:
	return state.get("work", {}).values().any(func(work): return work is Dictionary and work.get("jobs", []).any(func(job): return job.item == item))


# The bench where some of this is queued and could be got on with, or 0.
static func queued_at(state: Dictionary, item: String) -> int:
	for id: Variant in state.get("work", {}):
		if id is int and state.builds.has(id) and Making.has_work(state, id) and state.work[id].jobs.any(func(job): return job.item == item):
			return id
	return 0


# When it's queued at a bench with nobody working at it, what to do about it, or "".
static func _waiting_line(state: Dictionary, item: String) -> String:
	var bench := queued_at(state, item)
	return "" if bench == 0 or Benches.is_worked(state, bench) else NOBODY_ON_IT % Things.BUILDS[state.builds[bench].what].name.to_lower()


static func _is_dark(state: Dictionary) -> bool:
	return state.hour >= Day.CAN_SLEEP_FROM or state.hour < 5.0


static func _bell_line(state: Dictionary) -> String:
	if have(state, SALAD) == 0:
		return "Out of salads. Make more at the prep table."
	if state.get("is_closed", false):
		return CLOSED
	var bells := Dishes.serving_spots(state)
	if bells.is_empty():
		return "You need a bell to sell them at. It's in Kitchen."
	if not bells.any(func(id): return Tills.menu(state, id).has(SALAD)):
		# A bell outside any shop has no menu at all: that's the first thing to put right.
		for id in bells:
			var off := Zones.not_in_a_shop(state, state.builds[id])
			if off == "":
				off = Dishes.why_counter_closed(state, id)
			if off != "":
				return "The bell: %s." % off.trim_suffix(".")
		return "The bell isn't set to sell salads. Choose what it sells in Business {business}."
	return QUIET if _is_dark(state) else ""


static func _crop_line(state: Dictionary) -> String:
	if not ripe_wanted(state).is_empty():
		return ""
	if not has_crops(state):
		return "Nothing's growing. Plant some more seeds."
	var soonest := -1
	for soil: Dictionary in state.soil.values():
		if Garden.is_planted(soil) and not Garden.is_dead(soil):
			var left := Garden.days_left(soil, state.day)
			soonest = left if soonest == -1 else mini(soonest, left)
	if soonest <= 0:
		return ""
	var line := _garden_line(state, "pick")
	return line if line != "" else "Ripe in %d %s." % [soonest, "day" if soonest == 1 else "days"]


# The crops with a ripe one now.
static func ripe_wanted(state: Dictionary) -> Array:
	return Things.PRODUCE.filter(func(crop): return state.soil.values().any(func(soil): return soil.get("what", "") == crop and Garden.is_ripe(soil, state.day)))


# Whether an order on its way brings some of this.
static func is_coming(state: Dictionary, item: String) -> bool:
	return state.orders.values().any(func(order): return order is Dictionary and order.get("goods", {}).has(item))


# A pane of glass and its delivery.
static func glass_cost() -> int:
	return Pages.BUSINESSES.glass.sells.glass + Pages.BUSINESSES.glass.standard.fee


# What's wrong in the garden, from when there's something planted until the crops are picked, or "".
static func _garden_line(state: Dictionary, at: String) -> String:
	if not at in ["water", "sell", "hire", "work", "kitchen", "farmer", "salad", "serve", "pick"]:
		return ""
	var dead := false
	for cell: Vector2i in state.soil:
		dead = dead or Garden.is_dead(state.soil[cell])
		# While the guide's own list says to water them, that's enough.
		if at != "water" and Water.needs_water(state, cell):
			return "Some crops need water today."
	return "Some crops died. Dig them up and plant again." if dead else ""


# How much of this all of these take, with planks made from wood.
static func _takes(item: String, costs: Array) -> int:
	var out := 0
	for cost: Dictionary in costs:
		out += cost.get(item, 0) + _for_planks(cost.get("planks", 0), item)
	return out


static func _for_planks(many: int, item: String) -> int:
	return ceili(maxf(many, 0.0) / Things.RECIPES.planks.gives) * Things.RECIPES.planks.takes.get(item, 0)


# The wood for this many planks to mend the shack, and for what's made after it.
static func _wood_for(planks: int) -> int:
	return _for_planks(planks, "wood") + _takes("wood", LATER)


# How many of something there are: carried by anyone, here or not, in any storage, on the ground, or made and waiting at a
# workbench. Plates in anyone's hands count too.
static func have(state: Dictionary, item: String) -> int:
	var out := 0
	for person: Dictionary in state.people.values():
		out += Bag.count(person.get("bar", []), item) + Bag.count(person.get("pack", []), item)
		out += Plates.dishes(person).count(item)
	for build: Dictionary in state.builds.values():
		if build.get("slots") is Array:
			out += Bag.count(build.slots, item)
	for work: Variant in state.get("work", {}).values():
		if work is Dictionary and work.get("ready") is Dictionary:
			out += int(work.ready.get(item, 0))
	return out


static func has_bench(state: Dictionary) -> bool:
	return _is_built(state, "workbench")


static func _is_built(state: Dictionary, what: String) -> bool:
	return state.builds.values().any(func(build): return is_a(build.get("what", ""), what) and build.get("left", 0) <= 0)


# Whether a build's one of these. The one stockpile there is to build turns into another kind once someone chooses what goes in it.
static func is_a(built: String, what: String) -> bool:
	return built == what or what == Things.BLANK_PILE and Things.BUILDS.has(built) and Things.is_stockpile(built)


# Whether there's a stockpile of any kind, built, half built or planned.
static func has_pile(state: Dictionary) -> bool:
	return (state.builds.values() + state.get("wanted", {}).values()).any(func(one): return is_a(one.get("what", ""), Things.BLANK_PILE))


# What the finished stockpiles are for, in the order they went up.
static func piled_goods(state: Dictionary) -> Array:
	return state.builds.values().filter(func(build): return Things.BUILDS.has(build.what) and build.get("left", 0) <= 0 and Things.piled_in(build.what) != "") \
		.map(func(build): return Things.piled_in(build.what))


# Built, half built or planned.
static func stands(state: Dictionary, what: String) -> bool:
	return (state.builds.values() + state.get("wanted", {}).values()).any(func(one): return one.get("what", "") == what)
