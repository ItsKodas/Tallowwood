class_name Loading
extends Control

# Covers everything while something slow gets ready. The first time anything's drawn, the graphics card has to get ready
# for it, and everything stops until it has. So each kind of thing is drawn once behind this, one at a time, and the ute
# gets a little further along the road after each.

const SIGN := preload("res://view/splash.png")
const FADE_SECONDS := 0.3
# In chunky pixels.
const ROAD := Vector2(150.0, 13.0)
const UNDER_SIGN := 16.0
const DASH := 6.0
const TAR := Color("4b4558")
const LINE := Color("bfb0c4")

var is_busy := false

var _words := ""
var _share := 0.0
var _fade: Tween = null


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false


# Does each step and draws it, then calls last and fades. A step can give back more steps, to do straight after it.
func run(words: String, steps: Array, last: Callable) -> void:
	is_busy = true
	if _fade != null:
		_fade.kill()
	_words = words
	_show(0.0)
	modulate.a = 1.0
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	get_viewport().gui_release_focus()
	await _drawn()
	var left := steps.duplicate()
	var done := 0.0
	while not left.is_empty():
		var more: Variant = left.pop_front().call()
		if more is Array:
			left = more + left
		await _drawn()
		done += 1.0
		_show(maxf(_share, done / (done + left.size() + 1.0)))
	last.call()
	# Whatever that put on the screen gets drawn before anyone sees it.
	await _drawn()
	_show(1.0)
	await _drawn()
	is_busy = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade = create_tween()
	_fade.tween_property(self, "modulate:a", 0.0, FADE_SECONDS)
	_fade.tween_callback(hide)


# Steps that show these one at a time. They're hidden until then.
static func one_by_one(parts: Array) -> Array:
	for part in parts:
		part.visible = false
	return parts.map(func(part): return _reveal.bind(part.get_instance_id()))


# By number, because some of the traffic has driven off by the time it's their turn.
static func _reveal(part: int) -> void:
	if is_instance_id_valid(part):
		instance_from_id(part).visible = true


func _drawn() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw


func _show(share: float) -> void:
	_share = share
	queue_redraw()


# Nothing gets through to what's behind, or a key could leave the page that's being loaded from.
func _input(event: InputEvent) -> void:
	if is_busy and (event is InputEventKey or event is InputEventMouseButton):
		get_viewport().set_input_as_handled()


func _draw() -> void:
	var brush := Brush.new(self)
	var each := brush.each
	draw_rect(Rect2(Vector2.ZERO, size), PlainLook.DUSK)
	var board := SIGN.get_size() / PixelScreen.SHRINK * each
	draw_texture_rect(SIGN, Rect2(Brush.snapped_on(self, (size - board) / 2.0), board), false)
	var road := Rect2(Brush.snapped_on(self, Vector2((size.x - ROAD.x * each) / 2.0, (size.y + board.y) / 2.0 + UNDER_SIGN * each)), ROAD * each)
	brush.box(road, TAR)
	var x := DASH
	while x < ROAD.x - DASH:
		draw_rect(Rect2(road.position + Vector2(x, floorf(ROAD.y / 2.0)) * each, Vector2(DASH / 2.0, 1.0) * each), LINE)
		x += DASH
	# The road behind the ute is done.
	var ute := Icons.texture("ute")
	var along := roundf((ROAD.x - 4.0 - ute.get_width()) * _share) + 2.0
	draw_rect(Rect2(road.position + Vector2(1.0, 1.0) * each, Vector2(along + ute.get_width() / 2.0, ROAD.y - 2.0) * each), PlainLook.HIGHLIGHT)
	brush.picture(ute, road.position + Vector2(along, roundf((ROAD.y - ute.get_height()) / 2.0) - 1.0) * each)
	brush.words(_words, Vector2(size.x / 2.0, road.end.y + 12.0 * each))
