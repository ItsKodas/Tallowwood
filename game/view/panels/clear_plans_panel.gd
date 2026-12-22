class_name ClearPlansPanel
extends ChunkyPanel

# Making sure before clearing every plan on the land, and whose, when friends have planned things too.

signal closed
signal sure(everyone: bool)

const ASK := "Clear %s?"
const WHOSE := "Clear whose plans?"
const FRIENDS := "Clear your friends' %s?"
const ABOUT := "Plans cost nothing. What's built or part built stays."
const ABOUT_MOVES := "Moves part way through are called off, and everything in them stays where it is."
const A_FRIENDS := "Clear a friend's plan?"
const YES := "Clear them"
const YES_IT := "Clear it"
const MINE := "Just mine (%d)"
const ALL := "Everyone's (%d)"
const NO := "Keep them"
const NO_IT := "Keep it"

# Whether Enter clears mine. With only friends' about, it takes a click, so a stray Enter never clears their work.
var _has_mine: bool


func _init(mine: int, all: int, is_moving := false) -> void:
	_has_mine = mine > 0
	var words := "%d %s" % [all, "plan" if all == 1 else "plans"]
	var yes := YES_IT if all == 1 else YES
	var buttons := []
	if mine > 0 and mine < all:
		buttons = [ChunkyButton.new([{"words": MINE % mine}, {"key": "Enter"}], func(): sure.emit(false)),
			ChunkyButton.new([{"words": ALL % all}], func(): sure.emit(true))]
	else:
		buttons = [ChunkyButton.new([{"words": yes}, {"key": "Enter"}] if _has_mine else [{"words": yes}], func(): sure.emit(not _has_mine))]
	buttons[0].is_main = _has_mine
	buttons.append(ChunkyButton.new([{"words": NO_IT if all == 1 else NO}, {"key": "Esc"}], func(): closed.emit()))
	var title := WHOSE if buttons.size() == 3 else A_FRIENDS if mine == 0 and all == 1 else FRIENDS % words if mine == 0 else ASK % words
	var lines := [Chunky.label(title, Chunky.TITLE), Chunky.label(ABOUT)]
	if is_moving:
		lines.append(Chunky.label(ABOUT_MOVES))
	super(lines + [Chunky.row(buttons, 10)])


# Enter clears mine. Esc keeps them. True when the key was for this panel.
func hear_key(event: InputEventKey) -> bool:
	if not event.pressed:
		return false
	if event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		if not event.echo and _has_mine:
			sure.emit(false)
		return true
	if event.keycode == KEY_ESCAPE:
		closed.emit()
		return true
	return false
