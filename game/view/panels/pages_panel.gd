class_name PagesPanel
extends ChunkyPanel

# The phone book: everyone I can order from, then what one of them sells and how soon it can come. What's on its way is beside
# the list. Nothing's paid until the order's placed.

signal closed

const PAPER := Color("f2cb4b")
const INK := Color("3a2a1e")
const FAINT_INK := Color("75551f")
const LIST := 430.0
const COMING := 290.0
const PAGE := 600.0
const ABOUT := "One fee covers a whole pallet, and a truck brings it to the road."
# As many kinds of goods as fit on a card.
const MOST_KINDS := 3
const IN_BULK := "Hold + to go faster. " + Clicks.HINT + "."
const SEEDS_NEED := "Dig soil with a hoe, which you make at a workbench. Then hold the seeds and click it."

# Who I'm looking at, or "" for the list of everyone.
var from := ""
var way := Pages.STANDARD

var _page := Chunky.stack([], 0)
# {item: KeepBox}
var _boxes := {}
var _ways := {}
var _sum := Chunky.label("")
var _why := Chunky.label("", Brush.WORDS - 1, Chunky.FAINT)
var _order: ChunkyButton
var _coming: VBoxContainer = null
var _coming_list: ChunkyScroll = null
# The order I've said I want to cancel, once.
var _cancels := 0
var _shown := []


func _init() -> void:
	super([_page], 18.0)
	fill = PAPER
	line = INK
	show_all()


# Everyone in the book.
func show_all() -> void:
	from = ""
	_clear()
	var ads := Chunky.stack([], 8)
	for who in Pages.BUSINESSES:
		ads.add_child(BusinessRow.new(who, show_one.bind(who)))
	ads.custom_minimum_size.x = LIST
	_coming = Chunky.stack([], 6)
	_coming.custom_minimum_size.x = COMING
	_coming_list = ChunkyScroll.new(_coming)
	_coming_list.custom_minimum_size.x = COMING + ChunkyScroll.ROOM + ChunkyScroll.BAR
	_coming_list.size_flags_horizontal = Control.SIZE_SHRINK_END
	_coming_list.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var beside := Chunky.stack([Chunky.label("On its way", Brush.WORDS + 2, INK), _coming_list], 6)
	var lists := Chunky.row([ads, beside], 16)
	_page.add_child(Chunky.stack([_head(Pages.TITLE, _close_button()), Chunky.paragraph(ABOUT, LIST + COMING, Brush.WORDS - 1, FAINT_INK), lists], 10))
	refresh()


# What one of them sells.
func show_one(who: String) -> void:
	from = who
	way = Pages.STANDARD
	_clear()
	var kind: Dictionary = Pages.BUSINESSES[who]
	var back := ChunkyButton.new([{"words": "Back"}], show_all)
	var list := Chunky.stack([], 8)
	for item in kind.sells:
		list.add_child(_row(item, kind.sells[item]))
	for how in [Pages.STANDARD, Pages.EXPRESS]:
		_ways[how] = ChunkyButton.new([], func():
			way = how
			_shown = [])
	_order = ChunkyButton.new([{"words": "Place order"}], _place, true)
	var sums := Chunky.stack([_sum, _why], 2)
	sums.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_order.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var rows := [list, Chunky.row([_ways.standard, _ways.express], 8), Chunky.row([sums, _order], 12)]
	if who == "seeds":
		rows.insert(1, Chunky.paragraph(SEEDS_NEED, PAGE, Brush.WORDS - 1, Chunky.FAINT))
	var body := ChunkyPanel.new(rows, 14.0, 12)
	body.custom_minimum_size.x = PAGE
	_page.add_child(Chunky.stack([_head(kind.name, Chunky.row([back, _close_button()], 8)), Chunky.paragraph(kind.about, PAGE, Brush.WORDS - 1, FAINT_INK), body], 10))
	refresh()


func _close_button() -> ChunkyButton:
	return ChunkyButton.new([{"words": "Close"}, {"key": "P"}], func(): closed.emit())


static func _head(words: String, buttons: Control) -> Control:
	var title := Chunky.label(words, Chunky.TITLE + 4, INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return Chunky.row([title, buttons], 12)


func _clear() -> void:
	for part in _page.get_children():
		_page.remove_child(part)
		part.queue_free()
	_boxes = {}
	_ways = {}
	_coming = null
	_coming_list = null
	_cancels = 0
	_shown = []
	_sum = Chunky.label("")
	_why = Chunky.label("", Brush.WORDS - 1, Chunky.FAINT)


func _row(item: String, price: int) -> Control:
	var words := Chunky.stack([Chunky.label(Things.ITEMS[item].name), Chunky.label(about(item), Brush.WORDS - 1, Chunky.FAINT)], 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var each := Chunky.label("$%d each" % price)
	var box := KeepBox.new()
	box.most = Bag.stack_of(item) * Pages.STACKS
	box.is_shared = false
	box.hide_tips()
	_boxes[item] = box
	var icon := ChunkyLine.new([{"icon": item}])
	for part in [icon, each, box]:
		part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return Chunky.row([icon, words, each, box], 12)


# What's worth knowing about something before buying it.
static func about(item: String) -> String:
	var what := Garden.crop_of(item)
	if what == "":
		return "Drivers pay $%d" % Things.ITEMS[item].price if Things.ITEMS[item].has("price") else ("Plays the radio. Set it down anywhere" if item == "wireless" else "For building with")
	var crop: Dictionary = Things.CROPS[what]
	var pays := "Drivers pay $%d" % Things.ITEMS[what].price + (" each" if crop.gives > 1 else "")
	if crop.has("again"):
		return "Ready in %d days. Pick %d every %d days, %d times. %s" % [crop.days, crop.gives, crop.again, crop.times, pays]
	return "Ready in %d days. Gives %s. %s" % [crop.days, Things.some(what, crop.gives), pays]


func goods() -> Dictionary:
	var out := {}
	for item in _boxes:
		if _boxes[item].many > 0:
			out[item] = _boxes[item].many
	return out


func _process(_delta: float) -> void:
	if not Session.is_in():
		return
	refresh()


# Time goes by while it's open, so it looks again every frame and only writes what's different.
func refresh() -> void:
	if not Session.is_in():
		return
	if from == "":
		_show_coming()
	else:
		_show_sum()


func _show_sum() -> void:
	var state := Session.state
	var wants := goods()
	var whens := _ways.keys().map(func(how): return Pages.when(state, Pages.due(state, from, how)))
	var now := [from, way, wants, state.money, whens, state.orders.size()]
	if _shown == now:
		return
	_shown = now
	for i in 2:
		var how: String = _ways.keys()[i]
		_ways[how].parts = [{"words": "%s $%d, %s" % [how.capitalize(), Pages.fee(from, how), whens[i]]}]
		_ways[how].is_main = how == way
	var total := Pages.price(from, wants) + Pages.fee(from, way)
	var stacks := Pages.stacks(wants)
	var why := why_not(state, wants, total)
	_sum.text = "Total $%d" % total if not wants.is_empty() else "Nothing picked yet"
	_why.text = why if why != "" else IN_BULK if wants.is_empty() else "%d of %d stacks on the pallet. We have $%d" % [stacks, Pages.STACKS, state.money]
	_why.color = BuildRow.SHORT if why != "" else Chunky.FAINT
	_order.disabled = why != "" or wants.is_empty()
	_order.queue_redraw()


# Why this can't be ordered, or "".
static func why_not(state: Dictionary, wants: Dictionary, total: int) -> String:
	if wants.is_empty():
		return ""
	if Pages.stacks(wants) > Pages.STACKS:
		return Orders.TOO_MUCH % [Pages.stacks(wants), Pages.STACKS]
	if state.orders.size() >= Pages.MOST_ORDERS:
		return Orders.TOO_MANY % Pages.MOST_ORDERS
	return "That's more than the $%d we have." % state.money if total > state.money else ""


func _place() -> void:
	Session.ask("order", {"from": from, "goods": goods(), "way": way})
	show_all()


func _show_coming() -> void:
	var state := Session.state
	var ids: Array = state.orders.keys()
	ids.sort_custom(func(a, b): return state.orders[a].due < state.orders[b].due)
	var now := ids.map(func(id): return [id, state.orders[id].is_out, _when(state.orders[id]), id == _cancels])
	_fit_coming()
	if _shown == [now]:
		return
	_shown = [now]
	for part in _coming.get_children():
		_coming.remove_child(part)
		part.queue_free()
	if ids.is_empty():
		_coming.add_child(Chunky.paragraph("Nothing yet.", COMING, Brush.WORDS, FAINT_INK))
	for id in ids:
		_coming.add_child(_card(id, state.orders[id]))


func _card(id: int, order: Dictionary) -> Control:
	var parts := []
	for item in order.goods.keys().slice(0, MOST_KINDS):
		parts.append_array([{"icon": item}, {"words": str(order.goods[item])}])
	if order.goods.size() > MOST_KINDS:
		parts.append({"words": "+%d more" % (order.goods.size() - MOST_KINDS)})
	var goods := ChunkyLine.new(parts)
	goods.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := Chunky.row([goods], 8)
	if not order.is_out:
		# Anyone can, so it takes two clicks.
		var is_sure := id == _cancels
		var off := ChunkyButton.new([{"words": "Really?" if is_sure else "Cancel"}], func():
			if is_sure:
				Session.ask("cancel_order", {"id": id})
			_cancels = 0 if is_sure else id, is_sure)
		off.tooltip_text = "All $%d comes back" % order.paid
		off.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(off)
	var by: String = "" if order.by == Session.me else ", from %s" % order.by
	var card := ChunkyPanel.new([Chunky.label(_when(order)), Chunky.label("%s, $%d" % [Pages.BUSINESSES[order.from].short, order.paid] + by, Brush.WORDS - 1, Chunky.FAINT), row], 8.0, 3)
	card.custom_minimum_size.x = COMING
	return card


# There may be more of them than fit in a small window.
func _fit_coming() -> void:
	if not is_inside_tree():
		return
	var others := get_combined_minimum_size().y - _coming_list.get_combined_minimum_size().y
	var beside: float = _coming_list.get_parent().get_parent().get_child(0).get_combined_minimum_size().y
	var head: float = _coming_list.get_parent().get_child(0).get_combined_minimum_size().y + 6.0
	# Beside the ads it's free. Past the end of them it makes the whole page taller.
	_coming_list.at_most = maxf(beside - head, get_viewport_rect().size.y - Hud.MARGIN * 2.0 - others)


static func _when(order: Dictionary) -> String:
	if order.get("tries", 0) > 0 and not order.is_out:
		return "No room by the road"
	return "On the road" if order.is_out else _upper(Pages.when(Session.state, order.due))


static func _upper(words: String) -> String:
	return words.left(1).to_upper() + words.substr(1)
