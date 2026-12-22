class_name ClearPlansPanel
extends ChunkyPanel

# Making sure before clearing every plan on the land, and whose, when friends have planned things too.

signal closed
signal sure(everyone: bool)

const ASK := "Clear %s?"
const WHOSE := "Clear whose plans?"
const FRIENDS := "Clear your friends' %s?"
const ABOUT := "Nothing's been spent on them. What's been started or built stays."
const YES := "Clear them"
const MINE := "Just mine (%d)"
const ALL := "Everyone's (%d)"
const NO := "Keep them"

# What Enter does.
var _is_everyones: bool


func _init(mine: int, all: int) -> void:
	_is_everyones = mine == 0
	var words := "%d %s" % [all, "plan" if all == 1 else "plans"]
	var buttons := []
	if mine > 0 and mine < all:
		buttons = [ChunkyButton.new([{"words": MINE % mine}, {"key": "Enter"}], func(): sure.emit(false)),
			ChunkyButton.new([{"words": ALL % all}], func(): sure.emit(true))]
	else:
		buttons = [ChunkyButton.new([{"words": YES}, {"key": "Enter"}], func(): sure.emit(_is_everyones))]
	buttons[0].is_main = true
	buttons.append(ChunkyButton.new([{"words": NO}, {"key": "Esc"}], func(): closed.emit()))
	var title := WHOSE if buttons.size() == 3 else FRIENDS % words if mine == 0 else ASK % words
	super([Chunky.label(title, Chunky.TITLE), Chunky.label(ABOUT), Chunky.row(buttons, 10)])


# Enter clears mine, or friends' when none are mine. Esc keeps them. True when the key was for this panel.
func hear_key(event: InputEventKey) -> bool:
	if not event.pressed:
		return false
	if event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		if not event.echo:
			sure.emit(_is_everyones)
		return true
	if event.keycode == KEY_ESCAPE:
		closed.emit()
		return true
	return false
