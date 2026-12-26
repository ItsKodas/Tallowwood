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
# There's always room for as much as this.
const LONG_SUMS := ["-$88888", "-$88888"]
const HEADS := ["Sold", "Taken", "Cost", "Profit"]
# The least each column of numbers is. Big letters or numbers make it wider.
const WIDE := [44.0, 58.0, 54.0, 62.0]
const APART := 8.0
const WHAT_SOLD := "What sold"
const NOTHING_YET := "Nothing sold yet."
const NOTHING := "Nothing sold."
const THE_REST := "Everything else"
const OTHER_THINGS := "Other things"
const WAGES_SO_FAR := "Wages so far"
const BY_TONIGHT := "About $%d by tonight"
# The same at the top, where it's seen without scrolling. A finished day only has what they were paid.
const WAGES_NOW := "Wages so far: $%d, and about $%d by tonight."
const WAGES_PAID := "Wages: $%d."

var pinned: VBoxContainer
var graph := MoneyGraph.new()
# The day I'm looking at, or 0 for today, whichever day that is.
var day := 0

var _sums := Chunky.stack([], 2)
# What the graph and the list were last drawn from.
var _shown := 0
var _list_shown := 0
# {item: its row}, kept from one sale to the next, as making them again for a long list takes long enough to notice.
var _rows := {}
var _table := Chunky.stack([], 0)
var _none := Chunky.label("", WORDS, Chunky.FAINT)
var _rest := Chunky.stack([], 3)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 8)
	var key := Chunky.row([], 6)
	for one: Array in [[MoneyGraph.IN, "Came in"], [MoneyGraph.OUT, "Went out"], [MoneyGraph.PROFIT, "Profit"]]:
		key.add_child(MoneyGraph.Swatch.new(one[0], one[0] == MoneyGraph.PROFIT))
		key.add_child(Chunky.label(one[1], WORDS, Chunky.FAINT))
	graph.picked.connect(pick)
	pinned = Chunky.stack([key, graph, _sums], 8)
	_rows[""] = Row.new(Chunky.label(WHAT_SOLD, WORDS, Chunky.FAINT))
	_table.add_child(_rows[""])
	for part: Control in [_none, _table, _rest]:
		add_child(part)


func _ready() -> void:
	# Letters don't shrink with the window as much as everything else does, so the columns may need to be wider.
	get_window().size_changed.connect(func():
		_list_shown = 0
		_shown = 0
		if is_visible_in_tree():
			refresh())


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
		turned.emit()
	var today: Dictionary = pages[-1]
	var page: Dictionary = today if day == 0 else pages.filter(func(one): return one.day == day)[0]
	graph.show_days(pages.map(func(one): return {"day": one.day, "came": Books.came_in(one), "went": Books.went_out(one, wages if one == today else 0)}), page.day)
	var others := Books.others(page)
	if page == today and tonight > 0:
		_put_in_wages(others, wages, tonight)
	_draw_sums(page, wages if page == today else 0, tonight if page == today else 0)
	# A finished day's list stays as it is while things sell.
	var listed := [page.day, page.sold, others, day == 0].hash()
	if listed != _list_shown:
		_list_shown = listed
		_draw_list(page, others)


# Where a finished day's wages are.
static func _put_in_wages(others: Array, wages: int, tonight: int) -> void:
	var at := others.find_custom(func(one): return Books.SPENT.has(one.kind))
	others.insert(at if at >= 0 else others.size(), {"kind": Books.WAGES, "words": WAGES_SO_FAR, "much": -wages, "more": BY_TONIGHT % tonight})


func _draw_sums(page: Dictionary, wages: int, tonight: int) -> void:
	_clear(_sums)
	var profit := Books.profit(page, wages)
	var on_sales := Books.sales_profit(page)
	var head := Chunky.label(TODAY if day == 0 else DAY % page.day, Chunky.TITLE)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var flows := Chunky.label(FLOWS % [MoneyGraph.dollars(Books.came_in(page)), MoneyGraph.dollars(Books.went_out(page, wages))], WORDS, Chunky.FAINT)
	flows.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_sums.add_child(Chunky.row([head, flows, Chunky.label(MoneyGraph.dollars(profit), Chunky.TITLE, _tint(profit))], 10))
	var sums := _trimmed(SUMS % [MoneyGraph.dollars(on_sales), MoneyGraph.dollars(profit - on_sales)])
	sums.at_least = ceilf(Brush.words_size(SUMS % LONG_SUMS, -1.0, WORDS).x)
	_sums.add_child(sums)
	var paid: int = page.spent.get(Books.WAGES, 0)
	var words := WAGES_NOW % [wages, tonight] if tonight > 0 else WAGES_PAID % paid if paid > 0 else ""
	_sums.add_child(_trimmed(words))


# It never asks for room of its own, or the graph would shift from day to day in a narrow window.
static func _trimmed(words: String) -> PixelLabel:
	var out := Chunky.label(words, WORDS, Chunky.FAINT)
	out.can_trim = true
	return out


func _draw_list(page: Dictionary, others: Array) -> void:
	var sold := Books.lines(page)
	_none.text = NOTHING_YET if day == 0 else NOTHING
	_none.visible = sold.is_empty()
	_table.visible = not sold.is_empty()
	var lines := {"": HEADS}
	for one: Array in sold:
		lines[one[0]] = [str(one[1]), "$%d" % one[2], "$%d" % one[3], MoneyGraph.dollars(one[2] - one[3])]
	var wide := WIDE.duplicate()
	for cells: Array in lines.values():
		for i in cells.size():
			wide[i] = maxf(wide[i], ceilf(Brush.words_size(cells[i], -1.0, WORDS).x) + APART)
	for item: String in _rows.keys():
		if not lines.has(item):
			_table.remove_child(_rows[item])
			_rows[item].queue_free()
			_rows.erase(item)
	_rows[""].say(HEADS, [Chunky.FAINT, Chunky.FAINT, Chunky.FAINT, Chunky.FAINT], wide)
	for n in sold.size():
		var one: Array = sold[n]
		if not _rows.has(one[0]):
			_rows[one[0]] = Row.new(_name_of(one[0]))
			_table.add_child(_rows[one[0]])
		_table.move_child(_rows[one[0]], n + 1)
		_rows[one[0]].say(lines[one[0]], [Brush.LIGHT, Brush.LIGHT, Brush.LIGHT if one[3] > 0 else Chunky.FAINT, _tint(one[2] - one[3])], wide)
	_clear(_rest)
	_rest.visible = not others.is_empty()
	_rest.add_child(Chunky.label(THE_REST, WORDS, Chunky.FAINT))
	for one: Dictionary in others:
		var more := _trimmed(one.more)
		more.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var words := Chunky.row([Chunky.label(one.words, WORDS), more], 12)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# Stock bought or used is neither made nor lost, so it's neither colour.
		_rest.add_child(Chunky.row([words, Chunky.label(MoneyGraph.dollars(one.much), WORDS, Brush.LIGHT if one.kind == Books.STOCK else _tint(one.much))], 8))


# Its picture and its name, which ends in dots if it's too long. The pointer on it says it all.
static func _name_of(item: String) -> Control:
	var words := Chunky.label(OTHER_THINGS if item == Books.OTHER else Things.ITEMS[item].name, WORDS)
	words.can_trim = true
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if item == Books.OTHER:
		return Chunky.row([words], 0)
	words.tooltip_text = words.text
	words.mouse_filter = Control.MOUSE_FILTER_PASS
	return Chunky.row([ChunkyLine.new([{"icon": item}]), words], 6)


static func _tint(much: int) -> Color:
	return PlainLook.RATINGS.good if much > 0 else PlainLook.RATINGS.poor if much < 0 else Chunky.FAINT


static func _clear(box: Container) -> void:
	for part in box.get_children():
		box.remove_child(part)
		part.queue_free()


# Something that sold, and its numbers in their columns.
class Row extends HBoxContainer:
	var _cells: Array[PixelLabel] = []

	func _init(left: Control) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_theme_constant_override("separation", 4)
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_child(left)
		for i in WIDE.size():
			var cell := Chunky.label("", WORDS)
			var holder := Chunky.row([cell], 0)
			holder.alignment = BoxContainer.ALIGNMENT_END
			_cells.append(cell)
			add_child(holder)

	func say(words: Array, tints: Array, wide: Array) -> void:
		for i in _cells.size():
			if _cells[i].text != words[i]:
				_cells[i].text = words[i]
			_cells[i].color = tints[i]
			_cells[i].get_parent().custom_minimum_size.x = wide[i]
