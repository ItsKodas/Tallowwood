class_name CharactersScreen
extends Control

# Everyone I can play as, down the right, with whoever I'm pointing at beside the highway: make one, change one, delete
# one, and pick the one I play. The maker opens in here too, and straight away for someone who has to make one first.

signal left(played: bool)
# Only when it opened straight into the maker: Done saved them and they're the one played as now.
signal made
signal cancelled

const TITLE := "Your characters"
const PLAYING_AS := "Playing as"
const NEW := "New character"
const NEWER := "These characters were made by a newer version."
const LOST := "Some characters couldn't be read."
const NAME_FIRST := "Choose a name first"
# Name, name, he or she, him or her.
const DELETE := "Delete %s? %s stays in the saves %s's played, but you can't play %s there again."
const CANT_SAVE := "Your characters couldn't be saved. Is there room on the disk?"
# While a friend's Join waits for me to finish here: under the title in the list, and beside Done in the maker.
const JOIN_WAITS := "Joining once you press Play as or Back."
const JOIN_WAITS_SHORT := "A Join is waiting."
# Of the rows, and of the lines that wrap beside them.
const WIDTH := 430.0

# Folders whose lost characters have been told about. It's said once, until the game closes.
static var _said_lost := {}

var _stage: Stage
var _folder: String
var _makes_first: bool
var _done_words: String
var _ask: Callable
# As Characters.read gives it.
var _data: Dictionary
# The id of the one picked in the list, or "" with nobody.
var _chosen := ""
var _tells_lost := false
# Down the right: the list, or the maker.
var _side: Control
# {id: its Row}.
var _rows := {}
# Each null when it isn't there.
var _new_button: ChunkyButton
var _play: ChunkyButton
var _change: ChunkyButton
var _delete: ChunkyButton
var _back: ChunkyButton
# While the maker is open.
var _creator: Creator
var _name: LineEdit
var _done: ChunkyButton
var _cancel: ChunkyButton
# Who the maker is changing, or "" for someone new.
var _changing := ""
# Whether a friend's Join is waiting for me to finish here. Around says, every frame.
var join_waits := false:
	set(value):
		join_waits = value
		if is_instance_valid(_join_line):
			_join_line.visible = value
# The words saying so, in the list or the maker, and only seen while it waits.
var _join_line: Control


# stage is the picture behind. makes_first opens straight into the maker for someone new, whose Done says done_words.
# ask is how to put a question, as Notice.say does.
func _init(stage: Stage, folder: String, makes_first: bool, done_words: String, ask: Callable) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage = stage
	_folder = folder
	_makes_first = makes_first
	_done_words = done_words
	_ask = ask
	_read()
	_tells_lost = _data.lost and not _said_lost.has(folder)
	if makes_first:
		_open_maker("")
	else:
		_show_list()


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit()
	_type_a_name()


# Before the box I'm typing in, which would only stop the typing.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _creator != null:
			_cancel_maker()
		else:
			left.emit(false)


# Whoever's left standing there is shown again by whatever comes next.
func _exit_tree() -> void:
	_stage.figure.visible = true


func _read() -> void:
	_data = Characters.read(_folder)
	_chosen = _data.playing


func _find(id: String) -> Dictionary:
	for character: Dictionary in _data.characters:
		if character.id == id:
			return character
	return {}


# Puts this down the right, in place of what was there.
func _put(side: Control) -> void:
	if _side != null:
		remove_child(_side)
		_side.queue_free()
	_side = side
	_side.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_side.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_side.grow_vertical = Control.GROW_DIRECTION_BOTH
	_side.item_rect_changed.connect(_make_room)
	add_child(_side)
	if is_inside_tree():
		_fit()
		_type_a_name()


func _fit() -> void:
	var margin := -Opening.MARGIN * Pixels.of(self)
	_side.offset_left = margin
	_side.offset_right = margin
	_make_room()


func _make_room() -> void:
	_stage.stand_beside(_side)


# Someone new starts with their name.
func _type_a_name() -> void:
	if _creator != null and _changing == "" and _name.is_visible_in_tree():
		_name.grab_focus()


func _show_list() -> void:
	_creator = null
	_name = null
	_done = null
	_cancel = null
	_rows.clear()
	var lines: Array = [Chunky.label(TITLE, Chunky.TITLE)]
	if _tells_lost:
		_said_lost[_folder] = true
		Characters.said_lost(_folder)
		lines.append(Chunky.paragraph(LOST, WIDTH, Brush.WORDS, Chunky.FAINT))
	_join_line = Chunky.paragraph(JOIN_WAITS, WIDTH, Brush.WORDS, Chunky.FAINT)
	_join_line.visible = join_waits
	lines.append(_join_line)
	if _data.is_newer:
		lines.append(Chunky.paragraph(NEWER, WIDTH, Brush.WORDS, Chunky.FAINT))
	var list := Chunky.stack([], 6)
	for character: Dictionary in _data.characters:
		var row := Row.new(Characters.look_of(character), PLAYING_AS if character.id == _data.playing else "")
		row.pressed.connect(_choose.bind(character.id))
		row.mouse_entered.connect(_wear.bind(character))
		row.mouse_exited.connect(_wear_chosen)
		_rows[character.id] = row
		list.add_child(row)
	lines.append(list)
	var can_change: bool = not _data.is_newer
	_new_button = null
	if can_change and _data.characters.size() < Characters.MOST:
		_new_button = ChunkyButton.new([{"icon": "plus"}, Creator.words(NEW)], _open_maker.bind(""))
		lines.append(_new_button)
	_play = ChunkyButton.new([Creator.words("Play as")], _play_as, true)
	var buttons: Array = [_play]
	_change = null
	_delete = null
	if can_change:
		_change = ChunkyButton.new([{"icon": "pencil"}, Creator.words("Change")], _change_chosen)
		_change.tooltip_text = "Change the name and looks"
		_delete = ChunkyButton.new([{"icon": "bin"}], _ask_to_delete)
		_delete.tooltip_text = "Delete"
		buttons += [_change, _delete]
	_back = ChunkyButton.new([Creator.words("Back")], left.emit.bind(false))
	lines.append(Chunky.row(buttons + [_back], 8))
	_put(ChunkyPanel.new(lines, 16.0))
	_choose(_chosen)


# Picked in the list, but not played as until Play as.
func _choose(id: String) -> void:
	_chosen = id
	for each: String in _rows:
		_rows[each].is_chosen = each == id
	for button: ChunkyButton in [_play, _change, _delete]:
		if button != null:
			button.disabled = id == ""
	_wear_chosen()


func _wear(character: Dictionary) -> void:
	_stage.figure.visible = true
	_stage.figure.wear(Characters.look_of(character))


# With nobody left, nobody stands there.
func _wear_chosen() -> void:
	if _creator != null:
		return
	var character := _find(_chosen)
	if character.is_empty():
		_stage.figure.visible = false
	else:
		_wear(character)


func _change_chosen() -> void:
	if _chosen != "":
		_open_maker(_chosen)


func _play_as() -> void:
	if _chosen == "":
		return
	if Characters.play_as(_folder, _chosen) != OK:
		_ask.call(CANT_SAVE, {"OK": func(): pass}, -1)
		return
	left.emit(true)


# He or she, as their look says, since nobody is "they" here.
func _ask_to_delete() -> void:
	var character := _find(_chosen)
	if character.is_empty():
		return
	var is_female: bool = Characters.look_of(character).gender == "female"
	var words := DELETE % [character.name, character.name, "she" if is_female else "he", "her" if is_female else "him"]
	_ask.call(words, {"Keep": func(): pass, "Delete": _remove.bind(character.id)}, 0)


func _remove(id: String) -> void:
	if Characters.remove(_folder, id) != OK:
		_ask.call(CANT_SAVE, {"OK": func(): pass}, -1)
	_read()
	_show_list()


# For someone new with id "", else for that one.
func _open_maker(id: String) -> void:
	var character := _find(id)
	if id != "" and character.is_empty():
		return
	_changing = id
	_name = LineEdit.new()
	_name.max_length = Looks.NAME_LETTERS
	_name.placeholder_text = "Your name"
	_name.text = character.get("name", "")
	_name.text_submitted.connect(func(_text): _finish())
	var starts_as := Looks.surprise(Looks.CHOICES.gender.pick_random()) if character.is_empty() else Characters.look_of(character)
	var says := _done_words if _makes_first else "Done"
	_done = ChunkyButton.new([Creator.words(says)], _finish, true)
	_cancel = ChunkyButton.new([Creator.words("Cancel")], _cancel_maker)
	var ends: Array = [_done, _cancel]
	# Someone sent straight here might have lost the ones they had, and is told so once, beside Done, where there's room.
	if _makes_first and _tells_lost:
		_said_lost[_folder] = true
		Characters.said_lost(_folder)
		var lost := Chunky.label(LOST, Brush.WORDS, Chunky.FAINT)
		lost.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ends.append(lost)
	_join_line = Chunky.label(JOIN_WAITS_SHORT, Brush.WORDS, Chunky.FAINT)
	_join_line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_join_line.visible = join_waits
	ends.append(_join_line)
	_stage.figure.visible = true
	_creator = Creator.new(_stage.figure, _name, starts_as, character.is_empty(), Chunky.row(ends, 8))
	_rows.clear()
	_new_button = null
	_play = null
	_change = null
	_delete = null
	_back = null
	_put(_creator)


# Done: saved, or a word about why not, and the maker stays.
func _finish() -> void:
	if not Creator.has_name(_name):
		_ask.call(NAME_FIRST, {"OK": func(): pass}, -1)
		return
	var id := _changing
	if id == "":
		var character := Characters.add(_folder, _name.text, _creator.look)
		if character.is_empty():
			_ask.call(CANT_SAVE, {"OK": func(): pass}, -1)
			return
		id = character.id
		# Made now, so pressing Done again changes them rather than making another.
		_changing = id
	elif Characters.change(_folder, id, _name.text, _creator.look) != OK:
		_ask.call(CANT_SAVE, {"OK": func(): pass}, -1)
		return
	if _makes_first:
		if Characters.play_as(_folder, id) != OK:
			_ask.call(CANT_SAVE, {"OK": func(): pass}, -1)
			return
		made.emit()
		return
	_read()
	_chosen = id
	_show_list()


func _cancel_maker() -> void:
	if _makes_first:
		cancelled.emit()
		return
	_show_list()


# One character: their face, their name with Male or Female, and under the name whether they're the one played as.
class Row extends BaseButton:
	const PAD := Vector2(8.0, 6.0)
	const BETWEEN := 10.0
	# Between the name and the line under it.
	const LINES := 6.0
	const SMALL := Brush.WORDS - 2

	var about: String
	var is_chosen := false:
		set(value):
			is_chosen = value
			queue_redraw()

	var _name: String
	var _face: Texture2D
	var _gender: Texture2D


	# look is theirs, with the name. about is the faint line under the name, or "".
	func _init(look: Dictionary, says: String) -> void:
		_name = look.name
		about = says
		_face = Faces.of(look)
		_gender = Creator.drawn(Creator.MALE if look.gender == "male" else Creator.FEMALE)
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		set_notify_transform(true)
		for changed in [mouse_entered, mouse_exited, button_down, button_up, resized]:
			changed.connect(queue_redraw)


	func _ready() -> void:
		get_window().size_changed.connect(_fit)
		_fit()


	# Every row is as tall as one with a line under the name, so they all line up.
	func _fit() -> void:
		var each := Pixels.of(self)
		var high := maxf(_face.get_height() * each, _words_high()) + PAD.y * 2.0
		custom_minimum_size = Vector2(CharactersScreen.WIDTH, high).ceil()
		queue_redraw()


	# The name with Male or Female, then the line under it.
	func _words_high() -> float:
		return _name_line().y + LINES + Brush.capital(SMALL)


	func _name_line() -> Vector2:
		return Brush.new(self).line_size([{"words": _name}, {"picture": _gender}])


	# How wide the name can be before it's cut short.
	func name_room() -> float:
		var each := Pixels.of(self)
		return size.x - PAD.x * 2.0 - _face.get_width() * each - BETWEEN - _gender.get_width() * each - Brush.BETWEEN


	func _draw() -> void:
		var brush := Brush.new(self)
		var fill := PlainLook.HIGHLIGHT if is_chosen else Brush.DARK
		if is_hovered():
			fill = fill.lightened(0.2) if is_chosen else ChunkyButton.LIT
		brush.box(Rect2(Vector2.ZERO, size), fill)
		var ink := Brush.DARK if is_chosen else Brush.LIGHT
		var face := _face.get_size() * brush.each
		brush.picture(_face, Vector2(PAD.x, (size.y - face.y) / 2.0).round())
		var x := PAD.x + face.x + BETWEEN
		var top := ((size.y - _words_high()) / 2.0)
		brush.line([{"words": Brush.trimmed(_name, name_room())}, {"picture": _gender}], Vector2(x, top).round(), ink)
		if about != "":
			Brush.write(self, about, Vector2(x, top + _words_high()).round(), ink if is_chosen else Chunky.FAINT, SMALL)


	func _notification(what: int) -> void:
		if what == NOTIFICATION_TRANSFORM_CHANGED:
			queue_redraw()
