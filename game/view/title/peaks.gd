class_name Peaks
extends RefCounted

# The Glass House Mountains, traced from a photo the owner picked of the real skyline: Tibrogargan on the left, Beerwah
# and Coonowrin on the right, the low hills between them and the ranges behind. Their shapes and places are the real
# ones, so don't bend them to fit. Only the outlines come from the photo; the rest is painted here.
# Beerwah and Tibrogargan are sacred to the Jinibara and Kabi Kabi peoples, so they're only ever on the skyline, and the
# title screen credits the peoples by name.

# Every place in here is in the photo's pixels, from its top left corner. This many small pixels are one of those.
const SCALE := 0.55
# The photo is 1070 across. The low hill cut off at its right end runs on into the one cut off at its left, so the
# skyline can slide past forever. It's long enough that nothing shows twice at once in the usual windows.
const ACROSS := 1320.0
const TOP := 88.0
const GROUND := 222.0
const LENGTH := int(ACROSS * SCALE)
const HIGH := int((GROUND - TOP) * SCALE)
# For whole(): the ends of the skyline laid out once, in the photo's pixels. The furthest ranges run down to the plain at its right end, where the
# title's would go on behind the low hills.
const WHOLE_FROM := -330.0
const WHOLE_TO := 1340.0
const RANGES_END := [[1300, 203], [1320, 214], [1330, 222]]

const HAZE := Color("a58fb4")
const RANGE := [Color("8d7aa6"), Color("a792b4")]
const FOREST := [Color("2a2a3c"), Color("2f4a40"), Color("41633f"), Color("5f7f45"), Color("8c934f")]
const GOLD := [Color("33222c"), Color("5f3a36"), Color("8f5638"), Color("c9833f"), Color("eeb056"), Color("fbd48a")]
const RED := [Color("30284a"), Color("493457"), Color("6d4150"), Color("97584a"), Color("bf7c56"), Color("e0a878")]

# From the furthest to the nearest. "top" is the outline. "rock" is how far down bare rock goes, between its ends.
# "light" is where it's brighter or darker than the rest: from x, y to x, y, how wide, and how much.
const LAYERS := [
	{"name": "far ranges", "haze": 0.0, "top": [[270, 180], [280, 177], [300, 176], [320, 172], [340, 170], [370, 169],
		[400, 168], [440, 167], [452, 165], [462, 163], [473, 165], [485, 167], [520, 166], [545, 168], [562, 168],
		[575, 166], [590, 163], [605, 163], [625, 160], [650, 161], [670, 160], [780, 160], [805, 162], [825, 162],
		[850, 161], [870, 160], [905, 160], [940, 160], [965, 162], [1000, 162], [1030, 161], [1070, 159], [1110, 161],
		[1160, 164], [1200, 169], [1240, 176], [1265, 184], [1280, 192]]},
	{"name": "near ranges", "haze": 0.6, "top": [[275, 187], [300, 186], [345, 187], [380, 186], [400, 185], [425, 182],
		[445, 181], [470, 186], [520, 195]]},
	{"name": "Beerwah", "haze": 0.2, "colors": RED, "base": 0.46, "rock": [[645, 188], [690, 190], [740, 188], [785, 182]],
		"top": [[630, 196], [645, 188], [650, 182], [656, 175], [661, 169], [666, 161], [671, 153], [676, 147], [682, 143],
		[689, 142], [692, 137], [696, 137], [701, 138], [706, 130], [711, 121], [715, 118], [719, 120], [726, 123],
		[733, 131], [741, 135], [748, 143], [755, 149], [763, 157], [770, 165], [777, 174], [783, 180], [795, 183],
		[820, 188], [860, 196]],
		"light": [[668, 150, 680, 190, 22, -0.26], [700, 142, 700, 190, 12, -0.18], [712, 122, 716, 140, 5, -0.1],
		[738, 170, 724, 186, 6, 0.3], [748, 150, 765, 170, 8, 0.12], [728, 130, 738, 150, 6, 0.12]]},
	{"name": "Coonowrin", "haze": 0.06, "colors": GOLD, "base": 0.6, "rock": [[871, 162], [878, 164], [888, 166], [895, 163]],
		"top": [[770, 186], [790, 182], [800, 183], [815, 183], [825, 181], [835, 177], [845, 174], [855, 169], [865, 165],
		[871, 161], [873, 154], [875, 147], [877, 141], [879, 138], [883, 138], [885, 141], [888, 147], [890, 153],
		[892, 159], [895, 163], [900, 166], [910, 172], [918, 178], [930, 181], [950, 182], [980, 184], [1010, 183],
		[1040, 185], [1080, 188], [1120, 189], [1170, 194], [1200, 202]],
		"light": [[874, 148, 872, 164, 3.5, -0.4], [885, 148, 887, 162, 4, 0.12]]},
	{"name": "valley", "haze": 0.3, "top": [[600, 205], [680, 196], [740, 191], [800, 192], [880, 193], [960, 194],
		[1040, 197], [1110, 197], [1200, 198], [1270, 204], [1300, 212]]},
	{"name": "end hills", "haze": 0.08, "top": [[-320, 203], [-300, 198], [-285, 193], [-270, 188], [-258, 184], [-250, 182],
		[-236, 179], [-215, 180], [-190, 186], [-155, 190], [-120, 193], [-85, 192], [-50, 188], [-20, 185], [0, 183], [10, 182], [20, 180], [30, 178], [40, 176],
		[45, 172], [47, 168], [51, 166], [55, 168], [58, 170], [66, 169], [74, 167], [82, 169], [90, 172], [100, 175],
		[112, 177], [125, 182], [150, 200]],
		"light": [[49, 169, 60, 182, 4, 0.35], [0, 205, 60, 208, 10, -0.3]]},
	{"name": "Tibrogargan", "haze": 0.0, "colors": GOLD, "base": 0.6,
		"rock": [[112, 183], [121, 190], [150, 193], [195, 198], [201, 206], [232, 207], [246, 203], [257, 197], [267, 191], [275, 186], [281, 182]],
		"top": [[-20, 222], [30, 213], [60, 207], [85, 199], [100, 191], [110, 186], [115, 179], [117, 170], [119, 163],
		[121, 157], [125, 151], [129, 146], [133, 140], [135, 135], [137, 129], [139, 124], [143, 118], [148, 113],
		[152, 107], [156, 102], [161, 100], [168, 98], [175, 99], [181, 100], [188, 98], [193, 96], [198, 94], [202, 94],
		[206, 96], [211, 100], [215, 105], [219, 111], [223, 116], [229, 118], [238, 121], [246, 125], [253, 128],
		[256, 131], [259, 137], [262, 145], [265, 152], [268, 160], [272, 168], [276, 175], [281, 182], [286, 187],
		[295, 192], [310, 199], [325, 206], [340, 212], [365, 218], [390, 224]],
		"light": [[158, 108, 152, 132, 13, -0.34], [172, 106, 178, 128, 10, -0.42], [203, 104, 194, 134, 10, 0.3],
		[137, 130, 118, 178, 5, -0.4], [240, 131, 216, 148, 7, -0.48], [212, 152, 197, 194, 5, -0.46], [228, 124, 222, 136, 6, -0.2],
		[176, 160, 180, 186, 7, 0.26], [127, 162, 126, 180, 4, 0.22], [244, 140, 244, 162, 6, 0.28], [220, 178, 226, 202, 12, 0.3],
		[258, 186, 268, 202, 12, 0.28], [163, 140, 156, 184, 4, -0.2], [140, 194, 190, 194, 5, -0.4], [262, 150, 274, 178, 4, -0.12]]},
	{"name": "middle hill", "haze": 0.0, "top": [[320, 222], [350, 215], [370, 213], [385, 210], [398, 204], [402, 199],
		[410, 195], [425, 190], [435, 185], [445, 180], [460, 177], [480, 175], [500, 174], [515, 174], [530, 173], [545, 171],
		[560, 170], [575, 168], [590, 167], [602, 167], [615, 170], [628, 174], [640, 180], [655, 185], [670, 190],
		[690, 197], [710, 202], [730, 209], [750, 216], [770, 222]],
		"light": [[540, 205, 640, 207, 9, -0.35], [400, 203, 425, 195, 5, 0.25], [560, 178, 610, 180, 8, 0.15]]},
	{"name": "plain", "haze": 0.0, "top": [[0, 216], [300, 217], [600, 218], [900, 216], [1320, 216]],
		"light": [[0, 222, 1320, 222, 5, -0.2]]},
]

static var _rough := _noise()


# The whole skyline, one dot for each small pixel, clear where the sky is.
static func picture() -> Image:
	var out := Image.create_empty(LENGTH, HIGH, false, Image.FORMAT_RGBA8)
	_paint(out, LAYERS, 0)
	return out


# The same skyline the once, from end to end, with nothing from one end put behind the other: for all the way round someone, where the title's
# would show everything twice.
static func whole() -> Image:
	var from := floori(WHOLE_FROM * SCALE)
	var out := Image.create_empty(ceili(WHOLE_TO * SCALE) - from, HIGH, false, Image.FORMAT_RGBA8)
	var layers := LAYERS.duplicate(true)
	layers[0].top += RANGES_END
	layers.back().top = [[WHOLE_FROM, 216], [WHOLE_TO, 216]]
	_paint(out, layers, from)
	return out


# from is the column its left edge is, counted as the photo is.
static func _paint(out: Image, layers: Array, from: int) -> void:
	for layer: Dictionary in layers:
		var ends := [layer.top[0][0], layer.top.back()[0]]
		for column in range(floori(ends[0] * SCALE), ceili(ends[1] * SCALE)):
			var x := (column + 0.5) / SCALE
			if x < ends[0] or x > ends[1]:
				continue
			var top := height_at(layer.top, x)
			var rock := -INF
			if layer.has("rock") and x >= layer.rock[0][0] and x <= layer.rock.back()[0]:
				rock = height_at(layer.rock, x)
			for row in range(maxi(roundi((top - TOP) * SCALE), 0), HIGH):
				var y := TOP + (row + 0.5) / SCALE
				out.set_pixel(posmod(column - from, out.get_width()), row, _color(layer, x, y, top, rock))


# How far down an outline is at x.
static func height_at(line: Array, x: float) -> float:
	for i in line.size() - 1:
		if x <= line[i + 1][0]:
			return remap(x, line[i][0], line[i + 1][0], line[i][1], line[i + 1][1])
	return line.back()[1]


static func _color(layer: Dictionary, x: float, y: float, top: float, rock: float) -> Color:
	if layer.name == "far ranges":
		return RANGE[0].lerp(RANGE[1], clampf((y - top) / 26.0, 0.0, 1.0))
	var bright := 0.0
	for patch in layer.get("light", []):
		var from := Vector2(patch[0], patch[1])
		var near := Geometry2D.get_closest_point_to_segment(Vector2(x, y), from, Vector2(patch[2], patch[3]))
		bright += patch[5] * smoothstep(1.5, 0.5, near.distance_to(Vector2(x, y)) / patch[4])
	var out: Color
	if y < rock + _rough.get_noise_1d(x * 9.0) * 5.0:
		# Cracks and stains run down the rock, leaning out a little towards its foot.
		var streak := _rough.get_noise_2d(x * 6.0 + y * 1.5, y * 2.2) * 0.4 + _rough.get_noise_2d(x * 13.0 + 300.0, y * 7.0) * 0.16
		out = _step(layer.colors, layer.base + bright + streak)
	else:
		# Treetops catch the light, with shade between them.
		var clump := _rough.get_noise_2d(x * 12.0, y * 20.0) * 0.6 + _rough.get_noise_2d(x * 3.0 + 80.0, y * 5.0) * 0.3
		out = _step(FOREST, 0.45 + bright + clump)
	return out.lerp(HAZE, layer.haze)


static func _step(colors: Array, bright: float) -> Color:
	return colors[clampi(floori(bright * colors.size()), 0, colors.size() - 1)]


static func _noise() -> FastNoiseLite:
	var out := FastNoiseLite.new()
	out.seed = 7
	out.frequency = 0.03
	return out
