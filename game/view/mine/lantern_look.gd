class_name LanternLook
extends Node3D

# The lanterns people have hung in the mine, in its own cells, as state.mine.lanterns has them. One on a wall hangs from a hook, or sits on
# what's left of the wall when that's cut low, so it's never left in the air.

const HANGS_AT := 1.05
# A light's this high whatever its wall's cut to, so turning the camera never changes what's lit.
const LIGHT_HIGH := 0.9
const COLOR := Color(6.4, 4.2, 1.9)
const FRAME := Color("4a4450")
const HOOK := Color("6b6470")
const GLASS := Color("ffdf94")
const HALO := Color("ff9a40") * 0.4
const HALO_WIDE := 1.6
# How big one is.
const SIZE := Vector3(0.28, 0.45, 0.28)
# How far one drops onto its hook as it's hung.
const DROPS := 0.25
const DROPS_IN := 0.16

# A dig this near one may have cut its wall lower.
const CUTS_NEAR := 6.0

# {tile: Node3D}
var _lanterns := {}

static var _frame: Mesh
static var _flame: Mesh


# Every one of them, as it is now and as the rock's cut now.
func arrive(hill: HillLook) -> void:
	for i: int in _lanterns:
		_lanterns[i].queue_free()
	_lanterns.clear()
	var all := Lanterns.all(Session.state)
	for i: int in all:
		_show(i, all[i], hill)


func heard(change: Dictionary, hill: HillLook) -> void:
	if change.field == "hill" and change.has("key"):
		# The wall one's on may have been cut lower by the dig.
		var cell := Hill.cell_of(change.key)
		var all := Lanterns.all(Session.state)
		for i: int in all:
			if Vector2(Hill.cell_of(i) - cell).length() < CUTS_NEAR or change.get("breaks_in", 0) > 0:
				_show(i, all[i], hill)
		return
	if not change.has("key"):
		arrive(hill)
		return
	if change.value == null:
		if _lanterns.has(change.key):
			_lanterns[change.key].queue_free()
			_lanterns.erase(change.key)
	else:
		_show(change.key, change.value, hill)
		var node: Node3D = _lanterns[change.key]
		var there := node.position.y
		node.position.y = there + DROPS
		node.create_tween().tween_property(node, "position:y", there, DROPS_IN).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	SlabLook._hear("put_wood", Lanterns.spot_of(change.key, 0), 0.8, 1.3)


# The lights they give, as LampList wants them.
func lights() -> Array:
	var out := []
	var all := Lanterns.all(Session.state)
	for i: int in all:
		var at := Lanterns.spot_of(i, all[i])
		out.append({"at": Vector3(at.x, LIGHT_HIGH, at.y), "reach": Lanterns.REACH, "color": COLOR})
	return out


func _show(i: int, way: int, hill: HillLook) -> void:
	if _lanterns.has(i):
		_lanterns[i].queue_free()
	if _frame == null:
		_make()
	var node := Node3D.new()
	var at := Lanterns.spot_of(i, way)
	var high := 0.0
	if way != Lanterns.STANDS:
		var out := -Vector2(Plot.SIDES[way - 1])
		var cut := hill.high_at(Lanterns.hangs_on(i, way))
		high = HANGS_AT
		if cut < HANGS_AT + 0.4:
			# On top of what's left of the wall.
			high = cut
			at -= out * 0.42
		else:
			var hook := Blocks.new()
			hook.box(Vector3(-out.x * 0.1, 0.42, -out.y * 0.1), Vector3(0.05 + absf(out.x) * 0.24, 0.05, 0.05 + absf(out.y) * 0.24), HOOK)
			node.add_child(hook.node())
	node.position = Vector3(at.x, high, at.y)
	for mesh: Mesh in [_frame, _flame]:
		var part := MeshInstance3D.new()
		part.mesh = mesh
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(part)
	var halo := Sparks.glow(HALO, HALO_WIDE)
	halo.position.y = 0.2
	node.add_child(halo)
	add_child(node)
	_lanterns[i] = node


# A little iron lantern on its foot, and the lit glass inside it.
static func _make() -> void:
	var blocks := Blocks.new()
	body(blocks, Vector3.ZERO, 1.0)
	_frame = blocks.mesh(Blocks.matte())
	var lit := StandardMaterial3D.new()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lit.vertex_color_use_as_albedo = true
	lit.vertex_color_is_srgb = true
	var glass := Blocks.new()
	_glass(glass, Vector3.ZERO, 1.0)
	_flame = glass.mesh(lit)


# One in someone's hands or a pile, standing at foot and by times as big.
static func whole(blocks: Blocks, foot: Vector3, by: float) -> void:
	body(blocks, foot, by)
	_glass(blocks, foot, by)


static func _glass(blocks: Blocks, foot: Vector3, by: float) -> void:
	blocks.box(foot + Vector3(0.0, 0.2, 0.0) * by, Vector3(0.22, 0.26, 0.22) * by, GLASS)


# Only its iron: a foot, a cap and a ring, with nothing in front of the glass, as bars there only made it look like a pair of eyes.
static func body(blocks: Blocks, foot: Vector3, by: float) -> void:
	blocks.box(foot + Vector3(0.0, 0.035, 0.0) * by, Vector3(0.28, 0.07, 0.28) * by, FRAME)
	blocks.box(foot + Vector3(0.0, 0.36, 0.0) * by, Vector3(0.28, 0.06, 0.28) * by, FRAME)
	blocks.box(foot + Vector3(0.0, 0.42, 0.0) * by, Vector3(0.14, 0.06, 0.14) * by, HOOK)
