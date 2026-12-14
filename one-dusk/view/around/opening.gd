class_name Opening
extends Control

# What comes after the title: me at the stop at dusk, changing as I choose, and the way on. A new game has Start, co-op
# has Host and Join, and a saved game has its days.

signal host_pressed
signal join_pressed
signal carry_on_pressed(evening: int, day: int)
signal back_pressed

const NEW := "new"
const LOAD := "load"
const COOP := "coop"
const ON_YOUR_OWN := "Playing on your own is fine. Friends can join too, until you start practice or day 1."

const WIDTH := 372.0
const MARGIN := 30
# Where I stand, and where the camera looks so I'm in the clear, to the right.
const STANDS := Vector2(12.0, 11.0)
const LOOKS_AT := Vector2(13.5, 12.5)
const FACING := -PI / 4.0
# A lamp in front of me, so my colors look the way they do by day.
const LAMP_AT := Vector3(0.9, 1.7, -0.9)
const HATS := {"none": "No hat", "cap": "Cap", "beanie": "Beanie", "bucket": "Bucket hat", "straw": "Straw hat"}
# Latest first. There are never more than a handful that matter.
const MOST_DAYS := 5
const MOST_SKIPPED := 3

var _person := Person.new()
var _name := LineEdit.new()
var _address := LineEdit.new()
# {field: {choice: its button}}.
var _choices := {}
var _host: ChunkyButton
var _join: ChunkyButton


# way is one of the three above. last_time is from Remembered.read(), days from Session.saved_days() and skipped from Session.skipped_days.
func _init(way: String, last_time: Dictionary, days: Array, skipped: Array) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name.text = last_time.look.name
	_name.max_length = Looks.NAME_LETTERS
	_name.placeholder_text = "Your name"
	_address.text = last_time.address
	_address.placeholder_text = "The host's address"
	_address.text_submitted.connect(func(_text): join_pressed.emit())
	_address.text_changed.connect(func(_text): _show_next_step())
	_build_buttons()
	var me := _build_me(last_time.look, way)
	var name_box := Chunky.field(_name, WIDTH)
	var rows := [TitlePicture.new(), Chunky.stack([name_box, me], 12)]
	if way == LOAD:
		# I'm whoever I was last time, unless this PC has forgotten.
		me.hide()
		name_box.visible = _name.text == ""
		rows[1].visible = name_box.visible
		rows.append(_build_days(days, skipped))
	var side := Chunky.stack(rows, 20)
	side.position = Vector2(MARGIN, MARGIN)
	add_child(side)
	var build := Chunky.label("Build %s" % Session.version, Brush.WORDS - 2, Chunky.FAINT)
	build.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 10)
	build.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	build.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(build)
	_show_next_step()


func _ready() -> void:
	_dress()
	_person.stand_at(STANDS, FACING, 0.0)
	var lamp := OmniLight3D.new()
	lamp.position = LAMP_AT
	lamp.omni_range = 2.6
	lamp.light_energy = 1.6
	_person.add_child(lamp)
	if _name.text == "" and _name.is_visible_in_tree():
		_name.grab_focus()


# Before the box I'm typing in, which would only stop the typing.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		back_pressed.emit()


# Me, to put in the world. Whoever makes this screen does that, and takes me out again.
func person() -> Person:
	return _person


func look() -> Dictionary:
	var out := {"name": _name.text.strip_edges()}
	for field in _choices:
		for choice in _choices[field]:
			if _choices[field][choice].button_pressed:
				out[field] = choice
	return out


func address() -> String:
	return _address.text


func _build_buttons() -> void:
	_host = ChunkyButton.new([{"icon": "flame"}, {"words": "Host"}], host_pressed.emit)
	_host.tooltip_text = "Friends join you"
	_join = ChunkyButton.new([{"icon": "ute"}, {"words": "Join"}], join_pressed.emit)


func _build_me(look_now: Dictionary, way: String) -> Control:
	var rows := [
		_choose("color", look_now, func(color): return [{"picture": Faces.shirt(color)}], func(color): return color.capitalize()),
		_choose("hat", look_now, func(hat): return [{"picture": Faces.of({"color": look_now.color, "hat": hat})}], func(hat): return HATS[hat]),
		_choose("pronoun", look_now, func(word): return [{"words": word}], func(word): return "Call me %s" % word),
	]
	# The address is still there for a new game, out of sight, so it's kept for next time.
	var box := Chunky.field(_address, 0.0)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var together := Chunky.row([_host, Chunky.label("or"), box, _join])
	together.visible = way == COOP
	rows.append(together)
	if way == NEW:
		rows.append(Chunky.row([ChunkyButton.new([{"icon": "flame"}, {"words": "Start"}], host_pressed.emit, true), _back()]))
		rows.append(Chunky.paragraph(ON_YOUR_OWN, WIDTH, Brush.WORDS, Chunky.FAINT))
	else:
		rows.append(_back())
	var out := Chunky.stack(rows, 12)
	out.custom_minimum_size.x = WIDTH
	return out


# One button for each choice, with what it is in words under the mouse.
func _choose(field: String, look_now: Dictionary, shows: Callable, says: Callable) -> Control:
	var group := ButtonGroup.new()
	_choices[field] = {}
	for choice in Looks.CHOICES[field]:
		var button := ChunkyButton.new(shows.call(choice))
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = choice == look_now[field]
		button.tooltip_text = says.call(choice)
		button.toggled.connect(func(is_on): if is_on: _dress())
		_choices[field][choice] = button
	return Chunky.row(_choices[field].values(), 4)


func _build_days(days: Array, skipped: Array) -> Control:
	var rows := [Chunky.label("Carry on from", Chunky.TITLE)]
	var zone: int = Time.get_time_zone_from_system().bias
	for day in days.slice(0, MOST_DAYS):
		var when := SavedWords.when(day.saved_at, Time.get_unix_time_from_system(), zone)
		var button := ChunkyButton.new([{"words": "%s  (%s)" % [SavedWords.day(day), when]}], carry_on_pressed.emit.bind(day.evening, day.day), rows.size() == 1)
		button.tooltip_text = "With %s" % PlainList.of(day.players)
		rows.append(button)
	for day in skipped.slice(0, MOST_SKIPPED):
		rows.append(Chunky.label(SavedWords.skipped(day), Brush.WORDS, Chunky.FAINT))
	if not days.is_empty():
		rows.append(Chunky.paragraph("You host. The same friends join you as before.", WIDTH, Brush.WORDS, Chunky.FAINT))
	rows.append(_back())
	return Chunky.stack(rows, 10)


func _back() -> ChunkyButton:
	var out := ChunkyButton.new([{"words": "Back"}], back_pressed.emit)
	out.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return out


# With an address there, joining is the likely thing.
func _show_next_step() -> void:
	_join.is_main = _address.text.strip_edges() != ""
	_host.is_main = not _join.is_main


func _dress() -> void:
	var now := look()
	if not now.has_all(Looks.CHOICES.keys()):
		return
	_person.wear(PlainLook.PEOPLE[now.color], now.hat)
	for hat in _choices.hat:
		_choices.hat[hat].parts = [{"picture": Faces.of({"color": now.color, "hat": hat})}]
