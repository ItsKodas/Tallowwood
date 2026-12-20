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

# For tests: how many times it's been drawn.
var draws := 0

var _lines := []
# The screen's scale it was last fitted at.
var _scale := 0.0
# Each column's width.
var _widths := [0.0, 0.0, 0.0]


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


# Each order as [dish, where, state], oldest first, at most MealOrders.MOST_LINES of them, then [MealOrders.MORE] for the rest.
# Over that many, the ones shown are every Out of it order first (the oldest, if there are more than fit), then the oldest of
# the rest, all shown oldest first.
static func lines(state: Dictionary) -> Array:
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
	return out


static func _is_out(order: Dictionary) -> bool:
	return order.by == "" and order.state == MealOrders.OUT


static func line_of(order: Dictionary) -> Array:
	var said: String = MealOrders.BRINGING % order.by if order.by != "" else MealOrders.STATE_WORDS.get(order.state, "")
	return [MealOrders.dish_words(order.dish), order.where, said]


# Shown while there are orders and is_shown. Drawn again only when the lines have changed.
func refresh(state: Dictionary, is_shown: bool) -> void:
	var now := lines(state) if is_shown else []
	visible = not now.is_empty()
	if now == _lines:
		return
	_lines = now
	_fit()


func shown() -> Array:
	return _lines


# Bottom left, or just above whatever's at the bottom of the screen (the hotbar and the line over it), if it would cover it.
func keep_clear_of(bar: Rect2) -> void:
	if not visible:
		return
	if _scale != Brush.screen_scale():
		_fit()
	var room := get_parent_area_size()
	var corner := Vector2(Hud.MARGIN, room.y - Hud.MARGIN - size.y)
	if Rect2(corner, size).intersects(bar):
		corner.y = bar.position.y - Hud.GAP - size.y
	corner = corner.round()
	if position != corner:
		position = corner


func _line_height() -> float:
	return Brush.words_size("Ag", -1.0, WORDS).y


func _fit() -> void:
	_scale = Brush.screen_scale()
	_widths = [0.0, 0.0, 0.0]
	var most := Brush.words_size(MealOrders.ORDERS, -1.0, WORDS).x
	for line: Array in _lines:
		if line.size() == 1:
			most = maxf(most, Brush.words_size(line[0], -1.0, WORDS).x)
			continue
		for i in 3:
			_widths[i] = maxf(_widths[i], Brush.words_size(line[i], -1.0, WORDS).x)
	var across: float = _widths[0] + BETWEEN + _widths[1] + BETWEEN + _widths[2]
	size = (Vector2(maxf(across, most), _line_height() * (1 + _lines.size())) + PAD * 2.0).ceil()
	queue_redraw()


func _draw() -> void:
	if _lines.is_empty():
		return
	draws += 1
	var brush := Brush.new(self)
	brush.box(Rect2(Vector2.ZERO, size))
	var line := _line_height()
	var up := Brush.line_up(WORDS)
	Brush.write(self, MealOrders.ORDERS, PAD + Vector2(0.0, up), Brush.LIGHT, WORDS)
	var y := PAD.y + line
	for each: Array in _lines:
		if each.size() == 1:
			Brush.write(self, each[0], Vector2(PAD.x, y + up), WHERE_INK, WORDS)
		else:
			var x := PAD.x
			var inks := [Brush.LIGHT, WHERE_INK, ink_of(each[2])]
			for i in 3:
				if each[i] != "":
					Brush.write(self, each[i], Vector2(x, y + up), inks[i], WORDS)
				x += _widths[i] + BETWEEN
		y += line


# Green for Ready, red for Out of it, and the usual light for the rest.
static func ink_of(said: String) -> Color:
	if said == MealOrders.STATE_WORDS[MealOrders.READY]:
		return Overlay.BOARD_OPEN
	if said == MealOrders.STATE_WORDS[MealOrders.OUT]:
		return Overlay.BOARD_CLOSED
	return Brush.LIGHT
