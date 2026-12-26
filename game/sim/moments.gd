class_name Moments
extends RefCounted

# The host's side of the paper. It notes the good moments as they happen, from the changes everyone's sent anyway, and puts the
# new day's page together overnight. today.moments is what it's noted so far: [{kind, by, n, what, with}], as Paper.KINDS says, and
# today.made_here is every kind of build and dish finished today, whoever did it: {what: true}.

# How many moments go in a day.
const A_DAY := 2
# Someone who's been in lately gives way to someone who hasn't: this much for each day since, up to this many days. It's more than
# anything in KINDS can make up for, so everyone who does something gets a turn.
const WAITED := 2.0
const LONGEST_WAIT := 8
# How much less a kind that was in yesterday's paper is worth.
const AGAIN := 4.0
# Nobody's said to have passed out more often than this many days.
const NODDED_EVERY := 7
# When it's tea time, for "dusk".
const TEA := 17.0
# Someone who passed out was beside a build if it's this near.
const BESIDE := 6.0
# Built all over the place, or put down more than built.
const NOT_NEWS := ["gravel_path", "stone_path", "deck", "driveway", "car_space", "crockery", "tea_towels"]

var _land: WeakRef
# Who's been talked to today, by whom, so nobody's counted twice.
var _met := {}


func _init(land: Homestead) -> void:
	_land = weakref(land)


# A save's may have been noted by another version.
static func drop_bad(today: Dictionary) -> void:
	var noted: Variant = today.get("moments", [])
	today.moments = noted.filter(Paper.is_moment) if noted is Array else []
	if not today.get("made_here", {}) is Dictionary:
		today.made_here = {}


# What's just changed, once it's in the state. Most of what's noted is counted up, so a busy day's list is still short.
func note(what: Dictionary) -> void:
	var by: Variant = what.get("by", "")
	match what.do:
		"tap":
			if what.is_last:
				var built: String = _home().state.builds.get(what.id, {}).get("what", "")
				if built != "" and not built in NOT_NEWS and not TownStock.is_town_build(built):
					_first("built", by, built)
		"made_dish":
			_note_dish(by, what.dish, what.many)
		"fried":
			_note_dish(what.lifted_by, what.dish, what.many)
		"sale":
			if not what.get("extra", false):
				_count("served", by)
				if _home().state.hour >= TEA:
					_count("dusk", by)
		"tended":
			if what.does == "pick":
				_count("picked", by, what.gives.values().reduce(func(sum: int, many: int) -> int: return sum + many, 0))
			elif what.does == "plant":
				_count("planted", by, what.get("cells", [0]).size())
		"hit":
			if what.is_last and what.what in ["gum", "wattle"]:
				_count("trees", by)
			elif what.is_last and what.what == "boulder":
				_count("rocks", by)
		"oven":
			if what.did == "take" and what.item != Ages.BURNT:
				_count("baked", by, what.many, what.item)
				_count("raved", by, what.many, what.item)
		"found_pastry":
			_once("pairing", by, what.item)
		"sharpened":
			_once("tool", by, what.item)
		"scrapped":
			if what.item == Scrap.BITS:
				_count("scrap", by, what.many)
		"town_bought":
			if TownStock.is_find(what.item):
				_once("find", by, what.item)
		"staff":
			if what.get("is_new", false):
				_once("hired", by, what.name)
		"farmer":
			if what.has("gives"):
				_once("farmer", by)
		"hung":
			_once("lights", by)
		"lark":
			if what.what == "up":
				_once("lark", by, "", what.name)
		"chat":
			if not what.is_back and not _met.has([by, what.id]):
				_met[[by, what.id]] = true
				_count("chats", by)
		"called":
			# Only naming it the first time.
			if what.name != "" and not _home().state.paper.had.get("named", false):
				_once("named", by)
		"taxi":
			if what.what == "in_town":
				for one: String in what.riders:
					_once("town", one)
		"watered":
			_count("watered", by, what.cells.size())
		"made":
			_count("crafted", by, what.many)
		"mine":
			_note_mine(what, by)


func _note_mine(what: Dictionary, by: Variant) -> void:
	match what.get("did", ""):
		"lamp":
			_once("lamp", by)
		"cart":
			_once("cart", by)
		"dug":
			_count("dug", by)
		"collected":
			for one: String in what.paid:
				for item: String in what.paid[one]:
					if item in Deposits.ORES.values():
						_count("ore", one, what.paid[one][item])
					elif not ThunderEggs.about(item).is_empty():
						_once("egg", one, item)


# Something cooked and ready to serve. The makings of something else aren't.
func _note_dish(by: Variant, dish: String, many: int) -> void:
	if Dishes.is_dish(dish):
		_first("dish", by, dish)
		_count("cooked", by, many)
		_count("raved", by, many, dish)


# Something that's only news the first time it's ever happened here, whoever did it. Staff can be first, and then it's nobody's news.
func _first(kind: String, by: Variant, what: String) -> void:
	var today: Dictionary = _home().today.get_or_add("made_here", {})
	if not today.has(what) and not _home().state.paper.had.has(what) and _is_player(by):
		_list().append({"kind": kind, "by": by, "n": 1, "what": what, "with": ""})
	today[what] = true


# Something that's news each time, though one line of each is enough for a person in a day.
func _once(kind: String, by: Variant, what := "", with := "") -> void:
	if _is_player(by) and not _list().any(func(one: Dictionary) -> bool: return one.kind == kind and one.by == by):
		_list().append({"kind": kind, "by": by, "n": 1, "what": what, "with": with})


func _count(kind: String, by: Variant, many := 1, what := "") -> void:
	if not _is_player(by) or many <= 0:
		return
	for one: Dictionary in _list():
		if one.kind == kind and one.by == by and one.what == what:
			one.n += many
			return
	_list().append({"kind": kind, "by": by, "n": many, "what": what, "with": ""})


func _list() -> Array:
	return _home().today.get_or_add("moments", [])


# Staff do most of the same things, and aren't who this is for.
func _is_player(by: Variant) -> bool:
	return by is String and by != "" and _home().state.people.has(by)


func rename(from: String, to: String) -> void:
	var today := _home().today
	if today.get("moments") is Array:
		today.moments = Paper.renamed(today.moments, from, to)


# Before they're brought home and tucked in: who nodded off where they stood, and what they were near.
func note_nodded(names: Array) -> void:
	var home := _home()
	for name: String in names:
		if not home.has_spot(name) or home.state.day - int(home.state.paper.nodded.get(name, -NODDED_EVERY)) < NODDED_EVERY:
			continue
		var near := ""
		var far := BESIDE
		for build: Dictionary in home.state.builds.values():
			if build.get("left", 0) > 0 or build.what in NOT_NEWS or Things.is_loose(build.what) or Tops.rides(build):
				continue
			var off := Plot.far_from(home.spot_of(name), Plot.area(build))
			if off < far:
				far = off
				near = build.what
		_once("nodded", name, near)


# Tomorrow's page, as the day ends. took is the day's takings.
func morning(took: int) -> void:
	var home := _home()
	var state := home.state
	var paper: Dictionary = state.paper.duplicate(true)
	var day: int = state.day + 1
	var front := {}
	for story in Paper.BIG:
		# One a morning, so each gets the front page to itself.
		if front.is_empty() and not paper.told.has(story.id) and story.is_so.call(state):
			front = {"kind": "big", "id": story.id}
			paper.number += 1
			paper.told[story.id] = {"n": paper.number, "day": day}
	var mark := Paper.round_under(took)
	if front.is_empty() and paper.first == 0:
		front = {"kind": "first"}
	if front.is_empty() and mark > paper.best:
		front = {"kind": "best", "took": took, "mark": mark}
	paper.best = maxi(paper.best, mark)
	if front.is_empty():
		front = {"kind": "local", "id": _local(paper)}
	if paper.first == 0:
		paper.first = day
	var had_yesterday: Array = paper.page.get("moments", []).map(func(one: Dictionary) -> String: return one.kind)
	var chosen := choose(_worth_a_look(), paper.seen_in, had_yesterday, home.today.get("sold", {}), day)
	# Two of a kind are never worded the same.
	var way := randi() % 100
	for one: Dictionary in chosen:
		way += 1
		one.way = way
		paper.seen_in[one.by] = day
		if one.with != "":
			paper.seen_in[one.with] = day
		if one.kind == "nodded":
			paper.nodded[one.by] = state.day
	paper.had.merge(home.today.get("made_here", {}))
	paper.had.named = paper.had.get("named", false) or state.place_name != ""
	for build: Dictionary in state.builds.values():
		if build.get("left", 0) <= 0:
			paper.had[build.what] = true
	paper.page = {"day": day, "front": front, "moments": chosen}
	_met.clear()
	home.change({"do": "paper", "paper": paper})


# What was noted, less anyone hired who's gone already, and with a line for each player who was here and did none of it, such as
# whoever kept the shelves full, so passing out is never the only thing there is to say about anyone.
# Nobody needs telling they were here alone.
func _worth_a_look() -> Array:
	var home := _home()
	var out := _list().filter(func(one: Dictionary) -> bool: return is_enough(one) and (one.kind != "hired" or home.state.get("staff", {}).has(one.what)))
	var here: Array = home.today.get("been_here", [])
	for name: Variant in here if here.size() > 1 else []:
		if _is_player(name) and not out.any(func(one: Dictionary) -> bool: return one.kind != "nodded" and name in [one.by, one.with]):
			out.append({"kind": "here", "by": name, "n": 1, "what": "", "with": ""})
	return out


static func is_enough(one: Dictionary) -> bool:
	return one.n >= Paper.KINDS[one.kind].get("least", 1)


# One that hasn't been told since they were last all told.
func _local(paper: Dictionary) -> String:
	var ids := PaperStories.STORIES.map(func(one: Dictionary) -> String: return one.id)
	var left := ids.filter(func(id: String) -> bool: return not id in paper.used)
	if left.is_empty():
		# Not the same one two days running.
		left = ids.filter(func(id: String) -> bool: return id != paper.used[-1])
		paper.used = []
	var id: String = left.pick_random()
	paper.used.append(id)
	return id


# Which of a day's moments go in: the best of them, with whoever's waited longest first. Nobody's in twice while someone else has
# something, and no kind is but "here".
static func choose(moments: Array, seen_in: Dictionary, had_yesterday: Array, sold: Dictionary, day: int) -> Array:
	var left := moments.filter(func(one: Dictionary) -> bool:
		return is_enough(one) and (one.kind != "raved" or sold.has(one.what)))
	var worth := func(one: Dictionary) -> float:
		var waited := mini(day - int(seen_in.get(one.by, -LONGEST_WAIT)), LONGEST_WAIT)
		return Paper.KINDS[one.kind].good + waited * WAITED - (AGAIN if one.kind in had_yesterday else 0.0)
	var out := []
	while out.size() < A_DAY and not left.is_empty():
		var others := left.filter(func(one: Dictionary) -> bool: return not out.any(func(other: Dictionary) -> bool: return one.by in [other.by, other.with]))
		var best: Dictionary = {}
		for one: Dictionary in others if not others.is_empty() else left:
			if best.is_empty() or worth.call(one) > worth.call(best):
				best = one
		out.append(best.duplicate())
		left = left.filter(func(one: Dictionary) -> bool: return one.kind != best.kind or best.kind == "here" and one.by != best.by)
	return out


func _home() -> Homestead:
	return _land.get_ref()
