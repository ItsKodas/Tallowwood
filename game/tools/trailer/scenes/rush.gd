extends "res://tools/trailer/scene.gd"

# The dusk rush, about half past six, at the place grown: close in on the two counters. Jo and Sam serve, each at their own
# counter, and Bec and Tom make food at the prep tables behind them. A line of three waits at each counter, cars and a ute are
# parked along the road, and each counter hands one over while we watch. The travellers are the traffic sim's own, brought in
# before the shot as first_dusk brings its own.

const Place := preload("res://tools/trailer/place.gd")

const HOUR := 18.5
const LUCK := 23
const FIRST_ID := 6100
# Who's come, three for each counter, each kept to columns along the road while choosing where to stop (see Place.bring).
# Six is all the roadside holds within reach of the counters: each stops within 20 of its counter, on the game's own 2-tile
# steps, with room to pull out round the one in front (Traffic._leaves_room). So there's no one in for a rest at the barbecue
# this time; first_dusk has them. They're brought nearest the start first, so each later one only needs room to pull out.
# The path to the stall's door keeps its own bit of roadside clear, as it does in the game.
const TRAVELLERS := [
	{"kind": "car", "comes": "eat", "within": Vector2i(23, 25)},
	{"kind": "car", "comes": "eat", "within": Vector2i(31, 33)},
	{"kind": "car", "comes": "eat", "within": Vector2i(39, 41)},
	{"kind": "ute", "comes": "eat_two", "within": Vector2i(47, 51)},
	{"kind": "car", "comes": "eat_two", "within": Vector2i(56, 58)},
	{"kind": "car", "comes": "eat_two", "within": Vector2i(64, 66)},
]
# Seconds the game runs on once they've all pulled in, so they're out of their cars and in the queues.
const SETTLES := 6.0
# A rush, but nobody's flustered: an order's handed over this long after it's made, so each counter hands over one in the shot
# and its line of three is two at the end.
const SERVES_AFTER := 5.5
# Drivers decide at the road sign, and can only pull in about 20 tiles past it. Where the stall's sign stands, the last of
# the six would have nowhere it could reach, so for this shot the sign stands past the new room.
const SIGN := Vector2i(51, 0)

# In the new room, so the roof and front wall make way, as they do for whoever's in it, and both counters are seen. Far
# enough from the wall between the rooms that its drift never reaches it: the camera is the host's spot, and the game would
# push it off the wall, which shows as a jump (test_cameras_stand_clear).
const CAMERA := Vector2(46.8, 4.1)
const BEC := Vector2(42.95, 4.45)
const TOM := Vector2(46.95, 4.45)

var _ordered := {}


func setup(stage) -> void:
	stage.hour(HOUR)
	stage.weather("clear")
	stage.look(CAMERA, stage.turn, stage.zoom)
	Place.quiet_traffic(LUCK, FIRST_ID)
	Place.build_grown(stage)
	Session.world.set_build(Place.find("sign"), {"cell": SIGN})
	_pose(stage)
	Place.bring(TRAVELLERS, SETTLES)


func step(stage, into: float, _length: float) -> void:
	_pose(stage)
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


# {counter id: who serves there}: Jo at the stall's, Sam at the new room's.
func _servers() -> Dictionary:
	var out := {}
	for id in Session.state.builds:
		var build: Dictionary = Session.state.builds[id]
		if build.what == "counter":
			out[id] = "Jo" if build.cell == Place.COUNTER else "Sam"
	return out


func _pose(stage) -> void:
	var servers := _servers()
	for id in servers:
		var name: String = servers[id]
		stage.mate(name, Dishes.behind(Session.state, Session.state.builds[id]), -PI / 2.0, "", "")
		# A plate of everything on their counter's menu ready, always.
		var menu: Array = Place.MENU if name == "Jo" else Place.MENU_TWO
		if Session.state.people[name].get("plates", []).size() < menu.size():
			Session.world.set_person(name, {"plates": menu.duplicate()})
	stage.mate("Bec", BEC, PI / 2.0, "lettuces", "")
	stage.mate("Tom", TOM, PI / 2.0, "pumpkins", "")
