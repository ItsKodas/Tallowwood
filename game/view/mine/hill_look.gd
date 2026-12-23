class_name HillLook
extends Node3D

# The hill over the mine as it's drawn: its rock, the tunnels' floor and the lid of hill over them. People dig it out a tile at a time,
# so it's drawn in pieces, PIECE tiles across. A tile dug out only makes the shapes of that tile and the ones beside it again, then
# puts together the pieces they're in: at most A_FRAME of those a frame, the nearest to me first, so nobody's digging stutters.
#
# What only changes a tile's looks never touches a shape. How low each tile's cut, what it's made of and how cracked it is are pictures
# with a dot a tile, which mine_ground.gdshader reads. MineLook has the yard, the mouth and how dark it is.
#
# From inside, rock's only cut low where it hides floor I can see from where I stand, or a friend and what's right by them, and it stands up
# again once we're past. A wall I can see the front of never goes, whatever's been dug behind it, unless a friend's right behind it. One
# between me and another tunnel only opens right by me. So I'm behind whatever's low, and in front of whatever isn't.

const PIECE := 8
const A_FRAME := 2
const PARTS := 3
# How long a tile that's been hit jolts for.
const JOLTS_FOR := 0.12
const NOWHERE := Vector2i(-1, -1)
# How far off floor I can see still has the rock in front of it cut, in tiles, and how long rock takes to go down, and to come back up.
const SEES := 14
# The same for rock with a tunnel on its camera side, or a whole wall of that tunnel would go for one that runs along behind it.
const SEES_THROUGH := 3
# This much of a wall or less is never left standing on its own between low rock, as it'd be at the end of a side tunnel.
const LEAST_LEFT := 2
const GOES_DOWN_IN := 0.15
const COMES_UP_IN := 0.3
# The same round a friend, so they're not lost behind a wall.
const SEES_BY_FRIENDS := 2
# How long rock stays down once it's out of the way, or walls would flap as I walk along the edge of a tile.
const STAYS_FOR := 0.4
# How near a slab I can be with its rock never cut for what I'd see behind it.
const NEAR_SLAB := 6.0

# What draws the ground, the rock and the lid, in that order (see mine_ground.gdshader).
var paints: Array[ShaderMaterial] = []
# Which of Mine's hills is drawn.
var _which := -1
# Three to a tile, by its place in the hill: its ground, its rock and its lid, as Shapes, or null.
var _shapes := []
# {place * 4 + side: Shape} of the stones on each side of a tile that faces the floor. Once made, one never changes.
var _stone_sides := {}
# {piece: [its three MeshInstance3D]}, and the ones that want putting together again.
var _pieces := {}
var _stale := {}
# White where it's rock, for underground.gdshaderinc.
var _rock_map: Image
var _rock_picture: ImageTexture
# What each tile's made of in red, how cracked it is in green, how hard it's jolting in blue, and whether it's the one I mean in alpha.
var _tiles: Image
var _tiles_picture: ImageTexture
var _jolts := {}
var _meant := NOWHERE
# How high the rock in each cell is drawn now: from the yard in red, and from inside in green. {turn: Image} is how it is with nobody
# underground, which it starts from. See cuts_at.
var _cut: Image
var _cuts := {}
var _cuts_picture: ImageTexture
var _drawn_at := -1
# Which cells are cut low, {cell: true}: for me, for my friends, and all of them. And where I was, and where they were, with what the floor
# was like then, so a friend's step doesn't have all of mine worked out again.
var _low_for_me := {}
var _low_for_friends := {}
var _low := {}
var _i_was := []
var _they_were := []
# {cell: true} for the rock on its way up or down, and {cell: seconds} for what'll go up unless it's in the way again by then.
var _moving := {}
var _waits := {}
# _cut as it'll be once nothing's moving, which is what the mouse goes by: rock on its way up or down would throw off where it points.
var settled: Image
# The rock that's gone up or down since the last frame, so a slab goes with what it stands in.
var moved: Array[Vector2i] = []
# Whether the camera's turned since the last frame, so that whatever stands on the rock has to move with it.
var has_turned := false
var _us := [Vector2.ZERO]

static var _luck := RandomNumberGenerator.new()
# {which sides: Shape} of a tile of rock with nothing but rock past those sides.
static var _plain := {}
static var _lid_tile: Shape
static var _hill_heights := PackedFloat32Array()
# {turn: which cells beside a tile of floor hide some of it}.
static var _hides := {}


# Everything as it is now. It's all made the first time and whenever it's another hill, and otherwise only what's changed since I was here.
# The pictures are only handed over while they're seen, so they're caught up here.
func arrive(us: Array) -> void:
	if _which != Mine.which:
		_make()
	while not _stale.is_empty():
		_put_together(_stale.keys()[0])
	_tiles_picture.update(_tiles)
	_rock_picture.update(_rock_map)
	_drawn_at = -1
	_show_cuts(us, 0.0)


# Once a frame while I'm in the mine.
func step(seconds: float, us: Array) -> void:
	for i in mini(A_FRAME, _stale.size()):
		var nearest: Vector2i = _stale.keys()[0]
		for piece: Vector2i in _stale:
			if _far(piece, us[0]) < _far(nearest, us[0]):
				nearest = piece
		_put_together(nearest)
	if not _jolts.is_empty():
		for cell: Vector2i in _jolts.keys():
			_jolts[cell] -= seconds / JOLTS_FOR
			if _jolts[cell] <= 0.0:
				_jolts.erase(cell)
			_show_tile(cell)
		_tiles_picture.update(_tiles)
	_show_cuts(us, seconds)


static func _far(piece: Vector2i, me: Vector2) -> float:
	return ((Vector2(piece) + Vector2.ONE * 0.5) * PIECE).distance_squared_to(me)


# Something about the hill changed (see Slabs.apply), wherever I am.
func heard(change: Dictionary) -> void:
	if _which < 0 or not change.field in ["hill", "hits"]:
		return
	if _which != Mine.which:
		# Another hill. Away from the mine, that waits till I'm back.
		if is_visible_in_tree():
			arrive(_us)
		return
	if change.field == "hill" and not change.has("key"):
		# I came back to the mine since, and it's drawn already.
		return
	if change.field == "hill":
		_open_up(_all_open(Hill.cell_of(change.key)) if change.get("breaks_in", 0) > 0 else [Hill.cell_of(change.key)])
	elif change.has("key"):
		_show_tile(Hill.cell_of(change.key))
	else:
		for cell in Plot.cells(Rect2i(Vector2i.ZERO, Hill.SIZE)):
			_show_tile(cell)
	if is_visible_in_tree():
		_tiles_picture.update(_tiles)


# A tile's been hit, and jolts.
func jolt(cell: Vector2i) -> void:
	if Hill.has(cell):
		_jolts[cell] = 1.0


# The tile I mean to dig, or NOWHERE, so it's lit well enough to see how it's going.
func mean(cell: Vector2i) -> void:
	if cell == _meant:
		return
	for one: Vector2i in [_meant, cell]:
		_meant = cell
		if Hill.has(one):
			_show_tile(one)
	_tiles_picture.update(_tiles)


# How the rock's cut as it's drawn now.
func cuts() -> Image:
	return _cut


# Cuts down whatever's in my way from here, and lets the rest back up, a bit at a time. With the camera turned it's all as it should be at once.
func _show_cuts(us: Array, seconds: float) -> void:
	_us = us
	moved.clear()
	has_turned = _drawn_at != Iso.turn
	if has_turned:
		_drawn_at = Iso.turn
		if not _cuts.has(Iso.turn):
			_cuts[Iso.turn] = cuts_at(Iso.turn)
		_cut = _cuts[Iso.turn].duplicate()
		settled = _cut.duplicate()
		_low.clear()
		_i_was = []
		_they_were = []
		_moving.clear()
		_waits.clear()
	if _look_again(us):
		var was := _low
		_low = _low_for_friends.duplicate()
		_low.merge(_low_for_me)
		# The slab I'm at never goes down because someone's behind it.
		for cell in cells_kept(us[0], Homestead.REACH, Iso.turn):
			_low.erase(cell)
		for cell: Vector2i in was:
			if not _low.has(cell):
				_waits[cell] = STAYS_FOR
		for cell: Vector2i in _low:
			_waits.erase(cell)
			if not was.has(cell):
				_moving[cell] = true
	for cell: Vector2i in _waits.keys():
		_waits[cell] -= seconds
		if _waits[cell] <= 0.0:
			_waits.erase(cell)
			_moving[cell] = true
	if _moving.is_empty() and not has_turned:
		return
	for cell: Vector2i in _moving.keys():
		var is_at := _cut.get_pixelv(cell)
		var to: float = minf(_cuts[Iso.turn].get_pixelv(cell).g, MineLook.LOW if _low.has(cell) or _waits.has(cell) else MineLook.HIGH)
		var takes := GOES_DOWN_IN if to < is_at.g else COMES_UP_IN
		settled.set_pixelv(cell, Color(is_at.r, to, 0.0))
		var high := to if has_turned else move_toward(is_at.g, to, (MineLook.HIGH - MineLook.LOW) * seconds / takes)
		_cut.set_pixelv(cell, Color(is_at.r, high, 0.0))
		moved.append(cell)
		if high == to:
			_moving.erase(cell)
	_cuts_picture.update(_cut)


# Works out what's in the way again for whichever of us has moved to another tile. Whether anyone has.
func _look_again(us: Array) -> bool:
	var me: Vector2 = us[0]
	var is_under := Mine.is_underground(me)
	var i_am := [Vector2i(me.floor()), Mine.floors]
	var they_are := [us.slice(1).filter(func(spot): return is_under and Mine.is_underground(spot)).map(func(spot): return Vector2i(spot.floor())), Mine.floors]
	var have_i := i_am != _i_was
	var have_they := they_are != _they_were
	if have_i:
		_i_was = i_am
		_low_for_me = low_for(me, SEES, Iso.turn) if is_under else {}
		for cell in cells_kept(me, NEAR_SLAB, Iso.turn):
			_low_for_me.erase(cell)
	if have_they:
		_they_were = they_are
		_low_for_friends = {}
		for tile: Vector2i in they_are[0]:
			_low_for_friends.merge(low_for(Vector2(tile) + Vector2.ONE * 0.5, SEES_BY_FRIENDS, Iso.turn))
	return have_i or have_they


# How high a tile's cut now, seen from inside.
func high_at(cell: Vector2i) -> float:
	return _cut.get_pixelv(cell).g if Rect2i(Vector2i.ZERO, Mine.SIZE).has_point(cell) else MineLook.LOW


func _make() -> void:
	_which = Mine.which
	_rock_map = MineLook.rock_map()
	_tiles = Image.create_empty(Hill.SIZE.x, Hill.SIZE.y, false, Image.FORMAT_RGBA8)
	_cuts.clear()
	_jolts.clear()
	_drawn_at = -1
	if _rock_picture == null:
		_rock_picture = ImageTexture.create_from_image(_rock_map)
		_tiles_picture = ImageTexture.create_from_image(_tiles)
		_cuts_picture = ImageTexture.create_from_image(Image.create_empty(Mine.SIZE.x, Mine.SIZE.y, false, Image.FORMAT_RGF))
		RenderingServer.global_shader_parameter_set("mine_rock", _rock_picture)
		for paint in paints:
			paint.set_shader_parameter("cuts", _cuts_picture)
			paint.set_shader_parameter("tiles", _tiles_picture)
	else:
		_rock_picture.update(_rock_map)
	_shapes.resize(Hill.SIZE.x * Hill.SIZE.y * PARTS)
	for y in Hill.SIZE.y:
		for x in Hill.SIZE.x:
			_shape(Vector2i(x, y))
			_show_tile(Vector2i(x, y))
	_tiles_picture.update(_tiles)


# These tiles are floor now.
func _open_up(cells: Array) -> void:
	for cell: Vector2i in cells:
		_rock_map.set_pixelv(cell, Color.BLACK)
		_show_tile(cell)
	if is_visible_in_tree():
		_rock_picture.update(_rock_map)
	var beside := {}
	for cell: Vector2i in cells:
		beside[cell] = true
		for way: Vector2i in Plot.SIDES:
			if Hill.has(cell + way):
				beside[cell + way] = true
	for cell: Vector2i in beside:
		_shape(cell)


# Every tile that's floor but isn't drawn as it, for a dig that's broken into a hollow. It's all one piece with the tile dug.
func _all_open(from: Vector2i) -> Array:
	var out := [from]
	var seen := {from: true}
	var i := 0
	while i < out.size():
		for way: Vector2i in Plot.SIDES:
			var next: Vector2i = out[i] + way
			if not seen.has(next) and Hill.has(next) and Mine.is_floor(next) and _rock_map.get_pixelv(next).r > 0.5:
				seen[next] = true
				out.append(next)
		i += 1
	return out


func _show_tile(cell: Vector2i) -> void:
	var kind := Mine.kind(cell)
	var hits: int = Session.state.get("mine", {}).get("hits", {}).get(Hill.at(cell), 0)
	# A hollow looks like any rock, or it'd be given away.
	_tiles.set_pixelv(cell, Color((Hill.ROCK if kind == Hill.HOLLOW else kind) / 255.0, float(hits) / Hill.SWINGS.get(kind, 1), _jolts.get(cell, 0.0), 1.0 if cell == _meant else 0.0))


# One tile's shapes, as it is now.
func _shape(cell: Vector2i) -> void:
	var i := Hill.at(cell) * PARTS
	_stale[cell / PIECE] = true
	if Mine.is_floor(cell):
		_shapes[i] = _ground(cell)
		_shapes[i + 1] = null
		if _lid_tile == null:
			_lid_tile = _tile(range(4), MineLook.HIGH + 0.05)
		var lid := Shape.new()
		lid.copy(_lid_tile, Vector3(cell.x, 0.0, cell.y), Color(Color.WHITE, 0.0), cell)
		_shapes[i + 2] = lid
		return
	_shapes[i] = null
	_shapes[i + 1] = _rock(cell)
	_shapes[i + 2] = null


# The floor, on under any wall, whose stones may sit back from the edge of it.
static func _ground(cell: Vector2i) -> Shape:
	var out := Shape.new()
	var rect := Rect2(Vector2(cell), Vector2.ONE)
	out.top(rect.grow_individual(0.2 if Mine.is_rock(cell + Vector2i.LEFT) else 0.0, 0.2 if Mine.is_rock(cell + Vector2i.UP) else 0.0,
		0.2 if Mine.is_rock(cell + Vector2i.RIGHT) else 0.0, 0.2 if cell.y < Hill.SIZE.y - 1 and Mine.is_rock(cell + Vector2i.DOWN) else 0.0), -0.004)
	return out


# A tile of rock: its top, its sides, and rough stones wherever it faces the floor or the yard.
func _rock(cell: Vector2i) -> Shape:
	var out := Shape.new()
	var plain := []
	for i in 4:
		if Mine.is_floor(cell + Plot.SIDES[i]) or cell.y + Plot.SIDES[i].y >= Hill.SIZE.y:
			var key := Hill.at(cell) * 4 + i
			if not _stone_sides.has(key):
				_stone_sides[key] = _stone_side(cell, i)
			out.add(_stone_sides[key])
		else:
			plain.append(i)
	if not _plain.has(plain):
		_plain[plain] = _tile(plain)
	out.copy(_plain[plain], Vector3(cell.x, 0.0, cell.y), Color(_stone_of(cell), 0.0), cell)
	return out


# The top of a tile and these of its sides, for copying to wherever it's wanted.
static func _tile(sides: Array, low := 0.0) -> Shape:
	var out := Shape.new()
	out.top(Rect2(Vector2.ZERO, Vector2.ONE), MineLook.UNCUT)
	for i: int in sides:
		var outwards := Vector2(Plot.SIDES[i])
		var edge := Vector2.ONE * 0.5 + outwards * 0.5
		var along := Vector2(-outwards.y, outwards.x) * 0.5
		out.side(edge - along, edge + along, low, MineLook.UNCUT, outwards)
	return out


# How far from the way in a tile is, from 0 to 1, which is how deep its colour's gone.
static func _deep(cell: Vector2i) -> float:
	return clampf((Vector2(cell) + Vector2.ONE * 0.5).distance_to(Mine.MOUTH_LAMP) / MineLook.DEEP_AT, 0.0, 1.0)


static func _stone_of(cell: Vector2i) -> Color:
	var which := posmod(cell.x * 7 + cell.y * 3, 3)
	return MineLook.ROCK[which].lerp(MineLook.DEEP[which], _deep(cell))


# The stones along one side of a tile, and what shows between them. They come from the tile's own place, so digging one never moves another's.
static func _stone_side(cell: Vector2i, i: int) -> Shape:
	var out := Shape.new()
	_luck.seed = Hill.at(cell) * 4 + i + 1
	var outwards := Vector2(Plot.SIDES[i])
	var along := Vector2(-outwards.y, outwards.x)
	var middle := Vector2(cell) + Vector2.ONE * 0.5
	stones(out, _luck, Vector2(cell), middle + outwards * 0.5, outwards, along, cell.y + Plot.SIDES[i].y >= Hill.SIZE.y, _deep(cell))
	var back := middle + outwards * (0.5 + MineLook.JUTS.x - 0.02)
	out.side(back - along * 0.5, back + along * 0.5, 0.0, MineLook.UNCUT, outwards, Color(_stone_of(cell).darkened(0.45), 1.0), outwards, Vector2(cell))
	return out


# Rough stones along one side of a cell, two to a row, each its own colour and sticking out as far as it likes.
static func stones(out: Shape, luck: RandomNumberGenerator, cell: Vector2, middle: Vector2, outwards: Vector2, along: Vector2, is_hill: bool, near: float) -> void:
	var rows := MineLook.ROWS
	for row in rows.size() - (1 if is_hill else 2):
		var split := luck.randf_range(-0.2, 0.2)
		for ends: Vector2 in [Vector2(-0.5, split), Vector2(split, 0.5)]:
			var jut := luck.randf_range(MineLook.JUTS.x, MineLook.JUTS.y) * (0.6 if row == 0 else 1.0)
			var which := luck.randi() % 3
			# Each row's cut a hair lower than the one below it: see mine_ground.gdshader.
			var color := Color(MineLook.ROCK[which].lerp(MineLook.DEEP[which], clampf(near, 0.0, 1.0)).darkened(luck.randf_range(0.0, 0.14)), (row + 1) * 0.2)
			var from := middle + along * ends.x + outwards * jut
			var to := middle + along * ends.y + outwards * jut
			var back := outwards * MineLook.STONE_DEEP
			var low := rows[row]
			var high := rows[row + 1] - (luck.randf_range(0.0, 0.08) if row > 0 else 0.0)
			out.side(from, to, low, high, outwards, color, outwards, cell)
			out.side(from - back, from, low, high, -along, color, outwards, cell)
			out.side(to, to - back, low, high, along, color, outwards, cell)
			out.face([Vector3(from.x, high, from.y), Vector3(to.x, high, to.y), Vector3(to.x - back.x, high, to.y - back.y), Vector3(from.x - back.x, high, from.y - back.y)],
				Vector3.UP, color.lightened(0.1), outwards, cell)


# A piece's three meshes, from its tiles' shapes.
func _put_together(piece: Vector2i) -> void:
	_stale.erase(piece)
	if not _pieces.has(piece):
		var nodes: Array[MeshInstance3D] = []
		for part in PARTS:
			var node := MeshInstance3D.new()
			if part == 0:
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node)
			nodes.append(node)
		_pieces[piece] = nodes
	for part in PARTS:
		var all := Shape.new()
		for y in range(piece.y * PIECE, mini(piece.y * PIECE + PIECE, Hill.SIZE.y)):
			for x in range(piece.x * PIECE, mini(piece.x * PIECE + PIECE, Hill.SIZE.x)):
				var one: Shape = _shapes[(y * Hill.SIZE.x + x) * PARTS + part]
				if one != null:
					all.add(one)
		_pieces[piece][part].mesh = all.mesh(paints[part]) if not all.is_empty() else null


# From inside, the lid's gone, so there's no need to draw it.
func show_lid(is_shown: bool) -> void:
	for piece: Vector2i in _pieces:
		_pieces[piece][2].visible = is_shown


# How high the rock's cut.

# How high the rock in each cell is from this turn: as the hill, seen from the yard, in red, and as walls, seen from inside, in green.
# The hill only opens for the yard, so digging never changes it, and the walls are only cut for the yard here. See low_for for the rest.
static func cuts_at(turn: int) -> Image:
	if _hill_heights.is_empty():
		for y in Mine.SIZE.y:
			for x in Mine.SIZE.x:
				_hill_heights.append(MineLook.hill_at(Vector2i(x, y)))
	var hills := _hill_heights.duplicate()
	var walls := PackedFloat32Array()
	walls.resize(hills.size())
	for i in hills.size():
		walls[i] = MineLook.HIGH if i < Hill.SIZE.x * Hill.SIZE.y else minf(hills[i], MineLook.HIGH)
	# From all over the yard towards the camera, whatever rock's in the way. There's nothing but a low bank between the track and any camera.
	var to_camera := -Iso.up(turn)
	for cell in Plot.cells(Mine.YARD):
		for off: Vector2 in MineLook.FLOOR_SPOTS:
			var far := 0.0
			while far < MineLook.HILL_CLEARS_TO:
				far += MineLook.CUT_STEP
				var over := Vector2i((Vector2(cell) + off + to_camera * far).floor())
				if over.x < 0 or over.y < 0 or over.x >= Mine.SIZE.x or over.y >= Mine.SIZE.y:
					break
				var i := over.y * Mine.SIZE.x + over.x
				if far <= MineLook.HIDES:
					walls[i] = minf(walls[i], MineLook.LOW)
				if over.y < Hill.SIZE.y:
					hills[i] = minf(hills[i], MineLook.LOW + maxf(far - 1.0, 0.0) * MineLook.HILL_CLEARS)
	var both := PackedFloat32Array()
	both.resize(hills.size() * 2)
	for i in hills.size():
		both[i * 2] = hills[i]
		both[i * 2 + 1] = walls[i]
	return Image.create_from_data(Mine.SIZE.x, Mine.SIZE.y, false, Image.FORMAT_RGF, both.to_byte_array())


# The rock that hides any floor within far tiles that can be seen from a spot, {cell: true}. Never a wall that's seen from the front there.
static func low_for(from: Vector2, far: int, turn: int) -> Dictionary:
	if not _hides.has(turn):
		_hides[turn] = _hides_from(turn)
	var middle := from.floor() + Vector2.ONE * 0.5
	var out := {}
	# {rock: how far off floor can be and still have it cut, squared}. The same rock hides many of them, and is only asked about once.
	var cut_within := {}
	for cell in seen_from(from, far):
		var how_far := (Vector2(cell) + Vector2.ONE * 0.5).distance_squared_to(middle)
		for off: Vector2i in _hides[turn]:
			var rock := cell + off
			if not cut_within.has(rock):
				cut_within[rock] = _cut_within(rock, middle, far, turn)
			if how_far <= cut_within[rock]:
				out[rock] = true
	var left := cut_within.keys().filter(func(rock: Vector2i) -> bool: return cut_within[rock] >= 0 and not out.has(rock) and _is_left_alone(rock, cut_within, out))
	for rock: Vector2i in left:
		out[rock] = true
	return out


# Whether a tile of rock that's to be left standing is part of no more than LEAST_LEFT in a row, with low rock at both ends.
static func _is_left_alone(rock: Vector2i, cut_within: Dictionary, low: Dictionary) -> bool:
	for along: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
		var ends := 0
		var many := 1
		for way: Vector2i in [along, -along]:
			var next := rock + way
			while many <= LEAST_LEFT and not low.has(next) and cut_within.get(next, -1) >= 0:
				many += 1
				next += way
			ends += int(low.has(next))
		if ends == 2 and many <= LEAST_LEFT:
			return true
	return false


# How far off floor can be, squared, and still have a tile of rock cut for hiding it from someone here, or -1 for never.
static func _cut_within(rock: Vector2i, me: Vector2, far: int, turn: int) -> int:
	if not Rect2i(Vector2i.ZERO, Mine.SIZE).has_point(rock) or not Mine.is_rock(rock):
		return -1
	var within := far
	for way: Vector2i in Plot.SIDES:
		if Vector2(way).dot(-Iso.up(turn)) < 0.01 or not Mine.is_floor(rock + way):
			continue
		if _sees_side(me, rock, way):
			return -1
		within = mini(far, SEES_THROUGH)
	return within * within


# Whether any of one side of a tile of rock can be seen from here.
static func _sees_side(me: Vector2, rock: Vector2i, way: Vector2i) -> bool:
	var side := Vector2(rock) + Vector2.ONE * 0.5 + Vector2(way) * 0.55
	return [0.0, -0.4, 0.4].any(func(off: float) -> bool: return Mine.clear_line(me, side + Vector2(way.y, way.x) * off))


# The rock behind every slab I'm near and in front of, but for one that's between me and the camera.
static func cells_kept(me: Vector2, near: float, turn: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for face in Mine.FACES:
		var from: Vector2 = me - face.at
		if from.dot(face.out) > 0.0 and from.length() < near and face.out.dot(Iso.up(turn)) < 0.01:
			out.append_array(cells_behind(face))
	return out


# The floor within far tiles of someone with no rock between, looking out from the middle of their tile.
static func seen_from(me: Vector2, far: int) -> Array[Vector2i]:
	var mine := Vector2i(me.floor())
	var out: Array[Vector2i] = [mine]
	var asked := {mine: true}
	var i := 0
	while i < out.size():
		for y in range(-1, 2):
			for x in range(-1, 2):
				var next := out[i] + Vector2i(x, y)
				if asked.has(next) or (next - mine).length_squared() > far * far:
					continue
				asked[next] = true
				if Mine.is_floor(next) and Mine.clear_line(Vector2(mine) + Vector2.ONE * 0.5, Vector2(next) + Vector2.ONE * 0.5):
					out.append(next)
		i += 1
	return out


# The rock a slab stands against.
static func cells_behind(face: Dictionary) -> Array[Vector2i]:
	var middle := Vector2i((face.at - face.out * 0.5).floor())
	var along := Vector2i(absi(roundi(face.out.y)), absi(roundi(face.out.x)))
	return [middle - along, middle, middle + along]


# Which cells hide some of a tile of floor, from it: the same for every tile, so it's worked out once a turn. And whatever hides the top
# of the rock beside it that's cut for that, or somebody digging towards the camera couldn't see how it was going.
static func _hides_from(turn: int) -> Array:
	var out := {}
	var to_camera := -Iso.up(turn)
	for off: Vector2 in MineLook.FLOOR_SPOTS:
		var far := 0.0
		while far < MineLook.HIDES:
			far += MineLook.CUT_STEP
			out[Vector2i((off + to_camera * far).floor())] = true
	var hides := out.keys()
	for way: Vector2i in Plot.SIDES:
		if way in hides:
			for off: Vector2i in hides:
				out[way + off] = true
	return out.keys()


# Shapes for mine_ground.gdshader, which wants more of each corner than Blocks gives: the way its wall faces, and its cell.
class Shape:
	var _points := PackedVector3Array()
	var _normals := PackedVector3Array()
	var _colors := PackedColorArray()
	var _walls := PackedVector2Array()
	var _cells := PackedVector2Array()

	func is_empty() -> bool:
		return _points.is_empty()

	# Corners in order round the edge. Godot draws the side they go clockwise from.
	func face(corners: Array[Vector3], normal: Vector3, color := Color.WHITE, wall := Vector2.ZERO, cell := Vector2.ZERO) -> void:
		var a := corners[0]
		var b := corners[1]
		var c := corners[2]
		var d := corners[3]
		if (b - a).cross(c - a).dot(normal) > 0.0:
			_points.append_array(PackedVector3Array([a, c, b, a, d, c]))
		else:
			_points.append_array(PackedVector3Array([a, b, c, a, c, d]))
		_normals.append_array(PackedVector3Array([normal, normal, normal, normal, normal, normal]))
		_colors.append_array(PackedColorArray([color, color, color, color, color, color]))
		_walls.append_array(PackedVector2Array([wall, wall, wall, wall, wall, wall]))
		_cells.append_array(PackedVector2Array([cell, cell, cell, cell, cell, cell]))

	# A flat piece this high up.
	func top(rect: Rect2, high: float, color := Color.WHITE, cell := Vector2.ZERO) -> void:
		face([Vector3(rect.position.x, high, rect.position.y), Vector3(rect.end.x, high, rect.position.y),
			Vector3(rect.end.x, high, rect.end.y), Vector3(rect.position.x, high, rect.end.y)], Vector3.UP, color, Vector2.ZERO, cell)

	# An upright piece from one spot on the ground to another.
	func side(from: Vector2, to: Vector2, low: float, high: float, out: Vector2, color := Color.WHITE, wall := Vector2.ZERO, cell := Vector2.ZERO) -> void:
		face([Vector3(from.x, low, from.y), Vector3(to.x, low, to.y), Vector3(to.x, high, to.y), Vector3(from.x, high, from.y)],
			Vector3(out.x, 0.0, out.y), color, wall, cell)

	func add(other: Shape) -> void:
		_points.append_array(other._points)
		_normals.append_array(other._normals)
		_colors.append_array(other._colors)
		_walls.append_array(other._walls)
		_cells.append_array(other._cells)

	# Another one moved over by this much, all in one colour, for this cell.
	func copy(other: Shape, by: Vector3, color: Color, cell: Vector2) -> void:
		_points.append_array(Transform3D(Basis.IDENTITY, by) * other._points)
		_normals.append_array(other._normals)
		_walls.append_array(other._walls)
		var colors := PackedColorArray()
		colors.resize(other._points.size())
		colors.fill(color)
		_colors.append_array(colors)
		var cells := PackedVector2Array()
		cells.resize(other._points.size())
		cells.fill(cell)
		_cells.append_array(cells)

	func mesh(paint: Material) -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _points
		arrays[Mesh.ARRAY_NORMAL] = _normals
		arrays[Mesh.ARRAY_COLOR] = _colors
		arrays[Mesh.ARRAY_TEX_UV] = _walls
		arrays[Mesh.ARRAY_TEX_UV2] = _cells
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(0, paint)
		return out
