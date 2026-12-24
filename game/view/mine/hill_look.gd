class_name HillLook
extends Node3D

# The hill over the mine as it's drawn: its rock, the tunnels' floor and the lid of hill over them. It goes on for thousands of tiles, so
# only what's round me is drawn, in pieces PIECE tiles across, and more's made ahead as I walk, well past the edge of the screen. A tile
# dug out only makes the shapes of that tile and the ones beside it again, then puts together the pieces they're in: at most A_FRAME of
# those a frame, the nearest to me first, and one if that's no nearer than AT_ONCE, so nobody's digging or walking stutters.
#
# What only changes a tile's looks never touches a shape. How low each tile's cut, what it's made of and how cracked it is are pictures
# with a dot a tile, which mine_ground.gdshader reads. They cover _window, the tiles round me, and are moved along when I've gone far
# enough. MineLook has the yard, the mouth and how dark it is.
#
# From inside, rock's only cut low where it hides floor I can see from where I stand, or a friend and what's right by them, and it stands up
# again once we're past. A wall I can see the front of never goes, whatever's been dug behind it, unless a friend's right behind it. One
# between me and another tunnel only opens right by me. So I'm behind whatever's low, and in front of whatever isn't.

# There's rock to draw at a piece now, or there isn't any more, for whatever else goes by where it is.
signal put_together(piece: Vector2i)
signal went(piece: Vector2i)

const PIECE := 8
# How many pieces _window goes on for past the one in the middle of it, each way. All but the ones round its edge are drawn, so there's always
# a picture of what's past the last.
const AROUND := 8
# _window moves once I'm more than this many pieces off the middle of it, so walking back and forth never has it follow me about.
const STRAYS := 1
const A_FRAME := 2
# In tiles. Past this nobody's looking closely enough to see one come a frame late.
const AT_ONCE := 20.0
const PARTS := 3
# The colours of the stones come round again every this many tiles.
const STONES_REPEAT := 3
# How long a tile that's been hit jolts for.
const JOLTS_FOR := 0.12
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
# How near a lump of ore whatever hides it is cut, even a wall I can see the front of, as it's what I'm there for.
const NEAR_ORE := 6

# What draws the ground, the rock and the lid, in that order (see mine_ground.gdshader).
var paints: Array[ShaderMaterial] = []
# Which of Mine's hills is drawn.
var _which := -1
# The tiles the pictures cover, and so what's drawn, but for a piece round the edge.
var _window := Rect2i()
var _middle := Vector2i.ZERO
# {its place, in pieces: Piece}, and the ones that want putting together again.
var _pieces := {}
var _stale := {}
# The ones I've left behind. Letting go of all their shapes takes a moment, so they go one a frame.
var _left_behind: Array[Piece] = []
# What it is past the pieces, flat, as far as anyone can see.
var _past := MeshInstance3D.new()
var _has_lid := true
# What each tile's made of (see Mine.picture), which is also how underground.gdshaderinc knows what's rock.
var _kinds: Image
var _kinds_picture: ImageTexture
# How cracked each tile is in red, how hard it's jolting in green, and whether it's the one I mean in blue.
var _tiles: Image
var _tiles_picture: ImageTexture
# Where there are flecks of ore: see Mine.flecks.
var _flecks_picture: ImageTexture
# Which of Layers each tile's in.
var _layers_picture: ImageTexture
var _jolts := {}
var _meant := Mine.NOWHERE
# How high the rock in each cell is drawn now: from the yard in red, and from inside in green. It starts from how it is with nobody
# underground. See uncut.
var _cut: Image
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
# {cell: how high its walls will be} for the rock on its way up or down, which is what the mouse goes by: it would throw off where that points.
var _settles := {}
# The rock that's gone up or down since the last frame, for whatever has to be looked at again with it.
var moved: Array[Vector2i] = []
# Whether the camera's turned since the last frame, or _window's moved, so that whatever stands on the rock has to be looked at again.
var has_turned := false
var has_shifted := false
var _us := [Vector2.ZERO]

static var _luck := RandomNumberGenerator.new()
# {which sides: Shape} of a tile of rock with nothing but rock past those sides.
static var _plain := {}
static var _lid_tile: Shape
# A piece that's nothing but rock, with nothing but rock round it: there are only three, by the colours of their stone.
static var _solid := {}
# {turn: {cell: how high it's cut}} for what's in the way of the yard. See yard_cuts.
static var _yard_cuts := {}
# {turn: which cells beside a tile of floor hide some of it}.
static var _hides := {}


# One piece: its ground, its rock and its lid.
class Piece extends Node3D:
	var parts: Array[MeshInstance3D] = []
	# {tile: [a Shape or null for each of those]} and {[tile, side]: Shape} of the stones on each side that faces the floor. Once made, those never change.
	var shapes := {}
	var sides := {}

	func _init() -> void:
		for part in PARTS:
			var node := MeshInstance3D.new()
			if part == 0:
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node)
			parts.append(node)


func _init() -> void:
	add_child(_past)


# Everything as it is now. It's all made the first time and whenever it's another hill, and otherwise only what's changed since I was here.
# The pictures are only handed over while they're seen, so they're caught up here.
func arrive(us: Array) -> void:
	if _which != Mine.which:
		_which = Mine.which
		for piece: Vector2i in _pieces.keys():
			_drop(piece)
		_window = Rect2i()
		_jolts.clear()
	else:
		_catch_up()
		_show_flecks()
	_drawn_at = -1
	_look_round(us[0], 0)
	while not _stale.is_empty():
		_put_together(_stale.keys()[0])
	_show_tiles()
	_show_cuts(us, 0.0)


# Once a frame while I'm in the mine.
func step(seconds: float, us: Array) -> void:
	has_shifted = _look_round(us[0], STRAYS)
	# Moving _window is enough for one frame.
	if not has_shifted:
		_put_some_together(us[0])
		if not _left_behind.is_empty():
			_left_behind.pop_back().free()
	if not _jolts.is_empty():
		for cell: Vector2i in _jolts.keys():
			_jolts[cell] -= seconds / JOLTS_FOR
			if _jolts[cell] <= 0.0:
				_jolts.erase(cell)
			_show_tile(cell)
		_tiles_picture.update(_tiles)
	_show_cuts(us, seconds)


func _put_some_together(me: Vector2) -> void:
	for i in mini(A_FRAME, _stale.size()):
		var nearest: Vector2i = _stale.keys()[0]
		for piece: Vector2i in _stale:
			if _far(piece, me) < _far(nearest, me):
				nearest = piece
		if i > 0 and _far(nearest, me) > AT_ONCE * AT_ONCE:
			return
		_put_together(nearest)


static func _far(piece: Vector2i, me: Vector2) -> float:
	return ((Vector2(piece) + Vector2.ONE * 0.5) * PIECE).distance_squared_to(me)


static func piece_of(cell: Vector2i) -> Vector2i:
	return Vector2i((Vector2(cell) / PIECE).floor())


# The tiles of a piece. In front of the hill it's MineLook's.
static func tiles_of(piece: Vector2i) -> Array[Vector2i]:
	return Plot.cells(Rect2i(piece * PIECE, Vector2i.ONE * PIECE).intersection(Hill.ALL))


# Whether a tile's among the ones that are drawn.
func shows(cell: Vector2i) -> bool:
	return _window.grow(-PIECE).has_point(cell)


# Has _window round me, if I'm more than this many pieces from the middle of it. Whether it moved.
func _look_round(me: Vector2, strays: int) -> bool:
	var middle := piece_of(Vector2i(me.floor()))
	var off := (middle - _middle).abs()
	if _window.has_area() and maxi(off.x, off.y) <= strays:
		return false
	var was := _window
	_middle = middle
	_window = Rect2i(middle * PIECE, Vector2i.ONE * PIECE).grow(AROUND * PIECE)
	_kinds = Mine.picture(_window)
	_cut = _shifted_cuts(was)
	_moving = _still_in(_moving)
	_settles = _still_in(_settles)
	_waits = _still_in(_waits)
	_low = _still_in(_low)
	if _kinds_picture == null:
		_tiles = Image.create_empty(_window.size.x, _window.size.y, false, Image.FORMAT_RGB8)
		_kinds_picture = ImageTexture.create_from_image(_kinds)
		_tiles_picture = ImageTexture.create_from_image(_tiles)
		_cuts_picture = ImageTexture.create_from_image(_cut)
		RenderingServer.global_shader_parameter_set("mine_rock", _kinds_picture)
		for paint in paints:
			paint.set_shader_parameter("cuts", _cuts_picture)
			paint.set_shader_parameter("tiles", _tiles_picture)
		_past.material_override = paints[1]
	else:
		_kinds_picture.update(_kinds)
		_cuts_picture.update(_cut)
	RenderingServer.global_shader_parameter_set("mine_from", _window.position)
	_show_flecks()
	_show_tiles()
	for piece: Vector2i in _pieces.keys():
		if not shows(piece * PIECE):
			_drop(piece)
	for piece in Plot.cells(Rect2i(middle, Vector2i.ONE).grow(AROUND - 1)):
		if not _pieces.has(piece) and Hill.ALL.intersects(Rect2i(piece * PIECE, Vector2i.ONE * PIECE)):
			_add(piece)
	_past.mesh = _all_past(_window.grow(-PIECE))
	return true


func _show_flecks() -> void:
	var flecks := Mine.flecks(_window)
	var layers := Mine.layers_picture(_window)
	if _flecks_picture == null:
		_flecks_picture = ImageTexture.create_from_image(flecks)
		_layers_picture = ImageTexture.create_from_image(layers)
		for paint in paints:
			paint.set_shader_parameter("flecks", _flecks_picture)
			paint.set_shader_parameter("layers", _layers_picture)
	else:
		_flecks_picture.update(flecks)
		_layers_picture.update(layers)


func _still_in(cells: Dictionary) -> Dictionary:
	var out := {}
	for cell: Vector2i in cells:
		if _window.has_point(cell):
			out[cell] = cells[cell]
	return out


func _drop(piece: Vector2i) -> void:
	_pieces[piece].visible = false
	_left_behind.append(_pieces[piece])
	_pieces.erase(piece)
	_stale.erase(piece)
	went.emit(piece)


# A piece that's all rock is there at once, and the rest as there's time.
func _add(piece: Vector2i) -> void:
	var node := Piece.new()
	node.position = Vector3(piece.x, 0.0, piece.y) * PIECE
	node.parts[2].visible = _has_lid
	add_child(node)
	_pieces[piece] = node
	if _is_solid(piece):
		node.parts[1].mesh = _solid_mesh(piece)
	else:
		_stale[piece] = true


# Whether a piece and what's round it is all rock, too far in for the colour of its stone to change along the way.
static func _is_solid(piece: Vector2i) -> bool:
	var rect := Rect2i(piece * PIECE, Vector2i.ONE * PIECE).grow(1)
	return Hill.ALL.encloses(rect) and Mine.MOUTH_LAMP.distance_to(Mine.MOUTH_LAMP.clamp(rect.position, rect.end)) > MineLook.DEEP_AT \
		and Mine.picture(rect).get_data().find(Hill.FLOOR) < 0


func _solid_mesh(piece: Vector2i) -> Mesh:
	var which := posmod(piece.x * PIECE, STONES_REPEAT)
	if not _solid.has(which):
		var all := Shape.new()
		var whole := _tile(range(4))
		for cell in Plot.cells(Rect2i(Vector2i.ZERO, Vector2i.ONE * PIECE)):
			all.copy(whole, Vector3(cell.x, 0.0, cell.y), Color(_stone_of(piece * PIECE + cell), 0.0), cell)
		_solid[which] = all.mesh(null)
	_pieces[piece].parts[1].material_override = paints[1]
	return _solid[which]


# Something about the hill changed (see MineState.apply). Away from the mine, that waits till I'm back.
func heard(change: Dictionary) -> void:
	if _which < 0 or not change.field in ["hill", "hits"] or not is_visible_in_tree():
		return
	if _which != Mine.which:
		arrive(_us)
	elif not sees(change):
		return
	elif change.field == "hill":
		_catch_up()
		if change.has("gone") or change.has("block"):
			_show_flecks()
	elif change.has("key"):
		_show_tile(change.key)
		_tiles_picture.update(_tiles)
	else:
		_show_tiles()


# Whether any of what's changed about the rock could be where it's drawn. With ten people digging all over the hill, most of it isn't.
func sees(change: Dictionary) -> bool:
	if change.has("block"):
		return _window.intersects(Rect2i(change.block * Hill.BLOCK, Vector2i.ONE * Hill.BLOCK))
	if change.get("breaks_in", 0) > 0 or change.has("also"):
		return true
	return not change.has("key") and not change.has("gone") or _window.grow(1).has_point(change.get("key", change.get("gone")))


# The hill's as it is now, with whatever's been opened up since it was last looked at made again.
func _catch_up() -> void:
	var was := _kinds.get_data()
	_kinds = Mine.picture(_window)
	var now := _kinds.get_data()
	var beside := {}
	var wide := _window.size.x
	for y in _window.size.y:
		if was.slice(y * wide, (y + 1) * wide) == now.slice(y * wide, (y + 1) * wide):
			continue
		for x in wide:
			var i := y * wide + x
			if now[i] == Hill.FLOOR and was[i] != Hill.FLOOR:
				var cell := _window.position + Vector2i(x, y)
				_show_tile(cell)
				beside[cell] = true
				for way: Vector2i in Plot.SIDES:
					beside[cell + way] = true
	for cell: Vector2i in beside:
		var piece := piece_of(cell)
		if _pieces.has(piece):
			_pieces[piece].shapes.erase(cell)
			_stale[piece] = true
	_kinds_picture.update(_kinds)
	_tiles_picture.update(_tiles)


# A tile's been hit, and jolts.
func jolt(cell: Vector2i) -> void:
	_jolts[cell] = 1.0


# The tile I mean to dig, or Mine.NOWHERE, so it's lit well enough to see how it's going.
func mean(cell: Vector2i) -> void:
	if cell == _meant:
		return
	var was := _meant
	_meant = cell
	_show_tile(was)
	_show_tile(cell)
	_tiles_picture.update(_tiles)


# Cuts down whatever's in my way from here, and lets the rest back up, a bit at a time. With the camera turned it's all as it should be at once.
func _show_cuts(us: Array, seconds: float) -> void:
	_us = us
	moved.clear()
	has_turned = _drawn_at != Iso.turn
	if has_turned:
		_drawn_at = Iso.turn
		_cut = _shifted_cuts(Rect2i())
		_low.clear()
		_i_was = []
		_they_were = []
		_moving.clear()
		_settles.clear()
		_waits.clear()
	if _look_again(us):
		var was := _low
		_low = _low_for_friends.duplicate()
		_low.merge(_low_for_me)
		_low = _still_in(_low)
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
		var is_at := _cut.get_pixelv(cell - _window.position)
		var to := minf(uncut(cell).y, MineLook.LOW if _low.has(cell) or _waits.has(cell) else MineLook.HIGH)
		var takes := GOES_DOWN_IN if to < is_at.g else COMES_UP_IN
		var high := to if has_turned else move_toward(is_at.g, to, (MineLook.HIGH - MineLook.LOW) * seconds / takes)
		_cut.set_pixelv(cell - _window.position, Color(is_at.r, high, 0.0))
		moved.append(cell)
		_settles[cell] = to
		if high == to:
			_moving.erase(cell)
			_settles.erase(cell)
	_cuts_picture.update(_cut)


# Works out what's in the way again for whichever of us has moved to another tile. Whether anyone has.
func _look_again(us: Array) -> bool:
	var me: Vector2 = us[0]
	var is_under := Mine.is_underground(me)
	var i_am := [Vector2i(me.floor()), Mine.floors]
	var is_near := func(spot: Vector2) -> bool: return is_under and shows(Vector2i(spot.floor())) and Mine.is_underground(spot)
	var they_are := [us.slice(1).filter(is_near).map(func(spot): return Vector2i(spot.floor())), Mine.floors]
	var have_i := i_am != _i_was
	var have_they := they_are != _they_were
	if have_i:
		_i_was = i_am
		_low_for_me = low_for(me, SEES, Iso.turn) if is_under else {}
	if have_they:
		_they_were = they_are
		_low_for_friends = {}
		for tile: Vector2i in they_are[0]:
			_low_for_friends.merge(low_for(Vector2(tile) + Vector2.ONE * 0.5, SEES_BY_FRIENDS, Iso.turn))
	return have_i or have_they


# How high a tile's cut now, seen from inside.
func high_at(cell: Vector2i) -> float:
	return _cut.get_pixelv(cell - _window.position).g if _window.has_point(cell) else MineLook.LOW


# The same, as it'll be once nothing's moving.
func settled_at(cell: Vector2i) -> float:
	return _settles[cell] if _settles.has(cell) else high_at(cell)


# How cracked every tile is, and the rest: hardly any are.
func _show_tiles() -> void:
	_tiles.fill(Color.BLACK)
	for cell: Vector2i in Session.state.get("mine", {}).get("hits", {}):
		_show_tile(cell)
	for cell: Vector2i in _jolts:
		_show_tile(cell)
	_show_tile(_meant)
	_tiles_picture.update(_tiles)


func _show_tile(cell: Vector2i) -> void:
	if not _window.has_point(cell):
		return
	_tiles.set_pixelv(cell - _window.position, Color(Picks.done(Session.state, cell), _jolts.get(cell, 0.0), 1.0 if cell == _meant else 0.0))


# Whether there's floor to draw at a tile, whatever's lying on it: a lump of ore that shows, or one of the rocks across the way in.
static func _is_clear(cell: Vector2i) -> bool:
	return Mine.is_open(cell) or Mine.is_fallen(cell)


# One tile's shapes, as it is now, from its piece's own corner: [its ground, its rock, its lid], each a Shape or null.
func _shape(piece: Piece, cell: Vector2i, at: Vector2i) -> Array:
	if not _is_clear(cell):
		return [null, _rock(piece, cell, at), null]
	if _lid_tile == null:
		_lid_tile = _tile(range(4), MineLook.HIGH + 0.05)
	var lid := Shape.new()
	lid.copy(_lid_tile, Vector3(at.x, 0.0, at.y), Color(Color.WHITE, 0.0), at)
	return [_ground(cell, at), null, lid]


# The floor, on under any wall, whose stones may sit back from the edge of it.
static func _ground(cell: Vector2i, at: Vector2i) -> Shape:
	var out := Shape.new()
	var rect := Rect2(Vector2(at), Vector2.ONE)
	out.top(rect.grow_individual(0.0 if _is_clear(cell + Vector2i.LEFT) else 0.2, 0.0 if _is_clear(cell + Vector2i.UP) else 0.2,
		0.0 if _is_clear(cell + Vector2i.RIGHT) else 0.2, 0.2 if cell.y < Hill.ALL.end.y - 1 and not _is_clear(cell + Vector2i.DOWN) else 0.0), -0.004)
	return out


# A tile of rock: its top, its sides, and rough stones wherever it faces the floor or the yard.
func _rock(piece: Piece, cell: Vector2i, at: Vector2i) -> Shape:
	var out := Shape.new()
	var plain := []
	for i in 4:
		if _is_clear(cell + Plot.SIDES[i]) or cell.y + Plot.SIDES[i].y >= Hill.ALL.end.y:
			if not piece.sides.has([cell, i]):
				piece.sides[[cell, i]] = _stone_side(cell, at, i)
			out.add(piece.sides[[cell, i]])
		else:
			plain.append(i)
	if not _plain.has(plain):
		_plain[plain] = _tile(plain)
	out.copy(_plain[plain], Vector3(at.x, 0.0, at.y), Color(_stone_of(cell), 0.0), at)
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
	var which := posmod(cell.x * 7 + cell.y * 3, STONES_REPEAT)
	return MineLook.ROCK[which].lerp(MineLook.DEEP[which], _deep(cell))


# The stones along one side of a tile, and what shows between them. They come from the tile's own place, so digging one never moves another's.
static func _stone_side(cell: Vector2i, at: Vector2i, i: int) -> Shape:
	var out := Shape.new()
	_luck.seed = Hill.count_of(cell) * 4 + i + 1
	var outwards := Vector2(Plot.SIDES[i])
	var along := Vector2(-outwards.y, outwards.x)
	var middle := Vector2(at) + Vector2.ONE * 0.5
	stones(out, _luck, Vector2(at), middle + outwards * 0.5, outwards, along, cell.y + Plot.SIDES[i].y >= Hill.ALL.end.y, _deep(cell))
	var back := middle + outwards * (0.5 + MineLook.JUTS.x - 0.02)
	out.side(back - along * 0.5, back + along * 0.5, 0.0, MineLook.UNCUT, outwards, Color(_stone_of(cell).darkened(0.45), 1.0), outwards, Vector2(at))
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
func _put_together(where: Vector2i) -> void:
	_stale.erase(where)
	var piece: Piece = _pieces[where]
	var all: Array[Shape] = []
	for part in PARTS:
		all.append(Shape.new())
	for cell in tiles_of(where):
		if not piece.shapes.has(cell):
			piece.shapes[cell] = _shape(piece, cell, cell - where * PIECE)
		for part in PARTS:
			if piece.shapes[cell][part] != null:
				all[part].add(piece.shapes[cell][part])
	for part in PARTS:
		piece.parts[part].mesh = all[part].mesh(paints[part]) if not all[part].is_empty() else null
	put_together.emit(where)


# The hill past the pieces.
static func _all_past(drawn: Rect2i) -> Mesh:
	var out := Shape.new()
	var wide := MineLook.AROUND
	var inner := Rect2(drawn)
	var front := float(Hill.ALL.end.y)
	var low := minf(inner.end.y, front)
	for one: Rect2 in [Rect2(inner.position.x - wide, inner.position.y - wide, inner.size.x + wide * 2.0, wide), Rect2(inner.position.x - wide, inner.position.y, wide, low - inner.position.y),
			Rect2(inner.end.x, inner.position.y, wide, low - inner.position.y), Rect2(inner.position.x - wide, low, inner.size.x + wide * 2.0, minf(front - low, wide))]:
		if one.has_area():
			MineLook.flat(out, one, MineLook.HIGHEST, one.end.y == front, false)
	return out.mesh(null)


# From inside, the lid's gone, so there's no need to draw it.
func show_lid(is_shown: bool) -> void:
	if is_shown == _has_lid:
		return
	_has_lid = is_shown
	for piece: Vector2i in _pieces:
		_pieces[piece].parts[2].visible = is_shown


# How high the rock's cut.

# How high the rock in a cell is from this turn with nobody underground: as the hill, seen from the yard, and as walls, seen from inside.
static func uncut(cell: Vector2i) -> Vector2:
	var cuts := yard_cuts(Iso.turn)
	return cuts[cell] if cuts.has(cell) else _whole(cell)


static func _whole(cell: Vector2i) -> Vector2:
	var high := MineLook.hill_at(cell)
	return Vector2(high, MineLook.HIGH if cell.y < Hill.ALL.end.y else minf(high, MineLook.HIGH))


# That for all of _window. was is what _cut covers, and where that's the same tiles they stay as they are.
func _shifted_cuts(was: Rect2i) -> Image:
	var out := Image.create_empty(_window.size.x, _window.size.y, false, Image.FORMAT_RGF)
	out.fill(Color(MineLook.HIGHEST, MineLook.HIGH, 0.0))
	# Far enough back it's all as high as it gets.
	var steps := Rect2i(_window.position.x, Hill.ALL.end.y - MineLook.STEPS_WITHIN, _window.size.x, MineLook.STEPS_WITHIN + Mine.FRONT.size.y).intersection(_window)
	for cell in Plot.cells(steps):
		if not was.has_point(cell):
			var high := _whole(cell)
			out.set_pixelv(cell - _window.position, Color(high.x, high.y, 0.0))
	var cuts := yard_cuts(Iso.turn)
	for cell: Vector2i in cuts if steps.has_area() else {}:
		if _window.has_point(cell):
			out.set_pixelv(cell - _window.position, Color(cuts[cell].x, cuts[cell].y, 0.0))
	var both := was.intersection(_window)
	if both.has_area():
		out.blit_rect(_cut, Rect2i(both.position - was.position, both.size), both.position - _window.position)
	return out


# {cell: how high it is, as uncut has it} for the rock that's cut for the yard to be seen from this turn. The hill only opens for the yard, so digging never
# changes it. See low_for for the rest.
static func yard_cuts(turn: int) -> Dictionary:
	if _yard_cuts.has(turn):
		return _yard_cuts[turn]
	var out := {}
	# From all over the yard towards the camera, whatever rock's in the way. There's nothing but a low bank between the track and any camera.
	var to_camera := -Iso.up(turn)
	for cell in Plot.cells(Mine.YARD):
		for off: Vector2 in MineLook.FLOOR_SPOTS:
			var far := 0.0
			while far < MineLook.HILL_CLEARS_TO:
				far += MineLook.CUT_STEP
				var over := Vector2i((Vector2(cell) + off + to_camera * far).floor())
				if over.y >= Mine.FRONT.end.y:
					break
				var high: Vector2 = out[over] if out.has(over) else _whole(over)
				if far <= MineLook.HIDES:
					high.y = minf(high.y, MineLook.LOW)
				if over.y < Hill.ALL.end.y:
					high.x = minf(high.x, MineLook.LOW + maxf(far - 1.0, 0.0) * MineLook.HILL_CLEARS)
				out[over] = high
	_yard_cuts[turn] = out
	return out


# The rock that hides any floor within far tiles that can be seen from a spot, {cell: true}. Never a wall that's seen from the front there, but
# for one that hides a lump of ore.
static func low_for(from: Vector2, far: int, turn: int) -> Dictionary:
	if not _hides.has(turn):
		_hides[turn] = _hides_from(turn)
	var middle := from.floor() + Vector2.ONE * 0.5
	var out := {}
	# {rock: how far off floor can be and still have it cut, squared}. The same rock hides many of them, and is only asked about once.
	var cut_within := {}
	for cell in seen_from(from, far):
		var how_far := (Vector2(cell) + Vector2.ONE * 0.5).distance_squared_to(middle)
		var is_ore := how_far <= NEAR_ORE * NEAR_ORE and Mine.deposit_at(cell) != Mine.NOWHERE
		for off: Vector2i in _hides[turn]:
			var rock := cell + off
			if is_ore:
				if Mine.AREA.has_point(rock) and not Mine.is_open(rock):
					out[rock] = true
				continue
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
	if not Mine.AREA.has_point(rock) or Mine.is_open(rock):
		return -1
	var within := far
	for way: Vector2i in Plot.SIDES:
		if Vector2(way).dot(-Iso.up(turn)) < 0.01 or not Mine.is_open(rock + way):
			continue
		if _sees_side(me, rock, way):
			return -1
		within = mini(far, SEES_THROUGH)
	return within * within


# Whether any of one side of a tile of rock can be seen from here.
static func _sees_side(me: Vector2, rock: Vector2i, way: Vector2i) -> bool:
	var side := Vector2(rock) + Vector2.ONE * 0.5 + Vector2(way) * 0.55
	return [0.0, -0.4, 0.4].any(func(off: float) -> bool: return Mine.clear_line(me, side + Vector2(way.y, way.x) * off))


# The floor, and any lumps of ore, within far tiles of someone with no rock between, looking out from the middle of their tile.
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
				if Mine.is_open(next) and Mine.clear_line(Vector2(mine) + Vector2.ONE * 0.5, Vector2(next) + Vector2.ONE * 0.5):
					out.append(next)
		i += 1
	return out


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
