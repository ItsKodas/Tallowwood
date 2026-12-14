class_name News
extends Control

# Who came and went, why something can't be done, and other things worth knowing once. Each bounces up over the hotbar with a
# yellow flash, stays a few seconds, and is pushed up by the next.

const SECONDS := 6.0
const MOST := 4
const MARGIN := 12.0
const GAP := 4.0
const WIDEST := 460.0
const FLASH := Color("ffd84a")
# How far under its place it starts, and how that settles. It goes a little over, and back.
const RISES := 30.0
const SETTLES := 7.0
const BOUNCES := 17.0
const FLASH_SECONDS := 0.45
# The edge stays yellow for longer.
const GLOWS := 1.6
const MOVES := 14.0
# Anything said this often is one thing that's still going on, and only bounces once.
const STILL_GOING := 0.5

# They sit on top of this, such as the hotbar.
var over := 0.0

# The newest is last, and lowest. {text, left, age, since, up}: up is how far its bottom is above over.
var _lines: Array[Dictionary] = []


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func say(text: String, seconds := SECONDS) -> void:
	for line in _lines:
		if line.text == text:
			line.left = seconds
			if line.since > STILL_GOING:
				line.age = 0.0
			line.since = 0.0
			return
	_lines.append({"text": text, "left": seconds, "age": 0.0, "since": 0.0, "up": GAP})
	_lines = _lines.slice(-MOST)
	queue_redraw()


func showing() -> Array:
	return _lines.map(func(line): return line.text)


func clear() -> void:
	_lines.clear()
	queue_redraw()


# How far below its place one is, this long after it came.
static func bounce(age: float) -> float:
	return RISES * exp(-SETTLES * age) * cos(BOUNCES * age)


# How yellow one is, from 1 to 0, in steps.
static func flash(age: float) -> float:
	return ceilf(clampf(1.0 - age / FLASH_SECONDS, 0.0, 1.0) * 3.0) / 3.0


func _size_of(line: Dictionary) -> Vector2:
	return Brush.note_size(line.text, minf(WIDEST, size.x - (MARGIN + Brush.PAD.x) * 2.0))


func _process(delta: float) -> void:
	if _lines.is_empty():
		return
	for line in _lines:
		line.left -= delta
		line.age += delta
		line.since += delta
	_lines = _lines.filter(func(line): return line.left > 0.0)
	var up := GAP
	for i in range(_lines.size() - 1, -1, -1):
		var line := _lines[i]
		line.up = lerpf(line.up, up, 1.0 - exp(-MOVES * delta))
		# One that's bouncing shoves whatever's above it out of the way.
		if i < _lines.size() - 1:
			var below := _lines[i + 1]
			line.up = maxf(line.up, below.up + _size_of(below).y - bounce(below.age))
		up += _size_of(line).y + GAP
	queue_redraw()


func _draw() -> void:
	var brush := Brush.new(self)
	for line in _lines:
		var box := _size_of(line)
		var at := Vector2((size.x - box.x) / 2.0, over - line.up - box.y + bounce(line.age)).round()
		var yellow := flash(line.age)
		brush.note(line.text, Rect2(at, box), Brush.DARK.lerp(FLASH, yellow), Brush.DARK if yellow > 0.5 else Brush.LIGHT, FLASH if line.age < GLOWS else Brush.LIGHT)
