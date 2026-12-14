class_name Yard
extends RefCounted

const SERVING := ["practice", "dusk"]
const SIGN_LINES := {"SMOKED BEEF": "smoky", "HEARTY FEEDS": "hearty", "GOOD FOR KIDS": "mild", "FRESH SALAD": "light"}
const BLANK_SIGN := {"line": "", "lit": false}
const QUIET_BELL := {"hold_left": 0.0, "wait_left": 0.0, "held": []}
const NO_FORECAST := {"weather": "", "guess": {}, "crowd": {}, "radio": "", "heard_by": ""}
const EMPTY_PAGE := {"takings": 0, "plates": [], "drove_on": [], "left_hungry": [], "patches": []}
const SECRETS := {
	"vehicles": ["wants", "from_sign", "number"],
	"diners": ["want"],
}


static func actions() -> Dictionary:
	return {
		"answer_radio": {"run": _answer_radio, "needs": {}, "phases": ["prep"]},
		"set_sign": {"run": _set_sign, "needs": {"line": TYPE_STRING}, "phases": ["pause"]},
		"park": {"run": _park, "needs": {"vehicle": TYPE_INT, "square": TYPE_INT}, "phases": SERVING},
		"take_order": {"run": _take_order, "needs": {"diner": TYPE_INT}, "phases": SERVING},
		"bell": {"run": _bell, "needs": {}, "phases": SERVING},
		"serve": {"run": _serve, "needs": {"diner": TYPE_INT}, "phases": SERVING},
	}


static func setup(world: World) -> void:
	world.state.merge({
		"forecast": NO_FORECAST.duplicate(true),
		"tonight": EMPTY_PAGE.duplicate(true),
		"yard": {
			"squares": Tuning.YARD_SQUARES, "coming": [], "vehicles": [], "diners": [], "orders": [],
			"sign": BLANK_SIGN.duplicate(), "bell": QUIET_BELL.duplicate(true),
		},
	})
	_plan_day(world.state)


# Planned again as the day starts, so the crowd fits whoever is here.
static func morning(world: World) -> void:
	_plan_day(world.state)


static func practice(world: World) -> void:
	var plan: Dictionary = Evenings.PRACTICE.duplicate(true)
	world.state.forecast = NO_FORECAST.merged({"weather": plan.weather, "guess": plan.guess, "crowd": plan.guess.duplicate()}, true)
	world.state.yard.coming = []
	for i in plan.vehicles.size():
		world.state.yard.coming.append(plan.vehicles[i].merged({"number": i, "col": false, "from_sign": false, "loose": true}))


static func open(world: World) -> void:
	var yard: Dictionary = world.state.yard
	var want: String = SIGN_LINES.get(yard.sign.line, "")
	yard.sign.lit = world.state.board.any(func(dish): return _can_please(dish, want))
	if yard.sign.lit:
		var wants := []
		wants.resize(Tuning.SIGN_DINERS)
		wants.fill(want)
		yard.coming.append({
			"kind": "ute", "squares": Evenings.VEHICLE.u2.squares, "wants": wants, "arrives": Tuning.SIGN_ARRIVES_SECONDS,
			"number": yard.coming.size(), "col": false, "from_sign": true, "loose": false,
		})


static func night(world: World) -> void:
	var state := world.state
	var yard: Dictionary = state.yard
	for diner in yard.diners:
		if not _is_done(diner):
			_leave_hungry(world, diner)
	state.last_night = state.tonight
	state.tonight = EMPTY_PAGE.duplicate(true)
	for list in ["vehicles", "diners", "orders"]:
		yard[list] = []
	yard.sign = BLANK_SIGN.duplicate()
	yard.bell = QUIET_BELL.duplicate(true)
	_plan_day(state)


static func step(world: World, seconds: float) -> void:
	if not world.state.phase in SERVING:
		return
	_step_vehicles(world, seconds)
	_step_diners(world, seconds)
	_step_bell(world.state, seconds)
	_arrive(world, world.state.clock + seconds)


# Nobody left to serve and no vehicle still to come. Anyone parked is only waiting out their last seconds.
static func is_finished(state: Dictionary) -> bool:
	var yard: Dictionary = state.yard
	return yard.coming.is_empty() and yard.vehicles.all(func(v): return v.square > 0) and yard.diners.all(_is_done)


static func hide_secrets(view: Dictionary) -> void:
	# Once the evening is over, a forecast would tip players off about a bonus day.
	for key in ["crowd", "radio"] + (["weather", "guess"] if view.over else []):
		view.forecast.erase(key)
	view.yard.erase("coming")
	for list in SECRETS:
		for thing in view.yard[list]:
			for key in SECRETS[list]:
				thing.erase(key)


# Tonight's crowd.

static func _plan_day(state: Dictionary) -> void:
	state.forecast = NO_FORECAST.duplicate(true)
	state.yard.coming = []
	if not Evenings.DAYS.has([state.evening, state.day]):
		return
	var here: int = state.players.values().filter(func(p): return p.connected).size()
	var players := clampi(here, Tuning.MIN_CROWD_PLAYERS, Tuning.MAX_CROWD_PLAYERS)
	var plan := Evenings.day(state.evening, state.day, players)
	for key in ["weather", "guess", "crowd", "radio"]:
		state.forecast[key] = plan[key]
	var cols: int = plan.vehicles.find_custom(func(v): return v.kind == "semi")
	var how_many := Tuning.LOOSE_BOARDS if players >= Tuning.FULL_CREW_FROM else Tuning.SMALL_CREW_LOOSE_BOARDS
	var loose := Building.loose_boards(plan.vehicles, cols, how_many)
	for i in plan.vehicles.size():
		state.yard.coming.append(plan.vehicles[i].merged({"number": i, "col": i == cols, "from_sign": false, "loose": loose.has(i)}))


static func _answer_radio(world: World, player: String, _args: Dictionary) -> Variant:
	var forecast: Dictionary = world.state.forecast
	# Whoever caught it can hear it again, in case their connection dropped before the answer came.
	if not forecast.heard_by in ["", player]:
		return "%s already caught the news." % forecast.heard_by
	forecast.heard_by = player
	return World.done_saying(forecast.radio)


static func _set_sign(world: World, _player: String, args: Dictionary) -> String:
	if args.line != "" and not SIGN_LINES.has(args.line):
		return "The Sign can't say that."
	world.state.yard.sign.line = args.line
	return ""


# Vehicles. Square 0 means still on the road, where seconds_left runs down until they drive on.
# Once parked, it only runs down after the last diner is done.

static func _arrive(world: World, clock: float) -> void:
	var yard: Dictionary = world.state.yard
	for vehicle in yard.coming.filter(func(v): return v.arrives <= clock + Tuning.TOLERANCE):
		yard.coming.erase(vehicle)
		var waited: float = clock - vehicle.arrives
		vehicle.erase("arrives")
		vehicle.merge({"id": world.new_id(), "square": 0, "seconds_left": Tuning.ROAD_WAIT_SECONDS - waited})
		yard.vehicles.append(vehicle)


static func _step_vehicles(world: World, seconds: float) -> void:
	var yard: Dictionary = world.state.yard
	for vehicle in yard.vehicles.duplicate():
		if vehicle.square > 0 and not _everyone_done(yard, vehicle.id):
			continue
		if vehicle.square == 0 and _is_practice(world):
			continue
		vehicle.seconds_left -= seconds
		if vehicle.seconds_left > Tuning.TOLERANCE:
			continue
		yard.vehicles.erase(vehicle)
		yard.diners = yard.diners.filter(func(d): return d.vehicle != vehicle.id)
		if vehicle.square == 0:
			world.state.tonight.drove_on.append({"vehicle": vehicle.kind, "col": vehicle.col, "diners": vehicle.wants.size()})
			world.send_event("drove_on", {"vehicle": vehicle.id})


static func _park(world: World, _player: String, args: Dictionary) -> String:
	var yard: Dictionary = world.state.yard
	var vehicle: Variant = _find(yard.vehicles, args.vehicle)
	if vehicle == null:
		return "They've gone."
	if vehicle.square > 0:
		return "They're already parked."
	if args.square < 1 or args.square > yard.squares - vehicle.squares + 1:
		return "It won't fit there."
	if yard.vehicles.any(func(other): return _overlaps(other, args.square, vehicle.squares)):
		return "There's already someone there."
	vehicle.square = args.square
	vehicle.seconds_left = Tuning.LEAVE_AFTER_SECONDS + (Tuning.LOOSE_BOARD_EXTRA_SECONDS if vehicle.loose else 0.0)
	var free := _free_seats(world.state)
	for want in vehicle.wants:
		var sits := free > 0
		free -= 1
		yard.diners.append({
			"id": world.new_id(), "vehicle": vehicle.id, "want": want, "says": "", "bench": sits,
			"patience": Tuning.DINER_WAIT_SECONDS + (Tuning.BENCH_EXTRA_WAIT_SECONDS if sits else 0.0), "served": false,
		})
	return ""


# R29: a seat is taken from when its diner parks until they're done.
static func _free_seats(state: Dictionary) -> int:
	var taken: int = state.yard.diners.filter(func(d): return d.bench and not _is_done(d)).size()
	return Building.benches(state) * Tuning.BENCH_SEATS - taken


static func _overlaps(parked: Dictionary, square: int, squares: int) -> bool:
	return parked.square > 0 and square < parked.square + parked.squares and parked.square < square + squares


static func _find(things: Array, id: int) -> Variant:
	for thing in things:
		if thing.id == id:
			return thing
	return null


# Diners.

static func _is_done(diner: Dictionary) -> bool:
	return diner.served or diner.patience <= 0.0


static func _everyone_done(yard: Dictionary, vehicle: int) -> bool:
	return yard.diners.all(func(d): return d.vehicle != vehicle or _is_done(d))


# Nobody's in a hurry while we're learning.
static func _is_practice(world: World) -> bool:
	return world.state.phase == "practice"


static func _step_diners(world: World, seconds: float) -> void:
	if _is_practice(world):
		return
	for diner in world.state.yard.diners:
		if _is_done(diner) or world.state.yard.bell.held.has(diner.id):
			continue
		diner.patience -= seconds
		if diner.patience <= Tuning.TOLERANCE:
			_leave_hungry(world, diner)


static func _leave_hungry(world: World, diner: Dictionary) -> void:
	var yard: Dictionary = world.state.yard
	var vehicle: Dictionary = _find(yard.vehicles, diner.vehicle)
	diner.patience = 0.0
	_drop_order(yard, diner.id)
	world.state.tonight.left_hungry.append({"vehicle": vehicle.kind, "col": vehicle.col, "order": diner.says})
	world.send_event("left_hungry", {"diner": diner.id})


static func _why_not_waiting(diner: Variant) -> String:
	if diner == null:
		return "They've gone."
	if diner.served:
		return "They've already eaten."
	return "They've given up waiting." if _is_done(diner) else ""


# Orders and the bell. The rail is yard.orders. Orders taken during a hold wait in bell.held.

static func _take_order(world: World, _player: String, args: Dictionary) -> String:
	var yard: Dictionary = world.state.yard
	var diner: Variant = _find(yard.diners, args.diner)
	var why := _why_not_waiting(diner)
	if why != "":
		return why
	if _has_ordered(yard, diner.id):
		return "Their order's already in."
	if yard.bell.hold_left > 0.0:
		yard.bell.held.append(diner.id)
	else:
		_send_to_rail(world.state, diner)
	return ""


static func _has_ordered(yard: Dictionary, diner: int) -> bool:
	return yard.orders.has(diner) or yard.bell.held.has(diner)


static func _send_to_rail(state: Dictionary, diner: Dictionary) -> void:
	var vehicle: Dictionary = _find(state.yard.vehicles, diner.vehicle)
	var seat: int = state.yard.diners.filter(func(d): return d.vehicle == vehicle.id).find(diner)
	diner.says = Lines.order(diner.want, state.day + vehicle.number + seat)
	state.yard.orders.append(diner.id)


static func _drop_order(yard: Dictionary, diner: int) -> void:
	yard.orders.erase(diner)
	yard.bell.held.erase(diner)


static func _bell(world: World, _player: String, _args: Dictionary) -> String:
	var bell: Dictionary = world.state.yard.bell
	if bell.hold_left > 0.0:
		_end_hold(world.state)
	elif bell.wait_left > 0.0:
		return "Give the bell a rest for a bit."
	else:
		bell.hold_left = Tuning.BELL_HOLD_SECONDS
	return ""


static func _step_bell(state: Dictionary, seconds: float) -> void:
	var bell: Dictionary = state.yard.bell
	if bell.hold_left > 0.0:
		bell.hold_left -= seconds
		if bell.hold_left <= Tuning.TOLERANCE:
			_end_hold(state)
	elif bell.wait_left > 0.0:
		bell.wait_left -= seconds
		if bell.wait_left <= Tuning.TOLERANCE:
			bell.wait_left = 0.0


static func _end_hold(state: Dictionary) -> void:
	for id in state.yard.bell.held:
		_send_to_rail(state, _find(state.yard.diners, id))
	state.yard.bell = QUIET_BELL.duplicate(true)
	state.yard.bell.wait_left = Tuning.BELL_WAIT_SECONDS


# Serving.

static func _serve(world: World, player: String, args: Dictionary) -> String:
	var state := world.state
	var plate: Variant = Kitchen.held_plate(state, player)
	if plate == null:
		return "You're not carrying a plate."
	var diner: Variant = _find(state.yard.diners, args.diner)
	var why := _why_not_waiting(diner)
	if why != "":
		return why
	if not _has_ordered(state.yard, diner.id):
		return "Take their order first."
	var vehicle: Dictionary = _find(state.yard.vehicles, diner.vehicle)
	var meal := _eat(state, plate, diner.want, vehicle)
	diner.served = true
	_drop_order(state.yard, diner.id)
	Kitchen.remove_plate(state, plate.id)
	state.money += meal.pay
	state.tonight.takings += meal.pay
	state.tonight.plates.append(meal.merged({"col": vehicle.col}))
	world.send_event("served", meal.merged({"diner": diner.id}))
	return ""


static func _eat(state: Dictionary, plate: Dictionary, want: String, vehicle: Dictionary) -> Dictionary:
	var verdict := Food.judge(plate.dish, plate.parts, plate.splash, want, state.now)
	if vehicle.from_sign and (verdict.result == "miss" or not _can_please(plate.dish, want)):
		verdict.pay = 0
	return {
		"dish": plate.dish, "result": verdict.result, "flaw": verdict.flaw, "pay": verdict.pay,
		"says": _reaction(state, plate, verdict, want, vehicle),
		"parts_by": _everyone_on(plate), "saved_by": _saved_by(plate, verdict, want, state.now),
	}


static func _can_please(dish: String, want: String) -> bool:
	return Food.DISH_PLEASES[dish].has(want)


static func _reaction(state: Dictionary, plate: Dictionary, verdict: Dictionary, want: String, vehicle: Dictionary) -> String:
	var line := Lines.after(verdict, want, Food.plate_strength(plate.parts, plate.splash))
	if vehicle.from_sign and verdict.result in ["miss", "flawed"]:
		if not _can_please(plate.dish, want):
			return Lines.NOT_THE_SIGN
		if verdict.result == "miss":
			return "%s %s" % [line, Lines.SIGN_LET_DOWN]
	if not vehicle.col or verdict.result == "refused" or not _col_had_last_night(state, plate.dish):
		return line
	return Lines.REMEMBERED if verdict.result == "hit" else "%s %s" % [Lines.REMEMBERED, line]


static func _col_had_last_night(state: Dictionary, dish: String) -> bool:
	return state.last_night.get("plates", []).any(func(p): return p.col and p.dish == dish and p.result != "refused")


static func _everyone_on(plate: Dictionary) -> Array:
	var names := []
	for thing in plate.parts + [plate.splash, plate]:
		if thing != null:
			names.append_array(thing.by.filter(func(name): return not names.has(name)))
	return names


# The splash saved the plate if it would have been flawed without it.
static func _saved_by(plate: Dictionary, verdict: Dictionary, want: String, now: float) -> String:
	if plate.splash == null or not verdict.result in ["hit", "miss"]:
		return ""
	if Food.judge(plate.dish, plate.parts, null, want, now).flaw == "":
		return ""
	return plate.by[0] if plate.splash.by.is_empty() else plate.splash.by[0]
