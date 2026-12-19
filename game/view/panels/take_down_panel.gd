class_name TakeDownPanel
extends ChunkyPanel

# Making sure before taking down a lot at once in Build, since Del is easy to press by mistake.

signal closed
signal sure

const ASK := "Take down %d things?"
const YES := "Take down"
const NO := "Keep them"

var count: int


func _init(things: int) -> void:
	count = things
	var yes := ChunkyButton.new([{"words": YES}, {"key": "Enter"}], func(): sure.emit())
	yes.is_main = true
	var no := ChunkyButton.new([{"words": NO}, {"key": "Esc"}], func(): closed.emit())
	super([Chunky.label(ASK % count, Chunky.TITLE), Chunky.row([yes, no], 10)])


# Enter, or a fresh press of Del (not one held down), says yes; Esc keeps them. True when the key was for this panel.
func hear_key(event: InputEventKey) -> bool:
	if not event.pressed:
		return false
	match event.keycode:
		KEY_ENTER, KEY_KP_ENTER:
			sure.emit()
			return true
		KEY_DELETE:
			if not event.echo:
				sure.emit()
			return true
		KEY_ESCAPE:
			closed.emit()
			return true
	return false
