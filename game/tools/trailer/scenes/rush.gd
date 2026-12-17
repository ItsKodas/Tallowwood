extends "res://tools/trailer/scene.gd"

# The dusk rush, about half past six, at the place grown: close in on the two counters. Jo and Sam serve, each at their own
# counter, and Bec and Tom make food at the prep tables behind them. Cars, a ute and a semi are parked along the road, a queue
# waits at each counter, and a traveller who stopped for a rest cooks on the barbecue out front. The travellers are the
# traffic sim's own, brought in before the shot as first_dusk brings its own.

const Place := preload("res://tools/trailer/place.gd")

const HOUR := 18.5
const LUCK := 23
const FIRST_ID := 6100
# Who's come, each kept to columns along the road while choosing where to stop (see Place.bring). Traffic keeps left, so
# whoever's parked further along has to pull out round whoever's in front, and the semi needs most room for it. A semi stops
# past the new room for the stall's counter, cars for each counter stop out of sight either side, and a car stops last by the
# sign, for someone who's come for a rest and cooks on the barbecue: late, so they're still cooking through the shot. The
# path to the stall's door keeps its own bit of roadside clear, as it does in the game.
const TRAVELLERS := [
	{"kind": "semi", "comes": "eat", "within": Vector2i(50, 59)},
	{"kind": "car", "comes": "eat_two", "within": Vector2i(63, 70)},
	{"kind": "car", "comes": "rest", "within": Vector2i(35, 41)},
	{"kind": "car", "comes": "eat", "within": Vector2i(22, 31)},
]
# Seconds the game runs on once they've all pulled in, so they're out of their cars and in the queues.
const SETTLES := 4.0
# A rush, but nobody's flustered: an order's handed over this long after it's made.
const SERVES_AFTER := 3.0

# In the new room, so the roof and front wall make way, as they do for whoever's in it, and both counters are seen.
const CAMERA := Vector2(46.6, 3.9)
const BEC := Vector2(42.95, 4.45)
const TOM := Vector2(46.95, 4.45)

var _ordered := {}


func setup(stage) -> void:
	stage.hour(HOUR)
	stage.weather("clear")
	stage.look(CAMERA, stage.turn, stage.zoom)
	Place.quiet_traffic(LUCK, FIRST_ID)
	Place.build_grown(stage)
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
