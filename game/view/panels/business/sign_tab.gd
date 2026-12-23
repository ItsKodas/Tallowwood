class_name SignTab
extends VBoxContainer

# Y's Sign tab: what the road sign shows, and where the whole stop is opened and closed. The name is the place's own,
# renamed where it always is; REST AREA shows by itself whenever there's a free seat at a good spot.

const NO_SEAT := "No free seat at a good spot"
const REST := "REST AREA"
const SAYS := "On the road sign"
const TO_CLOSE := "OPEN at the top right is for the whole stop. Click it to close every shop."
const TO_OPEN := "The whole stop is closed. Click CLOSED at the top right to open it."

# The sign's top line: the place's name, or with none OPEN or CLOSED, as the sign itself has it (Builds.sign_rows).
var name_words := Chunky.label("", Brush.WORDS + 2)
var rest_words := Chunky.label("")
var open_words := Chunky.paragraph("", TillCard.WIDTH, TillCard.WORDS, Chunky.FAINT)


func _init() -> void:
	add_theme_constant_override("separation", 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The place's name is at the top of the screen too, so this says why it's here.
	add_child(Chunky.label(SAYS, TillCard.WORDS, Chunky.FAINT))
	add_child(name_words)
	add_child(rest_words)
	add_child(open_words)
	refresh()


func refresh() -> void:
	if not Session.is_in():
		return
	var state := Session.state
	name_words.text = Builds.sign_rows(state)[0].text
	var has_rest: bool = state.get("rest_open", false)
	rest_words.text = REST if has_rest else NO_SEAT
	rest_words.color = Brush.LIGHT if has_rest else Chunky.FAINT
	open_words.text = TO_OPEN if state.get("is_closed", false) else TO_CLOSE
