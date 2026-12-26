class_name MineMap
extends SubViewport

# The mine on the big map, painted, as the real one's black and only drawn near me. It's a picture with a pixel to a dot, in the game's
# colors, drawn again only when the map moves or something in it changes. All of the hill it's ever told of is which tiles are open, and
# which deposits show: see _opened_since and Mine.deposits. What nobody's opened up is the same rock everywhere, whatever's in it, but with the
# console's xray on: see MineXray.

# How bright a lantern is on each tile round it.
const GLOW := 0.95
const SHADER := preload("res://view/screen/mine_map.gdshader")
# How far past what's in the window it has to know of, in tiles: as far as rock shows and light gets.
const PAST := 6
# From this many dots a tile, rails and what's lying about have a shape.
const SHAPES_FROM := 5.0

const RAIL := Color("b39d8c")
const RAIL_FAR := Color("86705f")
const SLEEPER := Color("5c2c2a")
const TIMBER := Color("7f3d2d")
const STONES := Color("9b8bb0")
const POST := Color("a15236")
const FLAME := Color("fff3c4")
const LAMP := Color("fbb54a")
const LAMP_EDGE := Color("e8662c")
const UNLIT := Color("5b6a78")
const PIT := Color("2f2848")
# Copper ore, as deposit.gdshader has it: most of it, along its edges, and where it's bare metal.
const ORE := Color("5fae8c")
const IRON := Color("8f93ad")
const IRON_EDGE := Color("4f5268")
const IRON_BRIGHT := Color("d2693a")
const ORE_EDGE := Color("336659")
const ORE_BRIGHT := Color("e09a62")
# From this many dots across, a deposit has a dark edge round it.
const EDGED_FROM := 5

# All the open tiles there are, as a box round them, with the yard.
var dug := Rect2i(Mine.YARD)

# {block: a picture of it with a dot a tile, white where it's open}, and how many tiles that is.
var _blocks := {}
var _counts := {}
# {its first tile: true} for every deposit that's shown so far. And {what it was drawn from: a picture of one}, for this many dots a tile.
var _lumps := {}
var _lump_pictures := {}
var _pictures_for := 0.0
# Which hill they're of, and how many times its floor had changed.
var _hill := [-1, -1]
var _paint := ShaderMaterial.new()
var _ground := ColorRect.new()
var _things := Control.new()
# The blocks the pictures for the shader have in them now, and what they were made from.
var _held := Rect2i()
var _open_picture: ImageTexture
var _glow_picture: ImageTexture
var _open_image: Image
var _lit := 0
var _drawn := []
# Dots a tile, and the first dot, as it's drawn now.
var _tile := 5.0
var _first := Vector2.ZERO
var _stamp: Image


func _init() -> void:
	disable_3d = true
	gui_disable_input = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_paint.shader = SHADER
	_paint.set_shader_parameter("nearest_color", Palette.kept_colors(Palette.GREENS))
	_paint.set_shader_parameter("grain", Blocks.keep("mine map grain", Land._noise.bind(Land.GRAIN_DOTS, 0.35)))
	_paint.set_shader_parameter("patches", Blocks.keep("mine map patches", Land._noise.bind(Land.GRAIN_DOTS, 0.02)))
	_paint.set_shader_parameter("mouth", Mine.MOUTH_Y)
	_paint.set_shader_parameter("yard", Vector4(Mine.YARD.position.x, Mine.YARD.position.y, Mine.YARD.end.x, Mine.YARD.end.y))
	_paint.set_shader_parameter("track", Vector2(Mine.TRACK.position.y, Mine.TRACK.end.y))
	_paint.set_shader_parameter("lane", Mine.CAB_LANE)
	_ground.material = _paint
	add_child(_ground)
	_things.draw.connect(_draw_things)
	add_child(_things)


# All the map ever asks of the hill: each block with more floor in it than known says, as {block: its open tiles}. Nobody's been in while the
# rocks are across the mouth, so till one's gone there's nothing to know.
static func _opened_since(known: Dictionary) -> Dictionary:
	var out := {}
	if Mine.is_shut():
		return out
	for block: Vector2i in Mine._hill:
		var rock: PackedByteArray = Mine._hill[block]
		if rock.count(Hill.FLOOR) > known.get(block, 0):
			out[block] = Hill.floor_in(block, rock)
	return out


# All of it there is to see now.
func reach() -> Rect2i:
	return MineXray.reach(dug) if MineXray.is_on else dug


# Whatever's been opened up since it last looked.
func look() -> void:
	var now := [Mine.which, Mine.floors]
	if now != _hill:
		_look_at_floor(now)
	_look_at_lumps()


func _look_at_floor(now: Array) -> void:
	if _hill[0] != Mine.which:
		_lumps.clear()
		_blocks.clear()
		_counts.clear()
		_held = Rect2i()
		dug = Mine.YARD
	_hill = now
	var more := _opened_since(_counts)
	for block: Vector2i in more:
		if not _blocks.has(block):
			_blocks[block] = Image.create_empty(Hill.BLOCK, Hill.BLOCK, false, Image.FORMAT_L8)
		_counts[block] = more[block].size()
		for cell: Vector2i in more[block]:
			if cell.y < Mine.YARD.position.y:
				_blocks[block].set_pixelv(cell - block * Hill.BLOCK, Color.WHITE)
				dug = dug.merge(Rect2i(cell, Vector2i.ONE))
		if _held.has_point(block):
			_put(block)
	if not more.is_empty() and _open_picture != null and _held.has_area():
		_open_picture.update(_open_image)


# A deposit that shows sits in a hollow its own size. Once it's been collected that's floor, so it never closes up again.
func _look_at_lumps() -> void:
	var has_more := false
	if Mine.is_shut():
		return
	for first in Mine.deposits():
		if _lumps.has(first):
			continue
		_lumps[first] = true
		has_more = true
		for cell in Plot.cells(Deposits.tiles(first, Mine.kind(first))):
			var block := Hill.block_of(cell)
			if not _blocks.has(block):
				_blocks[block] = Image.create_empty(Hill.BLOCK, Hill.BLOCK, false, Image.FORMAT_L8)
			_blocks[block].set_pixelv(cell - block * Hill.BLOCK, Color.WHITE)
			dug = dug.merge(Rect2i(cell, Vector2i.ONE))
			if _held.has_point(block):
				_put(block)
	if has_more and _open_picture != null and _held.has_area():
		_open_picture.update(_open_image)


func _put(block: Vector2i) -> void:
	_open_image.blit_rect(_blocks[block], Rect2i(Vector2i.ZERO, Vector2i.ONE * Hill.BLOCK), (block - _held.position) * Hill.BLOCK)


# Draws it again if it's changed: this many dots, from the first, with this many to a tile.
func show_from(first: Vector2, dots: Vector2i, tile: float) -> void:
	look()
	var state := Session.state
	var mine: Dictionary = state.get("mine", {})
	var lit := hash([Mine.is_shut(), Lanterns.all(state), mine.get("lamp", false), mine.get("has_cart", false), state.get("mine", {}).get("old", {}).size()])
	var lumps := Mine.deposits().map(func(one: Vector2i) -> Array:
		var work := Splitting.at(state, one)
		return [one, work.is_down, work.gives])
	# The land over it is the colour of the day.
	var now := [int(state.get("day", 0)), first, dots, tile, _hill, lit, lumps, Landings.all(Session.state).size(), Winding.of(Session.state).size(), Mine.changes if MineXray.is_on else -1]
	if now == _drawn:
		return
	_drawn = now
	_first = first
	_tile = tile
	size = dots
	_ground.size = dots
	_things.size = dots
	var from := Hill.block_of(Vector2i((first / tile).floor()) - Vector2i.ONE * PAST)
	var to := Hill.block_of(Vector2i(((first + Vector2(dots)) / tile).ceil()) + Vector2i.ONE * PAST)
	var held := Rect2i(from, to - from + Vector2i.ONE)
	var has_moved := held != _held
	if has_moved:
		_held = held
		_open_image = Image.create_empty(held.size.x * Hill.BLOCK, held.size.y * Hill.BLOCK, false, Image.FORMAT_L8)
		for block: Vector2i in _blocks:
			if held.has_point(block):
				_put(block)
		_open_picture = ImageTexture.create_from_image(_open_image)
		_paint.set_shader_parameter("opened", _open_picture)
		_paint.set_shader_parameter("starts", Vector2(held.position * Hill.BLOCK))
	if has_moved or lit != _lit:
		_lit = lit
		_light(state)
	_paint.set_shader_parameter("size", Vector2(dots))
	_paint.set_shader_parameter("first", first)
	_paint.set_shader_parameter("tile", tile)
	_things.queue_redraw()
	render_target_update_mode = SubViewport.UPDATE_ONCE


# A soft round of light for each lantern that's lit, and the mouth's lamp.
func _light(state: Dictionary) -> void:
	var half := ceili(Lanterns.REACH)
	if _stamp == null:
		_stamp = Image.create_empty(half * 2 + 1, half * 2 + 1, false, Image.FORMAT_LA8)
		for y in half * 2 + 1:
			for x in half * 2 + 1:
				var far := Vector2(x - half, y - half).length() / Lanterns.REACH
				_stamp.set_pixel(x, y, Color(1.0, 1.0, 1.0, GLOW * pow(clampf(1.0 - far, 0.0, 1.0), 1.2)))
	var starts := _held.position * Hill.BLOCK
	var image := Image.create_empty(_held.size.x * Hill.BLOCK, _held.size.y * Hill.BLOCK, false, Image.FORMAT_LA8)
	var whole := Rect2i(starts, image.get_size()).grow(half)
	var lanterns := Lanterns.all(state)
	var cells := lanterns.keys().filter(func(cell: Vector2i) -> bool: return Lanterns.is_lit(lanterns[cell]) and whole.has_point(cell) and Mine.is_floor(cell) and not Mine.is_shut())
	if MineLook.is_lamp_lit():
		cells.append(Vector2i(Mine.MOUTH_LAMP))
	for cell: Vector2i in cells:
		image.blend_rect(_stamp, Rect2i(Vector2i.ZERO, _stamp.get_size()), cell - starts - Vector2i.ONE * half)
	_glow_picture = ImageTexture.create_from_image(image)
	_paint.set_shader_parameter("glow", _glow_picture)


# What's in the tunnels, in dots of the ground.

func _draw_things() -> void:
	_things.draw_set_transform(-_first)
	var seen := Rect2(_first / _tile, Vector2(size) / _tile).grow(1.0)
	for grid in Mine.GRIDS:
		_draw_grid(Rect2(grid))
	for x in [Mine.MOUTH_FROM, Mine.MOUTH_TO]:
		_box(Vector2(x, Mine.MOUTH_Y), Vector2.ONE * 0.4, POST)
	_draw_yard()
	if not Mine.is_shut():
		_draw_inside(seen)
	for cell in Mine.mouth():
		if Mine.is_fallen(cell):
			_draw_rock(Vector2(cell) + Vector2(0.5, 0.65), 1.15)
	_draw_lantern(Mine.MOUTH_LAMP, MineLook.is_lamp_lit())
	if MineXray.is_on:
		var found := MineXray.found()
		for kind in MineXray.KINDS:
			for cell: Vector2i in found[kind]:
				if seen.has_point(cell):
					_things.draw_rect(Rect2(Vector2(cell) * _tile, Vector2.ONE * _tile), MineXray.COLOURS[kind])


# The old hut and the cart on its side.
func _draw_yard() -> void:
	var hut := Rect2(Mine.HUT).grow(-0.15)
	_box(hut.get_center(), hut.size + Vector2.ONE * 0.25, BigMap.INK)
	for i in 3:
		_box(hut.position + Vector2(hut.size.x * (i * 2 + 1) / 6.0, hut.size.y / 2.0), Vector2(hut.size.x / 3.0, hut.size.y), YardLook.IRON_ROOF[i])
	var cart := Rect2(Mine.CART).get_center()
	_box(cart, Vector2(1.5, 0.9), BigMap.INK)
	_box(cart, Vector2(1.2, 0.6), YardLook.RUST[1])
	if not Session.state.get("mine", {}).get("has_cart", false):
		_box(cart + Vector2(0.1, 0.65), Vector2(0.7, 0.3), ORE)


# One of the rocks across the way in: round, dark at the edge and light at its top left.
func _draw_rock(middle: Vector2, wide: float) -> void:
	for one: Array in [[0.0, wide, BigMap.INK], [0.0, wide - 0.3, FallenLook.ROCKS[1]], [-0.12, wide - 0.6, FallenLook.FRESH[2]]]:
		var at: Vector2 = middle + Vector2.ONE * one[0]
		_box(at, Vector2(one[1], one[1] * 0.7), one[2])
		_box(at, Vector2(one[1] * 0.7, one[1]), one[2])


func _draw_inside(seen: Rect2) -> void:
	for cell in Mine.RAILS:
		if seen.has_point(cell):
			_draw_rails(cell, Plot.SIDES.filter(func(way: Vector2i) -> bool: return cell + way in Mine.RAILS or cell.y + way.y == int(Mine.MOUTH_Y)), true)
	var old: Dictionary = Session.state.get("mine", {}).get("old", {})
	for cell: Vector2i in old:
		if not seen.has_point(cell) or not Mine.is_floor(cell):
			continue
		var middle := Vector2(cell) + Vector2.ONE * 0.5
		match old[cell].x:
			OldWorks.RAILS, OldWorks.SLEEPERS:
				var way: Vector2i = Plot.SIDES[old[cell].y]
				_draw_rails(cell, [way, -way], old[cell].x == OldWorks.RAILS)
			OldWorks.TIMBER:
				if _tile >= SHAPES_FROM:
					var against := Vector2(Plot.SIDES[old[cell].y])
					_box(middle + against * 0.35, Vector2(0.7, 0.7) - against.abs() * 0.5, TIMBER)
			OldWorks.STONES:
				if _tile >= SHAPES_FROM:
					_box(middle + Vector2(-0.2, 0.1), Vector2.ONE * 0.2, STONES)
					_box(middle + Vector2(0.2, -0.15), Vector2.ONE * 0.15, STONES)
	for first in Mine.deposits():
		var tiles := Rect2(Deposits.tiles(first, Mine.kind(first)))
		if seen.intersects(tiles):
			var picture := _lump(first)
			_things.draw_texture(picture, (tiles.get_center() * _tile - picture.get_size() / 2.0).round())
	var landings := Landings.all(Session.state)
	for landing: Vector2i in landings:
		if landings[landing] != Landings.WINDING:
			var deck := Rect2(Landings.rect_of(landing, landings[landing]))
			if seen.intersects(deck):
				_box(deck.get_center(), deck.size, BigMap.INK)
				_box(deck.get_center(), deck.size - Vector2.ONE * 0.4, LandingLook.PLANKS[1])
				_box(Landings.cart_on(landing, landings[landing]), Vector2.ONE * 1.1, YardLook.RUST[1])
	var winding := Winding.of(Session.state)
	if winding.has("at"):
		var shaft := Rect2(Winding.shaft_of(winding.at))
		if seen.intersects(shaft):
			_box(shaft.get_center(), shaft.size + Vector2.ONE * 0.4, TIMBER)
			_box(shaft.get_center(), shaft.size - Vector2.ONE * 0.4, BigMap.INK)
	var lanterns := Lanterns.all(Session.state)
	for cell: Vector2i in lanterns:
		if seen.has_point(cell) and Mine.is_floor(cell):
			_draw_lantern(Lanterns.spot_of(cell, lanterns[cell]), Lanterns.is_lit(lanterns[cell]))


# A picture of one that shows, as it is now.
func _lump(first: Vector2i) -> Texture2D:
	if _pictures_for != _tile:
		_pictures_for = _tile
		_lump_pictures.clear()
	var byte := Mine.kind(first)
	var work := Splitting.at(Session.state, first)
	var from := [first, byte, work.is_down, work.gives]
	if not _lump_pictures.has(from):
		var about := Splitting.shape(Session.state, first)
		_lump_pictures[from] = ImageTexture.create_from_image(lump_picture(byte, _tile, Hill.count_of(first), work, about))
	return _lump_pictures[from]


# One from above, in dots: a boulder with copper showing green on it, or a grey one of iron, or a round pale egg. Once it's split it's in two halves with a gap
# between, and what's inside shows, until it's collected and there's nothing left of it. What's in an egg isn't given away before then.
static func lump_picture(byte: int, dots_a_tile: float, number: int, work: Dictionary, about: Dictionary) -> Image:
	var kind := Deposits.kind_of(byte)
	var is_egg := kind == Deposits.EGG
	var is_iron := kind == Deposits.IRON
	var ore := IRON if is_iron else ORE
	var tiles := Vector2(Deposits.tiles(Vector2i.ZERO, byte).size)
	var big := Vector2i(((tiles - Vector2.ONE * Deposits.OFF_EDGE[kind]) * dots_a_tile).round()).max(Vector2i(2, 2))
	var half := Vector2(big) / 2.0
	var rocks: Array = DepositLook.ROCKS[kind]
	var bands: Array = EggLook.BANDS[ThunderEggs.COLORINGS[about.coloring]]
	var share: float = float(work.gives) / about.most
	var has_edge := mini(big.x, big.y) >= EDGED_FROM
	var luck := RandomNumberGenerator.new()
	# How far along each row it reaches, either side of its middle, in dots. The first and last are for the rows past its ends.
	var square := 2.0 if is_egg else DepositLook.SQUARE
	var reach := PackedFloat32Array([-1.0])
	for y in big.y:
		var down := absf(y + 0.5 - half.y) / half.y
		reach.append(half.x * pow(maxf((1.0 if has_edge else 1.6) - pow(down, square), 0.0), 1.0 / square))
	reach.append(-1.0)
	# It's in lumps of two dots each way.
	var specks := PackedFloat32Array()
	luck.seed = number
	for i in (big.x / 2 + 1) * (big.y / 2 + 1):
		specks.append(luck.randf())
	var out := Image.create_empty(big.x, big.y, false, Image.FORMAT_RGBA8)
	for y in big.y:
		for x in big.x:
			var side := absf(x + 0.5 - half.x)
			if side > reach[y + 1]:
				continue
			var at := (Vector2(x, y) + Vector2.ONE * 0.5 - half) / half
			var is_edge := has_edge and (side + 1.0 > reach[y + 1] or side > reach[y] or side > reach[y + 2])
			var speck := specks[y / 2 * (big.x / 2 + 1) + x / 2]
			var light := -at.x * 0.5 - at.y * 0.8
			var color: Color = rocks[int(speck * 2.99)]
			if is_egg:
				color = color.lightened(0.25)
			if work.is_down:
				# Off the crack, from 0 at it to 1 at the far side.
				var off := at.y if Deposits.turn_of(byte) == 0 else at.x
				if absf(off) * (half.y if Deposits.turn_of(byte) == 0 else half.x) < maxf(dots_a_tile * 0.1, 0.6) or is_egg and work.gives == Splitting.HALF and off < 0.0:
					continue
				if is_egg and work.gives != Splitting.GRAVEL:
					var ring := Vector2(at.y if Deposits.turn_of(byte) == 1 else at.x, (absf(off) - 0.5) * 2.0).length()
					for i in EggLook.OUT.size():
						if ring < EggLook.OUT[i]:
							color = bands[i]
				elif not is_egg and absf(off) < 0.72 and speck < 0.35 + share * 0.6:
					color = (IRON_BRIGHT if is_iron else ORE_BRIGHT) if speck < 0.14 else ore
			elif not is_egg and speck < 0.42:
				color = ore if light > -0.3 else IRON_EDGE if is_iron else ORE_EDGE
			elif light > 0.45:
				color = color.lightened(0.2)
			elif light < -0.45:
				color = color.darkened(0.3)
			out.set_pixel(x, y, BigMap.INK if is_edge else color)
	return out


# So big in tiles, and never less than a dot.
func _box(middle: Vector2, big: Vector2, color: Color) -> void:
	var dots := (big * _tile).round().max(Vector2.ONE)
	_things.draw_rect(Rect2((middle * _tile - dots / 2.0).round(), dots), color)


# Out to the sides of a tile the line goes on from. From far out it's one line.
func _draw_rails(cell: Vector2i, ways: Array, has_rails: bool) -> void:
	var middle := ((Vector2(cell) + Vector2.ONE * 0.5) * _tile).floor()
	var out := ceilf(_tile / 2.0)
	if _tile < SHAPES_FROM:
		if has_rails:
			for way: Vector2i in ways:
				var run := Rect2(middle, Vector2.ONE).expand(middle + Vector2(way) * (out - 1.0))
				run.size = run.size.max(Vector2.ONE)
				_things.draw_rect(run, RAIL_FAR)
		return
	var gauge := maxf(roundf(_tile * 0.2), 1.0)
	for way: Vector2i in ways:
		var along := Vector2(way)
		var across := along.orthogonal().abs()
		_things.draw_rect(Rect2(middle + along * floorf(_tile * 0.25) - across * (gauge + 1.0), across * (gauge * 2.0 + 2.0) + Vector2.ONE), SLEEPER)
	if not has_rails:
		return
	for way: Vector2i in ways:
		var along := Vector2(way)
		var across := along.orthogonal().abs()
		for side in [-gauge, gauge]:
			var from: Vector2 = middle + across * side - along * gauge * (0.0 if -way in ways else 1.0)
			var to: Vector2 = middle + across * side + along * (out - 1.0 if way.x + way.y > 0 else floorf(_tile / 2.0))
			_things.draw_rect(Rect2(from.min(to), (from - to).abs() + Vector2.ONE), RAIL)


func _draw_grid(rect: Rect2) -> void:
	var from := (rect.position * _tile).round()
	var big := (rect.size * _tile).round()
	_things.draw_rect(Rect2(from, big), PIT)
	for x in range(0, int(big.x), 2):
		_things.draw_rect(Rect2(from + Vector2(x, 0.0), Vector2(1.0, big.y)), RAIL)


func _draw_lantern(at: Vector2, is_lit: bool) -> void:
	var dot := (at * _tile).floor()
	if _tile >= SHAPES_FROM:
		_things.draw_rect(Rect2(dot - Vector2(1.0, 2.0), Vector2(3.0, 5.0)), BigMap.INK)
		_things.draw_rect(Rect2(dot - Vector2(2.0, 1.0), Vector2(5.0, 3.0)), BigMap.INK)
	if is_lit and _tile >= 3.0:
		for off in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			_things.draw_rect(Rect2(dot + off, Vector2.ONE), LAMP)
	_things.draw_rect(Rect2(dot, Vector2.ONE), FLAME if is_lit else UNLIT)
