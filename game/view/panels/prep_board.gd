class_name PrepBoard
extends Control

# The cutting board in the prep strip: draws what PrepSteps says is happening, and turns the mouse into its presses, drags
# and let-gos. The food is on the left, the bowl in the middle and the pile on the right. Spots on it go from (0, 0) at the
# top left to (1, 1) at the bottom right, whatever size it is.

signal happened(words: Array[String])
# Something a click sent has landed, with the words whose sounds waited for it.
signal landed(words: Array[String])

# How long the knife takes to come down.
const KNIFE_DOWN := 0.12
# The knife picture's edge (with its outline): this column, from this row down to just before that one.
const KNIFE_EDGE_COLUMN := 4
const KNIFE_EDGE_FROM := 7
const KNIFE_EDGE_TO := 15
# Board pictures are this many chunky pixels for each of theirs.
const BIG := 2.0
const WOOD := Color("d9a074")
const WOOD_EDGE := Color("a5673d")
const WOOD_GRAIN := Color("c98f5e")
const PENCIL := Color("5c3524")
const STICKER := Color("ffd45c")
# What each dish is built in, and what it looks like finished and packed.
const BASE := {"garden_salad": "bowl", "salad_sandwich": "plate", "pumpkin_wrap": "wrap_plain", "fruit_cup": "cup", "cut_chips": "tray"}
const PACKED := {"garden_salad": "bowl_lid", "salad_sandwich": "sandwich_paper", "pumpkin_wrap": "wrap_bag", "fruit_cup": "cup_lid", "cut_chips": "tray_chips"}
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
# The knife's edge in the cook trial, and the dotted line down through the food that says where it'll cut.
const EDGE := Color("ffd45c")
# What a click sends hops to where it goes this long, this high (of the board's height), and squashes as it lands this long.
const GLIDE := 0.25
const HOP := 0.2
const LAND := 0.12
# The words whose sounds wait for a hop to land.
const LANDING := ["drop", "pack", "stack", "done"]
# How long clicks take to roll a whole wrap.
const ROLL_TIME := 0.6

var steps: PrepSteps:
	set(value):
		steps = value
		_is_held = false
		popups.clear()
		glides.clear()
		shown_roll = 0.0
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
# What clicks sent, still on their way: each {kind ("bowl" or "pile"), k (its place there), picture, from, t, words}. Where
# it's going shows it only once it lands.
var glides: Array = []
# While a click's words are told, their sounds are to wait for its landing (see landed).
var hush := false
# How far the wrap looks rolled: clicks roll it over a moment, drags right under the mouse.
var shown_roll := 0.0
# For the cook trial's knife: each food's left edge and how wide its columns are, in board spots, as last measured.
var _lefts: Array = []
var _column := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Not clipped: the cook trial's knife reaches up past the board's top, as the pointer would.
	clip_contents = false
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
	# What's still going into the bowl is in before the bowl can be picked up.
	if steps.is_on_bowl(at) and steps.step == PrepSteps.STACK:
		_land("bowl")
	_is_held = true
	_mouse = at
	if size.x > 0.0:
		steps.shape = Vector2(1.0, size.y / size.x)
	var is_trial := CookTrial.is_on()
	if is_trial:
		_measure()
		# The cut lands on the food's columns, right where the knife's edge shows.
		var over := steps.food_at(at)
		if steps.step == PrepSteps.CHOP and over >= 0 and not steps.is_cut(over):
			at.x = cut_x(over, at.x)
	var said := steps.press(at)
	if is_trial and steps.last_cut >= 0:
		for word in said:
			if CookTrial.XP.has(word):
				popups[steps.last_cut] = {"word": word, "t": 0.0}
	_tell(said)
	_from = steps.held
	_follow_roll()


# The mouse moved over the board, with the button down or not.
func feed_drag(at: Vector2) -> void:
	_mouse = at
	if steps != null and _is_held:
		_tell(steps.drag_to(at))
		_follow_roll()


func feed_release(at: Vector2) -> void:
	_is_held = false
	if steps == null:
		return
	# Whatever's still going into the bowl is in before the bowl goes anywhere.
	if steps.held == "bowl":
		_land("bowl")
	var said := steps.release(at)
	refused = _from if ("nope" in said or "miss" in said) and steps.foods.has(_from) else ""
	_shake = SHAKE if refused != "" else 0.0
	if steps.clicked and ("drop" in said or "stack" in said):
		var is_pile := "stack" in said
		var words: Array[String] = []
		for word in said:
			if word in LANDING:
				words.append(word)
		glides.append({
			"kind": "pile" if is_pile else "bowl",
			"k": steps.stacked - 1 if is_pile else steps.in_bowl.size() - 1,
			"picture": PACKED[steps.dish] if is_pile else _bowl_picture(_from),
			"from": at, "t": 0.0, "words": words,
		})
		hush = true
	_from = ""
	_tell(said)
	hush = false


# Lands everything on its way at once: when the strip closes or stops, so nothing's left in the air.
func land_now() -> void:
	while not glides.is_empty():
		landed.emit(glides.pop_front().words)
	if steps != null:
		shown_roll = steps.rolled
	queue_redraw()


func _land(kind: String) -> void:
	for glide in glides.duplicate():
		if glide.kind == kind:
			glides.erase(glide)
			landed.emit(glide.words)


func _is_going(kind: String) -> bool:
	for glide in glides:
		if glide.kind == kind:
			return true
	return false


# How many of what's in the bowl are drawn there: not those still on their way.
func shown_in_bowl() -> int:
	if steps == null:
		return 0
	var going := 0
	for glide in glides:
		if glide.kind == "bowl":
			going += 1
	return maxi(steps.in_bowl.size() - going, 0)


# How many servings are drawn on the pile: not those still on their way.
func shown_stacked() -> int:
	if steps == null:
		return 0
	var going := 0
	for glide in glides:
		if glide.kind == "pile":
			going += 1
	return maxi(steps.stacked - going, 0)


# The finished serving is drawn packed: once its last piece has landed, and a wrap's rolled all the way.
func is_packed_shown() -> bool:
	return steps != null and steps.step == PrepSteps.STACK and not _is_going("bowl") \
		and (steps.dish != "pumpkin_wrap" or shown_roll >= 0.999)


# Where a hop ends: just where what it carries is drawn once it's there.
func glide_to(glide: Dictionary) -> Vector2:
	if glide.kind == "pile":
		return _pile_spot(glide.k, 0.0)
	return _bowl_spot(PrepSteps.BOWL, glide.k, glide.k + 1)


# Where a hop is now: across, quick then slowing, and up and over.
func glide_at(glide: Dictionary) -> Vector2:
	var along := clampf(glide.t / GLIDE, 0.0, 1.0)
	var eased := 1.0 - (1.0 - along) * (1.0 - along)
	var from: Vector2 = glide.from
	return from.lerp(glide_to(glide), eased) - Vector2(0.0, sin(along * PI) * HOP)


func _follow_roll() -> void:
	if steps != null and steps.held == "roll":
		shown_roll = steps.rolled


# Where a cut at x on food i lands in the cook trial: on the nearest line between its columns, on the food.
func cut_x(i: int, x: float) -> float:
	_measure()
	if i >= _lefts.size() or _column <= 0.0:
		return x
	var left: float = _lefts[i]
	var span := steps.span_of(i)
	return clampf(left + roundf((x - left) / _column) * _column, span.x, span.y)


# Where the knife's edge is, in the cook trial's chop: over the food under the mouse, where a click would cut it. INF when
# there's no knife.
func knife_edge() -> float:
	if steps == null or steps.step != PrepSteps.CHOP or not CookTrial.is_on() or _mouse.y < 0.0:
		return INF
	var over := steps.food_at(_mouse)
	if over < 0 or steps.is_cut(over):
		return INF
	return cut_x(over, _mouse.x)


# Over a food to chop in the cook trial, the knife is the pointer, so the mouse's own arrow hides.
func hides_pointer() -> bool:
	return knife_edge() != INF


# Where what's carried is drawn: with the mouse, but never off the board.
func held_at() -> Vector2:
	return steps.hand.clamp(Vector2.ZERO, Vector2.ONE) if steps != null else Vector2.ZERO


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
		_mouse = Vector2(-1.0, -1.0)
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
	for glide in glides:
		glide.t += delta
	while not glides.is_empty() and glides[0].t >= GLIDE + LAND:
		landed.emit(glides.pop_front().words)
	if steps != null:
		if steps.held == "roll" or shown_roll > steps.rolled:
			shown_roll = steps.rolled
		else:
			shown_roll = move_toward(shown_roll, steps.rolled, delta / ROLL_TIME)
	var shape := Cursors.NONE if hides_pointer() else Control.CURSOR_POINTING_HAND
	if mouse_default_cursor_shape != shape:
		mouse_default_cursor_shape = shape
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
func _texture(texture: Texture2D, spot: Vector2, tint := Color.WHITE, squash := 1.0, grow := 1.0, wide := 1.0) -> void:
	var dot := _dot()
	var big := texture.get_size() * dot * Vector2(wide, squash) * grow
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
		# The last serving, still hopping on.
		_draw_glides()
		return
	_draw_food()
	if steps.held != "bowl":
		_draw_bowl(PrepSteps.BOWL)
	_draw_pile(steps, 0.0, 1.0)
	_draw_held()
	_draw_glides()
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
	_lefts = []
	_column = px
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
		_lefts.append(left)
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
		_draw_knife(over, knife_edge())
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


# The cook trial's knife: the pointer, sliding across above food i with its edge at edge, on a line between the food's
# columns, and a dotted line down through the food from it. It comes down into the food when it cuts.
func _draw_knife(i: int, edge: float) -> void:
	var dot := _dot()
	var px := _food_px()
	var icon := Icons.texture(steps.foods[i])
	var bottom := _at(Vector2(0.0, 0.6)).y + icon.get_size().y * dot * 0.5
	var top := bottom - icon.get_size().y * px
	var x := roundf(edge * size.x)
	var knife := PrepPictures.texture("knife")
	var big := knife.get_size() * dot
	var is_down := _knife > 0.0
	var tip := _at(Vector2(0.0, 0.6)).y if is_down else top - px - dot
	if not is_down:
		var y := tip + dot
		while y < bottom + px:
			draw_rect(Rect2(Vector2(x - dot * 0.5, y), Vector2(dot, dot)), Color(EDGE, 0.8))
			y += dot * 2.0
	# The picture's edge column sits on x, and is drawn over bright.
	var corner := Vector2(x - (KNIFE_EDGE_COLUMN + 0.5) * dot, tip - big.y).round()
	draw_texture_rect(knife, Rect2(corner, big), false)
	draw_rect(Rect2(Vector2(corner.x + KNIFE_EDGE_COLUMN * dot, corner.y + KNIFE_EDGE_FROM * dot), Vector2(dot, (KNIFE_EDGE_TO - KNIFE_EDGE_FROM) * dot)), EDGE)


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


# What's in the bowl so far, or the packed serving once it's finished, at spot. What's still on its way in isn't drawn yet.
func _draw_bowl(spot: Vector2) -> void:
	var dish := steps.dish
	if is_packed_shown():
		_picture(PACKED[dish], spot)
		return
	var shown := shown_in_bowl()
	# What it still takes, faint, above it, in the order a sandwich goes.
	var left: Array = PrepSteps.NEEDS[dish].duplicate()
	for i in shown:
		left.erase(steps.in_bowl[i])
	for i in left.size():
		_pieces(left[i], Vector2(spot.x + (i - (left.size() - 1) * 0.5) * 0.06, 0.16), Color(1.0, 1.0, 1.0, STILL_TAKES))
	match dish:
		"salad_sandwich":
			_picture("plate", Vector2(spot.x, spot.y + 0.2))
		"pumpkin_wrap":
			if steps.is_filled() and shown == steps.in_bowl.size():
				var left_to_roll := 1.0 - shown_roll
				if left_to_roll > 0.02:
					_picture("wrap_flat", flat_at(spot), Color.WHITE, maxf(left_to_roll, 0.15))
				var log := log_at(spot)
				if log != Vector2.INF:
					_picture("wrap_rolled", log)
				# Marks either side say to drag across.
				for side in [-1.0, 1.0]:
					draw_rect(Rect2(_at(spot + Vector2(side * 0.1, 0.0)), Vector2(_dot() * 2.0, _dot())), PENCIL)
				return
			_picture("wrap_plain", spot)
		_:
			_picture(BASE[dish], spot)
	for i in shown:
		_picture(_bowl_picture(steps.in_bowl[i]), _bowl_spot(spot, i, shown))


# What a piece looks like in the bowl: a layer on a sandwich, a little heap of pieces in anything else.
func _bowl_picture(food: String) -> String:
	if steps.dish == "salad_sandwich":
		return LAYER_PICTURES[food]
	var pieces := PrepPictures.pieces_of(food)
	return pieces if pieces != "" else "slice_bread"


# Where piece i of the many drawn in the bowl at spot goes.
func _bowl_spot(spot: Vector2, i: int, many: int) -> Vector2:
	match steps.dish:
		"salad_sandwich":
			var y := spot.y + 0.2 - _high("plate") * 0.6
			for j in i:
				y -= _high(LAYER_PICTURES[steps.in_bowl[j]]) * 0.8
			return Vector2(spot.x, y)
		"pumpkin_wrap":
			return spot + Vector2((i - 0.5) * 0.04, -0.02)
		_:
			return spot + Vector2((i - (many - 1) * 0.5) * 0.035, -0.14 - i * 0.03)


# What clicks sent, on their way: bigger at the top of the hop as if nearer, then a squash and a bounce as it lands.
func _draw_glides() -> void:
	for glide in glides:
		var texture := PrepPictures.texture(glide.picture)
		var along := clampf(glide.t / GLIDE, 0.0, 1.0)
		var landing := clampf((glide.t - GLIDE) / LAND, 0.0, 1.0) if glide.t > GLIDE else 0.0
		var grow := 1.0 + 0.15 * sin(along * PI)
		var give := (1.0 - landing) * (1.0 if glide.t >= GLIDE else 0.0)
		_texture(texture, glide_at(glide), Color.WHITE, 1.0 - 0.25 * give, grow, 1.0 + 0.25 * give)


# Where the rolled-up part of a filled wrap at spot is drawn: it starts on the flat part's top edge and comes down it as it
# rolls, and the two together are kept in the middle of spot (see flat_at). INF before rolling starts, when there's only
# the flat wrap.
func log_at(spot: Vector2) -> Vector2:
	if steps == null or shown_roll <= 0.0:
		return Vector2.INF
	return Vector2(spot.x, _log_y(spot) + _wrap_shift(spot))


# Where the flat part of a filled wrap at spot is drawn, as it shrinks up towards its bottom edge: moved up or down so that
# it and the rolled part together, as you see them, stay in the middle of spot.
func flat_at(spot: Vector2) -> Vector2:
	return Vector2(spot.x, spot.y + _wrap_shift(spot))


# Where the rolled part would be with the flat part standing at spot.
func _log_y(spot: Vector2) -> float:
	var high := _high("wrap_flat")
	var start := spot.y - high * 0.5
	var rest := spot.y + high * 0.5 - _seen_below("wrap_rolled")
	return lerpf(start, rest, shown_roll) + 2.0 * _dot() / size.y


# How far up or down the wrap's two parts move together to keep what you see of them in the middle of spot.
func _wrap_shift(spot: Vector2) -> float:
	if steps == null or shown_roll <= 0.0:
		return 0.0
	var row := _dot() / maxf(size.y, 1.0)
	var bottom := spot.y + _high("wrap_flat") * 0.5
	var log_y := _log_y(spot)
	var log_rows := _seen("wrap_rolled")
	var log_corner := log_y - _high("wrap_rolled") * 0.5
	var top := log_corner + log_rows.x * row
	var low := log_corner + (log_rows.y + 1) * row
	var left_to_roll := 1.0 - shown_roll
	if left_to_roll > 0.02:
		# The flat part stands on its bottom, squashed upwards.
		var squash := maxf(left_to_roll, 0.15)
		var flat_rows := _seen("wrap_flat")
		var flat_corner := bottom - _high("wrap_flat") * squash
		top = minf(top, flat_corner + flat_rows.x * row * squash)
		low = maxf(low, flat_corner + (flat_rows.y + 1) * row * squash)
	return spot.y - (top + low) * 0.5


# How far below its middle a board picture's lowest row you can see ends, in board spots.
func _seen_below(name: String) -> float:
	var image := PrepPictures.texture(name).get_image()
	return (_seen(name).y + 1 - image.get_height() * 0.5) * _dot() / maxf(size.y, 1.0)


# The first and last rows of a board picture you can see.
func _seen(name: String) -> Vector2i:
	var image := PrepPictures.texture(name).get_image()
	var rows := Vector2i(0, image.get_height() - 1)
	while rows.x < rows.y and not _is_row_seen(image, rows.x):
		rows.x += 1
	while rows.y > rows.x and not _is_row_seen(image, rows.y):
		rows.y -= 1
	return rows


static func _is_row_seen(image: Image, y: int) -> bool:
	for x in image.get_width():
		if image.get_pixel(x, y).a > 0.0:
			return true
	return false


# What's carried goes with the mouse.
func _draw_held() -> void:
	match steps.held:
		"", "roll":
			pass
		"bowl":
			_draw_bowl(held_at())
		_:
			_picture(PrepPictures.piece_of(steps.held), held_at())


# Where a serving on the pile goes: two side by side, then up.
func _pile_spot(k: int, off: float) -> Vector2:
	return Vector2(0.86 + (k % 2) * 0.09 + off, 0.78 - (k / 2) * 0.34)


# The finished servings on the pile, with the maker's sticker on the top one. An empty pile shows faintly where they go.
func _draw_pile(on: PrepSteps, off: float, fade: float) -> void:
	var tint := Color(1.0, 1.0, 1.0, fade if off > 0.0 else 1.0)
	var packed: String = PACKED[on.dish]
	# What's still hopping onto this pile shows once it's there.
	var many := shown_stacked() if on == steps else on.stacked
	if many == 0:
		_picture(packed, _pile_spot(0, off), Color(1.0, 1.0, 1.0, STILL_TAKES * 0.6))
		return
	for k in many:
		_picture(packed, _pile_spot(k, off), tint)
	if maker != "":
		_sticker(_pile_spot(many - 1, off), tint)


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
