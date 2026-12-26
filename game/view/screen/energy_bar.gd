class_name EnergyBar
extends Control

# How much energy I've left, in a small bar at the very bottom left, under who's here (see Hud.place_energy). The end of it that's gone dark is what only sleep, or some food, brings
# back. It's out of the way unless I've under half left, I've just had something, or the dark end's grown a good bit.

# The first time this is me worn out.
signal worn_out

const PARTS := 12
# In chunky pixels.
const PART := Vector2(4.0, 5.0)
# In a narrow window they're cut down as far as this.
const LEAST_WIDE := 2.0
const BETWEEN := 1.0
const PAD := 3.0
const ICON := "energy"
const EMPTY := Color("463d5c")
const GONE := Color("241d33")
const FINE := Color("9fd67a")
const WORN := Color("ef9a4a")
const RESTED_BY_FOOD := Color("ffd45c")
const SHOWS_UNDER := 50.0
# Once it's up, it stays till there's this much more.
const HIDES_OVER := 55.0
# How long it's up after something to eat or drink, or once the top's come down this much since it was last seen.
const SHOWN_FOR := 7.0
const TOP_DROPS := 12.0
# How quickly it goes to what I was last told, a second.
const EASES := 12.0

# How much is left and how much of it could be filled, as shown.
var level := Energy.FULL
var top := Energy.FULL

# How wide each part is, and how wide the whole of it may be (see Hud.place_energy).
var _part := PART
var _room := INF
var _shown_for := 0.0
var _top_seen := Energy.FULL
var _is_quick := false
# Nothing's been shown yet, so it goes straight to what it's told.
var _is_new := true
var _has_said := false
var _drew := []


func _init() -> void:
	visible = false
	tooltip_text = Energy.TIP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


# one is what the host last said of me, as Energy has it. is_on is whether anyone gets tired here.
func step(seconds: float, one: Dictionary, is_on: bool) -> void:
	if _is_new:
		_is_new = false
		level = one.now
		top = one.top
		_top_seen = top
	level = move_toward(level, one.now, EASES * seconds)
	top = move_toward(top, one.top, EASES * seconds)
	_is_quick = one.boost > 1.0
	_shown_for -= seconds
	if absf(_top_seen - one.top) >= TOP_DROPS:
		show_for()
	visible = is_on and (_shown_for > 0.0 or level < (HIDES_OVER if visible else SHOWS_UNDER))
	if not visible:
		return
	_top_seen = one.top
	if one.now < Energy.WORN_FROM and not _has_said:
		_has_said = true
		worn_out.emit()
	var each := Pixels.of(self)
	var icon := Icons.texture(ICON).get_size()
	_part.x = PART.x
	while _part.x > LEAST_WIDE and _wide(icon.x) * each > _room:
		_part.x -= 1.0
	var wants := Vector2(_wide(icon.x), icon.y + PAD * 2.0 - 2.0) * each
	if custom_minimum_size != wants:
		custom_minimum_size = wants
	var draws := [filled(level), filled(top), color(), wants]
	if draws != _drew:
		_drew = draws
		queue_redraw()


func _wide(icon: float) -> float:
	return PAD * 3.0 + icon + PARTS * (_part.x + BETWEEN) - BETWEEN


# How much room there is for it across the screen.
func fit_to(wide: float) -> void:
	_room = wide


# I've just had something.
func show_for(seconds := SHOWN_FOR) -> void:
	_shown_for = seconds


# Another game, or another day.
func forget() -> void:
	_is_new = true
	_shown_for = 0.0
	visible = false


# How many of its parts are full. The last one goes only when there's nothing left at all.
static func filled(at: float) -> int:
	return ceili(clampf(at / Energy.FULL, 0.0, 1.0) * PARTS - 0.001)


func color() -> Color:
	return RESTED_BY_FOOD if _is_quick else WORN if level < Energy.WORN_FROM else FINE


func _draw() -> void:
	var brush := Brush.new(self)
	var each := brush.each
	brush.box(Rect2(Vector2.ZERO, size))
	var icon := Icons.texture(ICON)
	brush.picture(icon, Vector2(PAD * each, (size.y - icon.get_height() * each) / 2.0))
	var from := Brush.snapped_on(self, Vector2((PAD * 2.0 + icon.get_width()) * each, (size.y - _part.y * each) / 2.0))
	for i in PARTS:
		draw_rect(Rect2(from + Vector2(i * (_part.x + BETWEEN) * each, 0.0), _part * each), color() if i < filled(level) else EMPTY if i < filled(top) else GONE)


func _make_custom_tooltip(for_text: String) -> Object:
	return Brush.tip(for_text)
