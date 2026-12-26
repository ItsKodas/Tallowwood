class_name WildLand
extends Node3D

# Everything wild, on my land and in the bush around it. It's drawn in square pieces, so clearing one cell only remakes
# the piece it's in. Things shake when they're hit, and trees fall.

# How long grass that's kept short is, next to full-grown.
const SHORT := 0.4
const PIECE := 12
const SHAKE_SECONDS := 0.28
const FALL_SECONDS := 0.75
# The bush that isn't mine, as far as anyone can see.
const AROUND := 34
const CHIPS := {"gum": Color("f2d0a2"), "wattle": Color("f2d0a2"), "log": Color("f2d0a2"), "gum_stump": Color("f2d0a2"), "wattle_stump": Color("f2d0a2"), "rock": Color("b3a89c"), "boulder": Color("b3a89c")}
const STUMP := 0.28
const TREES_OFF_THE_ROAD := 17
const THINGS_OFF_THE_ROAD := 11
# Before the highway was widened, nothing was rolled this close to the road. It still isn't, so the bush is rolled as it always
# was, and only what grew on the new road and verge is gone.
const NEVER_ROLLED := 8

var _wild := {}
var _pieces := {}
var _around := []
var _changed := {}
# Where each thing is drawn: {cell: {"many": MultiMesh, "number": int, "stands": Transform3D, "what": String, "is_fine": bool}}
var _drawn := {}
# The same, for the bush around it.
var _drawn_around := {}
var _shaking := {}
# How far what's on a cell of my land has grown, from 0 to 1. Main sets it, from Growing.
var grown_at := func(_cell: Vector2i) -> float: return 1.0
# The cells with something still growing on them, {cell: true}, and the ones where it's kept short.
var _growing := {}
var _short := {}


func show_all(wild: Dictionary) -> void:
	for piece in _pieces.values():
		piece.queue_free()
	_pieces.clear()
	_drawn.clear()
	_growing.clear()
	_shaking.clear()
	_changed.clear()
	_wild = wild
	for cell in wild:
		_changed[_piece_of(cell)] = true
	_remake()


# It's morning, and everything that's still growing is longer.
func grew() -> void:
	for cell in _growing.keys():
		_stand(cell)
		if grown_at.call(cell) >= 1.0:
			_growing.erase(cell)


# These cells, {cell: true}, are the ones where grass is only ever this short, and nowhere else.
func keep_short(cells: Dictionary) -> void:
	var was := _short
	_short = cells
	for cell in was.keys().filter(func(one): return not cells.has(one)) + cells.keys().filter(func(one): return not was.has(one)):
		if _drawn.has(cell) and _drawn[cell].what in Growing.GROWS:
			_stand(cell)


func _stand(cell: Vector2i) -> void:
	var one: Dictionary = _drawn[cell]
	one.stands = WildLook.drawn(cell, one.what, _length(cell)).transform
	one.many.set_instance_transform(one.number, one.stands)


func _length(cell: Vector2i) -> float:
	return minf(grown_at.call(cell), SHORT if _short.has(cell) else 1.0)


# Whether there's anything on this cell of the bush around my land.
func has_around(cell: Vector2i) -> bool:
	return _drawn_around.has(cell)


# The bush around my land, the same for the same number.
func grow_around(number: int) -> void:
	for piece in _around:
		piece.queue_free()
	_around.clear()
	_drawn_around.clear()
	var around := WildLand.around(number)
	var pieces := {}
	for cell in around:
		pieces.get_or_add(_piece_of(cell), {})[cell] = around[cell]
	for cells in pieces.values():
		_around.append(_make(cells, _drawn_around))
		add_child(_around.back())


# What grows in the bush around the land for this number: {cell: what}.
static func around(number: int) -> Dictionary:
	var luck := RandomNumberGenerator.new()
	luck.seed = number
	var out := {}
	var whole := Rect2i(Vector2i.ZERO, Plot.SIZE)
	for cell in Plot.cells(whole.grow(AROUND)):
		if whole.has_point(cell) or cell.y >= -NEVER_ROLLED and cell.y < 0:
			continue
		# Rolled even where nothing grows, so the rest of the bush stays as it always was.
		var roll := luck.randf()
		if not grows_at(cell) or cell.y >= -THINGS_OFF_THE_ROAD and cell.y < 0:
			continue
		var has_trees := cell.y >= 0 or cell.y < -TREES_OFF_THE_ROAD
		if has_trees and roll < 0.2:
			out[cell] = "gum" if roll < 0.13 else "wattle"
		elif roll < 0.28:
			out[cell] = "bush"
		elif roll < 0.6:
			out[cell] = "grass" if roll < 0.5 else "weeds"
		elif roll < 0.62:
			out[cell] = "boulder"
	return out


# Whether anything can grow on this cell of the bush around the land. Nothing does where Wal's cab waits, or in front of the fire danger sign.
static func grows_at(cell: Vector2i) -> bool:
	var tile := Rect2(Vector2(cell), Vector2.ONE)
	return not Taxi.BOX.intersects(tile) and not FireDanger.CLEAR.intersects(tile)


# What's drawn here, to draw an edge round it: {mesh, stands}, or {}. There's none round a blade of grass.
func drawn_at(cell: Vector2i) -> Dictionary:
	if not _drawn.has(cell) or _drawn[cell].is_fine:
		return {}
	return {"mesh": _drawn[cell].many.mesh, "stands": _drawn[cell].many.get_instance_transform(_drawn[cell].number)}


# What's drawn on any of these, {cell: true}, as [[mesh, transform]]. Grass is too thin and too low to matter to anyone who asks.
func shapes_on(cells: Dictionary) -> Array:
	var out := []
	for cell in cells:
		var one: Dictionary = _drawn.get(cell, _drawn_around.get(cell, {}))
		if not one.is_empty() and not one.is_fine:
			out.append([one.many.mesh, one.many.get_instance_transform(one.number) if one.has("number") else one.stands])
	return out


# What could cover someone here, for Hiding, as it stands with no wind. Grass never does.
func before(spot: Vector2) -> Array:
	var out := []
	for cell in Hiding.cells_before(spot):
		var one: Dictionary = _drawn.get(cell, _drawn_around.get(cell, {}))
		if not one.is_empty() and not one.is_fine:
			out.append([one.many.mesh, one.stands])
	return out


# The trees that drop leaves near here, for BlownLeaves.
func trees_near(middle: Vector2, reach: Vector2) -> Array:
	var out := []
	for cell in Plot.cells(Rect2i(Vector2i((middle - reach).floor()), Vector2i((reach * 2.0).ceil()))):
		var one: Dictionary = _drawn.get(cell, _drawn_around.get(cell, {}))
		if not one.is_empty() and one.what in WildLook.SHEDS:
			out.append([Vector2(one.stands.origin.x, one.stands.origin.z), one.what, 0.0])
	return out


# Of all the trees in one of the other places, [[spot, what, how high its foot is]].
static func only_near(trees: Array, middle: Vector2, reach: Vector2) -> Array:
	return trees.filter(func(tree: Array) -> bool: return absf(tree[0].x - middle.x) < reach.x and absf(tree[0].y - middle.y) < reach.y)


func change(cell: Vector2i) -> void:
	_changed[_piece_of(cell)] = true
	_shaking.erase(cell)


func shake(cell: Vector2i) -> void:
	if _drawn.has(cell):
		_shaking[cell] = SHAKE_SECONDS


# away is which way it goes.
func fall(cell: Vector2i, what: String, away: Vector2) -> void:
	if not what in ["gum", "wattle"]:
		return
	var stands := WildLook.standing(cell, what)
	var holder := Node3D.new()
	var tree := MeshInstance3D.new()
	tree.mesh = WildLook.mesh(what, stands.variant)
	# The wind goes by where a tree's foot is, and this one's is on the move.
	tree.material_override = Blocks.tree(what).duplicate()
	tree.material_override.set_shader_parameter("tall", 0.0)
	tree.material_override.set_shader_parameter("falls_in_flower", int(SeasonLook.is_out(Vector2(stands.transform.origin.x, stands.transform.origin.z))))
	# It goes over from the top of its stump.
	holder.position = stands.transform.origin + Vector3.UP * STUMP
	tree.position.y = -STUMP
	tree.basis = stands.transform.basis
	holder.add_child(tree)
	add_child(holder)
	var axis := Vector3(away.y, 0.0, -away.x).normalized() if away != Vector2.ZERO else Vector3.RIGHT
	var tween := holder.create_tween()
	tween.tween_method(func(turn: float): holder.basis = Basis(axis, turn), 0.0, PI * 0.46, FALL_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(holder, "scale", Vector3.ONE * 0.01, 0.2).set_delay(0.12)
	tween.tween_callback(holder.queue_free)


func chips(cell: Vector2i, what: String) -> void:
	var out := Sparks.chips(CHIPS.get(what, Color("a9bd62")))
	out.position = Vector3(cell.x + 0.5, 0.45, cell.y + 0.5)
	add_child(out)
	out.finished.connect(out.queue_free)
	out.emitting = true


func step(seconds: float) -> void:
	_remake()
	for cell in _shaking.keys():
		_shaking[cell] -= seconds
		var left: float = maxf(_shaking[cell], 0.0) / SHAKE_SECONDS
		var drawn: Dictionary = _drawn[cell]
		var lean := Basis(Vector3.RIGHT, sin(left * 18.0) * 0.09 * left)
		drawn.many.set_instance_transform(drawn.number, Transform3D(lean * drawn.stands.basis, drawn.stands.origin))
		if left == 0.0:
			_shaking.erase(cell)


func _remake() -> void:
	for piece in _changed:
		if _pieces.has(piece):
			_pieces[piece].queue_free()
			_pieces.erase(piece)
		var cells := {}
		for cell in Plot.cells(Rect2i(piece * PIECE, Vector2i.ONE * PIECE)):
			_drawn.erase(cell)
			_growing.erase(cell)
			_shaking.erase(cell)
			if _wild.has(cell):
				cells[cell] = _wild[cell]
				if _wild[cell] in Growing.GROWS and grown_at.call(cell) < 1.0:
					_growing[cell] = true
		_pieces[piece] = _make(cells, _drawn, _length)
		add_child(_pieces[piece])
	_changed.clear()


static func _piece_of(cell: Vector2i) -> Vector2i:
	return Vector2i((Vector2(cell) / PIECE).floor())


static func _make(cells: Dictionary, drawn: Dictionary, length := Callable()) -> Node3D:
	var alike := {}
	for cell in cells:
		var stands := WildLook.drawn(cell, cells[cell], length.call(cell) if length.is_valid() else 1.0)
		alike.get_or_add([cells[cell], stands.variant], []).append([cell, stands.transform])
	var out := Node3D.new()
	for key in alike:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = WildLook.mesh(key[0], key[1])
		many.instance_count = alike[key].size()
		for i in alike[key].size():
			many.set_instance_transform(i, alike[key][i][1])
			drawn[alike[key][i][0]] = {"many": many, "number": i, "stands": alike[key][i][1], "what": key[0], "is_fine": key[0] in WildLook.FINE}
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		if key[0] in WildLook.FINE:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.add_child(node)
	return out
