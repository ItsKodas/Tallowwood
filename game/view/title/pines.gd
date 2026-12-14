class_name Pines
extends RefCounted

# The pine plantations along the old highway: straight trunks in even rows, all planted the same year. One long picture
# in small pixels that starts again at its end, for the title screen to slide past.

const NEEDLES := [Color("1f3034"), Color("28463c"), Color("385e42"), Color("5c7d45"), Color("93973f"), Color("c9ac4c")]
const TRUNK := [Color("3a2a33"), Color("6b4a44"), Color("a5765a")]
const UNDER := [Color("1b2230"), Color("243238")]
const HAZE := Color("6f7d8c")


# rows go from the back to the front, each a little lower and clearer than the one behind it. apart is how far it is from
# one trunk to the next, bare is how much of each trunk shows under its needles, and
# filled is how far down the gaps stop showing what's behind.
static func picture(size: Vector2i, rows: int, apart: float, wide: float, bare: float, haze: float, filled: float, luck_seed: int) -> Image:
	var out := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var luck := RandomNumberGenerator.new()
	luck.seed = luck_seed
	var trees := roundi(size.x / apart)
	# More treetops fill the gaps between these ones. It's only dark lower down, in between the trunks.
	for x in size.x:
		# Rounded like treetops, a whole number of them from end to end.
		var bump := absf(sin(PI * x * roundi(size.x / 7.0) / size.x)) * 3.0 + absf(sin(PI * x * roundi(size.x / 23.0) / size.x)) * 2.0
		for y in range(maxi(roundi(size.y * filled - bump), 0), size.y):
			var deep := (y / float(size.y) - 0.15) / 0.5 + luck.randf_range(-0.2, 0.2)
			var color: Color = UNDER[(x / 3 + y / 5) % 2] if deep > 1.0 else NEEDLES[clampi(3 - floori(deep * 3.0), 1, 3)]
			out.set_pixel(x, y, color.lerp(HAZE, haze))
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
	for y in range(size.y - roundi(high * (bare + 0.2)), size.y):
		for i in thick:
			var bark: Color = TRUNK[1] if thick == 1 else TRUNK[mini(i + (1 if thick == 2 else 0), 2)]
			out.set_pixel(posmod(at + i - thick / 2, size.x), y, bark.lerp(HAZE, mist))
	# A loose, rounded crown made of tufts, each one lit along its top, with the last sun on the highest.
	var crown := roundi(high * (1.0 - bare))
	var tuft := maxf(wide / 4.0, 2.0)
	for i in roundi(wide * crown / (tuft * tuft) * 0.9):
		var along := pow(luck.randf(), 0.85)
		var half := wide / 2.0 * sqrt(sin(PI * minf(along * 0.8 + 0.06, 1.0)))
		var across := luck.randf_range(-1.0, 1.0)
		var middle := Vector2(at + across * maxf(half - tuft * 0.4, 0.0), size.y - high + tuft * 0.5 + along * (crown - tuft))
		var lit := 0.62 - along * 0.42 + across * 0.2 + luck.randf_range(-0.1, 0.1)
		for x in range(floori(-tuft), ceili(tuft) + 1):
			for y in range(floori(-tuft * 0.6), ceili(tuft * 0.6) + 1):
				var spot := Vector2(x / tuft, y / (tuft * 0.6))
				var down := roundi(middle.y) + y
				if spot.length() > 1.0 or down < 0 or down >= size.y:
					continue
				var bright := lit - spot.y * 0.22 + spot.x * 0.08
				var color: Color = NEEDLES[clampi(floori(bright * NEEDLES.size()), 0, NEEDLES.size() - 1)]
				out.set_pixel(posmod(roundi(middle.x) + x, size.x), down, color.lerp(HAZE, mist))
