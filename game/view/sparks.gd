class_name Sparks
extends RefCounted

# Small moving things made of little cubes: flames, embers, smoke, steam and chips. And the soft glow around a light.

const SMOKE := "smoke"
const SMOKE_LIFTS := 0.05


static func flames(width: float) -> CPUParticles3D:
	var out := _cubes(26, 0.55, 0.26, width)
	out.direction = Vector3.UP
	out.spread = 8.0
	out.initial_velocity_min = 0.9
	out.initial_velocity_max = 1.9
	out.color_ramp = _ramp([Color("fff3c4"), Color("fdd97a"), Color("f58f34"), Color("c4432b", 0.0)])
	return out


static func embers(width: float) -> CPUParticles3D:
	var out := _cubes(7, 1.3, 0.07, width)
	out.direction = Vector3.UP
	out.spread = 25.0
	out.initial_velocity_min = 0.5
	out.initial_velocity_max = 1.1
	out.color_ramp = _ramp([Color("fdd97a"), Color("f58f34"), Color("c4432b", 0.0)])
	return out


# Grey and slow, drifting off with the breeze, from a barbecue. Breeze has it lean the way the wind blows.
static func smoke(width: float) -> CPUParticles3D:
	var out := _cubes(16, 2.6, 0.16, width)
	out.direction = Vector3.UP
	out.spread = 12.0
	out.initial_velocity_min = 0.3
	out.initial_velocity_max = 0.6
	out.gravity = Vector3(0.14, SMOKE_LIFTS, 0.06)
	out.add_to_group(SMOKE)
	out.scale_amount_curve = _curve(0.6, 1.7)
	out.color_ramp = _ramp([Color(0.86, 0.85, 0.83, 0.75), Color(0.74, 0.74, 0.76, 0.4), Color(0.7, 0.7, 0.72, 0.0)])
	return out


# Pale and see-through, a few at a time, rising slowly off hot food.
static func steam(width: float) -> CPUParticles3D:
	var out := _cubes(6, 2.0, 0.1, width)
	out.direction = Vector3.UP
	out.spread = 6.0
	out.initial_velocity_min = 0.18
	out.initial_velocity_max = 0.32
	out.scale_amount_curve = _curve(0.8, 1.5)
	out.color_ramp = _ramp([Color(0.97, 0.96, 0.94, 0.0), Color(0.97, 0.96, 0.94, 0.65), Color(0.93, 0.93, 0.95, 0.0)])
	return out


# Off whatever's just been hit, once.
static func chips(color: Color) -> CPUParticles3D:
	var out := _cubes(9, 0.5, 0.12, 0.12)
	out.one_shot = true
	out.explosiveness = 1.0
	out.direction = Vector3.UP
	out.spread = 60.0
	out.gravity = Vector3.DOWN * 9.0
	out.initial_velocity_min = 1.6
	out.initial_velocity_max = 3.2
	out.color = color
	return out


# Puffed out all round where rock's been hit or come down, once, and hanging a moment before it's gone.
static func dust(color: Color, many: int, width: float) -> CPUParticles3D:
	var out := _cubes(many, 0.75, 0.15, width)
	out.one_shot = true
	out.explosiveness = 0.95
	out.direction = Vector3.UP
	out.spread = 85.0
	out.initial_velocity_min = 0.3
	out.initial_velocity_max = 0.9
	out.damping_min = 0.8
	out.damping_max = 1.2
	out.scale_amount_curve = _curve(0.7, 1.5)
	out.color_ramp = _ramp([Color(color, 0.7), Color(color, 0.45), Color(color, 0.0)])
	return out


# Behind the wheels of something on dirt, for as long as it's rolling: low, and gone in a moment.
static func kicked_up(color: Color, width: float) -> CPUParticles3D:
	var out := dust(color, 16, width)
	out.one_shot = false
	out.explosiveness = 0.0
	out.scale_amount_min = 1.2
	out.scale_amount_max = 1.9
	return out


# A thin stream of grit running down a wall, till it's told to stop.
static func trickle(color: Color) -> CPUParticles3D:
	var out := _cubes(8, 0.55, 0.1, 0.05)
	out.direction = Vector3.DOWN
	out.spread = 4.0
	out.gravity = Vector3.DOWN * 7.0
	out.initial_velocity_min = 0.4
	out.initial_velocity_max = 0.8
	out.scale_amount_curve = _curve(1.0, 0.8)
	out.color_initial_ramp = _ramp([color.darkened(0.2), color, color.lightened(0.15)])
	return out


# Lumps of rock coming down, once, from as high as they start to the floor and out of sight under it.
static func rubble(color: Color, many: int) -> CPUParticles3D:
	var out := _cubes(many, 0.65, 0.24, 0.38)
	out.emission_box_extents = Vector3(0.38, 0.55, 0.38)
	out.one_shot = true
	out.explosiveness = 0.9
	out.direction = Vector3.UP
	out.spread = 70.0
	out.gravity = Vector3.DOWN * 9.0
	out.initial_velocity_min = 0.2
	out.initial_velocity_max = 1.3
	out.scale_amount_min = 0.5
	out.scale_amount_curve = _curve(1.0, 0.8)
	out.color_initial_ramp = _ramp([color.darkened(0.25), color, color.lightened(0.12)])
	return out


# One that stays put, for FirstLook. Particles take a few frames to turn up, so they can't be drawn right away.
static func still() -> MultiMeshInstance3D:
	var out := MultiMeshInstance3D.new()
	out.multimesh = MultiMesh.new()
	out.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	out.multimesh.use_colors = true
	out.multimesh.use_custom_data = true
	out.multimesh.mesh = _cube(0.2)
	out.multimesh.instance_count = 1
	out.multimesh.set_instance_color(0, Color.WHITE)
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


# A round patch of light that faces the camera, in three hard rings. It draws over everything, treetops too.
static func glow(color: Color, size: float) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = QuadMesh.new()
	(out.mesh as QuadMesh).size = Vector2.ONE * size
	out.material_override = Blocks.keep("glow %s" % color, _glowing.bind(color))
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.layers = 1 << (StopPicture.NOT_AT_MIDDAY - 1)
	return out


static func _cubes(amount: int, seconds: float, size: float, width: float) -> CPUParticles3D:
	var out := CPUParticles3D.new()
	out.mesh = _cube(size)
	out.amount = amount
	out.lifetime = seconds
	out.gravity = Vector3.ZERO
	out.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	out.emission_box_extents = Vector3(width, 0.02, width)
	out.scale_amount_curve = _curve(1.0, 0.25)
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.emitting = false
	return out


static func _cube(size: float) -> BoxMesh:
	var out := BoxMesh.new()
	out.size = Vector3.ONE * size
	out.material = Blocks.keep("see-through", Blocks._painted.bind(preload("res://view/sparks.gdshader")))
	return out


static func _glowing(color: Color) -> StandardMaterial3D:
	var out := StandardMaterial3D.new()
	out.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	out.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	out.albedo_texture = _round_fade()
	out.albedo_color = color
	out.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	out.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	out.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	out.no_depth_test = true
	out.render_priority = 10
	return out


# Three hard rings, bright in the middle and none at the edge, with nothing blurred between them.
static func _round_fade() -> ImageTexture:
	var wide := 48
	var image := Image.create(wide, wide, false, Image.FORMAT_RGB8)
	for y in wide:
		for x in wide:
			var away := Vector2(x + 0.5 - wide / 2.0, y + 0.5 - wide / 2.0).length() / (wide / 2.0)
			var shade := 1.0 if away < 0.3 else 0.22 if away < 0.6 else 0.07 if away < 0.95 else 0.0
			image.set_pixel(x, y, Color(shade, shade, shade))
	return ImageTexture.create_from_image(image)


static func _ramp(colors: Array) -> Gradient:
	var out := Gradient.new()
	var offsets := PackedFloat32Array()
	for i in colors.size():
		offsets.append(i / float(colors.size() - 1))
	out.offsets = offsets
	out.colors = PackedColorArray(colors)
	return out


static func _curve(from: float, to: float) -> Curve:
	var out := Curve.new()
	out.max_value = maxf(maxf(from, to), 1.0)
	out.add_point(Vector2(0.0, from))
	out.add_point(Vector2(1.0, to))
	return out
