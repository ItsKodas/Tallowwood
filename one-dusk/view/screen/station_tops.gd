class_name StationTops
extends RefCounted

# The spot just above a station, for its key, its icons and the arrow. If the people from a vehicle are sitting at a
# bench, it's whichever of those is nearest to me.

const HEIGHTS := {
	"hill": 1.5, "creek": 1.3, "chopping_board": 1.1, "sauce_pot": 1.5, "meat_pot": 1.7, "sauce_fire": 0.8, "meat_fire": 0.8,
	"rack": 1.1, "shelves": 1.2, "pass": 1.1, "wood": 0.9, "radio": 1.7, "sign": 2.7, "drop": 0.8, Stations.BUILD_AREA: 0.6,
}
# Done at the vehicle itself, wherever its people are.
const AT_THE_VEHICLE := ["park", "patch"]
const VEHICLE_HEIGHT := 1.5
# Over someone sitting down, sign and all.
const SEAT_HEIGHT := 1.6
const CRATE_HEIGHT := 0.6


# Where the arrow points for a goal. null if it's nowhere in particular.
static func above_goal(goal: Dictionary, view: Dictionary, seated: Dictionary, me: Vector2) -> Variant:
	var station := AskPlaces.station_for(goal, view)
	return null if station == "" else above(station, view, {} if goal.get("ask", "") in AT_THE_VEHICLE else seated, me)


# seated is {vehicle id: [seats]}, as in YardLook.seated. null if the station has gone.
static func above(station: String, view: Dictionary, seated: Dictionary, me: Vector2) -> Variant:
	if station == Stations.BUILD_AREA:
		var area := Rect2(Layout.BENCH_AREA)
		var here := me if area.has_point(me) else area.get_center()
		return Vector3(here.x, HEIGHTS[station], here.y)
	var rect: Variant = Stations.places(view).get(station)
	if rect == null:
		return null
	var height: float = HEIGHTS.get(station, CRATE_HEIGHT)
	var spot: Vector2 = rect.get_center()
	if station.begins_with(Stations.VEHICLE):
		height = VEHICLE_HEIGHT
		for seat in seated.get(Stations.number_in(station), []):
			var theirs := YardSpots.seat_spot(seat)
			if height == VEHICLE_HEIGHT or theirs.distance_to(me) < spot.distance_to(me):
				spot = theirs
				height = SEAT_HEIGHT
	return Vector3(spot.x, height, spot.y)
