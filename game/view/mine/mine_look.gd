class_name MineLook
extends Node3D

# The mine, drawn from Mine's shape in its own cells: the yard, the mouth, the tunnels, the rock round them and the hill over them. And
# how dark it is where I am: underground, one number that every shader reads (see underground.gdshaderinc).
#
# All of it is made once, the first time it's shown. As the camera turns only cuts is made again, a dot for each cell saying how high the
# rock there is, so that what's between me and the camera is cut low. From the yard the hill hides the tunnels, and it opens as I step in.

# How long it takes to go dark as I step past the mouth, and light again on the way out.
const DARKENS_IN := 0.6
# How high the tunnels' walls are, and what's left of one that would hide the floor.
const HIGH := 2.0
const LOW := 0.3
# How far along the line from the mouse each look for rock is.
const LINE_STEP := 0.05
# How far behind a wall this high the floor's hidden, from as low as the camera looks.
const HIDES := 3.5
# Where in each cell of floor that's looked from, and how far apart along the way.
const FLOOR_SPOTS: Array[Vector2] = [Vector2(0.05, 0.05), Vector2(0.95, 0.05), Vector2(0.05, 0.95), Vector2(0.95, 0.95), Vector2(0.5, 0.5)]
const CUT_STEP := 0.25
# The hill: how high it is at the mouth, how much higher each step back is, how many tiles a step takes, and how many there are.
const HILL := 2.7
const HILL_STEP := 0.45
const HILL_STEPS_EVERY := 3.0
const HILL_STEPS := 3
# From the yard, how much higher the hill can be for each tile further it is on the camera's side of it, without hiding any of it.
const HILL_CLEARS := 0.5
const HILL_CLEARS_TO := 8.0
# Round the rest of the yard it's only a low bank, with bush behind it.
const BANK := 0.3
const AROUND := 30.0
# Any higher than the hill ever is. The shader cuts everything down from here.
const UNCUT := 10.0
# The stones in a wall, in rows: how high each row starts. The hill's face in the yard has them all, and a tunnel's wall all but the last.
const ROWS: Array[float] = [0.0, 0.62, 1.32, 2.0, 2.7]
# How far a stone sticks out or sits back. No more than 0.2, or the light would be looked for in the wrong cell.
const JUTS := Vector2(-0.1, 0.17)
const STONE_DEEP := 0.3
# The rock by the mouth, and as far in as it goes.
const ROCK: Array[Color] = [Color("a3856f"), Color("927664"), Color("b4967d")]
const DEEP: Array[Color] = [Color("827483"), Color("736676"), Color("938489")]
const DEEP_AT := 14.0
const TIMBER := Color("8a6240")
const TIMBER_DARK := Color("6b4a33")
const TIMBER_ENDS := Color("a87c54")
const SLEEPER := Color("6e503c")
const RAIL := Color("96604a")
const RAIL_WORN := Color("7a4a3a")
const POST := Color("a87c54")
# How far each rail is from the middle of the line.
const GAUGE := 0.25
const BOARD := Color("e8dcc0")
const PIT := Color("3a2e2c")
const GRID_BARS := 7
const LAMP := Color(3.4, 2.2, 1.0)
const LAMP_REACH := 4.8
const LAMP_HIGH := 1.7
const BULB := Color("ffd98a")
const HALO := Color("ff9a40") * 0.4
const HALO_WIDE := 1.6
# What grows on the hill and round the yard: how likely each is in a cell, and how far from the floor trees stay.
const GROWS := {"gum": 0.05, "wattle": 0.03, "bush": 0.07, "grass": 0.2, "weeds": 0.08}
const TREES_CLEAR := 5

# How dark it is where I am, from 0 in daylight to 1 in the tunnels.
var underground := 0.0

var _paints: Array[ShaderMaterial] = []
var _growing := Node3D.new()
# [MultiMesh, [cell, transform] for each of them, what]
var _plants := []
# The mouth's timbers, which go thin if they hide someone, and the trees: [mesh, transform, where on the ground].
var _covers := []
var _lamp_glow: MeshInstance3D
var _is_made := false
var _drawn_at := -1
# {turn: Image of cuts}
var _cuts := {}
var _cuts_picture: ImageTexture


func _init() -> void:
	visible = false


# I've come to the mine.
func arrive() -> void:
	visible = true
	if not _is_made:
		_is_made = true
		_make()
	_go_dark(0.0)
	_show_cuts()


# Away from it, or out of the game, nothing's dark at once.
func leave() -> void:
	visible = false
	_go_dark(0.0)


# Once a frame while I'm in the mine. me is where I am in it.
func step(seconds: float, me: Vector2) -> void:
	_go_dark(move_toward(underground, 1.0 if Mine.is_underground(me) else 0.0, seconds / DARKENS_IN))
	_show_cuts()


# How soaked the yard and the hill are after rain, from 0 to 1.
func soak(amount: float) -> void:
	for paint in _paints:
		paint.set_shader_parameter("soaked", amount)


# The lights that are always lit in it, as LampList wants them: the mouth's.
func lights() -> Array:
	if not visible:
		return []
	return [{"at": Vector3(Mine.MOUTH_LAMP.x, LAMP_HIGH, Mine.MOUTH_LAMP.y), "reach": LAMP_REACH, "color": LAMP}]


# Past where the last lamp's light gets to, where the music goes dark: the mouth's, until lanterns can be hung.
static func is_past_lamps(spot: Vector2) -> bool:
	return spot.distance_to(Mine.MOUTH_LAMP) > LAMP_REACH


# [mesh, transform] for each thing that could cover someone standing there, as Hiding wants them. The rock's cut low instead, and once
# I'm in the dark the trees aren't there.
func before(spot: Vector2) -> Array:
	var out := []
	if visible:
		for one: Array in _covers:
			if (one[3] or _growing.visible) and one[2].any(func(at: Vector2) -> bool: return Hiding.could_cover(at, spot)):
				out.append([one[0], one[1]])
	return out


func _go_dark(to: float) -> void:
	if to == underground and _is_made:
		return
	underground = to
	RenderingServer.global_shader_parameter_set("underground", to)
	# The trees go halfway, once it's too dark to see them do it.
	_growing.visible = to < 0.5


func _make() -> void:
	RenderingServer.global_shader_parameter_set("mine_rock", ImageTexture.create_from_image(rock_map()))
	_cuts_picture = ImageTexture.create_from_image(Image.create_empty(Mine.SIZE.x, Mine.SIZE.y, false, Image.FORMAT_RGF))
	var grain := Land._noise(Land.GRAIN_DOTS, 0.35)
	var patches := Land._noise(Land.GRAIN_DOTS, 0.02)
	for part in 3:
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://view/mine/mine_ground.gdshader")
		paint.set_shader_parameter("part", part)
		paint.set_shader_parameter("grain", grain)
		paint.set_shader_parameter("patches", patches)
		paint.set_shader_parameter("cuts", _cuts_picture)
		paint.set_shader_parameter("mouth", Mine.MOUTH_Y)
		paint.set_shader_parameter("track", Vector2(Mine.TRACK.position.y, Mine.RANK.y))
		_paints.append(paint)
	for shape: Shape in [_ground(), _rock(), _lid()]:
		var node := MeshInstance3D.new()
		node.mesh = shape.mesh(_paints[get_child_count()])
		add_child(node)
	get_child(0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_yard_things())
	var timbers := _timbers()
	add_child(timbers)
	var along: Array[Vector2] = []
	for x in range(int(Mine.MOUTH_FROM), int(Mine.MOUTH_TO) + 1):
		along.append(Vector2(x, Mine.MOUTH_Y))
	_covers.append([timbers.mesh, timbers.transform, along, true])
	_hang_lamp()
	_plant()
	add_child(_growing)


# One dot a cell, white where it's rock, for the shaders. See underground.gdshaderinc.
static func rock_map() -> Image:
	var out := Image.create_empty(Mine.SIZE.x, Mine.SIZE.y, false, Image.FORMAT_R8)
	for cell in Plot.cells(Rect2i(Vector2i.ZERO, Mine.SIZE)):
		if Mine.is_rock(cell):
			out.set_pixelv(cell, Color.WHITE)
	return out


# How high the hill is over a cell: in steps back from its face, and only a low bank round the yard's other sides.
static func hill_at(cell: Vector2i) -> float:
	if cell.y >= Mine.MOUTH_Y:
		return BANK
	var back := Mine.MOUTH_Y - 1.0 - cell.y + sin(cell.x * 0.7) * 1.6 + sin(cell.x * 0.23 + 2.0) * 1.8
	return HILL + HILL_STEP * clampf(floorf(back / HILL_STEPS_EVERY), 0.0, HILL_STEPS)


# How high the rock in each cell is from this turn: as the hill, seen from the yard, in red, and as walls, seen from inside, in green.
static func cuts_at(turn: int) -> Image:
	var hills := {}
	var walls := {}
	var all := Rect2i(Vector2i.ZERO, Mine.SIZE)
	for cell in Plot.cells(all):
		hills[cell] = hill_at(cell)
		walls[cell] = HIGH if cell.y < Mine.MOUTH_Y else minf(hills[cell], HIGH)
	# From all over the floor towards the camera: whatever rock's in the way.
	var to_camera := -Iso.up(turn)
	for cell in Plot.cells(all):
		# There's nothing but a low bank between the track and any camera.
		if not Mine.is_floor(cell) or Mine.TRACK.has_point(cell):
			continue
		var is_yard := cell.y >= Mine.MOUTH_Y
		for off: Vector2 in FLOOR_SPOTS:
			var far := 0.0
			while far < (HILL_CLEARS_TO if is_yard else HIDES):
				far += CUT_STEP
				var over := Vector2i((Vector2(cell) + off + to_camera * far).floor())
				if not walls.has(over):
					break
				if far <= HIDES:
					walls[over] = minf(walls[over], LOW)
				if is_yard and over.y < Mine.MOUTH_Y:
					hills[over] = minf(hills[over], LOW + maxf(far - 1.0, 0.0) * HILL_CLEARS)
	var out := Image.create_empty(Mine.SIZE.x, Mine.SIZE.y, false, Image.FORMAT_RGF)
	for cell: Vector2i in hills:
		out.set_pixelv(cell, Color(hills[cell], walls[cell], 0.0))
	return out


func _show_cuts() -> void:
	if _drawn_at == Iso.turn:
		return
	_drawn_at = Iso.turn
	if not _cuts.has(Iso.turn):
		_cuts[Iso.turn] = cuts_at(Iso.turn)
	var cuts: Image = _cuts[Iso.turn]
	_cuts_picture.update(cuts)
	for one: Array in _plants:
		for i in one[1].size():
			one[0].set_instance_transform(i, _standing(one[1][i], cuts))


# What's under the mouse, as a spot on the floor: the rock it's on, if that's in the way, or else the ground behind. Without this,
# pointing at the middle of a slab would mean somewhere far behind its wall. line is as PixelScreen.line_through gives it.
static func spot_on(line: Array, cuts: Image) -> Vector2:
	var from: Vector3 = line[0]
	var towards: Vector3 = line[1]
	var at := from + towards * ((HIGH - from.y) / towards.y)
	var step := towards * (LINE_STEP / towards.length())
	while at.y > 0.0:
		var cell := Vector2i(floori(at.x), floori(at.z))
		if Rect2i(0, 0, Mine.SIZE.x, int(Mine.MOUTH_Y)).has_point(cell) and not Mine.is_floor(cell) and at.y <= cuts.get_pixelv(cell).g:
			return Vector2(at.x, at.z)
		at += step
	at -= towards * (at.y / towards.y)
	return Vector2(at.x, at.z)


# That, as the rock's cut now.
func under(line: Array) -> Vector2:
	if not _cuts.has(Iso.turn):
		_cuts[Iso.turn] = cuts_at(Iso.turn)
	return spot_on(line, _cuts[Iso.turn])


func _standing(plant: Array, cuts: Image) -> Transform3D:
	var stands: Transform3D = plant[1]
	var cell: Vector2i = plant[0]
	stands.origin.y = cuts.get_pixelv(cell).r if Rect2i(Vector2i.ZERO, Mine.SIZE).has_point(cell) else hill_at(cell)
	return stands


# Shapes for mine_ground.gdshader, which wants more of each corner than Blocks gives: the way its wall faces, and its cell.
class Shape:
	var _points := PackedVector3Array()
	var _normals := PackedVector3Array()
	var _colors := PackedColorArray()
	var _walls := PackedVector2Array()
	var _cells := PackedVector2Array()

	# Corners in order round the edge. Godot draws the side they go clockwise from.
	func face(corners: Array[Vector3], normal: Vector3, color := Color.WHITE, wall := Vector2.ZERO, cell := Vector2.ZERO) -> void:
		var is_backwards := (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(normal) > 0.0
		for i: int in ([0, 2, 1, 0, 3, 2] if is_backwards else [0, 1, 2, 0, 2, 3]):
			_points.append(corners[i])
			_normals.append(normal)
			_colors.append(color)
			_walls.append(wall)
			_cells.append(cell)

	# A flat piece this high up.
	func top(rect: Rect2, high: float, color := Color.WHITE, cell := Vector2.ZERO) -> void:
		face([Vector3(rect.position.x, high, rect.position.y), Vector3(rect.end.x, high, rect.position.y),
			Vector3(rect.end.x, high, rect.end.y), Vector3(rect.position.x, high, rect.end.y)], Vector3.UP, color, Vector2.ZERO, cell)

	# An upright piece from one spot on the ground to another.
	func side(from: Vector2, to: Vector2, low: float, high: float, out: Vector2, color := Color.WHITE, wall := Vector2.ZERO, cell := Vector2.ZERO) -> void:
		face([Vector3(from.x, low, from.y), Vector3(to.x, low, to.y), Vector3(to.x, high, to.y), Vector3(from.x, high, from.y)],
			Vector3(out.x, 0.0, out.y), color, wall, cell)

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


# Only where there's floor. Under the rock there's nothing.
func _ground() -> Shape:
	var out := Shape.new()
	for rect: Rect2i in [Mine.YARD] + Mine.DRIFTS + Mine.CHAMBERS:
		# A little under the walls, whose stones may sit back from the edge of it.
		out.top(Rect2(rect).grow(0.2), 0.0 if rect == Mine.YARD else -0.004)
	out.top(Rect2(Mine.TRACK).grow_individual(AROUND, 0.2, AROUND, 0.2), -0.004)
	return out


# Every cell of rock: its top, its sides, and rough stones wherever it faces the floor.
func _rock() -> Shape:
	var out := Shape.new()
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(Mine.IN_MINE)
	for cell in Plot.cells(Rect2i(Vector2i.ZERO, Mine.SIZE)):
		if Mine.is_floor(cell):
			continue
		var at := Vector2(cell)
		var middle := at + Vector2.ONE * 0.5
		var near := middle.distance_to(Vector2(Mine.MOUTH_LAMP)) / DEEP_AT
		var stone: Color = ROCK[posmod(cell.x * 7 + cell.y * 3, 3)].lerp(DEEP[posmod(cell.x * 7 + cell.y * 3, 3)], clampf(near, 0.0, 1.0) if cell.y < Mine.MOUTH_Y else 0.0)
		stone.a = 0.0
		out.top(Rect2(at, Vector2.ONE), UNCUT, stone, at)
		for way: Vector2i in Plot.SIDES:
			var outwards := Vector2(way)
			var along := Vector2(-outwards.y, outwards.x)
			if Mine.is_floor(cell + way):
				_stones(out, luck, at, middle + outwards * 0.5, outwards, along, cell.y < Mine.MOUTH_Y and cell.y + way.y >= Mine.MOUTH_Y, near if cell.y < Mine.MOUTH_Y else 0.0)
				# What shows between them.
				var back := middle + outwards * (0.5 + JUTS.x - 0.02)
				out.side(back - along * 0.5, back + along * 0.5, 0.0, UNCUT, outwards, Color(stone.darkened(0.45), 1.0), outwards, at)
			elif cell.y < Mine.MOUTH_Y and cell.y + way.y >= Mine.MOUTH_Y:
				# The hill's face goes on past the yard, behind the bank.
				_stones(out, luck, at, middle + outwards * 0.5, outwards, along, true, near)
				var behind := middle + outwards * (0.5 + JUTS.x - 0.02)
				out.side(behind - along * 0.5, behind + along * 0.5, 0.0, UNCUT, outwards, Color(stone.darkened(0.45), 1.0), outwards, at)
			elif hill_at(cell + way) != hill_at(cell) or _is_near_floor(cell):
				var edge := middle + outwards * 0.5
				out.side(edge - along * 0.5, edge + along * 0.5, 0.0, UNCUT, outwards, stone, Vector2.ZERO, at)
	# On past the edge of it, as far as anyone can see.
	var size := Vector2(Mine.SIZE)
	var hill := HILL + HILL_STEP * HILL_STEPS
	for one: Array in [[Rect2(-AROUND, -AROUND, size.x + AROUND * 2.0, AROUND), hill], [Rect2(-AROUND, 0.0, AROUND, Mine.MOUTH_Y), hill], [Rect2(size.x, 0.0, AROUND, Mine.MOUTH_Y), hill],
			[Rect2(-AROUND, Mine.MOUTH_Y, AROUND, Mine.TRACK.position.y - Mine.MOUTH_Y), BANK], [Rect2(size.x, Mine.MOUTH_Y, AROUND, Mine.TRACK.position.y - Mine.MOUTH_Y), BANK],
			[Rect2(-AROUND, Mine.TRACK.end.y, AROUND, size.y - Mine.TRACK.end.y), BANK], [Rect2(size.x, Mine.TRACK.end.y, AROUND, size.y - Mine.TRACK.end.y), BANK], [Rect2(-AROUND, size.y, size.x + AROUND * 2.0, AROUND), BANK]]:
		out.top(one[0], UNCUT, Color(DEEP[0], 0.0), Vector2(-1.0, -one[1]))
		var rect: Rect2 = one[0]
		if one[1] == hill or rect.end.y == Mine.TRACK.position.y:
			out.side(Vector2(rect.position.x, rect.end.y), rect.end, 0.0, UNCUT, Vector2.DOWN, Color(DEEP[0], 0.0), Vector2.ZERO, Vector2(-1.0, -one[1]))
		if rect.position.y == Mine.TRACK.end.y:
			out.side(rect.position, Vector2(rect.end.x, rect.position.y), 0.0, UNCUT, Vector2.UP, Color(DEEP[0], 0.0), Vector2.ZERO, Vector2(-1.0, -one[1]))
	for i in int(AROUND) * 2:
		var x := -0.5 - i if i < AROUND else size.x + i - AROUND + 0.5
		_stones(out, luck, Vector2(-1.0, -hill), Vector2(x, Mine.MOUTH_Y), Vector2.DOWN, Vector2.LEFT, true, 1.0)
	return out


static func _is_near_floor(cell: Vector2i) -> bool:
	for off in Plot.cells(Rect2i(-3, -3, 7, 7)):
		if Mine.is_floor(cell + off):
			return true
	return false


# Rough stones along one side of a cell, two to a row, each its own colour and sticking out as far as it likes.
func _stones(out: Shape, luck: RandomNumberGenerator, cell: Vector2, middle: Vector2, outwards: Vector2, along: Vector2, is_hill: bool, near: float) -> void:
	for row in ROWS.size() - (1 if is_hill else 2):
		var split := luck.randf_range(-0.2, 0.2)
		for ends: Vector2 in [Vector2(-0.5, split), Vector2(split, 0.5)]:
			var jut := luck.randf_range(JUTS.x, JUTS.y) * (0.6 if row == 0 else 1.0)
			var which := luck.randi() % 3
			# Each row's cut a hair lower than the one below it: see mine_ground.gdshader.
			var color := Color(ROCK[which].lerp(DEEP[which], clampf(near, 0.0, 1.0)).darkened(luck.randf_range(0.0, 0.14)), (row + 1) * 0.2)
			var from := middle + along * ends.x + outwards * jut
			var to := middle + along * ends.y + outwards * jut
			var back := outwards * STONE_DEEP
			var low := ROWS[row]
			var high := ROWS[row + 1] - (luck.randf_range(0.0, 0.08) if row > 0 else 0.0)
			out.side(from, to, low, high, outwards, color, outwards, cell)
			out.side(from - back, from, low, high, -along, color, outwards, cell)
			out.side(to, to - back, low, high, along, color, outwards, cell)
			out.face([Vector3(from.x, high, from.y), Vector3(to.x, high, to.y), Vector3(to.x - back.x, high, to.y - back.y), Vector3(from.x - back.x, high, from.y - back.y)],
				Vector3.UP, color.lightened(0.1), outwards, cell)


# The hill over the tunnels, which opens as I step in, and its edge over the mouth.
func _lid() -> Shape:
	var out := Shape.new()
	for rect: Rect2i in Mine.DRIFTS + Mine.CHAMBERS:
		for cell in Plot.cells(rect):
			out.top(Rect2(Vector2(cell), Vector2.ONE), UNCUT, Color(Color.WHITE, 0.0), Vector2(cell))
			for way: Vector2i in Plot.SIDES:
				if hill_at(cell + way) < hill_at(cell) or cell.y + way.y >= Mine.MOUTH_Y:
					var edge := Vector2(cell) + Vector2.ONE * 0.5 + Vector2(way) * 0.5
					var along := Vector2(-way.y, way.x) * 0.5
					out.side(edge - along, edge + along, HIGH + 0.05, UNCUT, Vector2(way), Color(Color.WHITE, 0.0), Vector2.ZERO, Vector2(cell))
	return out


# The rails, the sign where the cab stops, and the cattle grids across the track.
func _yard_things() -> MeshInstance3D:
	var blocks := Blocks.new()
	for cell in Mine.RAILS:
		_rails(blocks, cell)
	blocks.box(Vector3(Mine.SIGNPOST.x, 0.9, Mine.SIGNPOST.y), Vector3(Mine.POST.x, 1.8, Mine.POST.y), POST)
	blocks.box(Vector3(Mine.SIGNPOST.x, 1.5, Mine.SIGNPOST.y + 0.1), Vector3(2.0, 0.76, 0.06), BOARD)
	for grid in Mine.GRIDS:
		_grid(blocks, Rect2(grid))
	var out := blocks.node()
	var words := Blocks.new()
	var rows := PixelFont.rows_of(CabLook.TAXI_WORDS)
	var dot := Vector2.ONE * (1.7 / (rows[0] as String).length())
	TownThingsLook._words(words, rows, CabLook.ROOF_WORDS, Vector3(0.0, rows.size() * dot.y / 2.0, 0.0), dot)
	var on_board := words.node()
	on_board.position = Vector3(Mine.SIGNPOST.x, 1.5, Mine.SIGNPOST.y + 0.135)
	# It's read from the track.
	on_board.rotation.y = PI
	out.add_child(on_board)
	return out


# Bars over a pit, which stock won't cross, with a post at each corner and a white rail between them at either end.
func _grid(blocks: Blocks, rect: Rect2) -> void:
	var middle := rect.get_center()
	blocks.box(Vector3(middle.x, 0.0, middle.y), Vector3(rect.size.x, 0.02, rect.size.y), PIT)
	for i in GRID_BARS:
		blocks.box(Vector3(rect.position.x + (i + 0.5) * rect.size.x / GRID_BARS, 0.03, middle.y), Vector3(0.13, 0.05, rect.size.y), RAIL if i % 3 else RAIL_WORN)
	for y in [rect.position.y - 0.1, rect.end.y + 0.1]:
		for x in [rect.position.x + 0.1, rect.end.x - 0.1]:
			blocks.box(Vector3(x, 0.4, y), Vector3(0.14, 0.8, 0.14), POST)
		blocks.box(Vector3(middle.x, 0.66, y), Vector3(rect.size.x, 0.12, 0.07), BOARD)


# One cell of the line: out each side it goes on from, and across the middle, whether that's straight on, round a corner or a split.
func _rails(blocks: Blocks, cell: Vector2i) -> void:
	var middle := Vector3(cell.x + 0.5, 0.0, cell.y + 0.5)
	var ways := Plot.SIDES.filter(func(way: Vector2i) -> bool: return cell + way in Mine.RAILS or cell.y + way.y == int(Mine.MOUTH_Y))
	for way: Vector2i in ways:
		var turn := Basis(Vector3.UP, -Vector2(way).angle())
		var is_through := ways.has(-way)
		blocks.box(middle + turn * Vector3(0.27, 0.015, 0.0), Vector3(0.16, 0.05, 0.86), SLEEPER.darkened(0.12 * ((cell.x + cell.y + way.x) % 3)), turn)
		for side: float in [-GAUGE, GAUGE]:
			# Round a corner the outer rail goes right round, and the inner one stops where the other starts.
			var bends := ways.size() == 2 and not is_through and ways.any(func(other: Vector2i) -> bool: return other != way and (turn * Vector3(0.0, 0.0, side)).dot(Vector3(other.x, 0.0, other.y)) < 0.0)
			var from := -GAUGE if bends else 0.0 if is_through or ways.size() == 1 else GAUGE
			blocks.box(middle + turn * Vector3((from + 0.5) / 2.0, 0.06, side), Vector3(0.5 - from, 0.07, 0.075), RAIL if (cell.x * 3 + cell.y) % 4 else RAIL_WORN, turn)


# Round the mouth: a post either side on a stone foot, a heavy beam across, and slabs of timber holding the hill back over it.
func _timbers() -> MeshInstance3D:
	var blocks := Blocks.new()
	var y := Mine.MOUTH_Y + 0.12
	for x in [Mine.MOUTH_FROM, Mine.MOUTH_TO]:
		blocks.box(Vector3(x, HIGH / 2.0, y), Vector3(0.3, HIGH, 0.3), TIMBER)
		blocks.box(Vector3(x, 0.1, y), Vector3(0.42, 0.2, 0.42), ROCK[2])
	var wide := Mine.MOUTH_TO - Mine.MOUTH_FROM
	var middle := (Mine.MOUTH_FROM + Mine.MOUTH_TO) / 2.0
	blocks.box(Vector3(middle, HIGH + 0.13, y), Vector3(wide + 0.9, 0.28, 0.34), TIMBER)
	for side in [-1.0, 1.0]:
		blocks.box(Vector3(middle + side * (wide / 2.0 + 0.46), HIGH + 0.13, y), Vector3(0.03, 0.2, 0.26), TIMBER_ENDS)
		blocks.box(Vector3(middle + side * (wide / 2.0 - 0.3), HIGH - 0.24, y), Vector3(0.75, 0.13, 0.16), TIMBER_DARK, Basis(Vector3.BACK, -side * PI / 4.0))
	for i in 2:
		blocks.box(Vector3(middle, HIGH + 0.38 + i * 0.22, y - 0.08), Vector3(wide + 0.5 - i * 0.3, 0.2, 0.14), TIMBER_DARK if i else TIMBER)
	return blocks.node()


# The mouth's lamp: a bulb that's always lit, on a bracket off the beam.
func _hang_lamp() -> void:
	var at := Vector3(Mine.MOUTH_LAMP.x, LAMP_HIGH, Mine.MOUTH_LAMP.y)
	var blocks := Blocks.new()
	blocks.box(at + Vector3(0.0, 0.24, 0.0), Vector3(0.05, 0.2, 0.05), Color("3c4756"))
	blocks.box(at + Vector3(0.0, 0.14, 0.0), Vector3(0.24, 0.05, 0.24), Color("3c4756"))
	add_child(blocks.node())
	var bulb := Blocks.new()
	bulb.box(at, Vector3(0.15, 0.2, 0.15), BULB)
	var lit := StandardMaterial3D.new()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lit.vertex_color_use_as_albedo = true
	lit.vertex_color_is_srgb = true
	add_child(bulb.node(lit))
	_lamp_glow = Sparks.glow(HALO, HALO_WIDE)
	_lamp_glow.position = at
	add_child(_lamp_glow)


# Bush on the hill and round the yard, the same every time. It stands on the hill, so it's moved as that's cut.
func _plant() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(Mine.IN_MINE) + 1
	var alike := {}
	for cell in Plot.cells(Rect2i(Vector2i.ZERO, Mine.SIZE).grow(10)):
		var roll := luck.randf()
		# The track goes on past the edge.
		if Mine.is_floor(cell) or cell.y >= Mine.TRACK.position.y and cell.y < Mine.TRACK.end.y:
			continue
		for what: String in GROWS:
			roll -= GROWS[what]
			if roll < 0.0:
				if not WildLook.THINS.has(what) or _is_clear_of_floor(cell):
					var stands := WildLook.standing(cell, what)
					alike.get_or_add([what, stands.variant], []).append([cell, stands.transform])
				break
	for key: Array in alike:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = WildLook.mesh(key[0], key[1])
		many.instance_count = alike[key].size()
		_plants.append([many, alike[key]])
		if WildLook.THINS.has(key[0]):
			for plant: Array in alike[key]:
				var stands: Transform3D = plant[1]
				_covers.append([many.mesh, stands, [Vector2(stands.origin.x, stands.origin.z)], false])
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		if key[0] in WildLook.FINE:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_growing.add_child(node)


static func _is_clear_of_floor(cell: Vector2i) -> bool:
	if cell.y >= Mine.TRACK.position.y - TREES_CLEAR and cell.y < Mine.TRACK.end.y + TREES_CLEAR:
		return false
	return Plot.cells(Rect2i(cell - Vector2i.ONE * TREES_CLEAR, Vector2i.ONE * (TREES_CLEAR * 2 + 1))).all(Mine.is_rock)
