class_name ShopPicker
extends VBoxContainer

# What one till sells, picked from everything the group's come across (Discovered): each thing's icon, name and price, lit
# when it's on. Filters keep it short however much there is: what we have now to begin with, what's in this shop, or all of
# it, and then by kind. What's on sale always shows, so it can be taken off. Every click asks the host to set a value, never
# to flip one, so two friends clicking the same thing agree.

# I've asked for something to change.
signal touched

const WIDTH := 720.0
const COLUMNS := 3
# Pastries have the longest names.
const PASTRY_COLUMNS := 2
# The tallest the list gets, and the fewest rows it has room for.
const TALL := 330.0
const LEAST_ROWS := 3
const WORDS := StorageApp.WORDS
const HAVE := "We have now"
const HERE := "In this shop"
const ALL := "All we know"
const FILTERS := [HAVE, HERE, ALL]
const FILTER_TIPS := {
	HAVE: "What we're carrying, storing or growing, and dishes we've got everything for",
	HERE: "What's in this shop's storage, and dishes its kitchen can make now",
	ALL: "Everything any of us has ever come across"}
# Over the tiles of words when they're off.
const WORD_TIPS := {
	Tills.EVERY_DISH: "Sell every dish this shop's kitchen can make",
	Tills.EVERY_PASTRY: "Sell every pastry on this shop's shelves",
	Tills.EVERYTHING: "Sell everything in this shop's storage"}
const NOT_WITH_PREP := "Does nothing while this shop has a prep table"
# Over something that's sold as part of one of those.
const COVERED := "Sells with %s whenever this shop has some. Click to choose one by one instead"
const COUNTED := "%s  %d"
# In front of the filters, the kinds and the tiles of words.
const SHOW := "Show"
const OF_KIND := "Kind"
const SELL_ALL := "Sell all"
const HEAD_WIDE := 62.0
const EVERY_KIND := "Every kind"
const KINDS := ["Dishes", "Pastries", "Produce", "Pantry", "Materials"]
const NOTHING_HERE := "Nothing like that yet."
# Under the grid: how many more there are to see.
const MORE := "%d more in " + ALL + "."
const NOT_FOUND := "Find or grow something new and it turns up here."
# How often it looks for something new to show.
const LOOK_SECONDS := 1.0

var till: int
var filter := HAVE
var kind := EVERY_KIND
# {filter: its Chip}
var filter_chips := {}
# {kind: its Chip}, only those there's something of.
var kind_chips := {}
# {Every dish, Pastries or Everything here: ChunkyButton}
var word_buttons := {}
# {item: Pick}
var picks := {}
var scroll: ChunkyScroll

var _filters := _flow()
var _kinds := _flow()
var _words := _flow()
var _grid := GridContainer.new()
var _more := Chunky.label("", WORDS, Chunky.FAINT)
# What's been on sale while it's open, which stays in sight once it's off, so a click can be taken back.
var _was_on := {}
# How many rows there's room for: enough for all we knew when it opened. It stays that tall whatever's showing, so nothing
# moves under the pointer.
var _rows := LEAST_ROWS
var _until_look := LOOK_SECONDS


func _init(till_id: int) -> void:
	till = till_id
	custom_minimum_size.x = WIDTH
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 6)
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 3)
	_grid.add_theme_constant_override("v_separation", 3)
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for name: String in FILTERS:
		var chip := StorageApp.Chip.new(name, show_filter.bind(name))
		chip.tooltip_text = FILTER_TIPS[name]
		filter_chips[name] = chip
		_filters.add_child(chip)
	scroll = ChunkyScroll.new(_grid)
	scroll.fills = true
	for part: Control in [_headed(SHOW, _filters), _headed(OF_KIND, _kinds), _headed(SELL_ALL, _words), scroll, _more]:
		add_child(part)
	if Session.state.builds.has(till):
		_rows = maxi(ceili(float(known(Session.state, Session.state.builds[till].what).size()) / COLUMNS), LEAST_ROWS)
	redraw()


# How tall the list wants to be.
func tall() -> float:
	var row: float = picks.values()[0].custom_minimum_size.y if not picks.is_empty() else 0.0
	return minf(_rows * ((row if row > 0.0 else 46.0) + 3.0), TALL)


func show_filter(name: String) -> void:
	filter = name
	kind = EVERY_KIND
	redraw()


func show_kind(name: String) -> void:
	kind = name
	redraw()


static func _headed(words: String, flow: HFlowContainer) -> HBoxContainer:
	var head := Chunky.label(words, WORDS, Chunky.FAINT)
	head.at_least = HEAD_WIDE
	head.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return Chunky.row([head, flow], 6)


static func _flow() -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 4)
	flow.add_theme_constant_override("v_separation", 4)
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return flow


# Which of KINDS something is.
static func kind_of(item: String) -> String:
	if Pastries.is_pastry(item):
		return "Pastries"
	if Dishes.is_dish(item):
		return "Dishes"
	var tags := Storing.tags_of(item)
	return "Produce" if "Produce" in tags else "Pantry" if "Food" in tags else "Materials"


# Everything this till could sell that we've come across, dishes first. Land with no record knows every pastry, which is too
# many to be any use.
static func known(state: Dictionary, what: String) -> Array:
	var out := []
	for item: String in Dishes.ALL + Things.GOODS:
		if Discovered.knows(state, item) and Tills.can_list(what, item) and not item in out and (Discovered.is_on(state) or not Pastries.is_pastry(item)):
			out.append(item)
	return out


# What each filter lets through of what we know, in the same order: {filter: [item]}.
static func by_filter(state: Dictionary, id: int) -> Dictionary:
	var all := known(state, state.builds[id].what)
	var zone := Zones.zone_of(state, id)
	var have := Discovered.have_now(state)
	var here := Tills.stock(state, zone)
	for dish in Tills.dishes_kept(state, zone):
		if have.has(dish):
			here[dish] = 1
	return {HAVE: all.filter(func(item): return have.has(item)), HERE: all.filter(func(item): return here.has(item)), ALL: all}


func _list() -> Dictionary:
	return Tills.list_of(Session.state, till)


# Laid out again from the top, for another filter or kind.
func redraw() -> void:
	var state := Session.state
	if not state.builds.has(till):
		return
	_empty(_grid)
	picks = {}
	var found := by_filter(state, till)
	var listed := TillCard.listed_of(_list())
	var to_show := _to_show(found, listed)
	_show_words(found, listed)
	_show_kinds(to_show)
	_grid.columns = PASTRY_COLUMNS if kind == "Pastries" else COLUMNS
	for item in to_show:
		if kind == EVERY_KIND or kind_of(item) == kind:
			_add_pick(item)
	_pad()
	scroll.scroll_vertical = 0
	_light(listed)
	_count(found)


static func _empty(box: Container) -> void:
	for part in box.get_children():
		box.remove_child(part)
		part.queue_free()


# Every dish, Every pastry and Everything here, those that would do something here or are on already.
func _show_words(found: Dictionary, listed: Array) -> void:
	var state := Session.state
	var build: Dictionary = state.builds[till]
	var names := []
	for thing: String in TillCard.CHIP_WORDS:
		var is_any: bool = _everything_works() if thing == Tills.EVERYTHING \
			else found[ALL].any(func(item): return Pastries.is_pastry(item) if thing == Tills.EVERY_PASTRY else Dishes.is_dish(item))
		if thing in listed or Tills.can_list(build.what, thing) and is_any:
			names.append(thing)
	if names == word_buttons.keys() and not names.is_empty():
		return
	_words.get_parent().visible = not names.is_empty()
	_empty(_words)
	word_buttons = {}
	for thing: String in names:
		var button := ChunkyButton.new([{"words": TillCard.CHIP_WORDS[thing], "size": WORDS}], _flip.bind(thing))
		button.pad = StorageApp.Chip.ROOM
		word_buttons[thing] = button
		_words.add_child(button)


# Everything here counts for a box always, and for anything else only with no prep table about.
func _everything_works() -> bool:
	var state := Session.state
	return Tills.everything_applies(state, state.builds[till], Zones.zone_of(state, till), {"everything": true})


func _show_kinds(to_show: Array) -> void:
	var kinds: Array = KINDS.filter(func(name): return to_show.any(func(item): return kind_of(item) == name))
	if not kind in kinds:
		kind = EVERY_KIND
	var names: Array = [EVERY_KIND] + kinds
	if names != kind_chips.keys():
		_empty(_kinds)
		kind_chips = {}
		for name: String in names:
			kind_chips[name] = StorageApp.Chip.new(name, show_kind.bind(name))
			_kinds.add_child(kind_chips[name])
	for name: String in kind_chips:
		kind_chips[name].state = "on" if name == kind else "off"


# The filter's things, with whatever's on sale, or was a moment ago, wherever it comes.
func _to_show(found: Dictionary, listed: Array) -> Array:
	for thing in listed:
		if not TillCard.CHIP_WORDS.has(thing):
			_was_on[thing] = true
	var out: Array = found[ALL].filter(func(item): return item in found[filter] or _was_on.has(item))
	return out + _was_on.keys().filter(func(item): return not item in found[ALL])


func _add_pick(item: String) -> void:
	var pick := Pick.new(item, _flip.bind(item))
	pick.shows_in = scroll
	picks[item] = pick
	_grid.add_child(pick)


# A till's list has changed, by me or a friend.
func refresh() -> void:
	if not Session.state.builds.has(till):
		return
	var listed := TillCard.listed_of(_list())
	for thing in listed:
		if TillCard.CHIP_WORDS.has(thing):
			if not word_buttons.has(thing):
				redraw()
				return
		elif not _was_on.has(thing):
			_was_on[thing] = true
			if not picks.has(thing) and (kind == EVERY_KIND or kind_of(thing) == kind):
				_add_pick(thing)
				_pad()
	_light(listed)


func _light(listed: Array) -> void:
	for thing: String in word_buttons:
		word_buttons[thing].is_main = thing in listed
		word_buttons[thing].tooltip_text = NOT_WITH_PREP if thing == Tills.EVERYTHING and not _everything_works() \
			else TillCard.STOP_SELLING % TillCard.words_for(thing) if thing in listed else WORD_TIPS[thing]
	var is_box := Tills.is_box(Session.state.builds[till])
	for item: String in picks:
		var cover := _cover_of(item, listed)
		picks[item].is_main = item in listed
		picks[item].is_covered = cover != "" and not item in listed
		picks[item].tooltip_text = TillCard.STOP_SELLING % TillCard.words_for(item) if item in listed \
			else COVERED % TillCard.CHIP_WORDS[cover] if cover != "" \
			else (TillCard.MOSTLY if is_box else TillCard.SELLS_FOR) % [Things.ITEMS[item].name, Things.ITEMS[item].get("price", 0)]


# Keeps every column there with only a thing or two showing, so the first ones don't shrink as more turn up.
func _pad() -> void:
	for part in _grid.get_children():
		if not part is Pick:
			_grid.remove_child(part)
			part.queue_free()
	for i in _grid.columns - picks.size():
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_grid.add_child(gap)


# Which tile of words that's on sells this too, or "".
func _cover_of(item: String, listed: Array) -> String:
	if Dishes.is_dish(item):
		return Tills.EVERY_DISH if Tills.EVERY_DISH in listed and item in Tills.dishes_kept(Session.state, Zones.zone_of(Session.state, till)) else ""
	if Tills.EVERYTHING in listed and _everything_works():
		return Tills.EVERYTHING
	return Tills.EVERY_PASTRY if Tills.EVERY_PASTRY in listed and Pastries.is_pastry(item) else ""


# How many are in each filter, and what's out of sight.
func _count(found: Dictionary) -> void:
	for name: String in FILTERS:
		filter_chips[name].parts = [{"words": COUNTED % [name, found[name].size()], "size": WORDS}]
		filter_chips[name].state = "on" if name == filter else "off"
	var hidden: int = found[ALL].filter(func(item): return not picks.has(item)).size() if kind == EVERY_KIND else 0
	_more.text = MORE % hidden if hidden > 0 else NOT_FOUND if not picks.is_empty() else NOTHING_HERE


func _flip(thing: String) -> void:
	Session.ask("till_sells", {"id": till, "what": thing, "is_on": not thing in TillCard.listed_of(_list())})
	touched.emit()


# Things come and go all day. What's new goes on the end, and nothing's taken away from under the pointer.
func _process(delta: float) -> void:
	_until_look -= delta
	if _until_look > 0.0 or not Session.is_in() or not Session.state.builds.has(till):
		return
	_until_look = LOOK_SECONDS
	var found := by_filter(Session.state, till)
	for item in found[filter]:
		if not picks.has(item) and (kind == EVERY_KIND or kind_of(item) == kind):
			_add_pick(item)
	_pad()
	var listed := TillCard.listed_of(_list())
	_show_words(found, listed)
	_show_kinds(_to_show(found, listed) + picks.keys())
	_light(listed)
	_count(found)


# One thing: its icon and name, and its price at the far end.
class Pick extends ChunkyButton:
	const ROOM := Vector2(6.0, 4.0)
	const GAP := 6.0
	const LINE_GAP := 2.0

	var item: String
	# A name that's too long goes on two lines, in place of being cut short.
	var wraps := false
	# Only what's in sight of this is drawn: there can be hundreds, and each is drawn again every time the list moves.
	var shows_in: Control
	# On sale as part of Every dish, Every pastry or Everything here.
	var is_covered := false:
		set(value):
			if is_covered != value:
				is_covered = value
				queue_redraw()

	func _init(thing: String, on_press: Callable) -> void:
		item = thing
		super([{"icon": thing}, {"words": Things.ITEMS[thing].name, "size": ShopPicker.WORDS}], on_press)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# The list behind it still scrolls.
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _fit() -> void:
		if is_inside_tree():
			var brush := Brush.new(self)
			var high := brush.line_size(parts).y
			if wraps and size.x > 0.0:
				high = maxf(high, _names_high(brush, _names(_name_room(brush))))
			custom_minimum_size = Vector2(0.0, ceilf(high + ROOM.y * 2.0))
			queue_redraw()

	# How wide it is says how many lines its name needs.
	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED and wraps:
			_fit()

	func _price() -> Array:
		return [{"words": TillCard.PRICE % Things.ITEMS[item].get("price", 0), "size": ShopPicker.WORDS}]

	func _name_room(brush: Brush) -> float:
		return size.x - ROOM.x * 2.0 - brush.line_size([parts[0]]).x - brush.line_size(_price()).x - GAP * 2.0

	# Its name as it's written in this much room, a line each.
	func _names(room: float) -> Array:
		var name: String = Things.ITEMS[item].name
		var lines := [name]
		if wraps and Brush.words_size(name, -1.0, ShopPicker.WORDS).x > room:
			var words := name.split(" ")
			var many := words.size()
			while many > 1 and Brush.words_size(" ".join(words.slice(0, many)), -1.0, ShopPicker.WORDS).x > room:
				many -= 1
			lines = [" ".join(words.slice(0, many)), " ".join(words.slice(many))]
		return lines.map(func(line): return [{"words": Brush.trimmed(line, room, ShopPicker.WORDS), "size": ShopPicker.WORDS}])

	func _names_high(brush: Brush, names: Array) -> float:
		return names.reduce(func(sum, line): return sum + brush.line_size(line).y, LINE_GAP * (names.size() - 1))

	func _draw() -> void:
		if shows_in != null and not shows_in.get_global_rect().intersects(get_global_rect()):
			return
		var brush := Brush.new(self)
		var fill := PlainLook.HIGHLIGHT if is_main else Brush.DARK
		if is_hovered():
			fill = fill.lightened(0.2) if is_main else ChunkyButton.LIT
		brush.box(Rect2(Vector2.ZERO, size), fill, Brush.LIGHT if is_main else PlainLook.HIGHLIGHT if is_covered else PlainLook.FAINT.darkened(0.35))
		var ink := Brush.DARK if is_main else Brush.LIGHT
		var price := _price()
		var price_size := brush.line_size(price)
		var icon := [parts[0]]
		var icon_size := brush.line_size(icon)
		var names := _names(_name_room(brush))
		var name_at := (size.y - _names_high(brush, names)) / 2.0
		brush.line(icon, Vector2(ROOM.x, (size.y - icon_size.y) / 2.0).round())
		for name: Array in names:
			brush.line(name, Vector2(ROOM.x + icon_size.x + GAP, name_at).round(), ink)
			name_at += brush.line_size(name).y + LINE_GAP
		brush.line(price, Vector2(size.x - ROOM.x - price_size.x, (size.y - price_size.y) / 2.0).round(), ink if is_main else TillCard.PRICE_COLOR)
