class_name Opening
extends Control

# What comes after the title: me beside the highway, changing as I choose, and the way on. New land has Start, co-op has
# Host and Join, and Load has what's been saved.

signal host_pressed
signal join_pressed
signal carry_on_pressed(save: Dictionary)
signal rename_pressed(save: Dictionary)
signal delete_pressed(save: Dictionary)
signal back_pressed

const NEW := "new"
const LOAD := "load"
const COOP := "coop"
const ON_YOUR_OWN := "On your own is fine. Friends can join any time"

# Of the saves.
const WIDTH := 400.0
const PORT_WIDTH := 120.0
# In chunky pixels, from the right. That's clear of the music button in the corner.
const MARGIN := 18
# At once. There are buttons for the rest.
const MOST_SAVES := 4

var _stage: Stage
var _name := LineEdit.new()
var _address := LineEdit.new()
var _port := LineEdit.new()
# null for a saved game, where I'm whoever I was there.
var _creator: Creator = null
var _last_look: Dictionary
# Everything there is to fill in and press, down the right.
var _side: Control
var _list: VBoxContainer
var _build: PixelLabel
var _host: ChunkyButton
var _join: ChunkyButton


# stage is the picture behind, where I show. way is one of the three above. last_time is from Remembered.read(), saves from Session.saves() and skipped is how many more can't be opened.
func _init(stage: Stage, way: String, last_time: Dictionary, saves: Array, skipped: int) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage = stage
	_last_look = last_time.look
	_name.text = _last_look.name
	_name.max_length = Looks.NAME_LETTERS
	_name.placeholder_text = "Your name"
	_address.text = last_time.address
	_address.placeholder_text = "Join code or IP address"
	_port.text = last_time.port
	_port.placeholder_text = str(Session.PORT)
	_port.max_length = str(PcAddresses.HIGHEST_PORT).length()
	if way == LOAD:
		_side = _build_saves(saves, skipped)
	else:
		_creator = Creator.new(_stage.figure, _name, _last_look, _name.text == "", _build_join() if way == COOP else _build_start())
		_side = _creator
	_side.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_side.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_side.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_side)
	_build = Chunky.label("Version %s" % Session.version, Brush.WORDS - 2)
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


# A join code from Discord, waiting for a name.
func set_address(text: String) -> void:
	_address.text = text
	_show_next_step()


# What I typed for the port to host on.
func port() -> String:
	return _port.text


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
	return Chunky.stack([Chunky.row([_host, _port_row(), _back()]), Chunky.row([box, _join])])


func _port_row() -> Control:
	var box := Chunky.field(_port, PORT_WIDTH)
	box.tooltip_text = "Where your router lets friends in. The usual one is fine"
	var words := Chunky.label("Port")
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return Chunky.row([words, box])


func _build_saves(saves: Array, skipped: int) -> Control:
	var rows := []
	# Only if this PC has forgotten.
	if _name.text == "":
		rows.append(Chunky.field(_name, WIDTH))
	rows.append(Chunky.label("Carry on with", Chunky.TITLE))
	_list = Chunky.stack([], 8)
	rows.append(_list)
	_show_saves(saves, 0)
	if skipped > 0:
		rows.append(Chunky.paragraph("%d more can't be opened. They're damaged or from another version." % skipped, WIDTH, Brush.WORDS, Chunky.FAINT))
	if not saves.is_empty():
		rows.append(Chunky.paragraph("You host. Friends can join once you press Esc, then Invite friends.", WIDTH, Brush.WORDS, Chunky.FAINT))
	rows.append(_back() if saves.is_empty() else Chunky.row([_port_row(), _back()], 16))
	var sign_picture := TitlePicture.new()
	sign_picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return Chunky.stack([sign_picture, ChunkyPanel.new(rows, 16.0)], 16)


# Latest first, starting from this one.
func _show_saves(saves: Array, from: int) -> void:
	for row in _list.get_children():
		_list.remove_child(row)
		row.queue_free()
	var zone: int = Time.get_time_zone_from_system().bias
	_wear(saves[from] if from < saves.size() else {})
	for save in saves.slice(from, from + MOST_SAVES):
		var when := SavedWords.when(save.saved_at, Time.get_unix_time_from_system(), zone)
		var button := SaveButton.new(Session.name_of(save), "Day %d, $%d. %s" % [save.state.day, save.state.money, "An earlier morning" if save.is_earlier else when.left(1).to_upper() + when.substr(1)], look_in(save), is_same(save, saves[0]))
		button.tooltip_text = ("The last save can't be opened, so this is from before it. " if save.is_earlier else "") + "With %s" % ", ".join(save.state.people.keys())
		button.pressed.connect(carry_on_pressed.emit.bind(save))
		button.pointed_at.connect(_wear.bind(save))
		var rename := ChunkyButton.new([{"icon": "pencil"}], rename_pressed.emit.bind(save))
		rename.tooltip_text = "Rename"
		var delete := ChunkyButton.new([{"icon": "bin"}], delete_pressed.emit.bind(save))
		delete.tooltip_text = "Delete"
		_list.add_child(Chunky.row([button, rename, delete], 6))
	if saves.size() > MOST_SAVES:
		var newer := ChunkyButton.new([{"words": "Newer"}], func(): _show_saves.call_deferred(saves, from - MOST_SAVES))
		newer.disabled = from == 0
		var older := ChunkyButton.new([{"words": "Older"}], func(): _show_saves.call_deferred(saves, from + MOST_SAVES))
		older.disabled = from + MOST_SAVES >= saves.size()
		_list.add_child(Chunky.row([newer, older]))


# Beside the saves stands whoever I am in the one I'm pointing at.
func _wear(save: Dictionary) -> void:
	var look := {} if save.is_empty() else look_in(save)
	_stage.figure.wear(_last_look if look.is_empty() else look)


# Who I'd be carrying on in a save: as it kept me, with anything newer it never had from what I picked last. {} if this PC
# has never played it.
func look_in(save: Dictionary) -> Dictionary:
	var stored := Session.stored_look_in(save)
	return {} if stored.is_empty() else Looks.clean(Looks.fill_from(stored, _last_look))


func _back() -> ChunkyButton:
	var out := ChunkyButton.new([Creator.words("Back")], back_pressed.emit)
	out.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return out


# With something there, joining is the likely thing.
func _show_next_step() -> void:
	_join.is_main = _address.text.strip_edges() != ""
	_host.is_main = not _join.is_main


# The boxes that aren't on this screen would be left over.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for box in [_name, _address, _port]:
			if is_instance_valid(box) and box.get_parent() == null:
				box.free()
