extends "res://tools/trailer/scene.gd"

# Down in the mine by lantern light, near the ore cart: all four at the rock face, and it breaks as they swing. The digging is the
# game's own, a swing at a time.

const Place := preload("res://tools/trailer/place.gd")
# Where each of them digs, across the back of the room, and when they start.
const DIGS := {"Sam": [46, 0.0], "Jo": [47, 0.2], "Bec": [49, 0.1], "Tom": [50, 0.3]}
const FACE_Y := -177
const LANTERNS: Array[Vector2i] = [Vector2i(47, -170), Vector2i(50, -173), Vector2i(47, -174)]
# The Rust takes iron.
const PICK := Metals.PICKAXE
const SWING := Homestead.SWING_SECONDS

var _swings := {}
var _at := {}
var _was := 0.0


func _init() -> void:
	stop = "rust"


func setup(stage) -> void:
	stage.weather("clear")
	Place.light(stage, 12.0)
	for cell in LANTERNS:
		var why := Lanterns.why_not(Session.state, cell, Lanterns.STANDS)
		if why != "":
			push_error("The trailer can't stand a lantern at %s: %s" % [cell, why])
		Session.state.mine.lanterns[cell] = Lanterns.STANDS
	stage.go(Mine.IN_MINE)
	for name: String in DIGS:
		var bar: Array = Session.state.people[name].bar.duplicate()
		bar[1] = {"item": PICK, "count": 1}
		Session.world.set_person(name, {"bar": bar, "off_hand": {"item": "flashlight", "count": 1}, "light_on": true})
	_pose(stage, 0.0)
	stage.look(Vector2(47.8, -173.4), stage.turn, stage.zoom)


func step(stage, into: float, _length: float) -> void:
	_pose(stage, into - _was)
	_was = into
	for name: String in DIGS:
		var swings := floori((into - DIGS[name][1]) / SWING)
		if swings > _swings.get(name, 0):
			_swings[name] = swings
			var why: String = Session.world.digging._dig(name, _rock(name), PICK)
			if why != "":
				push_error("The trailer has %s digging what they can't: %s" % [name, why])


# The first tile of rock left in front of them.
func _rock(name: String) -> Vector2i:
	var cell := Vector2i(DIGS[name][0], FACE_Y)
	while Mine.is_floor(cell):
		cell.y -= 1
	return cell


# They step up as the rock goes, no faster than they'd walk.
func _pose(stage, seconds: float) -> void:
	for name: String in DIGS:
		var to := Vector2(_rock(name)) + Vector2(0.5, 1.75)
		_at[name] = _at.get(name, to).move_toward(to, Place.WALKS * seconds)
		stage.mate(name, _at[name], -PI / 2.0, PICK, "pickaxe")
