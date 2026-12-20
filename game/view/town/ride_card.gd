class_name RideCard
extends Control

# The ride, as one still picture over the whole screen while my cab's on the road: gum trunks along the road and the TALLOWWOOD
# sign ahead, or on the way home the stop's roadside, with who's in the cab. No mountains, and the driver isn't seen. It goes
# as I get out, with the place already drawn under it.

const TO_TOWN := "Wal's Cabs. Next stop: Tallowwood."
const HOME := "Wal's Cabs. Back to the stop."
# The picture, in its own chunky pixels.
const SIZE := Vector2i(192, 108)
const HORIZON := 50
const FADE_SECONDS := 0.5
# From this hour the sky's the evening's.
const EVENING := 16.0
const WORDS_SIZE := Brush.WORDS + 1
const NAMES_SIZE := Brush.WORDS - 1
const BAND_PAD := 10.0
# How far along the road the sign ahead stands, and the widest it can be, in the picture's pixels.
const SIGN_DEPTH := 0.27
const SIGN_WIDEST := 70
# The board's edge and margin round its words, both sides together, and the gap between its lines.
const BOARD_EDGE := 6
const LINE_GAP := 2

const DAY_SKY := ["48669f", "6a92bf", "96bcd0", "cbe0dc"]
const EVENING_SKY := ["40375f", "7a5286", "a65f80", "cf7a78", "eea07c", "fbb54a"]
const GRASS := ["4b6147", "6d7c50", "97985c"]
const TREELINE := Color("32483f")
const BITUMEN := Color("3c4756")
const SHOULDER := Color("5b6a78")
const LINES := Color("cbe0dc")
const DASHES := Color("fdd97a")
const TRUNK := Color("ded0bb")
const TRUNK_SHADE := Color("9b8bb0")
const LEAVES := [Color("222f33"), Color("32483f"), Color("4b6147")]
const POST := Color("86705f")
const BULB := Color("fdd97a")
const GLOW := Color("c06c43")
const BOARD_HOME := Color("ded0bb")
const BOARD_HOME_WORDS := Color("5e4a45")

# Which cab I'm riding in, as last shown: "out", "home" or "last".
var key := ""
var _riders: Array = []
var _picture: Texture2D = null
var _title := ""
var _names := ""


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false


# The cab I'm riding in while it's on the road, or "": "out" to town, "home" or "last" back to the stop.
static func cab_of(in_state: Dictionary, me: String) -> String:
	if Homestead.where_of(in_state, me) != Town.RIDING:
		return ""
	for one in Taxi.CABS:
		var cab := Taxi.cab_of(in_state, one)
		if cab.get("doing", "") == "going" and not Taxi.is_dropping_off(cab) and me in cab.get("riders", []):
			return one
	return ""


static func title(cab_key: String) -> String:
	return TO_TOWN if cab_key == "out" else HOME


# Once a frame: up at once as the cab leaves, and fading once I'm out of it.
func follow(in_state: Dictionary, me: String, seconds: float) -> void:
	var riding := cab_of(in_state, me)
	if riding != "":
		var cab := Taxi.cab_of(in_state, riding)
		if riding != key or cab.riders != _riders or not visible:
			show_ride(riding, cab.riders, in_state.get("hour", 12.0) >= EVENING, in_state.get("place_name", ""))
		modulate.a = 1.0
		return
	key = ""
	if visible:
		modulate.a = move_toward(modulate.a, 0.0, seconds / FADE_SECONDS)
		visible = modulate.a > 0.0


func show_ride(cab_key: String, riders: Array, is_evening := false, place_name := "") -> void:
	key = cab_key
	_riders = riders.duplicate()
	_picture = picture(cab_key != "out", is_evening, place_name)
	_title = title(cab_key)
	_names = "In the cab: %s" % TownWords.names(riders) if not riders.is_empty() else ""
	visible = true
	modulate.a = 1.0
	queue_redraw()


# The lines of words on it, as {text, size}.
func lines() -> Array:
	return [{"text": _title, "size": WORDS_SIZE}, {"text": _names, "size": NAMES_SIZE}]


# Where the band with its words starts down, so news goes above it rather than over the words.
func top_of_band() -> float:
	return size.y - _band() - Hud.MARGIN * 2.0


func _band() -> float:
	var title_size := Brush.words_size(_title, -1.0, WORDS_SIZE)
	var names_size := Brush.words_size(_names, -1.0, NAMES_SIZE) if _names != "" else Vector2.ZERO
	return title_size.y + names_size.y + BAND_PAD * 3.0


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Brush.DARK)
	if _picture != null:
		# Covers the screen, in whole screen pixels to each of its own where it can.
		var grow := maxf(size.x / SIZE.x, size.y / SIZE.y)
		var shown := Vector2(SIZE) * grow
		draw_texture_rect(_picture, Rect2(Brush.snapped_on(self, (size - shown) / 2.0), shown), false)
	var title_size := Brush.words_size(_title, -1.0, WORDS_SIZE)
	var names_size := Brush.words_size(_names, -1.0, NAMES_SIZE) if _names != "" else Vector2.ZERO
	var band := _band()
	var top := top_of_band()
	draw_rect(Rect2(0.0, top, size.x, band), Color(Brush.DARK, 0.85))
	Brush.write_edged(self, _title, Vector2((size.x - title_size.x) / 2.0, top + BAND_PAD + Brush.line_up(WORDS_SIZE)), Brush.LIGHT, WORDS_SIZE)
	if _names != "":
		Brush.write_edged(self, _names, Vector2((size.x - names_size.x) / 2.0, top + BAND_PAD * 2.0 + title_size.y + Brush.line_up(NAMES_SIZE)), Chunky.FAINT, NAMES_SIZE)


# The still picture, made once for each way and time of day, and the stop's name.
static func picture(is_home: bool, is_evening: bool, place_name := "") -> Texture2D:
	return Blocks.keep("ride card %s %s %s" % [is_home, is_evening, place_name], func(): return ImageTexture.create_from_image(image(is_home, is_evening, place_name)))


static func image(is_home: bool, is_evening: bool, place_name := "") -> Image:
	var out := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	_sky(out, EVENING_SKY if is_evening else DAY_SKY)
	_ground(out)
	_road(out)
	# Gums along both sides, not evenly, the far ones first so the near ones stand in front. The sign ahead stands in front of
	# those behind it, and none nearer stands in front of its words.
	var gums := []
	for depth in [0.04, 0.06, 0.08, 0.11, 0.14, 0.19, 0.25, 0.33, 0.46, 0.66, 0.98]:
		gums.append([depth, -1.0])
	for depth in [0.05, 0.07, 0.09, 0.12, 0.16, 0.22, 0.29, 0.4, 0.56, 0.82]:
		gums.append([depth, 1.0])
	gums.sort_custom(func(a, b): return a[0] < b[0])
	var sign := Rect2()
	var is_up := false
	for gum: Array in gums:
		if not is_up and gum[0] > SIGN_DEPTH:
			is_up = true
			if is_home:
				_string_lights(out, 0.28)
				sign = _board(out, SIGN_DEPTH, place_name.to_upper(), BOARD_HOME, BOARD_HOME_WORDS, BOARD_HOME_WORDS)
			else:
				sign = _board(out, SIGN_DEPTH, Town.NAME.to_upper(), TownGround.SIGN_BOARD, TownGround.SIGN_WORDS, TownGround.SIGN_EDGE)
		_gum(out, gum[0], gum[1], sign)
	return out


# Where something this far along the road is: how far below the horizon, and how big.
static func _below(depth: float) -> float:
	return (SIZE.y - HORIZON) * depth


# Half the road's width this far below the horizon.
static func _half_road(below: float) -> float:
	return 0.5 + below * 1.15


static func _dither(x: int, y: int) -> float:
	return Wordmark.BAYER[posmod(y, 4) * 4 + posmod(x, 4)] / 16.0 + 1.0 / 32.0


static func _sky(out: Image, colors: Array) -> void:
	for y in HORIZON:
		var along := float(y) / HORIZON * (colors.size() - 1)
		var band := mini(floori(along), colors.size() - 2)
		for x in SIZE.x:
			var color: String = colors[band + 1] if along - band > _dither(x, y) else colors[band]
			out.set_pixel(x, y, Color(color))
	# A low line of bush along the horizon, never hills.
	for x in SIZE.x:
		var tall := 1 + int(absf(sin(x * 0.37) + sin(x * 0.11 + 1.0)) * 1.6)
		for y in tall:
			out.set_pixel(x, HORIZON - 1 - y, TREELINE)


static func _ground(out: Image) -> void:
	for y in range(HORIZON, SIZE.y):
		var along := float(y - HORIZON) / (SIZE.y - HORIZON) * (GRASS.size() - 1)
		var band := mini(floori(along), GRASS.size() - 2)
		for x in SIZE.x:
			out.set_pixel(x, y, Color(GRASS[band + 1] if along - band > _dither(x, y) else GRASS[band]))


static func _road(out: Image) -> void:
	var middle := SIZE.x / 2.0
	for y in range(HORIZON, SIZE.y):
		var below := float(y - HORIZON)
		var half := _half_road(below)
		var shoulder := half * 1.18
		for x in range(floori(middle - shoulder), ceili(middle + shoulder)):
			if x < 0 or x >= SIZE.x:
				continue
			var off := absf(x + 0.5 - middle)
			var color := BITUMEN
			if off > half:
				color = SHOULDER if _dither(x, y) < 0.6 else Color(GRASS[1])
			elif off > half - maxf(0.6, half * 0.04):
				color = LINES
			elif off < maxf(0.5, half * 0.025) and fposmod(sqrt(below) * 3.0, 2.0) < 1.0:
				color = DASHES
			out.set_pixel(x, y, color)


# A gum this far along, on a side (-1 left, 1 right): a pale trunk that forks into two or three limbs, each with a loose
# clump of leaves, shaded beneath. One that would stand in front of the sign ahead, kept, stands just past it instead.
static func _gum(out: Image, depth: float, side: float, kept: Rect2) -> void:
	var below := _below(depth)
	var luck := fposmod(depth * 91.7 + side * 13.1, 1.0)
	var foot := Vector2(SIZE.x / 2.0 + side * (1.5 + luck * 0.7) * _half_road(below), HORIZON + below)
	var tall := 5.0 + 130.0 * depth * (0.85 + luck * 0.3)
	var wide := maxf(1.0, 0.8 + 4.5 * depth)
	var reach := 3.0 + 26.0 * depth
	if kept.has_area() and foot.y > kept.end.y and foot.x + wide > kept.position.x - 1.0 and foot.x - wide < kept.end.x + 1.0:
		foot.x = kept.position.x - wide - 2.0
	var fork := foot + Vector2(side * tall * 0.05, -tall * 0.6)
	_rod(out, foot, fork, wide, TRUNK)
	_rod(out, foot + Vector2(wide * 0.3, 0.0), fork + Vector2(wide * 0.3, 0.0), maxf(wide * 0.35, 0.5), TRUNK_SHADE)
	var limbs := 2 + int(luck * 2.0)
	var tips := []
	for i in limbs:
		var lean := (float(i) / maxf(limbs - 1, 1) - 0.5) * 1.6 + (luck - 0.5) * 0.4
		tips.append(fork + Vector2(lean * reach * 0.9, -tall * (0.32 + 0.08 * ((i + int(luck * 7.0)) % 2))))
	for tip: Vector2 in tips:
		_rod(out, fork, tip, maxf(wide * 0.4, 1.0), TRUNK)
	for i in tips.size():
		_clump(out, tips[i] + Vector2(0.0, reach * 0.15), reach * (0.62 + 0.14 * ((i + 1) % 2)))
	# And a lower clump where the limbs part.
	_clump(out, fork + Vector2(side * reach * 0.3, -tall * 0.12), reach * 0.45)


# A loose clump of gum leaves: darker beneath, lit on top, with ragged dithered edges.
static func _clump(out: Image, middle: Vector2, reach: float) -> void:
	for y in range(floori(middle.y - reach * 0.7), ceili(middle.y + reach * 0.6)):
		for x in range(floori(middle.x - reach), ceili(middle.x + reach)):
			if x < 0 or x >= SIZE.x or y < 0 or y >= SIZE.y:
				continue
			var off := Vector2((x - middle.x) / reach, (y - middle.y) / (reach * 0.62))
			var away := off.length()
			if away >= 1.0 or away > 0.6 and _dither(x, y) < (away - 0.6) / 0.4:
				continue
			var color: Color = LEAVES[2] if off.y < -0.35 and _dither(x, y) > 0.35 else LEAVES[0] if off.y > 0.3 else LEAVES[1]
			out.set_pixel(x, y, color)


# A straight piece from a to b, this thick.
static func _rod(out: Image, a: Vector2, b: Vector2, thick: float, color: Color) -> void:
	var steps := maxi(ceili(a.distance_to(b) * 2.0), 1)
	for i in steps + 1:
		var at := a.lerp(b, float(i) / steps)
		_fill(out, Rect2(at.x - thick / 2.0, at.y, thick, 1.0), color)


# A board by the road on two posts, on the left: the town's sign, or the stop's own. Its words are the game's pixel letters,
# one picture pixel to each of theirs, on as many lines as they need. Gives where it is.
static func _board(out: Image, depth: float, words: String, board: Color, ink: Color, edge: Color) -> Rect2:
	var rows := board_rows(words)
	var wide := 30 if rows.is_empty() else (rows[0] as String).length() + BOARD_EDGE
	var high := 12 if rows.is_empty() else rows.size() + BOARD_EDGE
	var below := _below(depth)
	var right := floori(SIZE.x / 2.0 - _half_road(below) * 1.25)
	var top := floori(HORIZON + below - high - 8.0)
	var left := right - wide
	for post in [left + 4, right - 6]:
		_fill(out, Rect2(post, top + high, 2, HORIZON + below - top - high), POST)
	_fill(out, Rect2(left, top, wide, high), edge)
	_fill(out, Rect2(left + 1, top + 1, wide - 2, high - 2), board)
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if row[x] == "#":
				out.set_pixel(left + BOARD_EDGE / 2 + x, top + BOARD_EDGE / 2 + y, ink)
	return Rect2(left, top, wide, HORIZON + below - top)


# The board's words as rows of "#" and ".", every line centred and as wide as the widest, so they never run off the board.
static func board_rows(words: String) -> Array:
	var lines := board_lines(words).map(func(line): return PixelFont.rows_of(line))
	var wide := 0
	for rows: Array in lines:
		wide = maxi(wide, 0 if rows.is_empty() else (rows[0] as String).length())
	var out := []
	for i in lines.size():
		if i > 0:
			for gap in LINE_GAP:
				out.append(".".repeat(wide))
		for row: String in lines[i]:
			var pad := wide - row.length()
			out.append(".".repeat(pad / 2) + row + ".".repeat(pad - pad / 2))
	return out


# The words broken into lines that fit the board: between words where it can, and inside a word too long for a line.
static func board_lines(words: String) -> Array:
	var room := SIGN_WIDEST - BOARD_EDGE
	var fits := func(line: String) -> bool:
		var rows := PixelFont.rows_of(line)
		return rows.is_empty() or (rows[0] as String).length() <= room
	var lines := []
	var line := ""
	for word in words.split(" ", false):
		var with := word if line == "" else line + " " + word
		if fits.call(with):
			line = with
			continue
		if line != "":
			lines.append(line)
		line = ""
		for letter in word:
			if not fits.call(line + letter):
				lines.append(line)
				line = ""
			line += letter
	if line != "":
		lines.append(line)
	return lines


# The stop's festoon lights strung between two poles on the right of the road, the land's own touch.
static func _string_lights(out: Image, depth: float) -> void:
	var below := _below(depth)
	var from := floori(SIZE.x / 2.0 + _half_road(below) * 1.4)
	var to := mini(from + 54, SIZE.x - 2)
	var top := floori(HORIZON + below - 22.0)
	for pole in [from, to]:
		_fill(out, Rect2(pole, top, 2, HORIZON + below - top), POST)
	for x in range(from + 2, to):
		var along := float(x - from) / (to - from)
		var y := top + 1 + roundi(5.0 * 4.0 * along * (1.0 - along))
		out.set_pixel(x, y, Color("584b7a"))
		if (x - from) % 6 == 3:
			for spot in [Vector2i(x - 1, y + 1), Vector2i(x + 1, y + 1), Vector2i(x, y + 3)]:
				out.set_pixel(spot.x, spot.y, GLOW)
			out.set_pixel(x, y + 1, BULB)
			out.set_pixel(x, y + 2, BULB)


static func _fill(out: Image, rect: Rect2, color: Color) -> void:
	var from := Vector2i(rect.position.floor()).max(Vector2i.ZERO)
	var to := Vector2i(rect.end.ceil()).min(SIZE)
	for y in range(from.y, to.y):
		for x in range(from.x, to.x):
			out.set_pixel(x, y, color)
