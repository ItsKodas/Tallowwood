class_name OrdersList
extends Control

# The Orders list, bottom left: each waiting customer's dish, where they are, and whether it's Ready, Make it, Out of it or
# being brought, oldest first. Words only, from state.meal_orders, so every PC shows the same list. Over six, every Out of it
# order still shows, and a last line says how many more there are. It's drawn again only when what it says changes.

const WORDS := Brush.WORDS - 2
const PAD := Vector2(9.0, 6.0)
# Between one column and the next.
const BETWEEN := 12.0
const WHERE_INK := PlainLook.FAINT
# A bringer's name is never cut shorter than this many letters.
const NAME_LEAST := 4
# Where is never cut narrower than this (only measured, never drawn), so it still says where: rather than cut it shorter
# beside the hotbar, the list goes over it.
const WHERE_LEAST := "Table by the…"

# For tests: how many times it's been drawn.
var draws := 0

var _lines := []
# The screen's scale it was last fitted at.
var _scale := 0.0
# Each column's width.
var _widths := [0.0, 0.0, 0.0]
# The lines as drawn, cut short to fit in _beside, the room left of the hotbar, or failing that in _half.
var _drawn := []
var _beside := 0.0
# The room left of the middle of the screen.
var _half := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


# Each order as [dish, where, state], oldest first, at most MealOrders.MOST_LINES of them, then [MealOrders.MORE] for the rest.
# Over that many, the ones shown are every Out of it order first (the oldest, if there are more than fit), then the oldest of
# the rest, all shown oldest first.
# line is what those in line are after (MealOrders.in_line), {} for whoever isn't shown it: the most wanted go under the orders, as many as
# there's room for.
static func lines(state: Dictionary, line := {}) -> Array:
	var orders: Dictionary = state.get("meal_orders", {})
	var ids := MealOrders.in_order(orders)
	var shown := ids
	if ids.size() > MealOrders.MOST_LINES:
		var outs := ids.filter(func(id): return _is_out(orders[id])).slice(0, MealOrders.MOST_LINES)
		var rest := ids.filter(func(id): return not _is_out(orders[id])).slice(0, MealOrders.MOST_LINES - outs.size())
		shown = ids.filter(func(id): return id in outs or id in rest)
	var out := shown.map(func(id): return line_of(orders[id]))
	if shown.size() < ids.size():
		out.append([MealOrders.MORE % (ids.size() - shown.size())])
	var wanted := line.keys()
	wanted.sort_custom(func(a, b): return line[a] > line[b] or line[a] == line[b] and a < b)
	for dish: String in wanted.slice(0, maxi(MealOrders.MOST_LINES - out.size(), MealOrders.LEAST_IN_LINE)):
		out.append([MealOrders.dish_words(dish), MealOrders.IN_LINE, "x%d" % line[dish]])
	return out


static func _is_out(order: Dictionary) -> bool:
	return order.by == "" and order.state == MealOrders.OUT


static func line_of(order: Dictionary) -> Array:
	var said: String = MealOrders.BRINGING % order.by if order.by != "" else MealOrders.STATE_WORDS.get(order.state, "")
	return [MealOrders.dish_words(order.dish), order.where, said]


# Shown while there are orders, or anyone in line to show, and is_shown. Drawn again only when the lines have changed.
func refresh(state: Dictionary, is_shown: bool, line := {}) -> void:
	var now := lines(state, line) if is_shown else []
	visible = not now.is_empty()
	if now == _lines:
		return
	_lines = now
	_fit()


func shown() -> Array:
	return _lines


# Bottom left, beside the hotbar: bar is it and the room over it (Hud.bar_room). Names, then where, are cut short to fit
# beside it, where no narrower than WHERE_LEAST. If it still won't (a small window, where the letters can't get smaller, or
# long lines), it goes just above it, cut short to stay left of the middle, where I am, with two gaps' room for me (one
# brushed my shoulder in the smallest window). It never goes lower than lowest: the list of who's here is under it.
func keep_clear_of(bar: Rect2, lowest := INF) -> void:
	if not visible:
		return
	var beside := floorf(bar.position.x - Hud.MARGIN - Hud.GAP)
	var half := floorf(bar.get_center().x - Hud.MARGIN - Hud.GAP * 2.0)
	if _scale != Brush.screen_scale() or beside != _beside or half != _half:
		_beside = beside
		_half = half
		_fit()
	var corner := Vector2(Hud.MARGIN, minf(get_parent_area_size().y - Hud.MARGIN, lowest) - size.y)
	if Rect2(corner, size).intersects(bar):
		corner.y = bar.position.y - Hud.GAP - size.y
	corner = corner.round()
	if position != corner:
		position = corner


# The lines as they're drawn, cut short to fit.
func drawn_lines() -> Array:
	return _drawn


func _line_height() -> float:
	return Brush.words_size("Ag", -1.0, WORDS).y


static func _wide(text: String) -> float:
	return Brush.words_size(text, -1.0, WORDS).x


# Beside the hotbar if it fits there with where no narrower than WHERE_LEAST, or else as wide as half the screen allows:
# where kept to WHERE_LEAST if it can be, else as narrow as Inside.
func _fit() -> void:
	_scale = Brush.screen_scale()
	var least := _wide(WHERE_LEAST)
	if _beside <= 0.0 or not _fit_in(_beside, least):
		var half := _half if _half > 0.0 else INF
		if not _fit_in(half, least):
			_fit_in(half, _wide(MealOrders.INSIDE))
	queue_redraw()


# Cuts the lines short to fit in this width: the bringers' names first, down to NAME_LEAST letters, then where, down to
# where_least wide. Gives whether they fit.
func _fit_in(most: float, where_least: float) -> bool:
	_drawn = _lines.duplicate(true)
	var widths := _widths_of(_drawn)
	var over := _across(widths) + PAD.x * 2.0 - most
	if over > 0.0:
		var without := _wide(MealOrders.BRINGING % "")
		var to: float = widths[2] - over
		for line: Array in _drawn:
			var by := _by_of(line)
			if by != "" and _wide(line[2]) > to:
				var least := _wide(by.left(NAME_LEAST) + "…") if by.length() > NAME_LEAST else _wide(by)
				line[2] = MealOrders.BRINGING % Brush.trimmed(by, maxf(to - without, least), WORDS)
		widths = _widths_of(_drawn)
		over = _across(widths) + PAD.x * 2.0 - most
	if over > 0.0:
		var to := maxf(widths[1] - over, where_least)
		for line: Array in _drawn:
			if line.size() == 3 and _wide(line[1]) > to:
				line[1] = Brush.trimmed(line[1], to, WORDS)
		widths = _widths_of(_drawn)
	_widths = widths
	var heading := _wide(MealOrders.ORDERS)
	for line: Array in _drawn:
		if line.size() == 1:
			heading = maxf(heading, _wide(line[0]))
	size = (Vector2(maxf(_across(widths), heading), _line_height() * (1 + _drawn.size())) + PAD * 2.0).ceil()
	return size.x <= most


# Who's bringing it, from a line's state words, or "".
static func _by_of(line: Array) -> String:
	var tail := MealOrders.BRINGING % ""
	return line[2].trim_suffix(tail) if line.size() == 3 and line[2].ends_with(tail) else ""


static func _widths_of(lines: Array) -> Array:
	var out := [0.0, 0.0, 0.0]
	for line: Array in lines:
		if line.size() == 3:
			for i in 3:
				out[i] = maxf(out[i], _wide(line[i]))
	return out


static func _across(widths: Array) -> float:
	return widths[0] + BETWEEN + widths[1] + BETWEEN + widths[2]


func _draw() -> void:
	if _drawn.is_empty():
		return
	draws += 1
	var brush := Brush.new(self)
	brush.box(Rect2(Vector2.ZERO, size))
	var line := _line_height()
	var up := Brush.line_up(WORDS)
	Brush.write(self, MealOrders.ORDERS, PAD + Vector2(0.0, up), Brush.LIGHT, WORDS)
	var y := PAD.y + line
	for i in _drawn.size():
		var each: Array = _drawn[i]
		if each.size() == 1:
			Brush.write(self, each[0], Vector2(PAD.x, y + up), WHERE_INK, WORDS)
		else:
			var x := PAD.x
			var inks := [Brush.LIGHT, WHERE_INK, ink_of(_lines[i][2])]
			for column in 3:
				if each[column] != "":
					Brush.write(self, each[column], Vector2(x, y + up), inks[column], WORDS)
				x += _widths[column] + BETWEEN
		y += line


# Green for Ready, red for Out of it, and the usual light for the rest: the palette's colours for words on dark.
static func ink_of(said: String) -> Color:
	if said == MealOrders.STATE_WORDS[MealOrders.READY]:
		return PlainLook.RATINGS.good
	if said == MealOrders.STATE_WORDS[MealOrders.OUT]:
		return PlainLook.RATINGS.poor
	return Brush.LIGHT
