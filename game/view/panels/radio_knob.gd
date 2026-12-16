class_name RadioKnob
extends Control

# A knob on the front of the radio that clicks from one stop to the next, like a real one: twist it by dragging round it,
# clockwise to turn it on a stop and anticlockwise to turn it back, or drag up or right and down or left near its middle,
# or turn the wheel over it. It stops at both ends and never goes round. Only the
# mouse works it, so it never takes the keyboard from whoever is walking.

signal turned(value: int)

# In chunky pixels: how far a drag goes for each stop, and how big the knob is across.
const DRAG_STEP := 8.0
const SIZE := 24.0
# A drag that comes out a hair short of a stop, from rounding between the screen and the panel, still reaches it.
const NEARLY := 0.01
# Further than this from the middle, in chunky pixels, a drag twists it: the way round it goes counts, as distance along
# the circle. Nearer, where the way round jumps about, up and right count instead.
const TWIST_FROM := 4.0
# Where the pointer is at the first stop and at the last, in degrees round from straight up.
const SWING := 135.0
# In chunky pixels from the middle: the knob, its rim, and the ring of ticks.
const BODY := 8.5
const RIM := 9.5
const TICKS := 11.5
const POINTER := 7.0
const TICK := Paint.SLATS
const TICK_HERE := Brush.LIGHT

var steps: int
# Setting it says nothing: that's for the panel showing what the host says the radio is on.
var value := 0:
	set(to):
		value = clampi(to, 0, steps - 1)
		queue_redraw()
var _held := false
# Chunky pixels dragged since the last stop.
var _dragged := 0.0


func _init(stops: int) -> void:
	steps = maxi(stops, 1)
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_notify_transform(true)


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	custom_minimum_size = Vector2.ONE * SIZE * Pixels.of(self)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		queue_redraw()


func turn_by(by: int) -> void:
	var was := value
	value += by
	if value != was:
		turned.emit(value)


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null:
		match button.button_index:
			MOUSE_BUTTON_LEFT:
				_held = button.pressed
				_dragged = 0.0
			MOUSE_BUTTON_WHEEL_UP:
				if button.pressed:
					turn_by(1)
			MOUSE_BUTTON_WHEEL_DOWN:
				if button.pressed:
					turn_by(-1)
			_:
				return
		accept_event()
		return
	var motion := event as InputEventMouseMotion
	if motion == null or not _held:
		return
	if motion.button_mask & MOUSE_BUTTON_MASK_LEFT == 0:
		_held = false
		return
	_dragged += _drag_of(motion.position, motion.relative) / Pixels.of(self)
	while absf(_dragged) >= DRAG_STEP - NEARLY:
		var by := 1 if _dragged > 0.0 else -1
		_dragged -= by * DRAG_STEP
		turn_by(by)
	# Dragging on past an end doesn't wind it up, so it turns back from there straight away.
	if value == steps - 1 and _dragged > 0.0 or value == 0 and _dragged < 0.0:
		_dragged = 0.0
	accept_event()


# How far a move turns it, in screen pixels: clockwise round the middle (or up or right near it) is on.
func _drag_of(to: Vector2, moved: Vector2) -> float:
	var middle := size / 2.0
	var now := to - middle
	var was := now - moved
	var twist_from := TWIST_FROM * Pixels.of(self)
	if now.length() > twist_from and was.length() > twist_from:
		# The screen's y goes down, so a growing angle is clockwise.
		return was.angle_to(now) * (now.length() + was.length()) / 2.0
	# The screen's y goes down, so up is less.
	return moved.x - moved.y


# The pointer's angle at this stop, in radians round from straight up.
func _angle(at: int) -> float:
	var along := 0.5 if steps == 1 else float(at) / (steps - 1)
	return deg_to_rad(lerpf(-SWING, SWING, along))


# Chunky pixel by chunky pixel, so the round knob comes out in steps like everything else.
func _draw() -> void:
	var each := Pixels.of(self)
	var cells := roundi(SIZE)
	var middle := Vector2.ONE * SIZE / 2.0
	var corner := ((size - Vector2.ONE * SIZE * each) / 2.0).round()
	var dots := {}
	for y in cells:
		for x in cells:
			var away := (Vector2(x, y) + Vector2.ONE * 0.5).distance_to(middle)
			if away <= BODY:
				dots[Vector2i(x, y)] = Brush.DARK
			elif away <= RIM:
				dots[Vector2i(x, y)] = Brush.LIGHT
	for at in steps:
		dots[_cell(middle, _angle(at), TICKS)] = TICK_HERE if at == value else TICK
	var reach := 1.5
	while reach <= POINTER:
		dots[_cell(middle, _angle(value), reach)] = Brush.LIGHT
		reach += 0.5
	for cell: Vector2i in dots:
		var color: Color = dots[cell]
		draw_rect(Rect2(Brush.snapped_on(self, corner + Vector2(cell) * each), Vector2.ONE * each), color)


static func _cell(middle: Vector2, angle: float, reach: float) -> Vector2i:
	return Vector2i((middle + Vector2(sin(angle), -cos(angle)) * reach).floor())
