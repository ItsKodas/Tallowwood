class_name ZonesSide
extends ChunkyPanel

# The Storage app's side panel on the Zones tab: every shop's zone, to pick one, and New zone. A zone picked here or on
# the map is the one the map paints, and the panel shows it: its name to type over, what's in it, and Delete zone. The
# host's refusals show in its own note, as the news is hidden behind the phone.

const HINT := "Pick a zone, then drag on the map to paint it. Right drag rubs out."
const NEW_ZONE := "New zone"
const ALL_ZONES := "All zones"
const DELETE_ZONE := "Delete zone"
const ASKS := "Delete %s? Its storage goes back to the back store."
const DELETE := "Delete"
const KEEP_IT := "Keep it"
const SIGNS := "Signs: %d"
const SERVING := "Counters and bells: %d"
const PREP_TABLES := "Prep tables: %d"
const STORAGE := "Storage: %d"
const TILES := "%d tiles (600 at most)"
const NO_SHOP := "No sign or counter here"
# How big the name is in its box.
const FIELD_WORDS := Brush.WORDS
# How long a refusal shows.
const NOTE_SECONDS := 4.0
# The requests whose refusals it shows.
const HEARS := ["zone", "zone_paint", "put_in_zone"]
const WORDS := StorageApp.WORDS
const INNER := StorageApp.INNER

# The zone picked, or 0 for the list.
var zone_id := 0
var note := Chunky.paragraph(" ", INNER, WORDS, News.COLORS[News.WARNING])
var new_button := ChunkyButton.new([{"words": NEW_ZONE}], _make)
var scroll: ChunkyScroll
# The picked zone's parts, or null while the list shows. The name's box is made once a pick, so typing in it is never
# lost, and everything else changes in place.
var name_edit: LineEdit = null
var name_field: ChunkyPanel = null
var delete_button: ChunkyButton = null
var yes_button: ChunkyButton = null
var keep_button: ChunkyButton = null
var all_button: ChunkyButton = null
# How it asks the host. The app passes its own on, so tests listen in.
var ask := func(action: String, args: Dictionary) -> void: Session.ask(action, args)
var _map: StorageMap
# What changes with each pick and each zone, so it's drawn again.
var _parts := Chunky.stack([], 6)
# {zone id: its button}, while the list shows.
var _buttons := {}
# What it last showed, so it's only drawn again when that changes.
var _shown: Variant = null
# The zones there were when I pressed New zone, until mine arrives or it's refused, or null.
var _before: Variant = null
var _note_left := 0.0
# Always two lines tall, so the scroll above never changes height when a refusal shows.
var _note_room := Chunky.stack([note], 0)
# Signs, counters and bells, prep tables, storage and tiles, as lines; "No sign or counter here"; and Delete's question,
# with its buttons.
var _counts: Array[PixelLabel] = []
var _no_shop: PixelLabel = null
var _question: PixelLabel = null
var _asking: Control = null
# The hint, All zones and Delete zone, put away while Delete asks, so the question's in sight in the smallest window.
var _hint: PixelLabel = null
var _buttons_row: Control = null
var _is_asking := false
# What the name's box was last given, or last sent, so leaving it untouched sends nothing; the zone's name it last
# caught up with, so a name on its way stays in the box until it arrives; and the colour it's in.
var _given := ""
var _called := ""
var _ink := Color.TRANSPARENT


func _init(map: StorageMap) -> void:
	_map = map
	scroll = ChunkyScroll.new(_parts)
	# As tall as the panel, whatever's in it: the wheel moves the rest.
	scroll.at_most = 0.0
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	note.self_modulate.a = 0.0
	_fit_note()
	new_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	super([scroll, _note_room, new_button], StorageApp.PAD, 8)
	line = PhonePanel.EDGE
	map.painted.connect(paint)
	custom_minimum_size.x = StorageApp.WIDE
	size_flags_vertical = Control.SIZE_FILL
	_show()


func _enter_tree() -> void:
	Session.changed.connect(_hear)
	Session.answered.connect(_hear_answer)


func _exit_tree() -> void:
	for heard in [[Session.changed, _hear], [Session.answered, _hear_answer]]:
		if heard[0].is_connected(heard[1]):
			heard[0].disconnect(heard[1])


# From the list, the map, or when one I made arrives. 0 goes back to the list. A name being typed is sent first.
func pick(id: int) -> void:
	if name_edit != null and name_edit.has_focus():
		name_edit.release_focus()
	zone_id = id
	_is_asking = false
	_map.zone_id = id
	_map.queue_redraw()
	refresh()


# Each frame the Zones tab's open. A zone that's gone isn't picked, and nothing's sent for it.
func refresh() -> void:
	if not Session.is_in():
		return
	_fit_note()
	var zones: Dictionary = Session.state.get("zones", {})
	if zone_id != 0 and not zones.has(zone_id):
		zone_id = 0
		_is_asking = false
		_map.zone_id = 0
		_map.queue_redraw()
	var now := _now(zones)
	if now != _shown:
		_shown = now
		_show()
	elif zone_id != 0:
		_update()


func _fit_note() -> void:
	var tall := ceilf(Brush.words_size("A\nA", -1.0, WORDS).y)
	if _note_room.custom_minimum_size.y != tall:
		_note_room.custom_minimum_size.y = tall


func _process(delta: float) -> void:
	if _note_left <= 0.0:
		return
	_note_left -= delta
	if _note_left <= 0.0:
		note.self_modulate.a = 0.0
		note.text = " "


# The zones by id, with their names, and which is picked. A picked zone's panel is made once, and kept up by _update.
func _now(zones: Dictionary) -> Array:
	if zone_id != 0:
		return [zone_id]
	var ids := zones.keys()
	ids.sort()
	return [zone_id, ids.map(func(id): return [id, zones[id].name])]


func _show() -> void:
	_buttons = {}
	name_edit = null
	name_field = null
	delete_button = null
	yes_button = null
	keep_button = null
	all_button = null
	_counts = []
	_no_shop = null
	_question = null
	_asking = null
	_hint = null
	_buttons_row = null
	for part in _parts.get_children():
		_parts.remove_child(part)
		part.queue_free()
	new_button.visible = zone_id == 0
	if zone_id == 0:
		_parts.add_child(PhonePanel.words(HINT, WORDS, Brush.LIGHT, INNER))
		if not Session.is_in():
			return
		var zones: Dictionary = Session.state.get("zones", {})
		var ids := zones.keys()
		ids.sort()
		for id: int in ids:
			var button := ZoneButton.new(zones[id].name, StorageMap.zone_color(Session.state, id), pick.bind(id))
			_buttons[id] = button
			_parts.add_child(button)
		return
	_show_zone()


# The picked zone: its name in a box, what's in it, the hint, All zones, and Delete zone, which asks first.
func _show_zone() -> void:
	var called: String = Session.state.zones[zone_id].name
	name_edit = LineEdit.new()
	name_edit.max_length = Zones.NAME_LETTERS
	name_edit.text = called
	_given = called
	_called = called
	_ink = Color.TRANSPARENT
	name_edit.text_submitted.connect(func(_text): _submitted())
	name_edit.focus_exited.connect(_leave_name.bind(name_edit, zone_id))
	name_field = Chunky.field(name_edit, INNER, FIELD_WORDS)
	_parts.add_child(name_field)
	_no_shop = PhonePanel.words(NO_SHOP, WORDS, News.COLORS[News.WARNING], INNER)
	_parts.add_child(_no_shop)
	var lines := Chunky.stack([], 0)
	for each in 5:
		var line := Chunky.label(" ", WORDS)
		_counts.append(line)
		lines.add_child(line)
	_parts.add_child(lines)
	_hint = PhonePanel.words(HINT, WORDS, Chunky.FAINT, INNER)
	_parts.add_child(_hint)
	all_button = _small(ALL_ZONES, pick.bind(0))
	delete_button = _small(DELETE_ZONE, func():
		_is_asking = true
		_update())
	_buttons_row = Chunky.row([all_button, delete_button], 6)
	_parts.add_child(_buttons_row)
	_question = PhonePanel.words(" ", WORDS, Brush.LIGHT, INNER)
	keep_button = ChunkyButton.new([{"words": KEEP_IT, "size": WORDS}], func():
		_is_asking = false
		_update(), true)
	yes_button = ChunkyButton.new([{"words": DELETE, "size": WORDS}], _delete)
	_asking = Chunky.stack([_question, Chunky.row([keep_button, yes_button], 6)], 6)
	_parts.add_child(_asking)
	_update()


func _small(words: String, on_press: Callable) -> ChunkyButton:
	var out := ChunkyButton.new([{"words": words, "size": WORDS}], on_press)
	out.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return out


# The picked zone's panel, in place: its name while I'm not typing it, its colour, and what's in it.
func _update() -> void:
	var state := Session.state
	var zone: Dictionary = state.zones[zone_id]
	if not name_edit.has_focus() and zone.name != _called:
		name_edit.text = zone.name
		_given = zone.name
		_called = zone.name
	var ink := StorageMap.zone_color(state, zone_id).lightened(0.4)
	if ink != _ink:
		_ink = ink
		name_edit.add_theme_color_override("font_color", ink)
	var count := counts(state, zone_id)
	var words := [SIGNS % count.signs, SERVING % count.serving, PREP_TABLES % count.prep_tables, STORAGE % count.storage,
		TILES % zone.cells.size()]
	for i in words.size():
		if _counts[i].text != words[i]:
			_counts[i].text = words[i]
	_no_shop.visible = not count.has_shop
	_hint.visible = not _is_asking
	_buttons_row.visible = not _is_asking
	_asking.visible = _is_asking
	var asks := ASKS % zone.name
	if _question.text != asks:
		_question.text = asks


# What's in a zone: its finished signs, places to serve from, and prep tables and storage. A bell on a counter is one
# place to serve, with its counter. A fridge or prep table in a zone with nowhere to serve from is the back store's, as
# Zones.kitchen_zone has it.
static func counts(state: Dictionary, id: int) -> Dictionary:
	var out := {"signs": 0, "serving": 0, "prep_tables": 0, "storage": 0, "has_shop": false}
	var serves := Zones.serves(state, id)
	for build_id: int in state.builds:
		var build: Dictionary = state.builds[build_id]
		# Walls, fences and the rest aren't counted, so they're never looked up.
		var is_counted: bool = build.what in ["sign", "counter", "bell", "prep_table"] or Things.BUILDS[build.what].has("slots")
		if not is_counted or build.get("left", 0) > 0 or Zones.zone_of(state, build_id) != id:
			continue
		if build.what == "sign":
			out.signs += 1
		elif Dishes.is_serving_spot(state, build):
			out.serving += 1
		if Zones.is_shop(state, build):
			out.has_shop = true
		if Zones.is_kitchen(build) and not serves:
			continue
		if build.what == "prep_table":
			out.prep_tables += 1
		if Zones.is_storage(build):
			out.storage += 1
	return out


# Enter: leaving the box sends what's typed.
func _submitted() -> void:
	if name_edit.has_focus():
		name_edit.release_focus()
	else:
		_leave_name(name_edit, zone_id)


# What's typed is sent as the zone's new name, if it's still there and the name's changed. Left untouched, it's left as it
# is, and catches up with the zone's name when that changes. Otherwise the box shows the name again.
func _leave_name(edit: LineEdit, id: int) -> void:
	var zones: Dictionary = Session.state.get("zones", {}) if Session.is_in() else {}
	if not zones.has(id) or edit.text == _given:
		return
	var called: String = zones[id].name
	var typed := Looks.tidy(edit.text, Zones.NAME_LETTERS)
	# While a name I sent is on its way, the zone's old name typed back is sent too, or the sent one would win.
	if typed != "" and (typed != called or _given != _called):
		ask.call("zone", {"do": "rename", "id": id, "name": typed})
		# Sent: clicking in and out again before it arrives doesn't send it twice, and the box keeps it till then.
		_given = edit.text
		return
	edit.text = called
	_given = called
	_called = called


# A rectangle dragged on the map, painted into the picked zone, or rubbed out of it. The host clips it to the plot, and
# refuses one that would take the zone past 600 tiles.
func paint(from: Vector2i, to: Vector2i, is_on: bool) -> void:
	if zone_id != 0 and Session.is_in() and Session.state.get("zones", {}).has(zone_id):
		ask.call("zone_paint", {"id": zone_id, "from": from, "to": to, "is_on": is_on})


func _delete() -> void:
	_is_asking = false
	if Session.is_in() and Session.state.get("zones", {}).has(zone_id):
		ask.call("zone", {"do": "delete", "id": zone_id})


func _make() -> void:
	_before = Session.state.get("zones", {}).keys() if Session.is_in() else []
	ask.call("zone", {"do": "make"})


# The zone I made with New zone, as it arrives, is picked. Not a friend's, nor one that grew round my sign.
func _hear(change: Dictionary) -> void:
	if _before == null or change.get("do") != "zone" or change.get("by") != Session.me:
		return
	var zone: Variant = change.get("zone")
	if zone is Dictionary and not zone.get("is_auto", false) and not _before.has(change.get("id")):
		_before = null
		pick(change.id)


func _hear_answer(action: String, why: String) -> void:
	if why == "" or not action in HEARS:
		return
	if action == "zone":
		_before = null
		# A name that was refused: the box shows the zone's own again. If I'm back in the box, what's in it is left, and
		# counts as typed, so leaving it never keeps a name the zone hasn't got.
		if name_edit != null and Session.is_in() and Session.state.get("zones", {}).has(zone_id):
			_given = Session.state.zones[zone_id].name
			_called = _given
			if not name_edit.has_focus():
				name_edit.text = _given
	note.text = why
	note.self_modulate.a = 1.0
	_note_left = NOTE_SECONDS


# The zones in the list, by id.
func listed() -> Array:
	return _buttons.keys()


func zone_button(id: int) -> ZoneButton:
	return _buttons.get(id)


func note_shows() -> bool:
	return note.is_visible_in_tree() and note.self_modulate.a > 0.0


# Every line of words showing in the panel.
func words_shown() -> Array:
	return find_children("*", "PixelLabel", true, false).filter(func(label: PixelLabel) -> bool:
		return label.is_visible_in_tree() and label.self_modulate.a > 0.0).map(func(label: PixelLabel) -> String: return label.text)


# A zone in the list: a square of its colour, and its name, trimmed if it's too long. As wide as the list.
class ZoneButton extends ChunkyButton:
	const GAP := 6.0

	var zone_name: String
	var color: Color

	func _init(called: String, ink: Color, on_press: Callable) -> void:
		zone_name = called
		color = ink
		# Only so line_size gives a line's height: the name's drawn by _draw, trimmed to fit.
		super([{"words": "W", "size": ZonesSide.WORDS}], on_press)
		tooltip_text = called

	# As tall as a line of words, and only as wide as the list makes it.
	func _fit() -> void:
		if is_inside_tree():
			custom_minimum_size = Vector2(0.0, ceilf(Brush.new(self).line_size(parts).y + pad.y * 2.0))
			queue_redraw()

	func swatch() -> float:
		return roundf(Brush.capital(ZonesSide.WORDS) + 4.0)

	# How wide the name can be.
	func name_room() -> float:
		return size.x - pad.x * 2.0 - swatch() - GAP

	func drawn_name() -> String:
		var room := name_room()
		return zone_name if Brush.words_size(zone_name, -1.0, ZonesSide.WORDS).x <= room else Brush.trimmed(zone_name, room, ZonesSide.WORDS)

	func _draw() -> void:
		var brush := Brush.new(self)
		brush.box(Rect2(Vector2.ZERO, size), ChunkyButton.LIT if is_hovered() else Brush.DARK)
		var side := swatch()
		var square := Rect2(Vector2(pad.x, (size.y - side) / 2.0).round(), Vector2.ONE * side)
		draw_rect(square, color)
		draw_rect(square, Brush.LIGHT, false, 1.0)
		var shown := drawn_name()
		var wide := Brush.words_size(shown, -1.0, ZonesSide.WORDS).x
		brush.words(shown, Vector2(square.end.x + GAP + wide / 2.0, size.y / 2.0), ZonesSide.WORDS)
