extends "res://tools/trailer/scene.gd"

# Close on the diner's kitchen in the rush, with all four of them at it: someone on the counter, someone on the fryer, someone on the
# knife and someone carrying.

const Place := preload("res://tools/trailer/place.gd")
const HOUR := 18.8
const IN := -PI / 2.0
const RUNS_FOR := 70.0
# They let the line build for this long before it starts.
const LINE_BUILDS := 30.0
# One more hungry driver this often, on top of the game's own: about what ten friends would get.
const HUNGRY_EVERY := 10.0

# What each of them does, as Place.act has it.
var does := {
	"Jo": [[0.0, Vector2(54.5, 4.4), IN, "", ""]],
	"Tom": [[0.0, Vector2(53.5, 4.6), PI, "", ""], [1.6, Vector2(53.6, 5.6), PI, "hot_chips", ""], [3.2, Vector2(53.5, 4.6), PI, "", ""]],
	"Sam": [[0.0, Vector2(54.9, 7.6), PI / 2.0, "", "knife"], [2.6, Vector2(56.4, 4.5), IN, "salad_sandwich", ""]],
	"Bec": [[0.0, Vector2(57.0, 7.3), PI / 2.0, "", ""], [0.5, Vector2(53.7, 6.6), PI, "", ""], [2.4, Vector2(58.8, 6.4), 0.0, "loaves", ""]],
}
# When whoever's at the oven takes the bread out, and when they put more flour in, in seconds.
var bread_out := 2.4
var flour_in := INF
# How long one order takes at a till, in seconds.
var order_takes := 0.0
var luck := 6
var camera := Vector2(54.3, 4.5)

var _served_at := {}
var _has_bread_out := false
var _has_flour_in := false


func _init() -> void:
	stop = "everything"


func setup(stage) -> void:
	stage.weather("clear")
	_act(stage, 0.0)
	Place.run_on(stage, HOUR, RUNS_FOR, luck, HUNGRY_EVERY, func(left: float) -> void:
		if left > LINE_BUILDS:
			_serve())
	Place.fry(Place.all_of("fryer")[0], 6.0)
	# Baked, and still hot.
	Place.bake(Place.all_of("oven")[0], "flour", 62.0)
	stage.look(camera, stage.turn, stage.zoom)


func step(stage, into: float, _length: float) -> void:
	_act(stage, into)
	_bake(into)
	_serve()


func _act(stage, into: float) -> void:
	for name: String in does:
		Place.act(stage, name, does[name], into)


func _bake(into: float) -> void:
	var oven: int = Place.all_of("oven")[0]
	if not _has_bread_out and into >= bread_out:
		_has_bread_out = true
		Session.world.set_build(oven, {"tray": {}})
	if not _has_flour_in and into >= flour_in:
		_has_flour_in = true
		Place.bake(oven, "flour", 0.0)


# Whoever's standing at a till hands over what's been ordered there.
func _serve() -> void:
	for cell: Vector2i in [Vector2i(54, 3), Vector2i(56, 3)]:
		var till := Place.at("counter", cell)
		for name: String in does:
			if Session.world.spot_of(name).distance_to(Vector2(cell) + Vector2(0.5, 1.4)) < 0.3:
				if Session.state.builds[till].get("ticket") != null and Session.state.cook_clock - _served_at.get(till, -INF) >= order_takes:
					_served_at[till] = Session.state.cook_clock
					Place.hand_over(name, till)
