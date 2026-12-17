class_name PrepBoard
extends Control

# The cutting board in the prep strip: draws what PrepSteps says is happening, and turns the mouse into its presses, drags
# and holds. Spots on it go from (0, 0) at the top left to (1, 1) at the bottom right, whatever size it is.

signal happened(words: Array[String])

# How long the knife takes to come down, and a packed row to slide off into the fridge.
const KNIFE_DOWN := 0.12
const SLIDE := 0.25
# Board pictures are this many chunky pixels for each of theirs.
const BIG := 2.0
const WOOD := Color("d9a074")
const WOOD_EDGE := Color("a5673d")
const WOOD_GRAIN := Color("c98f5e")
const PENCIL := Color("5c3524")
const STICKER := Color("ffd45c")
# What each dish looks like in the row, before and after it's packed.
const PLATED := {"garden_salad": "bowl_full", "salad_sandwich": "sandwich", "pumpkin_wrap": "wrap_rolled", "fruit_cup": "cup_full"}
const PACKED := {"garden_salad": "bowl_lid", "salad_sandwich": "sandwich_paper", "pumpkin_wrap": "wrap_bag", "fruit_cup": "cup_lid"}
const LAYER_PICTURES := {"bread": "slice_bread", "lettuce": "layer_lettuce", "tomato": "layer_tomato"}

var steps: PrepSteps:
	set(value):
		steps = value
		_is_held = false
		queue_redraw()
# Whose name goes on the stickers.
var maker := ""
var _is_held := false
var _knife := 0.0
var _time := 0.0
var _leaving: PrepSteps = null
var _leaving_for := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents = true
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


# The packed row goes off to the right, into the fridge, while the next lot's board starts.
func slide_out(packed: PrepSteps) -> void:
	_leaving = packed
	_leaving_for = SLIDE
	queue_redraw()


func feed_press(at: Vector2) -> void:
	if steps == null:
		return
	_is_held = true
	_tell(steps.press(at))


func feed_drag(at: Vector2) -> void:
	if steps != null and _is_held:
		_tell(steps.drag_to(at))


func feed_release() -> void:
	_is_held = false
	if steps != null:
		steps.release()


func _gui_input(event: InputEvent) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			feed_press(event.position / size)
		else:
			feed_release()
		accept_event()
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		feed_drag(event.position / size)
		accept_event()


func _process(delta: float) -> void:
	_time += delta
	_knife = maxf(_knife - delta, 0.0)
	if _leaving != null:
		_leaving_for -= delta
		if _leaving_for <= 0.0:
			_leaving = null
	if _is_held and steps != null:
		_tell(steps.hold(delta))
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


func _texture(texture: Texture2D, spot: Vector2, tint := Color.WHITE, squash := 1.0) -> void:
	var dot := _dot()
	var big := texture.get_size() * dot * Vector2(1.0, squash)
	var corner := (_at(spot) - Vector2(big.x * 0.5, big.y - texture.get_size().y * dot * 0.5)).round()
	draw_texture_rect(texture, Rect2(corner, big), false, tint)


func _draw() -> void:
	var dot := _dot()
	# The board, with a few lines of grain.
	draw_rect(Rect2(Vector2.ZERO, size), WOOD_EDGE)
	draw_rect(Rect2(Vector2.ONE * dot, size - Vector2.ONE * dot * 2.0), WOOD)
	for i in 5:
		var y := roundf(size.y * (0.15 + i * 0.17) / dot) * dot
		var from := fposmod(i * 97.0, size.x * 0.5)
		draw_rect(Rect2(Vector2(from, y), Vector2(size.x * 0.3, dot * 0.5)), WOOD_GRAIN)
	if _leaving != null:
		_draw_row(_leaving, (1.0 - _leaving_for / SLIDE) * 0.7, clampf(_leaving_for / SLIDE, 0.0, 1.0))
	if steps == null:
		return
	match steps.step:
		PrepSteps.CHOP:
			_draw_chop()
		PrepSteps.TOGETHER:
			_draw_together()
		PrepSteps.PACK:
			_draw_row(steps, 0.0, 1.0)
		PrepSteps.DONE:
			if _leaving == null:
				_draw_row(steps, 0.7, 0.0)


# What's in the dish: each kind once, as it goes in.
func _items() -> Array:
	return Dishes.RECIPES[steps.dish].takes.keys()


func _item_x(i: int, many: int) -> float:
	return 0.16 + (i + 0.5) * 0.62 / many


# Each kind's turn to be cut comes after the one before. Bread and wraps stay whole.
func _is_cut(i: int, many: int) -> bool:
	return steps.cuts >= ceili((i + 1) * PrepSteps.CUTS / float(many))


func _tick_x(j: int) -> float:
	return 0.16 + (j + 0.5) * 0.62 / PrepSteps.CUTS


func _draw_chop() -> void:
	var dot := _dot()
	var items := _items()
	for i in items.size():
		var spot := Vector2(_item_x(i, items.size()), 0.55)
		var pieces := PrepPictures.pieces_of(items[i])
		if _is_cut(i, items.size()) and pieces != "":
			_picture(pieces, spot)
		elif _is_cut(i, items.size()) and items[i] == "loaves":
			_picture("slice_bread", spot)
		else:
			_texture(Icons.texture(items[i]), spot)
	# Pencil ticks where the cuts still to come go, and the knife over the next.
	for j in range(steps.cuts, PrepSteps.CUTS):
		var x := roundf(_tick_x(j) * size.x / dot) * dot
		draw_rect(Rect2(Vector2(x, size.y * 0.22), Vector2(dot * 0.5, dot * 2.0)), PENCIL)
	var next := mini(steps.cuts, PrepSteps.CUTS - 1)
	var lift := 0.0 if _knife > 0.0 else 0.12
	_picture("knife", Vector2(_tick_x(next) + 0.03, 0.42 - lift))


func _draw_together() -> void:
	var dot := _dot()
	match steps.gesture():
		"toss":
			var jiggle := Vector2(sin(_time * 38.0) * dot * 0.8 / size.x, 0.0) if _is_held else Vector2.ZERO
			_picture("bowl_full" if steps.together > 0.35 else "bowl", Vector2(0.45, 0.6) + jiggle)
			if steps.together <= 0.35:
				for i in _items().size():
					var pieces := PrepPictures.pieces_of(_items()[i])
					if pieces != "":
						_picture(pieces, Vector2(0.38 + i * 0.07, 0.3 + steps.together * 0.5))
		"stack":
			var many := roundi(steps.together * PrepSteps.LAYERS.size())
			var y := 0.78
			for i in many:
				var name: String = LAYER_PICTURES[PrepSteps.LAYERS[i]]
				_picture(name, Vector2(0.45, y))
				y -= PrepPictures.texture(name).get_size().y * dot / size.y * 0.8
			# The docket, clipped to the board, says the order.
			_picture("docket", Vector2(0.86, 0.55))
			for i in PrepSteps.LAYERS.size():
				var ink := PlainLook.HIGHLIGHT if i == many else (Brush.DARK if i > many else Chunky.FAINT)
				Brush.write(self, PrepSteps.LAYERS[i].capitalize(), Vector2(size.x * 0.62, size.y * (0.3 + i * 0.17)), ink, Brush.WORDS - 3)
		"roll":
			var left := 1.0 - steps.together
			if left > 0.02:
				_picture("wrap_flat", Vector2(0.45, 0.6), Color.WHITE, maxf(left, 0.15))
			_picture("wrap_rolled", Vector2(0.45, 0.6 - 0.45 * left))
			# An arrow up the side says which way.
			for i in 3:
				draw_rect(Rect2(_at(Vector2(0.62, 0.3 + i * 0.15)), Vector2(dot, dot * 2.0)), PENCIL)
		"spoon":
			_picture("bowl_full", Vector2(0.07, 0.35))
			for i in steps.plates:
				_picture("cup_full" if steps.filled[i] else "cup", Vector2(steps.plate_x(i), PrepSteps.ROW_Y))


# The row of plates, slid along by off (of the board's width), packed or not, with the maker's sticker on each packed one.
func _draw_row(on: PrepSteps, off: float, fade: float) -> void:
	var tint := Color(1.0, 1.0, 1.0, fade if off > 0.0 else 1.0)
	for i in on.plates:
		var spot := Vector2(on.plate_x(i) + off, PrepSteps.ROW_Y)
		_picture(PACKED[on.dish] if on.packed[i] else PLATED[on.dish], spot, tint)
		if on.packed[i] and maker != "":
			_sticker(spot, tint)


func _sticker(spot: Vector2, tint: Color) -> void:
	var dot := _dot()
	var words := maker.left(6)
	var font_size := Brush.WORDS - 5
	var wide := Brush.words_size(words, -1.0, font_size).x + dot
	var high := Brush.capital(font_size) + dot
	var corner := (_at(spot) + Vector2(-wide * 0.5, dot * 2.5)).round()
	draw_rect(Rect2(corner, Vector2(wide, high)), STICKER * tint)
	Brush.write(self, words, corner + Vector2(dot * 0.5, high - dot * 0.5), Brush.DARK * tint, font_size)
