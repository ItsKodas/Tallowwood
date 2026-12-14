class_name MusicButton
extends VBoxContainer

# A small note in the top right corner. It opens a volume slider and a mute. Only the mouse works it, so
# it never takes WASD or E, and never the keyboard focus.

const MARGIN := 6

var _music: Music
var _open := IconButton.new("note")
var _slider := ChunkySlider.new()
var _mute := IconButton.new("note_off")
var _panel := PlainLook.row([], 6)


func _init(music: Music) -> void:
	_music = music
	_slider.min_value = 0.0
	_slider.max_value = 1.0
	_slider.step = 0.05
	_slider.value_changed.connect(_music.set_volume)
	_slider.drag_ended.connect(func(_changed): _music.save_settings())
	_mute.toggle_mode = true
	_mute.tooltip_text = "Mute"
	_mute.toggled.connect(_muted)
	_open.tooltip_text = "Music"
	_open.size_flags_horizontal = Control.SIZE_SHRINK_END
	_open.pressed.connect(_toggle)
	for control in [_slider, _mute]:
		_panel.add_child(control)
	_panel.visible = false
	for child in [_open, _panel]:
		add_child(child)
	for box in [self, _panel]:
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, MARGIN)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	size_flags_horizontal = Control.SIZE_SHRINK_END


# The saved settings are read by the time this is in the tree.
func _ready() -> void:
	_slider.set_value_no_signal(_music.volume)
	_mute.set_pressed_no_signal(_music.muted)
	_show_muted()


func _toggle() -> void:
	_panel.visible = not _panel.visible


func _muted(is_muted: bool) -> void:
	_music.set_muted(is_muted)
	_music.save_settings()
	_show_muted()


# The note in the corner says so too, with the slider shut.
func _show_muted() -> void:
	_open.picture = "note_off" if _music.muted else "note"
