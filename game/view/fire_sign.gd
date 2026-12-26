class_name FireSign
extends Node3D

# The fire danger sign across the highway from the stop: half a circle of colours on two posts, with an arrow that's moved each morning.
# See FireDanger. With no rating the arrow hangs on the white, under the colours.

const HIGH := 2.95
const WIDE := 1.35
const HUB := 1.5
const THICK := 0.1
const DARK := Color("2f2738")
const WHITE := Color("fbf3e2")
const STEPS := 6
# Lighter than they look on the sign, as it's mostly in shade: in the game's few colours these come out green, yellow and orange, where a real
# sign's never red below its worst, which ours doesn't have.
const PAINT := {FireDanger.MODERATE: Color("78d878"), FireDanger.HIGH: Color("fff04a"), FireDanger.EXTREME: Color("ffbe4c")}
# How far down the arrow hangs with no rating.
const HANGS := -0.15
# Letters three by five for the board under it.
const WORD := ["###.#.##..###", "#...#.#.#.#..", "##..#.##..##.", "#...#.#.#.#..", "#...#.#.#.###"]
const DOT := 0.115

var _arrows: Array[Node3D] = []
var _board: MeshInstance3D


func _init() -> void:
	position = Vector3(FireDanger.AT.x, 0.0, FireDanger.AT.y)
	var posts := Blocks.new()
	for x: float in [-0.85, 0.85]:
		posts.box(Vector3(x, 0.32, 0.0), Vector3(0.11, 0.64, 0.11), Paint.POST)
	posts.box(Vector3(0.0, HUB - 0.57, 0.0), Vector3((WIDE + 0.1) * 2.0, 1.14, THICK), WHITE)
	_half(posts, WIDE + 0.1, 0.0, PI, 0.0, WHITE)
	_board = posts.node()
	add_child(_board)
	# The same on both sides: we look at it from beyond it, and the stop's behind it.
	var painted := Blocks.new()
	for level: int in PAINT:
		var from: float = FireDanger.FROMS[level]
		_half(painted, WIDE, _angle(from), _angle(from + 1.0 / 3.0), 0.03, PAINT[level])
	_half(painted, 0.38, 0.0, PI, 0.05, WHITE)
	for y in WORD.size():
		for x in WORD[y].length():
			if WORD[y][x] == "#":
				painted.box(Vector3(((WORD[y].length() - 1) / 2.0 - x) * DOT, HUB - 0.55 - y * DOT, -THICK / 2.0 - 0.01), Vector3(DOT, DOT, 0.03), DARK)
	var pointer := Blocks.new()
	pointer.box(Vector3(-0.55, 0.0, 0.0), Vector3(1.1, 0.13, 0.05), DARK)
	pointer.face([Vector3(-1.05, 0.2, -0.03), Vector3(-1.05, -0.2, -0.03), Vector3(-1.32, 0.0, -0.03)], Vector3.FORWARD, DARK)
	pointer.box(Vector3.ZERO, Vector3(0.26, 0.26, 0.06), DARK)
	for turn: float in [0.0, PI]:
		var side := painted.node()
		side.rotation.y = turn
		add_child(side)
		var arrow := pointer.node()
		arrow.position = Vector3(0.0, HUB, -THICK / 2.0 - 0.12)
		side.add_child(arrow)
		_arrows.append(arrow)
	visible = false


# What it says on this day of this land's.
func show_day(state: Dictionary, day: int) -> void:
	visible = FireDanger.is_on(state) and day >= Seasons.began(state)
	var bad := FireDanger.how_bad(state, day)
	for arrow in _arrows:
		arrow.rotation.z = (_angle(bad) if bad >= 0.0 else HANGS) - PI


# What of it could cover someone there, for Hiding.
func before(spot: Vector2) -> Array:
	return [[_board.mesh, transform]] if visible and Hiding.could_cover(FireDanger.AT, spot) else []


# Round from its left end, as whoever's reading it sees it, to its right.
static func _angle(share: float) -> float:
	return PI * share


# Part of a half circle standing up, facing away from the stop, between two of those angles.
static func _half(blocks: Blocks, wide: float, from: float, to: float, out: float, color: Color) -> void:
	var front := -THICK / 2.0 - out
	var steps := maxi(roundi((to - from) / PI * STEPS * 3.0), 1)
	var hub := Vector3(0.0, HUB, front)
	for i in steps:
		var a := _on(wide, lerpf(from, to, float(i) / steps)) + hub
		var b := _on(wide, lerpf(from, to, float(i + 1) / steps)) + hub
		blocks.face([hub, a, b], Vector3.FORWARD, color)
		if out == 0.0:
			var back := Vector3(0.0, 0.0, THICK)
			blocks.face([hub + back, b + back, a + back], Vector3.BACK, Paint.STEEL)
			blocks.face([a, a + back, b + back, b], (a + b) / 2.0 - hub, color)


static func _on(wide: float, angle: float) -> Vector3:
	return Vector3(cos(angle) * wide, sin(angle) * wide, 0.0)
