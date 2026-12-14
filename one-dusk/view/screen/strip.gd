class_name Strip
extends Control

# The choices at a station: a small row of icons above it, from whatever page(view, me) says. See StripItems for what's
# in a page. It follows the live view, and {} means what I opened has gone away, so it closes.
# 1 to 9 or a click does one. The mouse or the wheel moves the highlight, E does the highlighted one, and R or a right
# click does its second action. Esc closes it. Walking still works, and Hands closes it once I've walked off.

# A button's deed, for Hands to do.
signal chose(deed: Dictionary)
signal closed

const PER_ROW := 9
# In chunky pixels.
const CELL := 16.0
const EDGE := 3.0
const NUMBER_SIZE := 11.0
const HIGHLIGHT := Color("ef8a2c")
const JUST_DONE := Color("ffd45c")
const CANT := Color(1.0, 1.0, 1.0, 0.35)
const GAP := 4.0
const WIDEST_WORDS := 330.0
# A double press on E opens it and no more, so nobody buys planks by accident.
const SETTLE_SECONDS := 0.25
# How long to stay on one before it's explained.
const REST_SECONDS := 0.8
const DONE_SECONDS := 0.15
const MOUSE_MOVED := 2.0

var _page: Callable
var _showing := {}
var _items: Array[Dictionary] = []
# The highlighted one.
var _chosen := 0
var _settling := SETTLE_SECONDS
var _resting := 0.0
var _done := 0.0
var _mouse := Vector2.ZERO
var _explains := Rect2()


func _init(page: Callable) -> void:
	_page = page
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	_mouse = get_global_mouse_position()


func title() -> String:
	return _showing.get("title", "")


func items() -> Array[Dictionary]:
	return _items


func highlighted() -> Dictionary:
	return {} if _items.is_empty() else _items[_chosen]


func show_view(view: Dictionary, me: String) -> void:
	var page: Dictionary = _page.call(view, me)
	if page.is_empty():
		close()
	elif page != _showing:
		_showing = page
		_follow(StripItems.from(page, view))


func close() -> void:
	closed.emit()


# Once a frame. above is the spot to sit over, and clear is what to keep off.
func sit(above: Vector2, clear: Array, screen: Vector2) -> void:
	var each := Pixels.of(self)
	size = box_size(_items.size(), each)
	var under := _under(each)
	var whole := Vector2(maxf(size.x, under.x), size.y + under.y)
	if _items.is_empty():
		whole = Brush.note_size(StripItems.words(_showing), WIDEST_WORDS)
		size = whole
	var rect := SignPlaces.nearest_free(Rect2(above - Vector2(whole.x / 2.0, whole.y + GAP), whole), clear, screen)
	position = Vector2(rect.get_center().x - size.x / 2.0, rect.position.y).round()
	_explains = _place_words(rect, clear, screen)
	queue_redraw()


# The icons and the name under them.
func covers() -> Rect2:
	var under := _under(Pixels.of(self))
	var wide := maxf(size.x, under.x)
	return Rect2(global_position - Vector2((wide - size.x) / 2.0, 0.0), Vector2(wide, size.y + under.y))


# The longer words, if they're showing.
func explains() -> Rect2:
	return _explains


# How big the row of icons is. each is how big a chunky pixel is.
static func box_size(count: int, each: float) -> Vector2:
	return Vector2(mini(count, PER_ROW) * CELL + EDGE, ceilf(count / float(PER_ROW)) * CELL + EDGE) * each


# The room for one icon.
static func cell(index: int, each: float) -> Rect2:
	return Rect2((Vector2(index % PER_ROW, index / PER_ROW) * CELL + Vector2.ONE * 2.0) * each, Vector2.ONE * (CELL - 1.0) * each)


func _process(delta: float) -> void:
	_settling -= delta
	_resting += delta
	_done -= delta


# The wheel and a right click work wherever the mouse is.
func _input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed) or _items.is_empty():
		return
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			_highlight(posmod(_chosen + (1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), _items.size()))
		MOUSE_BUTTON_RIGHT:
			_do(highlighted().second)
		_:
			return
	get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		close()
	elif event.is_action_pressed("use"):
		if _items.is_empty():
			close()
		elif _settling <= 0.0:
			_choose(_chosen)
	elif event is InputEventKey and event.pressed and not event.echo and not _items.is_empty() and _press(event.physical_keycode):
		pass
	else:
		return
	get_viewport().set_input_as_handled()


func _press(code: Key) -> bool:
	var number := code - KEY_1 if code >= KEY_1 and code <= KEY_9 else code - KEY_KP_1
	if code == KEY_R:
		_do(highlighted().second)
	elif number >= 0 and number < PER_ROW:
		_choose(number)
	else:
		return false
	return true


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouse:
		return
	var each := Pixels.of(self)
	var index := range(_items.size()).find_custom(func(i): return cell(i, each).grow(each / 2.0).has_point(event.position))
	if index < 0:
		return
	if event is InputEventMouseMotion and event.global_position.distance_to(_mouse) > MOUSE_MOVED:
		_mouse = event.global_position
		_highlight(index)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_choose(index)


func _highlight(index: int) -> void:
	if index != _chosen:
		_chosen = index
		_resting = 0.0


func _choose(index: int) -> void:
	if index >= _items.size():
		return
	_highlight(index)
	if _items[index].main.is_empty():
		# Nothing to do with it, so say why at once.
		_resting = REST_SECONDS
	_do(_items[index].main)


func _do(button: Dictionary) -> void:
	if not button.is_empty():
		_done = DONE_SECONDS
		chose.emit(button.do)


# Stays on the same thing while others come and go. If that's the one that went, E waits a moment, because it would do
# something else now.
func _follow(now: Array[Dictionary]) -> void:
	var key: String = highlighted().get("key", "")
	var is_new := _items.is_empty()
	_items = now
	var same := now.find_custom(func(one): return one.key == key)
	if same >= 0:
		_chosen = same
		return
	_chosen = clampi(_chosen, 0, maxi(now.size() - 1, 0))
	if is_new:
		_chosen = maxi(now.find_custom(func(one): return not one.main.is_empty()), 0)
	_settling = SETTLE_SECONDS
	_resting = 0.0


# What's written under the icons: what E does, the name, and the second action.
func _label() -> Array:
	var one := highlighted()
	if one.is_empty():
		return []
	if one.main.is_empty():
		return [{"words": one.name}]
	var first: Dictionary = one.main
	if one.second.is_empty():
		return [{"key": "E"}] + ([] if first.icon == one.icon or first.text == one.name else [{"icon": first.icon}]) + [{"words": one.name}]
	# Two ways of doing the same sort of thing, such as under which pot, need words to tell them apart.
	if first.icon == one.second.icon:
		return [{"key": "E"}, {"words": first.text}, {"key": "R"}, {"words": one.second.text}]
	return [{"key": "E"}, {"icon": first.icon}, {"words": one.name}, {"key": "R"}, {"icon": one.second.icon}]


func _under(each: float) -> Vector2:
	return Vector2.ZERO if _items.is_empty() else Vector2(0.0, GAP) + Brush.new(self).line_size(_label())


# Over the icons if there's room, or under their name.
func _place_words(rect: Rect2, clear: Array, screen: Vector2) -> Rect2:
	if _items.is_empty() or _resting < REST_SECONDS:
		return Rect2()
	var text := StripItems.explain(_showing, highlighted())
	if text == "":
		return Rect2()
	var box := Brush.note_size(text, WIDEST_WORDS)
	var over := Rect2(Vector2(rect.get_center().x - box.x / 2.0, rect.position.y - box.y - GAP), box)
	return SignPlaces.nearest_free(over, clear + [rect], screen)


func _draw() -> void:
	var brush := Brush.new(self)
	if _items.is_empty():
		brush.note(StripItems.words(_showing), Rect2(Vector2.ZERO, size))
		return
	brush.box(Rect2(Vector2.ZERO, size))
	for i in _items.size():
		var room := cell(i, brush.each)
		if i == _chosen:
			draw_rect(room, JUST_DONE if _done > 0.0 else HIGHLIGHT)
		var texture := Icons.texture(_items[i].icon)
		brush.picture(texture, room.get_center() - texture.get_size() * brush.each / 2.0, CANT if _items[i].main.is_empty() else Color.WHITE)
		if i < PER_ROW:
			# As big as the icons around it, whatever the window.
			var number := str(i + 1)
			var number_size := ceili(NUMBER_SIZE * brush.each / PixelScreen.SHRINK)
			brush.words(number, room.position + Brush.words_size(number, -1.0, number_size) / 2.0 + Vector2(0.0, -brush.each), number_size)
	var label := _label()
	brush.line(label, Vector2((size.x - brush.line_size(label).x) / 2.0, size.y + GAP))
	if _explains.has_area():
		brush.note(StripItems.explain(_showing, highlighted()), Rect2(_explains.position - global_position, _explains.size))
