class_name Ingredients
extends RefCounted

# Who grew and baked what's in food, on the host. A dish has one grower's name on it and one baker's (marks), beside its Cook's, and
# whoever's been named least today goes on the next. Wheat and flour can't carry a name, so state.sheaves counts how much of each
# player's hasn't been sold yet, {player's id: {grade: sheaves}}, and they take turns at whatever's baked and sold (sheaves_sold).

# Some goes into sandwiches or the bin and never comes off the count, so no more than this is kept for anyone. Any over isn't counted.
const MOST_SHEAVES := 200
# How many sheaves are in each thing that's sold. Anything baked here has one.
const SHEAVES_IN := {"wheat": 1, "flour": 2}

# {player's id: plates with their name on today}, and the sheaves of theirs used today.
var _named := {}
var _used := {}
# {player's id: which turn they last had}, at being named, from any day.
var _last := {}

var _land: WeakRef


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


func new_day() -> void:
	_named.clear()
	_used.clear()


# Whose go on a lot of this many plates: {baked, grew}, each {by, what, grade}, or neither. took is what went in, {item: [records]}
# (Pockets.take), and maker whoever made it, as food's by has them.
func marks(took: Dictionary, maker: String, plates: int) -> Dictionary:
	var by_part := {}
	for item: String in took:
		for part: String in Trades.PARTS:
			if Trades.of_item(item) == Trades.PARTS[part]:
				for record: Dictionary in took[item]:
					by_part.get_or_add(part, []).append({"by": record.get("by", ""), "what": item, "grade": Trades.grade_of(record)})
	var out := {}
	for part: String in by_part:
		var one := pick(by_part[part], maker)
		if not one.is_empty():
			out[part] = one
			_named[one.by] = _named.get(one.by, 0) + plates
			_had_turn(one.by)
	return out


# Whose potatoes a fried batch is, of the marks on what went in. They were counted when they were cut, so it's only a turn.
func fried(all: Array, maker: String) -> Dictionary:
	var out := pick(all, maker)
	if not out.is_empty():
		_had_turn(out.by)
	return out


# Whose of these marks goes on: the player who's been named least today, and the maker only when it's nobody else's. Of theirs it's the
# first thing, the best of it. {} when it's no player's.
func pick(all: Array, maker: String) -> Dictionary:
	var state := _home().state
	var made_by := Whose.now(state, maker)
	var theirs := {}
	for one: Dictionary in all:
		var by := Whose.now(state, one.by)
		if by == "" or Whose.is_staff(by):
			continue
		if not theirs.has(by):
			theirs[by] = one.merged({"by": by}, true)
		elif theirs[by].what == one.what:
			theirs[by].grade = maxi(theirs[by].grade, one.grade)
	var by := _next(theirs.keys(), made_by, _named)
	return theirs.get(by, {})


# Of these players, whoever has had the fewest today, or whose turn was longest ago when that's the same, and last of all the maker. ""
# for none.
func _next(players: Array, maker: String, had: Dictionary) -> String:
	var out := ""
	for player: String in players:
		var fewer: int = had.get(player, 0) - had.get(out, 0)
		if out == "" or out == maker or player != maker and (fewer < 0 or fewer == 0 and _last.get(player, 0) < _last.get(out, 0)):
			out = player
	return out


func _had_turn(player: String) -> void:
	_last[player] = _last.values().reduce(func(most, one): return maxi(most, one), 0) + 1


# This many sheaves came off each of these soils, as they were before, of any that's wheat somebody planted.
func picked(soils: Array, each: int, is_by_staff := false) -> void:
	var state := _home().state
	var now := {}
	for soil: Dictionary in soils:
		if soil.get("what", "") != "wheat":
			continue
		var mark := Trades.mark(state, soil.get("by", ""), Trades.GROWER, Garden.care(soil, state.day, is_by_staff))
		if not mark.has("by") or Whose.is_staff(mark.by):
			continue
		var has: Dictionary = now.get_or_add(mark.by, state.get("sheaves", {}).get(mark.by, {}).duplicate())
		var room: int = MOST_SHEAVES - has.values().reduce(func(sum, one): return sum + one, 0)
		if room > 0:
			has[mark.grade] = has.get(mark.grade, 0) + mini(each, room)
	for player: String in now:
		if now[player] != state.get("sheaves", {}).get(player, {}):
			_home().change({"do": "sheaves", "player": player, "has": now[player]})


# These were sold, so the wheat in them comes off the count, a sheaf at a time from whoever's next. Gives the first, as {by, what, grade}, or {}.
# Only what's baked here has our wheat in it.
func sheaves_sold(item: String, took: Array) -> Dictionary:
	var out := {}
	for record: Dictionary in took:
		var in_it: int = SHEAVES_IN.get(item, 1 if Baking.is_home(item) and Ages.is_home(record) else 0)
		for i in in_it * int(record.get("count", 1)):
			var one := _sheaf(Whose.now(_home().state, record.get("by", "")))
			if one.is_empty():
				return out
			# Only the one who's named has had a turn.
			if out.is_empty():
				out = one
				_had_turn(one.by)
	return out


func _sheaf(maker: String) -> Dictionary:
	var all: Dictionary = _home().state.get("sheaves", {})
	var by := _next(all.keys(), maker, _used)
	if by == "":
		return {}
	var has: Dictionary = all[by].duplicate()
	var grade: int = has.keys().max()
	has[grade] -= 1
	if has[grade] <= 0:
		has.erase(grade)
	_used[by] = _used.get(by, 0) + 1
	_home().change({"do": "sheaves", "player": by, "has": has})
	return {"by": by, "what": "wheat", "grade": grade}


# On every PC.
static func apply(to: Dictionary, change: Dictionary) -> void:
	if change.has.is_empty():
		to.get_or_add("sheaves", {}).erase(change.player)
	else:
		to.get_or_add("sheaves", {})[change.player] = change.has


# A player goes by a new id (Whose.changed).
static func changed(to: Dictionary, from: String, player: String) -> void:
	var all: Dictionary = to.get("sheaves", {})
	if from == player or not all.has(from):
		return
	var has: Dictionary = all.get(player, {}).duplicate()
	for grade: int in all[from]:
		has[grade] = has.get(grade, 0) + all[from][grade]
	all.erase(from)
	all[player] = has


# As a save's opened: whatever isn't what it should be goes.
static func drop_bad(state: Dictionary) -> void:
	var out := {}
	var all: Variant = state.get("sheaves")
	for player in all if all is Dictionary else {}:
		if not player is String or player == "" or not all[player] is Dictionary:
			continue
		for grade in all[player]:
			var many: Variant = all[player][grade]
			if grade is int and Trades.WORDS.has(grade) and many is int and many > 0:
				out.get_or_add(player, {})[grade] = mini(many, MOST_SHEAVES)
	state.sheaves = out
