class_name StoragePanel
extends ChunkyPanel

# What's in a crate, a rack, a bay or some shelves. Clicking a stack takes it out, and clicking one in the hotbar puts it
# in, and so does dragging it (see drag_targets). The right button moves one.

signal closed
# Open the phone's Storage app on this one.
signal set_up(id: int)
# Choose something else for this stockpile.
signal change_pile(id: int)

const HINT := "Click or drag to move a stack, or right click for one. " + Clicks.HINT + "."

const SET_UP := "Set up"
const CHANGE := "Change what goes in it"

const PALLET_HINT := "Click or drag a stack to take it, or right click for one. The pallet's gone once it's empty."
const KIT_HINT := "Your tools, and the seeds Dot left you."

# For a stockpile, which has far too many stacks to show.
const WITH_BUILDING := "Benches in the building beside it use it, and so does anything nearby."
const ON_ITS_OWN := "Benches nearby use it. Put one beside a building and the whole building does."

# Which shop it's in.
const IN := "In %s"
const NOT_FOR_SALE := "Not for sale"
const PUT_IN := "Put in %s"
const THROW_OUT := "Throw out the rotten"

var id: int
# What holding F does, for the ring to go beside.
var _hold_button: ChunkyButton
# What it's a stockpile of, or "".
var _heap := ""
var _many := Chunky.label("", Chunky.TITLE)
var _bar := WorkBar.new()
var _slots: SlotRow
var _is_pallet := false
# What it takes, if it can be set up, and what's in it that doesn't belong. {line: all it says, and in how many lines at
# most}, and {line: that and the width it was last fitted to}.
var _takes: PixelLabel = null
var _strays: PixelLabel = null
var _says := {}
var _was := {}
# Mine, so it can be put in from as well as the hotbar.
var pack_row := SlotRow.new(8)
# Which shop it's in, on storage that can hold what drivers buy, with a button to take it out or put it in the one
# beside it. Both null on any other.
var zone_words: PixelLabel = null
var zone_button: ChunkyButton = null
# There for a pallet or the first tools, or null.
var take_everything_button: ChunkyButton = null
# Throws the rotten food out to a bin nearby. Shown only while this holds some.
var throw_button: ChunkyButton = null
# On a stockpile: chooses what goes in it, while it's empty, and otherwise why not is said under it.
var change_button: ChunkyButton = null
var change_why: PixelLabel = null
# What the button asks: [action, args].
var _zone_asks := []


func _init(build_id: int) -> void:
	id = build_id
	var build: Dictionary = Session.state.builds[id]
	# A pallet only gets unpacked.
	_is_pallet = Things.is_loose(build.what)
	if Things.is_stockpile(build.what):
		_heap = Things.piled_in(build.what)
	# Copper shelves have twice as many, so twice as many go across, or the panel would cover the hotbar.
	_slots = SlotRow.new(4 if build.slots.size() <= 8 else 8)
	_slots.place = Ages.place_of(build.what)
	_slots.in_shop = Zones.zone_of(Session.state, id) != 0
	_slots.fit_to(build.slots.size())
	_slots.clicked.connect(func(slot, is_right):
		var stack: Variant = _slots.slots[slot]
		if stack != null:
			Session.ask("fetch", {"id": id, "slot": slot, "many": Clicks.of_stack(stack.count, is_right)}))
	_slots.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var put_matching := ChunkyButton.new([{"words": "Put it all in" if _heap != "" else "Put in what matches"}, Keys.part("use_facing", true)], func(): Session.ask("store_matching", {"id": id}), true)
	put_matching.tooltip_text = "All the %s you're carrying" % Things.ITEMS[_heap].name.to_lower() if _heap != "" else "Everything you're carrying that's already in here"
	var put_all := ChunkyButton.new([{"words": "Put everything in"}], func(): Session.ask("store_all", {"id": id}))
	var stack := Bag.stack_of(_heap)
	var take_one := ChunkyButton.new([{"words": "Take %d" % stack}], _take.bind(stack))
	var take_lots := ChunkyButton.new([{"words": "Take all you can"}], _take.bind(most_in(Things.BAR + Carry.room_in(Session.state.people[Session.me]), _heap)))
	var shown: Control = _slots
	var hint := PALLET_HINT if _is_pallet else HINT
	var buttons := [put_matching, put_all]
	var is_kit := is_for_taking(build) and not _is_pallet
	if _heap != "":
		_bar.custom_minimum_size = Vector2(300.0, 12.0)
		shown = Chunky.stack([Chunky.row([ChunkyLine.new([{"icon": _heap}]), _many]), _bar], 6)
		hint = ON_ITS_OWN if Homestead.buildings_beside(Session.state, Plot.area(build)).is_empty() else WITH_BUILDING
		buttons = [put_matching, take_one, take_lots]
	var close := ChunkyButton.new([{"words": "Close"}, {"key": "Esc"}], func(): closed.emit())
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	var all := ChunkyButton.new([{"words": "Take everything"}, Keys.part("use_facing", true)], take_all, true)
	if is_kit:
		hint = KIT_HINT
		buttons = [all]
	if _is_pallet or is_kit:
		take_everything_button = all
	_hold_button = all if _is_pallet or is_kit else put_matching
	var parts := [Chunky.label(Things.BUILDS[build.what].name, Chunky.TITLE), shown]
	var bottom: Control = close
	throw_button = ChunkyButton.new([{"words": THROW_OUT}], func(): Session.ask("throw_out", {"id": id}))
	if Storing.can_set(build.what) and not is_kit:
		_takes = Chunky.paragraph("", 300.0, Brush.WORDS - 1)
		_strays = Chunky.paragraph("", 300.0, Brush.WORDS - 1, StorageMap.STRAY)
		# They're wider once they're laid out, and more of the list fits.
		for line in [_takes, _strays]:
			line.resized.connect(_fit.bind(line))
		parts += [_takes, _strays]
		# Set up goes beside Close, so the tallest panel still fits above the hotbar in the smallest room.
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bottom = Chunky.row([ChunkyButton.new([{"words": SET_UP}], func(): set_up.emit(id)), throw_button, gap, close])
	else:
		var space := Control.new()
		space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		space.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _heap != "":
			change_button = ChunkyButton.new([{"words": CHANGE}], func(): change_pile.emit(id))
			change_why = Chunky.paragraph("", 300.0, Brush.WORDS - 1, Chunky.FAINT)
			bottom = Chunky.stack([change_why, Chunky.row([change_button, throw_button, space, close])])
		else:
			bottom = Chunky.row([throw_button, space, close])
	parts.append(Chunky.paragraph(hint, 300.0, Brush.WORDS - 1, Chunky.FAINT))
	pack_row.list = "pack"
	pack_row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pack_row.clicked.connect(func(slot, is_right):
		var mine: Variant = pack_row.slots[slot]
		if mine != null and not (is_right and Hands.stays_with_me(mine.item)):
			Session.ask("store", {"id": id, "slot": slot, "many": Clicks.of_stack(mine.count, is_right), "list": "pack"}))
	var pack := Chunky.stack([Chunky.label("Your backpack", Brush.WORDS - 1, Chunky.FAINT), pack_row], 4)
	# Where the private switch was, so the tallest panel still fits above the hotbar.
	var zone_row := []
	if can_sell(build.what) and not is_kit:
		zone_words = Chunky.label("")
		zone_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		zone_words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		zone_button = ChunkyButton.new([], func(): Session.ask(_zone_asks[0], _zone_asks[1]))
		zone_row = [Chunky.row([zone_words, zone_button])]
		zone_row[0].resized.connect(_fit_zone_row)
	super(parts + ([Chunky.row([all])] if _is_pallet else zone_row + [Chunky.row(buttons), pack]) + [bottom])
	var unuseds: Array = [put_matching, put_all] if _is_pallet or is_kit else [all]
	unuseds += [take_one, take_lots, _many, _bar] if _heap == "" else [_slots, put_all]
	for unused: Node in unuseds:
		unused.queue_free()
	refresh()


# Storage that can hold something drivers buy, and so can be in a shop: not a fridge, nor a stockpile of planks or
# bricks, nor goods on the ground.
static func can_sell(what: String) -> bool:
	var kind: Dictionary = Things.BUILDS[what]
	return (kind.has("slots") and not Things.is_loose(what) and not Zones.is_kitchen({"what": what})
		and Storing.items_for(what).any(func(item): return item in Things.GOODS))


# Has a stack dragged out of its slots, or out of my backpack beside them, follow the mouse.
func drag_with(drag: SlotDrag) -> void:
	pack_row.drag_started.connect(func(slot): drag.start("pack", pack_row, slot))
	if _heap == "":
		_slots.drag_started.connect(func(slot): drag.start("store", _slots, slot))


# Where a dragged stack can go while this is open, for SlotDrag: my backpack, or anywhere on the rest of the panel to put it in.
# Nothing goes in a pallet.
func drag_targets() -> Array:
	if _is_pallet:
		return []
	return [{"list": "pack", "row": pack_row}, {"list": "store", "area": self, "lands": _slots if _heap == "" else _bar}]


# How many of item a storage with this many slots holds.
static func most_in(slots: int, item: String) -> int:
	return slots * Bag.stack_of(item)


func _take(many: int) -> void:
	var slots: Array = Session.state.builds[id].slots
	for slot in slots.size():
		if slots[slot] != null:
			Session.ask("fetch", {"id": id, "slot": slot, "many": many})
			return


# Where the ring goes while F's held: at the end of the row with the button that does the same, or just outside the
# panel beside it if the row's too full for it.
func hold_point() -> Vector2:
	var button := _hold_button.get_global_rect()
	var last := button.end.x
	for other: Control in _hold_button.get_parent().get_children():
		if other.visible and not other.is_queued_for_deletion():
			last = maxf(last, other.get_global_rect().end.x)
	var room := HoldRing.RADIUS + HoldRing.DOT
	var at := Vector2(last + room + 6.0, button.get_center().y)
	if at.x + room <= get_global_rect().end.x - 6.0:
		return at
	return Vector2(get_global_rect().end.x + room + 6.0, button.get_center().y)


func take_all() -> void:
	take_everything(id)
	# Nothing more to do in it.
	if not _is_pallet and take_everything_button != null:
		closed.emit()


# A pallet, or the crate by the old shack while there's a tool of the first person's in it: it's all there to be taken out.
static func is_for_taking(build: Dictionary) -> bool:
	return build.what == "pallet" or Shack.has_tools(build)


# What holding F does at it, open or not: a pallet's unpacked, the first tools are taken, and anything else gets what it already has.
static func put_away(build_id: int) -> void:
	if is_for_taking(Session.state.builds[build_id]):
		take_everything(build_id)
	else:
		Session.ask("store_matching", {"id": build_id})


# As much as I've room for.
static func take_everything(build_id: int) -> void:
	var slots: Array = Session.state.builds[build_id].slots
	var me: Dictionary = Session.state.people[Session.me]
	# Not a second of a tool I've already got, unless that's all there is and I'm told so.
	var full := range(slots.size()).filter(func(i): return slots[i] != null and not (Things.is_a_tool(slots[i].item) and Carry.has_tool(me, Things.kind_of(slots[i].item))))
	if full.is_empty():
		full = range(slots.size()).filter(func(i): return slots[i] != null).slice(0, 1)
	var fits := full.filter(func(i): return Carry.room_for(me, slots[i].item, Bag.stamp_of(slots[i])) > 0)
	# If nothing fits, asking for one of them says why.
	for i in full.slice(0, 1) if fits.is_empty() else fits:
		var item: String = slots[i].item
		Session.ask("fetch", {"id": build_id, "slot": i, "many": Bag.stack_of(item)})


# Whether it's a stockpile that's for something else since this opened, so this is out of date.
func is_other_pile() -> bool:
	return _heap != "" and Session.state.builds.has(id) and Things.piled_in(Session.state.builds[id].what) != _heap


# Someone may have just taken it down.
func refresh() -> void:
	if not Session.state.builds.has(id):
		return
	var me: Dictionary = Session.state.people[Session.me]
	pack_row.slots = me.get("pack", [])
	pack_row.sips = me.get("sips", 0)
	pack_row.usable = Carry.room_in(Carry.copy(me))
	var slots: Array = Session.state.builds[id].slots
	if _heap == "":
		_slots.slots = slots
	else:
		var most := most_in(slots.size(), _heap)
		_many.text = "%d of %d" % [Bag.count(slots, _heap), most]
		_bar.share = float(Bag.count(slots, _heap)) / most
	if _takes != null:
		var build: Dictionary = Session.state.builds[id]
		var strays := Storing.strays(build)
		# Two lines of what it takes and one of what doesn't belong, so the tallest panel still fits above the hotbar in the
		# smallest room. Set up shows the rest.
		_says[_takes] = ["Takes: %s" % takes_words(build.get("takes")), 2]
		_says[_strays] = [StorageApp.strays_words(strays), 1]
		_strays.visible = not strays.is_empty()
		_fit(_takes)
		_fit(_strays)
	if change_button != null:
		change_why.text = Homestead.why_not_choose(Session.state.builds[id])
		change_why.visible = change_why.text != ""
		change_button.disabled = change_why.visible
	_show_throw(Session.state.builds[id])
	if zone_words != null:
		_show_zone(Session.state, Session.state.builds[id])


# Only while there's rotten food in it. With no bin close, the button's greyed, and the tip says why.
func _show_throw(build: Dictionary) -> void:
	throw_button.visible = not _is_pallet and Ages.rotten_in(build.slots) + Hot.dried_in(build) > 0
	var why := Homestead.why_no_bin(Session.state, build)
	throw_button.disabled = why != ""
	throw_button.tooltip_text = why if why != "" else "Into the bin nearby"


# In a zone, it can be taken out. In the back store, it can be put in the zone beside it, if there's room.
func _show_zone(state: Dictionary, build: Dictionary) -> void:
	var zones: Dictionary = state.get("zones", {})
	var zone := Zones.zone_of(state, id)
	var beside := Zones.beside(state, build) if zone == 0 else 0
	_zone_asks = []
	zone_words.text = Zones.BACK_STORE
	if zone != 0:
		zone_words.text = IN % zones[zone].name
		_zone_asks = ["not_for_sale", {"id": id}]
		zone_button.parts = [{"words": NOT_FOR_SALE}]
	elif beside != 0:
		var has: Dictionary = zones[beside].cells
		var adding := Plot.cells_of(build).filter(func(cell): return Plot.is_land(cell) and not has.has(cell)).size()
		if Zones.fits(state, beside, adding):
			_zone_asks = ["put_in_zone", {"id": id, "zone": beside}]
			zone_button.parts = [{"words": PUT_IN % zones[beside].name}]
		else:
			zone_words.text = Zones.FULL % zones[beside].name
	zone_button.visible = not _zone_asks.is_empty()
	_fit_zone_row()


# "Back store" goes when there isn't room for it beside Put in, rather than making the panel wider. Anything else it says
# is all there.
func _fit_zone_row() -> void:
	var row: Control = zone_words.get_parent()
	var can_go := zone_button.visible and zone_words.text == Zones.BACK_STORE
	zone_words.can_trim = can_go
	# Rounded up, as a label's never part of a unit wide.
	var wanted := ceilf(Brush.words_size(zone_words.text, -1.0, zone_words.font_size).x) + row.get_theme_constant("separation") + zone_button.get_combined_minimum_size().x
	zone_words.visible = not can_go or wanted <= row.size.x + 0.5
	# The button stays at the right on its own.
	zone_button.size_flags_horizontal = Control.SIZE_FILL if zone_words.visible else Control.SIZE_SHRINK_END | Control.SIZE_EXPAND


# What a setup takes, in words: the tags, then the items. No setup is Anything. An item with a tag's name, such as wood
# after Wood, isn't said twice.
static func takes_words(takes: Variant) -> String:
	if takes == null:
		return StorageApp.ANYTHING
	var names: Array = takes.tags.duplicate()
	var tags: Array = takes.tags.map(func(tag: String) -> String: return tag.to_lower())
	for item: String in takes.items:
		var name: String = Things.ITEMS[item].name
		if not name.to_lower() in tags:
			names.append(name)
	return ", ".join(names) if not names.is_empty() else "Nothing"


func _fit(line: PixelLabel) -> void:
	if not _says.has(line):
		return
	var width := maxf(line.wraps_at, line.size.x)
	var says: Array = _says[line]
	if says + [width] != _was.get(line):
		_was[line] = says + [width]
		line.text = fitted(says[0], width, line.font_size, says[1])


# A list of names in two lines at most, or as many as it's given, ending in dots after the last name that fits. Set up
# shows the rest.
static func fitted(words: String, width: float, font_size := Brush.WORDS - 1, lines := 2) -> String:
	var most := Brush.words_size("\n".join(range(lines).map(func(_i): return "A")), -1.0, font_size).y
	if Brush.words_size(words, width, font_size).y <= most:
		return words
	var names := words.split(", ")
	while names.size() > 1:
		names.resize(names.size() - 1)
		var out := ", ".join(names) + "…"
		if Brush.words_size(out, width, font_size).y <= most:
			return out
	return Brush.trimmed(words, width, font_size)


# One of my own was clicked.
func put_in(slot: int, is_right: bool) -> void:
	var stack: Variant = null if _is_pallet else Session.my_bar()[slot]
	# A right click never puts a tool away: a plain click or a drag does.
	if stack != null and not (is_right and Hands.stays_with_me(stack.item)):
		Session.ask("store", {"id": id, "slot": slot, "many": Clicks.of_stack(stack.count, is_right)})
