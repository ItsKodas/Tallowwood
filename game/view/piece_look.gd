class_name PieceLook
extends RefCounted

# The pieces of a building, as shapes. A floor's middle is 0, 0. A wall runs along x with its middle at 0, 0, before it's turned.
# TimberLook and StoneLook say what each is made of. Where walls turn, end or meet there's a post, which is a shape by itself.
#
# A piece's shape is one number: how it joins the windows or doors beside it (joins()), which sides of it are inside (IN_LOW and
# IN_HIGH), which version it is (version_of()), whether some
# of its boards have come off (BROKEN), and whether a door or a serving window is in a stone wall (IN_STONE).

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
# How far a frame stands out from the middle of the wall, outside and in.
const FRAME_OUT := 0.15
const FRAME_IN := 0.12
const FRAME_WIDE := 0.1
const DOOR_HIGH := 1.55
const DOOR_OPENS := 1.75
# Not quite square, when a wall meets the hinge end on the side it swings to, so it stops short of the wall.
const DOOR_OPENS_BY_WALL := 1.38
const TRIM := Color("f3e4c8")
# The bits of a shape after joins, which has the first two. It's inside on the side of Edges.sides()[0], the other, or both.
const IN_LOW := 4
const IN_HIGH := 8
const VERSION := 16
const BROKEN := 64
const IN_STONE := 128
# What a post's drawn as, after what it's made of. A slim one goes up the inside of a long wall.
const POST := "_post"
const SLIM := "slim" + POST
# What shows where the shack's floor's gone.
const BEAMS := "beams"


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


static func mesh(what: String, shape := 0, fades := STAYS, is_low := false) -> Mesh:
	return Blocks.keep("piece %s %d %d %s" % [what, shape, fades, is_low], func():
		var paint := Blocks.matte() if fades == STAYS else Blocks.rising(fades == BY_YARD) if is_low else Blocks.falling(fades == BY_YARD)
		var out := _make(what, LOW if is_low else HIGH, shape).mesh(paint, _by(what))
		if "glass" in what and not is_low:
			var pane := Blocks.new().box(Vector3(0.0, (LEDGE + LINTEL) / 2.0, 0.0), Vector3(1.0, LINTEL - LEDGE, 0.02), Color.WHITE).mesh(Blocks.glass(fades != STAYS, fades == BY_YARD))
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, pane.surface_get_arrays(0))
			out.surface_set_material(1, pane.surface_get_material(0))
		return out)


# An old wall's a hair bigger, or its log and a new wall's at the same corner would be drawn in the same place and flicker.
static func _by(what: String) -> Vector3:
	return Vector3(1.004, 1.002, 1.03) if what.ends_with("wall" + OLD) or what.ends_with("window" + OLD) or what == "door" + OLD else Vector3.ONE


# What's left of one that's gone.
static func seen_through(what: String, shape: int) -> Mesh:
	return Blocks.keep("piece seen through %s %d" % [what, shape], func(): return _make(what, HIGH, shape).mesh(Blocks.seen_through()))


# Whether it drops to a low one in front of the room I'm in: walls and windows do. A serving window goes see-through instead, so
# what's being served can still be seen, and a door stays up.
static func drops(what: String) -> bool:
	return what != "door" and what != "serving_window"


# For a little picture: seen from outside, with its posts, and a door with its leaf in.
static func whole(what: String) -> Mesh:
	if Things.PIECES[what].is_floor:
		return mesh(what)
	return Blocks.keep("whole " + what, func():
		var blocks := Blocks.new()
		if what == "door":
			TimberLook.leaf(blocks, DOOR_WIDE, DOOR_HIGH)
			blocks.turn_from(0, Basis.IDENTITY, Vector3(-DOOR_WIDE / 2.0, 0.0, 0.0))
		_shape_in(blocks, what, HIGH, IN_HIGH)
		if what.ends_with("_wall"):
			for x in [-0.5, 0.5]:
				var from := blocks.size()
				_shape_in(blocks, _made_of(what) + POST, HIGH, 0)
				blocks.turn_from(from, Basis.IDENTITY, Vector3(x, 0.0, 0.0))
		return blocks.mesh())


# The part of a door that swings, with its hinge at 0, 0. Half of a double door goes all the way to the middle of it.
static func leaf(is_half := false) -> Mesh:
	return Blocks.keep("leaf %s" % is_half, func():
		var blocks := Blocks.new()
		TimberLook.leaf(blocks, HALF_WIDE if is_half else DOOR_WIDE, DOOR_HIGH)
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


static func _make(what: String, high: float, shape := 0) -> Blocks:
	var out := Blocks.new()
	_shape_in(out, what.trim_suffix(OLD), high, shape)
	return out.tint(TIRED, WEATHERED) if what.ends_with(OLD) else out


static func _shape_in(blocks: Blocks, what: String, high: float, shape: int) -> void:
	var joins := shape & 3
	var version := shape / VERSION & 3
	var is_cut := high < HIGH
	match what:
		"timber_floor":
			TimberLook.floor(blocks, version)
		"stone_floor":
			StoneLook.floor(blocks, version)
		BEAMS:
			TimberLook.beams(blocks)
		"timber" + POST:
			TimberLook.post(blocks, high + 0.05)
		"stone" + POST:
			StoneLook.post(blocks, high + 0.05)
		SLIM:
			for side in [-1.0, 1.0]:
				if _is_in(shape, side):
					blocks.box(Vector3(0.0, high / 2.0, side * 0.09), Vector3(0.12, high, 0.06), TimberLook.LOG)
		"timber_wall", "stone_wall":
			_faces(blocks, what, 0.0, high, shape, version)
			_cap(blocks, what, high, shape)
		"timber_window", "stone_window", "timber_glass_window", "stone_glass_window":
			_opening(blocks, what, high, shape, LEDGE, LINTEL)
			blocks.box(Vector3(0.0, minf(high, LEDGE), 0.0), Vector3(1.0 + (0.0 if joins == 3 else THICK / 2.0), 0.07, THICK + 0.16), TimberLook.FRAME.lightened(0.06))
			if "glass" in what and not is_cut:
				# Four panes, with bars between.
				var middle := (LEDGE + LINTEL) / 2.0
				blocks.box(Vector3(0.0, middle, 0.0), Vector3(0.06, LINTEL - LEDGE, 0.1), TimberLook.FRAME)
				blocks.box(Vector3(0.0, middle, 0.0), Vector3(1.0, 0.05, 0.08), TimberLook.FRAME)
				for i in 2:
					if joins & (1 << i) != 0:
						blocks.box(Vector3(i - 0.5, middle, 0.0), Vector3(0.1, LINTEL - LEDGE, 0.16), TimberLook.FRAME)
		"serving_window":
			# A wide shelf at counter height, and an awning wherever customers could be.
			_opening(blocks, what, high, shape, HATCH_LEDGE, HATCH_LINTEL)
			blocks.box(Vector3(0.0, minf(high, HATCH_LEDGE), 0.0), Vector3(1.0, 0.06, THICK + 0.4), TimberLook.FRAME.lightened(0.06))
			for side in [-1.0, 1.0]:
				if not _is_in(shape, side) and not is_cut:
					TimberLook.awning(blocks, side, HATCH_LINTEL + 0.12, joins)
		"door":
			for i in 2:
				if joins & (1 << i) == 0:
					_through(blocks, shape, (i - 0.5) * 0.9, 0.12, 0.0, minf(high, DOOR_HIGH), TimberLook.FRAME)
			if not is_cut:
				_through(blocks, shape, 0.0, 1.0, DOOR_HIGH, DOOR_HIGH + FRAME_WIDE, TimberLook.FRAME)
				_faces(blocks, what, DOOR_HIGH + FRAME_WIDE, HIGH, shape, -1)
				_cap(blocks, what, high, shape)
			blocks.box(Vector3(0.0, 0.02, 0.0), Vector3(1.0, 0.05, THICK + 0.06), Paint.TIMBER)


# The wall round a window, with a frame. The ledge is the caller's.
static func _opening(blocks: Blocks, what: String, high: float, shape: int, ledge: float, lintel: float) -> void:
	_faces(blocks, what, 0.0, minf(high, ledge), shape, -1)
	if high < HIGH:
		return
	for i in 2:
		# Nothing stands between it and a window that it joins up with.
		if shape & (1 << i) == 0:
			_through(blocks, shape, (i - 0.5) * (1.0 - JAMB), JAMB, ledge, lintel, TimberLook.FRAME)
	_through(blocks, shape, 0.0, 1.0, lintel, lintel + FRAME_WIDE, TimberLook.FRAME)
	_faces(blocks, what, lintel + FRAME_WIDE, HIGH, shape, -1)
	_cap(blocks, what, high, shape)
	# The dark under the ledge.
	for side in [-1.0, 1.0]:
		if not _is_in(shape, side):
			blocks.box(Vector3(0.0, ledge - 0.065, side * 0.07), Vector3(0.96, 0.06, 0.12), TimberLook.LIP)


# Both faces of a wall from low to high, each boards, stones or the lining of a room, with the dark behind them.
static func _faces(blocks: Blocks, what: String, low: float, high: float, shape: int, version: int) -> void:
	if high - low < 0.03:
		return
	var is_stone := _is_stone(what, shape)
	blocks.box(Vector3(0.0, (low + high) / 2.0, 0.0), Vector3(1.0, high - low - 0.01, 0.1), StoneLook.GAP if is_stone else TimberLook.LIP)
	for side in [-1.0, 1.0]:
		if _is_in(shape, side):
			TimberLook.lining(blocks, side, low, high, version, TimberLook.LIMEWASHED if is_stone else TimberLook.LINING)
		elif is_stone:
			StoneLook.stones(blocks, side, low, high, version)
		else:
			TimberLook.boards(blocks, side, low, high, version, shape & BROKEN != 0)


static func _cap(blocks: Blocks, what: String, high: float, shape: int) -> void:
	var at := minf(high, HIGH - 0.02)
	if _is_stone(what, shape):
		StoneLook.cap(blocks, at)
	else:
		TimberLook.cap(blocks, at)


# A bit of frame right through the wall, which stands out more outside than in. x is the middle of it.
static func _through(blocks: Blocks, shape: int, x: float, wide: float, low: float, high: float, color: Color) -> void:
	var from := -FRAME_IN if _is_in(shape, -1.0) else -FRAME_OUT
	var to := FRAME_IN if _is_in(shape, 1.0) else FRAME_OUT
	blocks.box(Vector3(x, (low + high) / 2.0, (from + to) / 2.0), Vector3(wide, high - low, to - from), color)


static func _is_in(shape: int, side: float) -> bool:
	return shape & (IN_LOW if side < 0.0 else IN_HIGH) != 0


static func _is_stone(what: String, shape: int) -> bool:
	return _made_of(what) == "stone" or shape & IN_STONE != 0


# "stone" or "timber".
static func _made_of(what: String) -> String:
	return "stone" if what.begins_with("stone") else "timber"


# The shape of whatever's here. what_at gives what's at any place, or "", for what's beside it. closed is Roofs.closed().
static func shape_of(at: Vector2i, what_at: Callable, closed: Dictionary) -> int:
	var what: String = what_at.call(at)
	if Edges.is_cell(at):
		return version_of(at) * VERSION
	var out := door_joins(at, what_at) if what == "door" else joins(at, what_at) if what.ends_with("_window") else version_of(at) * VERSION
	if _made_of(what) == "timber" and not what.begins_with("timber") and _is_in_stone(at, what_at):
		out += IN_STONE
	var both := Edges.sides(at)
	var floors := both.map(func(cell): return what_at.call(Edges.of_cell(cell)) != "")
	for i in 2:
		# Only one side with a floor is the inside. With one on both it's whichever the weather can't get to, so a verandah's outside.
		if floors[i] and (not floors[1 - i] or closed.has(both[i])):
			out += IN_LOW if i == 0 else IN_HIGH
	return out


# Doors and serving windows only come in timber, but the wall round one goes with whatever it's in: the nearest wall or window along
# from it.
static func _is_in_stone(at: Vector2i, what_at: Callable) -> bool:
	var along := ends_of(at)[1] - at
	for i in range(1, 5):
		for one in [at - along * 2 * i, at + along * 2 * i]:
			var beside: String = what_at.call(one)
			if beside.begins_with("stone") or beside.begins_with("timber"):
				return beside.begins_with("stone")
	return false


# Which version the piece here is: always the one after what's on its left, so boards carry on from one to the next.
static func version_of(at: Vector2i) -> int:
	var is_across := at.y & 1 == 0
	var along := at.x >> 1 if is_across or Edges.is_cell(at) else -(at.y >> 1)
	return posmod(along + (hash(Vector2i(at.y if is_across or Edges.is_cell(at) else at.x, 3 if is_across else 5)) & 0xff), TimberLook.VERSIONS)


# Where walls turn, end or meet, and every second tile inside a long one: [{at, what, shape, is_across, edges}]. pieces is {edge: piece},
# and shape gives the shape of any of them. With ends, only at those corners.
static func posts(pieces: Dictionary, shape: Callable, ends := {}) -> Array:
	var meets := {}
	for edge: Vector2i in pieces:
		for end in ends_of(edge):
			if ends.is_empty() or ends.has(end):
				meets.get_or_add(end, []).append(edge)
	var out := []
	for at: Vector2i in meets:
		var edges: Array = meets[at]
		var made := {}
		for edge in edges:
			made["stone" if _is_stone(pieces[edge].what, shape.call(edge)) else "timber"] = true
		var what := ("stone" if made.has("stone") else "timber") + POST
		var inside := 0
		if edges.size() == 2 and edges[0] + edges[1] == at * 2:
			if made.size() < 2:
				if not edges.all(func(edge): return pieces[edge].what.ends_with("_wall")) or (at.x + at.y) / 2 % 2 != 0:
					continue
				inside = shape.call(edges[0]) & shape.call(edges[1]) & (IN_LOW | IN_HIGH)
				if inside == 0:
					continue
				what = SLIM
		if edges.all(func(edge): return pieces[edge].get("old", false)):
			what += OLD
		out.append({"at": at, "what": what, "shape": inside, "is_across": edges[0].y & 1 == 0, "edges": edges})
	return out


# The corners at the two ends of a wall.
static func ends_of(edge: Vector2i) -> Array[Vector2i]:
	var along := Vector2i.RIGHT if edge.y & 1 == 0 else Vector2i.DOWN
	return [edge - along, edge + along]


# These pieces and any that meet their ends, for posts() of just a few. piece_at gives the piece at an edge, or {}.
static func with_neighbours(edges: Array, piece_at: Callable) -> Dictionary:
	var out := {}
	for edge: Vector2i in edges:
		for end in ends_of(edge):
			for side: Vector2i in Plot.SIDES:
				var piece: Dictionary = piece_at.call(end + side)
				if not piece.is_empty():
					out[end + side] = piece
	return out


static func post_standing(post: Dictionary) -> Transform3D:
	return Transform3D(Basis.IDENTITY if post.is_across else Basis(Vector3.UP, PI / 2.0), Vector3(post.at.x / 2.0, 0.0, post.at.y / 2.0))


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
