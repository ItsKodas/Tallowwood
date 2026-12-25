extends "res://tools/trailer/scene.gd"

# Down in the mine, near the ore cart: Jo and Bec at the rock face, and it breaks as they swing. Tom stands a lantern where it's dark and
# joins in, and Sam's taking ore to the cart. The digging and the lantern are the game's own.

const Place := preload("res://tools/trailer/place.gd")
# Where each of them digs, across the back of the room, and when they start.
const DIGS := {"Jo": [46, 0.2], "Bec": [48, 0.0], "Tom": [50, 1.7]}
const SAM_FROM := Vector2(45.2, -175.4)
const SAM_TO := Vector2(45.0, -172.6)
const SAM_SPEED := 0.8
const FACE_Y := -177
const LANTERNS: Array[Vector2i] = [Vector2i(46, -170), Vector2i(46, -174)]
# Tom's, where he stands it and from where, and when.
const NEW_LANTERN := Vector2i(50, -174)
const TOM_FROM := Vector2(51.5, -171.5)
const TOM_STOPS := Vector2(50.5, -172.9)
const HANGS_AT := 1.2
# The Rust takes iron.
const PICK := Metals.PICKAXE
const SWING := Homestead.SWING_SECONDS

var _swings := {}
var _at := {}
var _was := 0.0
var _has_hung := false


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
	for name: String in stage.MATES:
		var bar: Array = Session.state.people[name].bar.duplicate()
		bar[1] = {"item": PICK, "count": 1}
		if name == "Tom":
			bar[2] = {"item": Lanterns.ITEM, "count": 1}
		Session.world.set_person(name, {"bar": bar, "off_hand": {"item": "flashlight", "count": 1}, "light_on": true})
	_pose(stage, 0.0)
	stage.look(Vector2(48.6, -174.2), stage.turn, stage.zoom)


func step(stage, into: float, _length: float) -> void:
	_pose(stage, into - _was)
	_was = into
	if not _has_hung and into >= HANGS_AT:
		_has_hung = true
		var no: String = Session.world.digging._hang("Tom", NEW_LANTERN, Lanterns.STANDS)
		if no != "":
			push_error("The trailer's Tom can't stand a lantern there: %s" % no)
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
	_at.Sam = _at.get("Sam", SAM_FROM).move_toward(SAM_TO, SAM_SPEED * seconds)
	stage.mate("Sam", _at.Sam, (SAM_TO - SAM_FROM).angle(), "iron_ore", "")
	for name: String in DIGS:
		if name == "Tom" and not _has_hung:
			_at[name] = _at.get(name, TOM_FROM).move_toward(TOM_STOPS, Place.WALKS * seconds)
			stage.mate(name, _at[name], -PI / 2.0, Lanterns.ITEM, "")
			continue
		var to := Vector2(_rock(name)) + Vector2(0.5, 1.75)
		_at[name] = _at.get(name, to).move_toward(to, Place.WALKS * seconds)
		stage.mate(name, _at[name], -PI / 2.0, PICK, "pickaxe")
