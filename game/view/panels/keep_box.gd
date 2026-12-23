class_name KeepBox
extends HBoxContainer

# How many of one thing to hold back from drivers, with a button either side. Holding one down keeps going, faster after a
# while. changed comes once I've stopped pressing, so it isn't sent for every one on the way. stepped comes with every click,
# for whatever shows the number's worth straight away.

signal changed(many: int)
signal stepped(many: int)

const SETTLE_SECONDS := 0.3
const HOLD_SECONDS := 0.4
const EVERY_SECONDS := 0.07
# After this long it goes up in tens.
const TENS_AFTER := 1.6
# How long mine stays up while waiting to hear that everyone has it.
const HEARS_WITHIN := 2.0
# What a joined one says at 0.
const NONE := "none"
const FASTER := "Hold to go faster. " + Clicks.HINT

var many := 0
# As low and as high as it goes.
var least := 0
var most := Homestead.MOST_KEPT
# While it's locked, its buttons are greyed and change nothing.
var is_locked := false:
	set(value):
		is_locked = value
		for part in get_children():
			if part is ChunkyButton:
				part.disabled = value
# Everyone has the same number, so it goes back to theirs if they never hear mine. Otherwise it's only ever mine.
var is_shared := true

var _number := Chunky.label("0")
var _is_joined := false
var _joined_gap := 0
var _way := 0
var _held := 0.0
var _until_next := 0.0
var _until_sent := 0.0
var _is_waiting := false
# What everyone has, and how much longer to wait for that to be mine.
var _theirs := 0
var _until_heard := 0.0


func _init() -> void:
	add_theme_constant_override("separation", 4)
	_number.side = HORIZONTAL_ALIGNMENT_CENTER
	_number.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for part in [_button("-", -1), _number, _button("+", 1)]:
		add_child(part)
	_write()


func _ready() -> void:
	get_window().size_changed.connect(_write)
	_write()


# Where it says how to go faster somewhere else.
func hide_tips() -> void:
	for part in get_children():
		part.tooltip_text = ""


func plus_button() -> ChunkyButton:
	return get_child(get_child_count() - 1)


# What it's for, said over the number with more after it, and before how to go faster on the buttons.
func say(words: String, more := "") -> void:
	_number.tooltip_text = words + (". " + more if more != "" else "")
	_number.mouse_filter = Control.MOUSE_FILTER_PASS
	for part in get_children():
		if part is ChunkyButton:
			part.tooltip_text = words + ". " + FASTER


# Less room round - and +, for where it's one of many, and gap between them and the number.
func tighten(pad: Vector2, gap: int) -> void:
	add_theme_constant_override("separation", gap)
	for part in get_children():
		if part is ChunkyButton:
			part.pad = pad


# The number first, in the size of the word before it and from the left so it reads on from it, then - and + as the two halves of one button, with gap
# between that and the widest number. At 0 it says none.
func join(pad: Vector2, gap: int, words: int) -> void:
	_is_joined = true
	_joined_gap = gap
	tighten(pad, 0)
	move_child(_number, 0)
	_number.side = HORIZONTAL_ALIGNMENT_LEFT
	_number.font_size = words
	(plus_button() as Way).is_second_half = true
	_write()


# Carries on from the box this one is drawn in place of, so a number everyone hasn't heard yet isn't put back.
func take_over(old: KeepBox) -> void:
	if old._until_heard > 0.0:
		many = old.many
		_until_heard = old._until_heard
		_write()


# What everyone has it as. Not while I'm changing it, nor before they've heard what I changed it to.
func show_many(wanted: int) -> void:
	_theirs = wanted
	if wanted == many:
		_until_heard = 0.0
	elif not _is_waiting and _way == 0 and _until_heard <= 0.0:
		many = wanted
		_write()


# The button never hears that it was let go if the window goes away first.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_way = 0


func _button(words: String, way: int) -> ChunkyButton:
	var out := Way.new([{"words": words}])
	out.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	out.tooltip_text = FASTER
	out.button_down.connect(func():
		_way = way
		_held = 0.0
		_until_next = HOLD_SECONDS
		_add(way * Clicks.times()))
	out.button_up.connect(func(): _way = 0)
	return out


func _process(delta: float) -> void:
	if _way != 0:
		_held += delta
		_until_next -= delta
		if _until_next <= 0.0:
			_until_next = EVERY_SECONDS
			_add(_way * maxi(Clicks.times(), 10 if _held > TENS_AFTER else 1))
	elif _is_waiting:
		_until_sent -= delta
		if _until_sent <= 0.0:
			_send()
	elif _until_heard > 0.0:
		_until_heard -= delta
		if _until_heard <= 0.0:
			show_many(_theirs)


# Closing the sign straight after still counts.
func _exit_tree() -> void:
	if _is_waiting:
		_send()


func _add(more: int) -> void:
	if is_locked:
		return
	many = clampi(many + more, least, most)
	_is_waiting = true
	_until_sent = SETTLE_SECONDS
	_write()
	stepped.emit(many)


func _send() -> void:
	_is_waiting = false
	_until_heard = HEARS_WITHIN if is_shared else 0.0
	changed.emit(many)


# Always as wide as the most, so the buttons stay under the mouse.
func _write() -> void:
	_number.color = Brush.LIGHT if many > 0 else Chunky.FAINT
	var widest := Brush.words_size(str(Homestead.MOST_KEPT), -1.0, _number.font_size).x
	if _is_joined:
		widest = maxf(widest, Brush.words_size(NONE, -1.0, _number.font_size).x) + _joined_gap
	_number.wraps_at = ceilf(widest) + 1.0
	_number.text = NONE if _is_joined and many == 0 else str(many)


# - or +. As the second half of a button, its left edge is the first half's right one, so there's a single line between them.
class Way extends ChunkyButton:
	var is_second_half := false

	func _draw() -> void:
		if not is_second_half:
			super()
			return
		var brush := Brush.new(self)
		self_modulate = CANT if disabled else Color.WHITE
		brush.box(Rect2(-brush.each, 0.0, size.x + brush.each, size.y), LIT if is_hovered() and not disabled else Brush.DARK)
		brush.line(parts, ((size - brush.line_size(parts)) / 2.0).round(), Brush.LIGHT)
