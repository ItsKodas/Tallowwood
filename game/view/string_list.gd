class_name StringList
extends RefCounted

# The nearest strings of lights, packed into a small texture the shaders read, as LampList does for lamps. One string is one
# entry however many bulbs it has: night.gdshaderinc works out where each bulb is. A string is {a, b, sag, bulbs, kind,
# seed, lit}, from StringsLook.lit_strings().

const MOST := 32
const FADES_OVER := 2.0
# How far across the ground a bulb's dot reaches. The same as DOT_REACH in night.gdshaderinc.
const DOT := 0.9

static var _texture: ImageTexture


# Only those whose dots can show on screen: any part of the line between its ends, grown by a dot, inside the screen.
static func in_view(strings: Array, middle: Vector3, camera: Basis, half_seen: Vector2) -> Array:
	var out := []
	for string in strings:
		var a: Vector3 = string.a - middle
		var b: Vector3 = string.b - middle
		var room: float = DOT + string.sag
		var across := [a.dot(camera.x), b.dot(camera.x)]
		var up := [a.dot(camera.y), b.dot(camera.y)]
		if across.min() <= half_seen.x + room and across.max() >= -half_seen.x - room and up.min() <= half_seen.y + room and up.max() >= -half_seen.y - room:
			out.append(string)
	return out


static func shown(strings: Array, middle: Vector3, camera: Basis, half_seen: Vector2) -> Array:
	return in_view(nearest(strings, Vector3(middle.x, 0.0, middle.z)), middle, camera, half_seen)


# How far it is from a spot, across the ground, to the nearest point of the string.
static func far_from(string: Dictionary, spot: Vector3) -> float:
	var flat := Vector2(spot.x, spot.z)
	return flat.distance_to(Geometry2D.get_closest_point_to_segment(flat, Vector2(string.a.x, string.a.z), Vector2(string.b.x, string.b.z)))


# At most `most`, nearest first. Each gets a share from 0 to 1: the ones close to the cutoff fade toward 0.
static func nearest(strings: Array, middle: Vector3, most := MOST) -> Array:
	var ranked := []
	for string in strings:
		ranked.append({"string": string, "away": far_from(string, middle)})
	ranked.sort_custom(func(one, other): return one.away < other.away)
	var cutoff := INF
	if ranked.size() > most:
		cutoff = ranked[most].away
	var kept := []
	for i in mini(most, ranked.size()):
		var string: Dictionary = ranked[i].string.duplicate()
		string.share = clampf((cutoff - ranked[i].away) / FADES_OVER, 0.0, 1.0)
		kept.append(string)
	return kept


# Row 0 is one end and how many bulbs, row 1 the other end and how much it sags, row 2 how bright, which kind and when it
# twinkles.
static func pack(strings: Array) -> Image:
	var image := Image.create(MOST, 3, false, Image.FORMAT_RGBAF)
	for i in mini(MOST, strings.size()):
		var string: Dictionary = strings[i]
		image.set_pixel(i, 0, Color(string.a.x, string.a.y, string.a.z, string.bulbs))
		image.set_pixel(i, 1, Color(string.b.x, string.b.y, string.b.z, string.sag))
		image.set_pixel(i, 2, Color(string.lit * string.get("share", 1.0), string.kind, string.seed, 0.0))
	return image


static func show(strings: Array) -> void:
	var image := pack(strings)
	if _texture == null:
		_texture = ImageTexture.create_from_image(image)
		RenderingServer.global_shader_parameter_set("string_list", _texture)
	else:
		_texture.update(image)
	RenderingServer.global_shader_parameter_set("string_count", mini(MOST, strings.size()))
