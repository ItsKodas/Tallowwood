class_name Sparks
extends RefCounted

# Small moving things made of little cubes: flames, embers, smoke and steam. And the soft glow around a light.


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


static func smoke(width: float) -> CPUParticles3D:
	var out := _cubes(22, 2.6, 0.5, width)
	out.direction = Vector3(0.12, 1.0, -0.05)
	out.spread = 9.0
	out.initial_velocity_min = 0.8
	out.initial_velocity_max = 1.2
	out.scale_amount_curve = _curve(0.45, 1.5)
	out.color_ramp = _ramp([Color("cfc8cc", 0.75), Color("b5aeb8", 0.6), Color("8d8796", 0.0)])
	return out


# From a pot that's catching. Darker and thinner than a smoky fire, so the two can't be mixed up.
static func burning() -> CPUParticles3D:
	var out := _cubes(12, 1.5, 0.34, 0.3)
	out.direction = Vector3(0.12, 1.0, -0.05)
	out.spread = 12.0
	out.initial_velocity_min = 0.7
	out.initial_velocity_max = 1.1
	out.scale_amount_curve = _curve(0.5, 1.3)
	out.color_ramp = _ramp([Color("2f2530", 0.95), Color("40375f", 0.85), Color("40375f", 0.0)])
	return out


static func steam() -> CPUParticles3D:
	var out := _cubes(5, 1.0, 0.15, 0.16)
	out.direction = Vector3.UP
	out.spread = 10.0
	out.initial_velocity_min = 0.35
	out.initial_velocity_max = 0.6
	out.color_ramp = _ramp([Color("fbf3e2", 0.85), Color("fbf3e2", 0.5), Color("fbf3e2", 0.0)])
	return out


# A round patch of light that faces the camera.
static func glow(color: Color, size: float) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_texture = Blocks.keep("glow", _round_fade)
	material.albedo_color = color
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var out := MeshInstance3D.new()
	out.mesh = QuadMesh.new()
	(out.mesh as QuadMesh).size = Vector2.ONE * size
	out.material_override = material
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


static func _cubes(amount: int, seconds: float, size: float, width: float) -> CPUParticles3D:
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * size
	cube.material = Blocks.keep("see-through", _see_through)
	var out := CPUParticles3D.new()
	out.mesh = cube
	out.amount = amount
	out.lifetime = seconds
	out.gravity = Vector3.ZERO
	out.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	out.emission_box_extents = Vector3(width, 0.02, width)
	out.scale_amount_curve = _curve(1.0, 0.25)
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.emitting = false
	return out


static func _see_through() -> StandardMaterial3D:
	var out := StandardMaterial3D.new()
	out.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	out.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	out.vertex_color_use_as_albedo = true
	out.vertex_color_is_srgb = true
	return out


static func _round_fade() -> GradientTexture2D:
	var out := GradientTexture2D.new()
	out.fill = GradientTexture2D.FILL_RADIAL
	out.fill_from = Vector2(0.5, 0.5)
	out.fill_to = Vector2(1.0, 0.5)
	out.gradient = Gradient.new()
	out.gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	out.gradient.colors = PackedColorArray([Color.WHITE, Color(0.35, 0.35, 0.35), Color.BLACK])
	return out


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
