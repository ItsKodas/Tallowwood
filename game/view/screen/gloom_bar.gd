class_name GloomBar
extends Control

# How much the dark of the mine has got to me, in a small bar over the hotbar, only while there's any to show. It fills as it gets worse, and
# goes the gold of a lantern while a light's clearing it. It says so twice as well: how to fix it, and before I pass out.

signal warned(words: String, is_last: bool)

const PARTS := 12
# In chunky pixels.
const PART := Vector2(4.0, 5.0)
const BETWEEN := 1.0
const PAD := 3.0
const ICON := "heavy_eye"
const EMPTY := Color("463d5c")
const GROWS := Color("a695dd")
const STUMBLES := Color("ef9a4a")
const NEARLY := Color("f0573e")
const CLEARS := Color("ffd45c")
# It comes up once it's this bad, and stays till it's gone.
const SHOWS_FROM := 0.1
# How quickly it goes to what I was last told, a second. As quick as a lantern clears it, so it's never behind.
const EASES := 1.0 / Gloom.CLEARS_IN
# Better than this again, and the last warning's there for another time.
const SAFE_AGAIN := 0.6
# A last warning blinks this often a second.
const BLINKS := 2.0

# How bad it is, as shown.
var level := 0.0

var _to := 0.0
var _since := 0.0
var _has_said_first := false
var _has_warned := false
var _drew := []


func _init() -> void:
	visible = false
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tooltip_text = Gloom.TIP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func step(seconds: float, to: float) -> void:
	_to = to
	_since += seconds
	level = move_toward(level, to, EASES * seconds)
	visible = level > 0.0 and (visible or level >= SHOWS_FROM)
	if to >= Gloom.FEELS_FROM and not _has_said_first:
		_has_said_first = true
		warned.emit(Gloom.FIRST_TIME, false)
	if to >= Gloom.WARNS_AT and not _has_warned:
		_has_warned = true
		warned.emit(Gloom.LAST_WARNING, true)
	elif to < SAFE_AGAIN:
		_has_warned = false
	if not visible:
		return
	var each := Pixels.of(self)
	var icon := Icons.texture(ICON).get_size()
	var wants := Vector2(PAD * 3.0 + icon.x + PARTS * (PART.x + BETWEEN) - BETWEEN, icon.y + PAD * 2.0 - 2.0) * each
	if custom_minimum_size != wants:
		custom_minimum_size = wants
	var draws := [filled(level), color(), each]
	if draws != _drew:
		_drew = draws
		queue_redraw()


# Another game, or I've left it. The first time's only said once to anyone each time they play.
func forget() -> void:
	level = 0.0
	_to = 0.0
	_has_warned = false
	visible = false


# How many of its parts are full. The first is as soon as there's any.
static func filled(at: float) -> int:
	return ceili(clampf(at, 0.0, 1.0) * PARTS - 0.001)


func color() -> Color:
	if _to < level - 0.001:
		return CLEARS
	if level >= Gloom.WARNS_AT:
		return NEARLY if fposmod(_since * BLINKS, 1.0) < 0.6 else NEARLY.darkened(0.35)
	return STUMBLES if level >= Gloom.STUMBLES_FROM else GROWS


func _draw() -> void:
	var brush := Brush.new(self)
	var each := brush.each
	brush.box(Rect2(Vector2.ZERO, size))
	var icon := Icons.texture(ICON)
	brush.picture(icon, Vector2(PAD * each, (size.y - icon.get_height() * each) / 2.0))
	var from := Brush.snapped_on(self, Vector2((PAD * 2.0 + icon.get_width()) * each, (size.y - PART.y * each) / 2.0))
	for i in PARTS:
		draw_rect(Rect2(from + Vector2(i * (PART.x + BETWEEN) * each, 0.0), PART * each), color() if i < filled(level) else EMPTY)


func _make_custom_tooltip(for_text: String) -> Object:
	return Brush.tip(for_text)
