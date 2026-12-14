class_name PracticeNote
extends Control

# In the bottom right corner during practice: the host's way on to day 1 whenever they like, or back to the lobby. Once
# the time's up, day 1 is the next thing to do, and everyone else is told who they're waiting for.

const MARGIN := 12.0
const ONCE := "Just practice! Nothing counts. Have a go at your job."

var _start := ChunkyButton.new([{"icon": "ready"}, {"words": "Start day 1"}], _go_on)
var _back := ChunkyButton.new([{"words": "Back to the lobby"}], Session.back_to_lobby)
var _waiting := Chunky.label("", Brush.WORDS + 2)


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for control in [_start, _back, _waiting]:
		add_child(control)


func show_view(view: Dictionary) -> void:
	_start.visible = Session.is_host()
	_back.visible = Session.is_host()
	_start.is_main = view.over
	_waiting.visible = view.over and not Session.is_host()
	_waiting.text = "Waiting for %s to start day 1" % Session.host_name()
	var corner := size - Vector2.ONE * MARGIN
	for control in [_start, _back, _waiting]:
		control.reset_size()
		control.position = corner - control.size
	_back.position.x = _start.position.x - _back.size.x - MARGIN


func covers() -> Array:
	return [_start, _back, _waiting].filter(func(control): return control.visible).map(func(control): return control.get_global_rect())


# Everyone keeps the job they practised.
func _go_on() -> void:
	var badges := {}
	for player in Session.world.state.players:
		badges[player] = Session.world.state.players[player].badge
	Session.start_evening(1, badges)
