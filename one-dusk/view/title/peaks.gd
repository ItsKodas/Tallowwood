class_name Peaks
extends RefCounted

# The Glass House Mountains as you pass them on the old highway, looking west. Beerwah and Tibrogargan are sacred to the
# Jinibara and Kabi Kabi peoples, so they're only ever on the skyline, and the title screen credits the peoples by name.
# One unit here is one small pixel.

const ROCK := [Color("8c8684"), Color("817b7b"), Color("979089")]
const FOREST := [Color("3f7a52"), Color("35704c"), Color("4b865a")]
const SIDES := 44
# Each step of an outline is cut into this many, so the rock doesn't show in big flat plates.
const CUTS := 3
const SOLID := 0.62
# The outline of each one from the ground up: how high, then how far it reaches to the left and the right of its middle.
const SHAPES := {
	"beerburrum": [[0, 50, 46], [10, 40, 36], [20, 27, 25], [28, 15, 14], [33, 6, 6], [35, 2, 1]],
	"tunbubudla": [[0, 30, 34], [10, 21, 25], [20, 12, 15], [27, 5, 7], [31, 2, 1]],
	"tunbubudla_east": [[0, 26, 27], [8, 19, 20], [16, 11, 12], [22, 4, 5], [25, 1, 1]],
	"tibrogargan": [[0, 58, 44], [8, 48, 37], [17, 38, 31], [27, 30, 27], [36, 24, 25], [44, 16, 23], [51, 11, 20], [57, 7, 15], [61, 2, 9], [63, -1, 5]],
	"beerwah": [[0, 78, 70], [10, 62, 55], [21, 47, 42], [33, 34, 31], [45, 25, 23], [55, 19, 17], [64, 15, 10], [72, 9, 6], [78, 4, 3], [81, 1, 1]],
	"coonowrin": [[0, 42, 44], [9, 29, 31], [18, 18, 20], [25, 11, 13], [31, 8, 9], [38, 7, 7], [45, 5, 8], [51, 2, 8], [57, 0, 7], [62, -1, 5], [65, -2, 4]],
	"ngungun": [[0, 48, 42], [9, 35, 31], [18, 23, 23], [26, 14, 15], [33, 7, 9], [37, 2, 4], [39, 0, 2]],
	"coochin": [[0, 34, 30], [9, 24, 22], [17, 14, 14], [23, 6, 7], [26, 2, 2]],
}
# From left to right: which one, how far along, and how far behind the nearest it is.
const ROW := [
	["tibrogargan", 215.0, 0.0], ["beerwah", 318.0, 80.0], ["coonowrin", 400.0, 40.0], ["ngungun", 492.0, 10.0],
	["coochin", 590.0, 20.0], ["coochin", 634.0, 40.0], ["beerburrum", 770.0, 10.0], ["tunbubudla", 868.0, 50.0], ["tunbubudla_east", 915.0, 30.0],
]
# After this far it starts again.
const LENGTH := 1000

static var _rough := _noise()


# As one mesh, with whatever reaches over an end there again at the other.
static func blocks() -> Blocks:
	var out := Blocks.new()
	for peak in ROW:
		var shape: Array = SHAPES[peak[0]]
		_add(out, shape, peak[1], peak[2])
		for other_end in [-LENGTH, LENGTH]:
			if peak[1] + other_end > -shape[0][1] and peak[1] + other_end < LENGTH + shape[0][1]:
				_add(out, shape, peak[1] + other_end, peak[2])
	return out


static func _add(out: Blocks, shape: Array, along: float, behind: float) -> void:
	shape = _cut(shape)
	var rings := shape.map(func(step): return _ring(step, along, behind))
	for i in rings.size() - 1:
		var run := maxf(absf(shape[i][1] - shape[i + 1][1]), absf(shape[i][2] - shape[i + 1][2]))
		for side in SIDES:
			var next := (side + 1) % SIDES
			var corners := [rings[i][side], rings[i][next], rings[i + 1][next], rings[i + 1][side]]
			var middle: Vector3 = (corners[0] + corners[2]) / 2.0
			var steep: float = (shape[i + 1][0] - shape[i][0]) / maxf(run, 0.5)
			# Streaks of bare rock run down the steep parts, and the forest climbs up between them.
			var streak := _rough.get_noise_2d(side * 7.0 + along, middle.y * 0.7)
			var is_rock: bool = steep + streak * 1.6 > 1.2 and shape[i][0] > 16
			var colors: Array = ROCK if is_rock else FOREST
			var shade := absi(int(streak * 40.0)) % colors.size()
			var core := Vector3(along, middle.y, -behind)
			out.side(corners, middle - core + Vector3.UP * 0.01, colors[shade])


# Points around the mountain at one height. The sides are exactly where the outline says, and the rest is rough.
static func _ring(step: Array, along: float, behind: float) -> Array:
	var half: float = (step[1] + step[2]) / 2.0
	var middle: float = along + (step[2] - step[1]) / 2.0
	return range(SIDES).map(func(i: int):
		var around := TAU * i / SIDES
		var out := Vector2(cos(around), sin(around))
		var rough := 1.0 + _rough.get_noise_3d(out.x * 60.0 + along, step[0] * 0.5, out.y * 60.0) * 0.5 * absf(out.y)
		return Vector3(middle + out.x * half * rough, step[0], -behind - out.y * half * SOLID * rough))


static func _cut(shape: Array) -> Array:
	var out := []
	for i in shape.size() - 1:
		for cut in CUTS:
			out.append(range(3).map(func(part): return lerpf(shape[i][part], shape[i + 1][part], cut / float(CUTS))))
	return out + [shape.back()]


static func _noise() -> FastNoiseLite:
	var out := FastNoiseLite.new()
	out.seed = 7
	out.frequency = 0.05
	return out
