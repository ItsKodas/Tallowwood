class_name OldLook
extends Node3D

# What's in the old shafts, pockets and caverns people have broken into, in the mine's own cells (see OldWorks): worn rails with bits missing,
# broken timbers against the walls, and loose stones, water dripping, tree roots, and pale stone. None of it's any higher than a knee out on the floor. There's one shape for each of
# HillLook's pieces with any in it, made and gone along with that. LanternLook has the old lanterns.

const RAIL := Color("a0705a")
const SLEEPER := Color("7a5a44")
const TIMBER := Color("94704e")
const BROKEN := Color("c8a27a")
const STONE: Array[Color] = [Color("a3948f"), Color("8b7d7c"), Color("b8a9a0")]
# How far off the middle of a tile what's against a wall lies.
const BY_WALL := 0.36
# What water lays down over a long time, wet stone, a puddle, and what's caught in it.
const PALE: Array[Color] = [Color("d8c9ae"), Color("c4b295"), Color("e8dcc4")]
const FLOW := Color("c0b4a8")
const WET := Color("4e4a55")
# In The Rust it's all iron: what drips there is red, and roots have gone to stone.
const RED_WET: Array[Color] = [Color("6e3a30"), Color("8a4634")]
const RED_PUDDLE := Color("9c4a35")
const RED_GLEAM := Color("e08a63")
const STONE_ROOT: Array[Color] = [Color("a99a94"), Color("8f8280"), Color("c0b2a6")]
const PUDDLE := Color("5d7c8c")
const GLEAM := Color("a9cbd6")
const ROOT: Array[Color] = [Color("7d5b40"), Color("65482f"), Color("94704e")]
# How often a seep drips, in seconds, how high from, and how far off one's seen or heard.
const DRIPS_EVERY := Vector2(1.6, 4.2)
const DRIPS_FROM := 1.5
const DRIPS_IN := 0.42
const DRIPS_WITHIN := 9.0
# How high a wall has to be for all of what's on it to show. Under that it's shorter by as much, as the wall is.
const WALL_FOR_ALL := 1.6


# {piece: Node3D}
var _pieces := {}
# {tile: seconds to its next drip} for each seep there is to see.
var _seeps := {}
# {tile: [the node of what's up its wall, which tile the wall is]} for each seep and lot of roots.
var _up_walls := {}
var _hill: HillLook


func _init(hill: HillLook) -> void:
	_hill = hill
	hill.put_together.connect(_show)
	hill.went.connect(_drop)


func _drop(piece: Vector2i) -> void:
	if _pieces.has(piece):
		_pieces[piece].queue_free()
		_pieces.erase(piece)
	for cell: Vector2i in _seeps.keys():
		if HillLook.piece_of(cell) == piece:
			_seeps.erase(cell)
	for cell: Vector2i in _up_walls.keys():
		if HillLook.piece_of(cell) == piece:
			_up_walls[cell][0].queue_free()
			_up_walls.erase(cell)


func _show(piece: Vector2i) -> void:
	_drop(piece)
	var blocks := Blocks.new()
	var pale := Blocks.new()
	var old: Dictionary = Session.state.get("mine", {}).get("old", {})
	var luck := RandomNumberGenerator.new()
	var all := Landings.all(Session.state)
	for cell in HillLook.tiles_of(piece):
		# A landing's deck is laid over whatever was there.
		if not old.has(cell) or not all.is_empty() and Landings.over(Session.state, cell) != Mine.NOWHERE:
			continue
		luck.seed = Hill.count_of(cell)
		var out := Plot.SIDES[old[cell].y]
		var middle := Vector3(cell.x + 0.5, 0.0, cell.y + 0.5)
		var turn := Basis(Vector3.UP, -Vector2(out).angle())
		match old[cell].x:
			OldWorks.RAILS, OldWorks.SLEEPERS:
				_line(blocks, luck, middle, turn, old[cell].x == OldWorks.RAILS)
			OldWorks.TIMBER:
				_timber(blocks, luck, middle, turn)
			OldWorks.STONES:
				_stones(blocks, luck, middle)
			OldWorks.SEEP:
				var up := Blocks.new()
				_seep(blocks, up, luck, middle, turn, Mine.layer(cell) == Layers.RUST)
				_put_up(up, cell, cell + out)
				_seeps[cell] = luck.randf_range(0.2, DRIPS_EVERY.y)
			OldWorks.ROOTS:
				var up := Blocks.new()
				_roots(blocks, up, luck, middle, turn, Mine.layer(cell) == Layers.RUST)
				_put_up(up, cell, cell + out)
			OldWorks.FLOWS:
				_flow(pale, luck, middle)
			OldWorks.POINTS:
				_points(blocks, luck, middle, turn)
	if blocks.size() + pale.size() > 0:
		_pieces[piece] = Node3D.new()
		if blocks.size() > 0:
			_pieces[piece].add_child(blocks.node())
		if pale.size() > 0:
			_pieces[piece].add_child(pale.node(_paint()))
		add_child(_pieces[piece])


# A landing's been built over some of it.
func heard(change: Dictionary) -> void:
	if change.field != "landings" or not change.has("key") or change.value == null:
		return
	var again := {}
	for cell in Plot.cells(Landings.rect_of(change.key, change.value)):
		again[HillLook.piece_of(cell)] = true
	for piece: Vector2i in again:
		if _pieces.has(piece):
			_show(piece)


static func _paint() -> ShaderMaterial:
	return Blocks.keep("pale stone", func() -> ShaderMaterial:
		var out := ShaderMaterial.new()
		out.shader = preload("res://view/mine/pale_stone.gdshader")
		out.set_shader_parameter("grain", Blocks.keep("deposit grain", Land._noise.bind(Land.GRAIN_DOTS, 0.35)))
		return out)


func _put_up(up: Blocks, cell: Vector2i, wall: Vector2i) -> void:
	var node := up.node()
	_up_walls[cell] = [node, wall]
	add_child(node)
	_cut(cell)


# As high as its wall's cut. Anything standing over a low one would be a black post against whatever's past it.
func _cut(cell: Vector2i) -> void:
	var high := clampf(_hill.high_at(_up_walls[cell][1]) / WALL_FOR_ALL, 0.05, 1.0)
	if _up_walls[cell][0].scale.y != high:
		_up_walls[cell][0].scale.y = high


# turn has x along the line. A sleeper's slipped here and there, and now and then one rail's gone or lies loose.
static func _line(blocks: Blocks, luck: RandomNumberGenerator, middle: Vector3, turn: Basis, has_rails: bool) -> void:
	for along: float in [-0.25, 0.25]:
		if luck.randf() < 0.85:
			blocks.box(middle + turn * Vector3(along, 0.015, luck.randf_range(-0.05, 0.05)), Vector3(0.15, 0.05, 0.8), SLEEPER.darkened(luck.randf() * 0.25), turn * Basis(Vector3.UP, luck.randf_range(-0.16, 0.16)))
	if not has_rails:
		return
	for side: float in [-MineLook.GAUGE, MineLook.GAUGE]:
		var lot := luck.randf()
		if lot > 0.12:
			var is_loose := lot > 0.85
			blocks.box(middle + turn * Vector3(0.0, 0.06, side), Vector3(1.0, 0.07, 0.075), RAIL.darkened(luck.randf() * 0.2), turn * Basis(Vector3.UP, 0.2 if is_loose else 0.0))


# turn has x into the wall. What's left of a prop still stands against it, and the rest lies along its foot.
static func _timber(blocks: Blocks, luck: RandomNumberGenerator, middle: Vector3, turn: Basis) -> void:
	var high := luck.randf_range(0.5, 0.8)
	blocks.box(middle + turn * Vector3(BY_WALL, high / 2.0, -0.34), Vector3(0.17, high, 0.17), TIMBER, turn)
	blocks.box(middle + turn * Vector3(BY_WALL, high + 0.03, -0.37), Vector3(0.1, 0.1, 0.08), BROKEN, turn)
	var lies := turn * Basis(Vector3.UP, luck.randf_range(-0.12, 0.12))
	blocks.box(middle + turn * Vector3(BY_WALL - 0.08, 0.08, 0.14), Vector3(0.16, 0.16, 0.66), TIMBER.darkened(0.12), lies)
	blocks.box(middle + turn * Vector3(BY_WALL - 0.08, 0.08, 0.49), Vector3(0.1, 0.1, 0.06), BROKEN, lies)


static func _stones(blocks: Blocks, luck: RandomNumberGenerator, middle: Vector3) -> void:
	for i in luck.randi_range(2, 4):
		var wide := luck.randf_range(0.1, 0.24)
		blocks.lump(middle + Vector3(luck.randf_range(-0.38, 0.38), wide * 0.25, luck.randf_range(-0.38, 0.38)), Vector3(wide, wide * 0.7, wide * 0.85), STONE[luck.randi() % 3], 5)


# Once a frame while I'm in the mine, after HillLook's: what's up a wall goes down with it, and a drip falls from each seep near me now and then.
func step(seconds: float, me: Vector2) -> void:
	for cell: Vector2i in _up_walls:
		_cut(cell)
	for cell: Vector2i in _seeps:
		_seeps[cell] -= seconds
		if _seeps[cell] > 0.0:
			continue
		_seeps[cell] = randf_range(DRIPS_EVERY.x, DRIPS_EVERY.y)
		var at := puddle_of(cell)
		if at.distance_to(me) < DRIPS_WITHIN:
			_drip(at, Mine.layer(cell) == Layers.RUST)


# Where a seep's puddle is, on the ground.
static func puddle_of(cell: Vector2i) -> Vector2:
	var old: Dictionary = Session.state.get("mine", {}).get("old", {})
	return Vector2(cell) + Vector2.ONE * 0.5 + (Vector2(Plot.SIDES[old[cell].y]) * 0.12 if old.has(cell) else Vector2.ZERO)


func _drip(at: Vector2, is_red := false) -> void:
	var color := RED_GLEAM if is_red else GLEAM
	var drop := MeshInstance3D.new()
	drop.mesh = Blocks.keep("mine drip %s" % is_red, func() -> Mesh: return Blocks.new().box(Vector3.ZERO, Vector3(0.05, 0.13, 0.05), color).mesh())
	drop.position = Vector3(at.x, DRIPS_FROM, at.y)
	add_child(drop)
	var tween := drop.create_tween()
	tween.tween_property(drop, "position:y", 0.05, DRIPS_IN).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		Sounds.hear_at("drip", at, 0.7, randf_range(0.95, 1.1))
		var splash := Sparks.chips(color)
		splash.scale_amount_max = 0.5
		splash.position = Vector3(at.x, 0.06, at.y)
		add_child(splash)
		splash.finished.connect(splash.queue_free)
		splash.emitting = true
		drop.queue_free())


# turn has x into the wall. Wet stone down it, which goes in up, and a puddle at its foot.
static func _seep(blocks: Blocks, up: Blocks, luck: RandomNumberGenerator, middle: Vector3, turn: Basis, is_red := false) -> void:
	for i in 5:
		var high := luck.randf_range(0.35, 1.0)
		up.box(middle + turn * Vector3(0.44, high / 2.0, (i - 2) * 0.1), Vector3(0.08, high, 0.1), RED_WET[i % 2] if is_red else WET.lightened(0.12 * (i % 2)), turn)
	var puddle := middle + turn * Vector3(0.12, 0.0, 0.0)
	blocks.lump(puddle + Vector3.UP * 0.005, Vector3(0.74, 0.03, 0.6), PALE[1].darkened(0.25), 9)
	blocks.lump(puddle + Vector3.UP * 0.014, Vector3(0.62, 0.03, 0.48), RED_PUDDLE if is_red else PUDDLE, 9)
	blocks.box(puddle + Vector3(-0.1, 0.031, 0.06), Vector3(0.16, 0.004, 0.04), RED_GLEAM if is_red else GLEAM)
	blocks.box(puddle + Vector3(0.08, 0.031, -0.07), Vector3(0.09, 0.004, 0.03), RED_GLEAM if is_red else GLEAM)


# turn has x into the wall. They come down it, which goes in up, and splay out over the floor.
static func _roots(blocks: Blocks, up: Blocks, luck: RandomNumberGenerator, middle: Vector3, turn: Basis, are_stone := false) -> void:
	for i in 5:
		var over := (i - 2) * 0.17 + luck.randf_range(-0.05, 0.05)
		var color: Color = STONE_ROOT[i % 3] if are_stone else ROOT[i % 3]
		var at := Vector3(0.43, luck.randf_range(0.9, 1.4), over)
		var ends := Vector3(luck.randf_range(-0.38, 0.05), 0.03, over * 1.9 + luck.randf_range(-0.1, 0.1))
		var knee := Vector3(0.36, 0.1, over * 1.2)
		var thick := luck.randf_range(0.06, 0.1)
		_stick(up, middle, turn, at, knee, thick, color)
		_stick(blocks, middle, turn, knee, ends, thick * 0.75, color.darkened(0.1))


static func _stick(blocks: Blocks, middle: Vector3, turn: Basis, from: Vector3, to: Vector3, thick: float, color: Color) -> void:
	var way := (to - from).normalized()
	var side := way.cross(Vector3.FORWARD).normalized()
	blocks.box(middle + turn * ((from + to) / 2.0), Vector3(thick, from.distance_to(to) + thick * 0.5, thick), color, turn * Basis(side, way, side.cross(way)))


# Pale stone run out over the floor. It's all one height and colour at its edge, so tiles of it side by side run together, with another
# skin of it on top here and there.
static func _flow(blocks: Blocks, luck: RandomNumberGenerator, middle: Vector3) -> void:
	for i in 3:
		var at := middle + Vector3(luck.randf_range(-0.3, 0.3), 0.012, luck.randf_range(-0.3, 0.3))
		blocks.lump(at, Vector3(luck.randf_range(0.6, 1.2), 0.04, luck.randf_range(0.6, 1.2)), FLOW, luck.randi_range(6, 8))
	if luck.randf() < 0.55:
		var at := middle + Vector3(luck.randf_range(-0.25, 0.25), 0.03, luck.randf_range(-0.25, 0.25))
		blocks.lump(at, Vector3(luck.randf_range(0.35, 0.8), 0.05, luck.randf_range(0.3, 0.6)), FLOW.lightened(0.13), luck.randi_range(6, 8))


# turn has x into the wall. A few points standing along it, the tallest at the back.
static func _points(blocks: Blocks, luck: RandomNumberGenerator, middle: Vector3, turn: Basis) -> void:
	for i in luck.randi_range(3, 5):
		var out := luck.randf_range(0.0, 0.4)
		var high := lerpf(0.85, 0.2, out / 0.4) * luck.randf_range(0.7, 1.1)
		var wide := lerpf(0.14, 0.08, out / 0.4)
		var foot := middle + turn * Vector3(BY_WALL - out, 0.0, luck.randf_range(-0.4, 0.4))
		var color: Color = PALE[luck.randi() % 3]
		blocks.tube(foot, high * 0.6, wide, wide * 0.6, color.darkened(0.1), 6)
		blocks.tube(foot + Vector3.UP * high * 0.6, high * 0.4, wide * 0.55, 0.015, color, 6)
