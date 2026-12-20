class_name Making
extends RefCounted

# Crafting. What it takes goes in when it's asked for, and it's made one lot at a time while everyone does something else: by
# hand wherever they are, or at a workbench that carries on alone. The host's only, apart from what's static.
#
# state.work is {who: {jobs: [{item, many, by}], ready: {item: many}, left}}. who is a person's name, for what they make by hand,
# or a workbench's number. left is how many seconds the one being made now still takes. ready is what's made but has nowhere to go.
# A hand mill or an oven is a workbench for its own recipes only (Things.made_at). An oven keeps what it's made in (keeps_in),
# one tray at a time, and burns_in counts down the seconds until a tray left in burns, sent with the tray so every PC can show
# it. The night bakes one tray, and its time starts at dawn. What a recipe marks home comes out marked as made here.

const MOST_AT_ONCE := 1000
# How many lots can be waiting, so neither is a place to hide goods.
const BENCH_HOLDS := 100
const HANDS_HOLD := 20
# A bench starts nothing new with this many waiting to be taken away, except overnight. Hands stop with any.
const BENCH_PILES_UP := 40
# How many different jobs can be in a queue.
const BENCH_JOBS := 6
const HAND_JOBS := 3
const LOOKS_FOR_ROOM_EVERY := 0.5
# Three game hours, so whoever put the bread in has time to come back for it, and a warning before it goes.
const BURNS_AFTER := 180.0
const SMELLS_DONE_BEFORE := 20.0

const ENOUGH := "That's plenty to be going on with."
const FULL_QUEUE := "The queue's full."
const MADE_AT_BENCH := "That takes a workbench."

var _land: WeakRef
var _until_look := 0.0


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


# What anyone can ask about it.

static func is_by_hand(item: String) -> bool:
	return Things.RECIPES[item].get("by_hand", false)


# How many of this are on the way.
static func coming(state: Dictionary, who: Variant, item: String) -> int:
	return state.work.get(who, {}).get("jobs", []).reduce(func(sum, job): return sum + (job.many * Things.RECIPES[item].gives if job.item == item else 0), 0)


# Whether it's getting on with it, and not waiting for room or for whoever's making it to come back.
static func is_going(state: Dictionary, who: Variant) -> bool:
	var work: Dictionary = state.work.get(who, {})
	if work.is_empty() or work.jobs.is_empty() or who is String and not state.people[who].here:
		return false
	return not _is_full(who, work, keeps_in(state, who))


static func _is_full(who: Variant, work: Dictionary, is_kept_in := false) -> bool:
	return total(work.ready) >= (1 if who is String or is_kept_in else BENCH_PILES_UP)


# An oven, which keeps what it's made until it's taken out.
static func keeps_in(state: Dictionary, who: Variant) -> bool:
	return who is int and state.builds.has(who) and Things.BUILDS[state.builds[who].what].get("keeps_in", false)


# How far along the one being made now is, from 0 to 1.
static func share(work: Dictionary) -> float:
	return 0.0 if work.jobs.is_empty() else clampf(1.0 - work.left / Things.RECIPES[work.jobs[0].item].seconds, 0.0, 1.0)


static func total(goods: Dictionary) -> int:
	return goods.values().reduce(func(sum, many): return sum + many, 0)


# On everyone else's PC, so what they see keeps moving between the host's messages.
static func run_down(state: Dictionary, seconds: float) -> void:
	for who in state.work:
		if is_going(state, who):
			state.work[who].left = maxf(state.work[who].left - seconds, 0.0)


# Whatever in a save can't be made any more is dropped, so it's never a reason not to open it.
static func drop_bad_work(state: Dictionary) -> void:
	if not state.work is Dictionary:
		state.work = {}
	for who in state.work.keys():
		var one: Variant = state.work[who]
		var is_theirs: bool = who is String and state.people.has(who) or who is int and state.builds.has(who)
		if not is_theirs or not one is Dictionary or not one.get("jobs") is Array or not one.get("ready") is Dictionary or not one.get("left") is float:
			state.work.erase(who)
			continue
		if one.has("burns_in") and not one.burns_in is float:
			one.erase("burns_in")
		var first: Variant = null if one.jobs.is_empty() else one.jobs[0]
		one.jobs = one.jobs.filter(_is_a_job)
		for item in one.ready.keys():
			if not Things.ITEMS.has(item) or not one.ready[item] is int or one.ready[item] < 1:
				one.ready.erase(item)
		if one.jobs.is_empty() and one.ready.is_empty():
			state.work.erase(who)
		elif one.jobs.is_empty() or not is_same(one.jobs[0], first):
			one.left = _first_takes(one)


static func _is_a_job(job: Variant) -> bool:
	return job is Dictionary and Things.RECIPES.has(job.get("item")) and job.get("many") is int and job.many > 0 and job.get("by") is String


# What people ask for. id is the workbench's, or 0 for by hand. Each gives "" if it's done, or why not.

# This many times over, or as many as there's goods for.
func make(name: String, id: int, item: String, many: int) -> String:
	var state := _home().state
	if not Things.RECIPES.has(item) or many < 1 or many > MOST_AT_ONCE:
		return Homestead.NONSENSE
	if is_by_hand(item) != (id == 0):
		return MADE_AT_BENCH if id == 0 else Homestead.NONSENSE
	var off := _why_not_at(name, id)
	if off != "":
		return off
	if id != 0 and Things.made_at(item) != state.builds[id].what:
		return Homestead.NONSENSE
	var recipe: Dictionary = Things.RECIPES[item]
	var pockets := _pockets(name, id)
	var enough: int = recipe.takes.keys().map(func(one): return pockets.count(one) / recipe.takes[one]).min()
	if enough == 0:
		return Carpentry.still_needs(recipe.takes, pockets.count)
	var work := _work(_who(name, id))
	var room: int = (HANDS_HOLD if id == 0 else BENCH_HOLDS) - work.jobs.reduce(func(sum, job): return sum + job.many, 0)
	if room <= 0:
		return ENOUGH
	if work.jobs.size() >= (HAND_JOBS if id == 0 else BENCH_JOBS) and not work.jobs.any(func(job): return job.item == item):
		return FULL_QUEUE
	many = mini(many, mini(enough, room))
	pockets.take(_times(recipe.takes, many))
	if work.jobs.is_empty():
		work.left = recipe.seconds
	_add(work.jobs, {"item": item, "many": many, "by": name}, HAND_JOBS if id == 0 else BENCH_JOBS)
	pockets.keep()
	_put(_who(name, id), work)
	_home().change({"do": "started", "by": name, "id": id, "item": item})
	return ""


# More of what's last in the queue goes in with it. A full queue only takes more of what's in it already, as late as it can.
static func _add(jobs: Array, job: Dictionary, most: int) -> void:
	var with: int = jobs.rfind_custom(func(one): return one.item == job.item)
	if with >= 0 and (with == jobs.size() - 1 or jobs.size() >= most):
		jobs[with].merge({"many": jobs[with].many + job.many, "by": job.by}, true)
	else:
		jobs.append(job)


# Two lots of the same thing that meet are one.
static func _join(jobs: Array) -> void:
	for i in range(jobs.size() - 1, 0, -1):
		if jobs[i].item == jobs[i - 1].item:
			jobs[i - 1].many += jobs[i].many
			jobs.remove_at(i)


# at is where it is in the queue, and item is what they think is there, in case it's moved on since they looked.
static func _is_at(work: Dictionary, at: int, item: String) -> bool:
	return at >= 0 and at < work.jobs.size() and work.jobs[at].item == item


# One place sooner. Whatever was being made starts again when it's back at the front.
func sooner(name: String, id: int, at: int, item: String) -> String:
	var off := _why_not_at(name, id)
	if off != "":
		return off
	var work := _work(_who(name, id))
	if at < 1 or not _is_at(work, at, item):
		return Homestead.GONE
	var job: Dictionary = work.jobs.pop_at(at)
	work.jobs.insert(at - 1, job)
	_join(work.jobs)
	if at == 1:
		work.left = _first_takes(work)
	_put(_who(name, id), work)
	return ""


# Gives back what went into the ones that aren't made yet, or as many of them as there's room for. From a bench it goes into the
# storage near it first, because it may have been someone else's.
func stop(name: String, id: int, at: int, item: String) -> String:
	var off := _why_not_at(name, id)
	if off != "":
		return off
	var work := _work(_who(name, id))
	if not _is_at(work, at, item):
		return Homestead.GONE
	var pockets := _pockets(name, id)
	var lots: int = work.jobs[at].many
	while lots > 0 and not pockets.give(_times(Things.RECIPES[item].takes, lots), id != 0):
		lots -= 1
	if lots == 0:
		return _home().no_room()
	work.jobs[at].many -= lots
	var is_gone: bool = work.jobs[at].many == 0
	if is_gone:
		work.jobs.remove_at(at)
		_join(work.jobs)
	if at == 0 and is_gone:
		work.left = _first_takes(work)
	pockets.keep()
	_put(_who(name, id), work)
	return ""


# Takes what's ready off a workbench, or as much as there's room for.
func collect(name: String, id: int) -> String:
	var off := _why_not_at(name, id)
	if off != "":
		return off
	var work := _work(_who(name, id))
	if work.ready.is_empty():
		return Homestead.GONE
	var pockets := _pockets(name, id)
	var likes := {}
	for item in work.ready:
		if Things.RECIPES.get(item, {}).get("home", false):
			likes[item] = {Ages.HOME: true}
	var over := pockets.give_what_fits(work.ready, false, likes)
	if over == work.ready:
		return _home().no_room()
	work.ready = over
	if over.is_empty():
		work.erase("burns_in")
	pockets.keep()
	_put(_who(name, id), work)
	return ""


func _why_not_at(name: String, id: int) -> String:
	if id == 0:
		return ""
	var land := _home()
	if not land.state.builds.has(id) or not Things.BUILDS[land.state.builds[id].what].get("makes", false) or land.state.builds[id].left > 0:
		return Homestead.GONE
	return land.why_not_reach(name, land.state.builds[id])


static func _who(name: String, id: int) -> Variant:
	return name if id == 0 else id


# The bench uses what it can get to and not what they can, because that's what its panel counts.
func _pockets(name: String, id: int) -> Pockets:
	return Pockets.new(_home(), name, 0, null if id == 0 else Plot.middle_of(_home().state.builds[id]))


# A copy to change, and _put puts it back.
func _work(who: Variant) -> Dictionary:
	return _home().state.work.get(who, {"jobs": [], "ready": {}, "left": 0.0}).duplicate(true)


func _put(who: Variant, work: Dictionary) -> void:
	_home().change({"do": "work", "who": who, "work": null if work.jobs.is_empty() and work.ready.is_empty() else work})


static func _first_takes(work: Dictionary) -> float:
	return 0.0 if work.jobs.is_empty() else Things.RECIPES[work.jobs[0].item].seconds


static func _times(goods: Dictionary, many: int) -> Dictionary:
	var out := {}
	for item in goods:
		out[item] = goods[item] * many
	return out


# Everything that's in there, made or not.
func inside(who: Variant) -> Dictionary:
	var work := _work(who)
	var out: Dictionary = work.ready
	for job in work.jobs:
		var takes := _times(Things.RECIPES[job.item].takes, job.many)
		for item in takes:
			out[item] = out.get(item, 0) + takes[item]
	return out


func forget(who: Variant) -> void:
	if _home().state.work.has(who):
		_home().change({"do": "work", "who": who, "work": null})


# Someone's leaving, so they take back what they were making things out of. If there's no room, it waits until they're back.
func put_away(name: String) -> void:
	var goods := inside(name)
	var bar := _home().carried(name)
	if goods.is_empty() or not Carry.fits(bar, goods):
		return
	for item in goods:
		Carry.put(bar, item, goods[item])
	forget(name)
	_home().set_carried(name, bar)


# They're still away when the day ends, so what they were making things out of goes into storage for everyone, where there's room.
# Says whether any did.
func store_for(name: String) -> bool:
	var goods := inside(name)
	if goods.is_empty():
		return false
	var state := _home().state
	var over := goods.duplicate()
	var ids := []
	var copies := {}
	for id in state.builds:
		var build: Dictionary = state.builds[id]
		if not build.has("slots") or build.left > 0 or Things.is_loose(build.what):
			continue
		ids.append(id)
		copies[id] = build.slots.duplicate(true)
	for item in over.keys():
		for id in Storing.wanting_first(state, ids, item):
			if Homestead.takes(state.builds[id].what, item):
				over[item] = Bag.put(copies[id], item, over[item])
				if over[item] == 0:
					over.erase(item)
					break
	for id in ids:
		if copies[id] != state.builds[id].slots:
			_home().set_build(id, {"slots": copies[id]})
	if over == goods:
		return false
	_put(name, {"jobs": [], "ready": over, "left": 0.0})
	return true


# Time.

func step(seconds: float) -> void:
	var state := _home().state
	_until_look -= seconds
	var is_looking := _until_look <= 0.0
	if is_looking:
		_until_look = LOOKS_FOR_ROOM_EVERY
	for who in state.work.keys():
		if state.work[who].has("burns_in"):
			_burn_down(who, seconds)
		if is_looking and not state.work[who].ready.is_empty() and (who is int or state.people[who].here):
			_find_room(who)
		if not is_going(state, who):
			continue
		# Not sent to anyone, because their own runs down too.
		var work: Dictionary = state.work[who]
		work.left -= seconds
		if work.left <= 0.0:
			var each: float = Things.RECIPES[work.jobs[0].item].seconds
			_finish(who, 1 + floori(-work.left / each))


# The night's long enough for all of it, but an oven bakes only one tray and the rest wait. Nothing steps between the night
# and dawn, so any tray in an oven, baked overnight or left in from before, gets its whole burn time from dawn.
func finish_all() -> void:
	for who in _home().state.work.keys():
		var is_kept_in := keeps_in(_home().state, who)
		while is_going(_home().state, who):
			_finish(who, 1 if is_kept_in else _home().state.work[who].jobs[0].many)
		var work: Dictionary = _home().state.work.get(who, {})
		if work.has("burns_in") and work.burns_in != BURNS_AFTER:
			work = work.duplicate(true)
			work.burns_in = BURNS_AFTER
			_put(who, work)


# A tray left in an oven: when its time's up, everything in there is burnt food.
func _burn_down(who: Variant, seconds: float) -> void:
	# Only the host counts it down, so it isn't sent each step.
	var now: Dictionary = _home().state.work[who]
	var was: float = now.burns_in
	now.burns_in -= seconds
	if now.burns_in > 0.0:
		if was > SMELLS_DONE_BEFORE and now.burns_in <= SMELLS_DONE_BEFORE:
			_home().change({"do": "smells_done", "id": who, "burns_in": now.burns_in, "at": Plot.middle_of(_home().state.builds[who])})
		return
	var work := _work(who)
	work.erase("burns_in")
	var many := total(work.ready)
	work.ready = {Ages.BURNT: many} if many > 0 else {}
	_put(who, work)
	_home().change({"do": "burnt_bread", "id": who, "many": many})


# So many lots of the first job are done.
func _finish(who: Variant, lots: int) -> void:
	var work := _work(who)
	var job: Dictionary = work.jobs[0]
	var recipe: Dictionary = Things.RECIPES[job.item]
	lots = mini(lots, job.many)
	job.many -= lots
	work.left += lots * recipe.seconds
	var made: int = lots * recipe.gives
	var left := _hand_over(job.by, who, job.item, made)
	if left > 0:
		work.ready[job.item] = work.ready.get(job.item, 0) + left
	if keeps_in(_home().state, who) and not work.has("burns_in"):
		work.burns_in = BURNS_AFTER
	if job.many == 0:
		work.jobs.pop_front()
		work.left = _first_takes(work)
	_put(who, work)
	_find_room(who)
	_home().change({"do": "made", "who": who, "by": job.by, "item": job.item, "many": made, "is_last": job.many == 0, "in_hand": left == 0})


# A tool goes straight to whoever asked for it, if they're still about. Gives how many are left over.
func _hand_over(name: String, who: Variant, item: String, many: int) -> int:
	var land := _home()
	if not Things.is_a_tool(item) or who is String or not land.state.people.get(name, {}).get("here", false):
		return many
	if not land.has_spot(name) or land.spot_of(name).distance_to(Plot.middle_of(land.state.builds[who])) > Homestead.USES_STORAGE_WITHIN:
		return many
	var bar := land.carried(name)
	var left := Carry.put(bar, item, many)
	if left != many:
		land.set_carried(name, bar)
	return left


# By hand it goes where anything picked up does. From a bench it goes into the storage it uses.
func _find_room(who: Variant) -> void:
	var land := _home()
	var work := _work(who)
	var over := {}
	if who is String:
		var pockets := Pockets.new(land, who)
		over = pockets.give_what_fits(work.ready)
		if over != work.ready:
			pockets.keep()
	elif keeps_in(land.state, who):
		return
	else:
		# Its own stockpiles come first, so what they're for doesn't fill up the shelves.
		var stores := Homestead.storage_for(land.state, Plot.middle_of(land.state.builds[who]), true)
		for item in work.ready:
			var left: int = work.ready[item]
			for id in Storing.wanting_first(land.state, stores, item):
				var build: Dictionary = land.state.builds[id]
				if left == 0 or Things.is_loose(build.what) or not Homestead.takes(build.what, item):
					continue
				var slots: Array = build.slots.duplicate(true)
				var still := Bag.put(slots, item, left)
				if still != left:
					land.set_build(id, {"slots": slots})
					left = still
			if left > 0:
				over[item] = left
	if over != work.ready:
		work.ready = over
		_put(who, work)
