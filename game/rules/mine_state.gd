class_name MineState
extends RefCounted

# What's kept of the mine, and who gets what out of it. Nothing here ticks: see Digging for the host's side.
#
# state.mine is {"took": {player: {"day", "had": {ore: lumps}}}, "owed": {name: {ore: lumps}}, "owed_eggs": {name: [items]}, "on": {name: a deposit}, "number", "hill", "layers", "hits": {tile: how much of it's done},
# "lanterns": {tile: way}, "old": {tile: what}, "deposits": {tile: what's been done to it}, "lamp", "has_been", "heard", "has_cart", "opened", "done": {step: true}, "hook", "metals": {what: true}, "coal", "spare": [pickaxes], "landings": {tile: way}, "ride", "winding"}. Each tile's its cell. The hill's the rock itself, and
# number what it's made from (see Hill), layers which layer each of them's in (see Layers), hits how much each tile that's been started on has had (see Picks), which is never saved, lanterns are
# Lanterns', old is OldWorks' and deposits is Splitting's, each by its first tile. took is the lumps of each ore each player's had on which day,
# by Unlocks.player_of, or their name when that's empty. owed and owed_eggs are what didn't fit in someone's bag, and on is who's working at which
# deposit, which is never saved.
#
# lamp is whether somebody's lit the one at the mouth, has_been whether anyone's come out here in Wal's cab, which has the stop's free ride,
# heard whether anyone's heard Wal out there, which Copper's research waits for (has_heard), has_cart whether what was in the old cart's been had, opened whether the rocks have ever been cleared, so they never come back whatever happens to
# the hill, done is NextSteps', and hook is CrewHook's, which is never saved either. metals is Metals', coal is CoalCart's, spare is CrewHook's too, landings and ride are Landings' and winding is Winding's.

const ORE := "copper_ore"
# How many lumps of each ore each player gets in a day. They always get all of the deposit they're on, and what's over comes off tomorrow's.
const A_DAY := 12
const FIELDS: Array[String] = ["took", "owed", "owed_eggs", "on", "number", "hill", "layers", "hits", "lanterns", "old", "deposits", "lamp", "has_been", "heard", "has_cart", "opened", "done", "hook", "metals", "coal", "spare", "landings", "ride", "winding"]


# In the news as a save opens: one that had paid for a lease, and one whose hill couldn't be kept.
const NO_LEASE := "Nobody needs a lease for the mine any more. It takes a bronze pickaxe to dig in there now, and you've all got one."
const NEW_HILL := "The old tunnels in the mine are gone. There's a whole new hill to dig."
const LANTERNS_BACK := "The lanterns you'd hung in the mine are in a pile by where you start."


static func none() -> Dictionary:
	return {"took": {}, "owed": {}, "owed_eggs": {}, "on": {}, "number": 0, "hill": {}, "layers": {}, "hits": {}, "lanterns": {}, "old": {}, "deposits": {},
		"lamp": false, "has_been": false, "heard": false, "has_cart": false, "opened": false, "done": {}, "hook": {}, "metals": {}, "coal": {}, "spare": [], "landings": {}, "ride": {}, "winding": {}}


# Whether the mine's open: every rock's gone from the way in. It's all that says so, and it's never shut again.
static func is_open(state: Dictionary) -> bool:
	return Hill.is_mouth_open(state.get("mine", {}).get("hill", {}))


# Whether anyone from the stop's been out here and heard Wal. One's enough for everyone, and it stays so whoever leaves. Nobody opens it without
# having been.
static func has_heard(state: Dictionary) -> bool:
	var mine: Dictionary = state.get("mine", {})
	return mine.get("heard", false) or mine.get("opened", false)


# Whose lumps someone's are: their player's, or for whoever nobody knows, their name's. By what their work goes by (Whose), as friends who've
# each hosted share the first host's points.
static func taker(state: Dictionary, name: String) -> String:
	var player := Whose.id_of(state, name)
	return player if player != "" else name


# A player goes by a new id (Whose.changed), and what they've had today goes with them.
static func changed(to: Dictionary, from: String, player: String) -> void:
	var took: Dictionary = to.get("mine", {}).get("took", {})
	if from == player or not took.has(from):
		return
	var was: Dictionary = took[from]
	took.erase(from)
	if not took.has(player) or took[player].day < was.day:
		took[player] = was
	elif took[player].day == was.day:
		var had: Dictionary = took[player].had.duplicate()
		for ore: String in was.had:
			had[ore] = had.get(ore, 0) + was.had[ore]
		took[player] = {"day": was.day, "had": had}


# How many lumps of one ore someone's had today.
static func had_today(state: Dictionary, name: String, ore: String) -> int:
	var took: Dictionary = state.mine.took.get(taker(state, name), {})
	return took.had.get(ore, 0) if took.get("day") == state.day else 0


# How many more of it they can have today.
static func left_today(state: Dictionary, name: String, ore: String) -> int:
	return maxi(A_DAY - had_today(state, name, ore), 0)


# What everyone's had once the day's over: anything over A_DAY of any ore counts against the next.
static func carried_over(state: Dictionary) -> Dictionary:
	var out := {}
	for player: String in state.mine.took:
		var took: Dictionary = state.mine.took[player]
		var over := {}
		for ore: String in took.had if took.day == state.day else {}:
			if took.had[ore] > A_DAY:
				over[ore] = took.had[ore] - A_DAY
		if not over.is_empty():
			out[player] = {"day": state.day + 1, "had": over}
	return out


# On opening a save. One with no mine, or with one from before there were deposits in it, gets a new one here, with whatever lumps and owed
# ore it had. A stop that had paid for the lease, as the mine used to want, has the rocks gone already, and bronze for everyone who's played there.
# Anything that makes no sense goes. Nobody's at a deposit yet, no tile's half dug, and only today's lumps count. Gives how
# many lanterns people had hung in one that's gone, or -1 if there wasn't one.
static func drop_bad(state: Dictionary) -> int:
	var mine: Variant = state.get("mine")
	var hung := -1
	var out := none()
	out.number = int(state.get("number", 0))
	var had_lease := _had_lease(mine)
	var is_older: bool = not mine is Dictionary or mine.has("lease")
	if mine is Dictionary:
		if mine.get("number") is int:
			out.number = mine.number
		if mine.get("deposits") is Dictionary:
			out.hill = Hill.unpack(mine.get("hill"), out.number)
			out.layers = Hill.unpack_blocks(mine.get("layers"))
			out.lanterns = Lanterns.good(mine.get("lanterns"), out.hill)
			out.old = OldWorks.good(mine.get("old"), out.hill)
			for first: Variant in mine.deposits:
				if first is Vector2i and Deposits.is_first(Hill.kind_at(out.hill, first)) \
						and Splitting.is_sound(mine.deposits[first], Splitting.shape_of(out.number, first, Hill.kind_at(out.hill, first))):
					out.deposits[first] = mine.deposits[first]
		for field: String in ["lamp", "has_been", "heard", "has_cart", "opened"]:
			out[field] = mine.get(field) is bool and mine[field]
		out.done = NextSteps.good(mine.get("done"))
		out.metals = Metals.good(mine.get("metals"))
		out.coal = CoalCart.good(mine.get("coal"), out.hill)
		out.spare = CrewHook.good_spare(mine.get("spare"))
		out.landings = Landings.good(mine.get("landings"), out.hill)
		out.winding = Winding.good(mine.get("winding"), out.hill)
		if mine.get("took") is Dictionary:
			for player: Variant in mine.took:
				var took: Variant = mine.took[player]
				if player is String and took is Dictionary and took.get("day") is int and took.day == state.get("day"):
					# From before there was more than one ore, it was only ever copper.
					var had := _good_lumps(took.get("had", took.get("lumps")))
					if not had.is_empty():
						out.took[player] = {"day": took.day, "had": had}
		if mine.get("owed") is Dictionary:
			for name: Variant in mine.owed:
				var owed := _good_lumps(mine.owed[name])
				if name is String and not owed.is_empty():
					out.owed[name] = owed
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
		out.lanterns = Lanterns.first(had_lease or out.opened)
		out.layers = {}
		out.coal = {}
		out.landings = {}
		out.winding = {}
	Deposits.mend(out.hill)
	Layers.bring_over(out)
	if is_older and not had_lease:
		Hill.shut_mouth(out.hill, true)
		# Nobody's been in to light the ones that were there already.
		for cell: Vector2i in Lanterns.first():
			if out.lanterns.has(cell):
				out.lanterns[cell] = Lanterns.first()[cell]
	out.opened = out.opened or had_lease or Hill.is_mouth_open(out.hill)
	if out.opened:
		Hill.shut_mouth(out.hill, false)
	if had_lease:
		# They've been in and out of there for days.
		out.lamp = true
		out.has_been = true
		_all_have_bronze(state)
	# In a save from before the stop kept it, anyone he's told will do.
	out.heard = out.heard or state.get("people", {}).values().any(func(person: Variant) -> bool: return person is Dictionary and person.get("knows_mine") is bool and person.knows_mine)
	state.mine = out
	return hung


# {ore: lumps} out of a save, or a plain number of copper from before there was any other.
static func _good_lumps(saved: Variant) -> Dictionary:
	if saved is int:
		saved = {ORE: saved}
	var out := {}
	for ore: Variant in saved if saved is Dictionary else {}:
		if (ore in Deposits.ORES.values() or ore == CoalCart.ITEM) and saved[ore] is int and saved[ore] > 0:
			out[ore] = saved[ore]
	return out


# From when the mine wanted a lease there's always this, whether it was paid or not.
static func _had_lease(mine: Variant) -> bool:
	return mine is Dictionary and mine.get("lease") is bool and mine.lease


# What there is to say of that as the save opens. was is the mine as it was saved, and hung what drop_bad gave. A new hill's no news where nobody
# could have been in the old one.
static func opening_news(was: Variant, hung: int) -> Array[String]:
	var out: Array[String] = []
	if _had_lease(was):
		out.append(NO_LEASE)
	if hung >= 0 and was.get("opened", was.get("lease", true)):
		out.append(NEW_HILL)
	if hung > 0:
		out.append(LANTERNS_BACK)
	return out


# A bronze pickaxe for everyone who's ever played here, in their copper one's own place.
static func _all_have_bronze(state: Dictionary) -> void:
	var bronze := Bronze.done(Things.PICKAXE)
	for name: String in state.people:
		var person: Dictionary = state.people[name]
		person.knows_mine = true
		if Carry.count(person, bronze) > 0:
			continue
		var has_put := false
		for row: Variant in [person.get("bar"), person.get("pack")]:
			for i in row.size() if row is Array and not has_put else 0:
				if row[i] is Dictionary and row[i].get("item") == Things.PICKAXE:
					row[i] = {"item": bronze, "count": 1}
					has_put = true
					break
		if not has_put:
			Carry.put(person, bronze, 1)


# The one change for everything in state.mine, on every PC: {"do": "mine", "field": one of FIELDS, "key", "value"}. A null value takes
# that key out. With no key, value is the whole field. A tile dug out is {"field": "hill", "key": tile, "old"}, and opens any hollow it breaks
# into, with old what's in there (see OldWorks). A deposit that's gone is {"field": "hill", "gone": its first tile, "to"}: all of it's that kind of
# tile now, floor once it's been collected, or only rock. With "opens" it was the last of the rocks across the way in. A new block of the hill is {"field": "hill", "block", "value": its rock, "layers": which layer
# each of it's in}, for before anyone can see or dig that far, and a whole new one has the same for all of its blocks. What's changed on a deposit also says what did it, for the pictures and sounds:
# "did" is what (see Digging._show), "by" who, and the rest is Digging's to say.
static func apply(state: Dictionary, change: Dictionary) -> void:
	var mine: Dictionary = state.get_or_add("mine", none())
	if change.field == "hill":
		_apply_hill(mine, change)
		if not change.has("key") and not change.has("gone") and not change.has("block"):
			show_stops(mine)
	elif not change.has("key"):
		mine[change.field] = change.value.duplicate(true) if change.value is Dictionary or change.value is Array else change.value
	elif change.value == null:
		mine[change.field].erase(change.key)
	else:
		mine[change.field][change.key] = change.value.duplicate(true) if change.value is Dictionary else change.value
	if change.field in ["landings", "winding"]:
		show_stops(mine)


# Mine keeps where the cart stops too, for the arrow, and the shaft nobody walks over.
static func show_stops(mine: Dictionary) -> void:
	var winding: Dictionary = mine.get("winding", {})
	Mine.stops_at(Landings.tiles_of(mine.get("landings", {})), Winding.shaft_of(winding.at) if winding.has("at") else Rect2i())


# Mine keeps the hill too, for everything that asks what's rock.
static func _apply_hill(mine: Dictionary, change: Dictionary) -> void:
	if change.has("block"):
		mine.hill[change.block] = change.value.duplicate()
		mine.layers[change.block] = change.layers.duplicate()
		Mine.add_block(change.block, change.value, change.layers)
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
		mine.layers = change.layers.duplicate(true)
		# They were in the old one.
		mine.landings = {}
		mine.winding = {}
		Mine.use(mine.hill, mine.layers)
		return
	_open(mine, Hill.opens(mine.hill, change.key), change)
	if change.get("opens", false):
		mine.opened = true


static func _open(mine: Dictionary, opened: Array[Vector2i], change: Dictionary) -> void:
	# The rest of the winding house, if that's what's been broken into.
	for cell: Vector2i in change.get("also", []):
		if not cell in opened:
			opened.append(cell)
	for cell in opened:
		Hill.open_up(mine.hill, cell)
		mine.hits.erase(cell)
	mine.old.merge(change.get("old", {}))
	Mine.open_up(opened)
