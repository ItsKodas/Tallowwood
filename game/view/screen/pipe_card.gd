class_name PipeCard
extends ChunkyPanel

# Just above the tray while Pipes is picked: whether a drag lays pipe or takes it out, and one button that joins up everything that isn't.

const DRAW := "Place"
const RUB_OUT := "Remove"
const JOIN_ALL := "Join everything (%d)"
const ALL_JOINED := "Everything's joined"
const SAYS := "Drag from the tank to a roof%s.\nPipes are free and go under anything."
const AND_TAPS := ", a tap or a sink"
const AND_SPRINKLERS := ", a sprinkler, a tap or a sink"

# PipeTool.DRAW or RUB_OUT.
signal picked(does: String)
signal join_asked

var _draw_it := ChunkyButton.new([{"icon": "pipe"}, {"words": DRAW}], func(): picked.emit(PipeTool.DRAW))
var _rub_out := ChunkyButton.new([{"icon": "cross"}, {"words": RUB_OUT}], func(): picked.emit(PipeTool.RUB_OUT))
var _join := ChunkyButton.new([{"words": ALL_JOINED}], func(): join_asked.emit())
var _says := Chunky.label(SAYS % AND_TAPS)
var _many := -1


func _init() -> void:
	super([_says, Chunky.row([_draw_it, _rub_out, _join])], 10.0, 8)
	visible = false
	show_for(PipeTool.DRAW, 0)


# many is how much isn't joined. Sprinklers are only spoken of once they can be built.
func show_for(does: String, many: int, has_sprinklers := false) -> void:
	_says.text = SAYS % (AND_SPRINKLERS if has_sprinklers else AND_TAPS)
	_draw_it.is_main = does == PipeTool.DRAW
	_rub_out.is_main = does == PipeTool.RUB_OUT
	if many != _many:
		_many = many
		_join.parts = [{"words": JOIN_ALL % many if many > 0 else ALL_JOINED}]
		_join.disabled = many == 0


func button(does: String) -> ChunkyButton:
	return _draw_it if does == PipeTool.DRAW else _rub_out


func join_button() -> ChunkyButton:
	return _join
