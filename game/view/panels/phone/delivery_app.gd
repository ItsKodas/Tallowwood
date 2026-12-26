class_name DeliveryApp
extends VBoxContainer

# Ringing the people who bring things: everyone I can order from, then what one of them sells and how soon it can come.
# What's on its way is at the top. Nothing's paid until the order's placed.

signal back

const PAPER := Color("f2cb4b")
const INK := Color("3a2a1e")
const FAINT_INK := Color("75551f")
const WIDTH := PhonePanel.SCREEN_WIDTH
const ABOUT := "One fee covers a whole pallet, and a truck brings it to the highway."
# As many kinds of goods as fit on a card.
const MOST_KINDS := 3
const IN_BULK := "Hold + to go faster. " + Clicks.HINT + "."
const WATER_ABOUT := "It's pumped straight into the tank. If it rains first, you only pay for what fits. Your sprinklers run as soon as it's in."
const WATER_IN := "The tank has %d of %d in it."
const PAIR := "Fried food sells only with a hotbox in the shop. Without one, it comes out two at a time and goes cold in about a minute."
const SEEDS_NEED := "Dig soil with a hoe. Then hold the seeds and click it."

# Who I'm looking at, or "" for the list of everyone.
var from := ""
var way := Pages.STANDARD

# {item: KeepBox}
var _boxes := {}
var _ways := {}
# Only while one of them is open.
var _sum: PixelLabel = null
var _why: PixelLabel = null
var _order: ChunkyButton
var _coming: VBoxContainer = null
# The order I've said I want to cancel, once.
var _cancels := 0
var _shown := []


func _init() -> void:
	add_theme_constant_override("separation", 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_all()


func go_back() -> void:
	if from == "":
		back.emit()
	else:
		show_all()


# Which shop I'm looking at, for the phone to come back to.
func where() -> Variant:
	return from


# Back to a shop, if it's still listed. Otherwise the list stays.
func go_to(page: Variant) -> void:
	if page is String and Pages.BUSINESSES.has(page) and Pages.is_listed(page):
		show_one(page)


# Everyone I can ring.
func show_all() -> void:
	from = ""
	_clear()
	_coming = Chunky.stack([], 6)
	add_child(PhonePanel.head(Pages.TITLE))
	add_child(_coming)
	add_child(PhonePanel.words(ABOUT))
	for who in Pages.BUSINESSES:
		if not Pages.is_listed(who):
			continue
		add_child(BusinessRow.new(who, show_one.bind(who)))
	refresh()


# What one of them sells.
func show_one(who: String) -> void:
	from = who
	way = Pages.STANDARD
	_clear()
	var kind: Dictionary = Pages.BUSINESSES[who]
	add_child(PhonePanel.head(kind.short))
	add_child(PhonePanel.words(kind.about))
	if who == "seeds":
		add_child(PhonePanel.words(SEEDS_NEED))
	if note(who) != "":
		add_child(PhonePanel.words(note(who)))
	# What can go in now comes first.
	var sells: Array = kind.sells.keys().filter(func(item: String) -> bool: return Pages.has_in(Session.state, item))
	if who == "seeds":
		var now := sells.filter(func(seed: String) -> bool: return Things.CROPS.keys().any(func(crop: String) -> bool: return Things.CROPS[crop].seed == seed and Seasons.can_plant_now(Session.state, crop)))
		sells = now + sells.filter(func(seed: String) -> bool: return not seed in now)
	for item in sells:
		add_child(_row(item, kind.sells[item]))
	if who == Pages.WATER:
		add_child(_water_row())
	# Water only comes the one way.
	for how in [Pages.STANDARD] if who == Pages.WATER else [Pages.STANDARD, Pages.EXPRESS]:
		_ways[how] = ChunkyButton.new([], func():
			way = how
			_shown = [])
		_ways[how].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_child(_ways[how])
	_sum = Chunky.label("")
	_why = PhonePanel.words("")
	_order = ChunkyButton.new([{"words": "Ring and order"}], _place, true)
	_order.size_flags_horizontal = Control.SIZE_SHRINK_END
	add_child(Chunky.stack([_sum, _why], 2))
	add_child(_order)
	refresh()


func _clear() -> void:
	for part in get_children():
		remove_child(part)
		part.queue_free()
	_boxes = {}
	_ways = {}
	_coming = null
	_cancels = 0
	_shown = []
	_sum = null
	_why = null


func _row(item: String, price: int) -> Control:
	var words := Chunky.stack([Chunky.label(Things.ITEMS[item].name), Chunky.label(each(item, price), Brush.WORDS - 1, Chunky.FAINT)], 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := KeepBox.new()
	box.most = Bag.stack_of(item) * Pages.STACKS / Pages.pack_of(item)
	box.is_shared = false
	box.hide_tips()
	_boxes[item] = box
	var icon := ChunkyLine.new([{"icon": item}])
	for part in [icon, words, box]:
		part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return Chunky.stack([Chunky.row([icon, words, box], 8), PhonePanel.words(about(item), Brush.WORDS - 2)], 2)


# The one thing the carter brings, by the load.
func _water_row() -> Control:
	var words := Chunky.stack([Chunky.label("Water"), Chunky.label("$%d for %d" % [Pages.water_price(Pages.BY), Pages.BY], Brush.WORDS - 1, Chunky.FAINT)], 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := KeepBox.new()
	box.is_shared = false
	box.hide_tips()
	_boxes[Pages.WATER] = box
	var icon := ChunkyLine.new([{"icon": "water"}])
	for part in [icon, words, box]:
		part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return Chunky.row([icon, words, box], 8)


# How much water's picked.
func water() -> int:
	return _boxes[Pages.WATER].many * Pages.BY if _boxes.has(Pages.WATER) else 0


# What one box click costs: each, or for a pack.
static func each(item: String, price: int) -> String:
	return "$%d for %d" % [price, Pages.pack_of(item)] if Pages.pack_of(item) > 1 else "$%d each" % price


# Under what someone sells, if there's something to say.
static func note(who: String) -> String:
	return PAIR if who == "butcher" else WATER_ABOUT if who == Pages.WATER else ""


# What's worth knowing about something before buying it.
static func about(item: String) -> String:
	var special := {"crockery": "A stack of plates and cups. For looks", "tea_towels": "A rail of three. For looks", "asphalt": "A drum. Covers 20 tiles of gravel road", "wings": "Fry 1 to 4 at a time. Drivers pay $8 a serve",
		Pastries.FRUIT: "A jar and a ball of dough make %d mince pies. Drivers pay $%d each. Only in Summer" % [Pastries.MINCE_TRAY, Things.ITEMS[Pastries.MINCE].price]}
	if special.has(item):
		return special[item]
	var what := Garden.crop_of(item)
	if what == "":
		if Things.ITEMS[item].has("price"):
			return "Drivers pay $%d" % Things.ITEMS[item].price
		var words := ItemWords.in_a_line(item, Session.state).trim_suffix(".")
		return "Plays the radio. Set it down anywhere" if item == "wireless" else words if words != "" else "For cooking with" if Ages.is_food(item) else "For building with"
	return "%s Drivers pay $%d%s" % [ItemWords.grows(item), Things.ITEMS[what].price, " each" if Things.CROPS[what].gives > 1 else ""]


# What to press next to get some of this from them: their row, then + beside it, then Ring and order. Null when it can't be.
func press_for(who: String, item: String) -> Control:
	if from == "":
		var rows := get_children().filter(func(part): return part is BusinessRow and part.who == who)
		return null if rows.is_empty() else rows[0]
	if from != who or not _boxes.has(item):
		return null
	if _boxes[item].many == 0:
		return _boxes[item].plus_button()
	return null if _order.disabled else _order


func goods() -> Dictionary:
	var out := {}
	for item in _boxes:
		if item != Pages.WATER and _boxes[item].many > 0:
			out[item] = _boxes[item].many * Pages.pack_of(item)
	return out


func refresh() -> void:
	if not Session.is_in():
		return
	if from == "":
		_show_coming()
	elif from == Pages.WATER:
		_show_water()
	else:
		_show_sum()


func _show_sum() -> void:
	var state := Session.state
	var wants := goods()
	var whens := _ways.keys().map(func(how): return Pages.when(state, Pages.due(state, from, how)))
	var now := [from, way, wants, state.money, whens, Orders.counted(state)]
	if _shown == now:
		return
	_shown = now
	for i in 2:
		var how: String = _ways.keys()[i]
		# Without the "about", so the whole of it fits on a phone.
		_ways[how].parts = [{"words": "%s $%d, %s" % [how.capitalize(), Pages.fee(from, how), whens[i].replace("about ", "")]}]
		_ways[how].is_main = how == way
	var total := Pages.price(from, wants) + Pages.fee(from, way)
	var stacks := Pages.stacks(wants)
	var why := why_not(state, wants, total)
	_sum.text = "Total $%d" % total if not wants.is_empty() else "Nothing picked yet"
	_why.text = why if why != "" else IN_BULK if wants.is_empty() else "%d of %d stacks on the pallet. We have $%d" % [stacks, Pages.STACKS, state.money]
	_why.color = PlainLook.RATINGS.poor if why != "" else Chunky.FAINT
	_order.disabled = why != "" or wants.is_empty()
	_order.queue_redraw()


func _show_water() -> void:
	var state := Session.state
	var box: KeepBox = _boxes[Pages.WATER]
	var most := Pages.most_water(state)
	# Never more than there's room for, which the garden and the rain both change.
	box.most = most / Pages.BY
	if box.many > box.most:
		box.many = box.most
		box._write()
	var many := water()
	var when := Pages.when(state, Pages.due(state, Pages.WATER, Pages.STANDARD))
	var now := [from, many, state.money, when, most, Water.level(state), Pages.water_order(state)]
	if _shown == now:
		return
	_shown = now
	_ways[Pages.STANDARD].parts = [{"words": _upper(when)}]
	_ways[Pages.STANDARD].is_main = true
	var why := why_no_water(state, many)
	_sum.text = "Total $%d for %d" % [Pages.water_price(many), many] if many > 0 else "Nothing picked yet"
	_why.text = why if why != "" else water_words(state)
	_why.color = PlainLook.RATINGS.poor if why != "" else Chunky.FAINT
	_order.disabled = why != "" or many == 0
	_order.queue_redraw()


# How the tank is, and what's to spend.
static func water_words(state: Dictionary) -> String:
	var id := Water.tank_in(state)
	return (WATER_IN % [Water.level(state), Water.holds(state.builds[id])] + " " if id != 0 else "") + "We have $%d" % state.money


# Why this much water can't be ordered, or "".
static func why_no_water(state: Dictionary, many: int) -> String:
	if Pages.water_order(state) != 0:
		return Orders.WATER_COMING
	if Pages.most_water(state) == 0:
		return Orders.TANK_FULL
	return "That's more than the $%d we have." % state.money if Pages.water_price(many) > state.money else ""


# Why this can't be ordered, or "".
static func why_not(state: Dictionary, wants: Dictionary, total: int) -> String:
	if wants.is_empty():
		return ""
	if Pages.stacks(wants) > Pages.STACKS:
		return Orders.TOO_MUCH % [Pages.stacks(wants), Pages.STACKS]
	if Orders.counted(state) >= Pages.MOST_ORDERS:
		return Orders.TOO_MANY % Pages.MOST_ORDERS
	return "That's more than the $%d we have." % state.money if total > state.money else ""


func _place() -> void:
	if from == Pages.WATER:
		Session.ask("order_water", {"many": water()})
	else:
		Session.ask("order", {"from": from, "goods": goods(), "way": way})
	show_all()


# The town pallet isn't the phone's, so it's left out.
func _show_coming() -> void:
	var state := Session.state
	var ids: Array = state.orders.keys().filter(func(id): return state.orders[id].from != TownTrade.FROM)
	ids.sort_custom(func(a, b): return state.orders[a].due < state.orders[b].due)
	var now := ids.map(func(id): return [id, state.orders[id].is_out, _when(state.orders[id]), id == _cancels])
	if _shown == [now]:
		return
	_shown = [now]
	for part in _coming.get_children():
		_coming.remove_child(part)
		part.queue_free()
	if ids.is_empty():
		return
	_coming.add_child(Chunky.label("On its way", Brush.WORDS + 2))
	for id in ids:
		_coming.add_child(_card(id, state.orders[id]))


func _card(id: int, order: Dictionary) -> Control:
	var parts := [{"icon": "water"}, {"words": str(order.water)}] if order.from == Pages.WATER else []
	for item in order.goods.keys().slice(0, MOST_KINDS):
		parts.append_array([{"icon": item}, {"words": str(order.goods[item])}])
	if order.goods.size() > MOST_KINDS:
		parts.append({"words": "+%d" % (order.goods.size() - MOST_KINDS)})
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
	var by: String = ", from staff" if SeedOrders.is_theirs(order) else "" if order.by == Session.me else ", from %s" % order.by
	var card := ChunkyPanel.new([Chunky.label(_when(order)), PhonePanel.words("%s, $%d" % [Pages.BUSINESSES[order.from].short, order.paid] + by, Brush.WORDS - 1, Chunky.FAINT, WIDTH - 20.0), row], 8.0, 3)
	return card


static func _when(order: Dictionary) -> String:
	if order.get("tries", 0) > 0 and not order.is_out:
		return "No room by the highway"
	return "On the road" if order.is_out else _upper(Pages.when(Session.state, order.due))


static func _upper(words: String) -> String:
	return words.left(1).to_upper() + words.substr(1)
