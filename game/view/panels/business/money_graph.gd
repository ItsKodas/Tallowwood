class_name MoneyGraph
extends Control

# The graph on Y's Money tab: a bar for each day, what came in going up and what went out going down, and a line joining each
# day's profit over them. Today's is the last one, chequered because it isn't finished. A click anywhere in a day's column
# picks it. A day so big it would flatten the rest is torn off at the edge, with what it really was written on it.

# The number of the day clicked on.
signal picked(day: int)

const IN := Color("8fd694")
const OUT := Color("d9694f")
const PROFIT := Color("fff3d6")
const LINE := Color("5b4f68")
const PICKED := Color("4a3f61")
const NOW := "Now"
const WORDS := 11
const HIGH := 176.0
# Room for the days' numbers under it, and at least this for the dollars beside it.
const FOOT := 20.0
const LEAST_AXIS := 46.0
# About how many lines there are across it, and the least it goes up to altogether, so $3 isn't a tower.
const LINES := 5
const LEAST_HIGH := 50
# A day is torn off if its longer side is this many times the middle day's, there's a gap below it (it's GAP times the next), and
# no more than one in ODD_ONES are. So the odd huge day or two are, but a place that's steadily doing better isn't. With
# fewer days than LEAST_DAYS nothing is, so a new place's best day yet is shown whole.
const ODD := 4.0
const GAP := 1.5
const ODD_ONES := 3
const LEAST_DAYS := 5
# A torn bar's side is at least this much of the tallest, and a bit longer than anything whole on it.
const TORN_SIDE := 0.6
const PAST_WHOLE := 1.1
# How many chunky pixels in from the edge a bar's torn.
const TEAR_IN := 11.0

# {day, came, went}, oldest first, with today last.
var _days := []
var _day := 0
var _over := -1
# What the lines are apart, and how far it goes up and down, in dollars. See shape_of.
var _shape := {}


func _init() -> void:
	custom_minimum_size = Vector2(0.0, HIGH + FOOT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_exited.connect(_hover.bind(-1))


func show_days(days: Array, day: int) -> void:
	_days = days
	_day = day
	_shape = shape_of(days)
	queue_redraw()


# {step, up, down}: a line every step dollars, up to up above the middle and down to down below it. Anything past that is torn.
static func shape_of(days: Array) -> Dictionary:
	var all := days.map(func(one): return maxi(one.came, one.went)).filter(func(much): return much > 0)
	all.sort()
	all.reverse()
	var whole: int = all[0] if not all.is_empty() else 0
	if all.size() >= LEAST_DAYS:
		for n in range(1, all.size() / ODD_ONES + 1):
			if all[n - 1] > all[all.size() / 2] * ODD and all[n - 1] > all[n] * GAP:
				whole = all[n]
	var up := _side(days.map(func(one): return one.came), whole)
	var down := _side(days.map(func(one): return one.went), whole)
	up = maxf(up, LEAST_HIGH - down)
	var step := _round_step((up + down) / LINES)
	return {"step": step, "up": ceili(up / step) * step, "down": ceili(down / step) * step}


# How far one side has to go: as far as its longest, or, if that's torn, past everything on it that isn't.
static func _side(all: Array, whole: int) -> float:
	var kept: float = all.filter(func(much): return much <= whole).reduce(func(most, much): return maxi(most, much), 0)
	return kept if all.all(func(much): return much <= whole) else maxf(kept * PAST_WHOLE, whole * TORN_SIDE)


# The nearest of 5, 10, 20, 25, 50, 100, 200, 250 and so on that's no smaller.
static func _round_step(least: float) -> int:
	if least <= 5.0:
		return 5
	var tens := 1
	while true:
		for one: int in [10, 20, 25, 50]:
			if one * tens >= least:
				return one * tens
		tens *= 10
	return tens


static func dollars(much: int) -> String:
	return ("$%d" if much >= 0 else "-$%d") % absi(much)


# Short enough to go on a bar.
static func _short(much: int) -> String:
	return "$%d" % much if much < 10000 else "$%dk" % roundi(much / 1000.0)


func _axis() -> float:
	return maxf(LEAST_AXIS, _ticks().map(func(much): return Brush.words_size(dollars(much), -1.0, WORDS).x + 12.0).max())


func _ticks() -> Array:
	return range(-_shape.down, _shape.up + 1, _shape.step)


func _wide() -> float:
	return (size.x - _axis()) / Books.SHOWN


# Which day's column this is in, or -1.
func column_at(at: Vector2) -> int:
	if _days.is_empty() or at.x < _axis():
		return -1
	var i := floori((at.x - _axis()) / _wide())
	return i if i < _days.size() else -1


# The profit of the day under the pointer.
func _get_tooltip(at: Vector2) -> String:
	var i := column_at(at)
	if i < 0:
		return ""
	return "%s: %s" % [MoneyTab.TODAY if i == _days.size() - 1 else MoneyTab.DAY % _days[i].day, dollars(_days[i].came - _days[i].went)]


func _make_custom_tooltip(for_text: String) -> Object:
	return Brush.tip(for_text)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover(column_at(event.position))
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var i := column_at(event.position)
		if i >= 0:
			accept_event()
			picked.emit(_days[i].day)


func _hover(i: int) -> void:
	if i != _over:
		_over = i
		queue_redraw()


func _draw() -> void:
	if _days.is_empty():
		return
	var each := Pixels.of(self)
	var axis := _axis()
	var wide := _wide()
	var per: float = (HIGH - each * 2.0) / (_shape.up + _shape.down)
	var zero := roundf(_shape.up * per / each) * each + each
	_lines(axis, size.x - axis, zero, per, each, LINE)
	for much: int in _ticks():
		var words := dollars(much)
		Brush.write(self, words, Vector2(axis - 8.0 - Brush.words_size(words, -1.0, WORDS).x, zero - roundf(much * per / each) * each + (Brush.capital(WORDS) + each) / 2.0), Chunky.FAINT, WORDS)
	var named := _named(wide)
	var bar := roundf(wide * 0.56 / each / 2.0) * 2.0 * each
	for i in _days.size():
		var one: Dictionary = _days[i]
		var left := axis + i * wide
		var mid := left + wide / 2.0
		if one.day == _day or i == _over:
			Brush.new(self).box(Rect2(left + 1.0, -2.0, wide - 2.0, HIGH + FOOT + 2.0), PICKED, PlainLook.HIGHLIGHT if one.day == _day else LINE, true)
			_lines(left + 4.0, wide - 8.0, zero, per, each, LINE.lightened(0.15))
		var is_now := i == _days.size() - 1
		var up := roundf(minf(one.came, _shape.up) * per / each) * each
		var down := roundf(minf(one.went, _shape.down) * per / each) * each
		_bar(Rect2(mid - bar / 2.0, zero - up, bar, up), IN, is_now, each)
		_bar(Rect2(mid - bar / 2.0, zero + each, bar, down), OUT, is_now, each)
		# Further in if there's room, clear of the arrow for a profit that's off the graph too.
		if one.came > _shape.up:
			_tear(mid - bar / 2.0, zero - up + each * (TEAR_IN if up > each * TEAR_IN * 2.0 else 4.0), bar, each)
		if one.went > _shape.down:
			_tear(mid - bar / 2.0, zero + down - each * (TEAR_IN if down > each * TEAR_IN * 2.0 else 5.0), bar, each)
		if not i in named:
			continue
		var name := _name_at(i)
		Brush.write(self, name, Vector2(mid - Brush.words_size(name, -1.0, WORDS).x / 2.0, HIGH + FOOT - 5.0), Brush.LIGHT if one.day == _day else Chunky.FAINT, WORDS)
	_profit(axis, wide, zero, per, each)
	# Over the line, or it'd cross them out.
	var torn := func(kind: String, most: int) -> Array: return range(_days.size()).filter(func(i): return _days[i][kind] > most).map(func(i): return [_days[i][kind], axis + (i + 0.5) * wide])
	_say(torn.call("came", _shape.up), zero - each * 3.0, -1.0, each)
	_say(torn.call("went", _shape.down), zero + each * 7.0, 1.0, each)


func _name_at(i: int) -> String:
	return NOW if i == _days.size() - 1 else str(_days[i].day)


# The days there's room to number: all of them, or every second or so, counting back from today, and the picked one if it isn't up against today.
func _named(wide: float) -> Array:
	var widest: float = range(_days.size()).map(func(i): return Brush.words_size(_name_at(i), -1.0, WORDS).x).max()
	var apart := maxi(ceili((widest + 3.0) / wide), 1)
	var at := _days.find_custom(func(one): return one.day == _day)
	if at < 0 or at > _days.size() - 1 - apart:
		at = _days.size() - 1
	return range(_days.size()).filter(func(i): return i == _days.size() - 1 or i == at or (_days.size() - 1 - i) % apart == 0 and absi(i - at) >= apart)


func _lines(from: float, long: float, zero: float, per: float, each: float, color: Color) -> void:
	for much: int in _ticks():
		draw_rect(Rect2(Brush.snapped_on(self, Vector2(from, zero - roundf(much * per / each) * each)), Vector2(long, each)), color if much != 0 else Chunky.FAINT)


# What torn bars really were, [dollars, middle of its bar] each, left to right. One that would run into the last goes a line
# further out.
func _say(torn: Array, y: float, way: float, each: float) -> void:
	var end := -INF
	var is_out := false
	for one: Array in torn:
		var words := _short(one[0])
		var long := Brush.words_size(words, -1.0, WORDS).x
		var left := minf(one[1] - long / 2.0, size.x - long)
		is_out = left < end + each * 2.0 and not is_out
		end = left + long
		Brush.write_edged(self, words, Vector2(left, y + (way * (Brush.capital(WORDS) + each * 3.0) if is_out else 0.0)), Brush.LIGHT, WORDS)


# A jagged gap across a bar.
func _tear(left: float, y: float, bar: float, each: float) -> void:
	for n in roundi(bar / each):
		var at := Vector2(left + n * each, y - each * (n % 4 if n % 4 < 3 else 1))
		draw_rect(Rect2(Brush.snapped_on(self, at), Vector2(each, each * 2.0)), Brush.DARK)


func _bar(rect: Rect2, color: Color, is_now: bool, each: float) -> void:
	if rect.size.y <= 0.0:
		return
	var from := Brush.snapped_on(self, rect.position)
	var many := Vector2i((rect.size / each).round())
	draw_rect(Rect2(from, rect.size), color.darkened(0.6) if is_now else color)
	# Today isn't finished, so it's every other pixel. The rest have a lighter left edge and flecks, as everything else has.
	if not is_now:
		draw_rect(Rect2(from, Vector2(each, rect.size.y)), color.lightened(0.25))
	for x in range(0 if is_now else many.x - 3, many.x):
		for y in many.y:
			if (x + y) % 2 == 0:
				draw_rect(Rect2(from + Vector2(x, y) * each, Vector2.ONE * each), color if is_now else color.darkened(0.22))


# Profit from day to day, a chunky pixel at a time with a dark edge, over the bars. The last stretch, to today, is dotted. One
# that's off the graph is an arrow at the edge.
func _profit(axis: float, wide: float, zero: float, per: float, each: float) -> void:
	var spots: Array[Vector2i] = []
	# -1 for one off the bottom, 1 off the top.
	var off := []
	for i in _days.size():
		var much: int = _days[i].came - _days[i].went
		off.append(-1 if much < -_shape.down else 1 if much > _shape.up else 0)
		var y := clampf(zero - much * per, each * 4.0, HIGH - each * 4.0) if off[-1] != 0 else zero - much * per
		spots.append(Vector2i(roundi((axis + (i + 0.5) * wide) / each), roundi(y / each)))
	var dots: Array[Vector2i] = []
	for i in range(1, spots.size()):
		var way := spots[i] - spots[i - 1]
		var steps := maxi(maxi(absi(way.x), absi(way.y)), 1)
		for n in steps + 1:
			if i < spots.size() - 1 or n % 4 < 2:
				dots.append(Vector2i(Vector2(spots[i - 1]).lerp(Vector2(spots[i]), float(n) / steps).round()))
	for dot in dots:
		_put(dot - Vector2i.ONE, Vector2i(3, 4), Brush.DARK, each)
	for spot in spots:
		_put(spot - Vector2i(3, 3), Vector2i(6, 6), Brush.DARK, each)
	for dot in dots:
		_put(dot, Vector2i(1, 2), PROFIT, each)
	for i in spots.size():
		if off[i] != 0:
			for n in 4:
				_put(spots[i] + Vector2i(n - 4, (n - 3) * -off[i]), Vector2i(8 - n * 2, 1), PROFIT, each)
		else:
			_put(spots[i] - Vector2i(2, 2), Vector2i(4, 4), PROFIT, each)
		if _days[i].day == _day:
			_put(spots[i] - Vector2i.ONE, Vector2i(2, 2), PlainLook.HIGHLIGHT, each)


func _put(at: Vector2i, big: Vector2i, color: Color, each: float) -> void:
	draw_rect(Rect2(Brush.snapped_on(self, Vector2(at) * each), Vector2(big) * each), color)


# A bit of a colour, for saying what it means.
class Swatch extends Control:
	var _color: Color
	var _is_line := false

	func _init(color: Color, is_line := false) -> void:
		_color = color
		_is_line = is_line
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _ready() -> void:
		get_window().size_changed.connect(_fit)
		_fit()

	func _fit() -> void:
		if is_inside_tree():
			custom_minimum_size = Vector2.ONE * maxf(12.0, ceilf(Pixels.of(self) * 6.0))
			queue_redraw()

	func _draw() -> void:
		var each := Pixels.of(self)
		var tall := each * (2.0 if _is_line else 5.0)
		draw_rect(Rect2(Brush.snapped_on(self, Vector2(0.0, (size.y - tall) / 2.0)), Vector2(each * 5.0, tall)), _color)
