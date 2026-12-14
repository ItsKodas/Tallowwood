class_name Hud
extends Control

# The corner with the day, the time and the money, the hotbar along the bottom, and one line above it for what I can
# do right now.

signal slot_clicked(slot: int, is_right: bool)
signal hammer_clicked
signal slot_dragged(from: int, to: int)
signal sleep_pressed
# The way drawing goes: see Drafting.
signal shape_picked(shape: String)

const MARGIN := 12.0

var bar := SlotRow.new(Things.BAR)
var hammer := SlotRow.new(1)
# A line of parts for Brush above the hotbar, or [].
var line := []:
	set(value):
		if line != value:
			line = value
			_line.parts = value
			_line.visible = not value.is_empty()

var _clock := ChunkyButton.new([])
var _line := ChunkyButton.new([])
var _sleep := ChunkyButton.new([{"icon": "bed"}, {"words": "Sleep"}, {"key": "Z"}], func(): sleep_pressed.emit())
var _shapes: HBoxContainer
var _bottom: VBoxContainer


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for note in [_clock, _line]:
		note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part in [_line, _sleep]:
		part.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		part.visible = false
	bar.keys = range(1, Things.BAR + 1).map(func(number): return str(number))
	bar.fit_to(Things.BAR)
	bar.clicked.connect(func(slot, is_right): slot_clicked.emit(slot, is_right))
	bar.dragged.connect(func(from, to): slot_dragged.emit(from, to))
	hammer.keys = ["H"]
	hammer.fit_to(1)
	hammer.visible = false
	hammer.clicked.connect(func(_slot, _is_right): hammer_clicked.emit())
	_shapes = Chunky.row([
		ChunkyButton.new([{"words": "One by one"}], func(): shape_picked.emit(Drafting.PAINT)),
		ChunkyButton.new([{"key": "Shift"}, {"words": "Line"}], func(): shape_picked.emit(Drafting.LINE)),
		ChunkyButton.new([{"key": "Ctrl + Shift"}, {"words": "Area"}], func(): shape_picked.emit(Drafting.AREA))], 6)
	_shapes.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_shapes.visible = false
	_bottom = Chunky.stack([_sleep, _shapes, _line, Chunky.row([bar, hammer], 14)], 8)
	_bottom.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_bottom.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bottom.offset_bottom = -MARGIN
	_bottom.offset_top = -MARGIN
	_clock.position = Vector2.ONE * MARGIN
	add_child(_clock)
	add_child(_bottom)


func show_state(state: Dictionary, me: String, slot: int, has_hammer_out: bool) -> void:
	var is_dark: bool = state.hour >= Day.CAN_SLEEP_FROM or state.hour < 5.0
	var parts := [{"icon": "moon" if is_dark else "sun"}, {"words": "Day %d, %s" % [state.day, Day.words(state.hour)]}, {"icon": "coin"}, {"words": "$%d" % state.money}]
	if _clock.parts != parts:
		_clock.parts = parts
	# Every time, because the window may have changed too.
	_clock.reset_size()
	bar.slots = state.people[me].bar
	bar.chosen = -1 if has_hammer_out else slot
	hammer.visible = state.people[me].get("has_hammer", false)
	hammer.slots = [{"item": Things.HAMMER, "count": 1}]
	hammer.chosen = 0 if has_hammer_out else -1
	_sleep.visible = state.hour >= Day.CAN_SLEEP_FROM and not state.people[me].asleep


# Ways to draw, while I'm drawing or clearing plans. A door goes in one at a time, and clearing has only one way to drag.
func show_shapes(mode: String, what: String, shape: String) -> void:
	_shapes.visible = mode == Hands.DRAWING and what != "door" or mode == Hands.TAKING_DOWN and not Session.state.plans.is_empty()
	_shapes.get_child(1).visible = mode == Hands.DRAWING
	for i in 3:
		_shapes.get_child(i).is_main = shape == [Drafting.PAINT, Drafting.LINE, Drafting.AREA][i] or mode == Hands.TAKING_DOWN and i == 2 and shape == Drafting.LINE


# Where the corner is, so nothing else goes there.
func corner() -> Rect2:
	return _clock.get_global_rect()


func top_of_bar() -> float:
	return _bottom.get_global_rect().position.y
