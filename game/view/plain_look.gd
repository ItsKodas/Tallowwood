class_name PlainLook
extends RefCounted

# The colors everything on the screen shares, and how words, typing and tooltips look.

const DUSK := Color("2a2438")
const FIELD := Color("211c2d")
const CREAM := Color("f7ead7")
const FAINT := Color("bfb0c4")
const HIGHLIGHT := Color("ef8a2c")
const RATINGS := {"good": Color("8fd694"), "okay": Color("f2c14e"), "poor": Color("ff8a75")}
const PEOPLE := {
	"red": Color("d94a3d"), "orange": Color("ef8a2c"), "yellow": Color("f4d03f"), "green": Color("4fa75a"),
	"blue": Color("2f5fb8"), "purple": Color("b97fe0"), "pink": Color("f5b3cb"), "white": Color("f5f2ec"),
	# Strangers' softer shades of those, so a friend never gets lost in a crowd. Nobody picks these.
	"brick": Color("b0675a"), "rust": Color("b3784a"), "mustard": Color("c4a75a"), "sage": Color("7d9a76"),
	"denim": Color("5b7194"), "mauve": Color("9a7fa8"), "rose": Color("c99aa6"), "stone": Color("c8bfae"),
	# A stranger's hi-vis, brighter than any of ours but well away from yellow and green.
	"fluoro": Color("a8e01c"),
}
# What the choices in Looks look like.
const SKINS := {
	"ivory": Color("f3c6a8"), "sand": Color("e6ab86"), "honey": Color("cf9365"), "bronze": Color("a66b45"), "brown": Color("85593f"),
	"deep": Color("6f4a3b"),
}
const HAIR := {
	"black": Color("332a33"), "dark_brown": Color("58392c"), "brown": Color("7b4a2c"), "red": Color("b5562c"), "blonde": Color("dcae5c"),
	"grey": Color("a9a5a6"), "pink": Color("d9689a"), "white": Color("e4e3e0"),
}
const PANTS := {
	"navy": Color("46506e"), "blue": Color("5f7ba6"), "khaki": Color("a3a27c"), "olive": Color("6d7350"), "brown": Color("7a5238"),
	"charcoal": Color("3a3640"),
}
# Shoes are drawn in their own colour, not one of the four a person brings, so each colour is its own shape on the land. Tan is
# the work boots everyone wore before there was a choice.
const SHOES := {
	"tan": Color("a06a3c"), "brown": Color("5e3d2a"), "black": Color("2f2a33"), "white": Color("e8e2d6"), "red": Color("b8463a"),
	"blue": Color("3f5f99"),
}
const NORMAL := 16

# How different hair has to be from a dark face, or it all runs together. Pale ones have enough color in between.
const HAIR_STANDS_OUT := 0.13
const DARK_FACE := 0.5


# Someone's colours, for drawing them. While a shared shape is being made, probe stands in for everyone's, so the shape can
# tell which of its colours come from which. See PersonLook.
static var probe := {}


static func skin(look: Dictionary) -> Color:
	return probe.skin if not probe.is_empty() else SKINS[look.skin]


static func shirt(look: Dictionary) -> Color:
	return probe.shirt if not probe.is_empty() else PEOPLE[look.color]


static func shoes(look: Dictionary) -> Color:
	return SHOES.get(look.get("shoe_color", ""), SHOES.tan)


static func pants(look: Dictionary) -> Color:
	return probe.pants if not probe.is_empty() else PANTS[look.pants_color]


# Their hair, made to stand out from their face.
static func hair(look: Dictionary) -> Color:
	if not probe.is_empty():
		return probe.hair
	var color: Color = HAIR[look.hair_color]
	var skin: float = SKINS[look.skin].get_luminance()
	var apart := color.get_luminance() - skin
	if absf(apart) >= HAIR_STANDS_OUT or skin > DARK_FACE:
		return color
	var wanted := skin + (HAIR_STANDS_OUT if apart > 0.0 else -HAIR_STANDS_OUT)
	var share := wanted / color.get_luminance()
	var out := Color(color.r * share, color.g * share, color.b * share).clamp()
	# Brown would turn orange.
	return out.lerp(Color(wanted, wanted, wanted), 0.4) if apart > 0.0 else out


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
