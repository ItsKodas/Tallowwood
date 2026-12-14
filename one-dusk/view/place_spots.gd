class_name PlaceSpots
extends RefCounted

# Where the mouse can put a vehicle, a bench and more parking. Each takes (view, me, spot), with the spot on the map
# the mouse points at, and gives {rect, why, do}: what to outline, why it can't go there, and what a click does.
# {} means there's nothing to place any more. The host has the last word, with the same reasons.

const NOWHERE := {"rect": Rect2(), "why": "", "do": {}}
# How far off the row the mouse can be and still mean it.
const NEAR_THE_ROW := 1.0


static func park(view: Dictionary, _me: String, spot: Vector2, vehicle_id: int) -> Dictionary:
	var vehicle: Variant = YardWords.find(view.yard.vehicles, vehicle_id)
	if vehicle == null or vehicle.square > 0:
		return {}
	if not row(view).grow_individual(0.0, NEAR_THE_ROW, 0.0, NEAR_THE_ROW).has_point(spot):
		return NOWHERE
	var square := lowest(floori(spot.x) - Layout.YARD_ROW_START.x + 1, vehicle.squares, view.yard.squares)
	var rect := Rect2(Layout.yard_cell(square), Vector2(vehicle.squares, 1))
	if not _is_free(square, vehicle.squares, view.yard):
		return {"rect": rect, "why": "There's already someone there.", "do": {}}
	return {"rect": rect, "why": "", "do": {"ask": "park", "args": {"vehicle": vehicle_id, "square": square}}}


static func bench(view: Dictionary, _me: String, spot: Vector2) -> Dictionary:
	if not Allowed.now("build", view):
		return {}
	var cell := Vector2i(spot.floor())
	if Layout.what_is_at(cell) == "outside":
		return NOWHERE
	var why := _why_no_bench(view, cell)
	return {"rect": Rect2(cell, Vector2.ONE), "why": why, "do": {} if why != "" else _build("bench", cell, _can_bench.bind(cell))}


# It always goes at the end of the row, so there's only one place to click.
static func parking(view: Dictionary, me: String, spot: Vector2) -> Dictionary:
	if not can_stretch(view, me):
		return {}
	var rect := Rect2(Layout.yard_cell(view.yard.squares + 1), Vector2(Tuning.PARKING_SQUARES, 1))
	return {"rect": rect, "why": "", "do": _build("parking", Vector2i(rect.position), can_stretch) if rect.has_point(spot) else {}}


static func can_stretch(view: Dictionary, _me := "") -> bool:
	return (Allowed.now("build", view) and not view.today.parking_built and view.wood.planks >= Tuning.PARKING_PLANKS
		and has_road_left(view))


static func has_road_left(view: Dictionary) -> bool:
	return view.yard.squares + Tuning.PARKING_SQUARES <= Layout.max_squares()


# The whole row of squares, and the middle of it for the camera.
static func row(view: Dictionary) -> Rect2:
	return Rect2(Layout.YARD_ROW_START, Vector2(view.yard.squares, 1))


static func row_middle(view: Dictionary) -> Vector2:
	return row(view).get_center()


# A vehicle goes with its middle where you point, pulled in at the ends of the row.
static func lowest(pointed_at: int, squares: int, row_squares: int) -> int:
	return clampi(pointed_at - (squares - 1) / 2, 1, row_squares - squares + 1)


# The first place long enough for it, or 0.
static func first_gap(vehicle: Dictionary, yard: Dictionary) -> int:
	for square in range(1, yard.squares - vehicle.squares + 2):
		if _is_free(square, vehicle.squares, yard):
			return square
	return 0


static func _is_free(square: int, squares: int, yard: Dictionary) -> bool:
	return yard.vehicles.all(func(other): return other.square == 0 or square >= other.square + other.squares or other.square >= square + squares)


static func _why_no_bench(view: Dictionary, cell: Vector2i) -> String:
	if view.wood.planks < Tuning.BENCH_PLANKS:
		return "A bench takes %d planks and we've only got %d." % [Tuning.BENCH_PLANKS, view.wood.planks]
	if not Layout.BENCH_AREA.has_point(cell):
		return "Benches go out the front."
	return Building.SOMETHING_THERE if view.builds.any(func(build): return build.cell == cell) else ""


static func _can_bench(view: Dictionary, _me: String, cell: Vector2i) -> bool:
	return Allowed.now("build", view) and _why_no_bench(view, cell) == ""


static func _build(what: String, cell: Vector2i, still: Callable) -> Dictionary:
	return {"ask": "build", "args": {"what": what, "cell": cell}, "still": still, "facing": Vector2(cell) + Vector2(0.5, 0.5)}
