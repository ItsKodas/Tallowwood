class_name Place
extends Node3D

# The whole roadhouse, drawn from what Session.state_changed says. It never asks for anything.

const LAMPS := [
	{"at": Vector3(12.0, 2.1, 3.2), "energy": 1.3, "range": 6.0},
	{"at": Vector3(16.4, 2.1, 2.9), "energy": 1.3, "range": 5.0},
	{"at": Vector3(14.0, 2.2, 10.6), "energy": 0.8, "range": 5.5},
	{"at": Vector3(2.2, 2.2, 9.0), "energy": 0.9, "range": 5.0},
	{"at": Vector3(3.0, 2.2, 4.0), "energy": 0.6, "range": 5.0},
	{"at": Vector3(21.0, 2.0, 3.0), "energy": 0.8, "range": 4.0},
]
const LAMP_COLOR := Color("ffd9a0")

var view := {}
var sky := SkyLight.new()
var yard := YardLook.new()

var _land := Land.new()
var _garden := Garden.new()
var _stores := Stores.new()
var _roadside := Roadside.new()
var _hearths := {"sauce": Hearth.new("sauce"), "meat": Hearth.new("meat")}
var _lamps: Array[OmniLight3D] = []
var _marker := StationMarker.new()


func _init() -> void:
	for part in [_land, sky, _garden, _stores, _roadside, yard, _marker] + _hearths.values():
		add_child(part)
	for lamp in LAMPS:
		var light := OmniLight3D.new()
		light.position = lamp.at
		light.omni_range = lamp.range
		light.light_color = LAMP_COLOR
		_lamps.append(light)
		add_child(light)


# Forgets the last game, ready for another.
func clear() -> void:
	view = {}
	yard.queue_free()
	yard = YardLook.new()
	add_child(yard)
	sky.clear()
	_land.set_wet(false)


func show_view(new_view: Dictionary) -> void:
	view = new_view
	sky.show_hour(view)
	_land.set_wet(sky.weather == "storm")
	_garden.show_beds(view.beds)
	_stores.show_stores(view)
	_roadside.show_roadside(view)
	yard.show_yard(view)
	for pot in _hearths:
		_hearths[pot].show_pot(view.pots[pot], view.crates, view.now)


func hear(event: Dictionary) -> void:
	yard.hear(event)


# The station someone standing here would use, or "". Facing is an angle on the map, and settles close calls.
# me is whose hands to look in, if anyone's: with a plate in them, a seated diner comes before a pot or a fire.
func station_near(spot: Vector3, facing := 0.0, me := "") -> String:
	if view.is_empty():
		return ""
	return Stations.near(Vector2(spot.x, spot.z), facing, view, yard.seated(), StationWords.is_carrying_a_plate(view, me))


# Puts corners around one station, or none. A vehicle's benches get them too, if its people are sitting there.
func highlight(station: String) -> void:
	var places := Stations.places(view) if station != "" else {}
	if station == Stations.BUILD_AREA:
		places[station] = Rect2(Layout.BENCH_AREA)
	var rects := [places[station]] if places.has(station) else []
	if station.begins_with(Stations.VEHICLE):
		for seat in yard.seated().get(Stations.number_in(station), []):
			var bench := Rect2(seat.x, seat.y, 1.0, 1.0)
			if not rects.has(bench):
				rects.append(bench)
	_marker.surround(rects)


func _process(delta: float) -> void:
	sky.step(delta)
	yard.show_lamps(sky.light.lamps)
	for i in _lamps.size():
		_lamps[i].light_energy = LAMPS[i].energy * sky.light.lamps
		_lamps[i].visible = sky.light.lamps > 0.01
