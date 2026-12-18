class_name PrepBoard
extends Control

# The cutting board in the prep strip: draws what PrepSteps says is happening, and turns the mouse into its presses, drags
# and let-gos. The food is on the left, the bowl in the middle and the pile on the right. Spots on it go from (0, 0) at the
# top left to (1, 1) at the bottom right, whatever size it is.

signal happened(words: Array[String])

# How long the knife takes to come down.
const KNIFE_DOWN := 0.12
# Board pictures are this many chunky pixels for each of theirs.
const BIG := 2.0
const WOOD := Color("d9a074")
const WOOD_EDGE := Color("a5673d")
const WOOD_GRAIN := Color("c98f5e")
const PENCIL := Color("5c3524")
const STICKER := Color("ffd45c")
# What each dish is built in, and what it looks like finished and packed.
const BASE := {"garden_salad": "bowl", "salad_sandwich": "plate", "pumpkin_wrap": "wrap_plain", "fruit_cup": "cup"}
const PACKED := {"garden_salad": "bowl_lid", "salad_sandwich": "sandwich_paper", "pumpkin_wrap": "wrap_bag", "fruit_cup": "cup_lid"}
const LAYER_PICTURES := {"loaves": "slice_bread", "lettuces": "layer_lettuce", "tomatoes": "layer_tomato"}
# How see-through what the bowl still takes is drawn over it.
const STILL_TAKES := 0.3
# How long a pile shakes when the bowl won't take a piece from it.
const SHAKE := 0.25
# For the cook trial (see CookTrial): whole foods are drawn this much bigger, so their marks are easy to aim at, and how a
# cut went shows over the food this long.
const FOOD_BIG := 2.0
const POP := 0.5
const POP_COLORS := {"spot_on": Color("ffd45c"), "near_enough": PlainLook.CREAM, "bit_off": PlainLook.FAINT}

var steps: PrepSteps:
	set(value):
		steps = value
		_is_held = false
		popups.clear()
		_measured = Vector2.ZERO
		queue_redraw()
# Whose name goes on the stickers.
var maker := ""
var _is_held := false
# Where the mouse is, for the knife over the food it's on.
var _mouse := Vector2(-1.0, -1.0)
var _knife := 0.0
# The food whose piece last went back to its pile, and how long it still shakes.
var refused := ""
# How each food's last cut went, for the cook trial: food index to {word, t}.
var popups := {}
# The board size the foods' marks were last measured at.
var _measured := Vector2.ZERO
var _shake := 0.0
var _from := ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents = true
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


# How big a board pixel is, on screen.
func dot() -> float:
	return _dot()


# The middle of serving k on the pile, in the board's own units: where it flies to the fridge from.
func pile_point(k: int) -> Vector2:
	return _at(_pile_spot(k, 0.0))


func feed_press(at: Vector2) -> void:
	if steps == null:
		return
	_is_held = true
	_mouse = at
	if size.x > 0.0:
		steps.shape = Vector2(1.0, size.y / size.x)
	var is_trial := CookTrial.is_on()
	if is_trial:
		_measure()
	var said := steps.press(at)
	if is_trial and steps.last_cut >= 0:
		for word in said:
			if CookTrial.XP.has(word):
				popups[steps.last_cut] = {"word": word, "t": 0.0}
	_tell(said)
	_from = steps.held


# The mouse moved over the board, with the button down or not.
func feed_drag(at: Vector2) -> void:
	_mouse = at
	if steps != null and _is_held:
		_tell(steps.drag_to(at))


func feed_release(at: Vector2) -> void:
	_is_held = false
	if steps == null:
		return
	var said := steps.release(at)
	refused = _from if ("nope" in said or "miss" in said) and steps.foods.has(_from) else ""
	_shake = SHAKE if refused != "" else 0.0
	_from = ""
	_tell(said)


func _gui_input(event: InputEvent) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			feed_press(event.position / size)
		else:
			feed_release(event.position / size)
		accept_event()
	elif event is InputEventMouseMotion:
		feed_drag(event.position / size)
		accept_event()


func _notification(what: int) -> void:
	# Whatever's held goes back when the window loses the mouse, so nothing's left stuck to it.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and steps != null:
		_is_held = false
		_tell(steps.let_go())
	elif what == NOTIFICATION_MOUSE_EXIT:
		_mouse = Vector2(-1.0, -1.0)


func _process(delta: float) -> void:
	_knife = maxf(_knife - delta, 0.0)
	_shake = maxf(_shake - delta, 0.0)
	for i in popups.keys():
		popups[i].t += delta
		if popups[i].t >= POP:
			popups.erase(i)
	if is_visible_in_tree():
		queue_redraw()


func _tell(words: Array[String]) -> void:
	if "cut" in words:
		_knife = KNIFE_DOWN
	if not words.is_empty():
		happened.emit(words)
	queue_redraw()


# ---- Drawing

func _dot() -> float:
	return Pixels.of(self) * BIG if is_inside_tree() else 6.0


func _at(spot: Vector2) -> Vector2:
	return spot * size


# A board picture with its middle at a board spot.
func _picture(name: String, spot: Vector2, tint := Color.WHITE, squash := 1.0) -> void:
	_texture(PrepPictures.texture(name), spot, tint, squash)


# grow makes it bigger upwards, standing on the same spot.
func _texture(texture: Texture2D, spot: Vector2, tint := Color.WHITE, squash := 1.0, grow := 1.0) -> void:
	var dot := _dot()
	var big := texture.get_size() * dot * Vector2(1.0, squash) * grow
	var corner := (_at(spot) - Vector2(big.x * 0.5, big.y - texture.get_size().y * dot * 0.5)).round()
	draw_texture_rect(texture, Rect2(corner, big), false, tint)


# How high a picture is, in board spots.
func _high(name: String) -> float:
	return PrepPictures.texture(name).get_size().y * _dot() / maxf(size.y, 1.0)


func _draw() -> void:
	var dot := _dot()
	# The board, with a few lines of grain.
	draw_rect(Rect2(Vector2.ZERO, size), WOOD_EDGE)
	draw_rect(Rect2(Vector2.ONE * dot, size - Vector2.ONE * dot * 2.0), WOOD)
	for i in 5:
		var y := roundf(size.y * (0.15 + i * 0.17) / dot) * dot
		var from := fposmod(i * 97.0, size.x * 0.5)
		draw_rect(Rect2(Vector2(from, y), Vector2(size.x * 0.3, dot * 0.5)), WOOD_GRAIN)
	if steps == null:
		return
	if steps.is_done():
		_draw_pile(steps, 0.0, 1.0)
		return
	_draw_food()
	if steps.held != "bowl":
		_draw_bowl(PrepSteps.BOWL)
	_draw_pile(steps, 0.0, 1.0)
	_draw_held()
	if not popups.is_empty():
		_draw_popups()


# A chopped food's pile of pieces: its own picture, or slices for bread.
func _pieces(food: String, spot: Vector2, tint := Color.WHITE) -> void:
	var pieces := PrepPictures.pieces_of(food)
	if pieces != "":
		_picture(pieces, spot, tint)
	else:
		_picture("slice_bread", spot, tint)


# Where piece k of a pile lies, around a food's spot: rows of three from the bottom, each row nudged along, so it looks
# heaped. Bread's slices lean in a stack instead.
func _heap_spot(food: String, spot: Vector2, k: int) -> Vector2:
	var dot := _dot()
	var piece := PrepPictures.texture(PrepPictures.piece_of(food)).get_size() * dot / size.max(Vector2.ONE)
	# Steps are whole chunky pixels, so every piece's edges stay crisp and they're easy to count.
	if food == "loaves":
		return spot + Vector2((k % 2) * dot / maxf(size.x, 1.0), 0.18 - k * dot * 2.0 / maxf(size.y, 1.0))
	var row := k / 3
	var across := roundf(piece.x * size.x * 1.1 / dot) * dot / maxf(size.x, 1.0)
	var up := roundf(piece.y * size.y * 0.8 / dot) * dot / maxf(size.y, 1.0)
	return spot + Vector2(((k % 3) - 1 + (row % 2) * 0.5) * across, 0.16 - row * up)


# A chopped food's pile, one picture for each piece left.
func _draw_heap(food: String, spot: Vector2) -> void:
	if food == refused and _shake > 0.0:
		# Two board pixels either way, a few times over.
		spot.x += (2.0 if int(_shake * 32.0) % 2 == 0 else -2.0) * _dot() / maxf(size.x, 1.0)
	for k in steps.left_of(food):
		_picture(PrepPictures.piece_of(food), _heap_spot(food, spot, k))


# Where each food's cuts should go and how far across it reaches, from its picture as drawn, for the cook trial. Each mark
# is on a whole column of the picture, across the part you can see. Done again only when the board's size changes.
func measure_food() -> void:
	if steps == null or size.x <= 0.0:
		return
	var food_px := _food_px()
	var px := food_px / size.x
	var spans := []
	var marks := []
	for i in steps.foods.size():
		var image := Icons.texture(steps.foods[i]).get_image()
		var first := image.get_width()
		var last := -1
		for x in image.get_width():
			for y in image.get_height():
				if image.get_pixel(x, y).a > 0.0:
					first = mini(first, x)
					last = maxi(last, x)
					break
		# Its left edge where it's drawn, on a whole unit, so ticks and gaps line up.
		var left := roundf(steps.food_x(i) * size.x - image.get_width() * food_px * 0.5) / size.x
		var wide := last + 1 - first
		spans.append(Vector2(left + first * px, left + (last + 1) * px))
		# Evenly apart on whole columns, around the middle of what you can see.
		var gap := maxi(roundi(wide / (PrepSteps.CUTS + 1.0)), 1)
		var middle := first + roundi(wide * 0.5)
		var at := []
		for k in PrepSteps.CUTS:
			at.append(left + (middle + (k - (PrepSteps.CUTS - 1) / 2) * gap) * px)
		marks.append(at)
	steps.spans = spans
	steps.marks = marks
	_measured = size


# How big a pixel of a whole food is drawn in the cook trial: FOOD_BIG times the usual, or less if that wouldn't fit its slot
# or under the top of the board with its ticks. Always whole pixels of the screen.
func _food_px() -> float:
	var dot := _dot()
	var screen := dot / BIG
	var picture := Icons.texture(steps.foods[0]).get_size()
	var slot := (PrepSteps.FOOD_TO - PrepSteps.FOOD_FROM) * size.x / maxf(steps.foods.size(), 1.0)
	var bottom := 0.6 * size.y + picture.y * dot * 0.5
	var most := minf(slot * 0.9 / picture.x, bottom / (picture.y + 1.0))
	return maxf(minf(dot * FOOD_BIG, floorf(most / screen) * screen), dot)


func _measure() -> void:
	if _measured != size:
		measure_food()


func _draw_food() -> void:
	var dot := _dot()
	var is_trial := CookTrial.is_on()
	if is_trial:
		_measure()
	for i in steps.foods.size():
		var spot := Vector2(steps.food_x(i), 0.6)
		if steps.is_cut(i):
			_draw_heap(steps.foods[i], spot)
			continue
		var icon := Icons.texture(steps.foods[i])
		if is_trial:
			_draw_big_food(i, icon, spot)
			continue
		_texture(icon, spot)
		# Each cut so far is a gap across it.
		var wide := icon.get_size().x * dot
		for j in steps.cuts[i]:
			var x := roundf(_at(spot).x - wide * 0.5 + wide * (j + 1) / (PrepSteps.CUTS + 1.0))
			draw_rect(Rect2(Vector2(x, size.y * 0.3), Vector2(dot * 0.5, size.y * 0.55)), WOOD)
	if steps.step != PrepSteps.CHOP:
		return
	# The knife hangs over the food under the mouse, and comes down when it cuts.
	var over := steps.food_at(_mouse) if _mouse.y >= 0.0 else -1
	if over < 0 or steps.is_cut(over):
		return
	var lift := 0.0 if _knife > 0.0 else 0.12
	if is_trial:
		# Over the whole food, so it reaches every mark.
		var span := steps.span_of(over)
		_picture("knife", Vector2(clampf(_mouse.x, span.x, span.y), 0.4 - lift))
	else:
		_picture("knife", Vector2(clampf(_mouse.x, steps.food_x(over) - 0.04, steps.food_x(over) + 0.04), 0.4 - lift))


# A whole food in the cook trial: bigger, with pencil ticks at its top and bottom edges where its cuts should go, and a gap
# where each cut really landed.
func _draw_big_food(i: int, icon: Texture2D, spot: Vector2) -> void:
	var dot := _dot()
	var px := _food_px()
	_texture(icon, spot, Color.WHITE, 1.0, px / dot)
	var bottom := _at(spot).y + icon.get_size().y * dot * 0.5
	var top := bottom - icon.get_size().y * px
	var left := roundf(_at(spot).x - icon.get_size().x * px * 0.5)
	for x in steps.cut_spots[i]:
		var gap := left + roundf((x * size.x - left) / px) * px
		draw_rect(Rect2(Vector2(gap - dot * 0.5, top + px), Vector2(dot, bottom - top - px * 2.0)), WOOD)
	var at := steps.marks_of(i)
	for k in at.size():
		# A tick a cut's used up fades, so it's clear which are still to cut.
		var ink := PENCIL if not steps.is_mark_used(i, k) else Color(PENCIL, 0.35)
		var x := roundf(at[k] * size.x - dot * 0.5)
		draw_rect(Rect2(Vector2(x, top - px), Vector2(dot, px)), ink)
		draw_rect(Rect2(Vector2(x, bottom), Vector2(dot, px)), ink)


# How each food's last cut went, floating up over it and fading.
func _draw_popups() -> void:
	var dot := _dot()
	for i in popups:
		var along: float = clampf(popups[i].t / POP, 0.0, 1.0)
		var word: String = popups[i].word
		var text: String = CookTrial.WORDS[word]
		var ink: Color = POP_COLORS[word]
		ink.a = 1.0 - along * along
		var font_size := Brush.WORDS - 2
		var wide := Brush.words_size(text, -1.0, font_size).x
		var icon := Icons.texture(steps.foods[i])
		var top := _at(Vector2(0.0, 0.6)).y + icon.get_size().y * (dot * 0.5 - _food_px())
		var x := clampf(steps.food_x(i) * size.x - wide * 0.5, dot, size.x - wide - dot)
		var base := maxf(top - dot * 3.0 - along * dot * 4.0, Brush.capital(font_size) + dot * 2.0)
		Brush.write_edged(self, text, Vector2(x, base), ink, font_size)


# What's in the bowl so far, or the packed serving once it's finished, at spot.
func _draw_bowl(spot: Vector2) -> void:
	var dish := steps.dish
	if steps.step == PrepSteps.STACK:
		_picture(PACKED[dish], spot)
		return
	# What it still takes, faint, above it, in the order a sandwich goes.
	var left: Array = PrepSteps.NEEDS[dish].duplicate()
	for had in steps.in_bowl:
		left.erase(had)
	for i in left.size():
		_pieces(left[i], Vector2(spot.x + (i - (left.size() - 1) * 0.5) * 0.06, 0.16), Color(1.0, 1.0, 1.0, STILL_TAKES))
	match dish:
		"salad_sandwich":
			var y := spot.y + 0.2
			_picture("plate", Vector2(spot.x, y))
			y -= _high("plate") * 0.6
			for food in steps.in_bowl:
				var name: String = LAYER_PICTURES[food]
				_picture(name, Vector2(spot.x, y))
				y -= _high(name) * 0.8
		"pumpkin_wrap":
			if steps.is_filled():
				var left_to_roll := 1.0 - steps.rolled
				if left_to_roll > 0.02:
					_picture("wrap_flat", spot, Color.WHITE, maxf(left_to_roll, 0.15))
				var log := log_at(spot)
				if log != Vector2.INF:
					_picture("wrap_rolled", log)
				# Marks either side say to drag across.
				for side in [-1.0, 1.0]:
					draw_rect(Rect2(_at(spot + Vector2(side * 0.1, 0.0)), Vector2(_dot() * 2.0, _dot())), PENCIL)
			else:
				_picture("wrap_plain", spot)
				for i in steps.in_bowl.size():
					_pieces(steps.in_bowl[i], spot + Vector2((i - 0.5) * 0.04, -0.02))
		_:
			_picture(BASE[dish], spot)
			for i in steps.in_bowl.size():
				_pieces(steps.in_bowl[i], spot + Vector2((i - (steps.in_bowl.size() - 1) * 0.5) * 0.035, -0.14 - i * 0.03))


# Where the rolled-up part of a filled wrap at spot is drawn: on the flat wrap's top edge, which comes down as it rolls, and
# no lower than its middle. INF before rolling starts, when there's only the flat wrap.
func log_at(spot: Vector2) -> Vector2:
	if steps == null or steps.rolled <= 0.0:
		return Vector2.INF
	var high := _high("wrap_flat")
	var top := spot.y + high * 0.5 - high * maxf(1.0 - steps.rolled, 0.15)
	return Vector2(spot.x, minf(top, spot.y))


# What's carried goes with the mouse.
func _draw_held() -> void:
	match steps.held:
		"", "roll":
			pass
		"bowl":
			_draw_bowl(steps.hand)
		_:
			_picture(PrepPictures.piece_of(steps.held), steps.hand)


# Where a serving on the pile goes: two side by side, then up.
func _pile_spot(k: int, off: float) -> Vector2:
	return Vector2(0.86 + (k % 2) * 0.09 + off, 0.78 - (k / 2) * 0.34)


# The finished servings on the pile, with the maker's sticker on the top one. An empty pile shows faintly where they go.
func _draw_pile(on: PrepSteps, off: float, fade: float) -> void:
	var tint := Color(1.0, 1.0, 1.0, fade if off > 0.0 else 1.0)
	var packed: String = PACKED[on.dish]
	if on.stacked == 0:
		_picture(packed, _pile_spot(0, off), Color(1.0, 1.0, 1.0, STILL_TAKES * 0.6))
		return
	for k in on.stacked:
		_picture(packed, _pile_spot(k, off), tint)
	if maker != "":
		_sticker(_pile_spot(on.stacked - 1, off), tint)


# A small sticker with the maker's first letter on it.
func _sticker(spot: Vector2, tint: Color) -> void:
	var dot := _dot()
	var words := maker.left(1).to_upper()
	var font_size := Brush.WORDS - 5
	var wide := Brush.words_size(words, -1.0, font_size).x + dot
	var high := Brush.capital(font_size) + dot
	var corner := (_at(spot) + Vector2(-wide * 0.5, dot * 1.5)).round()
	draw_rect(Rect2(corner, Vector2(wide, high)), STICKER * tint)
	Brush.write(self, words, corner + Vector2(dot * 0.5, high - dot * 0.5), Brush.DARK * tint, font_size)
