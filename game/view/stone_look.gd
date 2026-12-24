class_name StoneLook
extends RefCounted

# What stone buildings are made of: rows of stones in all sizes, some further out than others, in greys and tans warm enough that
# the screen's few colours never turn them pink or green. side is as in TimberLook.

const STONES := [Color("b8a48c"), Color("c6b092"), Color("ad9784"), Color("c2b5a0")]
# The dark between them.
const GAP := Color("4d4038")
const CAP := Color("c7b69c")
# How high each row is over a gable, and how far out from the middle of the wall the stones are.
const ROW := 0.27
const LOW_OUT := 0.085
const HIGH_OUT := 0.13
# Where each row starts, and the last one ends. A window's ledge and its top are each on one.
const ROWS := [0.0, 0.27, 0.5, 0.72, 1.0, 1.25, 1.5, 1.82]
const SLABS := [Color("ab9a86"), Color("b0a090"), Color("9c9184"), Color("b8a48c")]
const JOINTS := Color("6f6054")


# The outside of a wall, from low to high. version is as in TimberLook.boards(): a stone that's over a tile line is half in each wall.
static func stones(on: Blocks, side: float, low: float, high: float, version: int) -> void:
	for row in ROWS.size() - 1:
		var bottom := maxf(ROWS[row], low)
		var top := minf(ROWS[row + 1], high)
		if top - bottom < 0.05:
			continue
		var line := version if version >= 0 else 3
		var next := (version + 1) % TimberLook.VERSIONS if version >= 0 else 4
		var from := -0.5 + _reach(row, line, 1)
		var to := 0.5 - _reach(row, next, 2)
		var edge := 0.0 if version >= 0 else 0.012
		_stone(on, side, -0.5 + edge, from, bottom, top, row, line)
		_stone(on, side, to + 0.03, 0.5 - edge, bottom, top, row, next)
		_stone(on, side, from + 0.03, to, bottom, top, row, 10 + version)


# How far the stone over a tile line goes past it.
static func _reach(row: int, line: int, way: int) -> float:
	return 0.14 + 0.2 * RoofCover._roll(row, line, way)


static func _stone(on: Blocks, side: float, from: float, to: float, bottom: float, top: float, row: int, which: int) -> void:
	var color: Color = STONES[(hash(Vector3i(row, which, 7)) >> 4) & 3]
	var out := side * lerpf(LOW_OUT, HIGH_OUT, RoofCover._roll(row, which, 9))
	bottom += 0.03
	top -= 0.025
	var corners := [Vector3(from, bottom, out), Vector3(to, bottom, out), Vector3(to, top, out), Vector3(from, top, out)]
	on.face(corners, Vector3(0.0, 0.0, side), color)
	for i in 4:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i + 1) % 4]
		var normal: Vector3 = [Vector3.DOWN, Vector3.RIGHT, Vector3.UP, Vector3.LEFT][i]
		on.face([a, b, Vector3(b.x, b.y, side * 0.05), Vector3(a.x, a.y, side * 0.05)], normal, color.darkened(0.45) if i == 0 else color.lightened(0.12) if i == 2 else color.darkened(0.15))


static func cap(on: Blocks, high: float) -> void:
	on.box(Vector3(0.0, high, 0.0), Vector3(1.0, 0.12, 0.29), CAP)


# Bigger stones where walls meet, long ways about.
static func post(on: Blocks, high: float) -> void:
	var many := maxi(roundi(high / 0.31), 1)
	var tall := high / many
	for i in many:
		var size := Vector3(0.44, tall - 0.03, 0.29) if i % 2 == 0 else Vector3(0.29, tall - 0.03, 0.44)
		on.box(Vector3(0.0, (i + 0.5) * tall, 0.0), size, STONES[[1, 0, 2, 3, 0, 1, 0][i % 7]])


static func floor(on: Blocks, version: int) -> void:
	on.box(Vector3(0.0, 0.025, 0.0), Vector3(1.0, 0.05, 1.0), JOINTS)
	var x: float = [-0.08, 0.06, 0.0][version]
	for i in 4:
		var is_far := i > 1
		var z: float = [0.05, -0.07, 0.09][version] * (1.0 if i % 2 == 0 else -1.0)
		var from := Vector2(-0.485 if i % 2 == 0 else x + 0.015, z + 0.015 if is_far else -0.485)
		var to := Vector2(x - 0.015 if i % 2 == 0 else 0.485, 0.485 if is_far else z - 0.015)
		on.face([Vector3(from.x, 0.06, from.y), Vector3(to.x, 0.06, from.y), Vector3(to.x, 0.06, to.y), Vector3(from.x, 0.06, to.y)], Vector3.UP, SLABS[(i + version) % 4])
