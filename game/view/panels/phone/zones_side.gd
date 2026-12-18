class_name ZonesSide
extends ChunkyPanel

# The Storage app's side panel on the Zones tab: every shop's zone, to pick one, and New zone. A zone picked here or on
# the map is the one the map paints. The host's refusals show in its own note, as the news is hidden behind the phone.

const HINT := "Pick a zone, then drag on the map to paint it. Right drag rubs out."
const NEW_ZONE := "New zone"
const ALL_ZONES := "All zones"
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


func _init(map: StorageMap) -> void:
	_map = map
	var scroll := ChunkyScroll.new(_parts)
	# As tall as the panel, whatever's in it: the wheel moves the rest.
	scroll.at_most = 0.0
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	note.self_modulate.a = 0.0
	new_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	super([scroll, note, new_button], StorageApp.PAD, 8)
	line = PhonePanel.EDGE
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


# From the list, the map, or when one I made arrives. 0 goes back to the list.
func pick(id: int) -> void:
	zone_id = id
	_map.zone_id = id
	_map.queue_redraw()
	refresh()


# Each frame the Zones tab's open. A zone that's gone isn't picked.
func refresh() -> void:
	if not Session.is_in():
		return
	var zones: Dictionary = Session.state.get("zones", {})
	if zone_id != 0 and not zones.has(zone_id):
		zone_id = 0
		_map.zone_id = 0
		_map.queue_redraw()
	var now := _now(zones)
	if now != _shown:
		_shown = now
		_show()


func _process(delta: float) -> void:
	if _note_left <= 0.0:
		return
	_note_left -= delta
	if _note_left <= 0.0:
		note.self_modulate.a = 0.0
		note.text = " "


# The zones by id, with their names, and which is picked.
func _now(zones: Dictionary) -> Array:
	var ids := zones.keys()
	ids.sort()
	return [zone_id, ids.map(func(id): return [id, zones[id].name])]


func _show() -> void:
	_buttons = {}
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
	var title := Chunky.label(Session.state.zones[zone_id].name, Brush.WORDS, StorageMap.zone_color(Session.state, zone_id).lightened(0.4))
	title.can_trim = true
	title.at_least = INNER
	_parts.add_child(title)
	_parts.add_child(PhonePanel.words(HINT, WORDS, Brush.LIGHT, INNER))
	var back := ChunkyButton.new([{"words": ALL_ZONES, "size": WORDS}], pick.bind(0))
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_parts.add_child(back)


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
