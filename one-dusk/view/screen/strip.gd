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
const EDGE := 2.0
const NUMBER_SIZE := 11.0
# Between groups.
const APART := 5.0
# These have a line to themselves.
const OWN_LINE := ["tickets"]
const MORE_ROOM := 10.0
const SHIRT := 3.0
const HIGHLIGHT := Color("ef8a2c")
const JUST_DONE := Color("ffd45c")
const CANT := Color(1.0, 1.0, 1.0, 0.35)
const GAP := 4.0
const WIDEST_WORDS := 330.0
# A double press on E opens it and no more, so nobody buys planks by accident.
const SETTLE_SECONDS := 0.25
# What R does needs saying for these.
const NEEDS_WORDS := ["swap"]
# For a page that's only words.
const CLOSES := [{"key": "E"}, {"words": "Righto"}]
# How long to stay on one before it's explained.
const REST_SECONDS := 0.8
const DONE_SECONDS := 0.15
const MOUSE_MOVED := 2.0

# Who is doing each order now, as in Crew.tickets().
var tickets := {}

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
# Where whoever's talking is.
var _speaker := 0.0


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


# Moves the highlight to this key, if it's there.
func go_to(key: String) -> void:
	var index := _items.find_custom(func(one): return one.key == key)
	if index >= 0:
		_highlight(index)


func close() -> void:
	closed.emit()


# The room for each icon.
func cells() -> Array[Rect2]:
	return _laid_out().cells


# Once a frame. above is the spot to sit over, and clear is what to keep off.
func sit(above: Vector2, clear: Array, screen: Vector2) -> void:
	var each := Pixels.of(self)
	size = _laid_out().size
	var under := _under(each)
	var whole := Vector2(maxf(size.x, under.x), size.y + under.y)
	if _items.is_empty():
		size = Brush.note_size(StripItems.words(_showing), WIDEST_WORDS)
		whole = Vector2(size.x, size.y + under.y + Brush.TAIL * each)
	# A little more room, because it ends up on a whole pixel.
	var rect := SignPlaces.nearest_free(Rect2(above - Vector2(whole.x / 2.0, whole.y + GAP), whole), clear.map(func(one): return one.grow(1.0)), screen)
	position = Vector2(rect.get_center().x - size.x / 2.0, rect.position.y).round()
	_speaker = above.x
	_explains = _place_words(rect, clear, screen)
	queue_redraw()


# The icons and the name under them.
func covers() -> Rect2:
	var under := _under(Pixels.of(self))
	var wide := maxf(size.x, under.x)
	var tail := Brush.TAIL * Pixels.of(self) if _items.is_empty() else 0.0
	return Rect2(global_position - Vector2((wide - size.x) / 2.0, 0.0), Vector2(wide, size.y + under.y + tail))


# The longer words, if they're showing.
func explains() -> Rect2:
	return _explains


# {size, cells, more}: how big the box is, the room for each icon in it, and where each sign for more goes:
# {at, words}. more is {group: how many didn't fit}, and each is how big a chunky pixel is.
static func lay_out(items: Array, more: Dictionary, each: float) -> Dictionary:
	var rooms: Array[Rect2] = []
	var signs := []
	var at := Vector2.ONE * EDGE
	var wide := 0.0
	var in_line := 0
	for i in items.size():
		var group: String = items[i].group
		if i > 0 and (in_line == PER_ROW or group != items[i - 1].group):
			if in_line == PER_ROW or group in OWN_LINE or items[i - 1].group in OWN_LINE:
				at = Vector2(EDGE, at.y + CELL)
				in_line = 0
			else:
				at.x += APART
		rooms.append(Rect2(at * each, Vector2.ONE * (CELL - 1.0) * each))
		at.x += CELL
		in_line += 1
		if more.get(group, 0) > 0 and (i == items.size() - 1 or items[i + 1].group != group):
			signs.append({"at": (at + Vector2(MORE_ROOM, CELL) / 2.0) * each, "words": "+%d" % more[group]})
			at.x += MORE_ROOM
		wide = maxf(wide, at.x)
	return {"size": Vector2(wide + 1.0, at.y + CELL + 1.0) * each, "cells": rooms, "more": signs}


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
	var index := cells().find_custom(func(room): return room.grow(Pixels.of(self) / 2.0).has_point(event.position))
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
	var group: String = highlighted().get("group", "")
	var is_new := _items.is_empty()
	_items = now
	var same := now.find_custom(func(one): return one.key == key)
	if same >= 0:
		_chosen = same
		return
	_chosen = clampi(_chosen, 0, maxi(now.size() - 1, 0))
	if is_new or (not now.is_empty() and now[_chosen].group != group):
		_chosen = _first(now)
	_settling = SETTLE_SECONDS
	_resting = 0.0


# Where to start: in the group the page says, on something nobody's doing yet, or on what can't be done there, which says
# why. Without a group, the first that does anything.
func _first(items: Array[Dictionary]) -> int:
	var group: String = _showing.get("start", "")
	var wanted := [func(one): return one.group == group and _others_on(one).is_empty(), func(one): return one.group == group, func(_one): return true]
	for is_wanted in wanted.slice(0, 2):
		var found := items.find_custom(func(one): return not one.main.is_empty() and is_wanted.call(one))
		if found >= 0:
			return found
	var faded := -1 if group == "" else items.find_custom(func(one): return one.group == group)
	return faded if faded >= 0 else maxi(items.find_custom(func(one): return not one.main.is_empty()), 0)


# Who is on this ticket, if it is one.
func _on_it(item: Dictionary) -> Array:
	return tickets.get(Stations.number_in(item.key), []) if is_order(item) else []


static func is_order(item: Dictionary) -> bool:
	return item.key.begins_with("ticket:")


func _others_on(item: Dictionary) -> Array:
	return _on_it(item).filter(func(one): return one.name != Session.me)


func _explain() -> String:
	var others := _others_on(highlighted()).map(func(one): return "%s is on it." % one.name)
	return "\n".join([StripItems.explain(_showing, highlighted())] + others).strip_edges()


func _laid_out() -> Dictionary:
	return lay_out(_items, _showing.get("more", {}), Pixels.of(self))


# What's written under the icons: what E does, the name, and the second action.
func _label() -> Array:
	var one := highlighted()
	if one.is_empty():
		return CLOSES
	if one.main.is_empty():
		return [{"words": one.name}]
	var first: Dictionary = one.main
	if one.second.is_empty():
		return [{"key": "E"}] + ([] if first.icon == one.icon or first.text == one.name else [{"icon": first.icon}]) + [{"words": one.name}]
	# Two ways of doing the same sort of thing, such as under which pot, need words to tell them apart.
	if first.icon == one.second.icon:
		return [{"key": "E"}, {"words": first.text}, {"key": "R"}, {"words": one.second.text}]
	var does := [] if first.icon == one.icon else [{"icon": first.icon}]
	var also := [{"icon": one.second.icon}] + ([{"words": one.second.text}] if one.second.icon in NEEDS_WORDS else [])
	return [{"key": "E"}] + does + [{"words": one.name}, {"key": "R"}] + also


func _under(each: float) -> Vector2:
	return Vector2(0.0, GAP) + Brush.new(self).line_size(_label())


# Over the icons if there's room, or under their name.
func _place_words(rect: Rect2, clear: Array, screen: Vector2) -> Rect2:
	if _items.is_empty() or (_resting < REST_SECONDS and not highlighted().at_once):
		return Rect2()
	var text := _explain()
	if text == "":
		return Rect2()
	var box := Brush.note_size(text, WIDEST_WORDS)
	var over := Rect2(Vector2(rect.get_center().x - box.x / 2.0, rect.position.y - box.y - GAP), box)
	return SignPlaces.nearest_free(over, clear + [rect], screen, true)


func _draw() -> void:
	var brush := Brush.new(self)
	if _items.is_empty():
		_draw_words(brush)
		return
	var laid_out := _laid_out()
	brush.box(Rect2(Vector2.ZERO, size))
	for sign in laid_out.more:
		brush.words(sign.words, sign.at)
	for i in _items.size():
		var room: Rect2 = laid_out.cells[i]
		if i == _chosen:
			draw_rect(room, JUST_DONE if _done > 0.0 else HIGHLIGHT)
		if is_order(_items[i]):
			var ticket := Icons.small("ticket")
			brush.picture(ticket, room.get_center() - ticket.get_size() * brush.each / 2.0)
		var texture := Icons.texture(_items[i].icon)
		brush.picture(texture, room.get_center() - texture.get_size() * brush.each / 2.0, CANT if _items[i].main.is_empty() and not _items[i].is_on else Color.WHITE)
		_draw_marks(brush, _items[i], room)
		if i < PER_ROW:
			# As big as the icons around it, whatever the window.
			var number := str(i + 1)
			var number_size := ceili(NUMBER_SIZE * brush.each / PixelScreen.SHRINK)
			brush.words(number, room.position + Brush.words_size(number, -1.0, number_size) / 2.0 + Vector2(0.0, -brush.each), number_size)
	var label := _label()
	brush.line(label, Vector2((size.x - brush.line_size(label).x) / 2.0, size.y + GAP))
	if _explains.has_area():
		brush.note(_explain(), Rect2(_explains.position - global_position, _explains.size))


func _draw_words(brush: Brush) -> void:
	var words := StripItems.words(_showing)
	var tail := 0.0
	if _showing.get("speech", false):
		brush.speech(words, Rect2(Vector2.ZERO, size), _speaker - global_position.x)
		tail = Brush.TAIL * brush.each
	else:
		brush.note(words, Rect2(Vector2.ZERO, size))
	brush.line(CLOSES, Vector2((size.x - brush.line_size(CLOSES).x) / 2.0, size.y + GAP + tail))


# In the corner of an icon: a plus for something to make, a tick for what's chosen now, and the shirts of whoever's on it.
func _draw_marks(brush: Brush, item: Dictionary, room: Rect2) -> void:
	var each := brush.each
	for mark in (["plus"] if item.makes else []) + (["tick"] if item.is_on else []):
		var texture := Icons.small(mark)
		brush.picture(texture, room.end - texture.get_size() * each + Vector2.ONE * each)
	var people := _on_it(item)
	for i in people.size():
		var shirt := Rect2(room.end - Vector2((SHIRT + 1.0) * (i + 1), SHIRT + 1.0) * each, Vector2.ONE * SHIRT * each)
		draw_rect(shirt.grow(each), Brush.DARK)
		draw_rect(shirt, people[i].color)
