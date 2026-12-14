class_name MusicButton
extends VBoxContainer

# A small button in the top right corner. It opens a volume slider and a mute. Only the mouse works it, so
# it never takes WASD or E, and never the keyboard focus.

const MARGIN := 12
const SLIDER_WIDTH := 150.0

var _music: Music
var _open := PlainLook.button("Music", _toggle, PlainLook.SMALL)
var _slider := HSlider.new()
var _mute := CheckBox.new()
var _panel := PanelContainer.new()


func _init(music: Music) -> void:
	_music = music
	_slider.min_value = 0.0
	_slider.max_value = 1.0
	_slider.step = 0.05
	_slider.custom_minimum_size.x = SLIDER_WIDTH
	_slider.value_changed.connect(_music.set_volume)
	_slider.drag_ended.connect(func(_changed): _music.save_settings())
	_mute.text = "Mute"
	_mute.toggled.connect(_muted)
	for control in [_open, _slider, _mute]:
		control.focus_mode = Control.FOCUS_NONE
	_panel.add_child(PlainLook.stack([_slider, _mute], 6))
	_panel.visible = false
	for child in [_open, _panel]:
		add_child(child)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, MARGIN)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	size_flags_horizontal = Control.SIZE_SHRINK_END


# The saved settings are read by the time this is in the tree.
func _ready() -> void:
	_slider.set_value_no_signal(_music.volume)
	_mute.set_pressed_no_signal(_music.muted)


func _toggle() -> void:
	_panel.visible = not _panel.visible


func _muted(is_muted: bool) -> void:
	_music.set_muted(is_muted)
	_music.save_settings()
