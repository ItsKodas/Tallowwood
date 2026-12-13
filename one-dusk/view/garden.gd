class_name Garden
extends Node3D

# The two tomato beds. The hill bed is a rock terrace with tall staked plants and the creek bed is four low
# rows by the water. Each crate left to pick is one clump with fruit on. Picked clumps are only leaves.

const SOIL := Color("5c3a2e")
const ROCK := Color("a98f7c")
const STAKE := Color("d9b98a")
const LEAF := Color("6f8f4c")
const PICKED := Color("9a9558")
# From green to dark red, as they ripen.
const FRUIT := [Color("9dbb58"), Color("f0a848"), Color("ee6a3a"), Color("d94a3d"), Color("a82a30")]
const PLACES := {
	"hill": [Vector3(0.6, 0.0, 1.0), Vector3(1.45, 0.0, 1.0)],
	"creek": [Vector3(0.5, 0.0, 1.0), Vector3(1.5, 0.0, 1.0), Vector3(2.5, 0.0, 1.0), Vector3(3.5, 0.0, 1.0)],
}

var _clumps := {}
var _shown := {}


func _init() -> void:
	var beds := Blocks.new()
	_hill_bed(beds)
	_creek_bed(beds)
	add_child(beds.node())
	for bed in PLACES:
		var corner: Vector2 = Layout.STATIONS[bed].position
		_clumps[bed] = []
		for place in PLACES[bed]:
			var clump := MeshInstance3D.new()
			clump.position = Vector3(corner.x, 0.45 if bed == "hill" else 0.16, corner.y) + place
			_clumps[bed].append(clump)
			add_child(clump)


func show_beds(beds: Dictionary) -> void:
	for bed in _clumps:
		var now := [beds[bed].crates, beds[bed].ripeness]
		if _shown.get(bed) == now:
			continue
		_shown[bed] = now
		for i in _clumps[bed].size():
			var fruit: Variant = FRUIT[clampi(now[1], 1, FRUIT.size()) - 1] if i < now[0] else null
			_clumps[bed][i].mesh = (_tall_plant(fruit) if bed == "hill" else _low_row(fruit)).mesh()


func _hill_bed(blocks: Blocks) -> void:
	var middle := Vector3(2.0, 0.0, 2.0)
	blocks.box(middle + Vector3.UP * 0.2, Vector3(1.8, 0.4, 1.8), SOIL)
	for i in 7:
		var along := -0.85 + i * 0.283
		for spot in [Vector3(along, 0.0, -0.88), Vector3(0.88, 0.0, along), Vector3(along, 0.0, 0.88), Vector3(-0.88, 0.0, along)]:
			blocks.lump(middle + spot + Vector3.UP * (0.2 + 0.05 * (i % 2)), Vector3(0.34, 0.46, 0.34), ROCK if i % 2 == 0 else ROCK.darkened(0.15), 5)


func _creek_bed(blocks: Blocks) -> void:
	for i in 4:
		blocks.box(Vector3(1.5 + i, 0.07, 6.0), Vector3(0.72, 0.16, 1.9), SOIL)
	for i in 3:
		blocks.box(Vector3(2.0 + i, 0.015, 6.0), Vector3(0.24, 0.02, 1.9), Land.WATER)
	blocks.box(Vector3(3.0, 0.015, 6.97), Vector3(4.0, 0.02, 0.16), Land.WATER)


# Three stakes tied at the top, a person's height, with fruit all the way up.
func _tall_plant(fruit: Variant) -> Blocks:
	var blocks := Blocks.new()
	for i in 3:
		var angle := i * TAU / 3.0
		var foot := Vector3(cos(angle) * 0.3, 0.0, sin(angle) * 0.3)
		blocks.tube(foot, 1.45, 0.035, 0.035, STAKE, 4, Basis(Quaternion(Vector3.UP, (Vector3(0.0, 1.4, 0.0) - foot).normalized())))
	var leaf := PICKED if fruit == null else LEAF
	for i in 4:
		var width := 0.72 - i * 0.12
		blocks.lump(Vector3(0.0, 0.2 + i * 0.28, 0.0), Vector3(width, 0.3, width) * (0.75 if fruit == null else 1.0), leaf if i % 2 == 0 else leaf.lightened(0.1), 6)
	for i in (9 if fruit != null else 0):
		var angle := i * 2.4
		blocks.lump(Vector3(cos(angle) * (0.36 - i * 0.022), 0.16 + i * 0.12, sin(angle) * (0.36 - i * 0.022)), Vector3.ONE * 0.27, fruit, 5)
	return blocks


func _low_row(fruit: Variant) -> Blocks:
	var blocks := Blocks.new()
	var leaf := PICKED if fruit == null else LEAF
	for i in 4:
		var size := Vector3(0.66, 0.36, 0.56) * (0.65 if fruit == null else 1.0)
		blocks.lump(Vector3(0.0, 0.16, -0.69 + i * 0.46), size, leaf if i % 2 == 0 else leaf.lightened(0.1), 6)
	for i in (10 if fruit != null else 0):
		blocks.lump(Vector3(-0.2 + (i * 3 % 5) * 0.1, 0.3 + (i % 3) * 0.05, -0.8 + i * 0.17), Vector3.ONE * 0.27, fruit, 5)
	return blocks
