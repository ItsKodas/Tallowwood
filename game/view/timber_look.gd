class_name TimberLook
extends RefCounted

# What timber buildings are made of: rough boards across with a dark line under each, log posts, and paler boards inside.
# side is -1 for the face towards low z and 1 for the other.

const BOARDS := [Color("c7a382"), Color("b58f70"), Color("cda987"), Color("ab9280")]
# The dark under each board, and behind them.
const LIP := Color("5f4236")
const LOG := Color("a5765a")
# Round windows and doors, paler so they show in the shade.
const FRAME := Color("b9a48f")
const DOOR := Color("b88a6a")
const AWNING := [Color("d0a783"), Color("b98b68")]
const LINING := [Color("d9b48e"), Color("cfa882"), Color("deba96")]
# The same boards in a stone building, limewashed.
const LIMEWASHED := [Color("e8d8bc"), Color("ead9be"), Color("e8d9bf")]
const FLOOR := [Color("a88a74"), Color("9c7f6b"), Color("b3957e")]
const UNDER_FLOOR := Color("6d4a38")
# How high each board is over a gable, and how far out from the middle of the wall they are at the top and the bottom. Any more lean
# than this, or some further out than others, and the walls look bowed from the camera.
const BOARD := 0.31
const TOP_OUT := 0.095
const LOW_OUT := 0.105
const LINING_OUT := 0.088
const SKIRTING_OUT := 0.115
const SKIRTING_HIGH := 0.19
# Where each row starts, and the last one ends. A window's ledge and its top are each on one.
const ROWS := [0.14, 0.43, 0.72, 0.98, 1.24, 1.5, 1.82]
# Which board crosses each tile line, by row. There are three kinds of line, and a wall's version says which its left one is, so its
# right one is the next kind and the boards of the wall beside it carry straight on. See PieceLook.version_of().
const CROSSING := [[0, 0, 2], [1, 3, 1], [2, 2, 0], [0, 1, 1], [2, 0, 2], [1, 1, 0]]
const VERSIONS := 3
# The dark line that shows under each board.
const GAP := 0.03
# The end of a board that's come off each wall of the old shack, by version: which row, and which part of it.
const MISSING := [Vector2i(1, 1), Vector2i(4, 0), Vector2i(3, 1)]


# The outside of a wall, from low to high. version is -1 for a piece whose boards end with it, as they do either side of a window.
static func boards(on: Blocks, side: float, low: float, high: float, version: int, is_broken := false) -> void:
	for row in ROWS.size() - 1:
		var bottom := maxf(ROWS[row], low)
		var top := minf(ROWS[row + 1], high)
		if top - bottom < 0.05:
			continue
		top -= GAP
		var parts := _parts(row, version, 0)
		if is_broken and version >= 0 and MISSING[version].x == row:
			parts.remove_at(MISSING[version].y)
		for part: Array in parts:
			var color: Color = BOARDS[part[2]].darkened(0.08 if row in [0, ROWS.size() - 2] else 0.0)
			on.face([Vector3(part[0], bottom + 0.025, side * LOW_OUT), Vector3(part[1], bottom + 0.025, side * LOW_OUT), Vector3(part[1], top, side * TOP_OUT), Vector3(part[0], top, side * TOP_OUT)],
				Vector3(0.0, 0.0, side), color)
			on.face([Vector3(part[0], bottom + 0.025, side * LOW_OUT), Vector3(part[1], bottom + 0.025, side * LOW_OUT), Vector3(part[1], bottom + 0.025, 0.0), Vector3(part[0], bottom + 0.025, 0.0)],
				Vector3.DOWN, color.darkened(0.45))
	if low < 0.1:
		_strip(on, side, 0.04, ROWS[0], LOW_OUT - 0.02, LOG.darkened(0.35))


# The inside of a wall, with a skirting board along the bottom.
static func lining(on: Blocks, side: float, low: float, high: float, version: int, colors: Array) -> void:
	for row in ROWS.size() - 1:
		var bottom := maxf(ROWS[row], maxf(low, SKIRTING_HIGH))
		var top := minf(ROWS[row + 1], high)
		if top - bottom < 0.05:
			continue
		for part: Array in _parts(row, version, 1):
			on.face([Vector3(part[0], bottom + 0.02, side * LINING_OUT), Vector3(part[1], bottom + 0.02, side * LINING_OUT), Vector3(part[1], top, side * LINING_OUT), Vector3(part[0], top, side * LINING_OUT)],
				Vector3(0.0, 0.0, side), colors[part[2] % colors.size()])
	if low < 0.1:
		_strip(on, side, 0.05, SKIRTING_HIGH, SKIRTING_OUT, LOG)


# The boards of one row of one piece: [[from, to, which]].
static func _parts(row: int, version: int, face: int) -> Array:
	if version < 0:
		return [[-0.488, 0.488, (row * 3 + 1 + face) % 4]]
	var left: int = CROSSING[row][version]
	var right: int = CROSSING[row][(version + 1) % VERSIONS]
	if left == right:
		return [[-0.5, 0.5, left]]
	var cut := RoofCover._roll(row, version, 40 + face) * 0.6 - 0.3
	return [[-0.5, cut, left], [cut + 0.02, 0.5, right]]


static func _strip(on: Blocks, side: float, low: float, high: float, out: float, color: Color) -> void:
	on.face([Vector3(-0.5, low, side * LOW_OUT), Vector3(0.5, low, side * LOW_OUT), Vector3(0.5, high, side * LOW_OUT), Vector3(-0.5, high, side * LOW_OUT)], Vector3(0.0, 0.0, side), color)
	on.face([Vector3(-0.5, high, side * LOW_OUT), Vector3(0.5, high, side * LOW_OUT), Vector3(0.5, high, 0.0), Vector3(-0.5, high, 0.0)], Vector3.UP, color.lightened(0.08))


static func cap(on: Blocks, high: float) -> void:
	on.box(Vector3(0.0, high, 0.0), Vector3(1.0, 0.12, 0.26), LOG.darkened(0.1))


# A log where walls meet, notched where theirs go in.
static func post(on: Blocks, high: float) -> void:
	on.tube(Vector3.ZERO, high, 0.165, 0.15, LOG, 8)
	for y in [0.4, 0.95, 1.5]:
		if y < high - 0.1:
			on.box(Vector3(0.0, y, 0.0), Vector3(0.31, 0.03, 0.31), LOG.darkened(0.3))


static func floor(on: Blocks, version: int) -> void:
	on.box(Vector3(0.0, 0.025, 0.0), Vector3(1.0, 0.05, 1.0), UNDER_FLOOR)
	for row in 3:
		var from := -0.5 + row / 3.0
		for part: Array in _parts(row + version % 2, version, 2):
			on.face([Vector3(part[0], 0.06, from), Vector3(part[1], 0.06, from), Vector3(part[1], 0.06, from + 0.31), Vector3(part[0], 0.06, from + 0.31)], Vector3.UP, FLOOR[part[2] % 3])


# What's left where a floor's gone.
static func beams(on: Blocks) -> void:
	for x in [-0.25, 0.25]:
		on.box(Vector3(x, 0.025, 0.0), Vector3(0.09, 0.05, 1.0), UNDER_FLOOR)


# A little slatted roof over a serving window, on this side of it. joins is as for a window.
static func awning(on: Blocks, side: float, high: float, joins: int) -> void:
	var near := 0.09
	# Far enough out to be seen past the eaves.
	var far := 0.66
	var low := high - 0.27
	var up := Vector3(0.0, far - near, side * (high - low)).normalized()
	for i in 4:
		var from := -0.5 + i * 0.25
		var color: Color = AWNING[i % 2]
		var corners := [Vector3(from, high, side * near), Vector3(from + 0.25, high, side * near), Vector3(from + 0.25, low, side * far), Vector3(from, low, side * far)]
		on.face(corners, up, color)
		on.face(corners.map(func(at): return at + Vector3.DOWN * 0.03), -up, color.darkened(0.45))
		on.box(Vector3(from + 0.125, low - 0.035, side * far), Vector3(0.25, 0.08, 0.025), color.darkened(0.14))
	for i in 2:
		if joins & (1 << i) == 0:
			var x := (i - 0.5) * 0.94
			var way := Vector3(0.0, 0.36, side * 0.4)
			on.box(Vector3(x, high - 0.42, side * 0.3), Vector3(0.06, 0.06, way.length()), LOG, Basis.looking_at(way.normalized(), Vector3.RIGHT))


# A door's leaf, from its hinge at 0: upright boards with two dark straps across, and a small pane.
static func leaf(on: Blocks, wide: float, high: float) -> void:
	for i in 4:
		var color := DOOR.darkened([0.0, 0.13, 0.05, 0.18][i])
		on.box(Vector3(wide * (i + 0.5) / 4.0, high / 2.0 + 0.02, 0.0), Vector3(wide / 4.0 - 0.012, high, 0.06), color)
	on.box(Vector3(wide / 2.0, high / 2.0 + 0.02, 0.0), Vector3(wide - 0.02, high - 0.02, 0.04), LIP)
	for y in [0.34, 1.3]:
		on.box(Vector3(wide / 2.0, y, 0.0), Vector3(wide - 0.04, 0.11, 0.085), DOOR.darkened(0.5))
	on.box(Vector3(wide / 2.0, 1.03, 0.0), Vector3(0.32, 0.24, 0.08), LOG.darkened(0.2))
	on.box(Vector3(wide / 2.0, 1.03, 0.0), Vector3(0.21, 0.14, 0.095), Color("6f8794"))
	on.box(Vector3(wide - 0.1, 0.78, 0.0), Vector3(0.07, 0.07, 0.17), Paint.LAMP)
