class_name TillCard
extends ChunkyPanel

# One till on Y's Counters tab: its name, how many are waiting, its Open switch (counters and bells only), and what it
# sells, as chips, each with a small x that takes it off. + Add opens a grid of everything it can sell. Clicking a good on
# its list shows its Keep back. Every click asks the host to set a value, never to flip one, so two friends clicking the
# same chip agree.

# The pointer's come onto it, or gone: its till is outlined on the land while it's on it.
signal hovered(till: int, is_in: bool)
# I've asked for something to change on this till.
signal touched(till: int)

const WIDTH := 470.0
const WORDS := StorageApp.WORDS
const WAITING := "%d waiting"
const SELLS := "Sells:"
const ADD := "+ Add"
const KEEP_BACK := "Keep back"
const OPEN := "Open"
const CLOSED := "Closed"
const TAKE_AND_SERVE := "Take and serve"
const TAKE_ORDERS := "Take orders only"
const PAYS_LATER := "Pay when the food arrives."
const CHIP_WORDS := {Tills.EVERY_DISH: "Every dish", Tills.EVERYTHING: "Everything here"}
const EDGE := Color("7d7280")

var till: int
var title: PixelLabel
var waiting: PixelLabel
var empty_words: PixelLabel
# null on an honesty box, which is never switched off.
var open_button: ChunkyButton
# [take and serve, take orders only], empty on an honesty box.
var order_buttons: Array = []
# Shown only while Take orders only is on; null on an honesty box.
var pays_later: PixelLabel
# {thing: StorageApp.Chip} for what's on its list. Clicking one picks it.
var chips := {}
# {thing: ChunkyButton}, the x beside each chip.
var offs := {}
var add_button: ChunkyButton
var keep_box: KeepBox
# The thing clicked on its list, and whether + Add's grid is open. They stay when the card's drawn again.
var picked := ""
var is_adding := false

# {thing: ChunkyButton} in + Add's grid.
var _grid := {}
var _body := Chunky.stack([], 6)
# The list it was drawn from, so a change that leaves the list alone only changes the waiting count.
var _drawn: Variant = null


# kept is {picked, is_adding} from the card it takes over from, when the list is drawn again.
func _init(till_id: int, kept := {}) -> void:
	till = till_id
	picked = kept.get("picked", "")
	is_adding = kept.get("is_adding", false)
	super([_body], 8.0)
	line = EDGE
	custom_minimum_size.x = WIDTH
	# The pointer's over it, or over anything in it, and the list behind it still scrolls.
	mouse_filter = Control.MOUSE_FILTER_PASS
	mouse_entered.connect(func(): hovered.emit(till, true))
	mouse_exited.connect(func(): hovered.emit(till, false))
	redraw()


func grid_button(thing: String) -> ChunkyButton:
	return _grid.get(thing)


func grid_items() -> Array:
	return _grid.keys()


# Whether its list has changed since it was drawn.
func is_old() -> bool:
	return Tills.list_of(Session.state, till) != _drawn


func redraw() -> void:
	for part in _body.get_children():
		_body.remove_child(part)
		part.queue_free()
	chips = {}
	offs = {}
	_grid = {}
	var state := Session.state
	var build: Dictionary = state.builds.get(till, {})
	if build.is_empty():
		return
	var list := Tills.list_of(state, till)
	_drawn = list.duplicate(true)
	title = Chunky.label(Tills.name_of(state, till), Brush.WORDS + 1)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	waiting = Chunky.label("", WORDS, Chunky.FAINT)
	waiting.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var top: Array = [title, waiting]
	open_button = null
	order_buttons = []
	pays_later = null
	if not Tills.is_box(build):
		open_button = ChunkyButton.new([{"words": OPEN if list.is_open else CLOSED, "size": WORDS}], _ask.bind("till_open", {"id": till, "is_open": not list.is_open}))
		open_button.pad = StorageApp.Chip.ROOM
		open_button.is_main = list.is_open
		top.append(open_button)
	_body.add_child(Chunky.row(top, 10))
	if not Tills.is_box(build):
		_body.add_child(_orders(list.get("takes_orders", false)))
	show_waiting()
	var listed := listed_of(list)
	if not picked in listed:
		picked = ""
	_body.add_child(_sells(listed))
	if is_adding:
		_body.add_child(_adding(build.what, listed))
	_body.add_child(_keeping())


# Take and serve, or Take orders only, with a line under it saying when the money's taken.
func _orders(takes_orders: bool) -> Control:
	for each in [[TAKE_AND_SERVE, false], [TAKE_ORDERS, true]]:
		var button := ChunkyButton.new([{"words": each[0], "size": WORDS}], _ask.bind("till_orders", {"id": till, "takes_orders": each[1]}))
		button.pad = StorageApp.Chip.ROOM
		button.is_main = takes_orders == each[1]
		order_buttons.append(button)
	pays_later = Chunky.label(PAYS_LATER, WORDS, Chunky.FAINT)
	pays_later.visible = takes_orders
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 4)
	flow.add_theme_constant_override("v_separation", 4)
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for button in order_buttons:
		flow.add_child(button)
	return Chunky.stack([flow, pays_later], 4)


# The chips on a list, in order: Every dish, Everything here, then each thing as it was added.
static func listed_of(list: Dictionary) -> Array:
	var out := []
	if list.every_dish:
		out.append(Tills.EVERY_DISH)
	if list.everything:
		out.append(Tills.EVERYTHING)
	return out + list.items


static func words_for(thing: String) -> String:
	return CHIP_WORDS[thing] if CHIP_WORDS.has(thing) else Things.ITEMS[thing].name


# How many are queueing, changed in place. A box has no queue.
func show_waiting() -> void:
	var build: Dictionary = Session.state.builds.get(till, {})
	var many: int = build.get("waiting", 0)
	waiting.text = WAITING % many
	waiting.color = Brush.LIGHT if many > 0 else Chunky.FAINT
	waiting.visible = not build.is_empty() and not Tills.is_box(build)


# What everyone has for the good that's picked.
func show_keep() -> void:
	if picked in Things.GOODS:
		keep_box.show_many(Session.state.get("keeps", {}).get(picked, 0))


func _sells(listed: Array) -> Control:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 4)
	flow.add_theme_constant_override("v_separation", 4)
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# An empty list says so instead.
	var sells := Chunky.label(SELLS, WORDS, Chunky.FAINT)
	sells.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sells.visible = not listed.is_empty()
	flow.add_child(sells)
	for thing in listed:
		var chip := StorageApp.Chip.new(words_for(thing), _pick.bind(thing))
		chip.state = "on" if thing == picked else "half"
		var off := ChunkyButton.new([{"words": "x", "size": WORDS}], _ask.bind("till_sells", {"id": till, "what": thing, "is_on": false}))
		off.pad = Vector2(3.0, 3.0)
		chips[thing] = chip
		offs[thing] = off
		flow.add_child(Chunky.row([chip, off], 1))
	empty_words = Chunky.label(Tills.SELLS_NOTHING, WORDS, Chunky.FAINT)
	empty_words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	empty_words.visible = listed.is_empty()
	flow.add_child(empty_words)
	add_button = ChunkyButton.new([{"words": ADD, "size": WORDS}], func():
		is_adding = not is_adding
		redraw())
	add_button.pad = StorageApp.Chip.ROOM
	add_button.is_main = is_adding
	flow.add_child(add_button)
	return flow


# Everything this till can sell, the two chips as words and the rest as icons, lit when it's on the list already. Clicking
# one puts it on.
func _adding(what: String, listed: Array) -> Control:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 2)
	flow.add_theme_constant_override("v_separation", 2)
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for thing in CHIP_WORDS.keys() + Things.GOODS + Dishes.ALL:
		if _grid.has(thing) or not Tills.can_list(what, thing):
			continue
		var on_press := _ask.bind("till_sells", {"id": till, "what": thing, "is_on": true})
		var button := ChunkyButton.new([{"words": CHIP_WORDS[thing], "size": WORDS}] if CHIP_WORDS.has(thing) else [{"icon": thing}], on_press)
		button.pad = Vector2(3.0, 3.0)
		button.is_main = thing in listed
		if not CHIP_WORDS.has(thing):
			button.tooltip_text = Things.ITEMS[thing].name
		_grid[thing] = button
		flow.add_child(button)
	return flow


# Keep back, for a good that's picked: how many drivers leave for us, the same in every zone.
func _keeping() -> Control:
	keep_box = KeepBox.new()
	var item := picked
	keep_box.changed.connect(func(many: int): Session.ask("keep", {"item": item, "many": many}))
	var words := Chunky.label(KEEP_BACK, WORDS, Chunky.FAINT)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var parts: Array = [words]
	if item in Things.GOODS:
		var icon := ChunkyLine.new([{"icon": item}])
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		parts.append(icon)
	parts.append(keep_box)
	var out := Chunky.row(parts, 8)
	out.visible = item in Things.GOODS
	show_keep()
	return out


func _pick(thing: String) -> void:
	picked = "" if picked == thing else thing
	redraw()


func _ask(action: String, args: Dictionary) -> void:
	Session.ask(action, args)
	touched.emit(till)
