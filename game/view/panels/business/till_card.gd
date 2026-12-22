class_name TillCard
extends ChunkyPanel

# One till on Y's Counters tab: its name, how many are waiting, its Open switch (counters and bells only), and what it
# sells, as small tiles that wrap: each thing's icon and what a driver pays for one (or the words, for Every dish and Everything here) and an x that
# takes it off, and on a good's, its Keep back with - and +, so every number shows at once. + Add opens a grid of
# everything it can sell. Every click asks the host to set a value, never to flip one, so two friends clicking the same
# tile agree.

# The pointer's come onto it, or gone: its till is outlined on the land while it's on it.
signal hovered(till: int, is_in: bool)
# I've asked for something to change on this till.
signal touched(till: int)
# Its pencil: I'd like to call it something.
signal rename(till: int)

const WIDTH := 470.0
const WORDS := StorageApp.WORDS
const WAITING := "%d waiting"
const ADD := "+ Add"
const KEEP_BACK := "Keep back"
# In front of its - and +, and what that means, under the tiles.
const KEEP := "Keep"
const KEEP_MEANS := "Keep is how many each shop holds back for you. Drivers only buy what it has over that."
# Over a good's Keep back, which good it's for, and over its number, what it means.
const KEEP_FOR := KEEP_BACK + ": %s"
const LEFT_FOR_US := "Drivers leave this many for us, at every till"
const RENAME := "Rename"
# What a driver pays for one, on its tile and in + Add's grid, and over each.
const PRICE := "$%d"
const PRICE_COLOR := PlainLook.RATINGS.okay
const SELLS_FOR := "%s, $%d each"
const PRICES := "$%d to $%d"
# An honesty box's drivers mostly put in what it says.
const MOSTLY := "%s, $%d each. Not everyone pays in full"
# Over a tile of words, which has no one price: what it covers that's for sale now, up to this many.
const FOR_SALE := "For sale now:\n%s"
const NONE_FOR_SALE := "Nothing here to sell yet"
const NAMES := 8
const RANGE_SECONDS := 0.5
# Over a tile's x, and over what's lit in + Add's grid.
const STOP_SELLING := "Stop selling %s"
# Room inside a tile, round its - and +, between them and the number, and before its x, which is well off and looks
# unlike them so it isn't pressed for +.
const TILE_ROOM := 6.0
const TILE_PAD := Vector2(6.0, 1.0)
const TILE_GAP := 6
const X_PAD := Vector2(4.0, 1.0)
const BEFORE_X := 18
const OPEN := "Open"
const CLOSED := "Closed"
const TAKE_AND_SERVE := "Take and serve"
const TAKE_ORDERS := "Take orders only"
const PAYS_LATER := "Pay when the food arrives."
const CHIP_WORDS := {Tills.EVERY_DISH: "Every dish", Tills.EVERY_PASTRY: "Pastries", Tills.EVERYTHING: "Everything here"}
const EDGE := Color("7d7280")

var till: int
var title: PixelLabel
var rename_button: IconButton
var waiting: PixelLabel
var empty_words: PixelLabel
# null on an honesty box, which is never switched off.
var open_button: ChunkyButton
# [take and serve, take orders only], empty on an honesty box.
var order_buttons: Array = []
# Shown only while Take orders only is on; null on an honesty box.
var pays_later: PixelLabel
# {thing: ChunkyPanel}, a tile for each thing on its list.
var tiles := {}
# {thing: ChunkyButton}, the x on each tile.
var offs := {}
# {good: KeepBox}, on each good's tile.
var keep_boxes := {}
# {Every dish, Pastries or Everything here: PixelLabel}, the least and most of what it sells now goes for.
var ranges := {}
var _until_range := 0.0
var add_button: ChunkyButton
# Whether + Add's grid is open. It stays when the card's drawn again.
var is_adding := false

# {thing: ChunkyButton} in + Add's grid.
var _grid := {}
var _body := Chunky.stack([], 6)
# The list it was drawn from, so a change that leaves the list alone only changes the waiting count.
var _drawn: Variant = null
var _drawn_name := ""


# kept is {is_adding, keep_boxes} from the card it takes over from, when the list is drawn again.
func _init(till_id: int, kept := {}) -> void:
	till = till_id
	is_adding = kept.get("is_adding", false)
	keep_boxes = kept.get("keep_boxes", {})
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


# Whether its list or its name has changed since it was drawn.
func is_old() -> bool:
	return Tills.list_of(Session.state, till) != _drawn or Tills.name_of(Session.state, till) != _drawn_name


func redraw() -> void:
	# Taken off first, so one I'm pressing sends what it has.
	var going := keep_boxes
	for part in _body.get_children():
		_body.remove_child(part)
		part.queue_free()
	tiles = {}
	offs = {}
	keep_boxes = {}
	ranges = {}
	_grid = {}
	var state := Session.state
	var build: Dictionary = state.builds.get(till, {})
	if build.is_empty():
		return
	var list := Tills.list_of(state, till)
	_drawn = list.duplicate(true)
	_drawn_name = Tills.name_of(state, till)
	title = Chunky.label(_drawn_name, Brush.WORDS + 1)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rename_button = IconButton.new("pencil")
	rename_button.tooltip_text = RENAME
	rename_button.pressed.connect(func(): rename.emit(till))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	waiting = Chunky.label("", WORDS, Chunky.FAINT)
	waiting.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var top: Array = [Chunky.row([title, rename_button], 4), gap, waiting]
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
	_body.add_child(_sells(listed))
	if not keep_boxes.is_empty():
		var means := Chunky.label(KEEP_MEANS, WORDS, Chunky.FAINT)
		means.wraps_at = WIDTH - 16.0
		_body.add_child(means)
	if is_adding:
		_body.add_child(_adding(build.what, listed))
	for good in keep_boxes:
		if going.has(good) and is_instance_valid(going[good]):
			keep_boxes[good].take_over(going[good])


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


# The tiles on a list, in order: Every dish, Everything here, then each thing as it was added.
static func listed_of(list: Dictionary) -> Array:
	var out := []
	if list.every_dish:
		out.append(Tills.EVERY_DISH)
	if list.get(Tills.EVERY_PASTRY, false):
		out.append(Tills.EVERY_PASTRY)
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


# What everyone keeps back of each good on its list.
func show_keep() -> void:
	var keeps: Dictionary = Session.state.get("keeps", {})
	for good in keep_boxes:
		keep_boxes[good].show_many(keeps.get(good, 0))


# Stock comes and goes all day, so the tiles of words look again now and then instead of at every change on the land.
func _process(delta: float) -> void:
	_until_range -= delta
	if _until_range <= 0.0 and Session.is_in():
		_until_range = RANGE_SECONDS
		_show_ranges()


func _show_ranges() -> void:
	for thing in ranges:
		var prices: Array = _for_sale(thing).map(func(item): return Things.ITEMS[item].price)
		ranges[thing].visible = not prices.is_empty()
		if not prices.is_empty():
			ranges[thing].text = PRICE % prices[0] if prices.min() == prices.max() else PRICES % [prices.min(), prices.max()]


# What a tile of words covers that this till sells now. Everything here does nothing for a counter with a prep table about.
func _for_sale(thing: String) -> Array:
	var state := Session.state
	if not state.builds.has(till) or thing == Tills.EVERYTHING and not Tills.everything_applies(state, state.builds[till], Zones.zone_of(state, till), Tills.list_of(state, till)):
		return []
	return Tills.sells(state, till).filter(func(item):
		return Things.ITEMS[item].has("price") and (thing == Tills.EVERYTHING and not Dishes.is_dish(item) or thing != Tills.EVERYTHING and (Pastries.is_pastry(item) if thing == Tills.EVERY_PASTRY else Dishes.is_dish(item) and not Pastries.is_pastry(item))))


# Those by name, with each one's price.
func for_sale_words(thing: String) -> String:
	var items := _for_sale(thing)
	if items.is_empty():
		return NONE_FOR_SALE
	var words := items.slice(0, NAMES).map(func(item): return "%s $%d" % [Things.ITEMS[item].name, Things.ITEMS[item].price])
	if items.size() > NAMES:
		words.append("and %d more" % (items.size() - NAMES))
	return FOR_SALE % "\n".join(words)


func _sells(listed: Array) -> Control:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 4)
	flow.add_theme_constant_override("v_separation", 4)
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for thing in listed:
		flow.add_child(_tile(thing))
	show_keep()
	_show_ranges()
	# An empty list says so.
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
# one puts it on, and a lit one comes off.
func _adding(what: String, listed: Array) -> Control:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 2)
	flow.add_theme_constant_override("v_separation", 2)
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for thing in CHIP_WORDS.keys() + Things.GOODS + Dishes.ALL:
		# Hundreds of pastries: Everything here sells them, so they have no chip each.
		if _grid.has(thing) or not Tills.can_list(what, thing) or Pastries.is_pastry(thing):
			continue
		var on_press := _ask.bind("till_sells", {"id": till, "what": thing, "is_on": not thing in listed})
		var button := ChunkyButton.new([{"words": CHIP_WORDS[thing], "size": WORDS}] if CHIP_WORDS.has(thing) else [{"icon": thing}, {"words": PRICE % Things.ITEMS[thing].price, "size": WORDS}], on_press)
		button.pad = Vector2(3.0, 3.0)
		button.is_main = thing in listed
		if button.is_main:
			button.tooltip_text = STOP_SELLING % words_for(thing)
		elif not CHIP_WORDS.has(thing):
			button.tooltip_text = SELLS_FOR % [Things.ITEMS[thing].name, Things.ITEMS[thing].price]
		_grid[thing] = button
		flow.add_child(button)
	return flow


# One thing on its list, in a small box: its icon and price, named on hover as + Add's are (or its words, for the two word
# tiles), then for a good its Keep back (how many drivers leave for us, the same in every zone), then the x.
func _tile(thing: String) -> ChunkyPanel:
	var is_words := CHIP_WORDS.has(thing)
	if is_words:
		ranges[thing] = Chunky.label("", WORDS, PRICE_COLOR)
	var parts: Array = [Chunky.label(CHIP_WORDS[thing], WORDS), ranges[thing]] if is_words \
		else [ChunkyLine.new([{"icon": thing}]), Chunky.label(PRICE % Things.ITEMS[thing].price, WORDS, PRICE_COLOR)]
	if Things.IS_GOOD.has(thing):
		var box := KeepBox.new()
		box.tighten(TILE_PAD, TILE_GAP)
		box.say(KEEP_FOR % words_for(thing), LEFT_FOR_US)
		box.changed.connect(func(many: int): Session.ask("keep", {"item": thing, "many": many}))
		keep_boxes[thing] = box
		var keep := Chunky.label(KEEP, WORDS)
		keep.tooltip_text = box_words(thing)
		keep.mouse_filter = Control.MOUSE_FILTER_PASS
		parts.append(Chunky.row([keep, box], TILE_GAP))
	var off := Off.new([{"words": "x", "size": WORDS}], _ask.bind("till_sells", {"id": till, "what": thing, "is_on": false}))
	off.pad = X_PAD
	off.tooltip_text = STOP_SELLING % words_for(thing)
	off.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	offs[thing] = off
	for part: Control in parts:
		part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var inside := [Chunky.row([Chunky.row(parts, 4), off], BEFORE_X)]
	var tile := WordTile.new(inside, TILE_ROOM) if is_words else ChunkyPanel.new(inside, TILE_ROOM)
	tile.line = EDGE
	# The list behind it still scrolls.
	tile.mouse_filter = Control.MOUSE_FILTER_PASS
	if is_words:
		tile.says = for_sale_words.bind(thing)
	else:
		tile.tooltip_text = (MOSTLY if Tills.is_box(Session.state.builds[till]) else SELLS_FOR) % [words_for(thing), Things.ITEMS[thing].price]
	tiles[thing] = tile
	return tile


# What a good's Keep is for, over the word as over its number.
static func box_words(thing: String) -> String:
	return KEEP_FOR % words_for(thing) + ". " + LEFT_FOR_US


func _ask(action: String, args: Dictionary) -> void:
	Session.ask(action, args)
	touched.emit(till)


# A tile of words, which says what's for sale as it's pointed at.
class WordTile extends ChunkyPanel:
	var says: Callable

	func _get_tooltip(_at: Vector2) -> String:
		return says.call()


# A tile's x: faint words with no box, which shows under the mouse as IconButton's does, so it never looks like - or +.
class Off extends ChunkyButton:
	func _draw() -> void:
		var brush := Brush.new(self)
		var is_lit := is_hovered() and not disabled
		if is_lit:
			brush.box(Rect2(Vector2.ZERO, size), ChunkyButton.LIT)
		brush.line(parts, ((size - brush.line_size(parts)) / 2.0).round(), Brush.LIGHT if is_lit else Chunky.FAINT)
