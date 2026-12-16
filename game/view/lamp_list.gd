class_name LampList
extends RefCounted

# The nearest lights, packed into a small texture the shaders read.
# A light is {"at": Vector3, "reach": float, "color": Color}. reach is where its pool ends; color carries the brightness.

const MOST := 48
# How far inside the cutoff a light starts to fade, so one never pops in or out.
const FADES_OVER := 2.0

static var _texture: ImageTexture


# At most `most` lights, nearest first. Each gets a share from 0 to 1: the ones close to the cutoff fade toward 0.
static func nearest(lights: Array, middle: Vector3, most := MOST) -> Array:
	var ranked := []
	for light in lights:
		ranked.append({"light": light, "away": middle.distance_to(light["at"])})
	ranked.sort_custom(func(a, b): return a["away"] < b["away"])
	var cutoff := INF
	if ranked.size() > most:
		cutoff = ranked[most]["away"]
	var kept := []
	for i in mini(most, ranked.size()):
		var light: Dictionary = ranked[i]["light"].duplicate()
		light["share"] = clampf((cutoff - ranked[i]["away"]) / FADES_OVER, 0.0, 1.0)
		kept.append(light)
	return kept


# Row 0 is where each light is and how far it reaches. Row 1 is its colour, already scaled by its share.
static func pack(lights: Array) -> Image:
	var image := Image.create(MOST, 2, false, Image.FORMAT_RGBAF)
	for i in mini(MOST, lights.size()):
		var light: Dictionary = lights[i]
		var at: Vector3 = light["at"]
		var color: Color = light["color"]
		var share: float = light.get("share", 1.0)
		image.set_pixel(i, 0, Color(at.x, at.y, at.z, light["reach"]))
		image.set_pixel(i, 1, Color(color.r * share, color.g * share, color.b * share, 0.0))
	return image


# Hand the lights to every shader.
static func show(lights: Array) -> void:
	var image := pack(lights)
	if _texture == null:
		_texture = ImageTexture.create_from_image(image)
		RenderingServer.global_shader_parameter_set("lamp_list", _texture)
	else:
		_texture.update(image)
	RenderingServer.global_shader_parameter_set("lamp_count", mini(MOST, lights.size()))
