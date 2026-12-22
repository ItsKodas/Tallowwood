class_name WedgeStrip
extends ChunkyPanel

# Setting and striking wedges in a slab, in a strip along the bottom of the screen like the furnace's. MineHands asks for it
# (wedges_asked), and Main opens it, keeps it in place, turns me to face the slab while it's open and closes it as I walk off. There's
# nothing in it yet.

signal closed

const WIDE := ScrapStrip.WIDE
const HIGH := ScrapStrip.HIGH

# Which of Mine.FACES it's for.
var face: int
var _play: Callable


func _init(on_face: int, play := Callable()) -> void:
	face = on_face
	_play = play
	var done := ChunkyButton.new([{"words": "Done"}, {"key": "Esc"}], func(): closed.emit())
	super([Chunky.row([done], 14)], 12.0)
	custom_minimum_size.y = HIGH


# Main calls this as it closes, however that comes about.
func put_away() -> void:
	pass


# Main calls this on changes anywhere.
func refresh() -> void:
	pass
