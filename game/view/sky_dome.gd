class_name SkyDome
extends RefCounted

# What there is to see over the land in first person: see sky_dome.gdshader. SkyLight has it, and only makes it once it's wanted.

# About as many small pixels as a dot of the mountains is, in a window 720 high: one. Smaller than life would have them smaller still,
# but then the trees round the land would hide them.
const DOT_WIDE := deg_to_rad(0.3)
# The place in the photo that's straight behind the land, seen from the highway: Tibrogargan's left of it, and Beerwah and Coonowrin right.
const MIDDLE := 470.0
const SUN_WIDE := deg_to_rad(2.3)
const LOW_SUN_WIDE := deg_to_rad(3.6)
const MOON_WIDE := deg_to_rad(1.9)
const MOON := Color("f3ead2")
const DISC := Color("fff6d8")
const LOW_GLOW := Color("ff7a3c")
const NIGHT_LEFT := 0.35

var sky := Sky.new()
var _paint := ShaderMaterial.new()


func _init() -> void:
	_paint.shader = preload("res://view/sky_dome.gdshader")
	_paint.set_shader_parameter("peaks", ImageTexture.create_from_image(Peaks.whole()))
	_paint.set_shader_parameter("dot_wide", DOT_WIDE)
	_paint.set_shader_parameter("middle", (MIDDLE - Peaks.WHOLE_FROM) * Peaks.SCALE)
	sky.sky_material = _paint
	# Nothing's lit by it: see SkyLight.
	sky.radiance_size = Sky.RADIANCE_SIZE_32


# light is SkyLight's, towards is where the sun or the moon really is, and wet is how much cloud there is.
func show_light(light: Dictionary, towards: Vector3, wet: float) -> void:
	var is_moon: bool = light.sun.b > light.sun.r
	var grey: Color = SkyLight.WET_GREY.darkened(lerpf(0.0, 0.8, maxf(light.dark, light.stars)))
	var high: Color = (light.sky as Color).lerp(grey.darkened(0.15), wet * 0.85)
	var low: Color = (light.horizon as Color).lerp(grey, wet * 0.95)
	var sun: Color = MOON if is_moon else light.sun
	var how_low := 0.0 if is_moon else smoothstep(0.55, 0.1, towards.y)
	var night_left := lerpf(1.0, NIGHT_LEFT, light.dark)
	var shade: Color = light.ambient * (light.ambient_energy * night_left)
	var shines: Color = light.sun * (light.sun_energy * night_left)
	var to := {
		"high": high, "low": low, "disc": sun.lerp(DISC, 0.75), "round_disc": sun.lerp(LOW_GLOW, how_low * 0.45), "towards_disc": towards, "is_moon": is_moon,
		"shines": clampf(light.sun_energy / 0.25, 0.0, 1.0), "wide": MOON_WIDE if is_moon else lerpf(SUN_WIDE, LOW_SUN_WIDE, how_low),
		"stars": light.stars, "wet": wet, "cloud_lit": low.lerp(sun, 0.35).lightened(0.25 * (1.0 - light.stars)), "cloud_shade": high.lerp(low, 0.45).lerp(grey.darkened(0.3), wet),
		"peaks_shade": Vector3(shade.r, shade.g, shade.b), "peaks_sun": Vector3(shines.r, shines.g, shines.b),
	}
	for key: String in to:
		_paint.set_shader_parameter(key, to[key])
