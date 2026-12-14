class_name PieceLook
extends RefCounted

# The pieces of a building, as shapes. A floor's middle is 0, 0. A wall runs along x with its middle at 0, 0 and its outside
# towards z 0 and below, before it's turned.

const HIGH := 1.9
# Walls between me and a room come up to here.
const LOW := 0.42
const THICK := Edges.THIN * 2.0
const DOOR_WIDE := 0.8
const DOOR_HIGH := 1.55
const DOOR_OPENS := 1.75
const BOARDS := [Color("d8b489"), Color("cfa97c")]
const TRIM := Color("f3e4c8")
const PAVING := [Color("a79c90"), Color("b6ab9e"), Color("988d83"), Color("ada193")]


static func mesh(what: String, is_low := false) -> Mesh:
	return Blocks.keep("piece %s %s" % [what, is_low], func(): return _make(what, LOW if is_low else HIGH).mesh())


# For a little picture: a door with its leaf in.
static func whole(what: String) -> Mesh:
	if what != "door":
		return mesh(what)
	return Blocks.keep("whole door", func():
		var blocks := _make(what, HIGH)
		blocks.box(Vector3(0.0, DOOR_HIGH / 2.0 + 0.02, 0.0), Vector3(DOOR_WIDE, DOOR_HIGH, 0.07), Paint.BLANKET)
		for y in [0.42, 1.12]:
			blocks.box(Vector3(0.0, y, 0.0), Vector3(DOOR_WIDE - 0.24, 0.46, 0.09), Paint.BLANKET.darkened(0.18))
		blocks.box(Vector3(DOOR_WIDE / 2.0 - 0.1, 0.78, 0.0), Vector3(0.07, 0.07, 0.17), Paint.LAMP)
		return blocks.mesh())


# The part of a door that swings, with its hinge at 0, 0.
static func leaf(is_low := false) -> Mesh:
	return Blocks.keep("leaf %s" % is_low, func():
		var blocks := Blocks.new()
		var high := minf(DOOR_HIGH, LOW) if is_low else DOOR_HIGH
		blocks.box(Vector3(DOOR_WIDE / 2.0, high / 2.0 + 0.02, 0.0), Vector3(DOOR_WIDE, high, 0.07), Paint.BLANKET)
		if not is_low:
			for y in [0.42, 1.12]:
				blocks.box(Vector3(DOOR_WIDE / 2.0, y, 0.0), Vector3(DOOR_WIDE - 0.24, 0.46, 0.09), Paint.BLANKET.darkened(0.18))
			blocks.box(Vector3(DOOR_WIDE - 0.1, 0.78, 0.0), Vector3(0.07, 0.07, 0.17), Paint.LAMP)
		return blocks.mesh())


# Where a door's hinge goes: {at, turn, opens}, which is how far round it goes. way is from 0 to 3: 1 opens to the other side, and
# 2 has its hinge at the other end.
static func hang(edge: Vector2i, way: int) -> Dictionary:
	var stands := standing(edge)
	var is_far := way & 2 != 0
	return {"at": stands * Vector3(DOOR_WIDE / 2.0 * (1.0 if is_far else -1.0), 0.0, 0.0), "turn": stands.basis.get_euler().y + (PI if is_far else 0.0),
		"opens": DOOR_OPENS * (1.0 if (way & 1 != 0) != is_far else -1.0)}


static func standing(at: Vector2i) -> Transform3D:
	var middle := Edges.middle(at)
	return Transform3D(Basis(Vector3.UP, PI / 2.0 if Edges.is_edge(at) and at.x & 1 == 0 else 0.0), Vector3(middle.x, 0.0, middle.y))


static func _make(what: String, high: float) -> Blocks:
	var blocks := Blocks.new()
	var is_cut := high < HIGH
	match what:
		"timber_floor":
			for i in 4:
				blocks.box(Vector3(0.0, 0.03, -0.375 + i * 0.25), Vector3(1.0, 0.06, 0.235), Paint.SLATS if i % 2 == 0 else Paint.SLATS.lerp(Paint.SLATS_SHADE, 0.55))
		"stone_floor":
			blocks.box(Vector3(0.0, 0.02, 0.0), Vector3(1.0, 0.04, 1.0), Paint.STONES[2].darkened(0.12))
			for i in 4:
				blocks.box(Vector3(-0.25 + i % 2 * 0.5, 0.035, -0.25 + i / 2 * 0.5), Vector3(0.46, 0.05, 0.46), PAVING[i])
		"timber_wall":
			# Weatherboards, each leaning out a little over the one below.
			var boards := 2 if is_cut else 9
			var each := high / boards
			for i in boards:
				blocks.box(Vector3(0.0, (i + 0.5) * each, 0.0), Vector3(1.0, each - 0.02, THICK - 0.02 * (i % 2)), BOARDS[i % 2])
			blocks.box(Vector3(0.0, high / 2.0, 0.0), Vector3(1.0, high - 0.02, THICK - 0.05), BOARDS[1].darkened(0.35))
			for x in [-0.5, 0.5]:
				blocks.box(Vector3(x, high / 2.0 + 0.01, 0.0), Vector3(THICK, high + 0.02, THICK), TRIM)
			blocks.box(Vector3(0.0, high, 0.0), Vector3(1.0 + THICK, 0.06, THICK + 0.02), TRIM)
		"stone_wall":
			blocks.box(Vector3(0.0, high / 2.0, 0.0), Vector3(1.0 + THICK, high - 0.02, THICK - 0.02), Paint.STONES[2].darkened(0.2))
			var courses := 2 if is_cut else 8
			var each := high / courses
			for i in courses:
				for j in 3:
					var from := clampf(-0.5 + (j - 0.5 * (i % 2)) * 0.5, -0.5, 0.5)
					var to := clampf(from + (0.25 if i % 2 == 1 and j == 0 else 0.5), -0.5, 0.5)
					if to - from > 0.1:
						blocks.box(Vector3((from + to) / 2.0, (i + 0.5) * each, 0.0), Vector3(to - from - 0.03, each - 0.03, THICK), PAVING[(i * 3 + j) % 4].lightened(0.06))
			blocks.box(Vector3(0.0, high, 0.0), Vector3(1.0 + THICK, 0.06, THICK + 0.02), Paint.STONES[1].lightened(0.15))
		"door":
			for x in [-0.5, 0.5]:
				blocks.box(Vector3(x * (DOOR_WIDE + 1.0) / 2.0, high / 2.0, 0.0), Vector3(0.1 + THICK / 2.0, high, THICK + 0.02), TRIM)
			if not is_cut:
				blocks.box(Vector3(0.0, (DOOR_HIGH + HIGH) / 2.0 + 0.02, 0.0), Vector3(1.0, HIGH - DOOR_HIGH, THICK), BOARDS[0])
				blocks.box(Vector3(0.0, HIGH, 0.0), Vector3(1.0 + THICK, 0.06, THICK + 0.02), TRIM)
				blocks.box(Vector3(0.0, DOOR_HIGH + 0.04, 0.0), Vector3(DOOR_WIDE + 0.1, 0.08, THICK + 0.03), TRIM)
			blocks.box(Vector3(0.0, 0.02, 0.0), Vector3(1.0, 0.05, THICK + 0.06), Paint.TIMBER)
	return blocks
