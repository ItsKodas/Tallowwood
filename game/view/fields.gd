class_name Fields
extends Node3D

# The soil that's been dug, and what's growing in it. In square pieces, so planting one tile only remakes the piece it's in.
# The ground paints the dug earth itself, between the rows and in a ragged rim around them, and the grass coming back through
# soil that's worn. See ground.gdshader.

# All the soil, whenever any of it changes, for the ground to paint. looks is {cell: WET or DRY}, and a tile that isn't in it
# looks as it always has.
signal dug(soil: Dictionary, looks: Dictionary)

const PIECE := 10
# A few ways each tile can be dug, so a big bed isn't the same tile over and over.
const LOOKS := 4
# Past those in a tile's look: how worn it is, then the soil to its left and right, so its rows run down to meet theirs.
const WORN := 64
const WORN_LEFT := 256
const WORN_RIGHT := 1024
# Which bit of a tile's look says there's more soil on each side.
const SIDES := {Vector2i.LEFT: 1, Vector2i.RIGHT: 2, Vector2i.UP: 4, Vector2i.DOWN: 8}
# The rows, and how wide and high each is: half as wide at the bottom and at the top.
const ROWS := [-0.25, 0.25]
const ROW_FOOT := 0.17
const ROW_TOP := 0.06
const ROW_HIGH := 0.075
# What's left of the rows' height and of their width at the bottom, for each stage of wear, and how far they've gone towards the
# colour of the bare ground.
const WORN_HIGH := [1.0, 0.45, 0.2]
const WORN_FOOT := [1.0, 0.95, 0.7]
const WORN_PALER := [0.0, 0.45, 0.7]
# How many lengths of row there still are, out of all of them.
const ROUGH_ROWS := 0.6
const WORN_SOIL := Color("a89a72")
const SOIL := GoodsLook.SOIL
const LEAF := Color("5f9a45")
const PALE := Color("8fbf5a")
# How a tile of soil looks today: watered or rained on, or with a growing crop that wants water. Anything else is as it always is.
const WET := 1
const DRY := 2
# Wet earth is darker and a little richer. Dry earth is paler and dustier.
const WET_DARKER := 0.26
const DRY_PALER := 0.16
const DUST := Color("cdbb98")
# A wilted plant is shorter and leans over, and its green goes the colour of straw.
const WILT_SHORTER := 0.62
const WILT_LEAN := 0.6
const STRAW := Color("b5a04a")
const WILT_YELLOWER := 0.5
# What's left of a dead one.
const DEAD := Color("6e5536")
const DEAD_PALE := Color("8c7048")
# Where each plant stands in its tile.
const PLACES := {
	"radishes": [Vector2(-0.27, -0.25), Vector2(0.25, -0.25), Vector2(-0.25, 0.25), Vector2(0.27, 0.25)],
	"lettuces": [Vector2(-0.24, -0.25), Vector2(0.24, -0.25), Vector2(-0.24, 0.25), Vector2(0.24, 0.25)],
	"tomatoes": [Vector2(-0.25, 0.0), Vector2(0.25, 0.0)],
	"strawberries": [Vector2(-0.25, -0.25), Vector2(0.25, -0.25), Vector2(-0.25, 0.25), Vector2(0.25, 0.25)],
	"pumpkins": [Vector2.ZERO],
	"pineapples": [Vector2(-0.24, 0.0), Vector2(0.24, 0.0)],
	"potatoes": [Vector2(-0.26, -0.2), Vector2(0.26, -0.2), Vector2(0.0, 0.27)],
	"wheat": [Vector2(-0.25, -0.25), Vector2(0.25, -0.25), Vector2(-0.25, 0.25), Vector2(0.25, 0.25)],
	"beetroot": [Vector2(-0.27, -0.25), Vector2(0.25, -0.25), Vector2(-0.25, 0.25), Vector2(0.27, 0.25)],
	"sweet_corn": [Vector2(-0.25, -0.24), Vector2(0.25, -0.24), Vector2(0.0, 0.26)],
	"sweet_potatoes": [Vector2(-0.24, -0.2), Vector2(0.24, 0.2)],
	"watermelons": [Vector2.ZERO],
}

var _soil := {}
var _day := 0
# The land, for whether each tile is watered, and whether it has rained today. With no land, every tile is as it always is.
var _state := {}
var _has_rained := false
var _pieces := {}
var _changed := {}


func show_all(soil: Dictionary, day: int, state := {}) -> void:
	for piece in _pieces.values():
		piece.queue_free()
	_pieces.clear()
	_changed.clear()
	_soil = soil
	_day = day
	_state = state
	for cell in soil:
		_changed[_piece_of(cell)] = true
	dug.emit(soil, looks_now())


# Its neighbours too, as their rows run into it or stop short of it.
func change(cell: Vector2i) -> void:
	_changed[_piece_of(cell)] = true
	for side in SIDES:
		_changed[_piece_of(cell + side)] = true


# Everything grows overnight, and the rain wets all the soil that isn't under a roof, so either one remakes every piece. A
# state given here is kept, as one given to show_all is.
func step(day: int, has_rained := false, state := {}) -> void:
	if not state.is_empty():
		_state = state
	if day != _day or has_rained != _has_rained:
		_day = day
		_has_rained = has_rained
		for cell in _soil:
			_changed[_piece_of(cell)] = true
	if _changed.is_empty():
		return
	var looks := looks_now()
	dug.emit(_soil, looks)
	for piece in _changed:
		if _pieces.has(piece):
			_pieces[piece].queue_free()
			_pieces.erase(piece)
		var alike := {}
		var all := []
		for cell in Plot.cells(Rect2i(piece * PIECE, Vector2i.ONE * PIECE)):
			if _soil.has(cell):
				var one: Dictionary = _soil[cell]
				alike.get_or_add(_plant_key(one, day), []).append(cell)
				all.append(cell)
		if not alike.is_empty():
			_pieces[piece] = _make(alike, all, _soil, looks)
			add_child(_pieces[piece])
	_changed.clear()


# How each tile of soil looks today, as dug tells it.
func looks_now() -> Dictionary:
	var out := {}
	if _state.is_empty():
		return out
	for cell: Vector2i in _soil:
		if Water.looks_watered(_state, cell):
			out[cell] = WET
		elif Water.needs_water(_state, cell):
			out[cell] = DRY
	return out


# Which plant a tile has on it: [what, stage, how it's doing], where how it's doing is "", "wilted" or "dead".
static func _plant_key(soil: Dictionary, day: int) -> Array:
	if not Garden.is_planted(soil):
		return [soil.what, 0, ""]
	if Garden.is_dead(soil):
		return [soil.what, 0, "dead"]
	var stage := Garden.stage(soil, day)
	return [soil.what, stage, "wilted" if Garden.is_growing(soil, day) and Garden.is_wilted(soil) else ""]


static func _piece_of(cell: Vector2i) -> Vector2i:
	return Vector2i((Vector2(cell) / PIECE).floor())


# The soil, with the plants on top. wet is {cell: WET or DRY}, as from looks_now.
static func _make(alike: Dictionary, all: Array, soil: Dictionary, wet := {}) -> Node3D:
	var out := Node3D.new()
	var looks := {}
	for cell in all:
		looks.get_or_add([look_of(cell, soil), wet.get(cell, 0)], []).append(cell)
	out.add_child(_baked(looks))
	for which in LOOKS:
		var rough := all.filter(func(cell: Vector2i) -> bool: return _worn_at(cell, soil) == Garden.ROUGH and look_of(cell, soil) / 16 % LOOKS == which)
		if not rough.is_empty():
			var blades := _many(tufts(which), rough)
			blades.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			out.add_child(blades)
	for key in alike:
		if key[0] == "":
			continue
		var one: Mesh = dead_mesh(key[0]) if key[2] == "dead" else mesh(key[0], key[1], key[2] == "wilted")
		out.add_child(_many(one, alike[key]))
	return out


# All the soil in a piece as one mesh, so it's one thing to draw however many ways it's dug. looks is {[look, wet]: cells}.
static func _baked(looks: Dictionary) -> MeshInstance3D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array()
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array()
	arrays[Mesh.ARRAY_COLOR] = PackedColorArray()
	for look: Array in looks:
		var one := (ground(look[0], look[1]) as ArrayMesh).surface_get_arrays(0)
		for cell in looks[look]:
			arrays[Mesh.ARRAY_VERTEX].append_array(Transform3D(Basis.IDENTITY, Vector3(cell.x + 0.5, 0.0, cell.y + 0.5)) * one[Mesh.ARRAY_VERTEX])
			arrays[Mesh.ARRAY_NORMAL].append_array(one[Mesh.ARRAY_NORMAL])
			arrays[Mesh.ARRAY_COLOR].append_array(one[Mesh.ARRAY_COLOR])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, Blocks.matte())
	var out := MeshInstance3D.new()
	out.mesh = mesh
	return out


static func _many(one: Mesh, cells: Array) -> MultiMeshInstance3D:
	var out := MultiMeshInstance3D.new()
	out.multimesh = MultiMesh.new()
	out.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	out.multimesh.mesh = one
	out.multimesh.instance_count = cells.size()
	for i in cells.size():
		out.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(cells[i].x + 0.5, 0.0, cells[i].y + 0.5)))
	return out


# Which sides of this tile have more soil, from SIDES, plus 16 times which of the LOOKS it has, plus how worn it and the soil on
# each side of it are. Fresh soil adds nothing for that.
static func look_of(cell: Vector2i, soil: Dictionary) -> int:
	var out := posmod(cell.x * 3 + cell.y * 7 + (cell.x * cell.y) % 3, LOOKS) * 16
	for side in SIDES:
		if soil.has(cell + side):
			out += SIDES[side]
	var worn := _worn_at(cell, soil)
	return out + worn * WORN + (_worn_at(cell + Vector2i.LEFT, soil) if out & 1 else worn) * WORN_LEFT + (_worn_at(cell + Vector2i.RIGHT, soil) if out & 2 else worn) * WORN_RIGHT


static func _worn_at(cell: Vector2i, soil: Dictionary) -> int:
	return soil.get(cell, {}).get("worn", Garden.FRESH)


# The rows on a tile of soil. They run along the road, so tiles side by side make one long one. Where the soil stops, the
# rows stop short, raggedly, with clods pushed out past them. wet is WET or DRY for darker or paler earth, or 0 for as it is.
static func ground(look := 0, wet := 0) -> Mesh:
	if wet == 0:
		return Blocks.keep("soil %d" % look, _dig.bind(look))
	return Blocks.keep("soil %d %d" % [look, wet], _wet.bind(look, wet))


# The few blades of grass that come up through rough soil, for each of the LOOKS.
static func tufts(which: int) -> Mesh:
	return Blocks.keep("soil tufts %d" % which, func():
		var dice := RandomNumberGenerator.new()
		dice.seed = which * 7919 + 77
		var blocks := Blocks.new()
		for i in 3:
			var foot := Vector3(dice.randf_range(-0.4, 0.4), 0.0, dice.randf_range(-0.4, 0.4))
			for blade in dice.randi_range(2, 4):
				var lean := Basis(Vector3.RIGHT.rotated(Vector3.UP, dice.randf() * TAU), dice.randf_range(0.1, 0.5))
				var at := foot + Vector3(dice.randf_range(-0.05, 0.05), 0.0, dice.randf_range(-0.05, 0.05))
				blocks.tube(at, dice.randf_range(0.1, 0.24), 0.04, 0.01, WildLook.GRASS_BLADES[dice.randi() % WildLook.GRASS_BLADES.size()], 3, lean)
		return blocks.mesh(Blocks.wild_fine()))


# The same rows in wet or dry earth.
static func _wet(look: int, wet: int) -> Mesh:
	var arrays := (ground(look) as ArrayMesh).surface_get_arrays(0)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	for i in colors.size():
		colors[i] = wet_color(colors[i], wet)
	arrays[Mesh.ARRAY_COLOR] = colors
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	out.surface_set_material(0, Blocks.matte())
	return out


static func wet_color(color: Color, wet: int) -> Color:
	if wet == WET:
		# A little richer too, as ground.gdshader does it.
		var darker := color.darkened(WET_DARKER)
		var grey := darker.r * 0.299 + darker.g * 0.587 + darker.b * 0.114
		return Color(grey, grey, grey, darker.a).lerp(darker, 1.12).clamp()
	if wet == DRY:
		return color.lerp(DUST, DRY_PALER * 2.0).lightened(DRY_PALER * 0.5)
	return color


static func _dig(look: int) -> Mesh:
	var joins := look % 16
	var worn := look / WORN % 4
	# Each length of row leans towards whatever it meets, so there's never a step from fresh soil to worn.
	var wear := [lerpf(worn, look / WORN_LEFT % 4, 0.34), float(worn), lerpf(worn, look / WORN_RIGHT % 4, 0.34)]
	var dice := RandomNumberGenerator.new()
	# The same rows and clods at every stage, so it wears down rather than turning into other soil.
	dice.seed = look % WORN * 7919 + 101
	# Its own dice, so what's left is where it was.
	var gaps := RandomNumberGenerator.new()
	gaps.seed = dice.seed + 1
	var blocks := Blocks.new()
	# Each length of row: [from, to, middle, high].
	var lengths := []
	for z in ROWS:
		var from: float = -0.5 if joins & 1 else -0.5 + dice.randf_range(0.04, 0.16)
		var to: float = 0.5 if joins & 2 else 0.5 - dice.randf_range(0.04, 0.16)
		var cuts := [from, lerpf(from, to, dice.randf_range(0.28, 0.4)), lerpf(from, to, dice.randf_range(0.6, 0.72)), to]
		var middle: float = z + dice.randf_range(-0.02, 0.02)
		for i in 3:
			var high := ROW_HIGH * dice.randf_range(0.8, 1.15)
			# Lower where it runs out.
			if i == 0 and not joins & 1 or i == 2 and not joins & 2:
				high *= 0.7
			high *= _at_wear(WORN_HIGH, wear[i])
			var shade := dice.randf_range(-0.07, 0.07)
			if worn == Garden.ROUGH and gaps.randf() > ROUGH_ROWS:
				continue
			lengths.append([cuts[i], cuts[i + 1], middle, high])
			var color := SOIL.lightened(shade) if shade > 0.0 else SOIL.darkened(-shade)
			_row(blocks, cuts[i], cuts[i + 1], middle, high, color.lerp(WORN_SOIL, _at_wear(WORN_PALER, wear[i])), _at_wear(WORN_FOOT, wear[i]))
		for end in [[1, from, -1.0], [2, to, 1.0]]:
			if not joins & end[0]:
				var size := Vector3(dice.randf_range(0.12, 0.18), 0.06, dice.randf_range(0.18, 0.26))
				# Inside the tile, where there might be a path or a floor next door.
				var x := clampf(end[1] + end[2] * 0.03, -0.5 + size.x * 0.5, 0.5 - size.x * 0.5)
				size.y *= WORN_HIGH[worn]
				blocks.lump(Vector3(x, size.y * 0.42, middle + dice.randf_range(-0.03, 0.03)), size, _worn_color(SOIL.darkened(0.08), worn), 5)
	# Clods, some dry and catching the light, some still damp.
	for i in dice.randi_range(4, 6):
		var at := Vector2(dice.randf_range(-0.44, 0.44), dice.randf_range(-0.44, 0.44))
		var size := dice.randf_range(0.05, 0.09)
		var color := SOIL.lightened(dice.randf_range(0.12, 0.26)) if dice.randf() < 0.6 else SOIL.darkened(0.14)
		# On top of the row it's on, if any. Not on the slopes, or it would hang over them.
		var under := 0.0
		for one in lengths:
			if at.x >= one[0] + size * 0.5 and at.x <= one[1] - size * 0.5 and absf(at.y - one[2]) < ROW_TOP:
				under = one[3]
		# Rain breaks half of them down.
		if worn == Garden.ROUGH and i % 2 == 0:
			continue
		blocks.lump(Vector3(at.x, under + size * 0.25, at.y), Vector3(size, size * 0.7, size), _worn_color(color, worn), 5)
	# Crumbs at the edge where the soil stops, but not past it, where there might be a path or a floor.
	for side in SIDES:
		if joins & SIDES[side] or worn == Garden.ROUGH:
			continue
		for i in dice.randi_range(2, 3):
			var along := dice.randf_range(-0.42, 0.42)
			var out := dice.randf_range(0.4, 0.47)
			var at := Vector2(side) * out + Vector2(side.y, side.x) * along
			var size := dice.randf_range(0.04, 0.065)
			blocks.lump(Vector3(at.x, size * 0.25, at.y), Vector3(size, size * 0.7, size), _worn_color(SOIL.darkened(dice.randf_range(0.0, 0.16)), worn), 5)
	return blocks.mesh()


static func _worn_color(color: Color, worn: int) -> Color:
	return color.lerp(WORN_SOIL, WORN_PALER[worn])


# One of the lists of how much is left, part way between two stages.
static func _at_wear(list: Array, wear: float) -> float:
	var low := int(wear)
	return lerpf(list[low], list[mini(low + 1, list.size() - 1)], wear - low)


# One length of row from from to to along x, sloping up from the furrows on each side to a flat top that catches the light. wide is
# how much of its width at the bottom is left.
static func _row(blocks: Blocks, from: float, to: float, z: float, high: float, color: Color, wide := 1.0) -> void:
	var foot := [z - ROW_FOOT * wide, z + ROW_FOOT * wide]
	var top := [z - ROW_TOP, z + ROW_TOP]
	blocks.face([Vector3(from, high, top[0]), Vector3(to, high, top[0]), Vector3(to, high, top[1]), Vector3(from, high, top[1])], Vector3.UP, color.lightened(0.04))
	for side in 2:
		var out := -1.0 if side == 0 else 1.0
		var normal := Vector3(0.0, ROW_FOOT - ROW_TOP, out * high).normalized()
		blocks.face([Vector3(from, 0.0, foot[side]), Vector3(to, 0.0, foot[side]), Vector3(to, high, top[side]), Vector3(from, high, top[side])], normal, color)
	for end in [[from, Vector3.LEFT], [to, Vector3.RIGHT]]:
		blocks.face([Vector3(end[0], 0.0, foot[0]), Vector3(end[0], 0.0, foot[1]), Vector3(end[0], high, top[1]), Vector3(end[0], high, top[0])], end[1], color)


# What's growing in one tile. A wilted one is shorter, leans over and is going yellow.
static func mesh(what: String, stage: int, wilted := false) -> Mesh:
	if wilted:
		return Blocks.keep("field %s %d wilted" % [what, stage], _wilt.bind(what, stage))
	return Blocks.keep("field %s %d" % [what, stage], _grow.bind(what, stage))


static func _grow(what: String, stage: int) -> Mesh:
	var blocks := Blocks.new()
	for i in PLACES[what].size():
		var at: Vector2 = PLACES[what][i]
		_plant(blocks, what, stage, Vector3(at.x, 0.07, at.y), i)
	return blocks.mesh(Blocks.vivid())


# Each plant is made as it would be, then squashed down and leant over from its foot, each a different way.
static func _wilt(what: String, stage: int) -> Mesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	for i in PLACES[what].size():
		var at: Vector2 = PLACES[what][i]
		var foot := Vector3(at.x, 0.07, at.y)
		var blocks := Blocks.new()
		_plant(blocks, what, stage, foot, i)
		var one := blocks.mesh().surface_get_arrays(0)
		var away := Vector3.RIGHT.rotated(Vector3.UP, 0.6 + i * 2.1)
		# Leant over by pushing each bit sideways the higher up it is, so nothing wide rises up as it would if it was tipped.
		var bend := Basis(Vector3.RIGHT, Vector3(away.x * WILT_LEAN, 1.0, away.z * WILT_LEAN), Vector3.BACK) * Basis.from_scale(Vector3(1.0, WILT_SHORTER, 1.0))
		var bend_normal := bend.inverse().transposed()
		for point: Vector3 in one[Mesh.ARRAY_VERTEX]:
			# Never down into the soil.
			var moved := foot + bend * (point - foot)
			points.append(Vector3(moved.x, maxf(moved.y, 0.0), moved.z))
		for normal: Vector3 in one[Mesh.ARRAY_NORMAL]:
			normals.append((bend_normal * normal).normalized())
		for color: Color in one[Mesh.ARRAY_COLOR]:
			# Only the green goes yellow. Stakes and stalks stay as they are.
			colors.append(color.lerp(STRAW, WILT_YELLOWER) if color.g > color.r and color.g > color.b else color)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	out.surface_set_material(0, Blocks.vivid())
	return out


# A crop that's died: brown stalks lying flat where each plant was.
static func dead_mesh(what: String) -> Mesh:
	return Blocks.keep("field %s dead" % what, _wither.bind(what))


static func _wither(what: String) -> Mesh:
	var blocks := Blocks.new()
	for i in PLACES[what].size():
		var at: Vector2 = PLACES[what][i]
		var foot := Vector3(at.x, 0.07, at.y)
		blocks.lump(foot + Vector3.UP * 0.015, Vector3(0.12, 0.04, 0.11), DEAD, 5)
		for leaf in 3:
			var turn := Basis(Vector3.UP, leaf * TAU / 3.0 + i * 1.3) * Basis(Vector3.RIGHT, 1.32)
			blocks.box(foot + turn * Vector3(0.0, 0.09, 0.0) + Vector3.UP * 0.02, Vector3(0.05, 0.17, 0.025), DEAD if leaf > 0 else DEAD_PALE, turn)
	return blocks.mesh(Blocks.vivid())


static func _plant(blocks: Blocks, what: String, stage: int, foot: Vector3, number: int) -> void:
	if stage == 0:
		blocks.lump(foot + Vector3.UP * 0.03, Vector3(0.18, 0.08, 0.16), SOIL.lightened(0.28), 5)
		blocks.box(foot + Vector3.UP * 0.09, Vector3(0.05, 0.08, 0.05), PALE)
		return
	if stage == 1:
		for side in [-1.0, 1.0]:
			blocks.box(foot + Vector3(side * 0.06, 0.1, 0.0), Vector3(0.13, 0.04, 0.09), PALE, Basis(Vector3.BACK, side * 0.6))
		blocks.box(foot + Vector3.UP * 0.05, Vector3(0.04, 0.1, 0.04), LEAF)
		return
	var is_ripe := stage == Garden.STAGES - 1
	var color: Color = GoodsLook.COLORS[what]
	match what:
		"radishes":
			for i in 3:
				var turn := Basis(Vector3.UP, i * TAU / 3.0 + number) * Basis(Vector3.RIGHT, 0.45)
				blocks.box(foot + turn * Vector3(0.0, 0.17, 0.0), Vector3(0.1, 0.24, 0.04), LEAF if i > 0 else PALE, turn)
			if is_ripe:
				blocks.lump(foot + Vector3.UP * 0.05, Vector3(0.24, 0.18, 0.24), color, 6)
		"lettuces":
			var wide := 0.42 if is_ripe else 0.28
			blocks.lump(foot + Vector3.UP * wide * 0.3, Vector3(wide, wide * 0.7, wide), color.darkened(0.12), 7)
			blocks.lump(foot + Vector3.UP * wide * 0.5, Vector3(wide, wide, wide) * 0.6, PALE.lightened(0.15 if is_ripe else 0.0), 6)
		"tomatoes":
			blocks.box(foot + Vector3.UP * 0.42, Vector3(0.05, 0.84, 0.05), Paint.SLATS)
			for y in 3:
				blocks.lump(foot + Vector3(0.04 * (y % 2), 0.18 + y * 0.22, 0.0), Vector3(0.36 - y * 0.05, 0.26, 0.36 - y * 0.05), LEAF.darkened(0.06 * (y % 2)), 6)
			if is_ripe:
				for i in 4:
					var around := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 4.0 + 0.5) * 0.17
					blocks.lump(foot + around + Vector3.UP * (0.2 + (i % 3) * 0.17), Vector3.ONE * 0.15, color, 6)
		"strawberries":
			blocks.lump(foot + Vector3.UP * 0.08, Vector3(0.36, 0.17, 0.34), LEAF, 6)
			blocks.lump(foot + Vector3(0.04, 0.15, -0.02), Vector3(0.2, 0.1, 0.2), PALE, 5)
			for i in 3:
				var around := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 3.0 + number * 0.7) * 0.17
				blocks.lump(foot + around + Vector3.UP * 0.09, Vector3.ONE * (0.13 if is_ripe else 0.07), color if is_ripe else Paint.CHINA, 5)
		"pumpkins":
			for i in 5:
				var around := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 5.0) * 0.33
				blocks.lump(foot + around + Vector3.UP * 0.07, Vector3(0.28, 0.1, 0.26), LEAF if i % 2 == 0 else LEAF.darkened(0.12), 6)
			var big := 0.58 if is_ripe else 0.24
			blocks.lump(foot + Vector3.UP * big * 0.36, Vector3(big, big * 0.78, big), color if is_ripe else PALE, 8)
			blocks.box(foot + Vector3.UP * big * 0.8, Vector3(0.07, 0.1, 0.07), Paint.STALK)
		"potatoes":
			# A low, bushy clump of dark leaves, taller and fuller when it's ripe, with white flowers showing on top.
			var high := 0.34 if is_ripe else 0.2
			var dark := LEAF.darkened(0.3)
			blocks.lump(foot + Vector3.UP * high * 0.4, Vector3(0.4, high * 0.8, 0.38), dark, 7)
			for i in 4:
				var around := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 4.0 + number * 0.9 + 0.4) * 0.13
				blocks.lump(foot + around + Vector3.UP * (high * 0.62 + (i % 2) * 0.06), Vector3(0.22, high * 0.6, 0.2), dark.lightened(0.08 * (i % 2)), 6)
			if is_ripe:
				for i in 3:
					var around := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 3.0 + number * 1.3) * 0.12
					blocks.lump(foot + around + Vector3.UP * (high + 0.02), Vector3(0.1, 0.07, 0.1), Paint.CHINA, 5)
		"wheat":
			# Thin stalks, green and then gold, with ears on top once it's ripe.
			var high := 0.6 if is_ripe else 0.4
			var stalk: Color = color.darkened(0.1) if is_ripe else LEAF
			for i in 5:
				var turn := Basis(Vector3.UP, i * TAU / 5.0 + number) * Basis(Vector3.RIGHT, 0.18)
				blocks.box(foot + turn * Vector3(0.0, high / 2.0, 0.0), Vector3(0.03, high, 0.03), stalk.darkened(0.08 * (i % 2)), turn)
				if is_ripe:
					blocks.box(foot + turn * Vector3(0.0, high + 0.06, 0.0), Vector3(0.06, 0.14, 0.06), color.lightened(0.1), turn)
		"beetroot":
			# Low leaves on red stalks, spread wider than a radish's. Ripe, they stand on a fat dark crown pushing out of the soil.
			var by := 1.0 if is_ripe else 0.8
			var from := foot + Vector3.UP * (0.12 if is_ripe else 0.0)
			for i in 4:
				var turn := Basis(Vector3.UP, i * TAU / 4.0 + number) * Basis(Vector3.RIGHT, 0.6)
				blocks.box(from + turn * Vector3(0.0, 0.08, 0.0) * by, Vector3(0.05, 0.16, 0.05) * by, color, turn)
				blocks.box(from + turn * Vector3(0.0, 0.21, 0.0) * by, Vector3(0.14, 0.18, 0.035) * by, LEAF if i % 2 == 0 else PALE.darkened(0.12), turn)
			if is_ripe:
				blocks.lump(foot + Vector3.UP * 0.07, Vector3(0.32, 0.26, 0.32), color, 6)
		"sweet_corn":
			# A tall stalk with long leaves bending off it. Ripe, it has fat yellow cobs, brown silk on their ends and a tassel on top.
			var high := 1.1 if is_ripe else 0.68
			blocks.box(foot + Vector3.UP * high / 2.0, Vector3(0.06, high, 0.06), LEAF)
			for i in 4:
				var out := Basis(Vector3.UP, i * TAU * 0.3 + number * 1.1)
				var at := foot + Vector3.UP * high * (0.16 + i * 0.2)
				var up := out * Basis(Vector3.RIGHT, 0.7)
				var down := out * Basis(Vector3.RIGHT, 1.75)
				blocks.box(at + up * Vector3.UP * 0.1, Vector3(0.08, 0.22, 0.03), LEAF if i % 2 == 0 else PALE, up)
				blocks.box(at + up * Vector3.UP * 0.2 + down * Vector3.UP * 0.06, Vector3(0.07, 0.14, 0.03), LEAF.lightened(0.1), down)
			if is_ripe:
				for i in 3:
					var lean := Basis(Vector3.UP, i * TAU / 3.0 + number * 0.8) * Basis(Vector3.RIGHT, 0.45)
					var at := foot + Vector3.UP * (0.4 + i * 0.14)
					blocks.box(at + lean * Vector3(0.0, 0.08, -0.05), Vector3(0.13, 0.14, 0.13), PALE, lean)
					blocks.box(at + lean * Vector3(0.0, 0.2, -0.05), Vector3(0.11, 0.16, 0.11), color, lean)
					blocks.box(at + lean * Vector3(0.0, 0.3, -0.05), Vector3(0.06, 0.06, 0.06), Paint.TIMBER_SHADE, lean)
				for i in 3:
					var lean := Basis(Vector3.UP, i * TAU / 3.0 + number) * Basis(Vector3.RIGHT, 0.4)
					blocks.box(foot + Vector3.UP * high + lean * Vector3.UP * 0.07, Vector3(0.035, 0.18, 0.035), Paint.HAY, lean)
		"sweet_potatoes":
			# Heart-shaped leaves lying over each other, low and wide. Ripe, the fat roots push up out of the soil round the edge.
			var many := 7 if is_ripe else 5
			blocks.lump(foot + Vector3.UP * 0.05, Vector3(0.34, 0.12, 0.32), LEAF.darkened(0.15), 6)
			for i in many:
				var out := Basis(Vector3.UP, i * TAU / many + number * 0.7)
				var far := 0.17 if i % 2 == 0 else 0.09
				_heart(blocks, foot + out * Vector3(0.0, 0.12 + 0.05 * (i % 2), -far), out * Basis(Vector3.RIGHT, -0.35), 0.27, LEAF if i % 2 == 0 else PALE.darkened(0.1))
			if is_ripe:
				for i in 3:
					var out := Basis(Vector3.UP, i * TAU / 3.0 + number + 0.5)
					GoodsLook.tuber(blocks, foot + out * Vector3(0.0, 0.04, -0.2), Vector3(0.3, 0.18, 0.18), color.lightened(0.06 * i), out * Basis(Vector3.BACK, 0.25))
		"watermelons":
			# A vine run out flat, with one big striped melon lying on it.
			for i in 5:
				var out := Basis(Vector3.UP, i * TAU / 5.0 + 0.3)
				blocks.box(foot + out * Vector3(0.0, 0.02, -0.2), Vector3(0.035, 0.035, 0.36), Paint.STALK, out)
				blocks.lump(foot + out * Vector3(0.0, 0.06, -0.36), Vector3(0.24, 0.09, 0.22), LEAF if i % 2 == 0 else PALE.darkened(0.12), 5)
				blocks.lump(foot + out * Vector3(0.12, 0.05, -0.2), Vector3(0.16, 0.08, 0.15), LEAF, 5)
			var size := Vector3(0.74, 0.58, 0.58) if is_ripe else Vector3(0.26, 0.2, 0.2)
			GoodsLook.melon(blocks, foot + Vector3.UP * size.y * 0.42, size, Basis(Vector3.UP, 0.5))
		"pineapples":
			for i in 6:
				var turn := Basis(Vector3.UP, i * TAU / 6.0 + number * 0.5) * Basis(Vector3.RIGHT, 0.75)
				blocks.box(foot + turn * Vector3(0.0, 0.17, 0.0), Vector3(0.07, 0.32, 0.03), LEAF.darkened(0.08 * (i % 2)), turn)
			if is_ripe:
				blocks.lump(foot + Vector3.UP * 0.32, Vector3(0.22, 0.34, 0.22), color, 6)
				blocks.tube(foot + Vector3.UP * 0.47, 0.16, 0.05, 0.13, Paint.STALK, 5)


# A heart-shaped leaf, folded a little along its middle, its tip towards -z before it's turned.
static func _heart(blocks: Blocks, at: Vector3, turn: Basis, wide: float, color: Color) -> void:
	for side in [-1.0, 1.0]:
		var corners := [Vector3(0.0, 0.0, 0.2), Vector3(side * 0.28, 0.1, 0.42), Vector3(side * 0.52, 0.14, 0.12), Vector3(0.0, 0.0, -0.6)].map(
			func(corner: Vector3) -> Vector3: return at + turn * (corner * wide))
		blocks.face(corners, turn * Vector3(-side * 0.25, 1.0, 0.0).normalized(), color if side < 0.0 else color.lightened(0.12))
