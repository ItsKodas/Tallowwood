class_name DigLook
extends Node3D

# Digging, seen and heard in the mine's own cells: the corners round the tile I mean, chips and dust off a swing, rock coming down as
# a tile gives way, and breaking into somewhere old. HillLook has the rock itself, and how cracked it is.

const CHIPS := {Hill.ROCK: Color("a08a86"), Hill.CRUMBLY: Color("c79a68"), Hill.HARD: Color("6a6a7c")}
const DUST := {Hill.ROCK: Color("8d7f7d"), Hill.CRUMBLY: Color("b08c66"), Hill.HARD: Color("6a6a7c")}
# Out of somewhere shut up for years, paler than any off the rock.
const HOLLOW_DUST := Color("cfc4b4")
# As high as a pickaxe lands.
const LANDS_AT := 0.85
const MARK := Hands.MARK
# How far off the wall what's marked on it stands.
const MARK_OFF := 0.2

var _hill: HillLook
var _mark := MeshInstance3D.new()


func _init(hill: HillLook) -> void:
	_hill = hill
	var corners := Blocks.new()
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			corners.box(Vector3(x * 0.4, 0.0, z * 0.48), Vector3(0.2, 0.03, 0.05), Color.WHITE)
			corners.box(Vector3(x * 0.48, 0.0, z * 0.4), Vector3(0.05, 0.03, 0.2), Color.WHITE)
	_mark.mesh = corners.mesh()
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://view/mine/mark.gdshader")
	_mark.material_override = paint
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mark.visible = false
	add_child(_mark)


# Marks the tile I mean, on the side I'd hit it from, or on the floor for a lantern to stand on, or nothing. what is as DigHands.meant.
func show_mark(what: Dictionary, is_off := false) -> void:
	_mark.visible = not what.is_empty()
	_hill.mean(what.get("cell", HillLook.NOWHERE))
	if what.is_empty():
		return
	(_mark.material_override as ShaderMaterial).set_shader_parameter("paint", Hands.MARK_OFF if is_off else MARK)
	var middle := Vector2(what.cell) + Vector2.ONE * 0.5
	var high := _hill.high_at(what.cell) if Mine.is_rock(what.cell) else 0.0
	if high < LANDS_AT:
		_mark.transform = Transform3D(Basis.IDENTITY, Vector3(middle.x, high + 0.03, middle.y))
		return
	# On the wall itself, standing up.
	var out := Vector2(what.side)
	var at := middle + out * (0.5 + MARK_OFF)
	var up := Vector3(out.x, 0.0, out.y)
	_mark.transform = Transform3D(Basis(Vector3.UP.cross(up), up, Vector3.UP), Vector3(at.x, LANDS_AT, at.y))


# A swing's landed on a tile from this side.
func hit(cell: Vector2i, side: Vector2i, kind: int, hits: int) -> void:
	if not is_visible_in_tree():
		return
	_hill.jolt(cell)
	var at := _face(cell, side)
	_burst(Sparks.chips(CHIPS.get(kind, CHIPS[Hill.ROCK])), at)
	_burst(Sparks.dust(DUST.get(kind, DUST[Hill.ROCK]), 5, 0.18), at)
	var spot := Vector2(at.x, at.z)
	# It rings lower as it goes, and duller in crumbly rock.
	SlabLook._hear("pick", spot, 0.85, (0.88 if kind == Hill.CRUMBLY else 1.04) - 0.03 * hits)
	if kind == Hill.CRUMBLY:
		SlabLook._hear("crumble", spot, 0.22, 1.5)
	# Near somewhere hollow it sounds it, and dust's shaken out of the cracks, more the nearer it is.
	var near := Mine.hollow_near(cell)
	if near > 0.0:
		SlabLook._hear("hollow", spot, lerpf(0.3, 0.95, near), lerpf(0.95, 0.7, near))
		_burst(Sparks.dust(HOLLOW_DUST, roundi(lerpf(4.0, 14.0, near)), lerpf(0.14, 0.34, near)), at + Vector3.UP * 0.15)


# Nothing came off it: rock that's too hard.
func clang(cell: Vector2i, side: Vector2i) -> void:
	var at := _face(cell, side)
	_burst(Sparks.dust(DUST[Hill.HARD], 3, 0.1), at)
	SlabLook._hear("wedge", Vector2(at.x, at.z), 0.5, 0.7)


# A tile's given way.
func dug(cell: Vector2i, kind: int, breaks_in: int) -> void:
	if not is_visible_in_tree():
		return
	var middle := Vector3(cell.x + 0.5, 0.0, cell.y + 0.5)
	var spot := Vector2(middle.x, middle.z)
	_burst(Sparks.rubble(CHIPS.get(kind, CHIPS[Hill.ROCK]), 16), middle + Vector3.UP * 0.8)
	_burst(Sparks.dust(DUST.get(kind, DUST[Hill.ROCK]), 14, 0.42), middle + Vector3.UP * 0.25)
	SlabLook._hear("crumble", spot, 1.0, 1.15 if kind == Hill.CRUMBLY else 0.95)
	if breaks_in <= 0:
		return
	# The rest of the wall goes with a groan, and the air in there comes out with it.
	SlabLook._hear("groan", spot, 1.0, 0.7)
	SlabLook._hear("crumble", spot, 1.2, 0.6)
	for way: Vector2i in Plot.SIDES:
		var beside := Vector3(way.x, 0.0, way.y) * 0.7
		_burst(Sparks.rubble(CHIPS[Hill.ROCK], 10), middle + beside + Vector3.UP * 1.1)
		_burst(Sparks.dust(DUST[Hill.ROCK], 12, 0.6), middle + beside + Vector3.UP * 0.3)


# Where a swing lands on a tile: on its side, or on the top of one that's cut low.
func _face(cell: Vector2i, side: Vector2i) -> Vector3:
	var middle := Vector2(cell) + Vector2.ONE * 0.5 + Vector2(side) * 0.55
	return Vector3(middle.x, minf(LANDS_AT, _hill.high_at(cell) + 0.1), middle.y)


# Which side of a tile somebody's at, of the ones that are open.
static func side_from(cell: Vector2i, spot: Vector2) -> Vector2i:
	var best := Vector2i.DOWN
	var least := INF
	for way: Vector2i in Plot.SIDES:
		var far := (Vector2(cell + way) + Vector2.ONE * 0.5).distance_to(spot)
		if Mine.is_floor(cell + way) and far < least:
			least = far
			best = way
	return best


func _burst(out: CPUParticles3D, at: Vector3) -> void:
	out.position = at
	add_child(out)
	out.finished.connect(out.queue_free)
	out.emitting = true
