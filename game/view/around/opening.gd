class_name Opening
extends Control

# What comes after the title: me beside the highway, who I'm playing as with Change, and the way on. New land has Start,
# co-op has Host and Join, and Load has what's been saved.

signal host_pressed
signal join_pressed
signal carry_on_pressed(save: Dictionary)
signal rename_pressed(save: Dictionary)
signal delete_pressed(save: Dictionary)
signal back_pressed
# For the Characters screen, to play as someone else or change them.
signal change_pressed

const NEW := "new"
const LOAD := "load"
const COOP := "coop"
const ON_YOUR_OWN := "On your own is fine. Friends can join any time"
const PLAYING_AS := "Playing as %s"
const NEW_HERE := "New here"
const IN_THIS_ONE := "%s's in this one"

# Of the saves.
const WIDTH := 400.0
const PORT_WIDTH := 120.0
# In chunky pixels, from the right. That's clear of the music button in the corner.
const MARGIN := 18
# At once. There are buttons for the rest.
const MOST_SAVES := 4

var _stage: Stage
var _address := LineEdit.new()
var _port := LineEdit.new()
# The one played as, as Characters keeps them, and the tokens of every character this PC can still play as.
var _character: Dictionary
var _mine: Array
# Everything there is to fill in and press, down the right.
var _side: Control
var _list: VBoxContainer
var _build: PixelLabel
var _host: ChunkyButton
var _join: ChunkyButton


# stage is the picture behind, where I show. way is one of the three above. last_time has the address and port to start
# with, as Remembered.read() gives them, saves are from Session.saves() and skipped is how many more can't be opened.
# character is the one played as, from Characters, and mine is the token of every character this PC can still play as.
func _init(stage: Stage, way: String, last_time: Dictionary, saves: Array, skipped: int, character: Dictionary, mine: Array) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage = stage
	_character = character
	_mine = mine
	_address.text = last_time.address
	_address.placeholder_text = "Join code or IP address"
	_port.text = last_time.port
	_port.placeholder_text = str(Session.PORT)
	_port.max_length = str(PcAddresses.HIGHEST_PORT).length()
	if way == LOAD:
		_side = _build_saves(saves, skipped)
	else:
		_stage.figure.wear(look())
		_side = ChunkyPanel.new([_playing_as(), _build_join() if way == COOP else _build_start()], 16.0)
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


# Before the box I'm typing in, which would only stop the typing.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		back_pressed.emit()


# The whole look of the one played as: name, body and first outfit.
func look() -> Dictionary:
	return Characters.look_of(_character)


func address() -> String:
	return _address.text


# A join code from Discord.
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


# My face, my name with Male or Female, and Change.
func _playing_as() -> Control:
	var mine := look()
	var who := ChunkyLine.new([{"picture": Faces.of(mine)}, {"words": PLAYING_AS % mine.name},
		{"picture": Creator.drawn(Creator.MALE if mine.gender == "male" else Creator.FEMALE)}])
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var change := ChunkyButton.new([Creator.words("Change")], change_pressed.emit)
	change.tooltip_text = "Play as someone else, or change your character"
	return Chunky.row([who, change], 16)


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
	var rows := [_playing_as()]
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
		var about := "%s, $%d. %s" % [Seasons.words(save.state.day), save.state.money, "An earlier morning" if save.is_earlier else when.left(1).to_upper() + when.substr(1)]
		var there := look_in(save)
		# New here goes first, on its own line, and who else of mine is in it only if there's room. The save's own line is
		# always whole.
		var new_here := _new_here(save) if there.is_empty() else ""
		var button := SaveButton.new(Session.name_of(save), about, look() if there.is_empty() else there, is_same(save, saves[0]), NEW_HERE + "." if new_here != "" else "", new_here)
		# Under the name I'll have there.
		var names: Array = save.state.people.keys() if there.is_empty() else People.swapped(save.state.people.keys(), _name_in(save, _character.get("token", "")), there.name)
		button.tooltip_text = ("The last save can't be opened, so this is from before it. " if save.is_earlier else "") + (new_here + " " if new_here != "" else "") + "%s, with %s" % [Seasons.in_full(save.state.day), ", ".join(names)]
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


# Beside the saves stands whoever I'd be in the one I'm pointing at: as I'd be there, or new there in my first outfit.
func _wear(save: Dictionary) -> void:
	var there := {} if save.is_empty() else look_in(save)
	_stage.figure.wear(look() if there.is_empty() else there)


# Who I'd be carrying on in a save: my body, with the clothes it kept for me and anything it never had from my first
# outfit, and the name I'll have there. {} if the one played as has never been there.
func look_in(save: Dictionary) -> Dictionary:
	var here := _name_in(save, _character.get("token", ""))
	var stored: Variant = save.state.people.get(here, {}).get("look")
	if not stored is Dictionary:
		return {}
	var mine := look()
	var out := Looks.fill_from(stored, mine)
	for field in Looks.BODY:
		out[field] = mine[field]
	# As the host works it out: my own name, unless someone else there has it. Nobody's asking for work as a save opens.
	out.name = People.name_back(save.state, here, mine.name)
	return Looks.clean(out)


# For a save the one played as has never been in: "New here.", and who else of mine is in it, if anyone. Only one I can
# still play as: a deleted character would be no help.
func _new_here(save: Dictionary) -> String:
	for token: String in _mine:
		var other := _name_in(save, token)
		if token != _character.get("token", "") and other != "":
			return "%s. %s." % [NEW_HERE, IN_THIS_ONE % other]
	return NEW_HERE + "."


# The name a character has in a save, or "" if they've never been there.
static func _name_in(save: Dictionary, token: String) -> String:
	var name: Variant = save.get("tokens", {}).find_key(token) if token != "" else null
	return name if name is String and save.state.people.has(name) else ""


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
		for box in [_address, _port]:
			if is_instance_valid(box) and box.get_parent() == null:
				box.free()
