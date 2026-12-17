extends "res://tools/trailer/scene.gd"

# Midday: the mates put up a little stall with their hammers, a step at a time, as the game builds it: the floor, the walls
# with a door and a serving window, the kitchen and the counter, the roof, the sign and the menu board, and a barbecue out
# front for travellers. Once it's done they stop and look at it.

const Place := preload("res://tools/trailer/place.gd")

const HOUR := 12.5
# When each of Place.STEPS goes up, in seconds into the shot.
const WHEN := [0.5, 1.9, 3.3, 4.5, 5.9, 7.3, 8.6]
# Who puts each one up.
const BY := ["Sam", "Jo", "Bec", "Sam", "Tom", "Jo", "Bec"]
# Round the outside, close by, facing the stall. None goes near where the barbecue goes.
const SPOTS := {
	"Jo": Vector2(41.25, 3.7),
	"Sam": Vector2(43.45, 2.2),
	"Bec": Vector2(46.75, 4.3),
	"Tom": Vector2(45.0, 1.75),
}
# Once it's all up, they put their hammers down this long after.
const DOWN_AFTER := 0.6
# Looking at the stall's front.
const CAMERA := Vector2(44.2, 2.2)

var _done := 0


func setup(stage) -> void:
	stage.hour(HOUR)
	stage.weather("clear")
	stage.look(CAMERA, stage.turn, stage.zoom)
	Place.clear_yard()
	_pose(stage, 0.0)


func step(stage, into: float, _length: float) -> void:
	while _done < Place.STEPS.size() and into >= WHEN[_done]:
		Place.build(stage, Place.STEPS[_done], BY[_done])
		_done += 1
	_pose(stage, into)


func _pose(stage, into: float) -> void:
	var is_working: bool = into < WHEN.back() + DOWN_AFTER
	var middle := Plot.middle(Place.FLOOR)
	for name in SPOTS:
		var spot: Vector2 = SPOTS[name]
		stage.mate(name, spot, (middle - spot).angle(), "hammer", "hammer" if is_working else "")
