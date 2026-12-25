extends "res://tools/trailer/scene.gd"

# Morning, close in on the mates clearing the bush together at the edge of the start's clearing: one cuts the long grass
# with the scythe, one chops down a tree with the axe, one hoes a row, and the fourth carries the wood off. The bush goes
# down as they swing, as it does in the game: each swing that lands is one hit.

const HOUR := 8.5
# The middle of the four of them.
const CAMERA := Vector2(48.6, 6.6)

# Sam walks slowly along a strip of long grass, cutting what's in reach at each swing.
# A short strip, slowly, so she's still by the others at the end.
const GRASS := Rect2i(41, 7, 3, 2)
const SAM_FROM := Vector2(43.9, 6.6)
const SAM_TO := Vector2(42.0, 6.9)
const SAM_SPEED := 0.25
# Into the grass, and along the way she's going.
const SAM_FACES := 2.3
# Within reach of the scythe, ahead of her.
const CUTS_WITHIN := 1.25

# Tom chops down a gum, then its stump, then a wattle beside it.
const TREES := [Vector2i(45, 8), Vector2i(46, 8)]
const TOM_AT := [Vector2(45.35, 7.3), Vector2(46.45, 7.3)]

# Bec hoes a row, a tile every second swing, stepping along it as she goes.
const ROW := [Vector2i(49, 6), Vector2i(48, 6), Vector2i(47, 6), Vector2i(46, 6)]
const SWINGS_A_TILE := 2
# What they've cleared already, between them and the road, so nothing stands in front of them.
const CLEARED := Rect2i(41, 0, 20, 6)

# Jo carries an armful of wood from the trees past the others.
const JO_FROM := Vector2(47.3, 7.4)
const JO_TO := Vector2(44.2, 4.3)
const JO_SPEED := 0.55

# The game's own swing: a hit lands each time round.
const SWING := Homestead.SWING_SECONDS
# They don't all start swinging on the same frame.
const STARTS := {"Sam": 0.15, "Tom": 0.0, "Bec": 0.3}

var _swings := {"Sam": 0, "Tom": 0, "Bec": 0}
var _tree := 0
var _tilled := 0


func setup(stage) -> void:
	stage.hour(HOUR)
	stage.weather("clear")
	stage.look(CAMERA, stage.turn, stage.zoom)
	# The patch they're clearing: long grass for the scythe, the trees for the axe, and open ground for the row.
	for cell in Plot.cells(GRASS):
		_wild(cell, "grass")
	_wild(TREES[0], "gum")
	_wild(TREES[1], "wattle")
	for cell in ROW:
		_wild(cell, "")
	for cell in Plot.cells(CLEARED):
		if Session.state.wild.has(cell) and not Session.state.wild[cell] in Things.TRAMPLED:
			_wild(cell, "")
	_pose(stage, 0.0)


func step(stage, into: float, _length: float) -> void:
	_pose(stage, into)
	for name in _swings:
		var swings := floori((into - STARTS[name]) / SWING) + 1
		while _swings[name] < swings:
			_swings[name] += 1
			call("_" + name.to_lower(), stage, into)


func _pose(stage, into: float) -> void:
	var sam := _sam_at(into)
	stage.mate("Sam", sam, SAM_FACES, "scythe", "scythe")
	var tree := mini(_tree, TREES.size() - 1)
	var tom: Vector2 = TOM_AT[tree]
	stage.mate("Tom", tom, (Vector2(TREES[tree]) + Vector2.ONE * 0.5 - tom).angle(), "axe", "axe" if _tree < TREES.size() else "")
	var bec := _bec_at(into)
	stage.mate("Bec", bec, PI, "hoe", "hoe" if _tilled < ROW.size() else "")
	var jo := JO_FROM.move_toward(JO_TO, into * JO_SPEED)
	stage.mate("Jo", jo, (JO_TO - JO_FROM).angle() if jo != JO_TO else PI / 2.0, "wood", "")


func _sam_at(into: float) -> Vector2:
	return SAM_FROM.move_toward(SAM_TO, maxf(into - STARTS.Sam, 0.0) * SAM_SPEED)


# Just short of the next tile along the row, moving on at the pace she hoes it.
func _bec_at(into: float) -> Vector2:
	var tiles := clampf((into - STARTS.Bec) / (SWING * SWINGS_A_TILE), 0.0, ROW.size() - 1.0)
	return Vector2(ROW[0]) + Vector2(1.35 - tiles, 0.5)


# A swing of the scythe: whatever long grass is in reach ahead.
func _sam(_stage, into: float) -> void:
	var at := _sam_at(into)
	for cell in Plot.cells(GRASS):
		var middle := Vector2(cell) + Vector2.ONE * 0.5
		if Session.state.wild.has(cell) and middle.distance_to(at) <= CUTS_WITHIN and middle.x <= at.x + 0.3:
			_hit("Sam", cell)
			return


func _tom(_stage, _into: float) -> void:
	if _tree >= TREES.size():
		return
	var cell: Vector2i = TREES[_tree]
	if not Session.state.wild.has(cell):
		_tree += 1
		return
	_hit("Tom", cell)
	if not Session.state.wild.has(cell):
		_tree += 1


func _bec(_stage, _into: float) -> void:
	if _tilled >= ROW.size() or _swings.Bec % SWINGS_A_TILE != 0:
		return
	Session.world.change({"do": "soil", "cell": ROW[_tilled], "soil": Garden.BARE.duplicate()})
	_tilled += 1


# One hit on something wild, as the game's own hit makes it: a dent, or, on the last, what it leaves.
func _hit(name: String, cell: Vector2i) -> void:
	var what: String = Session.state.wild[cell]
	var kind: Dictionary = Things.WILD[what]
	var hits: int = Session.state.dents.get(cell, 0) + 1
	var is_last: bool = hits >= kind.hits
	if is_last:
		_wild(cell, kind.get("leaves", ""))
	else:
		Session.world.change({"do": "dent", "cell": cell, "hits": hits})
	Session.world.change({"do": "hit", "by": name, "cell": cell, "what": what, "is_last": is_last, "is_first": true, "gives": {}})


func _wild(cell: Vector2i, what: String) -> void:
	Session.world.change({"do": "wild", "cell": cell, "what": what})
