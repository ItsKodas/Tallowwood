class_name MineState
extends RefCounted

# What's kept of the mine, and who gets what out of it. Nothing here ticks: see Digging for the host's side.
#
# state.mine is {"took": {player: {"day", "lumps"}}, "owed": {name: lumps}, "owed_eggs": {name: [items]}, "on": {name: a deposit}, "lease", "number", "hill", "hits": {tile: swings},
# "lanterns": {tile: way}, "old": {tile: what}, "deposits": {tile: what's been done to it}}. Each tile's its cell. The hill's the rock itself, and
# number what it's made from (see Hill), hits how many swings each tile that's been started on has had, which is never saved, lanterns are
# Lanterns', old is OldWorks' and deposits is Splitting's, each by its first tile. took is the lumps of copper each player's had on which day,
# by Unlocks.player_of, or their name when that's empty. owed and owed_eggs are what didn't fit in someone's bag, and on is who's working at which
# deposit, which is never saved.

const ORE := "copper_ore"
# How many lumps each player gets in a day. They always get all of the deposit they're on, and what's over comes off tomorrow's.
const A_DAY := 12
const FIELDS: Array[String] = ["took", "owed", "owed_eggs", "on", "lease", "number", "hill", "hits", "lanterns", "old", "deposits"]


static func none() -> Dictionary:
	return {"took": {}, "owed": {}, "owed_eggs": {}, "on": {}, "lease": false, "number": 0, "hill": {}, "hits": {}, "lanterns": {}, "old": {}, "deposits": {}}


# Whether something in someone's hands digs in the mine, and breaks up what's in it. This and has_digger are all that says so.
static func digs(item: String) -> bool:
	return Things.kind_of(item) == Things.PICKAXE


# Whether someone has anything on them that does.
static func has_digger(person: Dictionary) -> bool:
	return Carry.has_tool(person, Things.PICKAXE)


# Why nobody can get in yet, or "". It's all that says so.
static func why_not_in(state: Dictionary) -> String:
	return "" if Lease.is_held(state) else Lease.NEEDS


# Whose lumps someone's are: their player's, or for whoever has none, their name's.
static func taker(state: Dictionary, name: String) -> String:
	var player := Unlocks.player_of(state, name)
	return player if player != "" else name


# How many lumps someone's had today.
static func had_today(state: Dictionary, name: String) -> int:
	var took: Dictionary = state.mine.took.get(taker(state, name), {})
	return took.lumps if took.get("day") == state.day else 0


# How many more they can have today.
static func left_today(state: Dictionary, name: String) -> int:
	return maxi(A_DAY - had_today(state, name), 0)


# What everyone's had once the day's over: anything over A_DAY counts against the next.
static func carried_over(state: Dictionary) -> Dictionary:
	var out := {}
	for player: String in state.mine.took:
		var took: Dictionary = state.mine.took[player]
		if took.day == state.day and took.lumps > A_DAY:
			out[player] = {"day": state.day + 1, "lumps": took.lumps - A_DAY}
	return out


# On opening a save. One with no mine, or with one from before there were deposits in it, gets a new one here, with whatever lease, lumps and owed
# ore it had. Anything that makes no sense goes. Nobody's at a deposit yet, no tile's half dug, and only today's lumps count. Gives how
# many lanterns people had hung in one that's gone, or -1 if there wasn't one.
static func drop_bad(state: Dictionary) -> int:
	var mine: Variant = state.get("mine")
	var hung := -1
	var out := none()
	out.number = int(state.get("number", 0))
	if mine is Dictionary:
		if mine.get("number") is int:
			out.number = mine.number
		if mine.get("deposits") is Dictionary:
			out.hill = Hill.unpack(mine.get("hill"), out.number)
			out.lanterns = Lanterns.good(mine.get("lanterns"), out.hill)
			out.old = OldWorks.good(mine.get("old"), out.hill)
			for first: Variant in mine.deposits:
				if first is Vector2i and Deposits.is_first(Hill.kind_at(out.hill, first)) \
						and Splitting.is_sound(mine.deposits[first], Splitting.shape_of(out.number, first, Hill.kind_at(out.hill, first))):
					out.deposits[first] = mine.deposits[first]
		out.lease = mine.get("lease") is bool and mine.lease
		if mine.get("took") is Dictionary:
			for player: Variant in mine.took:
				var took: Variant = mine.took[player]
				if player is String and took is Dictionary and took.get("day") is int and took.day == state.get("day") and took.get("lumps") is int and took.lumps > 0:
					out.took[player] = took
		if mine.get("owed") is Dictionary:
			for name: Variant in mine.owed:
				if name is String and mine.owed[name] is int and mine.owed[name] > 0:
					out.owed[name] = mine.owed[name]
		if mine.get("owed_eggs") is Dictionary:
			for name: Variant in mine.owed_eggs:
				if name is String and mine.owed_eggs[name] is Array and mine.owed_eggs[name].all(func(item: Variant) -> bool: return item in ThunderEggs.items()):
					out.owed_eggs[name] = mine.owed_eggs[name]
	if out.hill.is_empty():
		if mine is Dictionary:
			hung = Lanterns.hung_in(mine.get("lanterns"))
		out.hill = Hill.start(out.number)
		out.old = {}
		out.deposits = {}
		out.lanterns = Lanterns.first()
	state.mine = out
	return hung


# The one change for everything in state.mine, on every PC: {"do": "mine", "field": one of FIELDS, "key", "value"}. A null value takes
# that key out. With no key, value is the whole field. A tile dug out is {"field": "hill", "key": tile, "old"}, and opens any hollow it breaks
# into, with old what's in there (see OldWorks). A deposit that's gone is {"field": "hill", "gone": its first tile, "to"}: all of it's that kind of
# tile now, floor once it's been collected, or only rock. A new block of the hill is {"field": "hill", "block", "value": its rock}, for before
# anyone can see or dig that far. What's changed on a deposit also says what did it, for the pictures and sounds:
# "did" is what (see Digging._show), "by" who, and the rest is Digging's to say.
static func apply(state: Dictionary, change: Dictionary) -> void:
	var mine: Dictionary = state.get_or_add("mine", none())
	if change.field == "hill":
		_apply_hill(mine, change)
	elif not change.has("key"):
		mine[change.field] = change.value.duplicate(true) if change.value is Dictionary else change.value
	elif change.value == null:
		mine[change.field].erase(change.key)
	else:
		mine[change.field][change.key] = change.value.duplicate(true) if change.value is Dictionary else change.value


# Mine keeps the hill too, for everything that asks what's rock.
static func _apply_hill(mine: Dictionary, change: Dictionary) -> void:
	if change.has("block"):
		mine.hill[change.block] = change.value.duplicate()
		Mine.add_block(change.block, change.value)
		return
	if change.has("gone"):
		var tiles := Plot.cells(Deposits.tiles(change.gone, Hill.kind_at(mine.hill, change.gone)))
		mine.deposits.erase(change.gone)
		if change.to == Hill.FLOOR:
			_open(mine, Hill.opens_with(mine.hill, tiles), change)
			return
		for cell in tiles:
			Hill.make_it(mine.hill, cell, change.to)
		Mine.make_plain(tiles)
		return
	if not change.has("key"):
		mine.hill = change.value.duplicate(true)
		Mine.use(mine.hill)
		return
	_open(mine, Hill.opens(mine.hill, change.key), change)


static func _open(mine: Dictionary, opened: Array[Vector2i], change: Dictionary) -> void:
	for cell in opened:
		Hill.open_up(mine.hill, cell)
		mine.hits.erase(cell)
	mine.old.merge(change.get("old", {}))
	Mine.open_up(opened)
