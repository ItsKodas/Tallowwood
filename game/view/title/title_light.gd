class_name TitleLight
extends RefCounted

# The light on every part of the title screen: the last of the sun from one side, and a little from beside the camera.

# Less orange than the sun in the yard, or everything green would come out brown.
const SUN_WARMTH := 0.55
const FILL := 1.3


# to_sun and fill are directions: towards the sun, and the way the weak light shines.
static func add_to(where: SubViewport, light: Dictionary, to_sun: Vector3, fill: Vector3, fill_share := FILL) -> void:
	var sun := DirectionalLight3D.new()
	sun.basis = Basis.looking_at(-to_sun.normalized())
	sun.light_color = Color.WHITE.lerp(light.sun, SUN_WARMTH)
	sun.light_energy = light.sun_energy * 1.3
	sun.shadow_enabled = true
	sun.shadow_blur = 0.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 60.0
	var weak := DirectionalLight3D.new()
	weak.basis = Basis.looking_at(fill)
	weak.light_color = light.ambient
	weak.light_energy = light.ambient_energy * fill_share
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = light.ambient
	air.ambient_light_energy = light.ambient_energy
	var holder := WorldEnvironment.new()
	holder.environment = air
	for node in [sun, weak, holder]:
		where.add_child(node)
