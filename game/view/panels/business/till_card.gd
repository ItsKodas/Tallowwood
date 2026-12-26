class_name TillCard
extends ChunkyPanel

# One till on Y's Counters tab: its name, how many are waiting, its Open switch (counters and bells only), and what it
# sells, as small tiles that wrap: each thing's icon and what a driver pays for one (or the words, for Every dish and Everything here) and an x that
# takes it off, and on a good's, its Keep back, as "Keep 50" and a button in two halves, - and +, so every number shows at once. Edit, on a line of its own over
# them, opens everything it could sell in a window of its own (SellPanel). Every click asks the host to set a value, never to flip one, so two friends clicking the same
# tile agree. Last is a row for each menu board that's for this till (Promotion), with the meal it shows.

# The pointer's come onto it, or gone: its till is outlined on the land while it's on it.
signal hovered(till: int, is_in: bool)
# I've asked for something to change on this till.
signal touched(till: int)
# Its pencil: I'd like to call it something.
signal rename(till: int)
# Its Edit: I'd like to change what it sells.
signal edit(till: int)

# Fits two goods side by side, each with its Keep, in all but the smallest windows.
const WIDTH := 520.0
const WORDS := StorageApp.WORDS
const WAITING := "%d waiting"
const EDIT := "Edit"
const SELLS := "Sells"
const KEEP_BACK := "Keep back"
# In front of its number, and what that means, under the tiles.
const KEEP := "Keep"
const KEEP_MEANS := "Keep is how many each shop holds back for you. Drivers only buy what it has over that."
# Over a good's Keep back, which good it's for, and over its number, what it means.
const KEEP_FOR := KEEP_BACK + ": %s"
const LEFT_FOR_US := "Drivers leave this many for us, at every till"
const RENAME := "Rename"
# What a driver pays for one, on its tile and in Edit's window, and over each.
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
# Over a tile's x, and over what's lit in Edit's window.
const STOP_SELLING := "Stop selling %s"
# Room inside a tile, round its - and +, between the number and them, and before its x, which is well off and looks
# unlike them so it isn't pressed for +.
const TILE_ROOM := 6.0
const TILE_PAD := Vector2(6.0, 1.0)
const TILE_GAP := 6
# Between a good's price and its Keep.
const AFTER_PRICE := 14
const X_PAD := Vector2(4.0, 1.0)
const BEFORE_X := 18
const OPEN := "Open"
const CLOSED := "Closed"
const TAKE_AND_SERVE := "Take and serve"
const TAKE_ORDERS := "Take orders only"
const PAYS_LATER := "Pay when the food arrives."
const CHIP_WORDS := {Tills.EVERY_DISH: "Every dish", Tills.EVERY_PASTRY: "Every pastry", Tills.EVERYTHING: "Everything here"}
const SIGNED := "With %s's name on it"
const BOARD := "Menu board"
const BOARD_N := "Menu board %d"
const NO_MEAL := "None"
const BLANK := "Shows nothing: pick a meal sold here"
# In place of that, once it's clicked and this till sells no meals.
const NO_MEALS_HERE := "No meals are sold here yet."
# Letters in a name, over which a menu board's button says it as the road sign does, with all of it on a line under.
const LONG_NAME := 30
const EDGE := Color("7d7280")

var till: int
var title: PixelLabel
var rename_button: IconButton
var waiting: PixelLabel
# "Sells", or that it sells nothing.
var sells_words: PixelLabel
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
var edit_button: ChunkyButton
# {menu board: ChunkyButton}, what each shows. Its grid of meals opens under it.
var board_buttons := {}
# {menu board: PickGrid} and {menu board: ChunkyButton}, the grids that are open, and the None over each with a meal to take off.
var board_grids := {}
var none_buttons := {}
# {menu board: true}, whose grids are open, kept when it's drawn again.
var open_boards := {}

var _body := Chunky.stack([], 6)
# The list it was drawn from, so a change that leaves the list alone only changes the waiting count.
var _drawn: Variant = null
var _drawn_name := ""
var _drawn_boards := []


# kept is {keep_boxes, open_boards} from the card it takes over from, when the list is drawn again.
func _init(till_id: int, kept := {}) -> void:
	till = till_id
	keep_boxes = kept.get("keep_boxes", {})
	open_boards = kept.get("open_boards", {})
	super([_body], 8.0)
	line = EDGE
	custom_minimum_size.x = WIDTH
	# The pointer's over it, or over anything in it, and the list behind it still scrolls.
	mouse_filter = Control.MOUSE_FILTER_PASS
	mouse_entered.connect(func(): hovered.emit(till, true))
	mouse_exited.connect(func(): hovered.emit(till, false))
	redraw()


# Whether its list, its name, its menu boards or what they show has changed since it was drawn.
func is_old() -> bool:
	return Tills.list_of(Session.state, till) != _drawn or Tills.name_of(Session.state, till) != _drawn_name or _boards_now() != _drawn_boards


# Whether it was drawn with this menu board on it.
func has_board(id: int) -> bool:
	return board_buttons.has(id)


# Each menu board that's for this till, the meal it shows, "" for blank, and whose name's on it, as [[id, meal, by]].
func _boards_now() -> Array:
	return Promotion.boards_of(Session.state, till).map(func(id): return [id, Promotion.board_meal(Session.state, id), Promotion.board_by(Session.state, id)])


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
	board_buttons = {}
	board_grids = {}
	none_buttons = {}
	var state := Session.state
	var build: Dictionary = state.builds.get(till, {})
	if build.is_empty():
		return
	var list := Tills.list_of(state, till)
	_drawn = list.duplicate(true)
	_drawn_name = Tills.name_of(state, till)
	_drawn_boards = _boards_now()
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
	_body.add_child(_sells_line(listed.is_empty()))
	if not listed.is_empty():
		_body.add_child(_sells(listed))
	if not keep_boxes.is_empty():
		_body.add_child(Chunky.paragraph(KEEP_MEANS, WIDTH - 16.0, WORDS, Chunky.FAINT))
	for i in _drawn_boards.size():
		_body.add_child(_board(_drawn_boards[i][0], _drawn_boards[i][1], BOARD if _drawn_boards.size() == 1 else BOARD_N % (i + 1)))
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
		return Things.ITEMS[item].has("price") and (thing == Tills.EVERYTHING and not Dishes.is_dish(item) or thing != Tills.EVERYTHING and (Pastries.is_a_bake(item) if thing == Tills.EVERY_PASTRY else Dishes.is_dish(item) and not Pastries.is_pastry(item))))


# Those by name, with each one's price.
func for_sale_words(thing: String) -> String:
	var items := _for_sale(thing)
	if items.is_empty():
		return NONE_FOR_SALE
	var words := items.slice(0, NAMES).map(func(item): return "%s $%d" % [Things.ITEMS[item].name, Things.ITEMS[item].price])
	if items.size() > NAMES:
		words.append("and %d more" % (items.size() - NAMES))
	return FOR_SALE % "\n".join(words)


# Over the tiles, apart from them: what they are, or that it sells nothing, and Edit always in the same place on the right.
func _sells_line(is_empty: bool) -> Control:
	sells_words = Chunky.label(Tills.SELLS_NOTHING if is_empty else SELLS, WORDS, Chunky.FAINT)
	sells_words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edit_button = ChunkyButton.new([{"icon": "pencil"}, {"words": EDIT, "size": WORDS}], func(): edit.emit(till))
	edit_button.pad = StorageApp.Chip.ROOM
	edit_button.tooltip_text = "Change what it sells"
	# With nothing on sale it's the next thing to do.
	edit_button.is_main = is_empty
	return Chunky.row([sells_words, gap, edit_button], 10)


func _sells(listed: Array) -> Control:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 4)
	flow.add_theme_constant_override("v_separation", 4)
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for thing in listed:
		flow.add_child(_tile(thing))
	show_keep()
	_show_ranges()
	return flow


# One thing on its list, in a small box: its icon and price, named on hover (or its words, for the two word
# tiles), then for a good its Keep back (how many drivers leave for us, the same in every zone), then the x.
func _tile(thing: String) -> ChunkyPanel:
	var is_words := CHIP_WORDS.has(thing)
	if is_words:
		ranges[thing] = Chunky.label("", WORDS, PRICE_COLOR)
	var parts: Array = [Chunky.label(CHIP_WORDS[thing], WORDS), ranges[thing]] if is_words \
		else [ChunkyLine.new([{"icon": thing}]), Chunky.label(PRICE % Things.ITEMS[thing].price, WORDS, PRICE_COLOR)]
	if Things.IS_GOOD.has(thing):
		var box := KeepBox.new()
		box.join(TILE_PAD, TILE_GAP, WORDS)
		box.say(KEEP_FOR % words_for(thing), LEFT_FOR_US)
		box.changed.connect(func(many: int): Session.ask("keep", {"item": thing, "many": many}))
		keep_boxes[thing] = box
		var keep := Chunky.label(KEEP, WORDS)
		keep.tooltip_text = box_words(thing)
		keep.mouse_filter = Control.MOUSE_FILTER_PASS
		for part: Control in parts:
			part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		parts = [Chunky.row([Chunky.row(parts, 4), Chunky.row([keep, box], TILE_GAP)], AFTER_PRICE)]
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


# A menu board: what it shows, on a button that opens the meals this till sells, and None, to pick from.
func _board(id: int, meal: String, called: String) -> Control:
	var words := Chunky.label(called, WORDS)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var name: String = Things.ITEMS[meal].name if meal != "" else NO_MEAL
	var is_long := name.length() > LONG_NAME
	var parts := [{"words": name if not is_long else Promotion.short_name(meal), "size": WORDS}]
	if meal != "":
		parts.push_front({"icon": meal})
	var button := ChunkyButton.new(parts, _open_board.bind(id))
	button.pad = StorageApp.Chip.ROOM
	board_buttons[id] = button
	var out := Chunky.stack([Chunky.row([words, button], 10)], 4)
	var is_open := open_boards.has(id)
	var meals := Promotion.meals_at(Session.state, till) if is_open else []
	var says: PixelLabel = null
	if meal == "":
		says = Chunky.label(NO_MEALS_HERE if is_open and meals.is_empty() else BLANK, WORDS, Chunky.FAINT)
		out.add_child(says)
	elif is_long:
		out.add_child(Chunky.paragraph(name, WIDTH - 16.0, WORDS, Chunky.FAINT))
	var by := Promotion.board_by(Session.state, id)
	if meal != "" and by != "":
		out.add_child(Chunky.label(SIGNED % by, WORDS, Chunky.FAINT))
	if is_open:
		# One that's blank says None already, and has nothing to take off.
		if meal != "":
			var none := ChunkyButton.new([{"words": NO_MEAL, "size": WORDS}], _pick_meal.bind(id, ""))
			none.pad = StorageApp.Chip.ROOM
			none.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			none_buttons[id] = none
			out.add_child(none)
		var grid := PickGrid.new(meals, [meal], func(item: String): _pick_meal(id, item))
		grid.looks = func() -> Array: return Promotion.meals_at(Session.state, till) if Session.state.builds.has(till) else []
		if says != null:
			# The first meal may turn up while it's open, with nothing else on the card changed.
			grid.child_entered_tree.connect(func(part: Node) -> void: if part is ShopPicker.Pick: says.text = BLANK)
		board_grids[id] = grid
		out.add_child(grid)
	return out


func _open_board(id: int) -> void:
	if open_boards.has(id):
		open_boards.erase(id)
	else:
		open_boards[id] = true
	redraw()
	if board_grids.has(id):
		board_grids[id].scroll_to()


# Not through _ask: what a board shows is no news about what the till sells.
func _pick_meal(id: int, meal: String) -> void:
	open_boards.erase(id)
	Session.ask("board_meal", {"id": id, "meal": meal})
	redraw()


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
