class_name PlainLook
extends RefCounted

# The colors everything on the screen shares, and how words, typing and tooltips look.

const DUSK := Color("2a2438")
const FIELD := Color("211c2d")
const CREAM := Color("f7ead7")
const FAINT := Color("bfb0c4")
const RATINGS := {"good": Color("8fd694"), "okay": Color("f2c14e"), "poor": Color("ff8a75")}
const PEOPLE := {
	"red": Color("d94a3d"), "orange": Color("ef8a2c"), "yellow": Color("f4d03f"), "green": Color("4fa75a"),
	"blue": Color("3f7fd1"), "purple": Color("8d5bc1"), "pink": Color("f5b3cb"), "white": Color("f5f2ec"),
}
# What the choices in Looks look like.
const SKINS := {
	"ivory": Color("f3c6a8"), "sand": Color("e6ab86"), "honey": Color("cf9365"), "bronze": Color("a66b45"), "brown": Color("85593f"),
	"deep": Color("5f4136"),
}
const HAIR := {
	"black": Color("332a33"), "dark_brown": Color("58392c"), "brown": Color("7b4a2c"), "red": Color("b5562c"), "blonde": Color("dcae5c"),
	"grey": Color("a9a5a6"), "pink": Color("d9689a"),
}
const PANTS := {
	"navy": Color("46506e"), "blue": Color("5f7ba6"), "khaki": Color("b39a6c"), "olive": Color("6d7350"), "brown": Color("7a5238"),
	"charcoal": Color("3a3640"),
}
const NORMAL := 16


static func theme() -> Theme:
	var out := Theme.new()
	out.default_font_size = NORMAL
	for kind in ["LineEdit", "TextEdit"]:
		out.set_color("font_color", kind, CREAM)
		out.set_color("font_placeholder_color", kind, Color(FAINT, 0.7))
		out.set_color("caret_color", kind, CREAM)
	var tip := StyleBoxFlat.new()
	tip.bg_color = DUSK
	tip.border_color = CREAM
	tip.set_border_width_all(2)
	tip.set_content_margin_all(6.0)
	out.set_stylebox("panel", "TooltipPanel", tip)
	return out
