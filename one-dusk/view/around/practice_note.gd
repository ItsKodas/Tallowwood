class_name PracticeNote
extends Control

# In the bottom right corner during practice: the host's way on to day 1, whenever they like. Once the time's up it's
# the next thing to do, and everyone else is told who they're waiting for.

const MARGIN := 12.0
const ONCE := "Just practice! Nothing counts. Have a go at everything."

var _start := ChunkyButton.new([{"icon": "ready"}, {"words": "Start day 1"}], _go_on)
var _waiting := Chunky.label("", Brush.WORDS + 2)


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for control in [_start, _waiting]:
		add_child(control)


func show_view(view: Dictionary) -> void:
	_start.visible = Session.is_host()
	_start.is_main = view.over
	_waiting.visible = view.over and not Session.is_host()
	_waiting.text = "Waiting for %s to start day 1" % Session.host_name()
	for control in [_start, _waiting]:
		control.reset_size()
		control.position = size - control.size - Vector2.ONE * MARGIN


func covers() -> Array:
	return [_start, _waiting].filter(func(control): return control.visible).map(func(control): return control.get_global_rect())


# Everyone keeps the job they practised.
func _go_on() -> void:
	var badges := {}
	for player in Session.world.state.players:
		badges[player] = Session.world.state.players[player].badge
	Session.start_evening(1, badges)
