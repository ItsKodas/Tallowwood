class_name Opening
extends Control

# What comes after the title: me beside the highway, changing as I choose, and the way on. A new game has Start, co-op
# has Host and Join, and a saved game has its days.

signal host_pressed
signal join_pressed
signal carry_on_pressed(evening: int, day: int)
signal back_pressed

const NEW := "new"
const LOAD := "load"
const COOP := "coop"
const ON_YOUR_OWN := "On your own is fine. Friends can join until practice or day 1"

# Of the days, when it's a saved game.
const WIDTH := 400.0
# In chunky pixels, from the right. That's clear of the music button in the corner.
const MARGIN := 18
# Latest first. There are never more than a handful that matter.
const MOST_DAYS := 5
const MOST_SKIPPED := 3

var _stage: Stage
var _name := LineEdit.new()
var _address := LineEdit.new()
# null for a saved game, where I'm whoever I was.
var _creator: Creator = null
var _last_look: Dictionary
# Everything there is to fill in and press, down the right.
var _side: Control
var _build: PixelLabel
var _host: ChunkyButton
var _join: ChunkyButton


# stage is the picture behind, where I show. way is one of the three above. last_time is from Remembered.read(), days from Session.saved_days() and skipped from Session.skipped_days.
func _init(stage: Stage, way: String, last_time: Dictionary, days: Array, skipped: Array) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage = stage
	_last_look = last_time.look
	_name.text = _last_look.name
	_name.max_length = Looks.NAME_LETTERS
	_name.placeholder_text = "Your name"
	_address.text = last_time.address
	_address.placeholder_text = "Host's address"
	if way == LOAD:
		# Whoever I was on the latest day, which is who I'll be again.
		var then: Dictionary = {} if days.is_empty() else days[0].get("my_look", {})
		_stage.figure.wear(_last_look if then.is_empty() else then)
		_side = _build_days(days, skipped)
	else:
		_creator = Creator.new(_stage.figure, _name, _last_look, _name.text == "", _build_join() if way == COOP else _build_start())
		_side = _creator
	_side.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_side.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_side.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_side)
	_build = Chunky.label("Build %s" % Session.version, Brush.WORDS - 2)
	_build.is_edged = true
	_build.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 10)
	_build.grow_vertical = Control.GROW_DIRECTION_BEGIN
	# No bigger than its words, even after they've been bigger.
	_build.offset_top = _build.offset_bottom
	_build.offset_right = _build.offset_left
	add_child(_build)


func _ready() -> void:
	_side.item_rect_changed.connect(_make_room)
	get_window().size_changed.connect(_fit)
	_fit()
	if _name.text == "" and _name.is_visible_in_tree():
		_name.grab_focus()


# Before the box I'm typing in, which would only stop the typing.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		back_pressed.emit()


func look() -> Dictionary:
	var out := _last_look.duplicate() if _creator == null else _creator.look.duplicate()
	out.name = _name.text.strip_edges()
	return out


func address() -> String:
	return _address.text


func _fit() -> void:
	var margin := -MARGIN * Pixels.of(self)
	_side.offset_left = margin
	_side.offset_right = margin
	_make_room()


func _make_room() -> void:
	_stage.stand_beside(_side)
	_build.visible = not _stage.buttons_at().grow(4.0).intersects(_build.get_global_rect()) and not _side.get_global_rect().intersects(_build.get_global_rect())


func _build_start() -> Control:
	var start := ChunkyButton.new([{"icon": "flame"}, Creator.words("Start")], host_pressed.emit, true)
	start.tooltip_text = ON_YOUR_OWN
	return Chunky.row([start, _back()])


func _build_join() -> Control:
	_address.text_submitted.connect(func(_text): join_pressed.emit())
	_address.text_changed.connect(func(_text): _show_next_step())
	_host = ChunkyButton.new([{"icon": "flame"}, Creator.words("Host")], host_pressed.emit)
	_host.tooltip_text = "Friends join you"
	_join = ChunkyButton.new([{"icon": "ute"}, Creator.words("Join")], join_pressed.emit)
	_show_next_step()
	var box := Chunky.field(_address, 0.0, Brush.AS_ICONS)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return Chunky.row([_host, box, _join, _back()])


func _build_days(days: Array, skipped: Array) -> Control:
	var rows := []
	# Only if this PC has forgotten.
	if _name.text == "":
		rows.append(Chunky.field(_name, WIDTH))
	rows.append(Chunky.label("Carry on from", Chunky.TITLE))
	var zone: int = Time.get_time_zone_from_system().bias
	for day in days.slice(0, MOST_DAYS):
		var when := SavedWords.when(day.saved_at, Time.get_unix_time_from_system(), zone)
		var button := ChunkyButton.new([{"words": "%s  (%s)" % [SavedWords.day(day), when]}], carry_on_pressed.emit.bind(day.evening, day.day), day == days[0])
		button.tooltip_text = "With %s" % PlainList.of(day.players)
		rows.append(button)
	for day in skipped.slice(0, MOST_SKIPPED):
		rows.append(Chunky.paragraph(SavedWords.skipped(day), WIDTH, Brush.WORDS, Chunky.FAINT))
	if not days.is_empty():
		rows.append(Chunky.paragraph("You host. The same friends join you as before.", WIDTH, Brush.WORDS, Chunky.FAINT))
	var back := ChunkyButton.new([{"words": "Back"}], back_pressed.emit)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rows.append(back)
	var sign_picture := TitlePicture.new()
	sign_picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return Chunky.stack([sign_picture, ChunkyPanel.new(rows, 16.0)], 16)


func _back() -> ChunkyButton:
	var out := ChunkyButton.new([Creator.words("Back")], back_pressed.emit)
	out.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return out


# With an address there, joining is the likely thing.
func _show_next_step() -> void:
	_join.is_main = _address.text.strip_edges() != ""
	_host.is_main = not _join.is_main


# The boxes that aren't on this screen would be left over.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for box in [_name, _address]:
			if is_instance_valid(box) and box.get_parent() == null:
				box.free()
