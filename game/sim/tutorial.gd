class_name Tutorial
extends RefCounted

# The first-days guide: one small goal at a time, from starting the first day to selling the first garden salad. It watches
# the land, so whoever does a step does it for everyone, and there's nothing to click through. The host checks the step
# that's showing about once a second, and moves it on with a "tutorial" change, so it saves and syncs like anything else.
#
# state.tutorial is {step, done, skipped, seeded, sold, made_salad, sold_salad}, only on land started with the guide on. Old
# saves have none, and never get one. step counts from 1. done is for good, finished or skipped. seeded is once Dot's seeds
# have been given. sold, made_salad and sold_salad are set by the changes that show them (see Homestead.apply), so they're
# never missed and never undone.

# How often the host looks.
const CHECK_SECONDS := 1.0
# The seeds Dot leaves the first to arrive, so the garden steps don't need a trip to town on day 1.
const SEEDS := {"lettuce_seeds": 4, "tomato_seeds": 4, "radish_seeds": 4}
# Enough for the workbench (10 wood, 2 stone), a hoe (2 and 1) and a watering can (a wood's planks and 1), with one spare.
const WOOD := 14
const STONE := 4
# Game hours a new hand has to work before "Let them work" is done, so it's seen, not skipped past the moment they're hired.
const WORKED := 0.5
const KITCHEN := ["bell", "prep_table", "fridge"]
const CROPS := ["lettuces", "tomatoes", "radishes"]
# Bev's standard delivery: the next morning at this hour.
static var GLASS_COMES := "%d am the next day" % int(Pages.BUSINESSES.glass.standard.hour)
const CROP_NAMES := {"lettuces": "Lettuce", "tomatoes": "Tomato", "radishes": "Radish"}
const SALAD := "garden_salad"
const FINISHED := "That's the start"
const FINISHED_WORDS := "You've got the hang of it. The rest of the place is yours to build."

# Words name keys as {action id}, which whoever shows them fills in with that PC's own keys (see Keys.ACTIONS).
static var STEPS: Array[Dictionary] = [
	{"id": "start", "title": "Start your first day",
		"how": "The highway's quiet until someone starts the day. Press Start day on the morning card."},
	{"id": "gather", "title": "Gather wood and stone",
		"how": "Pick the axe ({hotbar_1}) and hold the mouse on a tree. Pick the pickaxe ({hotbar_2}) for boulders, which give stone. Get %d wood and %d stone." % [WOOD, STONE]},
	{"id": "workbench", "title": "Build a workbench",
		"how": "Press {build_mode} and put down a Workbench, from Making. Your character builds it while build mode's open. Most things are made there."},
	{"id": "plant", "title": "Plant Dot's seeds",
		"how": "Dot left you lettuce, tomato and radish seeds. At the workbench, press {craft} and make a hoe. Click bare ground with it to dig a bed, then click the bed holding seeds."},
	{"id": "water", "title": "Fill a watering can",
		"how": "At the workbench, make planks from wood, then a watering can. Click the rain tank with it to fill it. Seeds are watered the day they go in. After that, water them every day: dry crops die."},
	{"id": "sell", "title": "Make your first sale",
		"how": "Build a road sign beside the highway, so drivers stop, and an honesty box with a crate within 10 tiles of it. Put wood or stone in the crate. Drivers take what they want and pay at the box."},
	{"id": "hire", "title": "Hire a hand",
		"how": "Build a Help Wanted sign, from Shopfront. Someone comes by between 7 am and 6 pm and waits there: click them to talk, and hire them. If it's late, sleep and they'll come tomorrow. Staff cost $%d an hour, paid each night, so keep selling." % Staff.WAGE},
	{"id": "work", "title": "Let them work",
		"how": "New staff do whatever's needed. Click the Help Wanted sign to give them a job and hours, then watch them get to it."},
	{"id": "kitchen", "title": "Set up a kitchen",
		"how": "While the crops grow, build a service bell, then a prep table and a fridge near it, all from Kitchen. A fridge needs a pane of glass: order one from Bev's in your phone's Delivery app ({phone}). It's $%d, and $%d to deliver, all paid from the wallet, and it comes at %d am the next day." % [Pages.BUSINESSES.glass.sells.glass, Pages.BUSINESSES.glass.standard.fee, int(Pages.BUSINESSES.glass.standard.hour)]},
	{"id": "pick", "title": "Pick your crops",
		"how": "When they're ripe, click them to pick them. You need a lettuce, a tomato and a radish."},
	{"id": "salad", "title": "Make a garden salad",
		"how": "Click the prep table, pick Garden salad and follow the steps. It makes %d, and they go in the fridge." % Dishes.RECIPES[SALAD].gives},
	{"id": "serve", "title": "Sell a salad",
		"how": "Click the fridge and take a salad. Stand behind the bell, and when a driver orders one, click the bell to serve it. To sell only salads there, list just Garden salad in Business ({business})."},
]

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


# The step showing, from 1.
static func step_of(state: Dictionary) -> int:
	return clampi(int(state.get("tutorial", {}).get("step", 1)), 1, STEPS.size())


# A save that's been tampered with, or broken, loses its guide rather than showing nonsense. Nothing is added.
static func drop_bad(state: Dictionary) -> void:
	var guide: Variant = state.get("tutorial")
	if state.has("tutorial") and not (guide is Dictionary and guide.get("step", 1) is int and guide.get("done", false) is bool):
		state.erase("tutorial")


# Run on the host, after the day's started. Steps met already, by someone who ran ahead, go by in one go.
func step(seconds: float) -> void:
	var home := _home()
	if not is_on(home.state):
		return
	_until -= seconds
	if _until > 0.0:
		return
	_until = CHECK_SECONDS
	# One change for all of them, so there's one line saying so.
	var passed := []
	var now := step_of(home.state)
	while now + passed.size() <= STEPS.size() and is_met(home.state, now + passed.size()):
		passed.append(now + passed.size())
	if passed.is_empty():
		return
	if passed[-1] >= STEPS.size():
		home.change({"do": "tutorial", "done": true, "passed": passed})
	else:
		home.change({"do": "tutorial", "step": passed[-1] + 1, "passed": passed})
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


# Whether a step's done. Each is checked only while it shows, and once it's passed it stays passed.
static func is_met(state: Dictionary, step: int) -> bool:
	var guide: Dictionary = state.get("tutorial", {})
	var made: bool = guide.get("made_salad", false) or guide.get("sold_salad", false)
	match STEPS[step - 1].id:
		"start":
			return not state.get("awaits_start", false)
		"gather":
			return have(state, "wood") >= WOOD and have(state, "stone") >= STONE or _is_built(state, "workbench")
		"workbench":
			return _is_built(state, "workbench")
		"plant":
			return made or state.soil.values().any(func(soil): return Garden.is_planted(soil)) or CROPS.any(func(item): return have(state, item) > 0)
		"water":
			return made or state.people.values().any(func(person): return person.get("water", 0) > 0) \
				or state.soil.values().any(func(soil): return Garden.is_planted(soil) and (soil.get("watered", -1) > soil.get("from", 0) or Garden.is_ripe(soil, state.day)))
		"sell":
			return guide.get("sold", false) or state.get("takings", {}).get("paid", 0) > 0
		"hire":
			return not state.get("staff", {}).is_empty()
		"work":
			return state.get("staff", {}).values().any(func(one): return one.get("worked", 0.0) >= WORKED)
		"kitchen":
			return KITCHEN.all(func(what): return _is_built(state, what))
		"pick":
			return made or CROPS.all(func(item): return have(state, item) > 0)
		"salad":
			return made or have(state, SALAD) > 0
		"serve":
			return guide.get("sold_salad", false)
	return false


# What's left to do on this step, in a line, or "".
static func progress(state: Dictionary, step: int) -> String:
	match STEPS[step - 1].id:
		"gather":
			return "Wood %d of %d, stone %d of %d" % [mini(have(state, "wood"), WOOD), WOOD, mini(have(state, "stone"), STONE), STONE]
		"sell":
			return _shop_line(state)
		"work":
			if state.get("staff", {}).is_empty():
				return "Nobody works here now. Hire someone again at the Help Wanted sign."
		"kitchen":
			var lines := []
			var still: Array = KITCHEN.filter(func(what): return not _is_built(state, what)).map(func(what): return Things.BUILDS[what].name.to_lower())
			if not still.is_empty():
				lines.append("Still to build: %s" % ", ".join(still))
			if not _is_built(state, "fridge") and have(state, "glass") == 0:
				if _is_coming(state, "glass"):
					lines.append("The glass is on its way: it comes at %s." % GLASS_COMES)
				elif state.money < glass_cost():
					lines.append("Wallet $%d of $%d for the glass. Click the honesty box to put its takings in the wallet." % [state.money, glass_cost()])
				else:
					lines.append("You can afford the glass: order it from Bev's on your phone ({phone}).")
			return "\n".join(lines)
		"pick":
			var lines := [", ".join(CROPS.map(func(item): return "%s %d of 1" % [CROP_NAMES[item], mini(have(state, item), 1)]))]
			for item in CROPS:
				if have(state, item) == 0 and not _is_growing(state, item):
					lines.append("No %s growing. Plant more from Dot's seeds, or order some from Kerr's on your phone ({phone}): bought ones count." % CROP_NAMES[item].to_lower())
			lines.append("Keep picked crops on you or in the fridge: a crate in the shop sells them.")
			return "\n".join(lines)
		"serve":
			if have(state, SALAD) == 0:
				return "Out of salads. Make more at the prep table."
			if state.get("is_closed", false):
				return "We're closed, so nobody stops. Open up in Business ({business})."
			if not Dishes.serving_spots(state).any(func(id): return Tills.menu(state, id).has(SALAD)):
				# A bell outside any shop has no menu at all: that's the first thing to put right.
				for id in Dishes.serving_spots(state):
					var off := Zones.not_in_a_shop(state, state.builds[id])
					if off != "":
						return off
				return "Garden salad isn't on a bell's menu yet. Keep the fridge and prep table within %d tiles of the bell, with room in front of it and behind it, and Garden salad listed in Business ({business})." % int(Staff.LOOKS_WITHIN)
	return ""


# Where the first sale's up to: what's still to build, then whether a crate's in the box's shop with something in it.
static func _shop_line(state: Dictionary) -> String:
	var still := []
	if not _is_built(state, "sign"):
		still.append("road sign")
	if not _is_built(state, Tills.BOX):
		still.append("honesty box")
	if not state.builds.values().any(func(build): return Tills.is_shop_storage(build)):
		still.append("crate")
	if not still.is_empty():
		return "Still to build: %s" % ", ".join(still)
	var boxes: Array = state.builds.keys().filter(func(id): return Tills.is_box(state.builds[id]) and state.builds[id].left <= 0)
	if not boxes.any(func(id): return not Tills.shop_storage(state, Zones.zone_of(state, id)).is_empty()):
		return "Put the crate within %d tiles of the honesty box, so it's in the box's shop." % int(Homestead.SELLS_WITHIN)
	if state.get("is_closed", false):
		return "We're closed, so nobody stops. Open up in Business ({business})."
	if Homestead.on_offer(state).is_empty():
		return "Put wood or stone in the crate by the box."
	return "All set. Drivers stop in the daytime: wait for one."


# Whether a crop of this is in the ground and alive.
static func _is_growing(state: Dictionary, crop: String) -> bool:
	return state.soil.values().any(func(soil): return soil.get("what", "") == crop and not Garden.is_dead(soil))


# Whether an order on its way brings some of this.
static func _is_coming(state: Dictionary, item: String) -> bool:
	return state.orders.values().any(func(order): return order is Dictionary and order.get("goods", {}).has(item))


# A pane of glass and its delivery.
static func glass_cost() -> int:
	return Pages.BUSINESSES.glass.sells.glass + Pages.BUSINESSES.glass.standard.fee


# How the garden's going, from when there's something planted until the crops are picked: [] or a line or two.
static func garden_lines(state: Dictionary, step: int) -> Array:
	var at: String = STEPS[step - 1].id
	if not at in ["water", "sell", "hire", "work", "kitchen", "pick"]:
		return []
	var out := []
	var soonest := -1
	var ripe := false
	var dry := false
	var dead := false
	for cell: Vector2i in state.soil:
		var soil: Dictionary = state.soil[cell]
		dead = dead or Garden.is_dead(soil)
		if Garden.is_ripe(soil, state.day):
			ripe = true
		elif Garden.is_growing(soil, state.day):
			var left := Garden.days_left(soil, state.day)
			soonest = left if soonest == -1 else mini(soonest, left)
			dry = dry or Water.needs_water(state, cell)
	if ripe:
		out.append("Some crops are ripe.")
	elif soonest > 0:
		out.append("Crops ripe in %d %s." % [soonest, "day" if soonest == 1 else "days"])
	if dry:
		out.append("Some crops need water today.")
	if dead:
		out.append("Some crops died. Dig them up and plant again.")
	return out


# How many of something there are: carried by anyone, here or not, in any storage, on the ground, or made and waiting at a
# workbench. Plates in anyone's hands count too.
static func have(state: Dictionary, item: String) -> int:
	var out := 0
	for person: Dictionary in state.people.values():
		out += Bag.count(person.get("bar", []), item) + Bag.count(person.get("pack", []), item)
		out += person.get("plates", []).count(item)
	for build: Dictionary in state.builds.values():
		if build.get("slots") is Array:
			out += Bag.count(build.slots, item)
	for work: Variant in state.get("work", {}).values():
		if work is Dictionary and work.get("ready") is Dictionary:
			out += int(work.ready.get(item, 0))
	return out


static func _is_built(state: Dictionary, what: String) -> bool:
	return state.builds.values().any(func(build): return build.get("what", "") == what and build.get("left", 0) <= 0)
