class_name MusicRow
extends HBoxContainer

# The volume and a mute, for the music or the sounds. Only the mouse works it, so it never takes WASD, Tab or E.

var _music: Volume
var _slider := ChunkySlider.new()
var _mute := IconButton.new("note")


func _init(music: Volume) -> void:
	_music = music
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 6)
	_slider.min_value = 0.0
	_slider.max_value = 1.0
	_slider.step = 0.05
	_slider.value_changed.connect(_music.set_volume)
	_slider.drag_ended.connect(func(_changed): _music.save_settings())
	_mute.toggle_mode = true
	_mute.tooltip_text = "Mute"
	_mute.toggled.connect(_muted)
	for control in [_slider, _mute]:
		add_child(control)


# There can be two of these, so each follows the music and not its own buttons.
func _ready() -> void:
	_music.changed.connect(_look)
	_look()


func _look() -> void:
	_slider.set_value_no_signal(_music.volume)
	_slider.queue_redraw()
	_mute.set_pressed_no_signal(_music.muted)
	_mute.picture = "note_off" if _music.muted else "note"
	_mute.tooltip_text = "Unmute" if _music.muted else "Mute"
	_mute.queue_redraw()


func _muted(is_muted: bool) -> void:
	_music.set_muted(is_muted)
	_music.save_settings()
