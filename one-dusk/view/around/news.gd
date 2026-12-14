class_name News
extends Control

# Who came and went, and other things everyone should know once, each in a small box at the top for a few seconds.

const SECONDS := 6.0
const MOST := 4
const TOP := 12.0
const GAP := 4.0
const WIDEST := 460.0

# Under this, such as the radio's note.
var under := 0.0
# How far the corner reaches from the left. Both can't be wide in a small window.
var beside := 0.0

var _lines: Array[Dictionary] = []


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func say(text: String, seconds := SECONDS) -> void:
	_lines = _lines.filter(func(line): return line.text != text)
	_lines.append({"text": text, "left": seconds})
	_lines = _lines.slice(-MOST)
	queue_redraw()


func showing() -> Array:
	return _lines.map(func(line): return line.text)


func clear() -> void:
	_lines.clear()
	queue_redraw()


func covers() -> Array:
	var out := []
	var y := maxf(TOP, under + GAP)
	for line in _lines:
		var box := Brush.note_size(line.text, minf(WIDEST, size.x - (beside + GAP + Brush.PAD.x) * 2.0))
		out.append(Rect2(Vector2((size.x - box.x) / 2.0, y).round(), box))
		y += box.y + GAP
	return out


func _process(delta: float) -> void:
	for line in _lines:
		line.left -= delta
	if _lines.any(func(line): return line.left <= 0.0):
		_lines = _lines.filter(func(line): return line.left > 0.0)
	queue_redraw()


func _draw() -> void:
	var brush := Brush.new(self)
	var places := covers()
	for i in _lines.size():
		brush.note(_lines[i].text, places[i])
