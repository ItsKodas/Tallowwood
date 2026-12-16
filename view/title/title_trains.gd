class_name TitleTrains
extends Node3D

# The line between the highway and the pines on the title screen. Now and then a commuter train goes by, like the ones
# that run up this way from the city, and once in a while something slow and yellow with freight behind it.
# There's one track, so never more than one at a time.

const TRACK := 4.85
const COMMUTER := "commuter"
const FREIGHT := "freight"
# Quicker than anyone on the road, and slower than most of them.
const SPEEDS := {COMMUTER: 6.4, FREIGHT: 3.3}
# How long it's quiet between one and the next.
const FIRST := 5.0
const QUIET := Vector2(14.0, 32.0)
# One in this many is freight, but never the first one, and never two together.
const FREIGHT_EVERY := 3
const CARRIAGE := 5.6
const LOCO := 5.2
const WAGON := 4.1
const BETWEEN := 0.12
const WAGONS := ["boxes", "boxes", "hopper", "hopper", "boxes", "hopper"]

const SILVER := Color("eef0f2")
const NAVY := Color("2f4480")
const ORANGE := Color("ffbe45")
const YELLOW := Color("ffe04a")
const ROOF := Color("8b929c")
const UNDER := Color("2f2c36")
const WINDOW := Color("2d3a52")
const LIT := Color("ffdf9c")
const BOXES := [Color("e0603c"), Color("5b9ad0"), Color("7cc07c"), Color("ead9b0")]

# Which one is going by, or "".
var going := ""
# How far along the front of it is, from where it comes onto the screen.
var at := 0.0
# 1 for left across the screen, like the near lane, or -1 for right.
var way := 1

var _until := FIRST
var _last := ""
var _trains := {}
var _luck := RandomNumberGenerator.new()


func _init() -> void:
	position.z = TRACK
	for kind in SPEEDS:
		var train := Node3D.new()
		train.visible = false
		_trains[kind] = train
		add_child(train)
	_couple(_trains[COMMUTER], [_cab_car(true), _middle_car(), _cab_car(false)], CARRIAGE)
	_trains[COMMUTER].get_child(2).rotation.y = PI
	var boxes := 0
	var behind: Array[Blocks] = []
	for kind in WAGONS:
		behind.append(_hopper() if kind == "hopper" else _flat_wagon(BOXES[boxes % BOXES.size()], BOXES[(boxes + 1) % BOXES.size()]))
		boxes += 2 if kind == "boxes" else 0
	_couple(_trains[FREIGHT], [_loco()], LOCO)
	_couple(_trains[FREIGHT], behind, WAGON, LOCO + BETWEEN)


# From one end to the other.
static func length(kind: String) -> float:
	return 3.0 * (CARRIAGE + BETWEEN) if kind == COMMUTER else LOCO + WAGONS.size() * (WAGON + BETWEEN)


# How close the nearest of it is, from 0 to 1.
func nearness(width: float) -> float:
	if going == "":
		return 0.0
	var off := maxf(width * 0.25 - at, at - length(going) - width * 0.75)
	return 1.0 - smoothstep(0.0, width * 0.5, off)


# width is how much of the track is showing, and each_unit is how many small pixels a unit is.
func step(seconds: float, width: float, each_unit: float) -> void:
	if going == "":
		_until -= seconds
		if _until > 0.0:
			return
		_send()
	at += SPEEDS[going] * seconds
	if at - length(going) > width + 1.0:
		_trains[going].visible = false
		going = ""
		_until = _luck.randf_range(QUIET.x, QUIET.y)
		return
	var train: Node3D = _trains[going]
	train.visible = true
	train.scale.x = way
	train.position.x = way * snappedf(at - width / 2.0, 1.0 / each_unit)


func _send() -> void:
	going = FREIGHT if _last == COMMUTER and _luck.randi() % FREIGHT_EVERY == 0 else COMMUTER
	_last = going
	way = 1 if _luck.randf() < 0.5 else -1
	at = -1.0


# One behind the other, with the front of the first at 0 or this far back.
static func _couple(train: Node3D, parts: Array, long: float, back := 0.0) -> void:
	for part: Blocks in parts:
		# As bright as goods are, because the sun's behind it.
		var node := part.node(Blocks.vivid())
		node.position.x = -back - long / 2.0
		back += long + BETWEEN
		train.add_child(node)


# The same on both sides, because the last carriage is the first one turned round.
static func _sides(blocks: Blocks, x: float, y: float, wide: float, high: float, color: Color, out := 0.43) -> void:
	for side in [-out, out]:
		blocks.box(Vector3(x, y, side), Vector3(wide, high, 0.03), color)


static func _wheels(blocks: Blocks, along: Array) -> void:
	for x in along:
		blocks.box(Vector3(x, 0.3, 0.0), Vector3(0.95, 0.14, 0.7), UNDER)
		for off in [-0.3, 0.3]:
			for z in [-0.4, 0.28]:
				blocks.tube(Vector3(x + off, 0.22, z), 0.12, 0.15, 0.15, UNDER.lightened(0.12), 8, Basis(Vector3.RIGHT, PI / 2.0))


static func _carriage(blocks: Blocks, from: float, to: float) -> void:
	var middle := (from + to) / 2.0
	var long := to - from
	blocks.box(Vector3(middle, 0.98, 0.0), Vector3(long, 1.2, 0.84), SILVER)
	blocks.box(Vector3(middle, 1.61, 0.0), Vector3(long, 0.08, 0.7), ROOF)
	blocks.box(Vector3(0.0, 0.33, 0.0), Vector3(2.0, 0.14, 0.7), UNDER)
	_sides(blocks, middle, 0.42, long, 0.07, ROOF.darkened(0.25))
	_sides(blocks, middle, 1.13, long - 0.16, 0.4, WINDOW)
	# Lit inside, with the gaps between one window and the next.
	var count := floori((long - 0.3) / 0.36)
	for i in count:
		_sides(blocks, from + 0.15 + (i + 0.5) * (long - 0.3) / count, 1.15, 0.27, 0.22, Blocks.lamp(LIT), 0.44)
	for x in [-1.15, 1.15]:
		_sides(blocks, x, 0.96, 0.56, 1.1, ORANGE, 0.45)
		for off in [-0.13, 0.13]:
			_sides(blocks, x + off, 1.14, 0.14, 0.36, WINDOW, 0.46)
	for x in [-1.5, 0.4]:
		blocks.box(Vector3(x, 1.7, 0.0), Vector3(0.9, 0.12, 0.5), ROOF.darkened(0.15))


# Its cab is towards x. The one at the back has its red lights on.
static func _cab_car(is_front: bool) -> Blocks:
	var blocks := Blocks.new()
	_wheels(blocks, [-1.9, 1.7])
	_carriage(blocks, -CARRIAGE / 2.0, 1.95)
	_sides(blocks, 1.72, 1.15, 0.34, 0.46, NAVY, 0.45)
	_sides(blocks, 0.72, 1.15, 0.26, 0.4, Color("c8473c"), 0.45)
	_sides(blocks, 1.0 - 2.58, 1.15, 0.26, 0.4, Color("3563a8"), 0.45)
	# The nose comes down in steps: silver, an orange line and a dark blue face.
	blocks.box(Vector3(2.0, 1.02, 0.0), Vector3(0.12, 1.28, 0.86), ORANGE)
	for i in 7:
		var share := i / 6.0
		var x := 2.11 + i * 0.1
		var top := lerpf(1.64, 0.98, pow(share, 1.7))
		var wide := lerpf(0.84, 0.62, share * share)
		blocks.box(Vector3(x, (0.8 + top) / 2.0, 0.0), Vector3(0.1, top - 0.8, wide), NAVY)
		blocks.box(Vector3(x, 0.74, 0.0), Vector3(0.1, 0.14, wide + 0.02), ORANGE)
		blocks.box(Vector3(x, 0.5, 0.0), Vector3(0.1, 0.34, wide), SILVER)
	_sides(blocks, 2.24, 1.22, 0.2, 0.3, Color("5f86b5"), 0.425)
	var lights := Blocks.lamp(Color("fff3c4") if is_front else Color("d94a3d"))
	for z in [-0.26, 0.26]:
		blocks.box(Vector3(2.78, 0.62, z), Vector3(0.06, 0.12, 0.16), lights)
	_sides(blocks, 2.66, 0.62, 0.12, 0.1, lights, 0.34)
	return blocks


static func _middle_car() -> Blocks:
	var blocks := Blocks.new()
	_wheels(blocks, [-1.9, 1.9])
	_carriage(blocks, -CARRIAGE / 2.0, CARRIAGE / 2.0)
	# Reaching up to the wire.
	for lean in [[1.5, 0.62], [1.84, -0.62]]:
		blocks.box(Vector3(lean[0], 1.81, 0.0), Vector3(0.05, 0.36, 0.05), UNDER, Basis(Vector3.BACK, lean[1]))
	blocks.box(Vector3(1.67, 1.94, 0.0), Vector3(0.3, 0.04, 0.4), UNDER)
	return blocks


# Square and yellow, with a wide dark windscreen and rows of lights, like the ones that look after the track.
static func _loco() -> Blocks:
	var blocks := Blocks.new()
	_wheels(blocks, [-1.6, 1.6])
	blocks.box(Vector3(0.0, 0.42, 0.0), Vector3(LOCO, 0.16, 0.84), UNDER)
	blocks.box(Vector3(0.0, 0.3, 0.0), Vector3(1.5, 0.2, 0.7), Paint.IRON)
	blocks.box(Vector3(-0.1, 1.02, 0.0), Vector3(LOCO - 0.3, 1.06, 0.82), YELLOW)
	blocks.box(Vector3(-0.1, 1.58, 0.0), Vector3(LOCO - 0.36, 0.08, 0.7), YELLOW.darkened(0.2))
	_sides(blocks, -0.1, 0.58, LOCO - 0.3, 0.07, UNDER, 0.42)
	# The cab.
	blocks.box(Vector3(2.46, 1.26, 0.0), Vector3(0.08, 0.46, 0.7), WINDOW)
	blocks.box(Vector3(2.48, 1.56, 0.0), Vector3(0.12, 0.1, 0.8), YELLOW)
	for x in [1.72, 2.16]:
		_sides(blocks, x, 1.24, 0.36, 0.44, SILVER, 0.42)
		_sides(blocks, x, 1.26, 0.28, 0.34, Color("7fa3c7"), 0.43)
	_sides(blocks, 1.36, 1.0, 0.05, 0.96, SILVER, 0.43)
	for z in [-0.28, 0.0, 0.28]:
		blocks.box(Vector3(2.56, 1.0, z), Vector3(0.08, 0.1, 0.2), Blocks.lamp(Color("fff3c4")))
	_sides(blocks, 2.5, 1.0, 0.08, 0.1, Blocks.lamp(Color("fff3c4")), 0.4)
	blocks.box(Vector3(2.56, 0.46, 0.0), Vector3(0.14, 0.42, 0.8), UNDER)
	# Louvres, small windows and a step along the engine.
	for i in 4:
		_sides(blocks, -2.3 + i * 0.16, 1.1, 0.07, 0.5, YELLOW.darkened(0.42), 0.42)
	for i in 3:
		_sides(blocks, -1.2 + i * 0.72, 1.24, 0.28, 0.34, WINDOW, 0.42)
	# What's on its roof.
	for one in [[-1.9, 0.5, 0.18], [-0.7, 0.8, 0.12], [0.6, 0.3, 0.22], [1.7, 0.7, 0.14]]:
		blocks.box(Vector3(one[0], 1.62 + one[2] / 2.0, 0.0), Vector3(one[1], one[2], 0.46), ROOF if one[1] > 0.4 else UNDER)
	return blocks


static func _flat_wagon(first: Color, second: Color) -> Blocks:
	var blocks := Blocks.new()
	_wheels(blocks, [-1.35, 1.35])
	blocks.box(Vector3(0.0, 0.43, 0.0), Vector3(WAGON, 0.12, 0.8), UNDER.lightened(0.08))
	for half in [[-0.98, first], [0.98, second]]:
		blocks.box(Vector3(half[0], 1.0, 0.0), Vector3(1.86, 1.02, 0.8), half[1])
		for i in 9:
			_sides(blocks, half[0] - 0.84 + i * 0.21, 1.0, 0.06, 0.9, half[1].darkened(0.2), 0.41)
		_sides(blocks, half[0], 1.49, 1.86, 0.06, half[1].lightened(0.15), 0.41)
	return blocks


# Coal, heaped over the top.
static func _hopper() -> Blocks:
	var blocks := Blocks.new()
	_wheels(blocks, [-1.35, 1.35])
	blocks.box(Vector3(0.0, 0.43, 0.0), Vector3(WAGON, 0.1, 0.6), UNDER.lightened(0.08))
	for i in 5:
		blocks.box(Vector3(0.0, 0.56 + i * 0.16, 0.0), Vector3(lerpf(2.5, 3.9, minf(i / 2.0, 1.0)), 0.16, 0.8), Color("a3a7b0") if i < 4 else Color("c9cdd2"))
	for i in 9:
		_sides(blocks, -1.76 + i * 0.44, 0.98, 0.06, 0.5, Color("5d6069"), 0.41)
	for i in 6:
		blocks.lump(Vector3(-1.5 + i * 0.6, 1.3, 0.0), Vector3(0.95, 0.34, 0.7), Color("2b2832") if i % 2 == 0 else Color("3a3541"), 6)
	return blocks
