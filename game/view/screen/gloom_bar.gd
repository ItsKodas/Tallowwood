class_name GloomBar
extends Control

# How much the dark of the mine has got to me, in a small bar over the hotbar, only while there's any to show. It fills as it gets worse, and
# has a lantern on it and goes its gold while a light's clearing it. It says as it's got this bad, too, for Main to put into words.

signal reached(mark: float)

const PARTS := 12
# In chunky pixels.
const PART := Vector2(4.0, 5.0)
const BETWEEN := 1.0
const PAD := 3.0
const ICON := "heavy_eye"
const CLEARS_ICON := "small_lantern"
const EMPTY := Color("463d5c")
const GROWS := Color("a695dd")
const STUMBLES := Color("ef9a4a")
const NEARLY := Color("f0573e")
const CLEARS := Color("ffd45c")
# It comes up once it's this bad, and stays till it's gone.
const SHOWS_FROM := 0.1
# How quickly it goes to what I was last told, a second. As quick as a lantern clears it, so it's never behind.
const EASES := 1.0 / Gloom.CLEARS_IN
const MARKS: Array[float] = [Gloom.FEELS_FROM, Gloom.STUMBLES_FROM, Gloom.WARNS_AT]
# This much better than a mark again, and it's there for another time. The first's only ever once a game.
const SAFE_AGAIN := 0.25
# A last warning blinks this often a second.
const BLINKS := 2.0

# How bad it is, as shown.
var level := 0.0

var _is_clearing := false
var _since := 0.0
# The worst of the marks I've been told of, or 0.
var _told := 0.0
var _has_felt := false
var _drew := []


func _init() -> void:
	visible = false
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tooltip_text = Gloom.TIP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


# to is what the host last said. is_in_light is whether I'm out of the dark where I stand, by the same rule as the host's.
func step(seconds: float, to: float, is_in_light: bool) -> void:
	_since += seconds
	level = move_toward(level, to, EASES * seconds)
	_is_clearing = is_in_light and level > 0.0
	visible = level > 0.0 and (visible or level >= SHOWS_FROM)
	_look_at_marks(to)
	if not visible:
		return
	var each := Pixels.of(self)
	var icon := _icon().get_size()
	var wants := Vector2(PAD * 3.0 + icon.x + PARTS * (PART.x + BETWEEN) - BETWEEN, icon.y + PAD * 2.0 - 2.0) * each
	if custom_minimum_size != wants:
		custom_minimum_size = wants
	var draws := [filled(level), color(), each, _is_clearing]
	if draws != _drew:
		_drew = draws
		queue_redraw()


func _look_at_marks(to: float) -> void:
	while _told > 0.0 and to < _told - SAFE_AGAIN:
		_told = _mark_under(_told)
	var now := _mark_under(to, true)
	if now <= _told:
		return
	_told = now
	if now > Gloom.FEELS_FROM or not _has_felt:
		_has_felt = true
		reached.emit(now)


# The worst mark that's less than this, or as much, or 0.
static func _mark_under(at: float, or_at := false) -> float:
	return MARKS.reduce(func(last: float, mark: float) -> float: return mark if mark < at or or_at and mark <= at else last, 0.0)


# Straight there, with nothing said: I've just been woken, or walked out.
func snap(to: float) -> void:
	level = to
	_told = _mark_under(to, true)
	visible = level >= SHOWS_FROM


# Another game, or I've left it.
func forget() -> void:
	snap(0.0)


func _icon() -> Texture2D:
	return Icons.texture(CLEARS_ICON if _is_clearing else ICON)


# How many of its parts are full. The first is as soon as there's any.
static func filled(at: float) -> int:
	return ceili(clampf(at, 0.0, 1.0) * PARTS - 0.001)


func color() -> Color:
	if _is_clearing:
		return CLEARS
	if level >= Gloom.WARNS_AT:
		return NEARLY if fposmod(_since * BLINKS, 1.0) < 0.6 else NEARLY.darkened(0.35)
	return STUMBLES if level >= Gloom.STUMBLES_FROM else GROWS


func _draw() -> void:
	var brush := Brush.new(self)
	var each := brush.each
	brush.box(Rect2(Vector2.ZERO, size))
	var icon := _icon()
	brush.picture(icon, Vector2(PAD * each, (size.y - icon.get_height() * each) / 2.0))
	var from := Brush.snapped_on(self, Vector2((PAD * 2.0 + icon.get_width()) * each, (size.y - PART.y * each) / 2.0))
	for i in PARTS:
		draw_rect(Rect2(from + Vector2(i * (PART.x + BETWEEN) * each, 0.0), PART * each), color() if i < filled(level) else EMPTY)


func _make_custom_tooltip(for_text: String) -> Object:
	return Brush.tip(for_text)
