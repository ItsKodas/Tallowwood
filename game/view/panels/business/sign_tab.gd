class_name SignTab
extends VBoxContainer

# Y's Sign tab: what the road sign shows, and opening or closing the whole place. The name is the place's own, renamed
# where it always is; REST AREA shows by itself whenever there's a free seat at a good spot.

const NO_SEAT := "No free seat at a good spot"
const REST := "REST AREA"

# The sign's top line: the place's name, or with none OPEN or CLOSED, as the sign itself has it (Builds.sign_rows).
var name_words := Chunky.label("", Brush.WORDS + 2)
var rest_words := Chunky.label("")
var open_button := ChunkyButton.new([])


func _init() -> void:
	add_theme_constant_override("separation", 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Sets the place to the other of what's shown, so two friends pressing it together agree.
	open_button.pressed.connect(func(): Session.ask("open_up", {"is_closed": not Session.state.get("is_closed", false)}))
	open_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	add_child(name_words)
	add_child(rest_words)
	add_child(open_button)
	refresh()


func refresh() -> void:
	if not Session.is_in():
		return
	var state := Session.state
	name_words.text = Builds.sign_rows(state)[0].text
	var has_rest: bool = state.get("rest_open", false)
	rest_words.text = REST if has_rest else NO_SEAT
	rest_words.color = Brush.LIGHT if has_rest else Chunky.FAINT
	open_button.parts = [{"words": "Open up" if state.get("is_closed", false) else "Close up"}]
