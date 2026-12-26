class_name FieldsSide
extends ZonesSide

# The Farming app's side panel: the Storage app's for zones, with fields in their place. The field that's picked says what it
# grows, about what it gives a day, and the one thing most in its way. With none picked, it says how fields work and what the
# menu's missing.

const PICK_ONE := "Pick a field, or make one and drag it out on the map."
const PAINT_IT := "Drag on the map to paint it. Right drag removes."
const NEW_FIELD := "New field"
const ALL_FIELDS := "All fields"
const DELETE_FIELD := "Delete field"
const ASKS_FIELD := "Delete %s? What's growing there stays."
const HOW_IT_WORKS := "Staff dig, plant, water and pick there. Outside fields, they only plant soil that's already dug."
const ONE_TILE := "1 tile"
const HAS_TILES := "%d tiles"
const GROW := "Grow:"
const ANYTHING := "Anything"
const LEAVE_IT := "Leave it"
const ADD_CROP := "+ Crop"
# What staff will do.
const DOES := {Paddocks.ANYTHING: "Staff plant whatever's needed most.", Paddocks.LEAVE: "Staff water and pick, but never dig or plant."}
const DOES_ONE := "Staff keep it all planted."
const DOES_MIX := "Staff plant equal shares."
const FILL_IN := "Grow %s till then"
const JUST_WAIT := "Just wait instead"
# How often what's worked out from the whole stop is looked at again, in ms. A new pick or a change to the field looks at once.
const LOOK_EVERY := 500
# How long what I last clicked counts over what the field has, in ms, while it's on its way to the host.
const SENT_FOR := 3000

# {how or "add": its chip}, {crop: its row}, in the field or being added.
var chips := {}
var rows := {}
var _about: VBoxContainer = null
var _tiles: PixelLabel = null
var _grows: VBoxContainer = null
var _does: PixelLabel = null
var _gives: PixelLabel = null
# For a field with none of its crops in season: what it's doing, and a button for a crop to fill it with, or to stop.
var _season: PixelLabel = null
var _fill: ChunkyButton = null
var _fill_with := ""
# What's most in its way. It's where refusals show, out of the scroll, so it's always in sight, and a refusal goes over it.
var _trouble := PhonePanel.words(" ", WORDS, News.COLORS[News.WARNING], INNER)
# What the menu's missing, while none's picked.
var _missing: PixelLabel = null
var _is_adding := false
# What the chips and rows were last made from, so a click that's begun still counts.
var _made_of: Variant = null
# What was last looked at, and when.
var _looked: Variant = null
var _looked_at := 0
# [how, crops] as I last asked for, till it arrives, so two quick clicks both count, and when to stop waiting.
var _sent: Variant = null
var _sent_until := 0


func _init(map: FieldMap) -> void:
	says = {"hint": PICK_ONE, "new": NEW_FIELD, "all": ALL_FIELDS, "delete": DELETE_FIELD, "asks": ASKS_FIELD}
	asks_for = "field"
	hears = ["field", "field_paint"]
	most_letters = Paddocks.NAME_LETTERS
	super(map)
	_note_room.add_child(_trouble)


func pick(id: int) -> void:
	if id != zone_id:
		_is_adding = false
		_sent = null
	super(id)


func refresh() -> void:
	super()
	if zone_id == 0 and _missing != null and _is_time([0]):
		var lines := "\n".join(FieldNotes.missing(Session.state))
		_missing.visible = lines != ""
		_set_words(_missing, lines)
	note.visible = _note_left > 0.0
	_trouble.visible = zone_id != 0 and not note.visible and not _is_asking


# Whether to look at the whole stop again: this isn't what was last looked at, or it's been a while.
func _is_time(key: Array) -> bool:
	var now := Time.get_ticks_msec()
	if key == _looked and now - _looked_at < LOOK_EVERY:
		return false
	_looked = key
	_looked_at = now
	return true


func _show() -> void:
	chips = {}
	rows = {}
	_about = null
	_missing = null
	_season = null
	_fill = null
	_made_of = null
	_looked = null
	_set_words(_trouble, " ")
	if _buttons_row != null:
		_buttons_row.queue_free()
	super()
	# Under the scroll, so there's always a way back however many crops there are.
	if _buttons_row != null:
		_buttons_row.reparent(_note_room.get_parent(), false)
		_hint.text = PAINT_IT


func _add_to_list() -> void:
	_parts.add_child(PhonePanel.words(HOW_IT_WORKS, WORDS, Chunky.FAINT, INNER))
	_missing = PhonePanel.words(" ", WORDS, News.COLORS[News.WARNING], INNER)
	_missing.visible = false
	_parts.add_child(_missing)


func _add_about() -> void:
	_tiles = Chunky.label(" ", WORDS)
	var grow := Chunky.label(GROW, WORDS, Chunky.FAINT)
	grow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grows = Chunky.stack([], 4)
	_does = PhonePanel.words(" ", WORDS, Brush.LIGHT, INNER)
	_gives = PhonePanel.words(" ", WORDS, Brush.LIGHT, INNER)
	_season = PhonePanel.words(" ", WORDS, News.COLORS[News.WARNING], INNER)
	_fill = ChunkyButton.new([{"words": JUST_WAIT, "size": WORDS}], func(): ask.call("field", {"do": "stand_in", "id": zone_id, "crop": _fill_with}))
	_fill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_about = Chunky.stack([Chunky.row([grow, _tiles], 6), _grows, _season, _fill, _gives, _does], 6)
	_parts.add_child(_about)


# Put away while Delete asks, so the question's in sight in the smallest window.
func _update_about(state: Dictionary) -> void:
	var field: Dictionary = state.fields[zone_id]
	_about.visible = not _is_asking
	var many: int = field.cells.size()
	_set_words(_tiles, ONE_TILE if many == 1 else HAS_TILES % many)
	if _sent != null and (_sent == [field.how, field.crops] or Time.get_ticks_msec() > _sent_until):
		_sent = null
	var open := FieldNotes.open_crops(state)
	var made_of := [field.how, field.crops.duplicate(), _is_adding, open]
	if made_of != _made_of:
		_made_of = made_of
		_make_grows(field, open)
	_set_words(_does, DOES.get(field.how, DOES_ONE if field.crops.size() == 1 else DOES_MIX))
	if not _is_time([zone_id, made_of, many, field.get("stand_in", ""), state.day]):
		return
	var seeds := Planting.seeds_in(state)
	for crop: String in rows:
		rows[crop].seeds = seeds.get(Things.CROPS[crop].seed, 0)
	for crop: String in rows:
		rows[crop].waits_for = "" if Seasons.can_plant_now(state, crop) else Seasons.NAMES[Seasons.next_for([crop], state.day)]
	var season := FieldNotes.season_words(state, field)
	_season.visible = season != ""
	_set_words(_season, season)
	var filling := Paddocks.growing(state, field)
	_fill_with = "" if season == "" or not filling.is_empty() else Paddocks.stand_in_for(state)
	_fill.visible = season != "" and (not filling.is_empty() or _fill_with != "")
	var says_on_it := JUST_WAIT if _fill_with == "" else FILL_IN % FieldNotes.name_of(_fill_with)
	if _fill.parts[0].words != says_on_it:
		_fill.parts = [{"words": says_on_it, "size": WORDS}]
	var gives := FieldNotes.gives_words(field, state)
	_gives.visible = gives != ""
	_set_words(_gives, gives)
	var trouble := FieldNotes.trouble(state, zone_id, seeds)
	_set_words(_trouble, trouble if trouble != "" else " ")


static func _set_words(label: PixelLabel, words: String) -> void:
	if label.text != words:
		label.text = words


# Anything, Leave it and + Crop, a row for each crop it grows, and under + Crop one for each it could.
func _make_grows(field: Dictionary, open: Array) -> void:
	chips = {}
	rows = {}
	for part in _grows.get_children():
		_grows.remove_child(part)
		part.queue_free()
	for each: Array in [[Paddocks.ANYTHING, ANYTHING], [Paddocks.LEAVE, LEAVE_IT]]:
		var chip := StorageApp.Chip.new(each[1], _set_grows.bind(each[0], []))
		chip.state = "on" if field.how == each[0] else "off"
		chips[each[0]] = chip
	var add := ChunkyButton.new([{"words": ADD_CROP, "size": WORDS}], func():
		_is_adding = not _is_adding
		refresh())
	add.pad = StorageApp.Chip.ROOM
	add.is_main = _is_adding
	chips["add"] = add
	_grows.add_child(Chunky.row(chips.values(), 4))
	for crop: String in field.crops:
		_add_row(crop, true)
	if _is_adding:
		for crop: String in open:
			if not crop in field.crops:
				_add_row(crop, false)


func _add_row(crop: String, is_in: bool) -> void:
	var row := CropRow.new(crop, is_in, _flip.bind(crop))
	rows[crop] = row
	_grows.add_child(row)


# What it grows, or will once what I last clicked arrives.
func _crops_now() -> Array:
	return (_sent[1] if _sent != null else _all()[zone_id].crops).duplicate()


# A crop in, or out if it's in. With none left it's back to Anything.
func _flip(crop: String) -> void:
	if not _all().has(zone_id):
		return
	var crops := _crops_now()
	if crop in crops:
		crops.erase(crop)
	else:
		crops.append(crop)
	_set_grows(Paddocks.ANYTHING if crops.is_empty() else Paddocks.CROPS, crops)


func _set_grows(how: String, crops: Array) -> void:
	if not _all().has(zone_id):
		return
	_sent = [how, crops]
	_sent_until = Time.get_ticks_msec() + SENT_FOR
	if how != Paddocks.CROPS:
		_is_adding = false
	ask.call("field", {"do": "grows", "id": zone_id, "how": how, "crops": ",".join(crops)})


func _hear_answer(action: String, why: String) -> void:
	if action == asks_for and why != "":
		_sent = null
	super(action, why)


# A crop, with how many seeds there are for it, and a cross to take it out of the field, or a plus to put it in.
class CropRow extends ChunkyButton:
	const ROOM := Vector2(6.0, 1.0)
	const GAP := 6.0
	const SEED_WORDS := "%d seeds"
	const ONE_SEED := "1 seed"
	const NO_SEEDS := "no seeds"
	const NONE := "none"

	var is_in := false
	var seeds := 0:
		set(value):
			if seeds != value:
				seeds = value
				queue_redraw()
	const FROM := "from %s"
	# When it's not its season, the next one it can go in, said in place of its seeds.
	var waits_for := "":
		set(value):
			if waits_for != value:
				waits_for = value
				queue_redraw()
	var _name := ""

	func _init(crop: String, already_in: bool, on_press: Callable) -> void:
		_name = Things.ITEMS[crop].name
		is_in = already_in
		# Only so line_size gives its height: _draw puts the rest in columns.
		super([{"icon": crop}], on_press)
		pad = ROOM

	func _fit() -> void:
		if is_inside_tree():
			custom_minimum_size = Vector2(0.0, ceilf(Brush.new(self).line_size(parts).y + pad.y * 2.0))
			queue_redraw()

	func _draw() -> void:
		var brush := Brush.new(self)
		brush.box(Rect2(Vector2.ZERO, size), ChunkyButton.LIT if is_hovered() else Brush.DARK, Brush.LIGHT if is_in else PlainLook.FAINT.darkened(0.35))
		brush.line(parts, pad.round())
		var ink := Brush.LIGHT if is_in else Chunky.FAINT
		var middle := size.y / 2.0
		var left := pad.x + brush.line_size(parts).x + GAP
		brush.words(_name, Vector2(left + Brush.words_size(_name, -1.0, ZonesSide.WORDS).x / 2.0, middle), ZonesSide.WORDS, ink)
		var sign_words := "x" if is_in else "+"
		var right := size.x - pad.x - Brush.words_size("x", -1.0, ZonesSide.WORDS).x / 2.0
		brush.words(sign_words, Vector2(right, middle), ZonesSide.WORDS, ink)
		var many := FROM % waits_for if waits_for != "" else NO_SEEDS if seeds <= 0 else ONE_SEED if seeds == 1 else SEED_WORDS % seeds
		var wide := Brush.words_size(many, -1.0, ZonesSide.WORDS).x
		# "Sweet potatoes" only leaves room for a word.
		var end := right - GAP * 3.0
		if end - wide < left + Brush.words_size(_name, -1.0, ZonesSide.WORDS).x + GAP:
			many = waits_for if waits_for != "" else NONE if seeds <= 0 else str(seeds)
			wide = Brush.words_size(many, -1.0, ZonesSide.WORDS).x
			end = right - GAP * 2.0
		brush.words(many, Vector2(end - wide / 2.0, middle), ZonesSide.WORDS, News.COLORS[News.WARNING] if (seeds <= 0 or waits_for != "") and is_in else Chunky.FAINT)
