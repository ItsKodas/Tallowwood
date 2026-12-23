class_name Digging
extends RefCounted

# The host's side of the mine: getting people there and home again, the light they're lent, the rock they dig out, the lanterns they
# hang, and what they do to the slabs. All of it's in state.mine (see Slabs), the hill as Hill has it.

# What can be asked for in the mine besides Homestead.ANYWHERE. Each is refused from anywhere else.
const ACTIONS: Array[String] = ["slab_hit", "slab_chalk", "slab_start", "slab_off", "slab_wedge", "slab_loosen", "slab_strike", "dig", "lantern_hang", "lantern_take"]
const NOT_IN_MINE := "You're not in the mine."
const NEEDS_PICKAXE := "You need your pickaxe."
const NO_CRACK := "No crack from here. Walk round to the side."
const PRICE_MOVED := "It's $%d now. Have another look."
const TOO_HARD := "That's the front of the hill. Daylight's on the other side."
const NO_FURTHER := "That rock's too hard to dig. The hill goes no further."
# Over the slabs' own rock, once there's no slab there.
const SLABS_COME := "Slabs come up there. Dig somewhere else."
const HOLD_LIGHT := "%s are on it. Hold your light on it from the side to share it."

# How far off a tile of rock can be dug from, from its nearest edge, in tiles: about two from its middle.
const DIGS_WITHIN := 1.5
# How far round everyone underground the hill's made, in tiles: further than anyone can see by any light, or dig, before the next few seconds
# of it are there too. See _make_ahead.
const MADE_WITHIN := 24.0
# At most one blow this often each, in seconds. One that comes early, as the line catches up, counts against the next.
const BLOW_EVERY := 0.5
const BLOW_SLACK := 0.35
# Someone who does nothing at their wedges for this long lets go, so a friend can have a turn.
const QUIET := 20.0
# How often what's owed is looked at, in seconds.
const OWED_EVERY := 1.0

var _land: WeakRef
# Only the host keeps these. {name: true} for everyone past the mouth, to tell who's just stepped in, which way everyone faces, when
# whoever's at a slab last did something, and when they can next strike.
var _is_under := {}
var _facing := {}
var _did := {}
var _strikes_from := {}
# {face: {"n", "left", "right"}}: how long each side of a slab's had a light on it. See Slabs.lit_for.
var _lit_for := {}
# {name: where they were at the stop} for whoever the console sent here, to send them back.
var _came_from := {}
var _time := 0.0
var _until_owed := 0.0


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


# What someone in the mine asks for. Gives "" if it's done, or why not.
func request(name: String, action: String, args: Dictionary) -> String:
	if Homestead.where_of(_home().state, name) != Mine.IN_MINE:
		return NOT_IN_MINE
	if action == "slab_off":
		let_go_of_slab(name)
		return ""
	if action in ["dig", "lantern_hang", "lantern_take"]:
		return _on_rock(name, action, args)
	# Everything else says which slab it's for. One that's gone, or never was, is refused without a word.
	if not Homestead._are(args, {"face": TYPE_INT, "n": TYPE_INT}):
		return Homestead.NONSENSE
	var slab := Slabs.at(_home().state, args.face)
	if slab.is_empty() or slab.n != args.n:
		return Homestead.NONSENSE
	var too_far := _why_not_reach(name, args.face)
	if too_far != "":
		return too_far
	match action:
		"slab_hit":
			return _hit(name, args.face, slab)
		"slab_chalk":
			return _chalk(name, args.face, slab)
		"slab_start":
			return _start(name, args.face, slab)
	# The rest is for wedges, by whoever has theirs out here.
	if _home().state.mine.on.get(name, -1) != args.face or not args.get("spot") is int:
		return Homestead.NONSENSE
	match action:
		"slab_wedge":
			return _set_wedge(name, args.face, slab, args.spot)
		"slab_loosen":
			return _loosen(name, args.face, slab, args.spot)
		"slab_strike":
			return _strike(name, args.face, slab, args.spot, args.is_heavy, args.saw) if Homestead._are(args, {"is_heavy": TYPE_BOOL, "saw": TYPE_INT}) else Homestead.NONSENSE
	return Homestead.NONSENSE


func step(seconds: float) -> void:
	_time += seconds
	_lend_lights()
	_make_ahead()
	_bring_up_slabs()
	_see_cracks(seconds)
	_let_go_of_slabs()
	_until_owed -= seconds
	if _until_owed <= 0.0:
		_until_owed = OWED_EVERY
		_pay_owed()


# Which way someone faces, whenever they say where they are. See Session.
func face(name: String, facing: float) -> void:
	_facing[name] = facing


# Everyone here who's in the mine.
func people_in() -> Array:
	var home := _home()
	return home.connected().filter(func(name): return Homestead.where_of(home.state, name) == Mine.IN_MINE)


# Where someone is in the mine, in its own cells.
func spot_in(name: String) -> Vector2:
	return Mine.to_local(_home().spot_of(name))


# The lease on it, for the whole stop, by anyone. cost is what they were told it was, so nobody pays more than they said yes to.
func take_lease(name: String, cost: int) -> String:
	var home := _home()
	var why := Lease.why_not(home.state)
	if why != "":
		return why
	if cost != Lease.cost(home.state):
		return PRICE_MOVED % Lease.cost(home.state)
	home.today.lease = home.today.get("lease", 0) + cost
	home.change({"do": "money", "money": home.state.money - cost})
	home.change({"do": "mine", "field": "lease", "value": true, "by": name})
	return ""


# Straight into the yard, on a spot of their own, for the console. Everyone else comes in Wal's cab.
func send_in(name: String) -> void:
	var home := _home()
	if Homestead.where_of(home.state, name) == Town.STOP and home.has_spot(name):
		_came_from[name] = home.spot_of(name)
	var others := people_in().filter(func(other): return other != name and home.has_spot(other)).map(spot_in)
	home.send_to(name, Mine.IN_MINE, Mine.to_sim(Places.landing(Mine.IN_MINE, others, others.size())))


# Straight back to the stop, where they left it, or as near as there's room, for the console.
func send_home(name: String) -> void:
	var spot: Vector2 = _came_from.get(name, Plot.START_SPOTS[0])
	_came_from.erase(name)
	# Not back in the middle of the highway.
	if spot.y < Plot.ROAD_EDGE:
		spot.y = Rescue.LANDS
	_home().send_to(name, Town.STOP, Walking.way_out(spot, _home().in_the_way()))


# A hill nobody's dug, with a new slab on every face and today's lumps forgotten, for the host to try it again. What anyone's owed is
# still theirs. Everyone underground is put out in the yard first, as where they stand may be rock.
func start_afresh() -> void:
	var home := _home()
	for name in people_in():
		if home.has_spot(name) and Mine.is_underground(spot_in(name)):
			var others := people_in().filter(func(other): return other != name and home.has_spot(other)).map(spot_in)
			home.send_to(name, Mine.IN_MINE, Mine.to_sim(Places.landing(Mine.IN_MINE, others, others.size())))
	var number := randi()
	home.change({"do": "mine", "field": "hits", "value": {}})
	home.change({"do": "mine", "field": "number", "value": number})
	home.change({"do": "mine", "field": "hill", "value": Hill.start(number)})
	home.change({"do": "mine", "field": "old", "value": {}})
	home.change({"do": "mine", "field": "lanterns", "value": Lanterns.first()})
	home.change({"do": "mine", "field": "took", "value": {}})
	home.change({"do": "mine", "field": "on", "value": {}})
	for one in Mine.FACES.size():
		_show(one, Slabs.fresh(Slabs.next_n(home.state)), {"did": "fresh"})


# The rock.

# The next block of the hill that somebody's getting near, one a step, so there's never a wait for one: they're all made and sent long before
# anyone could see that far.
func _make_ahead() -> void:
	var home := _home()
	for name in people_in():
		if home.has_spot(name) and Mine.is_underground(spot_in(name)) and _make_one_near(spot_in(name), MADE_WITHIN):
			return


# One block within this many tiles of a spot, if there's one to make.
func _make_one_near(spot: Vector2, within: float) -> bool:
	var home := _home()
	var block: Variant = Hill.unmade_near(home.state.mine.hill, spot, within)
	if block == null:
		return false
	home.change({"do": "mine", "field": "hill", "block": block, "value": Hill.make(home.state.mine.number, block)})
	return true


# Digging out a tile, or hanging a lantern or taking one down. Each says which tile, by its cell.
func _on_rock(name: String, action: String, args: Dictionary) -> String:
	if not Homestead._are(args, {"cell": TYPE_VECTOR2I}):
		return Homestead.NONSENSE
	if Plot.far_from(spot_in(name), Rect2i(args.cell, Vector2i.ONE)) > DIGS_WITHIN + Homestead.REACH_SLACK:
		return Homestead.TOO_FAR
	match action:
		"dig":
			return _dig(name, args.cell)
		"lantern_hang":
			return _hang(name, args.cell, args.way) if Homestead._are(args, {"way": TYPE_INT}) else Homestead.NONSENSE
	return _take_down(name, args.cell)


# A swing at a tile. Everyone's swings at it add up. One that lands a moment after it's gone does nothing.
func _dig(name: String, cell: Vector2i) -> String:
	var home := _home()
	if not Carry.has_tool(home.state.people[name], Things.PICKAXE):
		return NEEDS_PICKAXE
	# They're made already, unless someone's just been put here and swung before the next step.
	while _make_one_near(Vector2(cell) + Vector2.ONE * 0.5, 1.0):
		pass
	var kind := Mine.kind(cell)
	if kind == Hill.FLOOR:
		return ""
	if not Mine.can_dig(cell):
		return why_not_dig(cell)
	if Lanterns.is_on(home.state, cell):
		return Lanterns.TAKE_DOWN_FIRST
	if not Mine.can_reach_into(spot_in(name), cell) or home.is_too_soon(name):
		return ""
	var hits: int = home.state.mine.hits.get(cell, 0) + 1
	if hits < Hill.SWINGS[kind]:
		home.change({"do": "mine", "field": "hits", "key": cell, "value": hits, "did": "dig", "by": name})
	else:
		var opened := Hill.opens(home.state.mine.hill, cell)
		var old := OldWorks.behind(home.state.mine.hill, cell)
		home.change({"do": "mine", "field": "hill", "key": cell, "was": kind, "breaks_in": opened.size() - 1, "old": old, "did": "dug", "by": name})
		_find_lanterns(old)
	return ""


# Why a tile of rock that can't be dug can't be.
static func why_not_dig(cell: Vector2i) -> String:
	if Mine.kind(cell) == Hill.SLAB:
		return SLABS_COME
	return TOO_HARD if cell.y >= Hill.ALL.end.y - Hill.MOUTH_BACK else NO_FURTHER


# The old lantern in a shaft that's just been broken into. From here on it's like any other, but dark.
func _find_lanterns(old: Dictionary) -> void:
	var home := _home()
	for cell: Vector2i in old:
		var one: Vector2i = old[cell]
		if one.x == OldWorks.LANTERN:
			# If it's the wall it hung on that was dug through, it's on the floor.
			var way := one.y + 1 if Mine.is_rock(cell + Plot.SIDES[one.y]) else Lanterns.STANDS
			home.change({"do": "mine", "field": "lanterns", "key": cell, "value": way + Lanterns.DARK, "did": "found"})


func _hang(name: String, cell: Vector2i, way: int) -> String:
	var home := _home()
	if way < 0 or way > Plot.SIDES.size():
		return Homestead.NONSENSE
	var why := Lanterns.why_not(home.state, cell, way)
	if why != "":
		return why
	var bag := home.carried(name)
	if Carry.count(bag, Lanterns.ITEM) <= 0:
		return Lanterns.NEEDS_ONE
	if not Mine.clear_line(spot_in(name), Vector2(cell) + Vector2.ONE * 0.5):
		return Homestead.BEHIND_WALL
	Carry.take(bag, Lanterns.ITEM, 1)
	home.set_carried(name, bag)
	home.change({"do": "mine", "field": "lanterns", "key": cell, "value": way, "did": "hung", "by": name})
	return ""


# Whoever takes one down has it. If a friend was quicker, there's nothing to say.
func _take_down(name: String, cell: Vector2i) -> String:
	var home := _home()
	if not home.state.mine.lanterns.has(cell):
		return ""
	if not Mine.clear_line(spot_in(name), Vector2(cell) + Vector2.ONE * 0.5):
		return Homestead.BEHIND_WALL
	var bag := home.carried(name)
	if Carry.put(bag, Lanterns.ITEM, 1) > 0:
		return home.no_room()
	home.set_carried(name, bag)
	home.change({"do": "mine", "field": "lanterns", "key": cell, "value": null, "did": "taken", "by": name})
	return ""


# The slabs.

# A slab as it is now, for everyone. news is what happened to it, for the pictures and sounds: {"did", "by"}, where did is "loose",
# "seen", "chalk", "wedge", "loosen", "strike", "break" or "fresh". A strike says its spot and what it's worth, and whether the slab groaned,
# and the last break who was "paid" what: {name: {item: how many}}.
func _show(on_face: int, slab: Dictionary, news: Dictionary) -> void:
	_home().change({"do": "mine", "field": "slabs", "key": on_face, "value": slab}.merged(news))


# With someone in the mine: the faces nobody's been to yet, two of each chamber's three with a slab and one on its way, and a new slab
# on any that's been bare for long enough.
func _bring_up_slabs() -> void:
	var home := _home()
	var slabs: Dictionary = home.state.mine.slabs
	if slabs.size() < Mine.FACES.size() and not people_in().is_empty():
		for one in Mine.FACES.size():
			if not slabs.has(one):
				var each := Mine.FACES.size() / Mine.CHAMBERS.size()
				var end: int = Mine.FACES[one].end
				var is_late: bool = one % each == posmod(int(home.state.number) + end, each)
				var n := Slabs.next_n(home.state)
				_show(one, Slabs.bare(n, _clock() + Slabs.AGAIN_IN) if is_late else Slabs.fresh(n), {})
	for one: int in slabs.keys():
		if slabs[one].back_at > 0.0 and _clock() >= slabs[one].back_at:
			_show(one, Slabs.fresh(Slabs.next_n(home.state)), {"did": "fresh"})


func _clock() -> float:
	return _home().state.get("cook_clock", 0.0)


func _why_not_reach(name: String, on_face: int) -> String:
	var about: Dictionary = Mine.FACES[on_face]
	if spot_in(name).distance_to(about.at) > Homestead.REACH + Homestead.REACH_SLACK:
		return Homestead.TOO_FAR
	return "" if Mine.clear_line(spot_in(name), about.at + about.out * Slabs.OFF_WALL) else Homestead.BEHIND_WALL


func _shape(on_face: int, slab: Dictionary) -> Dictionary:
	return Slabs.shape(_home().state, on_face, slab.n)


# A copy to change, with someone down as having helped.
static func _by(slab: Dictionary, name: String) -> Dictionary:
	var out := slab.duplicate(true)
	if not name in out.by:
		out.by.append(name)
	return out


# A swing of a pickaxe, at the loose rock on the front or what's come away.
func _hit(name: String, on_face: int, slab: Dictionary) -> String:
	var home := _home()
	if not Carry.has_tool(home.state.people[name], Things.PICKAXE):
		return NEEDS_PICKAXE
	var doing := Slabs.stage(slab, _shape(on_face, slab))
	if not doing in [Slabs.CLEAR, Slabs.BREAK] or home.is_too_soon(name):
		return ""
	var after := _by(slab, name)
	if doing == Slabs.CLEAR:
		after.loose += 1
		_show(on_face, after, {"did": "loose", "by": name})
		return ""
	after.left -= 1
	if after.left > 0:
		_show(on_face, after, {"did": "break", "by": name})
	else:
		_pay(name, on_face, after)
	return ""


# Once light's been on a stretch of crack for a moment it stays showing, for everyone, or it would go again as they walk up to mark it.
# Finding one doesn't count as helping by itself: a light passing by isn't work, and helping uses up someone's ore for the day.
func _see_cracks(seconds: float) -> void:
	var people := _where_all_are()
	if people.is_empty():
		return
	var state := _home().state
	for on_face in Mine.FACES.size():
		var slab := Slabs.at(state, on_face)
		if slab.is_empty():
			continue
		var about := _shape(on_face, slab)
		if Slabs.stage(slab, about) != Slabs.READ:
			continue
		var had: Dictionary = _lit_for.get(on_face, {})
		# One slow frame isn't a steady light.
		var now := Slabs.lit_for(had if had.get("n") == slab.n else {}, state, people, on_face, minf(seconds, 0.1))
		_lit_for[on_face] = now.merged({"n": slab.n})
		var new := range(about.stretches.size()).filter(func(i): return not slab.seen.has(i) and now[about.stretches[i].side] >= Slabs.SEEN_AFTER)
		if new.is_empty():
			continue
		var after := slab.duplicate(true)
		for i in new:
			after.seen[i] = true
		_show(on_face, after, {"did": "seen"})


# Whatever's been seen of the crack, by anyone's light, stays marked.
func _chalk(name: String, on_face: int, slab: Dictionary) -> String:
	var about := _shape(on_face, slab)
	if Slabs.stage(slab, about) != Slabs.READ:
		return ""
	var shows := Slabs.showing(slab)
	if shows.is_empty():
		return NO_CRACK
	var after := _by(slab, name)
	for i in shows:
		after.chalked[i] = true
	_thank_lights(on_face, after)
	_show(on_face, after, {"did": "chalk", "by": name, "marks": shows})
	return ""


# {name: {"at", "facing"}} for everyone in the mine, as Slabs.raked wants them.
func _where_all_are() -> Dictionary:
	var out := {}
	for name in people_in():
		if _home().has_spot(name):
			out[name] = {"at": spot_in(name), "facing": _facing.get(name, 0.0)}
	return out


# Someone gets their wedges out, or says they're still there. A blow's no good without this first.
func _start(name: String, on_face: int, slab: Dictionary) -> String:
	if not Slabs.stage(slab, _shape(on_face, slab)) in [Slabs.WEDGE, Slabs.STRIKE]:
		return Homestead.NONSENSE
	var state := _home().state
	var others := Slabs.on_it(state, on_face).filter(func(one): return one != name)
	if others.size() >= Slabs.AT_ONCE:
		return HOLD_LIGHT % TownWords.names(others)
	_did[name] = _time
	if state.mine.on.get(name, -1) != on_face:
		_home().change({"do": "mine", "field": "on", "key": name, "value": on_face})
	return ""


func let_go_of_slab(name: String) -> void:
	_did.erase(name)
	if _home().state.mine.on.has(name):
		_home().change({"do": "mine", "field": "on", "key": name, "value": null})


# Whoever's walked off, gone quiet, or has nothing left to do there lets go of their slab.
func _let_go_of_slabs() -> void:
	var state := _home().state
	for name: String in state.mine.on.keys():
		var on_face: int = state.mine.on[name]
		var slab := Slabs.at(state, on_face)
		var doing := "" if slab.is_empty() else Slabs.stage(slab, _shape(on_face, slab))
		if not doing in [Slabs.WEDGE, Slabs.STRIKE] or _time - _did.get(name, 0.0) > QUIET or not _home().has_spot(name) or _why_not_reach(name, on_face) != "":
			let_go_of_slab(name)


func _set_wedge(name: String, on_face: int, slab: Dictionary, spot: int) -> String:
	var about := _shape(on_face, slab)
	if spot < 0 or spot >= about.spots.size():
		return Homestead.NONSENSE
	_did[name] = _time
	# Already in, or there are enough: a friend was a moment quicker.
	if Slabs.stage(slab, about) != Slabs.WEDGE or Slabs.set_in(slab) >= about.wants or Slabs.wedge_at(slab, spot) >= 0:
		return ""
	var after := _by(slab, name)
	after.wedges.append({"spot": spot, "driven": 0, "jam": Slabs.JAMS if about.spots[spot].is_hollow else 0, "by": name})
	after.wedges.sort_custom(func(a, b): return a.spot < b.spot)
	_show(on_face, after, {"did": "wedge", "by": name, "spot": spot})
	return ""


# A click at a wedge stuck in a hollow. The last one has it out.
func _loosen(name: String, on_face: int, slab: Dictionary, spot: int) -> String:
	_did[name] = _time
	var i := Slabs.wedge_at(slab, spot)
	if i < 0 or slab.wedges[i].jam <= 0 or not _can_strike(name):
		return ""
	var after := slab.duplicate(true)
	after.wedges[i].jam -= 1
	if after.wedges[i].jam <= 0:
		after.wedges.remove_at(i)
	_show(on_face, after, {"did": "loosen", "by": name, "spot": spot})
	return ""


# saw is how deep the wedge was as they struck. If a friend's blow got in first and this one would now go wrong, it does nothing.
func _strike(name: String, on_face: int, slab: Dictionary, spot: int, is_heavy: bool, saw: int) -> String:
	_did[name] = _time
	var about := _shape(on_face, slab)
	var i := Slabs.wedge_at(slab, spot)
	if i < 0 or Slabs.stage(slab, about) != Slabs.STRIKE:
		return ""
	var worth := Slabs.HEAVY if is_heavy else Slabs.LIGHT
	var groans: bool = Slabs.blow(slab, about, i, worth).groans
	if groans and slab.wedges[i].driven != saw or not _can_strike(name):
		return ""
	var after := Slabs.struck(_by(slab, name), about, i, worth)
	if after.is_down:
		_thank_lights(on_face, after)
	_show(on_face, after, {"did": "strike", "by": name, "spot": spot, "worth": worth, "groaned": groans})
	return ""


# Whoever's light is on its crack as it's marked, or as it comes away, has helped with it too.
func _thank_lights(on_face: int, slab: Dictionary) -> void:
	var people := _where_all_are()
	for one: String in people:
		if not one in slab.by and Slabs.is_raking(_home().state, one, people[one], on_face, true):
			slab.by.append(one)


func _can_strike(name: String) -> bool:
	var from: float = _strikes_from.get(name, 0.0)
	if _time < from - BLOW_SLACK:
		return false
	_strikes_from[name] = maxf(from, _time) + BLOW_EVERY
	return true


# Paying for them.

# The last of it's broken up: the ore, and a stone, to everyone who helped, each up to their own limit today. What doesn't fit, or is
# for someone who's gone, is owed to them. A stone that doesn't fit isn't given.
func _pay(name: String, on_face: int, slab: Dictionary) -> void:
	var home := _home()
	var each := Slabs.SHORT if slab.is_short else Slabs.CLEAN
	var paid := {}
	for one: String in slab.by:
		if not home.state.people.has(one):
			continue
		var lumps := mini(each, Slabs.left_today(home.state, one))
		if lumps <= 0:
			continue
		var whose := Slabs.taker(home.state, one)
		var had := Slabs.A_DAY - Slabs.left_today(home.state, one)
		home.change({"do": "mine", "field": "took", "key": whose, "value": {"day": home.state.day, "lumps": had + lumps}})
		home.today.mined = home.today.get("mined", 0) + lumps
		var gets := {}
		var is_here: bool = home.state.people[one].here
		if is_here:
			var bag := home.carried(one)
			gets[Slabs.ORE] = lumps - Carry.put(bag, Slabs.ORE, lumps)
			gets["stone"] = Slabs.STONES - Carry.put(bag, "stone", Slabs.STONES)
			home.set_carried(one, bag)
		paid[one] = gets
		var over: int = lumps - gets.get(Slabs.ORE, 0)
		if over > 0:
			home.change({"do": "mine", "field": "owed", "key": one, "value": home.state.mine.owed.get(one, 0) + over})
	_show(on_face, Slabs.bare(slab.n, _clock() + Slabs.AGAIN_IN), {"did": "break", "by": name, "paid": paid})


# Whoever's in the game with room for it gets what they're owed, wherever they are.
func _pay_owed() -> void:
	var home := _home()
	for name: String in home.state.mine.owed.keys():
		if not home.state.people.get(name, {}).get("here", false):
			continue
		var bag := home.carried(name)
		var owed: int = home.state.mine.owed[name]
		var over := Carry.put(bag, Slabs.ORE, owed)
		if over < owed:
			home.set_carried(name, bag)
			home.change({"do": "mine", "field": "owed", "key": name, "value": over if over > 0 else null})


# Whoever's just stepped past the mouth has their light on, so nobody walks into the black with it off. Out again and back in, it's
# on again. In there it's theirs to put out.
func _lend_lights() -> void:
	var home := _home()
	var under := {}
	for name in people_in():
		if home.has_spot(name) and Mine.is_underground(spot_in(name)):
			under[name] = true
			if not _is_under.has(name) and not home.state.people[name].get("light_on", false):
				home.set_person(name, {"light_on": true})
	_is_under = under


# Someone's leaving the mine, however they go: they let go of the slab they're at, and the light they were lent goes out. One of
# their own stays as it is.
func let_go(name: String) -> void:
	var home := _home()
	_is_under.erase(name)
	_came_from.erase(name)
	_facing.erase(name)
	_strikes_from.erase(name)
	let_go_of_slab(name)
	var person: Dictionary = home.state.people.get(name, {})
	if person.get("light_on", false) and not Homestead.has_flashlight(person):
		home.set_person(name, {"light_on": false})


# Someone's gone from the game.
func forget(name: String) -> void:
	let_go(name)


# For someone back under a new name. What's in the shared state is People.rename's.
func rename(from: String, to: String) -> void:
	for list in [_is_under, _facing, _did, _strikes_from, _came_from]:
		People.rekey(list, from, to)


# The day's over. Everyone's home already (see Taxi.bring_everyone_home).
func end_of_day() -> void:
	for list in [_is_under, _facing, _did, _strikes_from, _came_from]:
		list.clear()
	# A new day's lumps are counted from nothing.
	for field in ["on", "took"]:
		if not _home().state.mine[field].is_empty():
			_home().change({"do": "mine", "field": field, "value": {}})
