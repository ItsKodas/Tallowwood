class_name Chunky
extends RefCounted

# Words, boxes to type in and rows of things, in the same look as the icons, for the screens around an evening.

const TITLE := 20
const FAINT := Color("cdbfd2")


static func label(text: String, size := Brush.WORDS, color := Brush.LIGHT) -> PixelLabel:
	return PixelLabel.new(text, color, size)


# Several lines, as wide as it says.
static func paragraph(text: String, width: float, size := Brush.WORDS, color := Brush.LIGHT) -> PixelLabel:
	return PixelLabel.new(text, color, size, width)


static func stack(children: Array, gap := 10) -> VBoxContainer:
	return _fill(VBoxContainer.new(), children, gap)


static func row(children: Array, gap := 8) -> HBoxContainer:
	return _fill(HBoxContainer.new(), children, gap)


# In a dark box with a light edge, which turns orange while I'm typing in it.
static func field(edit: Control, width: float, font_size := Brush.WORDS + 1) -> ChunkyPanel:
	edit.add_theme_font_override("font", Brush.font())
	for state in ["normal", "focus", "read_only"]:
		edit.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var out := ChunkyPanel.new([PixelRoom.new(edit, font_size)], 8.0)
	out.custom_minimum_size.x = width
	out.fill = PlainLook.FIELD
	edit.focus_entered.connect(func(): out.line = PlainLook.HIGHLIGHT)
	edit.focus_exited.connect(func(): out.line = Brush.LIGHT)
	return out


static func _fill(box: BoxContainer, children: Array, gap: int) -> BoxContainer:
	box.add_theme_constant_override("separation", gap)
	# Clicks go through wherever there's nothing to click.
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in children:
		box.add_child(child)
	return box
