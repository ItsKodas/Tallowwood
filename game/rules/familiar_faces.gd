class_name FamiliarFaces
extends RefCounted

# The people who come back, in state.faces: {their number: {kind, visits, knows, own, had, due}}. kind is what they drive, and their
# look and name are kept in state.known. knows is {player's id (Whose): {n: visits that player was part of, and of those, made, served
# and built: how many they made or grew something for them, served them, or built where they sat}}. Once they've had something of a player's,
# knows has ate too, {item: visits they had one of theirs on} (Regulars._note_ate). own is whoever was promised them, or "". had is
# {item: visits they had it on}, and due when they're next coming, in hours, as due_in gives. The visit that made them one of these is
# their first.
# state.last_on is {player's id: when they last played, in real seconds}, and state.missed {player's id: {many, said, up, book}}: how many
# people had something of theirs while they were away, the last few things said about them, as {who, words}, and any levels they got to,
# as {trade: level}, and what Nadine has to tell them.

# A friend who's played in this long counts as one of who plays here.
const LATELY := 14.0 * 24.0 * 60.0 * 60.0
# How many there's room for, how many more for each friend who plays here, and the most.
const ROOM := 6
const EACH := 2
const MOST := 24
# The time they know someone by name, and the visit they've got a usual on.
const NAMES_AT := 3
const USUAL_AT := 5
# And how many of those they had it on.
const USUAL_HAD := 3
# The one everybody's promised knows them this many visits better than anyone, for whose they are. Never in what they say.
const OWN := 2
# Days until they're back, and the hours they turn up between.
const BACK_IN := Vector2i(1, 3)
const COMES := Vector2(7.0, 20.0)
# This many hours after they were due, with nothing here for them any more, they don't take up room or count as anyone's.
const LOST := 10.0 * 24.0
const MOST_SAID := 3
const DID := ["made", "served", "built"]
# How many of the things they've had of somebody's are named.
const MOST_ATE := 2

# The real time, in seconds, which checks can set.
static var clock := func() -> float: return Time.get_unix_time_from_system()


static func of(state: Dictionary, id: int) -> Dictionary:
	return state.get("faces", {}).get(id, {})


static func is_lately(state: Dictionary, player: String) -> bool:
	return state.get("last_on", {}).has(player) and clock.call() - state.last_on[player] < LATELY


static func room(state: Dictionary) -> int:
	return mini(ROOM + EACH * state.get("last_on", {}).keys().filter(func(one): return is_lately(state, one)).size(), MOST)


# How many take up room: not those who only know friends who've stopped playing, who'll be here if they start again, nor any who
# haven't found a thing they'd come for in a long while.
static func count(state: Dictionary) -> int:
	return state.get("faces", {}).values().filter(func(face): return not is_lost(state, face) and not best(state, face).is_empty()).size()


static func is_lost(state: Dictionary, face: Dictionary) -> bool:
	return hours(state) - face.due > LOST


# What they have most, the latest of any had as often, or "".
static func usual(face: Dictionary) -> String:
	var out := ""
	for item: String in face.had:
		if out == "" or face.had[item] >= face.had[out]:
			out = item
	return out


# How well they know a player.
static func knows(face: Dictionary, player: String) -> Dictionary:
	return face.get("knows", {}).get(player, {"n": 0, "made": 0, "served": 0, "built": 0})


# Whoever they know best, of those who've played lately: more than one if they're level, and nobody if none has.
static func best(state: Dictionary, face: Dictionary) -> Array:
	var out := []
	var most := 0
	for player: String in face.knows:
		if not is_lately(state, player):
			continue
		var n: int = face.knows[player].n + (OWN if face.own == player else 0)
		if n > most:
			out.clear()
			most = n
		if n == most:
			out.append(player)
	return out


# Whether somebody who comes back knows this player as well as they know anyone.
static func has_one(state: Dictionary, player: String) -> bool:
	return state.get("faces", {}).values().any(func(face): return not is_lost(state, face) and player in best(state, face))


# The number of everyone who's had something this player made in this trade and still comes, whoever's due soonest first.
static func theirs(state: Dictionary, player: String, trade: String) -> Array:
	var faces: Dictionary = state.get("faces", {})
	var ids := faces.keys().filter(func(id): return ate_of(faces[id], player, trade) and not is_lost(state, faces[id]))
	ids.sort_custom(func(a, b): return faces[a].due < faces[b].due or faces[a].due == faces[b].due and a < b)
	return ids


# Whether they've had something of a player's that goes with this trade. A save from before what they had was kept only knows how many times, so it goes with any.
static func ate_of(face: Dictionary, player: String, trade: String) -> bool:
	var known := knows(face, player)
	return known.made > 0 and (known.get("ate", {}).is_empty() or known.ate.keys().any(_goes_with.bind(trade)))


# Whether they've had something of a player's from the same trade as this. Wheat in a loaf doesn't count, as nobody'd say "Jo's again" of
# tomatoes for that.
static func has_had_like(face: Dictionary, player: String, item: String) -> bool:
	var ate: Dictionary = knows(face, player).get("ate", {})
	return ate.is_empty() or ate.keys().any(func(one): return Trades.of_item(one) == Trades.of_item(item))


static func _goes_with(item: String, trade: String) -> bool:
	# Whoever grew the wheat in what they had is known for that (Thanks.sold), though it carries no name itself.
	return (Trades.GROWER if item == "wheat" else Trades.of_item(item)) == trade


# What they've had of a player's in a trade, most often first: "Bag of hot chips x3, garden salad x1". Pastries that are called the same go
# together.
static func ate_words(face: Dictionary, player: String, trade: String) -> String:
	var known := knows(face, player)
	var ate: Dictionary = known.get("ate", {})
	if ate.is_empty():
		return "Had yours once" if known.made == 1 else "Had yours %d times" % known.made
	var times := {}
	for item: String in ate.keys().filter(_goes_with.bind(trade)):
		var called: String = Promotion.one_words(item) if Pastries.is_baked(item) else Things.some(item, 1).trim_prefix("1 ")
		times[called] = times.get(called, 0) + ate[item]
	var items := times.keys()
	items.sort_custom(func(a, b): return times[a] > times[b] or times[a] == times[b] and a < b)
	var said := items.slice(0, MOST_ATE).map(func(called): return "%s x%d" % [called, times[called]])
	if items.size() > MOST_ATE:
		said.append("and %s" % ("1 other thing" if items.size() == MOST_ATE + 1 else "%d other things" % (items.size() - MOST_ATE)))
	var out := ", ".join(said)
	return out.left(1).to_upper() + out.substr(1)


static func due_words(state: Dictionary, face: Dictionary) -> String:
	var days := int(face.due / 24.0) - int(state.day)
	if face.due <= hours(state):
		return "Any time now"
	return "Due today" if days <= 0 else "Due tomorrow" if days == 1 else "Due in %d days" % days


static func hours(state: Dictionary) -> float:
	return state.day * 24.0 + state.hour


static func due_in(state: Dictionary, luck: RandomNumberGenerator) -> float:
	return (state.day + luck.randi_range(BACK_IN.x, BACK_IN.y)) * 24.0 + luck.randf_range(COMES.x, COMES.y)


# A vehicle's place is only taken by one that parks as it does.
static func parks_as(kind: String) -> String:
	return "small" if kind in Traffic.USES_SPACES else kind


# What sorts of customer they could be: a hungry driver's always in something small.
static func sorts(face: Dictionary) -> Array:
	var has := usual(face)
	if has == "" or Dishes.is_dish(has) and parks_as(face.kind) != "small":
		return ["goods", "rest"]
	return ["meal"] if Dishes.is_dish(has) else ["goods"]


# A player goes by a new id (Whose.changed): all that's kept by the old one goes with them.
static func changed(to: Dictionary, from: String, player: String) -> void:
	for face: Dictionary in to.get("faces", {}).values():
		if face.own == from:
			face.own = player
		if face.knows.has(from):
			var was: Dictionary = face.knows[from]
			face.knows.erase(from)
			var now := knows(face, player).duplicate(true)
			for field: String in ["n"] + DID:
				now[field] = now.get(field, 0) + was.get(field, 0)
			for item: String in was.get("ate", {}):
				var ate: Dictionary = now.get_or_add("ate", {})
				ate[item] = ate.get(item, 0) + was.ate[item]
			# No more than they've been here.
			now.n = mini(now.n, face.visits)
			face.knows[player] = now
	var on: Dictionary = to.get("last_on", {})
	if on.has(from):
		on[player] = maxf(on[from], on.get(player, 0.0))
		on.erase(from)
	var missed: Dictionary = to.get("missed", {})
	if missed.has(from):
		var more: Dictionary = missed.get(player, {"many": 0, "said": []})
		var up := _ups(missed[from])
		var was_book: String = missed[from].get("book", "")
		for trade: String in _ups(more):
			up[trade] = maxi(more.up[trade], up.get(trade, 0))
		missed[player] = {"many": more.many + missed[from].many, "said": (missed[from].said + more.said).slice(-MOST_SAID)}
		if not up.is_empty():
			missed[player].up = up
		var book: String = more.get("book", was_book)
		if book != "":
			missed[player].book = book
		missed.erase(from)


# As a save's opened: whatever isn't what it should be goes, and a date that hasn't been yet is now.
static func drop_bad(state: Dictionary) -> void:
	var faces := {}
	var all: Variant = state.get("faces")
	for id in all if all is Dictionary else {}:
		var one: Variant = all[id]
		if not id is int or not one is Dictionary or not one.get("kind") in Traffic.KINDS or not one.get("knows") is Dictionary or not one.get("had") is Dictionary:
			continue
		var face := {"kind": one.kind, "visits": maxi(_whole(one.get("visits")), 1), "knows": {}, "own": one.own if one.get("own") is String else "", "had": {},
			"due": float(one.due) if one.get("due") is float or one.get("due") is int else 0.0}
		for player in one.knows:
			if player is String and one.knows[player] is Dictionary:
				var known := {"n": _whole(one.knows[player].get("n"))}
				for field in DID:
					known[field] = _whole(one.knows[player].get(field))
				var ate: Variant = one.knows[player].get("ate")
				for item in ate if ate is Dictionary else {}:
					if item is String and Things.ITEMS.has(item) and _whole(ate[item]) > 0:
						known.get_or_add("ate", {})[item] = _whole(ate[item])
				face.knows[player] = known
		for item in one.had:
			if item is String and (Things.ITEMS.has(item) or Dishes.is_dish(item)):
				face.had[item] = _whole(one.had[item])
		faces[id] = face
	state.faces = faces
	var on := {}
	all = state.get("last_on")
	for player in all if all is Dictionary else {}:
		if player is String and (all[player] is float or all[player] is int):
			on[player] = minf(all[player], clock.call())
	state.last_on = on
	var missed := {}
	all = state.get("missed")
	for player in all if all is Dictionary else {}:
		if player is String and all[player] is Dictionary:
			var said: Variant = all[player].get("said")
			missed[player] = {"many": _whole(all[player].get("many")), "said": (said if said is Array else []).filter(func(one): return one is Dictionary and one.get("who") is String and one.get("words") is String).slice(-MOST_SAID)}
			var up := _ups(all[player])
			if not up.is_empty():
				missed[player].up = up
			if all[player].get("book") is String and all[player].book != "":
				missed[player].book = all[player].book
	state.missed = missed


# The levels somebody reached while they were away (Regulars.note_level), {trade: level}, whatever isn't one left out.
static func _ups(missed: Dictionary) -> Dictionary:
	var out := {}
	var up: Variant = missed.get("up")
	for trade in up if up is Dictionary else {}:
		if Trades.NAMES.has(trade) and up[trade] is int and up[trade] > 1 and up[trade] <= Trades.MOST:
			out[trade] = up[trade]
	return out


static func _whole(value: Variant) -> int:
	return maxi(int(value), 0) if value is int or value is float else 0
