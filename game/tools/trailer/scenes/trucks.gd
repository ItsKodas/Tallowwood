extends "res://tools/trailer/scene.gd"

# Road trains in the long bays, and one more coming in.

const Place := preload("res://tools/trailer/place.gd")
const HOUR := 18.9

var _sent := 0


func _init() -> void:
	stop = "everything"


func setup(stage) -> void:
	stage.weather("clear")
	for i in 4:
		stage.mate(stage.MATES[i], Vector2(36.0 + i, 9.0), PI, "", "")
	# Nobody else on this side of the road, and no parking past the bays, so the trucks get them.
	var traffic: Traffic = Session.world.traffic
	traffic._until_next[0] = 1e9
	traffic._until_hungry = 1e9
	Session.world.change({"do": "no_parking", "by": Session.me, "from": 28, "to": Plot.SIZE.x, "is_on": true})
	Place.run_on(stage, HOUR, 60.0, 8, 0.0, _send)
	Session.world.change({"do": "no_parking", "by": Session.me, "from": 28, "to": Plot.SIZE.x, "is_on": false})
	stage.look(Vector2(10.0, 1.0), stage.turn, stage.zoom)


# One's there already when it starts, and the other's just pulling in.
func _send(left: float) -> void:
	if left <= [50.0, 13.0, -1.0][_sent]:
		_sent += 1
		var truck: Dictionary = Session.world.traffic.add(true, "semi")
		truck.merge({"wants": [], "rests": false, "hungry": ["salad_sandwich"]}, true)
