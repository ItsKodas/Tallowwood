class_name Faces
extends RefCounted

# A little head and shoulders for each person, with their own skin, hair, beard, hat and shirt, the same 11 by 11 as the
# icons.

const HEAD := """
.ttttttttt.
.ttktttktt.
.ttktttktt.
.ttttttttt.
..ttttttt..
.uuuuuuuuu.
uuuuuuuuuuu"""
const HATS := {
	"none": """
...........
..bbbbbbb..
.bbbbbbbbb.
.bbbbbbbbb.""",
	"cap": """
...UUUUU...
..UUUUUUU..
.UUUUUUUUU.
UUUUUUUUUUU""",
	"beanie": """
.....w.....
...UUUUU...
.UUUUUUUUU.
.wwwwwwwww.""",
	"bucket": """
...lllll...
..lllllll..
..GGGGGGG..
lllllllllll""",
	"straw": """
....yyy....
...yyyyy...
...RRRRR...
yyyyyyyyyyy""",
	"widebrim": """
....c.c....
...ccccc...
...BBBBB...
ccccccccccc""",
}
const HAT_ROWS := 4
const DARKEST_SKIN := 0.43
const DARKEST_HAIR := 0.28
# How many rows of the face hair hangs down beside.
const LONG := {"curly": 2, "ponytail": 2, "long": 5}
const SHIRT := """
.uuu...uuu.
uuuuu.uuuuu
uuuuuuuuuuu
uuuuuuuuuuu
uu.uuuuu.uu
...uuuuu...
...uuuuu...
...uuuuu...
...uuuuu...
...UUUUU...
..........."""
const BUCKET := Color("b9bba0")
# Letters drawn in these colours here: l and G a bucket hat, c and B a wide-brim's felt and band. Each is one of
# IconPictures.COLORS, painted over.


static func of(look: Dictionary) -> ImageTexture:
	var rows := Array((HATS[look.hat].strip_edges() + HEAD).split("\n"))
	if look.hat == "none" and look.hair == "none":
		rows = rows.map(func(row): return row.replace("b", "t"))
	# Bare on top, with only the sides left.
	if look.hat == "none" and look.hair == "thinning":
		rows[1] = rows[1].replace("b", "t")
		rows[2] = ".bbtttttbb."
	# Down past the ears, as far as it goes.
	var falls: int = LONG.get(look.hair, 0)
	for i in falls:
		rows[HAT_ROWS + i] = "b" + rows[HAT_ROWS + i].substr(1, 9) + "b"
	if look.beard == "full":
		rows[HAT_ROWS + 3] = rows[HAT_ROWS + 3].replace("t", "b")
		rows[HAT_ROWS + 4] = rows[HAT_ROWS + 4].replace("t", "b")
	elif look.beard == "mustache":
		rows[HAT_ROWS + 3] = rows[HAT_ROWS + 3].replace("ttttttttt", "tttbbbttt")
	var key := "face %s" % [[look.color, look.hat, look.skin, look.hair, look.hair_color, look.beard]]
	return _kept(key, "\n".join(rows), look.color, colors(look))


# Skin and hair, as letters in the picture. Eyes and edges are dark, so the darkest colors are a little lighter here to
# show against them. Light hair only goes up as far as it needs to
# stay lighter than the skin.
static func colors(look: Dictionary) -> Dictionary:
	var skin: Color = PlainLook.SKINS[look.skin]
	var hair := PlainLook.hair(look)
	var face := maxf(skin.get_luminance(), DARKEST_SKIN)
	var is_lighter := skin.get_luminance() < PlainLook.DARK_FACE and hair.get_luminance() > skin.get_luminance()
	var least := face + PlainLook.HAIR_STANDS_OUT if is_lighter else DARKEST_HAIR
	return {"t": _lit(skin, face / skin.get_luminance()), "b": _lit(hair, maxf(least / hair.get_luminance(), 1.0))}


static func _lit(color: Color, share: float) -> Color:
	return Color(color.r * share, color.g * share, color.b * share).clamp()


static func shirt(color: String) -> ImageTexture:
	return _kept("shirt " + color, SHIRT, color)


static func _kept(key: String, text: String, color: String, paint := {}) -> ImageTexture:
	if not Icons.kept.has(key):
		var shirt_color: Color = PlainLook.PEOPLE[color]
		Icons.kept[key] = Icons.make(text.strip_edges().split("\n"), {"u": shirt_color, "U": shirt_color.darkened(0.25), "l": BUCKET, "G": BUCKET.darkened(0.2), "c": Figure.FELT, "B": Figure.FELT.darkened(0.45)}.merged(paint))
	return Icons.kept[key]
