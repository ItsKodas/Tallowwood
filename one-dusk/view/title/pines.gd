class_name Pines
extends RefCounted

# The pine plantations along the old highway: straight trunks in even rows, all planted the same year. One long picture
# in small pixels that starts again at its end, for the title screen to slide past.

const NEEDLES := [Color("1f3436"), Color("28493f"), Color("356048"), Color("4d7d50"), Color("7f9a55")]
const TRUNK := [Color("3a2a33"), Color("6b4a44"), Color("a5765a")]
const UNDER := [Color("1b2230"), Color("243238")]
const HAZE := Color("6f7d8c")


# rows go from the back to the front, each a little lower and clearer than the one behind it. apart is how far it is from
# one trunk to the next, and bare is how much of each trunk shows under its needles.
static func picture(size: Vector2i, rows: int, apart: float, wide: float, bare: float, haze: float, luck_seed: int) -> Image:
	var out := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var luck := RandomNumberGenerator.new()
	luck.seed = luck_seed
	var trees := roundi(size.x / apart)
	# It's dark in between the trunks.
	for x in size.x:
		for y in range(roundi(size.y * 0.25), size.y):
			out.set_pixel(x, y, UNDER[(x / 3 + y / 5) % 2].lerp(HAZE, haze))
	for row in rows:
		var near := (row + 1.0) / rows
		var mist := haze + (1.0 - near) * 0.3
		for i in trees:
			var at := (i + 0.5 * (row % 2) + luck.randf_range(-0.16, 0.16)) * size.x / trees
			var high := size.y * lerpf(1.0, 0.9, near) * luck.randf_range(0.88, 1.0)
			_pine(out, roundi(at), roundi(high), wide * luck.randf_range(0.85, 1.1), bare if row == rows - 1 else bare * 0.6, mist, luck)
	return out


static func _pine(out: Image, at: int, high: int, wide: float, bare: float, mist: float, luck: RandomNumberGenerator) -> void:
	var size := out.get_size()
	var thick := maxi(roundi(wide / 6.0), 1)
	for y in range(size.y - high + 4, size.y):
		for i in thick:
			var bark: Color = TRUNK[1] if thick == 1 else TRUNK[mini(i + (1 if thick == 2 else 0), 2)]
			out.set_pixel(posmod(at + i - thick / 2, size.x), y, bark.lerp(HAZE, mist))
	# Branches go round the trunk in tiers, each one wider than the one above.
	var crown := roundi(high * (1.0 - bare))
	var tier := maxi(roundi(crown / 6.0), 3)
	for down in crown:
		var along := down / float(crown)
		var droop := (down % tier) / float(tier)
		var half := wide / 2.0 * minf(pow(along, 0.75) * 1.15, 1.0) * lerpf(0.62, 1.0, droop)
		if along > 0.85:
			half *= 0.75
		for x in range(-roundi(half + luck.randf_range(-0.4, 0.6)), roundi(half + luck.randf_range(-0.4, 0.6)) + 1):
			# The low sun comes from the right, and each tier shades the one under it.
			var bright := 0.42 + 0.42 * x / maxf(half, 1.0) + 0.22 * droop - 0.12 + luck.randf_range(-0.14, 0.14)
			var color: Color = NEEDLES[clampi(floori(bright * NEEDLES.size()), 0, NEEDLES.size() - 1)]
			out.set_pixel(posmod(at + x, size.x), size.y - high + down, color.lerp(HAZE, mist))
