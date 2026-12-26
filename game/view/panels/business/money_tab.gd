class_name MoneyTab
extends VBoxContainer

# Y's Money tab: a graph of the last couple of weeks, and under it the day I've picked: what each thing sold made, and everything
# else that moved the money. It all adds up to the day's profit (Books). The graph and the day's sums are in pinned, which the
# panel keeps above the list as it scrolls. Which day I'm looking at is only mine.

# I've picked another day, so the list starts from its top.
signal turned

const WORDS := TillCard.WORDS
const TODAY := "Today so far"
const DAY := "Day %d"
const FLOWS := "%s in, %s out"
const SUMS := "Profit on sales: %s. Everything else: %s."
const HEADS := ["Sold", "Taken", "Cost", "Profit"]
const WIDE := [44.0, 58.0, 54.0, 62.0]
const WHAT_SOLD := "What sold"
const NOTHING_YET := "Nothing sold yet."
const NOTHING := "Nothing sold."
const THE_REST := "Everything else"
const OTHER_THINGS := "Other things"
const WAGES_SO_FAR := "Wages so far"
const BY_TONIGHT := "About $%d by tonight"

var pinned: VBoxContainer
var graph := MoneyGraph.new()
# The day I'm looking at, or 0 for today, whichever day that is.
var day := 0

var _sums := Chunky.stack([], 2)
var _shown := 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 8)
	var key := Chunky.row([], 6)
	for one: Array in [[MoneyGraph.IN, "Came in"], [MoneyGraph.OUT, "Went out"], [MoneyGraph.PROFIT, "Profit"]]:
		key.add_child(MoneyGraph.Swatch.new(one[0], one[0] == MoneyGraph.PROFIT))
		key.add_child(Chunky.label(one[1], WORDS, Chunky.FAINT))
	graph.picked.connect(pick)
	pinned = Chunky.stack([key, graph, _sums], 8)


func pick(to: int) -> void:
	day = 0 if to == Session.state.day else to
	refresh()
	turned.emit()


# Nothing's drawn again unless a number on it has changed.
func refresh() -> void:
	if not Session.is_in():
		return
	var pages := Books.pages(Session.state)
	if pages.is_empty():
		return
	var wages := Staff.cost_so_far(Session.state)
	var tonight := Staff.day_cost(Session.state)
	var now := [pages, wages, tonight, day].hash()
	if now == _shown:
		return
	_shown = now
	# The day I was looking at may have been the oldest, and gone in the morning.
	if day != 0 and not pages.any(func(page): return page.day == day):
		day = 0
	var today: Dictionary = pages[-1]
	var page: Dictionary = today if day == 0 else pages.filter(func(one): return one.day == day)[0]
	graph.show_days(pages.map(func(one): return {"day": one.day, "came": Books.came_in(one), "went": Books.went_out(one, wages if one == today else 0)}), page.day)
	var others := Books.others(page)
	if page == today and tonight > 0:
		_put_in_wages(others, wages, tonight)
	_draw_sums(page, wages if page == today else 0)
	_draw_list(page, others)


# Where a finished day's wages are.
static func _put_in_wages(others: Array, wages: int, tonight: int) -> void:
	var at := others.find_custom(func(one): return Books.SPENT.has(one.kind))
	others.insert(at if at >= 0 else others.size(), {"kind": Books.WAGES, "words": WAGES_SO_FAR, "much": -wages, "more": BY_TONIGHT % tonight})


func _draw_sums(page: Dictionary, wages: int) -> void:
	_clear(_sums)
	var profit := Books.profit(page, wages)
	var on_sales := Books.sales_profit(page)
	var head := Chunky.label(TODAY if day == 0 else DAY % page.day, Chunky.TITLE)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var flows := Chunky.label(FLOWS % [MoneyGraph.dollars(Books.came_in(page)), MoneyGraph.dollars(Books.went_out(page, wages))], WORDS, Chunky.FAINT)
	flows.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_sums.add_child(Chunky.row([head, flows, Chunky.label(MoneyGraph.dollars(profit), Chunky.TITLE, _tint(profit))], 10))
	_sums.add_child(Chunky.label(SUMS % [MoneyGraph.dollars(on_sales), MoneyGraph.dollars(profit - on_sales)], WORDS, Chunky.FAINT))


func _draw_list(page: Dictionary, others: Array) -> void:
	_clear(self)
	var sold := Books.lines(page)
	if sold.is_empty():
		add_child(Chunky.label(NOTHING_YET if day == 0 else NOTHING, WORDS, Chunky.FAINT))
	else:
		var table := Chunky.stack([_line(Chunky.label(WHAT_SOLD, WORDS, Chunky.FAINT), HEADS, [Chunky.FAINT, Chunky.FAINT, Chunky.FAINT, Chunky.FAINT])], 0)
		for one: Array in sold:
			var made: int = one[2] - one[3]
			table.add_child(_line(_name_of(one[0]), [str(one[1]), "$%d" % one[2], "$%d" % one[3], MoneyGraph.dollars(made)],
				[Brush.LIGHT, Brush.LIGHT, Brush.LIGHT if one[3] > 0 else Chunky.FAINT, _tint(made)]))
		add_child(table)
	if others.is_empty():
		return
	var rest := Chunky.stack([Chunky.label(THE_REST, WORDS, Chunky.FAINT)], 3)
	for one: Dictionary in others:
		var words := Chunky.row([Chunky.label(one.words, WORDS), Chunky.label(one.more, WORDS, Chunky.FAINT)], 12)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# Stock bought or used is neither made nor lost, so it's neither colour.
		rest.add_child(Chunky.row([words, Chunky.label(MoneyGraph.dollars(one.much), WORDS, Brush.LIGHT if one.kind == Books.STOCK else _tint(one.much))], 8))
	add_child(rest)


# Its picture and its name, which ends in dots if it's too long.
static func _name_of(item: String) -> Control:
	var words := Chunky.label(OTHER_THINGS if item == Books.OTHER else Things.ITEMS[item].name, WORDS)
	words.can_trim = true
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if item == Books.OTHER:
		return Chunky.row([words], 0)
	return Chunky.row([ChunkyLine.new([{"icon": item}]), words], 6)


static func _tint(much: int) -> Color:
	return PlainLook.RATINGS.good if much > 0 else PlainLook.RATINGS.poor if much < 0 else Chunky.FAINT


static func _line(left: Control, cells: Array, tints: Array) -> Control:
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var parts := [left]
	for i in cells.size():
		var holder := Chunky.row([Chunky.label(cells[i], WORDS, tints[i])], 0)
		holder.alignment = BoxContainer.ALIGNMENT_END
		holder.custom_minimum_size.x = WIDE[i]
		parts.append(holder)
	return Chunky.row(parts, 4)


static func _clear(box: Container) -> void:
	for part in box.get_children():
		box.remove_child(part)
		part.queue_free()
