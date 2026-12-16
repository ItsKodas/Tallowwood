class_name Loading
extends Control

# Covers everything while something slow gets ready. The first time anything's drawn, the graphics card has to get ready
# for it, and everything stops until it has. So each kind of thing is drawn once behind this, one at a time, and another
# bulb on the string of lights comes on after each.

const SIGN := preload("res://view/splash.png")
const FADE_SECONDS := 0.3
# In chunky pixels: how far the string goes between its posts, and how far it sags in the middle.
const STRING := Vector2(150.0, 6.0)
const BULBS := 16
const UNDER_SIGN := 16.0
# How much of the window's width the name may take.
const FITS := 0.92
const POST_HIGH := 18.0
const WIRE := Color("584b7a")
const POST := Color("5e4a45")
const LIT := [Color("fff3c4"), Color("fdd97a"), Color("fbb54a"), Color("f58f34")]
const DARK_BULB := [Color("776794"), Color("584b7a"), Color("40375f"), Color("2f2848")]
# The warm light round a lit bulb, from the inside out.
const GLOW := [Color("c06c43"), Color("7f3d2d"), Color("3d1f26")]

var is_busy := false

var _words := ""
var _share := 0.0
var _fade: Tween = null
# How big a chunky pixel is, for this drawing.
var _each := 3.0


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
	_each = each
	draw_rect(Rect2(Vector2.ZERO, size), PlainLook.DUSK)
	var board := SIGN.get_size() / PixelScreen.SHRINK * name_pixel(size.x, each, get_window().size.y / get_viewport_rect().size.y)
	draw_texture_rect(SIGN, Rect2(Brush.snapped_on(self, (size - board) / 2.0), board), false)
	var left := Brush.snapped_on(self, Vector2((size.x - STRING.x * each) / 2.0, (size.y + board.y) / 2.0 + UNDER_SIGN * each))
	for post in [-2.0, STRING.x + 1.0]:
		draw_rect(Rect2(left + Vector2(post, -2.0) * each, Vector2(2.0, POST_HIGH) * each), POST)
	var lit := roundi(_share * BULBS)
	var bulbs := []
	for i in BULBS:
		var along := (i + 0.5) / BULBS
		bulbs.append(Vector2(roundf(along * STRING.x), _sag(along) + 1.0))
	# The glow first, so the wire and the bulbs show through it.
	for i in lit:
		_glow(left, bulbs[i])
	for x in STRING.x + 1.0:
		_dot(left, Vector2(x, _sag(x / STRING.x)), WIRE)
	for i in BULBS:
		_bulb(left, bulbs[i], i < lit)
	brush.words(_words, Vector2(size.x / 2.0, left.y + (POST_HIGH + 10.0) * each))


# How big a small pixel of the name is: as big as the rest, unless that's too wide for the window. Then the biggest
# whole number of the window's pixels that fits. scale is the window's pixels to each unit.
static func name_pixel(width: float, each: float, scale: float) -> float:
	var across: float = SIGN.get_width() / PixelScreen.SHRINK
	if across * each <= width * FITS:
		return each
	return maxf(floorf(width * FITS * scale / across), 1.0) / scale


# How far down the wire is this far along it.
func _sag(along: float) -> float:
	return roundf(STRING.y * 4.0 * along * (1.0 - along))


# The warm light round a lit bulb.
func _glow(left: Vector2, at: Vector2) -> void:
	for y in range(-6, 9):
		for x in range(-7, 8):
			var away := Vector2(x, (y - 2.5) * 1.1).length()
			var spot := at + Vector2(x, y)
			var dither: float = Wordmark.BAYER[posmod(int(spot.y), 4) * 4 + posmod(int(spot.x), 4)] / 16.0
			if away < 5.5 and dither < (5.5 - away) / 3.5:
				_dot(left, spot, GLOW[0] if away < 2.8 else GLOW[1] if away < 4.2 else GLOW[2])


# A round festoon bulb hanging from the wire at the top of it, three across and five down.
func _bulb(left: Vector2, at: Vector2, is_on: bool) -> void:
	var body: Array = LIT if is_on else DARK_BULB
	_dot(left, at, PlainLook.FIELD)
	_dot(left, at + Vector2(0, 1), body[1])
	for x in [-1, 0, 1]:
		_dot(left, at + Vector2(x, 2), body[0] if x == 0 else body[1])
		_dot(left, at + Vector2(x, 3), body[2])
		_dot(left, at + Vector2(x, 4), body[3])
	_dot(left, at + Vector2(0, 5), body[3])


func _dot(left: Vector2, at: Vector2, color: Color) -> void:
	draw_rect(Rect2(left + at * _each, Vector2(_each, _each)), color)
