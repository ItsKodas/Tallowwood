class_name PlainLook
extends RefCounted

# Colors, text sizes and the few controls the connection test is made of.

const DUSK := Color("2a2438")
const PANEL := Color("382f49")
const FIELD := Color("211c2d")
const CREAM := Color("f7ead7")
const FAINT := Color("bfb0c4")
const AMBER := Color("f2a541")
const RATINGS := {"good": Color("8fd694"), "okay": Color("f2c14e"), "poor": Color("ff8a75")}
const PEOPLE := {
	"red": Color("d94a3d"), "orange": Color("ef8a2c"), "yellow": Color("f4d03f"), "green": Color("4fa75a"),
	"blue": Color("3f7fd1"), "purple": Color("8d5bc1"), "pink": Color("ee8fb5"), "white": Color("f5f2ec"),
}
const SMALL := 16
const NORMAL := 20
const BIG := 26
const TITLE := 40


static func theme() -> Theme:
	var out := Theme.new()
	out.default_font_size = NORMAL
	out.set_color("font_color", "Label", CREAM)
	for state in ["normal", "hover", "pressed", "disabled"]:
		out.set_stylebox(state, "Button", _box(_button_color(state), 8, 14, 8))
	for color in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		out.set_color(color, "Button", DUSK)
	out.set_stylebox("focus", "Button", _outline(CREAM, 2, 8))
	out.set_stylebox("normal", "LineEdit", _box(FIELD, 8, 12, 8))
	out.set_stylebox("focus", "LineEdit", _outline(AMBER, 2, 8))
	out.set_color("font_color", "LineEdit", CREAM)
	out.set_color("font_placeholder_color", "LineEdit", Color(FAINT, 0.7))
	out.set_color("caret_color", "LineEdit", CREAM)
	out.set_stylebox("panel", "PanelContainer", _box(PANEL, 12, 20, 18))
	return out


static func label(text: String, size := NORMAL, color := CREAM) -> Label:
	var out := Label.new()
	out.text = text
	out.add_theme_font_size_override("font_size", size)
	out.add_theme_color_override("font_color", color)
	return out


# Text that runs over several lines.
static func paragraph(text: String, size := NORMAL, color := CREAM) -> Label:
	var out := label(text, size, color)
	out.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return out


static func button(text: String, pressed: Callable, size := NORMAL) -> Button:
	var out := Button.new()
	out.text = text
	out.add_theme_font_size_override("font_size", size)
	out.pressed.connect(pressed)
	return out


static func stack(children: Array, gap := 10) -> VBoxContainer:
	var out := VBoxContainer.new()
	_fill(out, children, gap)
	return out


static func row(children: Array, gap := 10) -> HBoxContainer:
	var out := HBoxContainer.new()
	_fill(out, children, gap)
	return out


static func title() -> VBoxContainer:
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 0.9
	font.spacing_glyph = 4
	var name := label("PLAN AHEAD", TITLE)
	name.add_theme_font_override("font", font)
	return stack([name, label("One Dusk: connection test", NORMAL, AMBER)], 0)


# A person's color, as a square to pick.
static func swatch(color: String, group: ButtonGroup) -> Button:
	var out := Button.new()
	out.toggle_mode = true
	out.button_group = group
	out.tooltip_text = color.capitalize()
	out.custom_minimum_size = Vector2(44, 44)
	for state in ["normal", "hover"]:
		out.add_theme_stylebox_override(state, _box(PEOPLE[color], 8, 0, 0))
	for state in ["pressed", "hover_pressed"]:
		var chosen := _box(PEOPLE[color], 8, 0, 0)
		chosen.set_border_width_all(4)
		chosen.border_color = CREAM if color != "white" else AMBER
		out.add_theme_stylebox_override(state, chosen)
	return out


# The same color, to show who is who in a list.
static func dot(color: String) -> Panel:
	var out := Panel.new()
	out.custom_minimum_size = Vector2(18, 18)
	out.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	out.add_theme_stylebox_override("panel", _box(PEOPLE[color], 5, 0, 0))
	return out


static func _button_color(state: String) -> Color:
	return {"normal": AMBER, "hover": AMBER.lightened(0.2), "pressed": AMBER.darkened(0.15), "disabled": Color(AMBER, 0.4)}[state]


static func _box(color: Color, corner: int, sides: int, top_and_bottom: int) -> StyleBoxFlat:
	var out := StyleBoxFlat.new()
	out.bg_color = color
	out.set_corner_radius_all(corner)
	out.content_margin_left = sides
	out.content_margin_right = sides
	out.content_margin_top = top_and_bottom
	out.content_margin_bottom = top_and_bottom
	return out


static func _outline(color: Color, width: int, corner: int) -> StyleBoxFlat:
	var out := _box(Color.TRANSPARENT, corner, 0, 0)
	out.draw_center = false
	out.set_border_width_all(width)
	out.border_color = color
	return out


static func _fill(box: BoxContainer, children: Array, gap: int) -> void:
	box.add_theme_constant_override("separation", gap)
	for child in children:
		box.add_child(child)
