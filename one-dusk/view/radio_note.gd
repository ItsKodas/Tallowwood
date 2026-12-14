class_name RadioNote
extends PanelContainer

# "The radio's calling" at the top of everyone's screen, until someone answers it.

const MARGIN := 8


func _init() -> void:
	add_theme_stylebox_override("panel", NoteLook.box(Overlay.PAPER, Overlay.INK))
	add_child(PlainLook.label("The radio's calling", PlainLook.SMALL, Overlay.INK))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, MARGIN)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	hide()


func show_view(view: Dictionary) -> void:
	visible = is_calling(view)


static func is_calling(view: Dictionary) -> bool:
	return Allowed.now("answer_radio", view) and view.forecast.heard_by == ""
