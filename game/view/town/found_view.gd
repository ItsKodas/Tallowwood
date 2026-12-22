class_name FoundView
extends Control

# Being found at three in the morning, as whoever's found sees it: their eyes shut as they drop, and open on someone coming with a
# flashlight. Once they've had a word it goes black, and who found whom shows in the game's letters, as it does in the cab, until
# the morning. Holding any key skips to the black. It's over the HUD. Everyone else only sees it go black with them, and who's
# being brought home.

const HOLDS := 1.0
const HINT := "Hold any key to skip"
const FROM_EDGE := 16.0

# How long it's been on, in real seconds, how far into my scene that is, and how long I've held a key, from 0 to 1.
var gone := 0.0
var since := 0.0
var held := 0.0
# Whether it's me who's being found.
var _is_mine := false
var _dark := 0.0
var _has_let_go := false
var _has_skipped := false
var _words := RideView.Words.new()


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_words)
	visible = false


func start() -> void:
	gone = 0.0
	since = 0.0
	held = 0.0
	_has_let_go = false
	_has_skipped = false


func step(seconds: float) -> void:
	gone += seconds
	since += seconds


# Once a frame while I'm lying in this scene.
func show_scene(scene: Dictionary) -> void:
	_is_mine = true
	_show(Finding.darkness(scene, since), Finding.goes_black(scene, since), FoundWords.in_the_black(scene))


# Once a frame for everyone else: the black alone, as the longest scene goes black, and who's being brought home.
func show_black(in_state: Dictionary) -> void:
	_is_mine = false
	var black := Finding.goes_black(Finding.longest(in_state), gone)
	_show(black, black, FoundWords.bringing(Finding.scenes(in_state)))


func _show(dark: float, words_dark: float, lines: Array[String]) -> void:
	_dark = dark
	_words.lines = lines
	_words.modulate.a = smoothstep(0.5, 1.0, words_dark)
	_words.queue_redraw()
	queue_redraw()
	visible = true


# is_down is whether any key or button is. It has to be pressed after I dropped, so running along doesn't count. Gives true once,
# when it's been held for long enough.
func hold(is_down: bool, scene: Dictionary, seconds: float) -> bool:
	_has_let_go = _has_let_go or not is_down
	held = minf(held + minf(seconds, 0.1) / HOLDS, 1.0) if is_down and _has_let_go and not _has_skipped else 0.0
	if held < 1.0:
		return false
	held = 0.0
	_has_skipped = true
	since = maxf(since, Finding.fades_from(scene))
	return true


func put_away() -> void:
	visible = false


# Where the ring goes as it fills: beside the hint.
func ring_at() -> Vector2:
	var box := Brush.new(self).line_size(_hint())
	return global_position + size - Vector2(FROM_EDGE + box.x + HoldRing.RADIUS * 2.0, FROM_EDGE + box.y / 2.0)


func _hint() -> Array:
	return [{"words": HINT, "size": Brush.WORDS - 2}]


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(Brush.DARK, _dark))
	if not _is_mine or _has_skipped:
		return
	var brush := Brush.new(self)
	brush.line(_hint(), size - Vector2.ONE * FROM_EDGE - brush.line_size(_hint()), Chunky.FAINT)
