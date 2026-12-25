class_name Tiredness
extends Control

# It's late, and whoever's still up at 3 am passes out where they stand. The edges of the screen close in like heavy eyes, with
# a slow blink now and then near the end, and I'm told three times on the way. Too long in the dark of the mine does the same (see Gloom),
# and whichever's worse is what shows.

signal warned(words: String)

const FROM := 25.0
const WARNINGS := {
	25.0: "It's 1 am, and you're getting tired. Find a bed",
	26.0: "You can hardly keep your eyes open. You'll pass out at 3 am",
	26.5: "You're about to pass out! Press {sleep} to sleep",
}
# In town or at the mine, where the way to bed is Wal's cab.
const WARNINGS_AWAY := {
	25.0: "It's 1 am, and you're getting tired. Wal's cab will take you home",
	26.0: "You can hardly keep your eyes open. Get back to the cab before 3 am",
	26.5: "You're about to pass out! Get back to Wal's cab",
}
const BLINKS_FROM := 26.0
const BLINK_EVERY := 5.0
const BLINK_SECONDS := 0.9
# How far in the lids come from the top and the bottom, as a share of the window: at their heaviest, and in a blink.
const HEAVIEST := 0.15
const SHUT := 0.36
# A blink from the dark shuts this much of the way of one at three, so there's always seeing the way to a light.
const IN_GLOOM := 0.7
const DARK := Color(0.07, 0.04, 0.12)
# In the mine everything's as dark as that already, so there they're this, or they'd never be seen.
const GLOOMY := Color("30244c")
const BANDS := 7
const COLUMNS := 96
const AT_CORNERS := 0.35
const LOWER := 0.6

var _told := 0.0
var _lids := 0.0
var _color := DARK
var _since_blink := 0.0


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


# How worn out someone is at this hour, from 0 to 1.
static func at(hour: float) -> float:
	return clampf(inverse_lerp(FROM, Day.PASS_OUT, hour), 0.0, 1.0)


# What's said at this warning, with the key I have for sleeping. is_away is whether I'm in town or at the mine.
static func words(at_hour: float, is_away := false) -> String:
	return (WARNINGS_AWAY if is_away else WARNINGS)[at_hour].replace("{sleep}", Keys.cap("sleep"))


# The latest warning there's been by this hour, or 0.
static func due(hour: float) -> float:
	return WARNINGS.keys().reduce(func(last, one): return one if hour >= one else last, 0.0)


func step(seconds: float, hour: float, is_asleep: bool, is_away := false, gloom := 0.0) -> void:
	var now := due(hour)
	if now > _told and not is_asleep:
		warned.emit(words(now, is_away))
	_told = now
	_since_blink = fposmod(_since_blink + seconds, BLINK_EVERY) if hour >= BLINKS_FROM or gloom >= Gloom.WARNS_AT else BLINK_SECONDS
	var blink := sin(clampf(_since_blink / BLINK_SECONDS, 0.0, 1.0) * PI)
	var worn := maxf(at(hour), Gloom.felt(gloom))
	var lids := 0.0 if is_asleep else maxf(worn * HEAVIEST, blink * SHUT * maxf(at(hour), Gloom.felt(gloom) * IN_GLOOM))
	var color := GLOOMY if Gloom.felt(gloom) > at(hour) else DARK
	if not is_equal_approx(lids, _lids) or color != _color:
		_lids = lids
		_color = color
		queue_redraw()


# In bands, like the rest of the game's shading. Each lid hangs lowest in the middle, and goes in steps.
func _draw() -> void:
	if _lids <= 0.0:
		return
	var deep := size.y * _lids * 2.0
	var step := Pixels.of(self) * 2.0
	var band := deep / BANDS
	var color := Color(_color, 1.0)
	for i in COLUMNS:
		var x := floorf(size.x * i / COLUMNS)
		var wide := floorf(size.x * (i + 1) / COLUMNS) - x
		var droops := hangs((i + 0.5) / COLUMNS)
		for part in BANDS:
			color.a = 1.0 - pow(float(part + 1) / (BANDS + 1), 1.4)
			var from := 0.0 if part == 0 else roundf(band * part * droops / step) * step
			var to := roundf(band * (part + 1) * droops / step) * step
			draw_rect(Rect2(x, from, wide, to - from), color)
			# The bottom one barely moves, as they do.
			draw_rect(Rect2(x, size.y - to * LOWER, wide, (to - from) * LOWER), color)


# How far down the top lid comes here, from 0 to 1 across the window, as a share of its middle.
static func hangs(across: float) -> float:
	return lerpf(AT_CORNERS, 1.0, sqrt(sin(clampf(across, 0.0, 1.0) * PI)))
