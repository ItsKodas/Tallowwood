class_name Gutters
extends RefCounted

# Where the rain goes off a roof. One that isn't joined to the tank drips all along its low edges onto the ground. One that's joined by
# pipe has a gutter along each of them, and one downpipe, as near as it can be to the pipe. A flat one has no low edge, so it has a spout
# through its front, that pours on the ground or into the downpipe. It's all worked out from the roof and the pipes, so nothing's saved.
# RoofLook says where the edges are, and Houses draws these with the roof they're on.

# How far a gutter sticks out past the edge, and how deep it is. Any further and those of two roofs a tile apart would meet.
const WIDE := 0.08
const DEEP := 0.13
const THIN := 0.03
# How far out from the wall a downpipe stands, how thick it is, and how far under the gutter it's back at the wall.
const STANDS := 0.2
const PIPE := 0.12
const ELBOW := 0.42
# How high a flat roof's spout is, and how far it comes out past the wall.
const SPOUT_HIGH := RoofLook.BASE + 0.04
const SPOUT_LONG := 0.42
const ZINC := Color("a9aeb0")
const ZINC_DARK := Color("595f66")
# No gutter's shorter than this, as in a notch one tile wide.
const LEAST := 0.5
# What the water in roof_water.gdshader is doing, as UV2.x.
const DRIPS := 0.0
const LANDS := 1.0
const RUNS := 2.0
const POURS := 3.0
const BURSTS := 4.0
# How wide the strip is that drips land in.
const LANDS_WIDE := 0.24
const POUR_WIDE := 0.13


# Each side of these roofs a downpipe can go down, as [{roof, at, out, edge}]: at is on the wall, between two tiles, so it's never over a
# window, and edge is the low edge it's on, or -1 for a flat one. roofs is [{cells, what, edges}].
static func _places(roofs: Array, walls: Dictionary) -> Array:
	var out := []
	for i in roofs.size():
		if roofs[i].what == "flat":
			for run in _sides(roofs[i].cells, roofs):
				for far in range(1, run.many) if run.many > 1 else [0, 1]:
					out.append({"roof": i, "at": run.from + run.along * far, "out": run.out, "edge": -1})
			continue
		for j in roofs[i].edges.size():
			var edge: Dictionary = roofs[i].edges[j]
			var along: Vector2 = (edge.to - edge.from).normalized()
			var from: float = edge.from.dot(along)
			for far in range(ceili(from + 0.01), floori(edge.to.dot(along) - 0.01) + 1):
				out.append({"roof": i, "at": edge.from + along * (far - from) - edge.out * Roofs.EAVES, "out": edge.out, "edge": j})
	# Not down the middle of a double door.
	var clear := out.filter(func(place): return not _is_door(walls, place, 0.5) or not _is_door(walls, place, -0.5))
	return out if clear.is_empty() else clear


static func _is_door(walls: Dictionary, place: Dictionary, off: float) -> bool:
	var middle: Vector2 = place.at + Vector2(absf(place.out.y), absf(place.out.x)) * off
	var inner := Vector2i((middle - place.out * 0.5).floor())
	return walls.get(Edges.between(inner, inner + Vector2i(place.out)), {}).get("what", "") == "door"


# The straight sides of a flat roof with no other roof past them: {from, along, out, many}.
static func _sides(cells: Dictionary, roofs: Array) -> Array:
	var out := []
	for side in Plot.SIDES:
		var along := Vector2i(absi(side.y), absi(side.x))
		var is_edge := func(cell: Vector2i) -> bool: return cells.has(cell) and not roofs.any(func(roof): return roof.cells.has(cell + side))
		for cell: Vector2i in cells:
			if not is_edge.call(cell) or is_edge.call(cell - along):
				continue
			var many := 1
			while is_edge.call(cell + along * many):
				many += 1
			out.append({"from": Vector2(cell) + Vector2(maxi(side.x, 0), maxi(side.y, 0)), "along": Vector2(along), "out": Vector2(side), "many": many})
	return out


# Where the downpipe of these roofs goes, which catch as one: as in _places(), or {} if there's nowhere. pipes is {tile: true} for
# every joined pipe that's touching them.
static func downpipe(roofs: Array, pipes: Dictionary, walls: Dictionary) -> Dictionary:
	var best := {}
	var least := INF
	# A pipe under the floor is only used when there's none outside.
	var outside := pipes.keys().filter(func(cell): return not roofs.any(func(roof): return roof.cells.has(cell)))
	var spots := (pipes.keys() if outside.is_empty() else outside).map(func(cell): return Vector2(cell) + Vector2.ONE * 0.5)
	for place in _places(roofs, walls):
		for spot in spots:
			var far: float = (place.at + place.out * 0.5).distance_to(spot)
			# The same on every PC, whichever comes first.
			if far < least - 0.001 or far < least + 0.001 and [place.at.y, place.at.x, place.out.y, place.out.x] < [best.at.y, best.at.x, best.out.y, best.out.x]:
				least = far
				best = place
	return best


# The spout of a flat roof that isn't joined: about halfway along the longest of its ends, so it doesn't pour on whoever's at the front,
# and not beside a door if there's anywhere else. roofs is it and all those it's up against, or it could pour into the one next door.
static func spout(roof: Dictionary, roofs: Array, walls: Dictionary) -> Dictionary:
	var longest := {}
	for run in _sides(roof.cells, roofs):
		var good: float = run.many + (1000.0 if run.out.x > 0.5 else 0.0)
		if longest.is_empty() or good > longest.good:
			longest = run.merged({"good": good})
	if longest.is_empty():
		return {}
	var places := range(longest.many + 1).map(func(far): return {"at": longest.from + longest.along * far, "out": longest.out, "edge": -1})
	var off := func(place: Dictionary) -> float: return absf((place.at - longest.from).dot(longest.along) - longest.many / 2.0) \
		+ (100.0 if _is_door(walls, place, 0.5) or _is_door(walls, place, -0.5) else 0.0)
	return places.reduce(func(best, place): return place if off.call(place) < off.call(best) else best)


# What's on one roof: {metal, water}, two meshes. down is where its downpipe or its spout is, or {}, and to is where the downpipe is
# that its water ends up in, which may be on the roof next to it.
static func make(roof: Dictionary, is_joined: bool, down: Dictionary, to := Vector2.ZERO) -> Dictionary:
	var metal := Blocks.new()
	var water := RainMesh.new()
	if is_joined:
		for i in roof.edges.size():
			if roof.edges[i].from.distance_to(roof.edges[i].to) >= LEAST:
				_gutter(metal, water, roof.edges, i, to, down.get("edge", -1) == i)
	else:
		for edge in roof.edges:
			_drips(water, edge)
	if not down.is_empty():
		if down.edge < 0:
			_spout(metal, water, down, is_joined)
		else:
			_downpipe(metal, water, _up(down.at + down.out * (Roofs.EAVES + WIDE / 2.0), roof.edges[down.edge].high - DEEP), down)
	return {"metal": metal.mesh(Blocks.gutters()), "water": water.mesh()}


static func _up(at: Vector2, high: float) -> Vector3:
	return Vector3(at.x, high, at.y)


# Whether another low edge meets this end of one, going round an outside corner, so their gutters join up.
static func _turns_at(edges: Array, one: Dictionary, end: Vector2) -> bool:
	return edges.any(func(other): return absf(other.out.dot(one.out)) < 0.1 and (other.from.distance_to(end) < 0.05 or other.to.distance_to(end) < 0.05) \
		and other.out.dot((end - (one.from + one.to) / 2.0)) > 0.0)


static func _gutter(metal: Blocks, water: RainMesh, edges: Array, which: int, goes_to: Vector2, has_downpipe: bool) -> void:
	var edge: Dictionary = edges[which]
	var along: Vector2 = (edge.to - edge.from).normalized()
	var from: Vector2 = edge.from - along * (WIDE if _turns_at(edges, edge, edge.from) else 0.0)
	var to: Vector2 = edge.to + along * (WIDE if _turns_at(edges, edge, edge.to) else 0.0)
	var long := from.distance_to(to)
	var middle := (from + to) / 2.0
	var ways := Vector3(absf(along.x), 0.0, absf(along.y))
	var sides := Vector3(absf(edge.out.x), 0.0, absf(edge.out.y))
	var high: float = edge.high - 0.02
	metal.box(_up(middle + edge.out * WIDE / 2.0, high - DEEP + THIN / 2.0), ways * long + sides * WIDE + Vector3.UP * THIN, ZINC_DARK)
	metal.box(_up(middle + edge.out * (WIDE - THIN / 2.0), high - DEEP / 2.0), ways * long + sides * THIN + Vector3.UP * DEEP, ZINC)
	for end in [from + along * THIN / 2.0, to - along * THIN / 2.0]:
		metal.box(_up(end + edge.out * WIDE / 2.0, high - DEEP / 2.0), ways * THIN + sides * WIDE + Vector3.UP * DEEP, ZINC)
	# A bracket every other tile.
	for i in range(1, floori(long / 2.0) + 1):
		metal.box(_up(from + along * (i * long / (floori(long / 2.0) + 1)) + edge.out * (WIDE + 0.005), high - DEEP / 2.0), ways * 0.05 + sides * 0.02 + Vector3.UP * (DEEP + 0.02), ZINC_DARK)
	# The water in it runs to the downpipe, or on another side to the end that's nearer to it.
	var stop: float = clampf((goes_to - from).dot(along), 0.0, long) if has_downpipe else long if to.distance_to(goes_to) < from.distance_to(goes_to) else 0.0
	for part in [[0.0, stop], [long, stop]]:
		if absf(part[0] - part[1]) > 0.05:
			var a: Vector2 = from + along * part[0] + edge.out * WIDE * 0.45
			var b: Vector2 = from + along * part[1] + edge.out * WIDE * 0.45
			water.strip(_up(a, high - 0.05), _up(b, high - 0.05), sides * WIDE * 0.7, RUNS)


# From the gutter back to the wall, and down it into the ground.
static func _downpipe(metal: Blocks, water: RainMesh, from: Vector3, down: Dictionary) -> void:
	var foot := _up(down.at + down.out * STANDS, 0.0)
	var bend := foot + Vector3.UP * (from.y - ELBOW)
	var neck := from + Vector3.DOWN * 0.07
	var out := Vector3(down.out.x, 0.0, down.out.y)
	var ways := Vector3(absf(down.out.y), 0.0, absf(down.out.x))
	metal.box((from + neck) / 2.0, Vector3(PIPE + 0.03, 0.1, PIPE + 0.03), ZINC_DARK)
	metal.box((neck + bend) / 2.0, Vector3(PIPE, PIPE, neck.distance_to(bend) + 0.06), ZINC, Basis.looking_at((bend - neck).normalized(), ways))
	metal.box((bend + foot) / 2.0, Vector3(PIPE, bend.y, PIPE), ZINC)
	for share in [0.3, 0.72]:
		metal.box(foot + Vector3.UP * bend.y * share, Vector3(PIPE + 0.03, 0.05, PIPE + 0.03), ZINC_DARK)
	metal.box(foot + Vector3.UP * 0.04, Vector3(0.2, 0.08, 0.2), ZINC_DARK)
	# A glint of it going down inside.
	water.strip(bend + out * (PIPE / 2.0 + 0.012), foot + out * (PIPE / 2.0 + 0.012) + Vector3.UP * 0.08, ways * PIPE * 0.5, RUNS)


static func _spout(metal: Blocks, water: RainMesh, down: Dictionary, is_joined: bool) -> void:
	var out := Vector3(down.out.x, 0.0, down.out.y)
	var ways := Vector3(absf(down.out.y), 0.0, absf(down.out.x))
	var sides := out.abs()
	var end := _up(down.at + down.out * SPOUT_LONG, SPOUT_HIGH)
	var middle := _up(down.at + down.out * (SPOUT_LONG / 2.0 - 0.05), SPOUT_HIGH)
	metal.box(middle + Vector3.DOWN * 0.05, sides * (SPOUT_LONG + 0.1) + ways * 0.22 + Vector3.UP * THIN, ZINC_DARK)
	for side in [-1.0, 1.0]:
		metal.box(middle + ways * side * 0.1, sides * (SPOUT_LONG + 0.1) + ways * THIN + Vector3.UP * 0.12, ZINC)
	water.strip(_up(down.at + down.out * 0.08, SPOUT_HIGH - 0.02), end + Vector3.DOWN * 0.02, ways * 0.15, RUNS)
	if is_joined:
		# Into a box at the top of the downpipe.
		var box := end + Vector3.DOWN * 0.2 - out * 0.02
		metal.box(box, Vector3(0.24, 0.18, 0.24), ZINC)
		metal.box(box + Vector3.UP * 0.09, Vector3(0.28, 0.04, 0.28), ZINC_DARK)
		_downpipe(metal, water, box + Vector3.DOWN * 0.08, down)
	else:
		pour(water, end + Vector3.DOWN * 0.04, out, ways)


# Water falling from a spout to the ground, and where it lands.
static func pour(water: RainMesh, from: Vector3, out: Vector3, ways: Vector3) -> void:
	var foot := Vector3(from.x, 0.03, from.z) + out * 0.14
	water.fall(from, foot, ways * POUR_WIDE, POURS)
	# Across the first, so there's as much of it from the side.
	water.fall(from, foot, out * POUR_WIDE * 0.7, POURS)
	water.burst(foot)


static func _drips(water: RainMesh, edge: Dictionary) -> void:
	var from := _up(edge.from, edge.high - 0.04)
	var to := _up(edge.to, edge.high - 0.04)
	water.curtain(from, to, Vector3(edge.out.x, 0.0, edge.out.y))


# The water itself, for roof_water.gdshader. UV is where on it a corner is, in tiles, and UV2 is what it's doing and how high it falls from.
class RainMesh:
	var _points := PackedVector3Array()
	var _uvs := PackedVector2Array()
	var _kinds := PackedVector2Array()

	func _quad(corners: Array, uvs: Array, kind: float, high := 0.0) -> void:
		for i in [0, 1, 2, 0, 2, 3]:
			_points.append(corners[i])
			_uvs.append(uvs[i])
			_kinds.append(Vector2(kind, high))

	# Running from one end to the other, across being how wide it is and which way.
	func strip(from: Vector3, to: Vector3, across: Vector3, kind: float) -> void:
		var long := from.distance_to(to)
		var half := across / 2.0
		_quad([from - half, to - half, to + half, from + half], [Vector2.ZERO, Vector2(long, 0.0), Vector2(long, 1.0), Vector2(0.0, 1.0)], kind)

	func fall(from: Vector3, to: Vector3, across: Vector3, kind: float) -> void:
		strip(from, to, across, kind)

	func curtain(from: Vector3, to: Vector3, out: Vector3) -> void:
		var long := from.distance_to(to)
		# Each edge's drops start somewhere of their own.
		var at := fposmod(from.x * 3.7 + from.z * 5.3 + out.x * 11.0, 97.0)
		var low := Vector3.DOWN * from.y
		_quad([from, to, to + low, from + low], [Vector2(at, from.y), Vector2(at + long, from.y), Vector2(at + long, 0.0), Vector2(at, 0.0)], DRIPS, from.y)
		var near := low + Vector3.UP * 0.03 - out * LANDS_WIDE / 2.0
		var far := near + out * LANDS_WIDE
		_quad([from + near, to + near, to + far, from + far], [Vector2(at, 0.0), Vector2(at + long, 0.0), Vector2(at + long, LANDS_WIDE), Vector2(at, LANDS_WIDE)], LANDS, from.y)

	func burst(at: Vector3) -> void:
		var wide := 0.3
		var corners := [Vector2(-wide, -wide), Vector2(wide, -wide), Vector2(wide, wide), Vector2(-wide, wide)]
		_quad(corners.map(func(corner): return at + Vector3(corner.x, 0.0, corner.y)), corners, BURSTS)

	func mesh() -> ArrayMesh:
		var out := ArrayMesh.new()
		if _points.is_empty():
			return out
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _points
		arrays[Mesh.ARRAY_TEX_UV] = _uvs
		arrays[Mesh.ARRAY_TEX_UV2] = _kinds
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(0, Blocks.roof_water())
		return out
