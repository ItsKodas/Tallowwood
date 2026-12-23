class_name OldLook
extends Node3D

# What's in the old shafts and pockets people have broken into, in the mine's own cells (see OldWorks): worn rails with bits missing,
# broken timbers against the walls, and loose stones. None of it's any higher than a knee out on the floor. There's one shape for each of
# HillLook's pieces with any in it, made and gone along with that. LanternLook has the old lanterns.

const RAIL := Color("a0705a")
const SLEEPER := Color("7a5a44")
const TIMBER := Color("94704e")
const BROKEN := Color("c8a27a")
const STONE: Array[Color] = [Color("a3948f"), Color("8b7d7c"), Color("b8a9a0")]
# How far off the middle of a tile what's against a wall lies.
const BY_WALL := 0.36


# {piece: MeshInstance3D}
var _pieces := {}


func _init(hill: HillLook) -> void:
	hill.put_together.connect(_show)
	hill.went.connect(_drop)


func _drop(piece: Vector2i) -> void:
	if _pieces.has(piece):
		_pieces[piece].queue_free()
		_pieces.erase(piece)


func _show(piece: Vector2i) -> void:
	_drop(piece)
	var blocks := Blocks.new()
	var old: Dictionary = Session.state.get("mine", {}).get("old", {})
	var luck := RandomNumberGenerator.new()
	for cell in HillLook.tiles_of(piece):
		if not old.has(cell):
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
	if blocks.size() > 0:
		_pieces[piece] = blocks.node()
		add_child(_pieces[piece])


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
