class_name Building
extends RefCounted

const FRESH_DAY := {"planks_bought": false, "parking_built": false}
const SOMETHING_THERE := "There's something there already."


static func actions() -> Dictionary:
	return {
		"build": {"run": _build, "needs": {"what": TYPE_STRING, "cell": TYPE_VECTOR2I}, "phases": World.WORKING},
		"patch": {"run": _patch, "needs": {"vehicle": TYPE_INT}, "phases": World.WORKING},
	}


static func setup(world: World) -> void:
	world.state.merge({"builds": [], "today": FRESH_DAY.duplicate()})


static func morning(world: World) -> void:
	world.state.today = FRESH_DAY.duplicate()


static func benches(state: Dictionary) -> int:
	return state.builds.filter(func(b): return b.what == "bench").size()


# Which of a day's vehicles (by place in the plan) have a loose tray board: a semi and a ute,
# never Col's and never the last to arrive. A kind that isn't there is made up by a caravan.
static func loose_boards(vehicles: Array, col: int) -> Array:
	var chosen := []
	var missing := 0
	for kind in ["semi", "ute"]:
		var found := _pick(vehicles, col, chosen, kind)
		if found < 0:
			missing += 1
		else:
			chosen.append(found)
	for i in missing:
		var caravan := _pick(vehicles, col, chosen, "caravan")
		if caravan >= 0:
			chosen.append(caravan)
	return chosen


static func _pick(vehicles: Array, col: int, chosen: Array, kind: String) -> int:
	for i in vehicles.size() - 1:
		if i != col and vehicles[i].kind == kind and not chosen.has(i):
			return i
	return -1


static func buy_planks(world: World) -> String:
	var state := world.state
	if state.today.planks_bought:
		return "No more planks on offer today."
	if state.money < Tuning.EXTRA_PLANKS_COST:
		return "Planks are $%d and we've only got $%d." % [Tuning.EXTRA_PLANKS_COST, state.money]
	state.today.planks_bought = true
	state.money -= Tuning.EXTRA_PLANKS_COST
	state.wood.planks += Tuning.EXTRA_PLANKS
	return ""


static func _build(world: World, player: String, args: Dictionary) -> String:
	match args.what:
		"bench":
			return _build_bench(world, player, args.cell)
		"parking":
			return _build_parking(world, player)
	return "You can't build that."


static func _build_bench(world: World, player: String, cell: Vector2i) -> String:
	var state := world.state
	if state.wood.planks < Tuning.BENCH_PLANKS:
		return "A bench takes %d planks and we've only got %d." % [Tuning.BENCH_PLANKS, state.wood.planks]
	if Layout.what_is_at(cell) == "outside":
		return "That's off the map."
	if not Layout.BENCH_AREA.has_point(cell):
		return "Benches go out the front."
	if state.builds.any(func(b): return b.cell == cell):
		return SOMETHING_THERE
	state.wood.planks -= Tuning.BENCH_PLANKS
	state.builds.append({"what": "bench", "cell": cell, "by": player})
	return ""


static func _build_parking(world: World, player: String) -> String:
	var state := world.state
	if state.today.parking_built:
		return "The yard's already stretched for today."
	if state.wood.planks < Tuning.PARKING_PLANKS:
		return "Parking takes %d planks and we've only got %d." % [Tuning.PARKING_PLANKS, state.wood.planks]
	if state.yard.squares + Tuning.PARKING_SQUARES > Layout.max_squares():
		return "The yard can't stretch any further."
	state.wood.planks -= Tuning.PARKING_PLANKS
	state.today.parking_built = true
	state.builds.append({"what": "parking", "cell": Layout.yard_cell(state.yard.squares + 1), "by": player})
	state.yard.squares += Tuning.PARKING_SQUARES
	return ""


static func _patch(world: World, player: String, args: Dictionary) -> String:
	var state := world.state
	var found: Array = state.yard.vehicles.filter(func(v): return v.id == args.vehicle)
	if found.is_empty():
		return "They've gone."
	var vehicle: Dictionary = found[0]
	if vehicle.square == 0:
		return "They're still on the road."
	if not vehicle.loose:
		return "That tray board's fine."
	vehicle.loose = false
	vehicle.seconds_left = maxf(vehicle.seconds_left - Tuning.LOOSE_BOARD_EXTRA_SECONDS, 0.0)
	state.money += Tuning.PATCH_PAY
	state.tonight.takings += Tuning.PATCH_PAY
	state.tonight.patches.append({"vehicle": vehicle.kind, "col": vehicle.col, "by": player})
	world.send_event("patched", {"vehicle": vehicle.id, "by": player, "pay": Tuning.PATCH_PAY})
	return ""
