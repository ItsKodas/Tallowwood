class_name SlotRow
extends Control

# Slots with a picture and a number in each, for the hotbar and for storage. Clicking one says which, and dragging from one
# to another says both.

signal clicked(slot: int, is_right: bool)
signal dragged(from: int, to: int)

# In chunky pixels.
const CELL := 19
const GAP := 1
const ICON := 13

var slots := []:
	set(value):
		if slots != value:
			slots = value
			queue_redraw()
# The one in my hand, or -1.
var chosen := -1:
	set(value):
		if chosen != value:
			chosen = value
			queue_redraw()
# What picks each one, written in its corner, or none.
var keys := []

var _columns: int
var _pressed := -1
var _under := -1


func _init(columns: int) -> void:
	_columns = columns
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_exited.connect(_look_at.bind(-1))


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit()


func fit_to(count: int) -> void:
	slots = Bag.empty(count)
	_fit()


func _fit() -> void:
	if is_inside_tree():
		var rows := ceili(float(slots.size()) / _columns)
		custom_minimum_size = (Vector2(_columns, rows) * (CELL + GAP) - Vector2.ONE * GAP) * Pixels.of(self)
		queue_redraw()


func rect_of(slot: int) -> Rect2:
	var each := Pixels.of(self)
	return Rect2(Vector2(slot % _columns, slot / _columns) * (CELL + GAP) * each, Vector2.ONE * CELL * each)


func slot_at(at: Vector2) -> int:
	for i in slots.size():
		if rect_of(i).has_point(at):
			return i
	return -1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_look_at(slot_at(event.position))
	if not event is InputEventMouseButton or not event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		return
	accept_event()
	var slot := slot_at(event.position)
	if event.pressed:
		_pressed = slot
	else:
		if slot != -1 and slot == _pressed:
			clicked.emit(slot, event.button_index == MOUSE_BUTTON_RIGHT)
		elif slot != -1 and _pressed != -1:
			dragged.emit(_pressed, slot)
		_pressed = -1
	queue_redraw()


func _look_at(slot: int) -> void:
	_under = slot
	tooltip_text = "" if slot == -1 or slots[slot] == null else "Hammer" if slots[slot].item == Things.HAMMER else Things.ITEMS[slots[slot].item].name
	queue_redraw()


func _draw() -> void:
	var brush := Brush.new(self)
	for i in slots.size():
		var rect := rect_of(i)
		brush.box(rect, ChunkyButton.LIT if i == _under else Brush.DARK, PlainLook.HIGHLIGHT if i == chosen else Brush.LIGHT if i == _under else PlainLook.FAINT.darkened(0.35))
		if slots[i] != null:
			brush.picture(Icons.texture(slots[i].item), rect.position + Vector2.ONE * (CELL - ICON) / 2.0 * brush.each)
		# On top, so a picture never hides part of it.
		if i < keys.size():
			brush.words(keys[i], rect.position + Vector2(4.0, 5.0) * brush.each, Brush.WORDS - 4, Chunky.FAINT)
		if slots[i] == null:
			continue
		if not Things.is_a_tool(slots[i].item) and slots[i].item != Things.HAMMER:
			var text := str(slots[i].count)
			var wide := Brush.words_size(text).x
			brush.words(text, rect.end - Vector2(wide / 2.0 + brush.each * 1.5, brush.each * 4.0))


func _make_custom_tooltip(for_text: String) -> Object:
	return Brush.tip(for_text)
