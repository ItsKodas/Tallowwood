class_name MineLook
extends Node3D

# The mine, drawn from Mine's shape in its own cells: the yard, the mouth and what grows on the hill here, the hill people dig out as
# HillLook has it, the lanterns in it as LanternLook does, what's left in the old shafts as OldLook does, and the lumps of ore as DepositLook does. And how dark it is where I am: underground, one number that every shader
# reads (see underground.gdshaderinc).
#
# All of it but the hill is made once, the first time it's shown. As the camera turns and I walk about only cuts change, a dot for each
# cell saying how high the rock there is, so that what's between me and the camera is cut low. From the yard the hill hides the tunnels,
# and it opens as I step in.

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
const HIGHEST := HILL + HILL_STEP * HILL_STEPS
# From this many tiles back it's never any lower than that.
const STEPS_WITHIN := 14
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

var hill := HillLook.new()
var lanterns := LanternLook.new(hill)
var old := OldLook.new(hill)
var deposits := DepositLook.new(hill)
var fallen := FallenLook.new()
var xray := XrayLook.new()
var coal := CoalLook.new()
var landings := LandingLook.new(hill)
# What's in the yard, from when it's first shown.
var yard: YardLook
var _paints: Array[ShaderMaterial] = []
var _growing := Node3D.new()
# [MultiMesh, [cell, transform] for each of them, what]
var _plants := []
# The mouth's timbers, which go thin if they hide someone, and the trees: [mesh, transform, where on the ground].
var _covers := []
var _lamp_glow: MeshInstance3D
# The bulb lit, and dead.
var _bulbs: Array[MeshInstance3D] = []
var _is_made := false
# Whether what grows here stands as the hill's cut now.
var _is_planted := false


func _init() -> void:
	visible = false
	add_child(hill)
	add_child(lanterns)
	add_child(old)
	add_child(deposits)
	add_child(fallen)
	add_child(xray)
	add_child(coal)
	add_child(landings)


# I've come to the mine. us is where we all are in it, me first.
func arrive(us: Array) -> void:
	visible = true
	if not _is_made:
		_is_made = true
		_make()
	# Every hill's colours change its own way.
	var luck := RandomNumberGenerator.new()
	luck.seed = Session.state.get("mine", {}).get("number", 0)
	for paint in _paints:
		paint.set_shader_parameter("drifts", Vector2(luck.randf(), luck.randf()))
	hill.arrive(us)
	_is_planted = false
	# Off the ore cart it's dark from the first, or there'd be the grass on top of the hill as the fade lifts.
	_go_dark(1.0 if not us.is_empty() and Mine.is_underground(us[0]) else 0.0)
	_move_plants()
	lanterns.arrive()
	fallen.catch_up()
	yard.catch_up()
	coal.catch_up()
	landings.arrive()
	_show_lamp()


# Away from it, or out of the game, nothing's dark at once.
func leave() -> void:
	visible = false
	_go_dark(0.0)


# Once a frame while I'm in the mine. us is where we all are in it, me first.
func step(seconds: float, us: Array) -> void:
	_go_dark(move_toward(underground, 1.0 if Mine.is_underground(us[0]) else 0.0, seconds / DARKENS_IN))
	hill.step(seconds, us)
	old.step(seconds, us[0])
	xray.step(us[0])
	coal.step(seconds)
	if hill.has_turned:
		_is_planted = false
		lanterns.arrive()
	elif hill.has_shifted:
		lanterns.catch_up()
		landings.catch_up()
	if not hill.moved.is_empty():
		lanterns.look_in_front()
	_move_plants()
	# Whoever's gone or come may have left a pickaxe on the hook, or have theirs back.
	yard.catch_up()


# Where I am and which way I face, and whether my light's on: flecks of ore twinkle in it, and in nobody else's.
func shine(spot: Vector2, facing: float, is_on: bool) -> void:
	var way := Vector2.from_angle(facing) if is_on else Vector2.ZERO
	_paints[1].set_shader_parameter("my_light", Vector4(spot.x, spot.y, way.x, way.y))


# Something in state.mine changed (see MineState.apply), wherever I am.
func heard(change: Dictionary) -> void:
	hill.heard(change)
	deposits.heard(change)
	old.heard(change)
	if visible:
		fallen.heard(change)
		if change.field == "lamp":
			_show_lamp()
		elif change.field == "coal":
			coal.catch_up()
		landings.heard(change)
	if visible and change.field == "hill" and hill.sees(change):
		lanterns.look_in_front()
	if visible and change.field == "lanterns":
		lanterns.heard(change)


# How soaked the yard and the hill are after rain, from 0 to 1.
func soak(amount: float) -> void:
	for paint in _paints:
		paint.set_shader_parameter("soaked", amount)


# The lights that are lit in it, as LampList wants them: the mouth's, and every lantern once I'm in where they show.
func lights() -> Array:
	if not visible:
		return []
	var out := [{"at": Vector3(Mine.MOUTH_LAMP.x, LAMP_HIGH, Mine.MOUTH_LAMP.y), "reach": LAMP_REACH, "color": LAMP}] if is_lamp_lit() else []
	return out + lanterns.lights() + landings.lights() if underground > 0.0 else out


# Past where any lamp's light gets to, the mouth's, a lantern's or a landing's, where the music goes dark.
static func is_past_lamps(spot: Vector2) -> bool:
	return (not is_lamp_lit() or spot.distance_to(Mine.MOUTH_LAMP) > LAMP_REACH) and not Gloom.is_by_lamp(Session.state, spot)


# [mesh, transform] for each thing that could cover someone standing there, as Hiding wants them. The rock's cut low instead, and once
# I'm in the dark the trees aren't there.
func before(spot: Vector2) -> Array:
	var out := []
	if visible:
		for one: Array in _covers:
			if (one[3] or _growing.visible) and one[2].any(func(at: Vector2) -> bool: return Hiding.could_cover(at, spot)):
				out.append([one[0], one[1]])
		for one: Array in fallen.covers() + yard.covers + landings.covers():
			if Hiding.could_cover(one[2], spot):
				out.append([one[0], one[1]])
	return out


static func is_lamp_lit() -> bool:
	return Session.state.get("mine", {}).get("lamp", false)


func _go_dark(to: float) -> void:
	if to == underground and _is_made:
		return
	underground = to
	RenderingServer.global_shader_parameter_set("underground", to)
	# The trees go halfway, once it's too dark to see them do it.
	_growing.visible = to < 0.5
	hill.show_lid(to < 1.0)
	lanterns.visible = to > 0.0


func _make() -> void:
	var grain := Land._noise(Land.GRAIN_DOTS, 0.35)
	var patches := Land._noise(Land.GRAIN_DOTS, 0.02)
	for part in 3:
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://view/mine/mine_ground.gdshader")
		paint.set_shader_parameter("part", part)
		paint.set_shader_parameter("grain", grain)
		paint.set_shader_parameter("patches", patches)
		paint.set_shader_parameter("mouth", Mine.MOUTH_Y)
		paint.set_shader_parameter("track", Vector2(Mine.TRACK.position.y, Mine.CAB_LANE))
		_paints.append(paint)
	hill.paints = _paints
	for part in 2:
		var node := MeshInstance3D.new()
		node.mesh = (_bank() if part else _ground()).mesh(_paints[part])
		add_child(node)
		if part == 0:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_yard_things())
	yard = YardLook.new()
	add_child(yard)
	var timbers := _timbers()
	add_child(timbers)
	var along: Array[Vector2] = []
	for x in range(int(Mine.MOUTH_FROM), int(Mine.MOUTH_TO) + 1):
		along.append(Vector2(x, Mine.MOUTH_Y))
	_covers.append([timbers.mesh, timbers.transform, along, true])
	_hang_lamp()
	_plant()
	add_child(_growing)


# How high the hill is over a cell: in steps back from its face, and only a low bank round the yard's other sides.
static func hill_at(cell: Vector2i) -> float:
	if cell.y >= Mine.MOUTH_Y:
		return BANK
	var back := Mine.MOUTH_Y - 1.0 - cell.y + sin(cell.x * 0.7) * 1.6 + sin(cell.x * 0.23 + 2.0) * 1.8
	return HILL + HILL_STEP * clampf(floorf(back / HILL_STEPS_EVERY), 0.0, HILL_STEPS)


# The trees that drop leaves, on the hill and round the yard, for BlownLeaves. There are none underground.
func trees_near(middle: Vector2, reach: Vector2) -> Array:
	if underground > 0.0:
		return []
	var out := []
	for one: Array in _plants:
		if one[2] in WildLook.SHEDS:
			for plant: Array in one[1]:
				var stands := _standing(plant)
				out.append([Vector2(stands.origin.x, stands.origin.z), one[2], stands.origin.y])
	return WildLand.only_near(out, middle, reach)


# What grows on the hill, moved up or down as it's cut. From inside there's nothing to see, so it waits till I'm out.
func _move_plants() -> void:
	if _is_planted or not _growing.visible:
		return
	_is_planted = true
	for one: Array in _plants:
		for i in one[1].size():
			one[0].set_instance_transform(i, _standing(one[1][i]))


# What's under the mouse, as a spot on the floor: the wall it's on, or the top of one that's cut low, if that's in the way, or else the
# ground behind. Without this, pointing at the middle of a wall would mean somewhere far behind its wall. The top of whole rock is only
# black, with nothing to say how high it is, so there it's the ground too: level with me on the screen is level with me. line is as
# PixelScreen.line_through gives it. It goes by how high the rock will be once it's done going up or down, and a lump of ore that shows
# is only as high as its boulder.
func under(line: Array) -> Vector2:
	var from: Vector3 = line[0]
	var towards: Vector3 = line[1]
	var at := from + towards * ((HIGH - from.y) / towards.y)
	var step := towards * (LINE_STEP / towards.length())
	var is_first := true
	while at.y > 0.0:
		var cell := Vector2i(floori(at.x), floori(at.z))
		if cell.y < int(Mine.MOUTH_Y) and not Mine.is_floor(cell) and at.y <= _high_at(cell):
			if is_first:
				break
			return Vector2(at.x, at.z)
		is_first = false
		at += step
	at -= towards * (at.y / towards.y)
	return Vector2(at.x, at.z)


func _high_at(cell: Vector2i) -> float:
	if Mine.is_fallen(cell):
		return FallenLook.high_of(cell, Session.state.mine.hits.get(cell, 0))
	var first := Mine.deposit_at(cell)
	return hill.settled_at(cell) if first == Mine.NOWHERE else DepositLook.high_of(Mine.kind(first))


func _standing(plant: Array) -> Transform3D:
	var stands: Transform3D = plant[1]
	stands.origin.y = HillLook.uncut(plant[0]).x
	return stands


# The yard's and the track's. The tunnels' is HillLook's.
func _ground() -> HillLook.Shape:
	var out := HillLook.Shape.new()
	# A little under the banks, whose stones may sit back from the edge of it.
	out.top(Rect2(Mine.YARD).grow(0.2), 0.0)
	out.top(Rect2(Mine.TRACK).grow_individual(AROUND, 0.2, AROUND, 0.2), -0.004)
	return out


# The banks round the yard, a cell at a time: each one's top, its sides, and rough stones wherever it faces the floor. The hill itself is HillLook's.
func _bank() -> HillLook.Shape:
	var out := HillLook.Shape.new()
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(Mine.IN_MINE)
	for cell in Plot.cells(Mine.FRONT):
		if Mine.is_floor(cell):
			continue
		var at := Vector2(cell)
		var middle := at + Vector2.ONE * 0.5
		var stone: Color = ROCK[posmod(cell.x * 7 + cell.y * 3, 3)]
		stone.a = 0.0
		out.top(Rect2(at, Vector2.ONE), UNCUT, stone, at)
		for way: Vector2i in Plot.SIDES:
			var outwards := Vector2(way)
			var along := Vector2(-outwards.y, outwards.x)
			if Mine.is_floor(cell + way):
				HillLook.stones(out, luck, at, middle + outwards * 0.5, outwards, along, false, 0.0)
				# What shows between them.
				var back := middle + outwards * (0.5 + JUTS.x - 0.02)
				out.side(back - along * 0.5, back + along * 0.5, 0.0, UNCUT, outwards, Color(stone.darkened(0.45), 1.0), outwards, at)
			elif _is_near_floor(cell):
				var edge := middle + outwards * 0.5
				out.side(edge - along * 0.5, edge + along * 0.5, 0.0, UNCUT, outwards, stone, Vector2.ZERO, at)
	# On past the edges of it, as far as anyone can see.
	var front := Rect2(Mine.FRONT)
	var track := Rect2(Mine.TRACK)
	for x: float in [-AROUND, front.end.x]:
		flat(out, Rect2(x, front.position.y, AROUND, track.position.y - front.position.y), BANK, true, false)
		flat(out, Rect2(x, track.end.y, AROUND, front.end.y - track.end.y), BANK, false, true)
	flat(out, Rect2(-AROUND, front.end.y, front.size.x + AROUND * 2.0, AROUND), BANK, false, false)
	return out


# A stretch of rock past where there's a dot for each cell, this high from the yard, with a side along the front or the back of it. Its cell says so.
static func flat(out: HillLook.Shape, rect: Rect2, high: float, has_front: bool, has_back: bool) -> void:
	var stone := Color(DEEP[0], 0.0)
	var cell := Vector2(-1.0, -high)
	out.top(rect, UNCUT, stone, cell)
	if has_front:
		out.side(Vector2(rect.position.x, rect.end.y), rect.end, 0.0, UNCUT, Vector2.DOWN, stone, Vector2.ZERO, cell)
	if has_back:
		out.side(rect.position, Vector2(rect.end.x, rect.position.y), 0.0, UNCUT, Vector2.UP, stone, Vector2.ZERO, cell)


static func _is_near_floor(cell: Vector2i) -> bool:
	for off in Plot.cells(Rect2i(-3, -3, 7, 7)):
		if Mine.is_floor(cell + off):
			return true
	return false


# The rails, and the cattle grids across the track.
func _yard_things() -> MeshInstance3D:
	var blocks := Blocks.new()
	for cell in Mine.RAILS:
		_rails(blocks, cell)
	for grid in Mine.GRIDS:
		_grid(blocks, Rect2(grid))
	return blocks.node()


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


# The mouth's lamp: a bulb on a bracket off the beam, dead till somebody lights it.
func _hang_lamp() -> void:
	var at := Vector3(Mine.MOUTH_LAMP.x, LAMP_HIGH, Mine.MOUTH_LAMP.y)
	var blocks := Blocks.new()
	blocks.box(at + Vector3(0.0, 0.24, 0.0), Vector3(0.05, 0.2, 0.05), Color("3c4756"))
	blocks.box(at + Vector3(0.0, 0.14, 0.0), Vector3(0.24, 0.05, 0.24), Color("3c4756"))
	add_child(blocks.node())
	var lit := StandardMaterial3D.new()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lit.vertex_color_use_as_albedo = true
	lit.vertex_color_is_srgb = true
	for color: Color in [BULB, LanternLook.DEAD]:
		var bulb := Blocks.new()
		bulb.box(at, Vector3(0.15, 0.2, 0.15), color)
		_bulbs.append(bulb.node(lit if color == BULB else Blocks.matte()))
		add_child(_bulbs[-1])
	_lamp_glow = Sparks.glow(HALO, HALO_WIDE)
	_lamp_glow.position = at
	add_child(_lamp_glow)


func _show_lamp() -> void:
	_bulbs[0].visible = is_lamp_lit()
	_bulbs[1].visible = not is_lamp_lit()
	_lamp_glow.visible = is_lamp_lit()


# Bush on the hill and round the yard, the same every time. It stands on the hill, so it's moved as that's cut.
func _plant() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(Mine.IN_MINE) + 1
	var alike := {}
	for cell in Plot.cells(Hill.FIRST.merge(Mine.FRONT).grow(10)):
		var roll := luck.randf()
		# The track goes on past the edge. Over a tunnel somebody's dug it grows as it did.
		if _is_always_floor(cell) or cell.y >= Mine.TRACK.position.y and cell.y < Mine.TRACK.end.y:
			continue
		for what: String in GROWS:
			roll -= GROWS[what]
			if roll < 0.0:
				if not WildLook.THINS.has(what) or _is_clear_of_floor(cell):
					var stands := WildLook.drawn(cell, what)
					alike.get_or_add([what, stands.variant], []).append([cell, stands.transform])
				break
	for key: Array in alike:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = WildLook.mesh(key[0], key[1])
		many.instance_count = alike[key].size()
		_plants.append([many, alike[key], key[0]])
		if WildLook.THINS.has(key[0]):
			for plant: Array in alike[key]:
				var stands: Transform3D = plant[1]
				_covers.append([many.mesh, stands, [Vector2(stands.origin.x, stands.origin.z)], false])
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		if key[0] in WildLook.FINE:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_growing.add_child(node)


static func _is_always_floor(cell: Vector2i) -> bool:
	return _always_floor().any(func(rect: Rect2i) -> bool: return rect.has_point(cell))


static func _is_clear_of_floor(cell: Vector2i) -> bool:
	return not _always_floor().any(func(rect: Rect2i) -> bool: return rect.grow(TREES_CLEAR).has_point(cell)) \
		and (cell.y < Mine.TRACK.position.y - TREES_CLEAR or cell.y >= Mine.TRACK.end.y + TREES_CLEAR)


# The yard, and what the hill opens with.
static func _always_floor() -> Array:
	return [Mine.YARD, Mine.TRACK] + Mine.DRIFTS + Mine.CHAMBERS
