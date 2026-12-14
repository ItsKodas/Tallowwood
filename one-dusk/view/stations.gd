class_name Stations
extends RefCounted

# Which station someone is at. Besides the names in Layout.STATIONS, these can be used too:
# "vehicle:7" and "crate:12", with the id, and BUILD_AREA.

const REACH := 1.5
const BUILD_AREA := "build_area"
const VEHICLE := "vehicle:"
const CRATE := "crate:"
# How much further away something can be and still win, because you're looking at it.
const FACING_COUNTS := 0.5
# With a plate in hand, anyone still waiting for food comes before everything else within reach.
const PLATE_COUNTS := 10.0
const SEAT_SIZE := 0.4
# Crates put on the ground by hand have no place of their own, so they go beside the shelves.
const PILE := Rect2(18.4, 1.1, 1.8, 1.8)
const PILE_ROW := 3


# The nearest one within reach, or "". Facing is an angle on the map, as in Session.move.
# seated is {vehicle id: [seats]}, as in YardLook.seated. A diner at a bench stands for their vehicle.
static func near(spot: Vector2, facing: float, view: Dictionary, seated := {}, has_plate := false) -> String:
	var best := ""
	var best_score := INF
	var all := places(view)
	var tries := all.keys().map(func(name): return [name, all[name]])
	for id in seated:
		for seat in seated[id]:
			tries.append([VEHICLE + str(id), Rect2(YardSpots.seat_spot(seat), Vector2.ZERO).grow(SEAT_SIZE / 2.0)])
	for one in tries:
		var name: String = one[0]
		var rect: Rect2 = one[1]
		var closest := spot.clamp(rect.position, rect.end)
		var distance := spot.distance_to(closest)
		if distance > REACH:
			continue
		var looking_away := (1.0 - cos(angle_difference(facing, (closest - spot).angle()))) if distance > 0.0 else 0.0
		var score := distance + FACING_COUNTS * looking_away
		if has_plate and name.begins_with(VEHICLE) and _is_anyone_hungry(number_in(name), view):
			score -= PLATE_COUNTS
		if score < best_score:
			best = name
			best_score = score
	return BUILD_AREA if best == "" and Rect2(Layout.BENCH_AREA).has_point(spot) else best


static func _is_anyone_hungry(vehicle_id: int, view: Dictionary) -> bool:
	return view.yard.diners.any(func(diner): return diner.vehicle == vehicle_id and StationWords.is_waiting(diner))


# Everything with a place on the map: {name: Rect2}.
static func places(view: Dictionary) -> Dictionary:
	var out := {}
	for name in Layout.STATIONS:
		out[name] = Rect2(Layout.STATIONS[name])
	for vehicle in view.yard.vehicles:
		out[VEHICLE + str(vehicle.id)] = YardSpots.vehicle_rect(vehicle, view.yard.vehicles)
	var spots := ground_spots(view)
	for id in spots:
		out[CRATE + str(id)] = Rect2(spots[id], Vector2.ZERO).grow(0.3)
	return out


# The middle of every crate on the ground, by id.
static func ground_spots(view: Dictionary) -> Dictionary:
	var out := {}
	var piled := 0
	for id in view.crates:
		var crate: Dictionary = view.crates[id]
		if crate.where != "ground":
			continue
		if crate.has("position"):
			out[id] = crate.position
		else:
			var place := Vector2(piled % PILE_ROW + 0.5, piled / PILE_ROW % PILE_ROW + 0.5) / PILE_ROW
			out[id] = PILE.position + PILE.size * place
			piled += 1
	return out


# 7 for "vehicle:7", and 0 for a station with no id.
static func number_in(station: String) -> int:
	return station.get_slice(":", 1).to_int() if station.contains(":") else 0
