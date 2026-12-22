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
const WORDS := StorageApp.WORDS
const HAVE := "We have now"
const HERE := "In this shop"
const ALL := "All we know"
const FILTERS := [HAVE, HERE, ALL]
const FILTER_TIPS := {
	HAVE: "What we're carrying, storing or growing, and dishes we've got everything for",
	HERE: "What's in this shop's storage, and dishes its kitchen can make now",
	ALL: "Everything any of us has ever come across"}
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
	for part: Control in [_headed(SHOW, _filters), _headed(OF_KIND, _kinds), _headed(SELL_ALL, _words), scroll, _more]:
		add_child(part)
	redraw()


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
	for part in _grid.get_children() + _kinds.get_children() + _words.get_children():
		part.get_parent().remove_child(part)
		part.queue_free()
	picks = {}
	kind_chips = {}
	word_buttons = {}
	var found := by_filter(state, till)
	var what: String = state.builds[till].what
	var listed := TillCard.listed_of(_list())
	for thing: String in TillCard.CHIP_WORDS:
		var is_any: bool = thing == Tills.EVERYTHING or found[ALL].any(func(item): return Pastries.is_pastry(item) if thing == Tills.EVERY_PASTRY else Dishes.is_dish(item))
		if thing in listed or Tills.can_list(what, thing) and is_any:
			var button := ChunkyButton.new([{"words": TillCard.CHIP_WORDS[thing], "size": WORDS}], _flip.bind(thing))
			button.pad = StorageApp.Chip.ROOM
			word_buttons[thing] = button
			_words.add_child(button)
	var to_show := _to_show(found, listed)
	var kinds: Array = KINDS.filter(func(name): return to_show.any(func(item): return kind_of(item) == name))
	if not kind in kinds:
		kind = EVERY_KIND
	_kinds.get_parent().visible = kinds.size() > 1
	for name: String in [EVERY_KIND] + kinds:
		var chip := StorageApp.Chip.new(name, show_kind.bind(name))
		chip.state = "on" if name == kind else "off"
		kind_chips[name] = chip
		_kinds.add_child(chip)
	for item in to_show:
		if kind == EVERY_KIND or kind_of(item) == kind:
			_add_pick(item)
	scroll.scroll_vertical = 0
	_light(listed)
	_count(found)


# The filter's things, with whatever's on sale, or was a moment ago, wherever it comes.
func _to_show(found: Dictionary, listed: Array) -> Array:
	for thing in listed:
		if not TillCard.CHIP_WORDS.has(thing):
			_was_on[thing] = true
	var out: Array = found[ALL].filter(func(item): return item in found[filter] or _was_on.has(item))
	return out + _was_on.keys().filter(func(item): return not item in found[ALL])


func _add_pick(item: String) -> void:
	var pick := Pick.new(item, _flip.bind(item))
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
	_light(listed)


func _light(listed: Array) -> void:
	for thing: String in word_buttons:
		word_buttons[thing].is_main = thing in listed
		word_buttons[thing].tooltip_text = TillCard.STOP_SELLING % TillCard.words_for(thing) if thing in listed else ""
	var is_box := Tills.is_box(Session.state.builds[till])
	for item: String in picks:
		picks[item].is_main = item in listed
		picks[item].tooltip_text = TillCard.STOP_SELLING % TillCard.words_for(item) if item in listed \
			else (TillCard.MOSTLY if is_box else TillCard.SELLS_FOR) % [Things.ITEMS[item].name, Things.ITEMS[item].get("price", 0)]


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
	_light(TillCard.listed_of(_list()))
	_count(found)


# One thing: its icon and name, and its price at the far end.
class Pick extends ChunkyButton:
	const ROOM := Vector2(6.0, 4.0)
	const GAP := 6.0

	var item: String

	func _init(thing: String, on_press: Callable) -> void:
		item = thing
		super([{"icon": thing}, {"words": Things.ITEMS[thing].name, "size": ShopPicker.WORDS}], on_press)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# The list behind it still scrolls.
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _fit() -> void:
		if is_inside_tree():
			custom_minimum_size = Vector2(0.0, ceilf(Brush.new(self).line_size(parts).y + ROOM.y * 2.0))
			queue_redraw()

	func _draw() -> void:
		var brush := Brush.new(self)
		var fill := PlainLook.HIGHLIGHT if is_main else Brush.DARK
		if is_hovered():
			fill = fill.lightened(0.2) if is_main else ChunkyButton.LIT
		brush.box(Rect2(Vector2.ZERO, size), fill, Brush.LIGHT if is_main else PlainLook.FAINT.darkened(0.35))
		var ink := Brush.DARK if is_main else Brush.LIGHT
		var price := [{"words": TillCard.PRICE % Things.ITEMS[item].get("price", 0), "size": ShopPicker.WORDS}]
		var price_size := brush.line_size(price)
		var icon := [parts[0]]
		var icon_size := brush.line_size(icon)
		var name_room := size.x - ROOM.x * 2.0 - icon_size.x - price_size.x - GAP * 2.0
		var name := [{"words": Brush.trimmed(Things.ITEMS[item].name, name_room, ShopPicker.WORDS), "size": ShopPicker.WORDS}]
		var name_size := brush.line_size(name)
		brush.line(icon, Vector2(ROOM.x, (size.y - icon_size.y) / 2.0).round())
		brush.line(name, Vector2(ROOM.x + icon_size.x + GAP, (size.y - name_size.y) / 2.0).round(), ink)
		brush.line(price, Vector2(size.x - ROOM.x - price_size.x, (size.y - price_size.y) / 2.0).round(), ink if is_main else TillCard.PRICE_COLOR)
