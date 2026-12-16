class_name NightRow
extends HBoxContainer

# How bright nights are, as a slider. Only the mouse works it, so it never takes WASD or E.

var _night: NightBrightness
var _slider := ChunkySlider.new()


func _init(night: NightBrightness) -> void:
	_night = night
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 6)
	_slider.min_value = 0.0
	_slider.max_value = 1.0
	_slider.step = 0.05
	_slider.tooltip_text = "How bright nights are"
	_slider.value_changed.connect(_night.set_volume)
	_slider.drag_ended.connect(func(_changed): _night.save_settings())
	add_child(_slider)


func _ready() -> void:
	_night.changed.connect(_look)
	_look()


func _look() -> void:
	_slider.set_value_no_signal(_night.volume)
	_slider.queue_redraw()
