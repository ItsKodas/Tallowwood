extends "res://tools/trailer/scene.gd"

# Days fly past. The camera holds still on the place for four days, each from first light to the lights coming on at night,
# so the light and the shadows sweep round and the colour goes from morning to gold to night. Then it's straight to the next
# morning. Between days the place grows a step (Place.GROWS): the garden, a second room, paths and a picnic area, string
# lights, and the garden comes up by the day, as the game grows it. Each dusk more travellers come.
#
# The days never get to midnight, so the game's own end of the day never runs: no morning card, nobody passes out, nothing's
# saved and no wages are paid. The scene sets the clock and the day itself, and the day has already started.

const Place := preload("res://tools/trailer/place.gd")

const DAYS := 4
# How the clock goes through each day, as {share of the day's time: hour}: quickly through the morning, slower through the
# gold of the evening and the lights coming on.
const CLOCK := {0.0: 6.0, 0.3: 12.5, 0.55: 17.0, 0.85: 20.0, 1.0: 21.0}
# From this share of each day the mates are at the counters and the travellers are there.
const DUSK := 0.55
# Who comes each dusk: more each day. See Place.bring.
# They stop where they're seen, or just past the edges: columns along the road, from and to.
const IN_VIEW := Vector2i(27, 61)
const TRAVELLERS := [
	[{"kind": "car", "comes": "eat", "within": IN_VIEW}],
	[{"kind": "car", "comes": "eat_two", "within": IN_VIEW}, {"kind": "ute", "comes": "eat", "within": IN_VIEW}],
	[{"kind": "car", "comes": "rest", "within": IN_VIEW}, {"kind": "car", "comes": "eat_two", "within": IN_VIEW},
		{"kind": "ute", "comes": "eat", "within": IN_VIEW}],
	[{"kind": "ute", "comes": "rest", "within": IN_VIEW}, {"kind": "car", "comes": "eat_two", "within": IN_VIEW},
		{"kind": "car", "comes": "eat", "within": IN_VIEW}, {"kind": "car", "comes": "eat", "within": IN_VIEW}],
]
# Seconds the game runs on once the last of them has pulled in, so they're out of their cars and at the counters.
const SETTLES := 3.0
const LUCK := 11
const FIRST_ID := 5200
# How long whoever's at a counter takes to hand it over once it's ordered.
const SERVES_AFTER := 0.9

# Where the camera holds: inside the stall, so its roof and front wall make way, as they do for whoever's in it, and the
# mates at the counters are seen.
const CAMERA := Vector2(43.6, 4.4)

# What the mates are doing through the day, each day: {name: [spot, facing, held, work]}. At dusk they're at the counters and
# the prep tables, once there's a second.
const MORNINGS := [
	{"Bec": [Vector2(37.5, 10.4), -PI / 2.0, "hoe", "hoe"], "Sam": [Vector2(39.6, 10.4), -2.2, "watering_can", ""],
		"Jo": [Vector2(43.0, 2.2), 0.3, "wood", ""], "Tom": [Vector2(41.2, 7.4), -2.4, "hoe", "hoe"]},
	{"Jo": [Vector2(47.1, 2.3), PI / 2.0, "hammer", "hammer"], "Tom": [Vector2(50.6, 4.5), PI, "hammer", "hammer"],
		"Bec": [Vector2(38.4, 10.4), -PI / 2.0, "watering_can", ""], "Sam": [Vector2(43.0, 4.45), PI / 2.0, "lettuces", ""]},
	{"Tom": [Vector2(37.4, 5.5), -2.0, "hammer", "hammer"], "Sam": [Vector2(40.6, 3.6), PI, "hammer", "hammer"],
		"Bec": [Vector2(36.5, 10.4), -PI / 2.0, "hoe", "hoe"], "Jo": [Vector2(41.0, 1.6), PI, "hammer", "hammer"]},
	{"Jo": [Vector2(35.0, 2.6), PI / 2.0, "hammer", "hammer"], "Tom": [Vector2(40.6, 7.6), -PI / 2.0, "hammer", "hammer"],
		"Bec": [Vector2(38.5, 10.4), -PI / 2.0, "lettuces", ""], "Sam": [Vector2(46.95, 4.45), PI / 2.0, "lettuces", ""]},
]

var _day := 0
var _travellers_in := false
# {counter id: when its ticket came in, or -1}
var _ordered := {}


func setup(stage) -> void:
	stage.look(CAMERA, stage.turn, stage.zoom)
	Place.quiet_traffic(LUCK, FIRST_ID)
	Place.clear_grown_yard()
	Place.build_all(stage)
	Place.grow(stage, Place.GROWS[0])
	Place.stock()
	_start_day(stage)


func step(stage, into: float, length: float) -> void:
	var each := length / DAYS
	var today := mini(int(into / each), DAYS - 1)
	while _day < today:
		_day += 1
		_next_day(stage)
	var through := clampf((into - today * each) / each, 0.0, 1.0)
	_set_hour(stage, hour_at(through))
	if through >= DUSK and not _travellers_in:
		_travellers_in = true
		_pose(stage, true)
		Place.bring(TRAVELLERS[_day], SETTLES)
	_pose(stage, _travellers_in)
	if _travellers_in:
		_serve(into)


# The hour at that share of the way through a day.
static func hour_at(through: float) -> float:
	var shares := CLOCK.keys()
	for i in range(1, shares.size()):
		if through <= shares[i]:
			var from: float = shares[i - 1]
			return lerpf(CLOCK[from], CLOCK[shares[i]], (through - from) / (shares[i] - from))
	return CLOCK[shares.back()]


# The light goes straight to the hour, every frame, rather than chasing it as it does when the clock runs normally: in a
# time-lapse, the light is the clock.
func _set_hour(stage, hour: float) -> void:
	Session.state.hour = hour
	stage.main._sky.clear()


func _start_day(stage) -> void:
	_set_hour(stage, hour_at(0.0))
	# The weather's forced for a day at a time, so it's clear again each morning.
	stage.weather("clear")
	_travellers_in = false
	_ordered.clear()
	_pose(stage, false)


# Straight on to the next morning: the day's count goes up, the place has grown a step overnight, and last night's
# travellers have gone. The game's own end of the day never runs.
func _next_day(stage) -> void:
	Session.state.day += 1
	Session.world.traffic.clear()
	for id in _counters():
		Session.world.set_build(id, {"ticket": null, "waiting": 0, "served_by": ""})
	Place.grow(stage, Place.GROWS[_day])
	Place.stock()
	Session.traffic_moved.emit(Session.world.traffic.packed())
	_start_day(stage)


func _counters() -> Array:
	return Session.state.builds.keys().filter(func(id): return Session.state.builds[id].what == "counter")


# Who serves at which counter: Jo at the stall's, and Sam at the new room's once it's there.
func _servers() -> Dictionary:
	var out := {}
	for id in _counters():
		out[id] = "Jo" if Session.state.builds[id].cell == Place.COUNTER else "Sam"
	return out


func _pose(stage, is_dusk: bool) -> void:
	if not is_dusk:
		var morning: Dictionary = MORNINGS[_day]
		for name in morning:
			var how: Array = morning[name]
			stage.mate(name, how[0], how[1], how[2], how[3])
		return
	var servers := _servers()
	for id in servers:
		var name: String = servers[id]
		stage.mate(name, Dishes.behind(Session.state, Session.state.builds[id]), -PI / 2.0, "", "")
		if Session.state.people[name].get("plates", []).is_empty():
			Session.world.set_person(name, {"plates": (Place.MENU if name == "Jo" else Place.MENU_TWO).duplicate()})
	stage.mate("Bec", Vector2(42.95, 4.45), PI / 2.0, "lettuces", "")
	if servers.size() > 1:
		stage.mate("Tom", Vector2(46.95, 4.45), PI / 2.0, "pumpkins", "")
	else:
		stage.mate("Sam", Vector2(45.05, 4.4), PI / 2.0, "", "")
		stage.mate("Tom", Vector2(42.75, 3.55), -0.8, "", "")


# Whoever's at a counter hands over what's been ordered, a moment after.
func _serve(into: float) -> void:
	var servers := _servers()
	for id in servers:
		var ticket: Variant = Session.state.builds[id].get("ticket")
		if ticket == null:
			_ordered.erase(id)
			continue
		if not _ordered.has(id):
			_ordered[id] = into
		elif into - _ordered[id] >= SERVES_AFTER and Session.world.kitchen.serve(servers[id], id) == "":
			_ordered.erase(id)
