class_name Christmas
extends RefCounted

# Christmas, every summer: from FROM to New Year's Eve there are lights and a tree in town, Bert has a few things in for it, and people
# wrap presents for each other. A crew can also call a late one, for a night, for anyone who was away.
#
# state.christmas is {presents: {id: present}, next, late, called, had, tally, last}. A present is {to, by, slot, on, day, at}: whose name's
# on it, who wrapped it ("" is the town), the slot as it was in their hands, the first day it can be opened, and the day it was
# wrapped, and when (Pages.now). Presents are the land's, not any one tree's, so they never go with a tree, and they wait for good.
# late is the day of the late Christmas that's coming, or on, or 0, and called the last year one was held for. had is {player: the last year
# they were left one by the town}, by name for someone with no id. tally is what's been done this year so far, and last what last year came to: see note and close.

const FROM := 12
const DAY := 25
const EVE := Seasons.LONG
const TREE := "christmas_tree"
# What Bert has in only while it's on.
const STOCK: Array[String] = TownStock.CHRISTMAS
# What the town leaves for everyone who's ever played here, every year. Never sold anywhere.
const FROM_THE_TOWN := "carved_kookaburra"
# How long the fireworks go for, in game hours, from midnight on New Year's Eve, or from LATE_AT on a late Christmas, when everyone's still up.
const GO_FOR := 1.0
const LATE_AT := 21.0
# How far ahead a late one can be, and how late in the day it can still be today.
const AHEAD := Seasons.LONG
const LATEST := 17.0
# How many can wait for one person from another, so a tree isn't a pantry.
const MOST_FROM_ONE := 3

const NOT_ON := "Presents get wrapped from Summer %d." % FROM
const NOT_YET := "Not till Christmas Day."
const NOT_YOURS := "That's got somebody else's name on it."
const ENOUGH := "%s has %d waiting from you already."
const NOTHING_HELD := "Hold what you want to wrap."
const FOR_YOU := "%s put a present under the tree for you."
const OPENED := "%s got %s from %s."
const OPENED_MINE := "You got %s from %s."
const THE_TOWN := "everyone in town"
const CALLED := "%s called a late Christmas for %s."
const CALLED_OFF := "%s called off the late Christmas."
const SENT := "%s put a present under the tree for %s."
const NO_LATE_YET := "There's been no Christmas here yet."
const HAD_LATE := "We've had this year's late Christmas."
const NOT_THEN := "It can be any day from now to %d days off, once Christmas is over." % AHEAD
const LATE_WORDS := "Our late Christmas. Presents, the lights in town, and fireworks at 9 pm."
# What the morning card says. The town's present is only spoken of while it's there.
const STARTS := "The Christmas lights are up in town, and Bert's got trees in."
const STARTS_MORE := "Presents get wrapped at a tree, and open from Summer %d." % DAY
const IS_DAY := "It's Christmas Day."
const WAITING := "There's a present for you, at the tree or the mailbox."
const PICK_A_DAY := "If somebody missed Christmas, pick a day in the Calendar for a late one."
const IS_EVE := "It's New Year's Eve. There'll be fireworks over the town at midnight."
const IS_LATE := "It's our late Christmas. There'll be fireworks over the town at 9 pm."


static func fresh() -> Dictionary:
	return {"presents": {}, "next": 1, "late": 0, "called": 0, "had": {}, "tally": {"built": {}, "parts": 0, "sold": {}, "made": {}}, "last": {}}


# A save from before it gets one, and a broken one's mended. A present that makes no sense is the only thing that's lost.
static func drop_bad(state: Dictionary) -> void:
	var was: Variant = state.get("christmas")
	var it := fresh()
	state.christmas = it
	if not was is Dictionary:
		return
	for field in ["next", "late", "called"]:
		if was.get(field) is int:
			it[field] = maxi(was[field], 0)
	if was.get("presents") is Dictionary:
		for id: Variant in was.presents:
			if id is int and id > 0 and _is_present(was.presents[id]):
				it.presents[id] = was.presents[id]
				it.next = maxi(it.next, id + 1)
	it.next = maxi(it.next, 1)
	for player: Variant in _dictionary(was.get("had")):
		if player is String and was.had[player] is int:
			it.had[player] = was.had[player]
	if was.get("tally") is Dictionary:
		if was.tally.get("parts") is int:
			it.tally.parts = maxi(was.tally.parts, 0)
		for item: Variant in _dictionary(was.tally.get("built")):
			if Things.BUILDS.has(item) and was.tally.built[item] is int:
				it.tally.built[item] = was.tally.built[item]
		for item: Variant in _dictionary(was.tally.get("sold")):
			if Things.ITEMS.has(item) and was.tally.sold[item] is int:
				it.tally.sold[item] = was.tally.sold[item]
		for item: Variant in _dictionary(was.tally.get("made")):
			if Things.ITEMS.has(item) and was.tally.made[item] is Array:
				it.tally.made[item] = was.tally.made[item].filter(func(by: Variant) -> bool: return by is String)
	var last: Variant = was.get("last")
	if last is Dictionary and last.get("year") is int and last.get("built") is int and last.get("notable") is Array and last.get("best") is String and last.get("many") is int and last.get("by") is Array:
		last.notable = last.notable.filter(func(what: Variant) -> bool: return Things.BUILDS.has(what))
		last.by = last.by.filter(func(by: Variant) -> bool: return by is String)
		if last.best == "" or Things.ITEMS.has(last.best):
			it.last = last


static func _dictionary(what: Variant) -> Dictionary:
	return what if what is Dictionary else {}


static func _is_present(one: Variant) -> bool:
	if not one is Dictionary or not one.get("to") is String or not one.get("by") is String or not one.get("on") is int or not one.get("day") is int or not one.get("at") is float:
		return false
	var slot: Variant = one.get("slot")
	return slot is Dictionary and slot.get("item") is String and Things.ITEMS.has(slot.item) and slot.get("count") is int and slot.count > 0


static func of(state: Dictionary) -> Dictionary:
	return state.get("christmas", {})


# When it's on.

# Whether that day's in the season of it, late ones aside.
static func is_time(state: Dictionary, day: int) -> bool:
	return day >= Seasons.began(state) and Seasons.of(day) == Seasons.SUMMER and Seasons.day_in(day) >= FROM


static func is_late(state: Dictionary, day: int) -> bool:
	return day > 0 and int(of(state).get("late", 0)) == day


# Whether it's on today: the lights are up in town, Bert has his things in, and presents get wrapped.
static func is_on(state: Dictionary) -> bool:
	var day := int(state.get("day", 1))
	return is_time(state, day) or is_late(state, day)


# Whether Bert has his things in: while it's on, and from when a late one's called, as what he sells comes the next morning.
static func is_sold(state: Dictionary) -> bool:
	return is_on(state) or int(of(state).get("late", 0)) > int(state.get("day", 1))


# The first day what's wrapped now can be opened.
static func opens(state: Dictionary) -> int:
	var day := int(state.day)
	return maxi(day, Seasons.day_on(Seasons.year(day), Seasons.SUMMER, DAY)) if is_time(state, day) else day


# How far through the fireworks it is, from 0 to 1, or -1 when there aren't any.
static func fireworks(state: Dictionary) -> float:
	var day := int(state.get("day", 1))
	var from := INF
	if is_time(state, day) and Seasons.day_in(day) == EVE:
		from = 24.0
	elif is_late(state, day):
		from = LATE_AT
	var gone: float = (float(state.get("hour", 0.0)) - from) / GO_FOR
	return gone if gone >= 0.0 and gone < 1.0 else -1.0


# The year whose Christmas Day was the last one here, or 0 for none yet.
static func last_year(state: Dictionary) -> int:
	var day := int(state.day)
	var in_year := Seasons.year(day)
	if day < Seasons.day_on(in_year, Seasons.SUMMER, DAY):
		in_year -= 1
	# An old save's seasons can begin after the day itself, but before New Year's Eve.
	return in_year if in_year > 0 and Seasons.day_on(in_year, Seasons.SUMMER, EVE) >= Seasons.began(state) else 0


# Why a late Christmas can't be on that day, or "". One already called can be moved, and 0 calls it off.
static func why_not_late(state: Dictionary, day: int) -> String:
	var today := int(state.day)
	# It can still be called off or moved on the day, in case it was a slip, till the fireworks go up.
	if is_late(state, today) and state.hour >= LATE_AT:
		return HAD_LATE
	if day == 0:
		return "" if int(of(state).get("late", 0)) != 0 else NOT_THEN
	if last_year(state) == 0:
		return NO_LATE_YET
	if int(of(state).get("called", 0)) >= last_year(state):
		return HAD_LATE
	if day < today or day == today and state.hour >= LATEST or day > today + AHEAD or is_time(state, day):
		return NOT_THEN
	return ""


# Presents.

# Whether one's for someone, by the name on it, or as the same player under another character's.
static func is_for(state: Dictionary, one: Dictionary, name: String) -> bool:
	return one.to == name or _is_same(state, one.to, name)


static func _is_same(state: Dictionary, one: String, other: String) -> bool:
	var player := Whose.id_of(state, one)
	return player != "" and state.get("people", {}).has(one) and player == Whose.id_of(state, other)


# The ids of what's waiting for someone, the first wrapped first.
static func waiting_for(state: Dictionary, name: String) -> Array:
	var all: Dictionary = of(state).get("presents", {})
	return all.keys().filter(func(id: int) -> bool: return is_for(state, all[id], name))


static func from(state: Dictionary, name: String) -> Array:
	var all: Dictionary = of(state).get("presents", {})
	return all.keys().filter(func(id: int) -> bool: return is_from(state, all[id], name))


# The same for who wrapped it.
static func is_from(state: Dictionary, one: Dictionary, name: String) -> bool:
	return one.by != "" and (one.by == name or _is_same(state, one.by, name))


static func can_open(state: Dictionary, one: Dictionary) -> bool:
	return int(state.day) >= one.on


# Whether there's something to open now.
static func has_one(state: Dictionary, name: String) -> bool:
	var all: Dictionary = of(state).get("presents", {})
	return all.values().any(func(one: Dictionary) -> bool: return can_open(state, one) and is_for(state, one, name))


# Everyone a name could go on: everybody who's ever played here but me, each player once.
static func names_for(state: Dictionary, me: String) -> Array:
	return _players(state).filter(func(name: String) -> bool: return name != me and not _is_same(state, name, me))


# A name for each player who's ever played here: the character they played last.
static func _players(state: Dictionary) -> Array:
	var out := []
	var seen := {}
	for name: String in state.get("people", {}):
		var player := Whose.id_of(state, name)
		if player == "":
			out.append(name)
		elif not seen.has(player):
			seen[player] = true
			var called := Whose.name_of(state, player)
			out.append(called if called != "" else name)
	return out


# On every PC, from Christmas morning to New Year's Eve and on a late Christmas: one from the town for every player who hasn't had that year's,
# whether they're here or not. Looked at each morning, when a late one's called for today, and when somebody comes.
static func town_leaves(to: Dictionary) -> void:
	var day := int(to.day)
	var it := of(to)
	var in_year := last_year(to)
	if it.is_empty() or in_year == 0 or not is_late(to, day) and not (is_time(to, day) and Seasons.day_in(day) >= DAY):
		return
	for name: String in _players(to):
		var player := Whose.id_of(to, name)
		var who := player if player != "" else name
		if it.had.get(who, 0) >= in_year:
			continue
		it.had[who] = in_year
		it.presents[it.next] = {"to": name, "by": "", "slot": {"item": FROM_THE_TOWN, "count": 1}, "on": day, "day": day, "at": Pages.now(to)}
		it.next += 1


# A slot that's been wrapped a while, as it comes out: as fresh as it went in.
static func unwrapped(one: Dictionary, state: Dictionary) -> Dictionary:
	var days: int = int(state.day) - int(one.day)
	var slot: Dictionary = one.slot.duplicate(true)
	for lot: Dictionary in [slot] + slot.get("more", []):
		if lot.has("day"):
			lot.day += days
		for until: String in ["off", "hot"]:
			if lot.has(until):
				lot[until] += Pages.now(state) - one.at
	return slot


# Where presents can be got at: any finished tree, or the mailbox, so nobody misses out with no tree up.
static func is_place(build: Variant) -> bool:
	return build is Dictionary and build.get("left", 0) <= 0 and build.what in [TREE, Mailbox.WHAT]


# What happens, on every PC.

static func apply(to: Dictionary, change: Dictionary) -> void:
	var it: Dictionary = to.christmas
	match change.do:
		"present":
			if change.present.is_empty():
				it.presents.erase(change.id)
			else:
				it.presents[change.id] = change.present
				it.next = maxi(it.next, change.id + 1)
		"late_christmas":
			it.late = change.day
			town_leaves(to)


# The year so far, from what everybody hears of: what was built, what was sold, and everyone who made any of each. Never who did most.
static func note(to: Dictionary, change: Dictionary) -> void:
	if not to.has("christmas"):
		return
	var tally: Dictionary = to.christmas.tally
	match change.do:
		"tap":
			var build: Dictionary = to.builds.get(change.id, {})
			if change.is_last and not build.is_empty() and not TownStock.is_town_build(build.what):
				tally.built[build.what] = tally.built.get(build.what, 0) + 1
		"sale":
			tally.sold[change.item] = tally.sold.get(change.item, 0) + int(change.many)
		"made_dish":
			_made(to, tally, change.dish, change.by)
		"fried":
			_made(to, tally, change.dish, change.down_by)
		"oven":
			if change.did == "take" and change.item != Ages.BURNT:
				_made(to, tally, change.item, change.get("baker", ""))
		"tended":
			if change.does == "pick":
				# Whoever planted it, as everywhere else.
				for item: String in change.gives:
					for player: String in change.get("planted_by", []):
						_by(tally, item, player)


static func _made(to: Dictionary, tally: Dictionary, item: String, by: Variant) -> void:
	_by(tally, item, Whose.id_of(to, by) if by is String else "")


static func _by(tally: Dictionary, item: String, player: String) -> void:
	var all: Array = tally.made.get_or_add(item, [])
	if player != "" and not player in all:
		all.append(player)


# The night's over: a late Christmas that was today has been, and on the last day of the year what the year came to is put away, for
# the morning card. to.day is still the day that's done, and report its report.
static func close(to: Dictionary, report: Dictionary) -> void:
	if not to.has("christmas"):
		return
	var it: Dictionary = to.christmas
	for what: String in report.get("built", {}):
		it.tally.parts += int(report.built[what])
	if it.late != 0 and it.late <= int(to.day):
		it.called = maxi(it.called, last_year(to))
		it.late = 0
	if int(to.day) % Seasons.YEAR != 0:
		return
	var tally: Dictionary = it.tally
	var kinds: Array = tally.built.keys()
	kinds.sort_custom(func(a: String, b: String) -> bool:
		var one: int = Things.BUILDS[a].get("hits", 0)
		var other: int = Things.BUILDS[b].get("hits", 0)
		return one > other or one == other and a < b)
	var best := ""
	for item: String in tally.sold:
		if best == "" or tally.sold[item] > tally.sold[best] or tally.sold[item] == tally.sold[best] and item < best:
			best = item
	it.last = {"year": Seasons.year(int(to.day)), "built": tally.built.values().reduce(func(sum: int, many: int) -> int: return sum + many, 0),
		"parts": tally.parts, "notable": kinds.slice(0, 3), "best": best, "many": tally.sold.get(best, 0), "by": tally.made.get(best, []).duplicate()}
	it.tally = fresh().tally


# Last year in a line or two, on the year's first morning, or [] with nothing to say.
static func year_lines(state: Dictionary) -> Array:
	var last: Dictionary = of(state).get("last", {})
	var day := int(state.day)
	if last.is_empty() or day % Seasons.YEAR != 1 or last.year != Seasons.year(day) - 1:
		return []
	var out := []
	var parts: int = last.get("parts", 0)
	# An old save only counts from when its seasons began.
	var since := "Last year" if Seasons.began(state) <= Seasons.day_on(last.year, Seasons.AUTUMN, 1) else "Since " + Seasons.words(Seasons.began(state))
	if last.built > 0:
		var said := since + " we put up %d thing%s" % [last.built, "" if last.built == 1 else "s"]
		if parts > 0:
			said = since + " we put up %d part%s of buildings and %d other thing%s" % [parts, "" if parts == 1 else "s", last.built, "" if last.built == 1 else "s"]
		var names: Array = last.notable.map(func(what: String) -> String: return _with_a(Things.BUILDS[what].name))
		out.append(said + (", %s among them." % FieldNotes.listed(names) if last.built > names.size() and not names.is_empty() else "."))
	elif parts > 0:
		out.append(since + " we put up %d part%s of buildings." % [parts, "" if parts == 1 else "s"])
	if last.best != "":
		# In the order of their names, so nobody's first.
		var names: Array = last.by.map(func(by: String) -> String: return Whose.name_of(state, by)).filter(func(name: String) -> bool: return name != "")
		names.sort()
		out.append("Our best seller was %s, with %d sold.%s" % [Promotion.said_words(last.best), last.many, " %s %s them." % [FieldNotes.listed(names), "grew" if Things.CROPS.has(last.best) else "made"] if not names.is_empty() else ""])
	return out


# On a year's first morning, once there's been a Christmas and there's anyone who could have missed it.
static func late_lines(state: Dictionary) -> Array:
	var day := int(state.day)
	return [PICK_A_DAY] if day % Seasons.YEAR == 1 and why_not_late(state, day) == "" and _players(state).size() > 1 else []


static func _with_a(name: String) -> String:
	var words := name.to_lower()
	return ("some " if words.ends_with("s") else "an " if words.left(1) in ["a", "e", "i", "o", "u"] else "a ") + words


# What's worth saying on the morning card: {icon, title, lines, short}, or {} on any other day.
static func morning_note(state: Dictionary, me: String) -> Dictionary:
	var day := int(state.day)
	var lines := []
	var icon := "wreath"
	if is_time(state, day):
		match Seasons.day_in(day):
			FROM:
				lines = [STARTS, STARTS_MORE]
			DAY:
				lines = [IS_DAY]
				icon = "present"
			EVE:
				lines = [IS_EVE]
				icon = "fireworks"
	elif is_late(state, day):
		lines = [IS_LATE]
	if lines.is_empty():
		return {}
	if has_one(state, me):
		lines.append(WAITING)
	return {"icon": icon, "title": Seasons.in_full(day), "lines": lines, "short": lines[0]}


# Someone's name is changed on every present: see People.rename.
static func rename(state: Dictionary, was: String, to: String) -> void:
	var had: Dictionary = of(state).get("had", {})
	if had.has(was):
		had[to] = had[was]
		had.erase(was)
	var all: Dictionary = of(state).get("presents", {})
	for id: int in all:
		for field in ["to", "by"]:
			if all[id][field] == was:
				all[id] = all[id].merged({field: to}, true)


# Someone the town only knew by name has an id now, as someone new does just after they arrive (Whose.met). If the town's left that player one this
# year for somebody else they play, the one it's just left them goes.
static func met(state: Dictionary, name: String, player: String) -> void:
	var it := of(state)
	if it.is_empty() or not it.had.has(name):
		return
	var by_name: int = it.had[name]
	it.had.erase(name)
	if it.had.get(player, 0) < by_name:
		it.had[player] = by_name
		return
	for id: int in it.presents.keys():
		if it.presents[id].to == name and it.presents[id].by == "" and it.presents[id].on == int(state.day):
			it.presents.erase(id)


# A player's id is changed on what they've made: see Whose.changed.
static func changed(state: Dictionary, was: String, player: String) -> void:
	var it := of(state)
	if it.is_empty():
		return
	if it.had.has(was):
		it.had[player] = maxi(it.had[was], it.had.get(player, 0))
		it.had.erase(was)
	for all: Array in it.tally.made.values() + [it.last.get("by", [])]:
		if was in all:
			all.erase(was)
			if not player in all:
				all.append(player)
