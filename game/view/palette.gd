class_name Palette
extends RefCounted

# Every color the finished picture can have: warm dirt and dry grass, a purple night, and the crew's own colors.

const COLORS := [
	# Night and shadow
	"17131f", "221c33", "2f2848", "40375f", "584b7a", "776794", "9b8bb0", "c0b2c8",
	# Red dirt
	"3d1f26", "5c2c2a", "7f3d2d", "a15236", "c06c43", "d58c5a", "e5ae7c", "f2d0a2",
	# Firelight and sunset
	"8e2f2a", "c4432b", "e8662c", "f58f34", "fbb54a", "fdd97a", "fff3c4",
	# Where the sunset turns to night
	"7a5286", "a65f80", "cf7a78", "eea07c",
	# Dry grass and gum leaves
	"222f33", "32483f", "4b6147", "6d7c50", "97985c", "c0b572", "dfd096",
	# Sky, water and iron
	"1c2450", "2e4077", "48669f", "6a92bf", "96bcd0", "cbe0dc", "3c4756", "5b6a78", "83929a", "b1bab6",
	# Cream and timber
	"fbf3e2", "ded0bb", "b39d8c", "86705f", "5e4a45",
	# The crew, in light and shade
	"d94a3d", "8f2a36", "ef8a2c", "b45f28", "f4d03f", "b9932f", "4fa75a", "2c6b4d", "3f7fd1", "2c4f96",
	"8d5bc1", "5a3a85", "f5b3cb", "c987a6",
]
# The coast's greens, only for the land.
const GREENS := ["3a5a3c", "547a45", "7c9e4e", "a9bd62"]
const STEPS := 16
# The bigger, the smoother soft_colors is, and the further from the colors it's made of.
const SOFTLY := 0.0015
# Eyes notice green most and red least.
const WEIGHTS := Vector3(0.55, 1.0, 0.65)


# The same picture for everything that needs it, because it takes a moment to make.
static func kept_colors(extra := []) -> ImageTexture:
	return Blocks.keep("nearest colors %d" % extra.size(), nearest_colors.bind(extra))


# The nearest color to every mix of red (x), green (y) and blue (a square per step).
static func nearest_colors(extra := []) -> ImageTexture:
	var all := COLORS + extra
	var colors := all.map(func(code): return _as_point(Color(code)))
	var image := Image.create_empty(STEPS * STEPS, STEPS, false, Image.FORMAT_RGB8)
	for blue in STEPS:
		for green in STEPS:
			for red in STEPS:
				var mix := (Vector3(red, green, blue) + Vector3.ONE * 0.5) / STEPS * WEIGHTS
				image.set_pixel(red + blue * STEPS, green, Color(all[_nearest(mix, colors)]))
	return ImageTexture.create_from_image(image)


# The same table without the hard edges between colors, for when there's no pattern to blend them: see fine_finish.gdshader. Each mix is
# the colors around it, the nearest counting the most.
static func soft_colors(extra := []) -> ImageTexture:
	return Blocks.keep("soft colors %d" % extra.size(), func() -> ImageTexture:
		var all := (COLORS + extra).map(func(code): return Color(code))
		var points := PackedVector3Array(all.map(_as_point))
		var image := Image.create_empty(STEPS * STEPS, STEPS, false, Image.FORMAT_RGB8)
		for blue in STEPS:
			for green in STEPS:
				for red in STEPS:
					var mix := (Vector3(red, green, blue) + Vector3.ONE * 0.5) / STEPS * WEIGHTS
					var sum := Vector3.ZERO
					var parts := 0.0
					for i in points.size():
						var part := 1.0 / pow(mix.distance_squared_to(points[i]) + SOFTLY, 3.0)
						sum += points[i] * part
						parts += part
					var color := sum / parts / WEIGHTS
					image.set_pixel(red + blue * STEPS, green, Color(color.x, color.y, color.z))
		return ImageTexture.create_from_image(image))


static func _as_point(color: Color) -> Vector3:
	return Vector3(color.r, color.g, color.b) * WEIGHTS


static func _nearest(mix: Vector3, colors: Array) -> int:
	var best := 0
	for i in colors.size():
		if mix.distance_squared_to(colors[i]) < mix.distance_squared_to(colors[best]):
			best = i
	return best
