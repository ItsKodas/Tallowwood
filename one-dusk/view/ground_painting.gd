class_name GroundPainting
extends RefCounted

# Paints the ground as one picture, a few dots to a cell: red dirt, dry grass, the old concrete slab
# under the kitchen, the parking row and the highway.

const CORNER := Vector2(-16.0, -14.0)
const SIZE := Vector2(60.0, 36.0)
const DOTS := 7
const SLAB := Rect2(6.2, 0.4, 12.2, 8.9)
const ROAD_FROM := 15.35
const ROAD_TO := 18.7
const ROAD_MIDDLE := 17.35
const DIRT := [Color("ae6446"), Color("b86f4e"), Color("b86f4e"), Color("bf7a58")]
const GRASS := [Color("ad9a5c"), Color("bda968"), Color("bda968"), Color("c9b676")]
const CONCRETE := [Color("a99a80"), Color("b0a188"), Color("b0a188"), Color("b9ab92")]
const CRACK := Color("8c7462")
const TAR := [Color("55505c"), Color("4c4854"), Color("5f5963")]
const PAINT := Color("e8dcc0")
const SWEPT := [Color("b86f4e"), Color("bf7a58"), Color("bf7a58")]
const CREEK_X := -2.6

static var _patches := _noise(0.09, 3)
static var _specks := _noise(0.6, 11)
static var _cracks := _noise(0.11, 29, FastNoiseLite.TYPE_CELLULAR)


static func paint() -> Image:
	var image := Image.create_empty(int(SIZE.x) * DOTS, int(SIZE.y) * DOTS, false, Image.FORMAT_RGB8)
	for x in image.get_width():
		for y in image.get_height():
			image.set_pixel(x, y, _color_at(CORNER + (Vector2(x, y) + Vector2.ONE * 0.5) / DOTS))
	return image


static func _color_at(spot: Vector2) -> Color:
	var patch := _patches.get_noise_2dv(spot * 4.0)
	var speck := _specks.get_noise_2dv(spot * 9.0)
	if spot.y > ROAD_FROM + speck * 0.12 and spot.y < ROAD_TO + speck * 0.12:
		return _road(spot, speck)
	if SLAB.grow(speck * 0.12).has_point(spot):
		return CRACK if _cracks.get_noise_2dv(spot * 5.0) > -0.13 and patch > 0.0 else _pick(CONCRETE, speck)
	if absf(spot.x - creek_middle(spot.y)) < 1.5 + speck * 0.2:
		return _pick(GRASS, speck - 0.5)
	var out_the_front := Rect2(Layout.BENCH_AREA).grow(patch * 0.7 + speck * 0.2).has_point(spot)
	if out_the_front:
		return _pick(SWEPT, speck)
	return _pick(GRASS if patch + _wildness(spot) + speck * 0.25 > 0.55 else DIRT, speck)


static func creek_middle(y: float) -> float:
	return CREEK_X + sin(y * 0.55) * 0.5


# Grass takes over away from where people walk and drive.
static func _wildness(spot: Vector2) -> float:
	var yard := Rect2(0.0, 0.0, Tuning.GRID_WIDTH, Tuning.GRID_HEIGHT)
	return clampf(spot.distance_to(spot.clamp(yard.position, yard.end)) * 0.3, 0.0, 0.8)


static func _road(spot: Vector2, speck: float) -> Color:
	for edge in [ROAD_FROM + 0.3, ROAD_TO - 0.3]:
		if absf(spot.y - edge) < 0.08:
			return PAINT
	if absf(spot.y - ROAD_MIDDLE) < 0.08 and fposmod(spot.x, 2.4) < 1.3:
		return PAINT
	return _pick(TAR, speck)


static func _pick(colors: Array, speck: float) -> Color:
	return colors[clampi(int((speck * 0.9 + 0.5) * colors.size()), 0, colors.size() - 1)]


static func _noise(frequency: float, noise_seed: int, type := FastNoiseLite.TYPE_SIMPLEX) -> FastNoiseLite:
	var out := FastNoiseLite.new()
	out.noise_type = type
	out.frequency = frequency
	out.seed = noise_seed
	if type == FastNoiseLite.TYPE_CELLULAR:
		out.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	return out
