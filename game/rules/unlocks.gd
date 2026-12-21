class_name Unlocks
extends RefCounted

# What the stop has earned the right to build, from what it's done: its deeds. The design is
# docs/superpowers/specs/2026-12-21-progression-design.md, and all the tuning is in the tables here.
#
# state.open is {what: true} for each build and building piece that's open, and unlocks never close. Land with no open
# field (tests, and land made by hand) has everything open. state.chapter counts from 1: only things in it and before it
# show. state.deeds is {deed: count} for every day before today, folded in each morning, and state.deeds_today is today's
# so far, which the host sends whole about every 5 seconds, so hearing one twice does no harm.
#
# A deed is a flat string: a tally ("meals"), one for each item ("sold:loaves", "gathered:stone", "made:flour"), one counted
# from what stands now ("paths", "used:planks"), or one about whole days ("days", "best_day").

const LOCKED := "That isn't open yet. Build mode shows what opens it."
# For what's ordered or made, which build mode may not show yet.
const NOT_YET := "That isn't open yet. The stop has more to do first."
# A day counts once it took this much.
const DAY_TAKES := 50
# A busy day served this many customers.
const BUSY := 60
# Worked out from today's so far, not added up each morning.
const DAILY := ["days", "best_day", "best_trucks", "busy_days", "dusk_days"]
# What's kept in today's tallies only to work out a daily deed.
const NOT_ADDED := ["dusk"]

# Each chapter is finished by its capstone: everything in needs, and some of of. Finishing one opens the next. The last
# has no capstone yet: the Café's chapter fills when it's made.
const CHAPTERS := [
	{"name": "A patch of dirt", "needs": [], "of": [["guide_done", 1], ["sold:garden_salad", 1], ["took_box", 100], ["sold:loaves", 10]], "some": 1},
	{"name": "The roadside stall", "needs": [["days", 14]], "of": [["best_day", 600], ["meals", 120], ["took_self", 1200], ["busy_days", 3]], "some": 3},
	{"name": "The truck stop", "needs": [["days", 30]], "of": [["best_day", 1500], ["meals", 300], ["best_trucks", 25], ["busy_days", 8]], "some": 3},
	{"name": "The Café", "needs": [], "of": [], "some": 1},
]

# Everything that's earned, in the order it shows in its tab. any is the deeds that open it, any one of them: [deed, count],
# or a list of those that all have to be done. Nothing in any means it opens with its chapter.
const THINGS := {
	# Chapter 1: a patch of dirt. All the first-days guide needs.
	"timber_floor": {"chapter": 1}, "stone_floor": {"chapter": 1}, "timber_wall": {"chapter": 1}, "stone_wall": {"chapter": 1}, "door": {"chapter": 1},
	"workbench": {"chapter": 1}, "crate": {"chapter": 1}, "wood_stockpile": {"chapter": 1}, "sticks_stockpile": {"chapter": 1},
	"gravel_path": {"chapter": 1}, "sign": {"chapter": 1}, "honesty_box": {"chapter": 1}, "tank": {"chapter": 1}, "swag": {"chapter": 1},
	"stump": {"chapter": 1}, "campfire": {"chapter": 1},
	"help_wanted": {"chapter": 1, "any": [["served", 1], ["guide_at", 7]]},
	"bell": {"chapter": 1, "any": [["staff_minutes", 30], ["guide_at", 9]]},
	"prep_table": {"chapter": 1, "any": [["staff_minutes", 30], ["guide_at", 9]]},
	"fridge": {"chapter": 1, "any": [["staff_minutes", 30], ["guide_at", 9]]},
	"timber_window": {"chapter": 1, "any": [["staff_minutes", 30], ["guide_at", 9]]},
	"stone_window": {"chapter": 1, "any": [["staff_minutes", 30], ["guide_at", 9]]},
	"timber_glass_window": {"chapter": 1, "any": [["staff_minutes", 30], ["guide_at", 9]]},
	"stone_glass_window": {"chapter": 1, "any": [["staff_minutes", 30], ["guide_at", 9]]},
	"serving_window": {"chapter": 1, "any": [["staff_minutes", 30], ["guide_at", 9]]},
	# Chapter 2: the roadside stall.
	"shelves": {"chapter": 2, "any": [["took_box", 150], ["meals", 15]]},
	"stone_stockpile": {"chapter": 2, "any": [["gathered:stone", 150], ["days", 2]]},
	"planks_stockpile": {"chapter": 2, "any": [["used:planks", 60], ["days", 3]]},
	"fence": {"chapter": 2, "any": [["paths", 30], ["days", 3]]},
	"log_bench": {"chapter": 2, "any": [["sat", 20], ["meals", 20]]},
	"counter": {"chapter": 2, "any": [["took", 400], ["meals", 30]]},
	"light_post": {"chapter": 2, "any": [["dusk_days", 3]]},
	"lantern": {"chapter": 2, "any": [["dusk_days", 3]]},
	"driveway": {"chapter": 2, "any": [["stopped", 20]]},
	"car_space": {"chapter": 2, "any": [["stopped", 20]]},
	"bed": {"chapter": 2, "any": [["slept", 5]]},
	# Chapter 3: the truck stop.
	"bin": {"chapter": 3, "any": [["meals", 50], ["thrown", 20]]},
	"menu_board": {"chapter": 3, "any": [["dishes", 3], ["sold:loaves", 10]]},
	"picnic_table": {"chapter": 3, "any": [["sat", 60], ["meals", 60]]},
	"gravel_stockpile": {"chapter": 3, "any": [["used:gravel", 200], ["days", 8]]},
	"bricks_stockpile": {"chapter": 3, "any": [["used:bricks", 200], ["days", 8]]},
	"stone_path": {"chapter": 3, "any": [["paths", 80], ["days", 8]]},
	"wall": {"chapter": 3, "any": [["fences", 40], ["days", 8]]},
	"deck": {"chapter": 3, "any": [["used:planks", 300], ["days", 10]]},
	"fryer": {"chapter": 3, "any": [["meals", 80], ["best_day", 500]]},
	"hand_mill": {"chapter": 3, "any": [["picked", 120], ["took", 1000]]},
	"oven": {"chapter": 3, "any": [["made:flour", 20], ["took", 1500]]},
	"hotbox": {"chapter": 3, "any": [["hot", 60], ["took_meals", 800]]},
	"long_bay": {"chapter": 3, "any": [["trucks", 10]]},
	"sprinkler": {"chapter": 3, "any": [[["tank", 1], ["picked", 250]], ["days", 12]]},
	"grass_stockpile": {"chapter": 3, "any": [["gathered:grass", 200], ["days", 10]]},
	"bench": {"chapter": 3, "any": [["served", 150]]},
	"bbq": {"chapter": 3, "any": [["served", 150]]},
	"string_lights": {"chapter": 3, "any": [["looks", 10]]},
	"planter": {"chapter": 3, "any": [["looks", 10]]},
	"birdbath": {"chapter": 3, "any": [["looks", 10]]},
	"pond": {"chapter": 3, "any": [["looks", 25]]},
	"wireless": {"chapter": 3, "any": [["days", 15]]},
	"donation_box": {"chapter": 3, "any": [["tips", 50]]},
	"christmas_lights": {"chapter": 3, "any": [["days", 20]]},
}

# What each deed asks, for one and for more. %s is the count, with a $ before it for money.
const WORDS := {
	"guide_at": ["Reach step %s of the guide", "Reach step %s of the guide"],
	"guide_done": ["Finish the first-days guide", "Finish the first-days guide"],
	"staff_minutes": ["Have staff work a minute", "Have staff work %s minutes"],
	"took_box": ["Take %s at honesty boxes", "Take %s at honesty boxes"],
	"took_self": ["Take %s at shelves and honesty boxes", "Take %s at shelves and honesty boxes"],
	"took": ["Take %s from sales", "Take %s from sales"],
	"took_meals": ["Take %s from meals", "Take %s from meals"],
	"tips": ["Take %s in tips", "Take %s in tips"],
	"best_day": ["Take %s in a day", "Take %s in a day"],
	"meals": ["Serve a meal", "Serve %s meals"],
	"served": ["Make a sale", "Serve %s customers"],
	"dishes": ["Serve a dish", "Serve %s different dishes"],
	"hot": ["Sell something hot", "Sell %s hot things"],
	"sat": ["Have a customer sit", "Have customers sit %s times"],
	"stopped": ["Have a driver stop", "Have %s drivers stop"],
	"trucks": ["Have a truck stop", "Have %s trucks stop"],
	"best_trucks": ["Feed a truck driver in a day", "Feed %s truck drivers in a day"],
	"thrown": ["Throw something out", "Throw out %s things"],
	"picked": ["Pick a crop", "Pick %s crops"],
	"dusk_days": ["Sell after dusk", "Sell after dusk on %s days"],
	"slept": ["Sleep a night at the stop", "Sleep %s nights at the stop"],
	"days": ["Take $50 in a day", "Take $50 or more on %s days"],
	"busy_days": ["Serve 60 customers in a day", "Serve 60 customers on %s days"],
	"paths": ["Lay a path tile", "Lay %s path tiles"],
	"fences": ["Put up a fence piece", "Put up %s fence pieces"],
	"looks": ["Put up a seat or a look", "Put up %s seats and looks"],
	"tank": ["Build a rainwater tank", "Build %s rainwater tanks"],
}
const MONEY := ["took_box", "took_self", "took", "took_meals", "tips", "best_day"]
# Item deeds: the verb before the item.
const VERBS := {"sold": "Sell", "gathered": "Gather", "made": "Make", "used": "Use"}
const STANDING := ["paths", "fences", "looks", "tank"]


static func is_on(state: Dictionary) -> bool:
	return state.get("open") is Dictionary


# Whether a build or building piece can be asked for. Anything that isn't earned is always open.
static func is_open(state: Dictionary, what: String) -> bool:
	return not THINGS.has(what) or not is_on(state) or state.open.has(what)


# Whether an item can be ordered or made: what it is, or the build it sets down as, is open.
static func is_item_open(state: Dictionary, item: String) -> bool:
	if not is_open(state, item):
		return false
	for what: String in Things.BUILDS:
		if Things.BUILDS[what].get("item", "") == item and not is_open(state, what):
			return false
	return true


# A broken save's fields are mended: a broken open list goes, so it's worked out again as for a save from before.
static func drop_bad(state: Dictionary) -> void:
	if state.has("open") and not state.open is Dictionary:
		state.erase("open")
	if not is_on(state):
		return
	for field in ["deeds", "deeds_today"]:
		if not state.get(field) is Dictionary:
			state[field] = {}
	state.chapter = clampi(int(state.get("chapter", 1)) if state.get("chapter") is int else 1, 1, CHAPTERS.size())


# The fields new land starts with.
static func fresh() -> Dictionary:
	var open := {}
	for what: String in THINGS:
		if THINGS[what].chapter == 1 and THINGS[what].get("any", []).is_empty():
			open[what] = true
	return {"open": open, "chapter": 1, "deeds": {}, "deeds_today": {}}


# A save from before: it starts in the chapter of its furthest build, with every earlier chapter open, and everything
# built open. A guide in progress gets the guide's things. The counts start from nothing.
static func for_old(state: Dictionary) -> void:
	var chapter := 1
	for build: Variant in state.get("builds", {}).values():
		if build is Dictionary and THINGS.has(build.get("what")):
			chapter = maxi(chapter, THINGS[build.what].chapter)
	var fields := fresh()
	for what: String in THINGS:
		if THINGS[what].chapter < chapter or THINGS[what].chapter == chapter and THINGS[what].get("any", []).is_empty():
			fields.open[what] = true
		elif Tutorial.is_on(state) and THINGS[what].chapter == 1:
			fields.open[what] = true
	for what in built(state):
		fields.open[what] = true
	fields.chapter = chapter
	state.merge(fields, true)


# Every earned kind standing now, half built or hung: what's ever been built stays open.
static func built(state: Dictionary) -> Array:
	var out := {}
	for build: Variant in state.get("builds", {}).values():
		if build is Dictionary and THINGS.has(build.get("what")):
			out[build.what] = true
	for into in ["floors", "walls", "strings"]:
		for piece: Variant in state.get(into, {}).values():
			if piece is Dictionary and THINGS.has(piece.get("what")):
				out[piece.what] = true
	return out.keys()


# What stands now, for the deeds counted from it: {paths, fences, looks, tank, used:<item>}.
static func standing(state: Dictionary) -> Dictionary:
	var out := {"paths": 0, "fences": 0, "looks": 0, "tank": 0}
	for build: Variant in state.get("builds", {}).values():
		# The starter tank was a gift, so it's no deed.
		if not build is Dictionary or not Things.BUILDS.has(build.get("what")) or build.get("left", 0) > 0 or build.get("is_gift", false):
			continue
		var kind: Dictionary = Things.BUILDS[build.what]
		if kind.in == "Ground":
			out["paths"] += 1
		elif kind.in == "Fences":
			out["fences"] += 1
		if kind.get("tab", "") in ["Seats", "Looks"]:
			out["looks"] += 1
		if build.what == "tank":
			out["tank"] += 1
		_add_cost(out, kind.cost)
	for into in ["floors", "walls"]:
		for piece: Variant in state.get(into, {}).values():
			if piece is Dictionary and Things.PIECES.has(piece.get("what")):
				_add_cost(out, Things.PIECES[piece.what].cost)
	return out


static func _add_cost(out: Dictionary, cost: Dictionary) -> void:
	for item: String in cost:
		out["used:" + item] = out.get("used:" + item, 0) + cost[item]


# How far the stop's got with a deed. stand is standing(state), worked out once by whoever asks about many.
static func value(state: Dictionary, key: String, stand: Dictionary) -> float:
	var lasting: Dictionary = state.get("deeds", {})
	var today: Dictionary = state.get("deeds_today", {})
	match key:
		"days":
			return lasting.get("days", 0) + (1 if today.get("took", 0) >= DAY_TAKES else 0)
		"best_day":
			return maxf(lasting.get("best_day", 0), today.get("took", 0))
		"best_trucks":
			return maxf(lasting.get("best_trucks", 0), today.get("fed_trucks", 0))
		"busy_days":
			return lasting.get("busy_days", 0) + (1 if today.get("served", 0) >= BUSY else 0)
		"dusk_days":
			return lasting.get("dusk_days", 0) + mini(today.get("dusk", 0), 1)
		"dishes":
			return Dishes.ALL.filter(func(dish): return value(state, "sold:" + dish, stand) > 0).size()
		"guide_at":
			if Tutorial.is_on(state):
				return Tutorial.step_of(state)
			return Tutorial.STEPS.size() + 1 if _finished_guide(state) else 0
		"guide_done":
			return 1 if _finished_guide(state) else 0
	if key in STANDING or key.begins_with("used:"):
		return stand.get(key, 0)
	return lasting.get(key, 0) + today.get(key, 0)


static func _finished_guide(state: Dictionary) -> bool:
	var guide: Variant = state.get("tutorial")
	return guide is Dictionary and guide.get("done", false) and not guide.get("skipped", false)


# Each way something opens: a list of [deed, count] that all have to be done.
static func ways(what: String) -> Array:
	return THINGS[what].get("any", []).map(func(one): return one if one[0] is Array else [one])


static func is_done(state: Dictionary, way: Array, stand: Dictionary) -> bool:
	return way.all(func(deed): return value(state, deed[0], stand) >= deed[1])


# How far along a way is, from 0 to 1: its least done deed.
static func how_far(state: Dictionary, way: Array, stand: Dictionary) -> float:
	return way.map(func(deed): return clampf(value(state, deed[0], stand) / float(deed[1]), 0.0, 1.0)).min()


static func is_capstone_met(state: Dictionary, chapter: int, stand: Dictionary) -> bool:
	var cap: Dictionary = CHAPTERS[chapter - 1]
	if cap.needs.is_empty() and cap.of.is_empty():
		return false
	return is_done(state, cap.needs, stand) and cap.of.filter(func(deed): return is_done(state, [deed], stand)).size() >= cap.some


# What's newly open, for the host: {open: every new one, news: the ones earned now, which everyone hears about, chapter,
# from: the chapter before}, or {} for nothing.
static func newly_open(state: Dictionary) -> Dictionary:
	if not is_on(state):
		return {}
	var stand := standing(state)
	var was := int(state.get("chapter", 1))
	var chapter := was
	while chapter < CHAPTERS.size() and is_capstone_met(state, chapter, stand):
		chapter += 1
	var quiet: Array = built(state).filter(func(what): return not state.open.has(what))
	var news := []
	for what: String in THINGS:
		if not state.open.has(what) and not what in quiet and THINGS[what].chapter <= chapter and (ways(what).is_empty() or ways(what).any(func(way): return is_done(state, way, stand))):
			news.append(what)
	if quiet.is_empty() and news.is_empty() and chapter == was:
		return {}
	return {"open": quiet + news, "news": news, "chapter": chapter, "from": was}


# Today's deeds so far, from the host's today.
static func of_today(today: Dictionary) -> Dictionary:
	var out := {}
	var sold: Dictionary = today.get("sold", {})
	for item: String in sold:
		var line: Dictionary = sold[item]
		out["sold:" + item] = line.many
		_add(out, "took", line.paid)
		if Dishes.is_dish(item) or "Meal" in Things.ITEMS.get(item, {}).get("tags", []):
			_add(out, "meals", line.many)
			_add(out, "took_meals", line.paid)
		if Dishes.is_hot(item) or Baking.is_home(item):
			_add(out, "hot", line.many)
	var gathered: Dictionary = today.get("gathered", {})
	for item: String in gathered:
		out["gathered:" + item] = gathered[item]
		if item in Things.PRODUCE:
			_add(out, "picked", gathered[item])
	var made: Dictionary = today.get("made", {})
	for item: String in made:
		out["made:" + item] = made[item]
	for key in ["stopped", "trucks", "fed_trucks", "served", "took_box", "took_self", "tips", "sat", "dusk", "slept"]:
		if today.get(key, 0) > 0:
			out[key] = today[key]
	if today.get("staff_minutes", 0.0) > 0.0:
		out["staff_minutes"] = floori(today.staff_minutes)
	if today.get("thrown_out", 0) > 0:
		out["thrown"] = today.thrown_out
	return out


static func _add(out: Dictionary, key: String, many: int) -> void:
	out[key] = out.get(key, 0) + many


# The deeds once today's are folded in, in the morning.
static func folded(state: Dictionary) -> Dictionary:
	var out: Dictionary = state.get("deeds", {}).duplicate()
	for key in DAILY:
		out[key] = roundi(value(state, key, {}))
	var today: Dictionary = state.get("deeds_today", {})
	for key: String in today:
		if not key in NOT_ADDED:
			out[key] = out.get(key, 0) + today[key]
	return out


# What a deed asks, in words: "Take $150 at honesty boxes".
static func words(deed: Array) -> String:
	var key: String = deed[0]
	var many: int = deed[1]
	var at := key.find(":")
	if at > 0 and VERBS.has(key.left(at)):
		var item := key.substr(at + 1)
		var some := Things.some(item, many) if Things.ITEMS.has(item) else "%d %s" % [many, item]
		return "%s %s%s" % [VERBS[key.left(at)], some, " in builds" if key.begins_with("used:") else ""]
	var said: Array = WORDS.get(key, [key, key + " %s"])
	var line: String = said[0] if many == 1 else said[1]
	return line % ("$%d" % many if key in MONEY else str(many)) if line.contains("%s") else line


# Where a deed's up to: "$82/$150", or "12/20".
static func progress(state: Dictionary, deed: Array, stand: Dictionary) -> String:
	var got := mini(floori(value(state, deed[0], stand)), deed[1])
	return ("$%d/$%d" if deed[0] in MONEY else "%d/%d") % [got, deed[1]]


# The way nearest done, for a next tile: [words, progress], and every way with its progress for its tooltip.
static func nearest(state: Dictionary, what: String, stand: Dictionary) -> Dictionary:
	var best: Array = []
	var best_far := -1.0
	var lines := []
	for way: Array in ways(what):
		# The guide's steps only mean something while it's on.
		if not Tutorial.is_on(state) and way.any(func(deed): return deed[0] == "guide_at"):
			continue
		var far := how_far(state, way, stand)
		if far > best_far:
			best_far = far
			best = way
		lines.append(" and ".join(way.map(func(deed): return "%s (%s)" % [words(deed), progress(state, deed, stand)])))
	if best.is_empty():
		return {"words": "", "progress": "", "tip": ""}
	# The least done of the nearest way is what's shown.
	var least: Array = best[0]
	for deed: Array in best:
		if how_far(state, [deed], stand) < how_far(state, [least], stand):
			least = deed
	return {"words": words(least), "progress": progress(state, least, stand), "tip": "Opens when you:\n" + "\nor ".join(lines)}


# OPEN, NEXT or LATER for each of whats that shows in its tab, in the order they show: what's open, the next one to earn,
# then the rest of this chapter. Later chapters aren't shown.
const OPEN := ""
const NEXT := "next"
const LATER := "later"


# Things that open by the same deeds as the next one show as next too.
static func listed(state: Dictionary, whats: Array) -> Array:
	if not is_on(state):
		return whats.map(func(what): return [what, OPEN])
	var keys := THINGS.keys()
	# By place in THINGS, then as they came, so it's stable.
	var ranked := range(whats.size()).map(func(i): return [keys.find(whats[i]), i])
	ranked.sort_custom(func(one, other): return one[0] < other[0] or one[0] == other[0] and one[1] < other[1])
	var open := []
	var locked := []
	var chapter := int(state.get("chapter", 1))
	for rank: Array in ranked:
		var what: String = whats[rank[1]]
		if is_open(state, what):
			open.append([what, OPEN])
		elif THINGS[what].chapter <= chapter:
			var is_next: bool = locked.is_empty() or THINGS[what].get("any", []) == THINGS[locked[0][0]].get("any", [])
			locked.append([what, NEXT if is_next else LATER])
	return open + locked


# The chapter's name, with its number.
static func chapter_name(chapter: int) -> String:
	return "Chapter %d: %s" % [chapter, CHAPTERS[clampi(chapter, 1, CHAPTERS.size()) - 1].name]
