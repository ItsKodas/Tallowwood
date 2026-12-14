class_name Questions
extends ChunkyPanel

# The questions after the evening, one at a time. Going back is fine until it's sent. What's been answered so far stays
# here, so dropping out halfway loses nothing.

const WIDTH := 520.0
const HIGH := 190.0
const REMEMBER := "What do you remember from tonight?"
const DEPENDED_ON := "Who did tonight depend on most?"
const WHAT_THEY_DID := "What did %s do?"
const NOTHING_TO_DO := "Did you spend time with nothing to do?"
const CHOICES := {"no": "No", "a bit": "A bit", "a lot": "A lot"}
const CAN_READ := "%s can read these afterwards, and they have your name on them."
const I_CAN_READ := "You can read everyone's afterwards."

# Like PrivateAnswers.ANSWERS, with only what's been answered.
var answers := {"remember": "", "what_they_did": ""}
var page := 0

var _body := Chunky.stack([], 12)


func _init() -> void:
	super([_body], 20.0)
	_body.custom_minimum_size = Vector2(WIDTH, HIGH)
	_show_page()


# Nobody did anything, so there's nothing to ask about them.
func pages() -> Array:
	var what_they_did := [] if answers.get("depended_on", "") == "" else [_ask_what_they_did]
	return [_before, _ask_remember, _ask_depended_on] + what_they_did + [_ask_nothing_to_do]


func _go(by: int) -> void:
	page = clampi(page + by, 0, pages().size() - 1)
	_show_page()


func _show_page() -> void:
	for row in _body.get_children():
		_body.remove_child(row)
		row.queue_free()
	pages()[page].call()


func _before() -> void:
	var host := Session.host_name()
	_fill("A few quick questions", [
		Chunky.paragraph("They're about tonight, and only take a minute.", WIDTH),
		Chunky.paragraph(I_CAN_READ if Session.is_host() else CAN_READ % host, WIDTH),
	], true)


func _ask_remember() -> void:
	_fill(REMEMBER, [_writing("remember")], true)


func _ask_depended_on() -> void:
	var group := ButtonGroup.new()
	var people := HFlowContainer.new()
	people.custom_minimum_size.x = WIDTH
	for player in Session.looks.keys().filter(func(player): return player != Session.me) + [""]:
		var parts := [{"words": "Nobody"}] if player == "" else [{"picture": Faces.of(Session.looks[player])}, {"words": player}]
		people.add_child(_pick(parts, "depended_on", player, group))
	_fill(DEPENDED_ON, [people], answers.has("depended_on"))


func _ask_what_they_did() -> void:
	_fill(WHAT_THEY_DID % answers.depended_on, [_writing("what_they_did")], true)


func _ask_nothing_to_do() -> void:
	var group := ButtonGroup.new()
	_fill(NOTHING_TO_DO, [Chunky.row(CHOICES.keys().map(func(choice): return _pick([{"words": CHOICES[choice]}], "nothing_to_do", choice, group)))], answers.has("nothing_to_do"))


func _fill(title: String, rows: Array, can_go_on: bool) -> void:
	var is_last := page == pages().size() - 1
	var back := ChunkyButton.new([{"words": "Back"}], _go.bind(-1))
	back.visible = page > 0
	var next := ChunkyButton.new([{"words": "Send" if is_last else "Next"}], _send if is_last else _go.bind(1), true)
	next.name = "Next"
	next.disabled = not can_go_on
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var between := Control.new()
	between.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for row in [Chunky.paragraph(title, WIDTH, Chunky.TITLE)] + rows + [space, Chunky.row([back, between, next])]:
		_body.add_child(row)


func _writing(field: String) -> Control:
	var box := TextEdit.new()
	box.text = answers[field]
	box.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	box.custom_minimum_size.y = 84.0
	box.placeholder_text = "Type here, or leave it empty"
	box.add_theme_color_override("background_color", Color.TRANSPARENT)
	box.text_changed.connect(func(): answers[field] = box.text.left(PrivateAnswers.MOST_LETTERS))
	box.ready.connect(box.grab_focus)
	return Chunky.field(box, WIDTH)


func _pick(parts: Array, field: String, choice: String, group: ButtonGroup) -> ChunkyButton:
	var out := ChunkyButton.new(parts)
	out.toggle_mode = true
	out.button_group = group
	out.button_pressed = answers.get(field) == choice
	out.pressed.connect(_choose.bind(field, choice))
	return out


# What someone else did isn't what this one did.
func _choose(field: String, choice: String) -> void:
	if field == "depended_on" and answers.get(field, choice) != choice:
		answers.what_they_did = ""
	answers[field] = choice
	(_body.find_child("Next", true, false) as ChunkyButton).disabled = false


# Once the host has them, Session says so and this goes away.
func _send() -> void:
	Session.answer_questions(answers)
