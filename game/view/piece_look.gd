class_name PieceLook
extends RefCounted

# The pieces of a building, as shapes. A floor's middle is 0, 0. A wall runs along x with its middle at 0, 0 and its outside
# towards z 0 and below, before it's turned.

const HIGH := 1.9
# How high a wall in front of the room I'm in is cut down to, and how far up a see-through one still gets in the way of the mouse.
const LOW := 0.42
const THICK := Edges.THIN * 2.0
# Where a window starts and stops, and what's left of the wall beside it. The ledge is as high as a counter.
const LEDGE := 0.72
const LINTEL := 1.5
# A serving window's shelf is at counter height.
const HATCH_LEDGE := 1.02
const HATCH_LINTEL := 1.62
const JAMB := 0.12
const DOOR_WIDE := 0.8
# Not quite to the middle, so the two halves don't touch.
const HALF_WIDE := 0.885
# A little thicker than the boards, or both would be drawn in the same place and flicker.
const POST := THICK + 0.04
const DOOR_HIGH := 1.55
const DOOR_OPENS := 1.75
# Not quite square, when a wall meets the hinge end on the side it swings to, so it stops short of the wall.
const DOOR_OPENS_BY_WALL := 1.38
const BOARDS := [Color("d8b489"), Color("cfa97c")]
const TRIM := Color("f3e4c8")
const PAVING := [Color("a79c90"), Color("b6ab9e"), Color("988d83"), Color("ada193")]


# joins is for a window or a door: 1 if there's another on its left, and 2 for its right, as it is before it's turned.
# fades is for the walls between me and wherever I've come into: one of these. A wall or a window drops to a low one as I come in,
# so is_low is the one that comes instead.
const STAYS := 0
const BY_ROOM := 1
const BY_YARD := 2


# The old shack's pieces are drawn as this after their name: the same, but weathered.
const OLD := " old"
# How far their colors go towards a tired grey.
const WEATHERED := 0.55
const TIRED := Color("8a8078")


static func look_of(piece: Dictionary) -> String:
	return piece.what + OLD if piece.get("old", false) else piece.what


static func mesh(what: String, joins := 0, fades := STAYS, is_low := false) -> Mesh:
	return Blocks.keep("piece %s %d %d %s" % [what, joins, fades, is_low], func():
		var paint := Blocks.matte() if fades == STAYS else Blocks.rising(fades == BY_YARD) if is_low else Blocks.falling(fades == BY_YARD)
		var out := _make(what, LOW if is_low else HIGH, joins).mesh(paint, _by(what))
		if "glass" in what and not is_low:
			var pane := Blocks.new().box(Vector3(0.0, (LEDGE + LINTEL) / 2.0, 0.0), Vector3(1.0, LINTEL - LEDGE, 0.02), Color.WHITE).mesh(Blocks.glass(fades != STAYS, fades == BY_YARD))
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, pane.surface_get_arrays(0))
			out.surface_set_material(1, pane.surface_get_material(0))
		return out)


# An old wall's a hair bigger, or its post and a new wall's at the same corner would be drawn in the same place and flicker.
static func _by(what: String) -> Vector3:
	return Vector3(1.004, 1.002, 1.03) if what.ends_with(OLD) and not "floor" in what else Vector3.ONE


# What's left of one that's gone.
static func seen_through(what: String, joins: int) -> Mesh:
	return Blocks.keep("piece seen through %s %d" % [what, joins], func(): return _make(what, HIGH, joins).mesh(Blocks.seen_through()))


# Whether it drops to a low one in front of the room I'm in: walls and windows do. A serving window goes see-through instead, so
# what's being served can still be seen, and a door stays up.
static func drops(what: String) -> bool:
	return what != "door" and what != "serving_window"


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


# The part of a door that swings, with its hinge at 0, 0. Half of a double door goes all the way to the middle of it.
static func leaf(is_half := false) -> Mesh:
	return Blocks.keep("leaf %s" % is_half, func():
		var blocks := Blocks.new()
		var wide := HALF_WIDE if is_half else DOOR_WIDE
		blocks.box(Vector3(wide / 2.0, DOOR_HIGH / 2.0 + 0.02, 0.0), Vector3(wide, DOOR_HIGH, 0.07), Paint.BLANKET)
		for y in [0.42, 1.12]:
			blocks.box(Vector3(wide / 2.0, y, 0.0), Vector3(wide - 0.24, 0.46, 0.09), Paint.BLANKET.darkened(0.18))
		blocks.box(Vector3(wide - 0.1, 0.78, 0.0), Vector3(0.07, 0.07, 0.17), Paint.LAMP)
		return blocks.mesh())


# Where a door's hinge goes: {at, turn, opens}, which is how far round it goes. way is from 0 to 3: 1 opens to the other side, and
# 2 has its hinge at the other end.
# joins is the same as for mesh(), and the hinge of a double door is always on the outside.
static func hang(edge: Vector2i, way: int, joins := 0) -> Dictionary:
	var stands := standing(edge)
	var is_far := way & 2 != 0 if joins == 0 else joins == 1
	return {"at": stands * Vector3(DOOR_WIDE / 2.0 * (1.0 if is_far else -1.0), 0.0, 0.0), "turn": stands.basis.get_euler().y + (PI if is_far else 0.0),
		"opens": DOOR_OPENS * (1.0 if (way & 1 != 0) != is_far else -1.0)}


# The edge that meets a hung door's hinge end, on the side it swings to.
static func beside_hinge(hung: Dictionary) -> Vector2i:
	var corner: Vector3 = hung.at + Basis(Vector3.UP, hung.turn) * Vector3(DOOR_WIDE / 2.0 - 0.5, 0.0, 0.0)
	var swings: Vector3 = Basis(Vector3.UP, hung.turn + signf(hung.opens) * PI / 2.0) * Vector3.RIGHT
	var middle := corner + swings * 0.5
	return Edges.nearest(Vector2(middle.x, middle.z))


# How far a door goes round, given whatever's at the edge beside its hinge.
static func opens_beside(hung: Dictionary, beside: String) -> float:
	return hung.opens if beside == "" else signf(hung.opens) * DOOR_OPENS_BY_WALL


# Fills a serving window's opening, for its shadow.
static func hatch_shade() -> Mesh:
	return Blocks.keep("hatch shade", func():
		var blocks := Blocks.new()
		blocks.box(Vector3(0.0, (HATCH_LEDGE + HATCH_LINTEL) / 2.0, 0.0), Vector3(1.0, HATCH_LINTEL - HATCH_LEDGE + 0.04, 0.04), TRIM)
		return blocks.mesh())


static func standing(at: Vector2i) -> Transform3D:
	var middle := Edges.middle(at)
	return Transform3D(Basis(Vector3.UP, PI / 2.0 if Edges.is_edge(at) and at.x & 1 == 0 else 0.0), Vector3(middle.x, 0.0, middle.y))


static func _make(what: String, high: float, joins := 0) -> Blocks:
	if what.ends_with(OLD):
		return _make(what.trim_suffix(OLD), high, joins).tint(TIRED, WEATHERED)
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
		"timber_wall", "stone_wall":
			_courses(blocks, what, 0.0, high, -0.5, 0.5)
			if what == "timber_wall":
				for x in [-0.5, 0.5]:
					blocks.box(Vector3(x, high / 2.0 + 0.01, 0.0), Vector3(POST, high + 0.02, POST), TRIM)
			else:
				_quoins(blocks, high)
			blocks.box(Vector3(0.0, high, 0.0), Vector3(1.0 + THICK, 0.06, THICK + 0.06), _cap(what))
		"timber_window", "stone_window", "timber_glass_window", "stone_glass_window":
			_courses(blocks, what, 0.0, minf(high, LEDGE), -0.5, 0.5)
			for i in 2:
				var side := -1.0 if i == 0 else 1.0
				if "timber" in what:
					var tall := high if joins & (1 << i) == 0 else minf(high, LEDGE)
					blocks.box(Vector3(side * 0.5, tall / 2.0, 0.0), Vector3(POST, tall, POST), TRIM)
				# Nothing stands between it and a window that it joins up with.
				if joins & (1 << i) == 0 and not is_cut:
					_courses(blocks, what, LEDGE, HIGH, side * 0.5 - (0.0 if side < 0.0 else JAMB), side * 0.5 + (JAMB if side < 0.0 else 0.0))
					blocks.box(Vector3(side * (0.5 - JAMB), (LEDGE + LINTEL) / 2.0, 0.0), Vector3(0.06, LINTEL - LEDGE, THICK + 0.03), _cap(what))
			blocks.box(Vector3(0.0, minf(high, LEDGE), 0.0), Vector3(1.0 + (0.0 if joins == 3 else THICK / 2.0), 0.07, THICK + 0.16), Paint.SLATS)
			if "glass" in what and not is_cut:
				# Four panes, with bars between.
				blocks.box(Vector3(0.0, (LEDGE + LINTEL) / 2.0, 0.0), Vector3(0.05, LINTEL - LEDGE, 0.06), _cap(what))
				blocks.box(Vector3(0.0, (LEDGE + LINTEL) / 2.0, 0.0), Vector3(1.0, 0.05, 0.06), _cap(what))
				for i in 2:
					if joins & (1 << i) != 0:
						blocks.box(Vector3(i - 0.5, (LEDGE + LINTEL) / 2.0, 0.0), Vector3(0.08, LINTEL - LEDGE, 0.08), _cap(what))
			if not is_cut:
				_courses(blocks, what, LINTEL, HIGH, -0.5, 0.5)
				blocks.box(Vector3(0.0, LINTEL, 0.0), Vector3(1.0, 0.07, THICK + 0.03), _cap(what))
				blocks.box(Vector3(0.0, HIGH, 0.0), Vector3(1.0 + THICK, 0.06, THICK + 0.02), _cap(what))
		"serving_window":
			# Weatherboards up to counter height, a wide shelf, and the hatch propped open on both sides.
			_courses(blocks, "timber_wall", 0.0, minf(high, HATCH_LEDGE), -0.5, 0.5)
			for i in 2:
				var side := -1.0 if i == 0 else 1.0
				var tall := high if joins & (1 << i) == 0 else minf(high, HATCH_LEDGE)
				blocks.box(Vector3(side * 0.5, tall / 2.0, 0.0), Vector3(POST, tall, POST), TRIM)
			blocks.box(Vector3(0.0, minf(high, HATCH_LEDGE), 0.0), Vector3(1.0, 0.06, THICK + 0.4), Paint.SLATS)
			if not is_cut:
				_courses(blocks, "timber_wall", HATCH_LINTEL, HIGH, -0.5, 0.5)
				blocks.box(Vector3(0.0, HATCH_LINTEL, 0.0), Vector3(1.0, 0.07, THICK + 0.03), TRIM)
				blocks.box(Vector3(0.0, HIGH, 0.0), Vector3(1.0 + THICK, 0.06, THICK + 0.02), TRIM)
				for z in [-1.0, 1.0]:
					blocks.box(Vector3(0.0, HATCH_LINTEL + 0.06, z * 0.24), Vector3(0.98, 0.04, 0.42), BOARDS[0], Basis(Vector3.RIGHT, -z * 0.35))
		"door":
			for i in 2:
				if joins & (1 << i) == 0:
					blocks.box(Vector3((i - 0.5) * (DOOR_WIDE + 1.0) / 2.0, high / 2.0, 0.0), Vector3(0.1 + THICK / 2.0, high, THICK + 0.02), TRIM)
			if not is_cut:
				blocks.box(Vector3(0.0, (DOOR_HIGH + HIGH) / 2.0 + 0.02, 0.0), Vector3(1.0, HIGH - DOOR_HIGH, THICK), BOARDS[0])
				blocks.box(Vector3(0.0, HIGH, 0.0), Vector3(1.0 + THICK, 0.06, THICK + 0.02), TRIM)
				blocks.box(Vector3(0.0, DOOR_HIGH + 0.04, 0.0), Vector3(DOOR_WIDE + 0.1 if joins == 0 else 1.0, 0.08, THICK + 0.03), TRIM)
			blocks.box(Vector3(0.0, 0.02, 0.0), Vector3(1.0, 0.05, THICK + 0.06), Paint.TIMBER)
	return blocks


# Weatherboards, each leaning out a little over the one below, or rows of stones. It goes from low to high and left to right.
static func _courses(blocks: Blocks, what: String, low: float, high: float, left: float, right: float) -> void:
	var wide := right - left
	var middle := Vector3((left + right) / 2.0, (low + high) / 2.0, 0.0)
	if "timber" in what:
		var boards := maxi(roundi((high - low) / 0.211), 1)
		var each := (high - low) / boards
		for i in boards:
			blocks.box(Vector3(middle.x, low + (i + 0.5) * each, 0.0), Vector3(wide, each - 0.02, THICK - 0.02 * (i % 2)), BOARDS[i % 2])
		blocks.box(middle, Vector3(wide, high - low - 0.02, THICK - 0.05), BOARDS[1].darkened(0.35))
		return
	blocks.box(middle, Vector3(wide, high - low - 0.02, THICK - 0.02), Paint.STONES[2].darkened(0.2))
	var courses := maxi(roundi((high - low) / 0.2375), 1)
	var each := (high - low) / courses
	for i in courses:
		for j in 3:
			var from := clampf(-0.5 + (j - 0.5 * (i % 2)) * 0.5, left, right)
			var to := clampf(-0.5 + (j + 1 - 0.5 * (i % 2)) * 0.5, left, right)
			if to - from > 0.06:
				blocks.box(Vector3((from + to) / 2.0, low + (i + 0.5) * each, 0.0), Vector3(to - from - 0.03, each - 0.03, THICK), PAVING[(i * 3 + j) % 4].lightened(0.06))


# Bigger stones where two walls meet, the same from either of them, so nothing flickers there.
static func _quoins(blocks: Blocks, high: float) -> void:
	var courses := maxi(roundi(high / 0.2375), 1)
	for x in [-0.5, 0.5]:
		for i in courses:
			blocks.box(Vector3(x, (i + 0.5) * high / courses, 0.0), Vector3(POST, high / courses - 0.015, POST), PAVING[i % 4].lightened(0.06))


static func _cap(what: String) -> Color:
	return TRIM if "timber" in what else Paint.STONES[1].lightened(0.15)


# The same for a door, which only ever joins up with one other.
static func door_joins(edge: Vector2i, at: Callable) -> int:
	var other: Variant = Pieces.other_door(edge, func(one): return at.call(one) == "door")
	if other == null:
		return 0
	# Before it's turned, left is towards low x, or high y.
	return 1 if (other.x < edge.x if edge.x & 1 == 1 else other.y > edge.y) else 2


# Which of the windows beside this one it joins up with. at is a function that gives what's at an edge, or "".
static func joins(edge: Vector2i, at: Callable) -> int:
	var along := Vector2i(0, -2) if edge.x & 1 == 0 else Vector2i(2, 0)
	var is_hatch := what_at_is_hatch(at.call(edge))
	var joins_up := func(other: String): return other.ends_with("_window") and what_at_is_hatch(other) == is_hatch
	return (1 if joins_up.call(at.call(edge - along)) else 0) + (2 if joins_up.call(at.call(edge + along)) else 0)


# Serving windows only join up with each other, since their shelf is higher than a window's.
static func what_at_is_hatch(what: String) -> bool:
	return what == "serving_window"
