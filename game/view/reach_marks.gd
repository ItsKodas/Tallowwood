class_name ReachMarks
extends MeshInstance3D

# The line on the ground round what a bench or some storage reaches (StorageReach), while I'm placing it or it's picked out in
# build mode. Out in the open it's a big ring, and in a closed-in building it goes round the building.

const HIGH := 0.075
const THICK := 0.17
# The blue of the spots something's used from, lighter, so it isn't taken for the lines on the road.
const BLUE := Color("8fd0ff")
# Long dashes, so it's never taken for a wall or a path.
const DASH := 0.7
const GAP := 0.5
const TURNS := 14

var _shown := []


func _init() -> void:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = BLUE
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


# reach is what StorageReach.of gives.
func show_for(reach: Dictionary) -> void:
	var now := [reach.round, reach.within, reach.inside]
	if now != _shown:
		_shown = now
		mesh = _mesh(reach)
	visible = mesh != null


static func _mesh(reach: Dictionary) -> ArrayMesh:
	var points := PackedVector3Array()
	if reach.round != null:
		_dash(points, ring(reach.round, reach.within))
	for side: Array in borders(reach.inside):
		_strip(points, side[0], side[1])
	if points.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


# All the way round, this far out from a rectangle, which can be a single spot. The last point's the first again.
static func ring(from: Rect2, within: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var corners := [from.end, Vector2(from.position.x, from.end.y), from.position, Vector2(from.end.x, from.position.y)]
	for i in 4:
		for step in TURNS + 1:
			out.append(corners[i] + Vector2.from_angle(PI / 2.0 * (i + float(step) / TURNS)) * within)
	out.append(out[0])
	return out


# The sides of these tiles with nothing of theirs past them: [[from, to], ...].
static func borders(cells: Dictionary) -> Array:
	var out := []
	for cell: Vector2i in cells:
		var at := Vector2(cell)
		if not cells.has(cell + Vector2i.UP):
			out.append([at, at + Vector2.RIGHT])
		if not cells.has(cell + Vector2i.DOWN):
			out.append([at + Vector2.DOWN, at + Vector2.ONE])
		if not cells.has(cell + Vector2i.LEFT):
			out.append([at, at + Vector2.DOWN])
		if not cells.has(cell + Vector2i.RIGHT):
			out.append([at + Vector2.RIGHT, at + Vector2.ONE])
	return out


static func _dash(points: PackedVector3Array, line: PackedVector2Array) -> void:
	var along := 0.0
	for i in line.size() - 1:
		var far := line[i].distance_to(line[i + 1])
		var done := 0.0
		while done < far - 0.0001:
			var on := fposmod(along, DASH + GAP)
			var is_on := on < DASH
			var step := minf(far - done, maxf((DASH if is_on else DASH + GAP) - on, 0.001))
			if is_on:
				_strip(points, line[i].lerp(line[i + 1], done / far), line[i].lerp(line[i + 1], (done + step) / far))
			done += step
			along += step


static func _strip(points: PackedVector3Array, a: Vector2, b: Vector2) -> void:
	var across := (b - a).normalized().orthogonal() * THICK / 2.0
	var ends := [a + across, a - across, b - across, a + across, b - across, b + across]
	for one: Vector2 in ends:
		points.append(Vector3(one.x, HIGH, one.y))
