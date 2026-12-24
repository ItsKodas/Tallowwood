class_name RoofCover
extends RefCounted

# Shingles, tiles or sheets of copper, laid in rows over the flat slopes of a roof, with a cap along each ridge. RoofLook works
# out the slopes. Rows are measured from the walls, so the rows of two slopes meet at a corner. Anything uneven goes by where it
# is, so it's the same on every PC.
#
# A spot on a slope is (a, d): a along the row, on the map, and d up the slope from the wall as it is on the map, so it's less than 0
# out past the wall.

const ROW := 0.42
const SHINGLE := 0.46
const TILE := 0.36
const SHEET := 0.5
# How far down the slope one sheet goes before the next.
const SHEET_LONG := 1.5
# How thick each is at its lower edge, where it sits on the row below.
const THICK := {"planks": 0.09, "bricks": 0.07, "copper_sheets": 0.02}
# How much lighter or darker one is than the next. Any more on copper and whole sheets jump to another of the screen's few colours.
const VARIES := {"planks": 0.13, "bricks": 0.09, "copper_sheets": 0.03}
const MOSS := Color("8f9c68")
# How many of the shingles have moss, from the lowest row up, and how many of all the rest.
const MOSSY := [0.2, 0.1]
const MOSSY_ABOVE := 0.012
const SEAM := 0.06
# The outlines are made of steps this long. Everything a roof's cut along is on one.
const STEP := 0.1
const NEAR := 0.001


# faces is [[corner, corner, corner]] or with four corners, each flat, and high is how high the roof is at the walls. colors is {tile: color}.
# Gives which way each corner's slope goes down on the map, as the shingles themselves lean every way, or nothing for a cap.
static func lay(on: Blocks, faces: Array, high: float, of: String, colors: Dictionary) -> PackedVector2Array:
	var downs := PackedVector2Array()
	var rises := {}
	for slope in _slopes(faces, high):
		for loop: PackedVector2Array in slope.outlines:
			if of == Roofs.COPPER:
				_sheets(on, slope, loop, high, colors)
			else:
				_rows(on, slope, loop, high, of, colors)
			_find_rises(rises, slope, loop, high)
		_fill(downs, on.size(), -slope.up)
	for line in rises.values():
		for i in line.size():
			for j in i:
				# A ridge has a slope coming up to it from both sides.
				if line[i].out.dot(line[j].out) < 0.0:
					_cap(on, line[i], line[j], of, colors)
	_fill(downs, on.size(), Vector2.ZERO)
	return downs


static func _fill(downs: PackedVector2Array, to: int, down: Vector2) -> void:
	var from := downs.size()
	downs.resize(to)
	for i in range(from, to):
		downs[i] = down


# Every flat slope: {up, along, steep, from, outlines, holes}. up is which way on the map it goes up, and d there is spot.dot(up) + from.
static func _slopes(faces: Array, high: float) -> Array:
	var found := {}
	for face: Array in faces:
		var normal: Vector3 = (face[1] - face[0]).cross(face[2] - face[0])
		if absf(normal.y) < 0.00001:
			continue
		var rise := Vector2(-normal.x, -normal.z) / normal.y
		var steep := rise.length()
		# Flat, or a sliver across a fold. The plain sheet under it shows.
		if steep < 0.01 or minf(absf(rise.x), absf(rise.y)) > 0.01:
			continue
		var up := Vector2(roundf(rise.x / steep), roundf(rise.y / steep))
		var from: float = (face[0].y - high) / steep - Vector2(face[0].x, face[0].z).dot(up)
		var key := Vector4i(int(up.x), int(up.y), roundi(steep * 200.0), roundi(from / STEP))
		if not found.has(key):
			found[key] = {"up": up, "along": Vector2(absf(up.y), absf(up.x)), "steep": steep, "from": roundi(from / STEP) * STEP, "edges": {}}
		var slope: Dictionary = found[key]
		var corners: Array = face.map(func(at): return Vector2i((Vector2(Vector2(at.x, at.z).dot(slope.along), Vector2(at.x, at.z).dot(up) + slope.from) / STEP).round()))
		if (corners[1] - corners[0]).x * (corners[2] - corners[0]).y - (corners[1] - corners[0]).y * (corners[2] - corners[0]).x < 0:
			corners.reverse()
		for i in corners.size():
			_add_edge(slope.edges, corners[i], corners[(i + 1) % corners.size()])
	for slope in found.values():
		_join(slope)
	return found.values()


# One that's there the other way round is between two that join up, so neither's on the outside.
static func _add_edge(edges: Dictionary, a: Vector2i, b: Vector2i) -> void:
	if not edges.erase(Vector4i(b.x, b.y, a.x, a.y)):
		edges[Vector4i(a.x, a.y, b.x, b.y)] = true


# Goes round the outside of all its faces, once the edges between them have gone.
static func _join(slope: Dictionary) -> void:
	# The bits past the walls are smaller, so what's left goes by the smallest step.
	var steps := {}
	for edge: Vector4i in slope.edges:
		var a := Vector2i(edge.x, edge.y)
		var b := Vector2i(edge.z, edge.w)
		var many := maxi(absi(b.x - a.x), absi(b.y - a.y))
		for i in many:
			_add_edge(steps, a + (b - a) * i / many, a + (b - a) * (i + 1) / many)
	var next := {}
	for edge: Vector4i in steps:
		next.get_or_add(Vector2i(edge.x, edge.y), []).append(Vector2i(edge.z, edge.w))
	slope.outlines = []
	slope.holes = []
	while not next.is_empty():
		var first: Vector2i = next.keys()[0]
		var at := first
		var loop: Array[Vector2i] = []
		while next.has(at):
			loop.append(at)
			var to: Vector2i = next[at].pop_back()
			if next[at].is_empty():
				next.erase(at)
			at = to
		var out := PackedVector2Array()
		for i in loop.size():
			var before := loop[i] - loop[i - 1]
			var after := loop[(i + 1) % loop.size()] - loop[i]
			if before.x * after.y != before.y * after.x:
				out.append(Vector2(loop[i]) * STEP)
		if out.size() < 3:
			continue
		(slope.holes if Geometry2D.is_polygon_clockwise(out) else slope.outlines).append(out)


static func _rows(on: Blocks, slope: Dictionary, loop: PackedVector2Array, high: float, of: String, colors: Dictionary) -> void:
	var room := _room(loop)
	var wide := SHINGLE if of == "planks" else TILE
	var is_uneven := of == "planks"
	var which := _name(slope)
	for row in range(floori(room.position.y / ROW + NEAR), ceili(room.end.y / ROW - NEAR)):
		var low := row * ROW
		var top := low + ROW
		if top <= NEAR:
			# Out past the wall there's one row, with a straight edge for a gutter to go along.
			low = -Roofs.EAVES
		var shift := 0.5 * (row & 1)
		for i in range(floori(room.position.x / wide - shift) - 1, ceili(room.end.x / wide - shift) + 1):
			var from := (i + shift) * wide
			var to := from + wide
			var ragged := 0.0
			var lift: float = THICK[of]
			if is_uneven:
				from += _roll(i, row, which) * 0.14
				to += _roll(i + 1, row, which) * 0.14
				lift += _roll(i, row, which + 1) * 0.03
				if row > 0:
					ragged = _roll(i, row, which + 2) * 0.11 - 0.05
			var color: Color = _color_at(slope, (from + to) / 2.0, (low + top) / 2.0, colors) * (1.0 + (_roll(i, row, which + 3) * 2.0 - 1.0) * VARIES[of])
			if of == "planks" and _roll(i, row, which + 4) < (MOSSY[maxi(row + 1, 0)] if row < MOSSY.size() - 1 else MOSSY_ABOVE):
				color = MOSS
			_lay_one(on, slope, loop, Rect2(from, low - ragged, to - from - 0.012, top - low + ragged), lift, high, color)


static func _sheets(on: Blocks, slope: Dictionary, loop: PackedVector2Array, high: float, colors: Dictionary) -> void:
	var room := _room(loop)
	var which := _name(slope)
	for i in range(floori(room.position.x / SHEET), ceili(room.end.x / SHEET)):
		var stagger := 0.5 * (i & 1)
		for row in range(floori(room.position.y / SHEET_LONG - stagger) - 1, ceili(room.end.y / SHEET_LONG - stagger) + 1):
			var low := (row + stagger) * SHEET_LONG
			var much: float = 1.0 + (_roll(i, row, which) * 2.0 - 1.0) * VARIES[Roofs.COPPER]
			# Cut at each tile too, as each has its own age. What's past the wall goes with the tile beside it.
			var from := maxf(low, -Roofs.EAVES)
			while from < low + SHEET_LONG - NEAR:
				var to := minf(floorf(from + NEAR) + 1.0, low + SHEET_LONG)
				var share := 1.0 - (from - low) / SHEET_LONG
				var color := _color_at(slope, (i + 0.5) * SHEET, (from + to) / 2.0, colors)
				_lay_one(on, slope, loop, Rect2(i * SHEET, from, SHEET, to - from), THICK[Roofs.COPPER] * share, high, color * much, from == low or from < 0.0)
				# The raised seam between it and the next, dark on one side and catching the light on the other.
				_lay_one(on, slope, loop, Rect2(i * SHEET - SEAM / 2.0, from, SEAM, to - from), 0.055, high, color * 1.14, true, true)
				from = to


# One shingle, tile or sheet: whatever of this rect is on the slope, thick at its lower edge.
static func _lay_one(on: Blocks, slope: Dictionary, loop: PackedVector2Array, rect: Rect2, lift: float, high: float, color: Color, has_edge := true, is_seam := false) -> void:
	color.a = 1.0
	var whole := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
	var parts: Array[PackedVector2Array] = [whole]
	if _is_by_edge(rect, loop):
		parts = cut(whole, loop)
	elif not Geometry2D.is_point_in_polygon(rect.get_center(), loop):
		return
	for hole in slope.holes:
		if _is_by_edge(rect, hole):
			var left: Array[PackedVector2Array] = []
			for part in parts:
				left.append_array(_tidied(Geometry2D.clip_polygons(part, hole)))
			parts = left
		elif Geometry2D.is_point_in_polygon(rect.get_center(), hole):
			return
	var up: Vector2 = slope.up
	var out := Vector3(-up.x, 0.0, -up.y)
	var lean: float = slope.steep if is_seam else slope.steep - lift / rect.size.y
	var normal := Vector3(-up.x * lean, 1.0, -up.y * lean).normalized()
	for part in parts:
		var corners := []
		for at in part:
			corners.append(_spot(slope, at, high + 0.012 + (lift if is_seam else lift * clampf((rect.end.y - at.y) / rect.size.y, 0.0, 1.0))))
		on.face(corners, normal, color)
		if not has_edge:
			continue
		for i in part.size():
			var a := part[i]
			var b := part[(i + 1) % part.size()]
			var is_low := absf(a.y - rect.position.y) < NEAR and absf(b.y - rect.position.y) < NEAR
			if is_low or is_seam and absf(a.x - b.x) < NEAR:
				var down := Vector3.DOWN * (lift + 0.03)
				var side := out if is_low else Vector3(slope.along.x, 0.0, slope.along.y) * signf(a.x - rect.get_center().x)
				on.face([corners[i], corners[(i + 1) % part.size()], corners[(i + 1) % part.size()] + down, corners[i] + down], side, color.darkened(0.5) if is_low else color.darkened(0.3))


# Where the slope stops going up, by the line it's on: those are ridges, if another comes up to meet it.
static func _find_rises(rises: Dictionary, slope: Dictionary, loop: PackedVector2Array, high: float) -> void:
	for i in loop.size():
		var a := loop[i]
		var b := loop[(i + 1) % loop.size()]
		# Its outside is on the right, going round.
		var side := Vector2(b.y - a.y, a.x - b.x).normalized()
		if side.y < 0.1:
			continue
		var p := _spot(slope, a, high)
		var q := _spot(slope, b, high)
		var way := Vector2(q.x - p.x, q.z - p.z).normalized()
		if way.x < -0.01 or absf(way.x) <= 0.01 and way.y < 0.0:
			way = -way
		var off := way.orthogonal().dot(Vector2(p.x, p.z))
		var out: Vector2 = slope.along * side.x + slope.up * side.y
		rises.get_or_add(Vector3i(roundi(way.x * 10.0), roundi(way.y * 10.0), roundi(off * 50.0)), []).append({"p": p, "q": q, "way": way, "out": out})


# The row of caps along a ridge, over as much of it as both slopes reach.
static func _cap(on: Blocks, one: Dictionary, other: Dictionary, of: String, colors: Dictionary) -> void:
	var way: Vector2 = one.way
	var along := func(at: Vector3) -> float: return Vector2(at.x, at.z).dot(way)
	var from := maxf(minf(along.call(one.p), along.call(one.q)), minf(along.call(other.p), along.call(other.q)))
	var to := minf(maxf(along.call(one.p), along.call(one.q)), maxf(along.call(other.p), along.call(other.q)))
	if to - from < 0.05:
		return
	var p := _at_along(one, way, from)
	var q := _at_along(one, way, to)
	# The top of the wall's a fold as well, with the slope past it, but that's lower on one side.
	if p.distance_to(_at_along(other, way, from)) > 0.05:
		return
	var many := maxi(roundi(p.distance_to(q) / ROW), 1)
	var turn := Basis.looking_at((q - p).normalized(), Vector3.UP)
	var long := p.distance_to(q) / many
	for i in many:
		var at := p.lerp(q, (i + 0.5) / many)
		var color := _nearest_color(Vector2(at.x, at.z), colors) * (1.16 - 0.12 * (i % 2))
		color.a = 1.0
		if of == "bricks":
			on.tube(at + turn * Vector3(0.0, 0.0, long / 2.0) - Vector3.UP * 0.01, long - 0.015, 0.15 - 0.012 * (i % 2), 0.15 - 0.012 * (i % 2), color, 8, turn * Basis(Vector3.RIGHT, -PI / 2.0))
		elif of == Roofs.COPPER:
			on.box(at + Vector3.UP * 0.045, Vector3(0.15, 0.09, long), color, turn)
		else:
			on.box(at + Vector3.UP * (0.05 + 0.012 * (i % 2)), Vector3(0.26, 0.12, long - 0.01), color, turn)


static func _at_along(line: Dictionary, way: Vector2, much: float) -> Vector3:
	var a := Vector2(line.p.x, line.p.z).dot(way)
	var b := Vector2(line.q.x, line.q.z).dot(way)
	return line.p.lerp(line.q, (much - a) / (b - a))


static func _spot(slope: Dictionary, at: Vector2, high: float) -> Vector3:
	var on_map: Vector2 = slope.along * at.x + slope.up * (at.y - slope.from)
	return Vector3(on_map.x, high + at.y * slope.steep, on_map.y)


static func _color_at(slope: Dictionary, a: float, d: float, colors: Dictionary) -> Color:
	return _nearest_color(slope.along * a + slope.up * (d - slope.from), colors)


# The colour of the tile here, or past the walls the one beside it.
static func _nearest_color(at: Vector2, colors: Dictionary) -> Color:
	var cell := Vector2i(at.floor())
	if colors.has(cell):
		return colors[cell]
	for off in [Vector2(0.45, 0.0), Vector2(-0.45, 0.0), Vector2(0.0, 0.45), Vector2(0.0, -0.45), Vector2(0.45, 0.45), Vector2(-0.45, 0.45), Vector2(0.45, -0.45), Vector2(-0.45, -0.45)]:
		cell = Vector2i((at + off).floor())
		if colors.has(cell):
			return colors[cell]
	return colors.values()[0]


# Where two flat shapes overlap.
static func cut(one: PackedVector2Array, other: PackedVector2Array) -> Array[PackedVector2Array]:
	return _tidied(Geometry2D.intersect_polygons(one, other))


# Without the corners that aren't really corners, because Blocks goes by the first three for which way a face faces.
static func _tidied(parts: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for part in parts:
		var tidy := PackedVector2Array()
		for i in part.size():
			var from: Vector2 = part[i] - (tidy[-1] if not tidy.is_empty() else part[-1])
			if from.length() > NEAR and absf(from.normalized().cross((part[(i + 1) % part.size()] - part[i]).normalized())) > 0.01:
				tidy.append(part[i])
		if tidy.size() > 2:
			out.append(tidy)
	return out


static func _is_by_edge(rect: Rect2, loop: PackedVector2Array) -> bool:
	for i in loop.size():
		var a := loop[i - 1]
		var b := loop[i]
		if maxf(a.x, b.x) >= rect.position.x and minf(a.x, b.x) <= rect.end.x and maxf(a.y, b.y) >= rect.position.y and minf(a.y, b.y) <= rect.end.y:
			return true
	return false


static func _room(loop: PackedVector2Array) -> Rect2:
	var out := Rect2(loop[0], Vector2.ZERO)
	for at in loop:
		out = out.expand(at)
	return out


# A number for a slope, so two with the same rows don't have the same shingles.
static func _name(slope: Dictionary) -> int:
	return (roundi(slope.from) * 4 + int(slope.up.x) + int(slope.up.y) * 2) * 8


# From 0 to 1, always the same for the same numbers.
static func _roll(a: int, b: int, c: int) -> float:
	return (hash(Vector3i(a, b, c)) & 0xffff) / 65535.0
