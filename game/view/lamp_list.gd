class_name LampList
extends RefCounted

# The nearest lights, packed into a small texture the shaders read.
# A light is {"at": Vector3, "reach": float, "color": Color}. reach is where its pool ends; color carries the brightness. In the
# mine one can also have a "way" on the ground, a Vector2 one long, and a "wide", how far either side of that it shines, in radians.
# One with "is_hidden" is in a building I can't see into. One that "comes_first" is always kept, in full,
# however many others are nearer, as long as any of it can show.

const MOST := 48
# How far inside the cutoff a light starts to fade, so one never pops in or out.
const FADES_OVER := 2.0
# About as far as any light reaches.
const REACHES := 8.5

static var _texture: ImageTexture


# Only the lights whose pools can show on screen. middle is any spot the camera looks straight at, camera is which way the
# camera faces, and half_seen is half the screen's width and height in units. The camera sees square on, without things
# growing nearer, so a pool never shows further across or up the screen than its reach. A light further than that outside
# the screen's edges can't light anything on it, however tall: it isn't listed, so it isn't worked out for every pixel.
static func in_view(lights: Array, middle: Vector3, camera: Basis, half_seen: Vector2) -> Array:
	var out := []
	for light in lights:
		var away: Vector3 = light["at"] - middle
		var reach: float = light["reach"]
		if absf(away.dot(camera.x)) <= half_seen.x + reach and absf(away.dot(camera.y)) <= half_seen.y + reach:
			out.append(light)
	return out


# The lights to hand over: the nearest, then of those only the ones that can show. middle is the spot the camera looks at,
# and they're ranked by how far they are from the ground under it. Ranked first, every share comes from all the lit lights
# and moves smoothly as I walk. Left out first, a light coming in past the screen's edge would move the cutoff at once,
# and the lights near it would pop. A hidden one ranks as if it were off the screen, so it never takes a place from, or
# fades, one I can see. It still comes before those far away, so windows glow however many lights the stop has.
static func shown(lights: Array, middle: Vector3, camera: Basis, half_seen: Vector2) -> Array:
	# How far along the ground the corner of the screen is, with the pools that reach in past it.
	var leans := maxf(Vector2(camera.y.x, camera.y.z).length(), 0.1)
	var off_screen := Vector2(half_seen.x + REACHES, (half_seen.y + REACHES) / leans).length()
	# One that comes first and can't show would only keep out one that can. It's never shared out, so nothing pops as it goes.
	var first := lights.filter(func(light: Dictionary) -> bool: return light.get("comes_first", false))
	if not first.is_empty():
		var seen := in_view(first, middle, camera, half_seen)
		lights = lights.filter(func(light: Dictionary) -> bool: return not light.get("comes_first", false)) + seen
	return in_view(nearest(lights, Vector3(middle.x, 0.0, middle.z), MOST, off_screen + FADES_OVER), middle, camera, half_seen)


# At most `most` lights, nearest first. Each gets a share from 0 to 1: the ones close to the cutoff fade toward 0. Hidden
# ones count as hidden_by further away.
static func nearest(lights: Array, middle: Vector3, most := MOST, hidden_by := 0.0) -> Array:
	var ranked := []
	for light in lights:
		ranked.append({"light": light, "away": -INF if light.get("comes_first", false) else middle.distance_to(light["at"]) + (hidden_by if light.get("is_hidden", false) else 0.0)})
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


# Row 0 is where each light is and how far it reaches. Row 1 is its colour, already scaled by its share. Row 2 is which way it shines
# and how wide, or nothing for all round.
static func pack(lights: Array) -> Image:
	var image := Image.create(MOST, 3, false, Image.FORMAT_RGBAF)
	for i in mini(MOST, lights.size()):
		var light: Dictionary = lights[i]
		var at: Vector3 = light["at"]
		var color: Color = light["color"]
		var share: float = light.get("share", 1.0)
		image.set_pixel(i, 0, Color(at.x, at.y, at.z, light["reach"]))
		image.set_pixel(i, 1, Color(color.r * share, color.g * share, color.b * share, 0.0))
		if light.has("way"):
			image.set_pixel(i, 2, Color(light["way"].x, light["way"].y, light["wide"], 0.0))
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
