extends "res://tools/trailer/scene.gd"

# First thing in the morning, clear: the empty roadside and the bush, and the four mates strolling onto the land from the
# road side, together.

const HOUR := 7.0
# Where each comes from, on the verge beside the road, and where they stop, close together on the start's clearing. Each
# sets off a little after the one before, so they don't march in step.
const WALKS := {
	"Jo": {"from": Vector2(43.3, -1.4), "to": Vector2(43.3, 3.6), "sets_off": 0.0, "looks": 1.2},
	"Sam": {"from": Vector2(44.3, -1.9), "to": Vector2(44.4, 3.1), "sets_off": 0.25, "looks": 2.0},
	"Bec": {"from": Vector2(45.5, -1.3), "to": Vector2(45.6, 3.9), "sets_off": 0.1, "looks": 2.3},
	"Tom": {"from": Vector2(46.4, -0.7), "to": Vector2(46.5, 3.4), "sets_off": 0.4, "looks": 1.9},
}
# How long they take, in seconds of the shot, slowing to a stop.
const WALK_FOR := 3.6
# The camera starts on the verge, looking back from the land at the road, so they come towards it.
const CAMERA := Vector2(44.5, 1.0)


func setup(stage) -> void:
	stage.hour(HOUR)
	stage.weather("clear")
	stage.look(CAMERA, stage.turn, stage.zoom)
	for name in WALKS:
		_pose(stage, name, 0.0)


func step(stage, into: float, _length: float) -> void:
	for name in WALKS:
		_pose(stage, name, into)


func _pose(stage, name: String, into: float) -> void:
	var walk: Dictionary = WALKS[name]
	var share := clampf((into - walk.sets_off) / WALK_FOR, 0.0, 1.0)
	# Easing out, so they amble to a stop rather than halt.
	var spot: Vector2 = walk.from.lerp(walk.to, 1.0 - pow(1.0 - share, 2.0))
	# Once they're there, they look about at the land, and at each other.
	var facing: float = (walk.to - walk.from).angle() if share < 1.0 else walk.looks
	stage.mate(name, spot, facing, "", "")
