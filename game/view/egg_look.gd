class_name EggLook
extends RefCounted

# A thunder egg split open: a good half or a whole pair, sat with the cut face tipped up to be seen. Each of ThunderEggs' colorings has its
# own bands, from the rind in to the heart.

const BANDS := {
	"blue": [Color("2c4f96"), Color("5f9fe0"), Color("e4eef8"), Color("8db9ec"), Color("35579f")],
	"honey": [Color("8f4d1c"), Color("d98a2c"), Color("ffdc92"), Color("eda63c"), Color("fff1cc")],
	"red": [Color("6e1f2a"), Color("c9402f"), Color("f4b094"), Color("d9553d"), Color("fff0e0")],
	"smoky": [Color("37313f"), Color("7b7488"), Color("d6cfdf"), Color("565063"), Color("f1ecf4")],
	"opal": [Color("23708a"), Color("7fe3cf"), Color("fbb3d2"), Color("b59cf2"), Color("fffbe8")],
}
# How far out from the middle each of those starts, against the whole cut face, the rind being the rest.
const OUT: Array[float] = [0.86, 0.72, 0.55, 0.38, 0.2]
const RIND: Array[Color] = [Color("a89a92"), Color("968a84"), Color("b8aba2")]
# How big each is at full size.
const HALF := Vector3(0.36, 0.3, 0.3)
const PAIR := Vector3(0.7, 0.3, 0.34)
# How far back the cut face tips from upright, how wide it is, and how deep the round behind it.
const TIPS := 0.85
const WIDE := 0.17
const DEEP := 0.15
const KNOBS := 6


# Its foot's at foot and it's by times as big, with its front to -z before it's turned.
static func put(blocks: Blocks, item: String, foot: Vector3, by := 1.0, turn := Basis.IDENTITY) -> void:
	var about := ThunderEggs.about(item)
	var bands: Array = BANDS[ThunderEggs.COLORINGS[about.coloring]]
	if about.is_pair:
		_half(blocks, bands, foot + turn * Vector3(-0.18, 0.0, 0.0) * by, by, turn * Basis(Vector3.UP, -0.22), 0)
		_half(blocks, bands, foot + turn * Vector3(0.18, 0.0, 0.0) * by, by, turn * Basis(Vector3.UP, 0.22), 1)
	else:
		_half(blocks, bands, foot, by, turn, 0)


static func size_of(item: String) -> Vector3:
	return PAIR if ThunderEggs.about(item).is_pair else HALF


# One half: a knobbly round, cut flat, and its bands on that, each standing a hair out from the last.
static func _half(blocks: Blocks, bands: Array, foot: Vector3, by: float, turn: Basis, which: int) -> void:
	# Its own way up is out of the cut face.
	var up := turn * Basis(Vector3.RIGHT, -TIPS)
	# Tipped back, it reaches this far under its middle.
	var middle := foot + turn * Vector3(0.0, 0.19, 0.0) * by
	blocks.tube(middle - up.y * DEEP * by, DEEP * 0.55 * by, WIDE * 0.55 * by, WIDE * 0.92 * by, RIND[1], 9, up)
	blocks.tube(middle - up.y * DEEP * 0.45 * by, DEEP * 0.45 * by, WIDE * 0.92 * by, WIDE * by, RIND[0], 9, up)
	for i in KNOBS:
		var round_it := Vector2.from_angle((i + 0.3 * which) * TAU / KNOBS)
		blocks.lump(middle + up * Vector3(round_it.x * WIDE * 0.86, -DEEP * 0.42, round_it.y * WIDE * 0.86) * by, Vector3.ONE * (0.09 + 0.02 * (i % 2)) * by, RIND[2 if i % 2 else 1], 5)
	for i in bands.size():
		blocks.tube(middle + up.y * 0.004 * i * by, 0.005 * by, WIDE * OUT[i] * by, WIDE * OUT[i] * by, bands[i], 9, up)
