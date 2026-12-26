class_name Digging
extends RefCounted

# The host's side of the mine: getting people there and home again, the light they're lent, the rocks across the way in, the rock they dig out,
# the lanterns they light and hang, the deposits they split, and the pickaxe on the crew's hook. All of it's in state.mine (see MineState), the hill as Hill has it.

# What can be asked for in the mine besides Homestead.ANYWHERE. Each is refused from anywhere else.
const ACTIONS: Array[String] = ["ore_start", "ore_off", "ore_wedge", "ore_loosen", "ore_strike", "ore_collect", "dig", "lantern_hang", "lantern_take", "lantern_light", "lamp_light", "cart_take",
	"hook_take", "hook_put", "hook_leave", "hook_have", "landing_build", "cart_ride", "wheel_push", "ore_send", "bench_sit"]
const NOT_IN_MINE := "You're not in the mine."
const NEEDS_PICKAXE := "You need your pickaxe."
# A pickaxe at rock that wants a better one.
const TOO_SOFT := "Too hard for %s."
const CART_EMPTY := "There's nothing left in it."
const TOO_HARD := "That's the front of the hill. Daylight's on the other side."
# The same from out in the yard, while the rocks are there and once they've gone.
const WAY_IN_BLOCKED := "That's solid. The way in's through the rocks."
const WAY_IN := "That's solid. The way in's between the timbers."
const NO_FURTHER := "That rock's too hard to dig. The hill goes no further."
# At a deposit, by what there is to do there next.
const NOT_BY_PICKAXE := {
	Splitting.READ: "A pickaxe won't dig that. Run your light along it to find its crack.",
	Splitting.WEDGE: "A pickaxe won't dig that. Set wedges in its crack to split it.",
	Splitting.STRIKE: "A pickaxe won't dig that. Strike the wedges to split it.",
}
const NO_ROOM_AT_IT := "%s are on it. There's no room for another."
# With nobody who's helped having any lumps left for today.
const HAD_YOURS := "You've had your %d lumps of %s today. Somebody who hasn't has to start this one."
const ALL_HAD_THEIRS := "Everyone who helped has had their %d lumps of %s today. It'll keep till tomorrow."

# How far off a tile of rock can be dug from, from its nearest edge, in tiles: about two from its middle.
const DIGS_WITHIN := 1.5
# How far round everyone underground the hill's made, in tiles: further than anyone can see by any light, or dig, before the next few seconds
# of it are there too. See _make_ahead.
const MADE_WITHIN := 24.0
# Somebody this near rock that isn't made yet can't wait for it.
const MADE_NOW_WITHIN := 9.0
# At most one blow this often each, in seconds. One that comes early, as the line catches up, counts against the next.
const BLOW_EVERY := 0.5
const BLOW_SLACK := 0.35
# Someone who does nothing at their wedges for this long lets go, so a friend can have a turn.
const QUIET := 20.0
# What a thunder egg that's smashed is worth: this much of this.
const GRAVEL := "gravel"
const GRAVELS := 2
# What one of the rocks across the way in gives whoever has the last of it down, as a boulder does. The mine's ground has nowhere to put what
# doesn't fit, so that's lost.
const ROCK_GIVES := {"stone": 6, "gravel": 4}
# What's in the old cart, once for each stop.
const CART_LUMPS := 3
# How often what's owed is looked at, in seconds.
const OWED_EVERY := 1.0

var _land: WeakRef
# Only the host keeps these. {name: true} for everyone past the mouth, to tell who's just stepped in, which way everyone faces, what's in their
# hands, when whoever's at a deposit last did something, and when they can next strike.
var _is_under := {}
var _facing := {}
var _held := {}
var _did := {}
var _strikes_from := {}
# {a deposit: {third: seconds}}: how long there's been a light on each third of its crack that nobody's found yet.
var _lit_for := {}
# The block that's being made on another thread, or {}: {"block", "number", "task", "made": [its rock and its layers, once it's done]}.
var _making := {}
# When whoever's turning the old wheel can next push it, and {where a cart's being got into: seconds until it's off, or has got there}.
var _pushes_from := {}
var _carts := {}
# {a tile of coal: [whoever's swung at it]}, so everyone who helped with it gets their share of the cart, and not only the last.
var _on_coal := {}
# {name: where they were at the stop} for whoever the console sent here, to send them back.
var _came_from := {}
var _time := 0.0
var _until_owed := 0.0


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and not _making.is_empty():
		WorkerThreadPool.wait_for_task_completion(_making.task)


# What someone in the mine asks for. Gives "" if it's done, or why not.
func request(name: String, action: String, args: Dictionary) -> String:
	if Homestead.where_of(_home().state, name) != Mine.IN_MINE:
		return NOT_IN_MINE
	if action == "ore_off":
		let_go_of_deposit(name)
		return ""
	if _home().is_seated(name) and action != "bench_sit":
		return Homestead.GET_UP_FIRST
	if action in ["dig", "lantern_hang", "lantern_take", "lantern_light"]:
		return _on_rock(name, action, args)
	match action:
		"lamp_light":
			return _light_lamp(name)
		"cart_take":
			return _empty_cart(name)
		"hook_take":
			return _borrow(name)
		"hook_put":
			if CrewHook.is_lent_to(_home().state, name):
				_put_back(false)
			return ""
		"hook_leave", "hook_have":
			return _pass_on(name, action == "hook_leave")
		"landing_build":
			return _build_landing(name, args.first, args.way) if Homestead._are(args, {"first": TYPE_VECTOR2I, "way": TYPE_INT}) else Homestead.NONSENSE
		"cart_ride":
			return _get_in_cart(name, args.to) if Homestead._are(args, {"to": TYPE_VECTOR2I}) else Homestead.NONSENSE
		"wheel_push":
			return _push_wheel(name)
		"bench_sit":
			return _sit(name, args.stop, args.place) if Homestead._are(args, {"stop": TYPE_VECTOR2I, "place": TYPE_INT}) else Homestead.NONSENSE
		"ore_send":
			return _home().miners.send_up(name, Landings.at(_home().state, spot_in(name), Landings.GETS_IN + Homestead.REACH_SLACK))
	# Everything else says which deposit it's for. One that's gone, or never was, is refused without a word.
	if not Homestead._are(args, {"first": TYPE_VECTOR2I}) or Mine.deposit_at(args.first) != args.first:
		return Homestead.NONSENSE
	var first: Vector2i = args.first
	var too_far := _why_not_reach(name, first)
	if too_far != "":
		return too_far
	var work := Splitting.at(_home().state, first)
	match action:
		"ore_collect":
			return _collect(name, first, work)
		"ore_start":
			return _start(name, first, work)
	# The rest is for wedges, by whoever has theirs out here.
	if _home().state.mine.on.get(name, Mine.NOWHERE) != first or not args.get("spot") is int:
		return Homestead.NONSENSE
	match action:
		"ore_wedge":
			return _set_wedge(name, first, work, args.spot)
		"ore_loosen":
			return _loosen(name, first, work, args.spot)
		"ore_strike":
			return _strike(name, first, work, args.spot, args.is_heavy, args.saw) if Homestead._are(args, {"is_heavy": TYPE_BOOL, "saw": TYPE_INT}) else Homestead.NONSENSE
	return Homestead.NONSENSE


func step(seconds: float) -> void:
	_time += seconds
	_light_up()
	_make_ahead()
	_find_cracks(seconds)
	_let_go_of_deposits()
	look_at_hook()
	_step_carts(seconds)
	_until_owed -= seconds
	if _until_owed <= 0.0:
		_until_owed = OWED_EVERY
		_pay_owed()
		_look_at_steps()
		_look_at_metals()


# Which way someone faces and what's in their hands, whenever they say where they are. See Session.
func face(name: String, facing: float, held := "") -> void:
	_facing[name] = facing
	_held[name] = held


func held_by(name: String) -> String:
	return _held.get(name, "")


# Everyone here who's in the mine.
func people_in() -> Array:
	var home := _home()
	return home.connected().filter(func(name): return Homestead.where_of(home.state, name) == Mine.IN_MINE)


# Where someone is in the mine, in its own cells.
func spot_in(name: String) -> Vector2:
	return Mine.to_local(_home().spot_of(name))


# Straight into the yard, on a spot of their own, for the console. Everyone else comes in Wal's cab.
func send_in(name: String) -> void:
	var home := _home()
	leaves_from(name)
	var others := people_in().filter(func(other): return other != name and home.has_spot(other)).map(spot_in)
	home.send_to(name, Mine.IN_MINE, Mine.to_sim(Places.landing(Mine.IN_MINE, others, others.size())))


# Remembers where someone at the stop is, for send_home, before the console takes them off somewhere.
func leaves_from(name: String) -> void:
	var home := _home()
	if Homestead.where_of(home.state, name) == Town.STOP and home.has_spot(name):
		_came_from[name] = home.spot_of(name)


# Straight back to the stop, where they left it, or as near as there's room, for the console.
func send_home(name: String) -> void:
	var spot: Vector2 = _came_from.get(name, Plot.START_SPOTS[0])
	# Not back in the middle of the highway.
	if spot.y < Plot.ROAD_EDGE:
		spot.y = Rescue.LANDS
	_home().send_to(name, Town.STOP, Walking.way_out(spot, _home().in_the_way()))


# Somebody's first ride out here has got there, so that was the free one.
func someone_came() -> void:
	if not _home().state.mine.has_been:
		_home().change({"do": "mine", "field": "has_been", "value": true})


# Whatever's next about the rocks, as anyone does it. Once they're gone nobody asks.
func _look_at_steps() -> void:
	var home := _home()
	if MineState.is_open(home.state):
		return
	var done := NextSteps.now_done(home.state)
	if done != NextSteps.done(home.state):
		home.change({"do": "mine", "field": "done", "value": done})


# Anyone who's right up against rock that's too hard for bronze has the stop after iron, and the first of them to have any on them at the stop has
# brought it home, which opens what it makes (see Metals).
func _look_at_metals() -> void:
	var home := _home()
	if not Metals.has(home.state, Metals.RUST) and not Metals.is_home(home.state):
		for name: String in people_in():
			if home.has_spot(name) and _is_by_rust(Vector2i(spot_in(name).floor())):
				home.change({"do": "mine", "field": "metals", "key": Metals.RUST, "value": true})
				break
	if not Metals.is_home(home.state):
		for name: String in home.connected():
			if Homestead.where_of(home.state, name) == Town.STOP and Carry.count(home.state.people[name], Metals.ORE) > 0:
				home.change({"do": "mine", "field": "metals", "key": Metals.IRON, "value": true, "did": "metal", "by": name})
				break


static func _is_by_rust(cell: Vector2i) -> bool:
	return Plot.cells(Rect2i(cell - Vector2i.ONE, Vector2i.ONE * 3)).any(func(one: Vector2i) -> bool: return Mine.layer(one) == Layers.RUST and Mine.is_rock(one))


# The rocks across the way in, gone at once, for the console.
func open_mouth(name: String) -> void:
	for cell in Mine.mouth():
		if Mine.is_fallen(cell):
			_open_rock(name, cell, {})


# A hill nobody's dug, as it all was before anyone came, with today's lumps forgotten, for the host to try it again. What anyone's owed is
# still theirs. Everyone underground, or right in front of the way in, is put out in the yard first, as where they stand may be rock.
func start_afresh() -> void:
	var home := _home()
	home.fading.wake_all()
	for name in people_in():
		if home.has_spot(name) and spot_in(name).y < Mine.MOUTH_Y + 1.0 + Walking.ELBOW:
			var others := people_in().filter(func(other): return other != name and home.has_spot(other)).map(spot_in)
			home.send_to(name, Mine.IN_MINE, Mine.to_sim(Places.landing(Mine.IN_MINE, others, others.size())))
	var number := randi()
	var hill := Hill.start(number)
	home.change({"do": "mine", "field": "hits", "value": {}})
	home.change({"do": "mine", "field": "on", "value": {}})
	home.change({"do": "mine", "field": "deposits", "value": {}})
	home.change({"do": "mine", "field": "number", "value": number})
	home.change({"do": "mine", "field": "hill", "value": hill, "layers": Layers.for_hill(number, hill)})
	home.change({"do": "mine", "field": "old", "value": {}})
	home.change({"do": "mine", "field": "lanterns", "value": Lanterns.first()})
	home.change({"do": "mine", "field": "took", "value": {}})
	home.change({"do": "mine", "field": "hook", "value": {}})
	home.change({"do": "mine", "field": "done", "value": {}})
	home.change({"do": "mine", "field": "metals", "value": {}})
	home.change({"do": "mine", "field": "coal", "value": {}})
	home.change({"do": "mine", "field": "ride", "value": {}})
	_carts.clear()
	_on_coal.clear()
	for field: String in ["lamp", "has_been", "heard", "has_cart", "opened"]:
		home.change({"do": "mine", "field": field, "value": false})
	for name: String in home.state.people:
		if home.state.people[name].get("knows_mine", false) or home.state.people[name].get("heard_of_mine", false):
			home.set_person(name, {"knows_mine": false, "heard_of_mine": false})


# The rock.

# The next block of the hill that somebody's getting near, one at a time, on another thread, so nobody's game waits for one. They're all made
# and sent long before anyone could see that far, but if somebody's got right up to one, it's waited for.
func _make_ahead() -> void:
	var home := _home()
	var spots := people_in().filter(func(name): return home.has_spot(name) and Mine.is_underground(spot_in(name))).map(spot_in)
	if not _making.is_empty():
		var is_near := spots.any(func(spot: Vector2) -> bool: return Plot.far_from(spot, Rect2i(_making.block * Hill.BLOCK, Vector2i.ONE * Hill.BLOCK)) <= MADE_NOW_WITHIN)
		if not is_near and not WorkerThreadPool.is_task_completed(_making.task):
			return
		_have_made()
	for spot: Vector2 in spots:
		var block: Variant = Hill.unmade_near(home.state.mine.hill, spot, MADE_WITHIN)
		if block != null:
			_start_making(block)
			return


func _start_making(block: Vector2i) -> void:
	var number: int = _home().state.mine.number
	# The other thread only ever touches this, and nothing here does till it's done.
	var made := []
	var task := WorkerThreadPool.add_task(func() -> void: made.append_array([Hill.make(number, block), Layers.make(number, block)]))
	_making = {"block": block, "number": number, "task": task, "made": made}


# The one that was being made is done, or will be in a moment. If it's for another hill by now it's no use.
func _have_made() -> void:
	var home := _home()
	var made := _making
	_making = {}
	WorkerThreadPool.wait_for_task_completion(made.task)
	if made.number == home.state.mine.number and not home.state.mine.hill.has(made.block):
		home.change({"do": "mine", "field": "hill", "block": made.block, "value": made.made[0], "layers": made.made[1]})


# Makes everything within this many tiles of a spot now, if there's any that isn't yet.
func _make_all_near(spot: Vector2, within: float) -> void:
	var home := _home()
	if Hill.unmade_near(home.state.mine.hill, spot, within) != null and not _making.is_empty():
		_have_made()
	var block: Variant = Hill.unmade_near(home.state.mine.hill, spot, within)
	while block != null:
		home.change({"do": "mine", "field": "hill", "block": block, "value": Hill.make(home.state.mine.number, block), "layers": Layers.make(home.state.mine.number, block)})
		block = Hill.unmade_near(home.state.mine.hill, spot, within)


# Digging out a tile, or hanging a lantern or taking one down. Each says which tile, by its cell.
func _on_rock(name: String, action: String, args: Dictionary) -> String:
	if not Homestead._are(args, {"cell": TYPE_VECTOR2I}):
		return Homestead.NONSENSE
	if Plot.far_from(spot_in(name), Mine.takes_up(args.cell)) > DIGS_WITHIN + Homestead.REACH_SLACK:
		return Homestead.TOO_FAR
	match action:
		"dig":
			return _dig(name, args.cell, args["with"]) if Homestead._are(args, {"with": TYPE_STRING}) else Homestead.NONSENSE
		"lantern_hang":
			return _hang(name, args.cell, args.way) if Homestead._are(args, {"way": TYPE_INT}) else Homestead.NONSENSE
		"lantern_light":
			return _light(name, args.cell)
	return _take_down(name, args.cell)


# A swing at a tile with one of someone's pickaxes. Everyone's swings at it add up, each by how good their pickaxe is for it (see Picks). One that
# lands a moment after it's gone does nothing.
func _dig(name: String, cell: Vector2i, pick: String) -> String:
	var home := _home()
	# Never better than the best they've really got.
	var tier := mini(Picks.in_hand(home.state, name, pick), Picks.best(home.state, name))
	if tier < Picks.COPPER:
		return NEEDS_PICKAXE
	# They're made already, unless someone's just been put here and swung before the next step.
	_make_all_near(Vector2(cell) + Vector2.ONE * 0.5, 1.0)
	var kind := Mine.kind(cell)
	if kind == Hill.FLOOR:
		return ""
	if not Mine.can_dig(cell):
		return why_not_dig(cell, spot_in(name))
	var had: int = home.state.mine.hits.get(cell, 0)
	var share := Picks.share(kind, Mine.layer(cell), tier, had)
	if share <= 0:
		return TOO_SOFT % Picks.METALS[tier]
	if Lanterns.is_on(home.state, cell):
		return Lanterns.TAKE_DOWN_FIRST
	if not Mine.can_reach_into(spot_in(name), cell) or home.is_too_soon(name):
		return ""
	home.resting.worked(name, Energy.HEAVY)
	_leave_quartz(cell)
	if kind == Hill.COAL and not name in _on_coal.get_or_add(cell, []):
		_on_coal[cell].append(name)
	if had + share < Picks.WHOLE:
		home.change({"do": "mine", "field": "hits", "key": cell, "value": had + share, "did": "dig", "by": name})
	elif kind == Hill.FALLEN:
		var bag := home.carried(name)
		var got := {}
		for item: String in ROCK_GIVES:
			got[item] = ROCK_GIVES[item] - Carry.put(bag, item, ROCK_GIVES[item])
		home.set_carried(name, bag)
		_open_rock(name, cell, {name: got})
	else:
		var opened := Hill.opens(home.state.mine.hill, cell)
		var old := OldWorks.behind(home.state.mine.hill, [cell])
		var winding := _look_for_winding(opened, old)
		home.change({"do": "mine", "field": "hill", "key": cell, "was": kind, "breaks_in": opened.size() - 1, "into": Hill.kind_of_hollow(home.state.mine.hill, opened), "old": old, "did": "dug", "by": name}.merged(_also(winding)))
		_find_lanterns(old)
		_found_winding(name, winding)
		if kind == Hill.COAL:
			_fill_cart(name, cell)
	return ""


# Whether tiles that are about to open up break into a cavern in The Rust, and whether the old winding house is in this one (see Winding). Gives
# state.mine.winding as it'll be, or {} for no change. What there'd have been where it stands is taken out of old.
func _look_for_winding(opened: Array[Vector2i], old: Dictionary) -> Dictionary:
	var mine: Dictionary = _home().state.mine
	var cave := opened.filter(func(cell: Vector2i) -> bool: return Hill.kind_at(mine.hill, cell) == Hill.CAVERN)
	if Winding.is_found(_home().state) or not cave.any(func(cell: Vector2i) -> bool: return Layers.at(mine.layers, cell) == Layers.RUST):
		return {}
	var out := {"broken": mine.winding.get("broken", 0) + 1}
	if randf() < Winding.LUCK[mini(out.broken, Winding.LUCK.size()) - 1]:
		var inside: Array[Vector2i] = []
		inside.assign(cave)
		var taken := {}
		for landing: Vector2i in mine.landings:
			for cell in Plot.cells(Landings.rect_of(landing, mine.landings[landing])):
				taken[cell] = true
		for cell: Vector2i in mine.lanterns:
			if mine.lanterns[cell] % Lanterns.DARK != Lanterns.STANDS:
				taken[Lanterns.hangs_on(cell, mine.lanterns[cell])] = true
		var first := Winding.fit(mine.hill, mine.layers, inside, taken)
		if first != Mine.NOWHERE:
			out.merge({"at": first, "turned": 0})
			for cell in Plot.cells(Rect2i(first, Winding.SIZE)):
				old.erase(cell)
	return out


static func _also(winding: Dictionary) -> Dictionary:
	return {"also": Plot.cells(Rect2i(winding.at, Winding.SIZE))} if winding.has("at") else {}


func _found_winding(name: String, winding: Dictionary) -> void:
	if not winding.is_empty():
		_home().change({"do": "mine", "field": "winding", "value": winding}.merged({"did": "winding", "by": name} if winding.has("at") else {}))


# One push of the old wheel. Everyone's go to the same turning.
func _push_wheel(name: String) -> String:
	var home := _home()
	if not Winding.can_push(home.state, spot_in(name)):
		return Homestead.TOO_FAR if Winding.is_found(home.state) and not Winding.is_done(Winding.of(home.state)) else ""
	if _pushes_from.get(name, 0.0) > _time:
		return ""
	_pushes_from[name] = _time + Winding.PUSH_EVERY * 0.7
	var winding := Winding.of(home.state).duplicate()
	var had := Winding.lamps_up(winding)
	winding.turned += 1
	home.change({"do": "mine", "field": "winding", "value": winding, "did": "wheel", "by": name, "lamp": Winding.lamps_up(winding) > had})
	if Winding.is_done(winding):
		home.change({"do": "mine", "field": "landings", "key": winding.at, "value": Landings.WINDING, "did": "wound", "by": name})
	return ""


# Landings, and the cart that goes between them.

func _build_landing(name: String, first: Vector2i, way: int) -> String:
	var home := _home()
	if way < 0 or way >= Landings.WINDING:
		return Homestead.NONSENSE
	if Plot.far_from(spot_in(name), Landings.rect_of(first, way)) > DIGS_WITHIN + Homestead.REACH_SLACK:
		return Homestead.TOO_FAR
	var bag := home.carried(name)
	var count := func(item: String) -> int: return Carry.count(bag, item)
	var why := Landings.why_not(home.state, first, way, count)
	if why != "":
		return why
	var takes := Landings.cost(count)
	for item: String in takes:
		Carry.take(bag, item, takes[item])
	home.set_carried(name, bag)
	home.change({"do": "mine", "field": "landings", "key": first, "value": way, "did": "landing", "by": name})
	return ""


# Into the cart beside someone, to go to another stop. With friends by it, it waits a few seconds for them, and whoever gets in goes where it's going.
func _get_in_cart(name: String, to: Vector2i) -> String:
	var home := _home()
	var from := Landings.at(home.state, spot_in(name), Landings.GETS_IN + Homestead.REACH_SLACK)
	if from == Mine.NOWHERE:
		return Homestead.TOO_FAR
	var ride: Dictionary = home.state.mine.ride.get(from, {}).duplicate(true)
	if ride.is_empty():
		if to == from or not to in Landings.stops(home.state):
			return Homestead.NONSENSE
		ride = {"to": to, "by": [name], "goes": false}
		_carts[from] = Landings.WAITS
	elif ride.goes or name in ride.by:
		return ""
	else:
		ride.by.append(name)
	let_go_of_deposit(name)
	home.change({"do": "mine", "field": "ride", "key": from, "value": ride, "did": "gets_in", "by": name})
	return ""


# On the bench at one of the stops, or the one by the mouth. Their seat has the stop, and no build.
func _sit(name: String, stop: Vector2i, place: int) -> String:
	var home := _home()
	var bench := Landings.bench_at(home.state, stop)
	if not bench.has_area():
		return Homestead.GONE
	var spot := spot_in(name)
	if spot.distance_to(spot.clamp(bench.position, bench.end)) > Landings.SITS_WITHIN + Homestead.REACH_SLACK or not Mine.clear_line(bench.get_center(), spot):
		return Homestead.TOO_FAR
	var free := range(Landings.SEATS.size()).filter(func(one: int) -> bool: return not home.state.people.keys().any(func(other: String) -> bool:
		var seat: Dictionary = home.state.people[other].get("seat", {})
		return other != name and seat.get("stop") == stop and seat.place == one))
	if free.is_empty():
		return Homestead.NO_SEATS
	let_go_of_deposit(name)
	home.set_person(name, {"seat": {"id": 0, "place": place if place in free else free[0], "is_turned": false, "stop": stop}})
	return ""


func _by_cart(from: Vector2i, within: float) -> Array:
	var home := _home()
	return people_in().filter(func(name: String) -> bool:
		return home.has_spot(name) and not home.state.people[name].asleep and spot_in(name).distance_to(Landings.cart_at(home.state, from)) <= within)


func _step_carts(seconds: float) -> void:
	var home := _home()
	for from: Vector2i in home.state.mine.ride.keys():
		var ride: Dictionary = home.state.mine.ride[from]
		_carts[from] = _carts.get(from, 0.0) - seconds
		# Anyone who's walked off isn't coming.
		var by := (people_in().filter(func(name: String) -> bool: return not home.state.people[name].asleep) if ride.goes else _by_cart(from, Landings.GETS_IN + 1.0)).filter(func(name: String) -> bool: return name in ride.by)
		if by.is_empty():
			home.change({"do": "mine", "field": "ride", "key": from, "value": null})
			_carts.erase(from)
		elif ride.goes:
			if _carts[from] <= 0.0:
				_put_out(by, ride.to)
				home.change({"do": "mine", "field": "ride", "key": from, "value": null})
				_carts.erase(from)
		elif _carts[from] <= 0.0 or _by_cart(from, Landings.WAITS_FOR).all(func(name: String) -> bool: return name in by):
			_carts[from] = Landings.DARKENS
			home.change({"do": "mine", "field": "ride", "key": from, "value": {"to": ride.to, "by": by, "goes": true}, "did": "sets_off"})


func _put_out(who: Array, stop: Vector2i) -> void:
	var home := _home()
	var others := people_in().filter(func(name: String) -> bool: return not name in who and home.has_spot(name)).map(spot_in)
	var i := 0
	for name: String in who:
		var spot := Landings.steps_out_at(home.state, stop, i)
		for go in 12:
			if others.all(func(other: Vector2) -> bool: return other.distance_to(spot) >= 0.6):
				break
			i += 1
			spot = Landings.steps_out_at(home.state, stop, i)
		i += 1
		others.append(spot)
		# Anyone who sat down on the bench while the cart was on its way doesn't take the seat along.
		if home.is_seated(name):
			home.set_person(name, {"seat": {}})
		home.send_to(name, Mine.IN_MINE, Mine.to_sim(spot))


# A tile of coal goes in the cart, and once that's full it's shared out between everyone who's put some in, the same each. Two characters of one player's
# get the one share, as for ore, but nobody's counting how much.
func _fill_cart(name: String, cell: Vector2i) -> void:
	var home := _home()
	var coal := CoalCart.with_one(CoalCart.of(home.state), cell, _on_coal.get(cell, [name]))
	_on_coal.erase(cell)
	if coal.in < CoalCart.HOLDS:
		home.change({"do": "mine", "field": "coal", "value": coal, "did": "coal", "by": name})
		return
	var paid := {}
	var had := {}
	var by: Array = coal.by.filter(func(one: String) -> bool: return home.state.people.has(one))
	by.sort_custom(func(a: String, b: String) -> bool: return home.state.people[a].here and not home.state.people[b].here)
	for one: String in by:
		var taker := MineState.taker(home.state, one)
		if had.has(taker):
			continue
		had[taker] = true
		var over := CoalCart.LUMPS
		if home.state.people[one].here:
			var bag := home.carried(one)
			over = Carry.put(bag, CoalCart.ITEM, CoalCart.LUMPS)
			home.set_carried(one, bag)
		paid[one] = {CoalCart.ITEM: CoalCart.LUMPS - over}
		_owe(one, CoalCart.ITEM, over)
	home.change({"do": "mine", "field": "coal", "value": {"at": coal.at, "in": 0, "by": []}, "did": "coal", "by": name, "paid": paid})


# One of the rocks across the way in is gone, and with the last of them the mine's open.
func _open_rock(name: String, cell: Vector2i, paid: Dictionary) -> void:
	var home := _home()
	var is_last := Mine.mouth().all(func(other: Vector2i) -> bool: return other == cell or not Mine.is_fallen(other))
	home.change({"do": "mine", "field": "hill", "key": cell, "was": Hill.FALLEN, "breaks_in": 0, "into": Hill.FLOOR, "old": {}, "did": "dug", "by": name,
		"paid": paid, "opens": is_last})


# There's no quartz to be had yet. The places it's kept for only look like rock, and all of one is, from when anyone's done anything to it.
func _leave_quartz(cell: Vector2i) -> void:
	var first := Mine.quartz_at(cell)
	if first != Mine.NOWHERE:
		_home().change({"do": "mine", "field": "hill", "gone": first, "to": Hill.ROCK})


# Why a tile of rock that can't be dug can't be, for someone standing there.
static func why_not_dig(cell: Vector2i, from: Vector2) -> String:
	var first := Mine.deposit_at(cell)
	if first != Mine.NOWHERE:
		return NOT_BY_PICKAXE.get(Splitting.stage(Splitting.at(Session.state, first), Splitting.shape(Session.state, first)), "")
	if cell.y < Hill.ALL.end.y - Hill.MOUTH_BACK:
		return NO_FURTHER
	return TOO_HARD if from.y < Mine.MOUTH_Y else WAY_IN if Mine.mouth().all(Mine.is_floor) else WAY_IN_BLOCKED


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
	_leave_quartz(Lanterns.hangs_on(cell, way))
	home.change({"do": "mine", "field": "lanterns", "key": cell, "value": way, "did": "hung", "by": name})
	return ""


# An old one that's gone dark, for good and for everyone. If a friend was quicker, there's nothing to say.
func _light(name: String, cell: Vector2i) -> String:
	var home := _home()
	var way: int = home.state.mine.lanterns.get(cell, Lanterns.STANDS)
	if Lanterns.is_lit(way):
		return ""
	if not Mine.clear_line(spot_in(name), Vector2(cell) + Vector2.ONE * 0.5):
		return Homestead.BEHIND_WALL
	if home.state.mine.lanterns.values().filter(Lanterns.is_lit).size() >= Lanterns.MOST:
		return Lanterns.ENOUGH % Lanterns.MOST
	home.change({"do": "mine", "field": "lanterns", "key": cell, "value": way - Lanterns.DARK, "did": "lit", "by": name})
	return ""


# The lamp at the mouth.
func _light_lamp(name: String) -> String:
	var home := _home()
	if spot_in(name).distance_to(Mine.MOUTH_LAMP) > Homestead.REACH + Homestead.REACH_SLACK:
		return Homestead.TOO_FAR
	if not home.state.mine.lamp:
		home.change({"do": "mine", "field": "lamp", "value": true, "did": "lamp", "by": name})
	return ""


# What the old cart had in it, for whoever looks first. What doesn't fit is owed to them, as ore is.
func _empty_cart(name: String) -> String:
	var home := _home()
	if Plot.far_from(spot_in(name), Mine.CART) > Homestead.REACH + Homestead.REACH_SLACK:
		return Homestead.TOO_FAR
	if home.state.mine.has_cart:
		return CART_EMPTY
	var bag := home.carried(name)
	var over := Carry.put(bag, MineState.ORE, CART_LUMPS)
	home.set_carried(name, bag)
	home.change({"do": "mine", "field": "has_cart", "value": true, "did": "cart", "by": name, "paid": {name: {MineState.ORE: CART_LUMPS - over}}})
	_owe(name, MineState.ORE, over)
	return ""


# What didn't fit in someone's bag is owed to them.
func _owe(name: String, ore: String, many: int) -> void:
	if many > 0:
		var owed: Dictionary = _home().state.mine.owed.get(name, {})
		_home().change({"do": "mine", "field": "owed", "key": name, "value": owed.merged({ore: owed.get(ore, 0) + many}, true)})


# The crew's hook.

func _borrow(name: String) -> String:
	var home := _home()
	if spot_in(name).distance_to(CrewHook.AT) > Homestead.REACH + Homestead.REACH_SLACK:
		return Homestead.TOO_FAR
	if CrewHook.is_lent_to(home.state, name):
		return ""
	var why := CrewHook.why_not(home.state, name)
	if why != "":
		return why
	home.change({"do": "mine", "field": "hook", "value": {"by": name, "of": CrewHook.whose(home.state)}, "did": "lent"})
	return ""


# Someone's old pickaxe goes up for a friend, or one that's there comes down for good, in the place of whatever they had.
func _pass_on(name: String, is_leaving: bool) -> String:
	var home := _home()
	if spot_in(name).distance_to(CrewHook.AT) > Homestead.REACH + Homestead.REACH_SLACK:
		return Homestead.TOO_FAR
	# A friend was quicker, or it's been done already.
	if CrewHook.does(home.state, name) != (CrewHook.LEAVES if is_leaving else CrewHook.TAKES):
		return ""
	var bag := home.carried(name)
	var spare := CrewHook.spare(home.state).duplicate()
	var item := CrewHook.outgrown(home.state.people[name]) if is_leaving else CrewHook.best_spare(home.state)
	if is_leaving:
		Carry.take(bag, item, 1)
		spare.append(item)
	else:
		spare.erase(item)
		if not _put_in_place(bag, item) and Carry.put(bag, item, 1) > 0:
			return home.no_room()
	home.set_carried(name, bag)
	home.change({"do": "mine", "field": "spare", "value": spare, "did": "left" if is_leaving else "had", "by": name, "item": item})
	return ""


# In the slot of the copper one it's better than, which is the end of that.
static func _put_in_place(bag: Dictionary, item: String) -> bool:
	for row: Array in [bag.bar, bag.pack]:
		for i in row.size():
			if row[i] != null and row[i].item == Things.kind_of(item):
				row[i] = {"item": item, "count": 1}
				return true
	return false


# It goes back once whoever has it isn't in the mine, or has one as good of their own, and once its owner's here again, or hasn't got one.
func look_at_hook() -> void:
	var state := _home().state
	var loan := CrewHook.loan(state)
	if loan.is_empty():
		return
	if state.people.get(loan.of, {}).get("here", false):
		_put_back(true)
	elif not CrewHook.lends(state, loan.of) or not state.people.get(loan.by, {}).get("here", false) or Homestead.where_of(state, loan.by) != Mine.IN_MINE \
			or Picks.own(state.people[loan.by]) >= Picks.own(state.people[loan.of]):
		_put_back(false)


func _put_back(is_owner_here: bool) -> void:
	var loan := CrewHook.loan(_home().state)
	if not loan.is_empty():
		_home().change({"do": "mine", "field": "hook", "value": {}, "did": "back", "from": loan.by, "of": loan.of, "is_owner_here": is_owner_here})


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


# The deposits.

# One as it is now, for everyone. news is what happened to it, for the pictures and sounds: {"did", "by"}, where did is "seen", "wedge",
# "loosen", "strike" or "collect". A strike says its spot and what it's worth, and whether the rock groaned.
func _show(first: Vector2i, work: Dictionary, news: Dictionary) -> void:
	_home().change({"do": "mine", "field": "deposits", "key": first, "value": work}.merged(news))


func _why_not_reach(name: String, first: Vector2i) -> String:
	if Mine.far_from_deposit(spot_in(name), first) > Homestead.REACH + Homestead.REACH_SLACK:
		return Homestead.TOO_FAR
	return "" if Mine.way_to_deposit(spot_in(name), first) != null else Homestead.BEHIND_WALL


func _shape(first: Vector2i) -> Dictionary:
	return Splitting.shape(_home().state, first)


# A copy to change, with someone down as having helped.
static func _by(work: Dictionary, name: String) -> Dictionary:
	var out := work.duplicate(true)
	if not name in out.by:
		out.by.append(name)
	return out


# Whoever's light runs along a crack finds it, a third at a time, for everyone, and that's helping.
func _find_cracks(seconds: float) -> void:
	var home := _home()
	for name: String in people_in():
		if not home.has_spot(name) or not home.state.people[name].get("light_on", false):
			continue
		var person := {"at": spot_in(name), "facing": _facing.get(name, 0.0)}
		for first in Mine.deposits_by(person.at, Splitting.LIT_WITHIN):
			var work := Splitting.at(home.state, first)
			if work.seen.size() >= Deposits.THIRDS:
				continue
			var lit: Dictionary = _lit_for.get_or_add(first, {})
			for third in Deposits.THIRDS:
				if work.seen.has(third) or not Splitting.is_lighting(home.state, name, person, first, Mine.kind(first), third):
					continue
				# One slow frame isn't a steady light.
				lit[third] = lit.get(third, 0.0) + minf(seconds, 0.05)
				if lit[third] >= Splitting.SEEN_AFTER:
					work = _by(work, name)
					work.seen[third] = true
					_show(first, work, {"did": "seen", "by": name, "third": third})
			if work.seen.size() >= Deposits.THIRDS:
				_lit_for.erase(first)


# Someone gets their wedges out, or says they're still there. A blow's no good without this first.
func _start(name: String, first: Vector2i, work: Dictionary) -> String:
	if not Splitting.stage(work, _shape(first)) in [Splitting.WEDGE, Splitting.STRIKE]:
		return Homestead.NONSENSE
	var state := _home().state
	var others := Splitting.on_it(state, first).filter(func(one): return one != name)
	if others.size() >= Splitting.at_once(_shape(first)):
		return NO_ROOM_AT_IT % TownWords.names(others)
	_did[name] = _time
	if state.mine.on.get(name, Mine.NOWHERE) != first:
		_home().change({"do": "mine", "field": "on", "key": name, "value": first})
	return ""


func let_go_of_deposit(name: String) -> void:
	_did.erase(name)
	if _home().state.mine.on.has(name):
		_home().change({"do": "mine", "field": "on", "key": name, "value": null})


# Whoever's walked off, gone quiet, or has nothing left to do there lets go of what they're at.
func _let_go_of_deposits() -> void:
	var state := _home().state
	for name: String in state.mine.on.keys():
		var first: Vector2i = state.mine.on[name]
		if Mine.deposit_at(first) != first or not Splitting.stage(Splitting.at(state, first), _shape(first)) in [Splitting.WEDGE, Splitting.STRIKE] \
				or _time - _did.get(name, 0.0) > QUIET or not _home().has_spot(name) or _why_not_reach(name, first) != "":
			let_go_of_deposit(name)


# Whether any of these would be paid anything for one. There's no limit on eggs.
func _would_pay(about: Dictionary, names: Array) -> bool:
	var state := _home().state
	return not Deposits.ORES.has(about.kind) or names.any(func(name: String) -> bool: return state.people.has(name) and MineState.left_today(state, name, Deposits.ORES[about.kind]) > 0)


# That whoever it is has had enough of what's in one today.
static func _had_all(words: String, about: Dictionary) -> String:
	return words % [MineState.A_DAY, Deposits.METALS[about.kind]]


func _set_wedge(name: String, first: Vector2i, work: Dictionary, spot: int) -> String:
	var about := _shape(first)
	if spot < 0 or spot >= about.spots.size():
		return Homestead.NONSENSE
	_did[name] = _time
	# Already in, or there are enough: a friend was a moment quicker.
	if Splitting.stage(work, about) != Splitting.WEDGE or Splitting.set_in(work) >= about.wants or Splitting.wedge_at(work, spot) >= 0:
		return ""
	var after := _by(work, name)
	if work.wedges.is_empty() and not _would_pay(about, after.by):
		return _had_all(HAD_YOURS, about)
	after.wedges.append({"spot": spot, "driven": 0, "is_over": false, "jam": Splitting.JAMS if about.spots[spot].is_hollow else 0, "by": name})
	after.wedges.sort_custom(func(a, b): return a.spot < b.spot)
	_show(first, after, {"did": "wedge", "by": name, "spot": spot})
	return ""


# A click at a wedge stuck in a hollow. The last one has it out.
func _loosen(name: String, first: Vector2i, work: Dictionary, spot: int) -> String:
	_did[name] = _time
	var i := Splitting.wedge_at(work, spot)
	if i < 0 or work.wedges[i].jam <= 0 or not _can_strike(name):
		return ""
	var after := work.duplicate(true)
	after.wedges[i].jam -= 1
	if after.wedges[i].jam <= 0:
		after.wedges.remove_at(i)
	_show(first, after, {"did": "loosen", "by": name, "spot": spot})
	return ""


# saw is how deep the wedge was as they struck. If a friend's blow got in first and this one would now go wrong, it does nothing.
func _strike(name: String, first: Vector2i, work: Dictionary, spot: int, is_heavy: bool, saw: int) -> String:
	_did[name] = _time
	var about := _shape(first)
	var i := Splitting.wedge_at(work, spot)
	if i < 0 or Splitting.stage(work, about) != Splitting.STRIKE:
		return ""
	var worth := Splitting.HEAVY if is_heavy else Splitting.LIGHT
	var groans: bool = Splitting.blow(work, about, i, worth).groans
	if groans and work.wedges[i].driven != saw or not _can_strike(name):
		return ""
	if groans:
		_strikes_from[name] = _time + Splitting.WAITS
	_home().resting.worked(name, Energy.HEAVY)
	var after := Splitting.struck(_by(work, name), about, i, worth)
	_show(first, after, {"did": "strike", "by": name, "spot": spot, "worth": worth, "groaned": groans, "trouble": Splitting.trouble(work, after, about, spot, worth)})
	return ""


func _can_strike(name: String) -> bool:
	var from: float = _strikes_from.get(name, 0.0)
	if _time < from - BLOW_SLACK:
		return false
	_strikes_from[name] = maxf(from, _time) + BLOW_EVERY
	return true


# A swing of any pickaxe at one that's split. The last has all that's in it, as long as there's someone to have it.
func _collect(name: String, first: Vector2i, work: Dictionary) -> String:
	var home := _home()
	if not Carry.has_tool(home.state.people[name], Things.PICKAXE):
		return NEEDS_PICKAXE
	if not work.is_down:
		return Homestead.NONSENSE
	if work.left <= 1 and not _would_pay(_shape(first), work.by):
		return _had_all(ALL_HAD_THEIRS, _shape(first))
	if home.is_too_soon(name):
		return ""
	home.resting.worked(name, Energy.HEAVY)
	if work.left > 1:
		var after := work.duplicate(true)
		after.left -= 1
		_show(first, after, {"did": "collect", "by": name})
		return ""
	var grades := {}
	var paid := _pay(first, work, grades)
	var tiles := Deposits.tiles(first, Mine.kind(first))
	var opened := Hill.opens_with(home.state.mine.hill, Plot.cells(tiles))
	var old := OldWorks.behind(home.state.mine.hill, Plot.cells(tiles))
	var winding := _look_for_winding(opened, old)
	home.change({"do": "mine", "field": "hill", "gone": first, "to": Hill.FLOOR, "was": Mine.kind(first), "breaks_in": opened.size() - tiles.get_area(),
		"into": Hill.kind_of_hollow(home.state.mine.hill, opened), "old": old, "did": "collected", "by": name, "paid": paid, "grades": grades}.merged(_also(winding)))
	_find_lanterns(old)
	_found_winding(name, winding)
	return ""


# Paying for them.

# What's in one goes to everyone who helped, the same each: all of the lumps to whoever has any left for today, even if that's more than they've
# left. Two characters of one player's only get the one share, whichever's here. What doesn't fit, or is for someone who's gone, is owed to them. Gives {name: {item: how many they have now}}.
# grades gets how good each of theirs is, for how they're going as a Miner (Miners.dug).
func _pay(first: Vector2i, work: Dictionary, grades := {}) -> Dictionary:
	var home := _home()
	var about := _shape(first)
	var paid := {}
	var by: Array = work.by.filter(func(one: String) -> bool: return home.state.people.has(one) and home.state.people[one].here)
	by += work.by.filter(func(one: String) -> bool: return home.state.people.has(one) and not one in by)
	var had := {}
	for one: String in by:
		var taker := MineState.taker(home.state, one)
		if had.has(taker):
			continue
		had[taker] = true
		var item: String = Deposits.ORES.get(about.kind, MineState.ORE)
		var many: int = work.gives
		if about.kind == Deposits.EGG:
			item = GRAVEL if work.gives == Splitting.GRAVEL else ThunderEggs.item(about.coloring, work.gives == Splitting.PAIR)
			many = GRAVELS if work.gives == Splitting.GRAVEL else 1
		elif MineState.left_today(home.state, one, item) <= 0:
			continue
		else:
			_count(taker, item, MineState.had_today(home.state, one, item) + many)
			home.today.mined = home.today.get("mined", 0) + many
		if item != GRAVEL:
			grades[one] = home.miners.dug(one, item, many, Splitting.evenness(work, about))
		var over := many
		if home.state.people[one].here:
			var bag := home.carried(one)
			over = Carry.put(bag, item, many)
			home.set_carried(one, bag)
		paid[one] = {item: many - over}
		if over <= 0 or item == GRAVEL:
			continue
		if Deposits.ORES.has(about.kind):
			_owe(one, item, over)
		else:
			home.change({"do": "mine", "field": "owed_eggs", "key": one, "value": home.state.mine.owed_eggs.get(one, []) + [item]})
	return paid


# How many lumps of one ore a player's had today, and what they've had of any other stays.
func _count(taker: String, ore: String, many: int) -> void:
	var state := _home().state
	var took: Dictionary = state.mine.took.get(taker, {})
	var had: Dictionary = took.had if took.get("day") == state.day else {}
	_home().change({"do": "mine", "field": "took", "key": taker, "value": {"day": state.day, "had": had.merged({ore: many}, true)}})


# Whoever's in the game with room for it gets what they're owed, wherever they are.
func _pay_owed() -> void:
	var home := _home()
	for name: String in home.state.mine.owed.keys() + home.state.mine.owed_eggs.keys():
		if not home.state.people.get(name, {}).get("here", false):
			continue
		var bag := home.carried(name)
		var owed: Dictionary = home.state.mine.owed.get(name, {})
		var over := {}
		for ore: String in owed:
			var many := Carry.put(bag, ore, owed[ore])
			if many > 0:
				over[ore] = many
		var eggs: Array = home.state.mine.owed_eggs.get(name, [])
		var left := eggs.filter(func(item: String) -> bool: return Carry.put(bag, item, 1) > 0)
		if over == owed and left.size() == eggs.size():
			continue
		home.set_carried(name, bag)
		if over != owed:
			home.change({"do": "mine", "field": "owed", "key": name, "value": over if not over.is_empty() else null})
		if left.size() < eggs.size():
			home.change({"do": "mine", "field": "owed_eggs", "key": name, "value": left if not left.is_empty() else null})


# Whoever's just stepped past the mouth with a flashlight in their Off hand has it on, so nobody walks into the black with it off.
# Out again and back in, it's on again. In there it's theirs to put out.
func _light_up() -> void:
	var home := _home()
	var under := {}
	for name in people_in():
		if home.has_spot(name) and Mine.is_underground(spot_in(name)):
			under[name] = true
			if not _is_under.has(name) and not home.state.people[name].get("light_on", false) and Homestead.has_flashlight(home.state.people[name]):
				home.set_person(name, {"light_on": true})
	_is_under = under


# Someone's leaving the mine, however they go: they let go of what they're at, and a friend's pickaxe goes back on the hook.
func let_go(name: String) -> void:
	var home := _home()
	_is_under.erase(name)
	_facing.erase(name)
	_held.erase(name)
	_strikes_from.erase(name)
	_pushes_from.erase(name)
	let_go_of_deposit(name)
	if home.state.people.has(name) and home.is_seated(name):
		home.set_person(name, {"seat": {}})
	if CrewHook.is_lent_to(home.state, name):
		_put_back(false)


# Someone's gone from the game.
func forget(name: String) -> void:
	let_go(name)
	came_home(name)


# Someone's back at the stop, however they came, so where they left it from is over with.
func came_home(name: String) -> void:
	_came_from.erase(name)


# For someone back under a new name. What's in the shared state is People.rename's.
func rename(from: String, to: String) -> void:
	for list in [_is_under, _facing, _held, _did, _strikes_from, _pushes_from, _came_from]:
		People.rekey(list, from, to)
	for cell: Vector2i in _on_coal:
		_on_coal[cell] = People.swapped(_on_coal[cell], from, to)


# The day's over. Everyone's home already (see Taxi.bring_everyone_home).
func end_of_day() -> void:
	for list in [_is_under, _facing, _held, _did, _strikes_from, _pushes_from, _came_from, _carts, _on_coal]:
		list.clear()
	var home := _home()
	if not home.state.mine.ride.is_empty():
		home.change({"do": "mine", "field": "ride", "value": {}})
	if not home.state.mine.on.is_empty():
		home.change({"do": "mine", "field": "on", "value": {}})
	# A new day's lumps are counted from nothing, but for what anyone's had over.
	if not home.state.mine.took.is_empty():
		home.change({"do": "mine", "field": "took", "value": MineState.carried_over(home.state)})
