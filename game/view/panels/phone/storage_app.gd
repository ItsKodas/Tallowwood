class_name StorageApp
extends VBoxContainer

# Where everything's kept: the plot from above, and what each storage takes. The phone turns sideways for it. Storage
# picked on the map shows in the panel beside it: what's in it, and chips for what it takes, for one or many at once. The
# Zones tab has the shops' zones beside the same map instead.

# The tabs, as the map's modes.
const STORAGE_TAB := StorageMap.STORAGE
const ZONES_TAB := StorageMap.ZONES
const ANYTHING := "Anything"
const ADD_ITEM := "+ Item"
const ONLY_THIS := "Only this"
const COPY := "Copy"
const PASTE := "Paste"
const PICKED := "%d picked"
# One picked, and the shop it's in.
const NAMED := "%s (%s)"
const CANT_TAKE := "%d can't take %s"
const STRAYS := "Doesn't belong: %s"
const GOES_OFF_ONE := "1 goes off before tomorrow."
const GOES_OFF := "%d go off before tomorrow."
const ROTTEN_BIN := "%d rotten. Throw it in a bin."
const ROTTEN_NO_BIN := "%d rotten. Build a bin to throw it out."
const TAKES := "Takes:"
const HOW := "Click storage on the map, or drag a box round some."
const EMPTY := "Empty"
# The side panel, and the room round what's in it.
const WIDE := 300.0
const PAD := 8.0
# What's in the panel is this wide, leaving room for the scroll bar.
const INNER := WIDE - PAD * 2.0 - ChunkyScroll.ROOM - ChunkyScroll.BAR
const WORDS := Brush.WORDS - 1
# The gap under the tabs, which the tab row keeps itself.
const GAP := 10.0

# What Copy took, while the game's open, and only mine. Null is Anything, once something's been copied.
static var copied: Variant = null
static var has_copied := false

# The tab that's open, and {tab: its button}.
var tab := STORAGE_TAB
var tab_buttons := {}
# The storage picked, by id.
var picked_ids: Array = []
# The rest of the screen, under the tabs: the map, and the side panel for the tab that's open.
var body := HBoxContainer.new()
var map := StorageMap.new()
var panel: ChunkyPanel
var zones: ZonesSide
var title := Chunky.label("", Brush.WORDS)
# What the shop picked is short of, beside the tabs, in up to two lines. It's always there, blank when there's nothing to
# say, so nothing moves. It's worked out at once when the pick or the tab changes, and otherwise every
# NOTE_EVERY ms, as working it out takes a few milliseconds.
const NOTE_EVERY := 500
var short_note := Chunky.paragraph(" ", 1.0, WORDS, Chunky.FAINT)
var _short_key: Variant = null
var _short_at := 0
# What's in what's picked, a stack for each item with them all added up.
var stacks: SlotRow = null
# How many of what's picked can't take the chip I'm pointing at or last clicked. It's above Copy and Paste, out of the
# scroll, so it's always seen. Its line is always there, see-through when there's nothing to say, so the scroll never
# changes height and the bottom of it is never covered.
var note := Chunky.paragraph(" ", INNER, WORDS, News.COLORS[News.WARNING])
var copy_button := ChunkyButton.new([{"words": COPY}], _copy)
var paste_button := ChunkyButton.new([{"words": PASTE}], _paste)
var add_item_button: ChunkyButton = null
var only_button: ChunkyButton = null
# Everyone here and every staff walker, on the ground. Main says how to find them, as it does for the M map.
var spots_from := func() -> Array: return []
# How it asks the host. Tests listen in.
var ask := func(action: String, args: Dictionary) -> void: Session.ask(action, args)
# What changes with each thing picked, so it's drawn again: the parts above the note.
var _parts := Chunky.stack([], 8)
# "Empty", and what doesn't belong, kept so they change in place.
var _empty: PixelLabel = null
var _strays: PixelLabel = null
var _goes_off: PixelLabel = null
var _rotten: PixelLabel = null
# {tag: its chip}, {item: its button beside the chips}, {item: its button in the + Item grid}.
var _chips := {}
var _wanted := {}
var _grid := {}
var _is_adding := false
# The item of the stack clicked, offering Only this, or "".
var _only := ""
# The chip under the pointer, and the one last clicked, for the note.
var _pointed := ""
var _said := ""
# What the panel last showed, so it's only drawn again when that changes, and what was in it. When only what's in it
# changes, as a driver buys from it, the stacks change in place and the chips stay, so a click that's begun still counts.
var _shown: Variant = null
var _held: Variant = null


func _init() -> void:
	add_theme_constant_override("separation", 0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_tabs())
	body.add_theme_constant_override("separation", 10)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(body)
	map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map.picked.connect(pick)
	body.add_child(map)
	title.can_trim = true
	title.at_least = INNER
	var scroll := ChunkyScroll.new(Chunky.stack([title, _parts], 8))
	# As tall as the panel, whatever's in it: the wheel moves the rest.
	scroll.at_most = 0.0
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	note.self_modulate.a = 0.0
	panel = ChunkyPanel.new([scroll, note, Chunky.row([copy_button, paste_button], 6)], PAD, 8)
	panel.line = PhonePanel.EDGE
	panel.custom_minimum_size.x = WIDE
	panel.size_flags_vertical = Control.SIZE_FILL
	body.add_child(panel)
	zones = ZonesSide.new(map)
	zones.ask = func(action: String, args: Dictionary) -> void: ask.call(action, args)
	zones.visible = false
	map.zone_picked.connect(zones.pick)
	body.add_child(zones)
	_show()


# A tab for each part of the app. The open one is the main button.
func _tabs() -> Control:
	var row := []
	for each: Array in [[STORAGE_TAB, "Storage"], [ZONES_TAB, "Zones"]]:
		var button := ChunkyButton.new([{"words": each[1]}], show_tab.bind(each[0]))
		button.is_main = each[0] == tab
		tab_buttons[each[0]] = button
		row.append(button)
	# Beside the tabs, so it costs the panels below no height. It wraps to a second line rather than being cut. The tabs and the
	# note are centred in the row, so a one-line note sits level with the tabs' words and two lines use the whole height.
	short_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	short_note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tall := (row[0] as Control).get_combined_minimum_size().y + GAP
	for button: Control in row:
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.append(short_note)
	var out := Chunky.row(row, 10)
	# As tall as the tabs and the gap under them were, or two lines of note, so the note never moves the body down.
	out.custom_minimum_size.y = maxf(tall, ceilf(Brush.words_size("A\nA", -1.0, WORDS).y))
	return out


# The tab and what's picked, for the phone to come back to.
func where() -> Variant:
	return {"tab": tab, "picked": picked_ids.duplicate()}


# Back to a tab, with the storage that was picked, less any that's been taken down since.
func go_to(page: Variant) -> void:
	if not page is Dictionary:
		return
	if page.get("picked") is Array:
		pick(page.picked)
	if page.get("tab") in [STORAGE_TAB, ZONES_TAB]:
		show_tab(page.tab)


# Each tab keeps what's picked on it. The map picks storage or zones to match.
func show_tab(which: String) -> void:
	if which == tab:
		return
	tab = which
	for each in tab_buttons:
		tab_buttons[each].is_main = each == tab
	panel.visible = tab == STORAGE_TAB
	zones.visible = tab == ZONES_TAB
	map.mode = tab
	_pointed = ""
	refresh()


# Picked on the map, or by the world's Set up. Storage that's gone isn't picked.
func pick(ids: Array) -> void:
	var now := _standing(ids)
	if now != picked_ids:
		_only = ""
		_said = ""
	picked_ids = now
	map.picked_ids = picked_ids.duplicate()
	map.queue_redraw()
	refresh()


# Each frame the phone's open. Storage a friend has taken down drops out, so it's never counted or sent. On the Zones tab
# only the zones' side is kept up, and the Storage side catches up when it's back.
func refresh() -> void:
	_say_short()
	map.spots = spots_from.call()
	if not Session.is_in():
		return
	if tab == ZONES_TAB:
		zones.refresh()
		return
	var standing := _standing(picked_ids)
	if standing != picked_ids:
		picked_ids = standing
		map.picked_ids = picked_ids.duplicate()
		map.queue_redraw()
	var now := _now()
	if now != _shown:
		_shown = now
		_show()
	var held := _contents()
	if held != _held:
		_held = held
		_fill()
	_say()


# The zone whose note shows: the one picked on the Zones tab, or on the Storage tab the one every picked storage is in. The
# back store, or storage in different shops, has none.
func _short_zone() -> int:
	var state := Session.state
	var zone := 0
	if tab == ZONES_TAB:
		zone = zones.zone_id
	elif not picked_ids.is_empty() and _standing(picked_ids) == picked_ids:
		var each := _zones()
		zone = each[0] if each.all(func(one): return one == each[0]) else 0
	return zone if state.get("zones", {}).has(zone) else 0


func _say_short() -> void:
	if not Session.is_in():
		return
	var zone := _short_zone()
	var key := [tab, zone]
	var now := Time.get_ticks_msec()
	if key == _short_key and now - _short_at < NOTE_EVERY:
		return
	_short_key = key
	_short_at = now
	var words := Stocking.note(Session.state, zone) if zone != 0 else ""
	short_note.text = words if words != "" else " "
	short_note.color = Stocking.ink_for(words)


func _standing(ids: Array) -> Array:
	if not Session.is_in():
		return []
	var builds: Dictionary = Session.state.builds
	return ids.filter(func(id): return builds.has(id) and StorageMap.is_storage(builds[id]))


# Everything the panel's made of comes from this. What's in them is apart, in _contents.
func _now() -> Array:
	var builds: Dictionary = Session.state.builds
	var each := picked_ids.map(func(id): return [builds[id].what, builds[id].get("takes")])
	# Which shop each is in, by name too, so the title follows a friend's paint or a new name.
	var zones: Dictionary = Session.state.get("zones", {})
	var shops := _zones().map(func(zone): return [zone, zones[zone].name if zone != 0 else ""])
	return [picked_ids.duplicate(), each, shops, has_copied, copied, _is_adding, _only].duplicate(true)


# The zone each picked storage is in, or 0 for the back store. A fridge goes by Zones.kitchen_zone, so one on a sign's
# room is in the back store until there's a counter or bell in the zone. That's the same for every kitchen in a zone, so
# it's only worked out once a zone.
func _zones() -> Array:
	var state := Session.state
	var kitchens := {}
	return picked_ids.map(func(id):
		var build: Dictionary = state.builds[id]
		var zone := Zones.zone_of(state, id)
		if zone == 0 or not Zones.is_kitchen(build):
			return zone
		if not kitchens.has(zone):
			kitchens[zone] = Zones.kitchen_zone(state, build)
		return kitchens[zone])


func _contents() -> Array:
	var builds: Dictionary = Session.state.builds
	var held := picked_ids.map(func(id): return builds[id].get("slots")).duplicate(true)
	# The warnings change with the hour and with a bin going up, not only with what's in the storage.
	held.append([not Stocking.bins(Session.state).is_empty(), int(Ages.now)])
	return held


# On, off or half: how many of the picked that could take the tag do. Anything is on for those with no setup.
static func chip_state(state: Dictionary, ids: Array, tag: String) -> String:
	var could := 0
	var does := 0
	for id in ids:
		var build: Dictionary = state.builds.get(id, {})
		if build.is_empty() or not Storing.can_set(build.what):
			continue
		var takes: Variant = build.get("takes")
		if tag == ANYTHING:
			could += 1
			does += 1 if takes == null else 0
		elif tag in Storing.tags_for(build.what):
			could += 1
			does += 1 if takes != null and tag in takes.tags else 0
	return "off" if does == 0 else "on" if does == could else "half"


# How many of the picked can't take the tag. Stockpiles can't take any: they have no setup.
static func cant_take(state: Dictionary, ids: Array, tag: String) -> int:
	return ids.filter(func(id):
		var build: Dictionary = state.builds.get(id, {})
		return not build.is_empty() and not (Storing.can_set(build.what) and tag in Storing.tags_for(build.what))).size()


# What a click sends: the same request for each chunk of ids, so each stays small enough to send.
static func requests_for(ids: Array, request: Dictionary) -> Array:
	var out := []
	var most := Storing.PASTED_AT_ONCE if request.get("takes") != null else Storing.MOST_AT_ONCE
	for i in range(0, ids.size(), most):
		out.append(request.merged({"ids": ids.slice(i, i + most)}, true))
	return out


# What doesn't belong, in words.
static func strays_words(items: Array) -> String:
	return STRAYS % ", ".join(items.map(func(item): return Things.ITEMS[item].name))


func chip(tag: String) -> Chip:
	return _chips.get(tag)


func wanted_button(item: String) -> ChunkyButton:
	return _wanted.get(item)


func grid_button(item: String) -> ChunkyButton:
	return _grid.get(item)


func grid_items() -> Array:
	return _grid.keys()


func is_adding() -> bool:
	return _is_adding


# Every line of words showing in the panel.
func words_shown() -> Array:
	return panel.find_children("*", "PixelLabel", true, false).filter(func(label: PixelLabel) -> bool:
		return label.is_visible_in_tree() and label.self_modulate.a > 0.0).map(func(label: PixelLabel) -> String: return label.text)


func note_shows() -> bool:
	return note.is_visible_in_tree() and note.self_modulate.a > 0.0


# The picked that have a setup to change. One taken down since the last refresh is left out.
func _settable() -> Array:
	var builds: Dictionary = Session.state.builds
	return picked_ids.filter(func(id): return builds.has(id) and Storing.can_set(builds[id].what))


# Those that can be set to take this one on its own. A town thing never can: it goes by its tag.
func _holding(ids: Array, item: String) -> Array:
	var builds: Dictionary = Session.state.builds
	return ids.filter(func(id): return builds.has(id) and item in Storing.nameable(builds[id].what))


func _show() -> void:
	# The chip that was pointed at is gone, and won't say the pointer's left it.
	_pointed = ""
	_chips = {}
	_wanted = {}
	_grid = {}
	stacks = null
	_empty = null
	_strays = null
	add_item_button = null
	only_button = null
	# What's in them is shown again once it's all made.
	_held = null
	for part in _parts.get_children():
		_parts.remove_child(part)
		part.queue_free()
	var settable := _settable() if Session.is_in() else []
	copy_button.disabled = settable.size() != 1 or picked_ids.size() != 1
	paste_button.disabled = settable.is_empty() or _pasted_onto().is_empty()
	title.visible = not picked_ids.is_empty()
	if picked_ids.is_empty():
		_parts.add_child(PhonePanel.words(HOW, WORDS, Brush.LIGHT, INNER))
		return
	var state := Session.state
	title.text = PICKED % picked_ids.size()
	if picked_ids.size() == 1:
		var zone: int = _zones()[0]
		title.text = NAMED % [Things.BUILDS[state.builds[picked_ids[0]].what].name, state.zones[zone].name if zone != 0 else Zones.BACK_STORE]
	_show_contents()
	if settable.is_empty():
		return
	_parts.add_child(Chunky.label(TAKES, WORDS, Chunky.FAINT))
	_parts.add_child(_takes(state, settable))
	if _is_adding:
		_parts.add_child(_adding(settable))


# Where what's in it all goes, added up, any of it that doesn't belong, and Only this for a stack that's been clicked.
# What's in them is filled in by _fill.
func _show_contents() -> void:
	_empty = Chunky.label(EMPTY, WORDS, Chunky.FAINT)
	_parts.add_child(_empty)
	var each := Pixels.of(self) if is_inside_tree() else Pixels.UNITS
	stacks = SlotRow.new(maxi(floori((INNER + SlotRow.GAP * each) / ((SlotRow.CELL + SlotRow.GAP) * each)), 1))
	stacks.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	stacks.clicked.connect(func(slot, _is_right):
		_only = stacks.slots[slot].item if _only != stacks.slots[slot].item else ""
		refresh())
	_parts.add_child(stacks)
	_strays = PhonePanel.words(" ", WORDS, StorageMap.STRAY, INNER)
	_parts.add_child(_strays)
	_goes_off = PhonePanel.words(" ", WORDS, StorageMap.STRAY, INNER)
	_parts.add_child(_goes_off)
	_rotten = PhonePanel.words(" ", WORDS, StorageMap.STRAY, INNER)
	_parts.add_child(_rotten)
	if _only != "" and not _holding(_settable(), _only).is_empty():
		only_button = ChunkyButton.new([{"words": ONLY_THIS, "size": WORDS}, {"icon": _only}], _only_this)
		only_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_parts.add_child(only_button)


# What's in what's picked, in place.
func _fill() -> void:
	if stacks == null:
		return
	var state := Session.state
	var counts := {}
	var held := {}
	var strays := []
	var soon := 0
	var rotten := 0
	for id in picked_ids:
		var build: Dictionary = state.builds[id]
		var slots: Array = build.get("slots", [])
		soon += Ages.goes_off_soon(slots, Ages.place_of(build.what))
		rotten += Ages.rotten_in(slots)
		for slot in slots:
			if slot != null:
				counts[slot.item] = counts.get(slot.item, 0) + slot.count
				if not held.has(slot.item):
					held[slot.item] = []
				held[slot.item].append(slot)
		for item in Storing.strays(build):
			if not item in strays:
				strays.append(item)
	_empty.visible = counts.is_empty()
	stacks.visible = not counts.is_empty()
	stacks.slots = counts.keys().map(func(item):
		var sum := {"item": item, "count": counts[item]}
		sum.merge(Bag.oldest(held[item]))
		# That's how good the first to go is, not all of them.
		sum.erase("grade")
		return sum)
	_goes_off.visible = soon > 0
	_goes_off.text = GOES_OFF_ONE if soon == 1 else (GOES_OFF % soon if soon > 1 else " ")
	_rotten.visible = rotten > 0
	_rotten.text = (ROTTEN_BIN if not Stocking.bins(state).is_empty() else ROTTEN_NO_BIN) % rotten if rotten > 0 else " "
	_strays.visible = not strays.is_empty()
	_strays.text = strays_words(strays) if not strays.is_empty() else " "
	if only_button != null:
		only_button.visible = counts.has(_only)


func _only_this() -> void:
	_send("paste_takes", _holding(_settable(), _only), {"takes": {"tags": [], "items": [_only]}})


# Anything, the chips for every tag any of them could take, single items as icons, and + Item.
func _takes(state: Dictionary, settable: Array) -> Control:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 4)
	flow.add_theme_constant_override("v_separation", 4)
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tags := [ANYTHING] + Storing.TAGS.filter(func(tag): return settable.any(func(id): return tag in Storing.tags_for(state.builds[id].what)))
	for tag in tags:
		var one := Chip.new(tag, _flip.bind(tag))
		one.state = chip_state(state, settable, tag)
		one.mouse_entered.connect(func(): _pointed = tag)
		one.mouse_exited.connect(func():
			if _pointed == tag:
				_pointed = "")
		_chips[tag] = one
		flow.add_child(one)
	for id in settable:
		var takes: Variant = state.builds[id].get("takes")
		for item in takes.items if takes != null else []:
			if not _wanted.has(item) and not TownStock.is_town(item):
				var button := _icon(item, _set_item.bind(item, false))
				button.is_main = _wanted_by_all(settable, item)
				_wanted[item] = button
				flow.add_child(button)
	add_item_button = ChunkyButton.new([{"words": ADD_ITEM, "size": WORDS}], func():
		_is_adding = not _is_adding
		refresh())
	add_item_button.pad = Chip.ROOM
	add_item_button.is_main = _is_adding
	flow.add_child(add_item_button)
	return flow


# Every item any of them can hold, as icons, but what's from town, which goes by its tag. Clicking one adds it.
func _adding(settable: Array) -> Control:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 2)
	flow.add_theme_constant_override("v_separation", 2)
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for id in settable:
		for item in Storing.nameable(Session.state.builds[id].what):
			if not _grid.has(item):
				var button := _icon(item, _set_item.bind(item, true))
				button.is_main = _wanted_by_all(settable, item)
				_grid[item] = button
				flow.add_child(button)
	return flow


func _icon(item: String, on_press: Callable) -> ChunkyButton:
	var out := ChunkyButton.new([{"icon": item}], on_press)
	out.pad = Vector2(3.0, 3.0)
	out.tooltip_text = Things.ITEMS[item].name
	return out


func _wanted_by_all(settable: Array, item: String) -> bool:
	var holding := _holding(settable, item)
	return not holding.is_empty() and holding.all(func(id):
		var takes: Variant = Session.state.builds[id].get("takes")
		return takes != null and item in takes.items)


func _say() -> void:
	var tag := _pointed if _pointed != "" else _said
	var many := cant_take(Session.state, picked_ids, tag) if tag != "" and tag != ANYTHING and not picked_ids.is_empty() else 0
	var words := CANT_TAKE % [many, tag] if many > 0 else " "
	if note.text != words:
		note.text = words
	note.self_modulate.a = 1.0 if many > 0 else 0.0


# A chip on, or off if it's on for all of them. Anything opens them all up.
func _flip(tag: String) -> void:
	_said = tag
	var state := Session.state
	var settable := _settable()
	var now := chip_state(state, settable, tag)
	if tag == ANYTHING:
		if now != "on":
			_send("paste_takes", settable, {"takes": null})
		return
	var holding := settable.filter(func(id): return tag in Storing.tags_for(state.builds[id].what))
	_send("takes", holding, {"tag": tag, "item": "", "is_on": now != "on"})


func _set_item(item: String, is_on: bool) -> void:
	_send("takes", _holding(_settable(), item), {"tag": "", "item": item, "is_on": is_on})


func _copy() -> void:
	var settable := _settable()
	if settable.size() != 1 or picked_ids.size() != 1:
		return
	var takes: Variant = Session.state.builds[settable[0]].get("takes")
	copied = null if takes == null else {"tags": takes.tags.duplicate(), "items": takes.items.duplicate()}
	has_copied = true
	refresh()


# What's copied, onto everything picked that can take any of it.
func _paste() -> void:
	if has_copied:
		_send("paste_takes", _pasted_onto(), {"takes": copied})


# What's picked that can take any of what's copied. If none can, Paste is greyed.
func _pasted_onto() -> Array:
	if not has_copied:
		return []
	var builds: Dictionary = Session.state.builds
	return _settable().filter(func(id): return copied == null or Storing.cleaned(copied, builds[id].what) != null)


func _send(action: String, ids: Array, request: Dictionary) -> void:
	for one in requests_for(ids, request.duplicate(true)):
		ask.call(action, one)


# A tag that's on for all of them, some of them, or none.
class Chip extends ChunkyButton:
	const ROOM := Vector2(6.0, 3.0)

	var state := "off":
		set(value):
			state = value
			queue_redraw()

	func _init(tag: String, on_press: Callable) -> void:
		super([{"words": tag, "size": StorageApp.WORDS}], on_press)
		pad = ROOM

	func _draw() -> void:
		var brush := Brush.new(self)
		var is_on := state == "on"
		var fill := PlainLook.HIGHLIGHT if is_on else Brush.DARK
		if is_hovered():
			fill = fill.lightened(0.2) if is_on else ChunkyButton.LIT
		var edge := PlainLook.HIGHLIGHT if state == "half" else Brush.LIGHT if is_on else PlainLook.FAINT.darkened(0.35)
		brush.box(Rect2(Vector2.ZERO, size), fill, edge)
		brush.line(parts, ((size - brush.line_size(parts)) / 2.0).round(), Brush.DARK if is_on else Brush.LIGHT if state == "half" else Chunky.FAINT)
