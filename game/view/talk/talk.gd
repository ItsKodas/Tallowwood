class_name Talk
extends Control

# A conversation along the bottom of the screen. Whoever I'm talking to stands on the left and I'm on the right, each with
# their feelings on their face, and what's said is on a board between them. Only I can see it, and the day goes on.

signal finished
# A letter or two more was written, and who's saying it.
signal spoke(who: String)
signal turned
# A choice that does something, as well as being said.
signal chose(does: String)

const MARGIN := 12.0
const FACE := Vector2(214.0, 262.0)
const BOARD_HIGH := 148.0
const TAG_HIGH := 26.0
# Clear of a hand that's waving.
const TAG_IN := 84.0
const MOST_WIDE := 1120.0
# How much of them is behind the board's ends.
const OVERLAP := 34.0
const LETTERS_A_SECOND := 44.0
const STOPS_FOR := {".": 0.22, "!": 0.22, "?": 0.24, ",": 0.1}
const WORDS := Brush.WORDS + 4
# Where what's said starts on the board.
const SAYS_AT := Vector2(OVERLAP + 16.0, 26.0)
const QUIET := Color(0.56, 0.53, 0.66)
const RISES_IN := 0.22
const LEANS := 12.0
const PRACTICE := "Practice chat"

# Nothing comes of it, and it says so.
var is_practice := true
# How long to wait for me to pick something before it ends by itself, or 0 for as long as it takes.
var waits_for := 0.0
# There's something over the top of it to read first, so it goes no further and hears no keys.
var is_behind := false:
	set(value):
		is_behind = value
		_choices.visible = not value and _line.has("choices")
# Who the line before this one was from.
var said_last := ""
var _idle := 0.0
var _left: Array = []
var _line := {}
var _shown := 0.0
var _pause := 0.0
var _people := {}
var _other := ""
var _board := Control.new()
var _choices := Chunky.stack([], 6)
var _up := 0.0
var _last_letters := 0
var _names := {}


# my look and name, and lines as in Chats.
# other is how whoever I'm talking to looks, if they're not in Chats.CAST.
func _init(look: Dictionary, name: String, lines: Array, other := {}) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_left = lines.duplicate()
	for line in lines:
		if line.who != Chats.ME:
			_other = line.who
	_names = {Chats.ME: name, _other: _other}
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_board.draw.connect(_draw_board)
	# Turned a little towards each other.
	for one in [[_other, (other if not other.is_empty() else Chats.CAST[_other]).merged({"name": _other}), 0.42], [Chats.ME, look, -0.42]]:
		var portrait := Portrait.new(Portrait.BUST, FACE, one[2])
		portrait.size = FACE
		add_child(portrait)
		portrait.wear(one[1])
		portrait.figure.feel(Moods.PLAIN, true)
		_people[one[0]] = portrait
	# In front of them, so a hand that comes over it never covers the words.
	add_child(_board)
	add_child(_choices)
	_next()


# Someone's been renamed. It's never me while I'm in, as names only change on arriving, but if it were, lines would call me
# by the new name.
func renamed(from: String, to: String) -> void:
	if _names.get(Chats.ME) == from:
		_names[Chats.ME] = to


func _ready() -> void:
	get_window().size_changed.connect(_place)
	_place()


func _process(delta: float) -> void:
	_up = move_toward(_up, 1.0, delta / RISES_IN)
	# Nobody's clicked for a while, whatever's on.
	if not is_behind:
		_idle += delta
	if waits_for > 0.0 and _idle > waits_for:
		_idle = -INF
		finished.emit()
	if _line.has("says") and _shown < _line.says.length():
		_pause -= delta
		if _pause <= 0.0:
			_shown = minf(_shown + LETTERS_A_SECOND * delta, _line.says.length())
			var letters := int(_shown)
			if letters != _last_letters:
				var last: String = _line.says[letters - 1]
				if letters < _line.says.length():
					_pause = STOPS_FOR.get(last, 0.0)
				if letters / 3 != _last_letters / 3 and last != " ":
					spoke.emit(_line.who)
				_last_letters = letters
	for who in _people:
		_people[who].figure.is_talking = who == _line.get("who") and _is_writing() and _pause <= 0.0
	_place()


func _is_writing() -> bool:
	return _line.has("says") and _shown < _line.says.length()


func _place() -> void:
	if not is_inside_tree():
		return
	var wide := minf(size.x - MARGIN * 2.0, MOST_WIDE)
	var left := roundf((size.x - wide) / 2.0)
	var gone := (1.0 - ease(_up, 0.35)) * (FACE.y + MARGIN)
	var speaker: String = _line.get("who", "")
	for who in _people:
		var is_speaking: bool = who == speaker
		var x := left if who == _other else left + wide - FACE.x
		var face: Portrait = _people[who]
		var wanted := Vector2(x, size.y - FACE.y + gone + (0.0 if is_speaking else LEANS))
		face.position = wanted if face.position == Vector2.ZERO or _up < 1.0 else face.position.lerp(wanted, 0.25)
		face.modulate = face.modulate.lerp(Color.WHITE if is_speaking else QUIET, 0.2)
	_board.position = Vector2(left + FACE.x - OVERLAP, size.y - BOARD_HIGH - MARGIN + gone)
	_board.size = Vector2(wide - (FACE.x - OVERLAP) * 2.0, BOARD_HIGH)
	_board.queue_redraw()
	_choices.position = (_board.position + Vector2(OVERLAP + 14.0, (BOARD_HIGH - _choices.size.y) / 2.0)).round()
	_choices.size.x = _board.size.x - (OVERLAP + 14.0) * 2.0


# With whoever's name is on it.
func top_of_board() -> float:
	return _board.position.y - TAG_HIGH


func _draw_board() -> void:
	var brush := Brush.new(_board)
	brush.box(Rect2(Vector2.ZERO, _board.size))
	var is_mine: bool = _line.get("who") == Chats.ME
	var name: String = _names.get(_line.get("who", ""), "")
	var tag := Brush.words_size(name, -1.0, Brush.WORDS + 1).ceil() + Vector2(24.0, 12.0)
	var at := Vector2(_board.size.x - tag.x - TAG_IN if is_mine else TAG_IN, -tag.y * 0.62)
	brush.box(Rect2(at, tag), PlainLook.HIGHLIGHT, Brush.DARK)
	brush.words(name, at + tag / 2.0, Brush.WORDS + 1, Brush.DARK)
	# Nobody's really here yet, so it can't be mistaken for a sale.
	if is_practice:
		brush.words(PRACTICE, Vector2(_board.size.x / 2.0, 15.0), Brush.WORDS - 1, PlainLook.FAINT)
	if not _line.has("says"):
		return
	# The whole of it is laid out first, so a word never starts on one line and jumps to the next.
	_write(_line.says, int(_shown), SAYS_AT, _board.size.x - SAYS_AT.x * 2.0)
	if not _is_writing():
		var parts := [Keys.part("use_facing"), {"words": "Next" if not _left.is_empty() else "See ya"}]
		var small := brush.line_size(parts)
		brush.line(parts, _board.size - small - Vector2(OVERLAP + 6.0, 12.0))


func _write(text: String, letters: int, at: Vector2, width: float) -> void:
	var so_far := 0
	var y := at.y
	for line in wrapped(text, width):
		Brush.write(_board, line.left(letters - so_far), Vector2(at.x, y + Brush.line_up(WORDS)), Brush.LIGHT, WORDS)
		so_far += line.length() + 1
		if so_far >= letters:
			return
		y += line_high()


# What's said, a line at a time, each no wider than width unless one word is.
static func wrapped(text: String, width: float) -> Array[String]:
	var out: Array[String] = []
	var line := ""
	for word in text.split(" "):
		if line != "" and Brush.words_size(line + " " + word, -1.0, WORDS).x > width:
			out.append(line)
			line = word
		else:
			line = word if line == "" else line + " " + word
	out.append(line)
	return out


# From the top of one line of what's said to the next.
static func line_high() -> float:
	return Brush.words_size("A", -1.0, WORDS).y + 5.0


# Finishes what's being said, or goes on to what's next.
func go_on() -> void:
	_idle = 0.0
	if _is_writing():
		_shown = _line.says.length()
		_last_letters = int(_shown)
	elif not _line.has("choices"):
		_next()


func _next() -> void:
	if _left.is_empty():
		finished.emit()
		return
	said_last = _line.get("who", "")
	_line = _left.pop_front().duplicate()
	_shown = 0.0
	_last_letters = 0
	_pause = 0.0
	for button in _choices.get_children():
		_choices.remove_child(button)
		button.queue_free()
	_choices.visible = _line.has("choices")
	if _line.has("choices"):
		for choice in _line.choices:
			var button := ChunkyButton.new([{"words": choice.says}], _pick.bind(choice))
			# I try it on before I say it.
			button.mouse_entered.connect(func(): _people[Chats.ME].figure.feel(choice.mood))
			button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			_choices.add_child(button)
		_people[Chats.ME].figure.feel("thinking")
	else:
		_line.says = _line.says.replace("{me}", _names[Chats.ME])
		_people[_line.who].figure.feel(_line.mood)
	turned.emit()


# What's being said now: {who, mood, says}, or {who, choices}.
func line_now() -> Dictionary:
	return _line


func _pick(choice: Dictionary) -> void:
	_idle = 0.0
	if choice.has("does"):
		chose.emit(choice.does)
	_left = [{"who": Chats.ME, "mood": choice.mood, "says": choice.says}] + choice.then + _left
	_next()


func _gui_input(event: InputEvent) -> void:
	if is_behind:
		accept_event()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT or _goes_on(event):
		go_on()
	accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if is_behind:
		return
	if _goes_on(event):
		go_on()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("stop"):
		finished.emit()
		get_viewport().set_input_as_handled()


# Use ahead or Use facing, on a key or a mouse button.
static func _goes_on(event: InputEvent) -> bool:
	return event.is_action_pressed("use_ahead") or event.is_action_pressed("use_facing")
