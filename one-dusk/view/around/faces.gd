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
}
const HAT_ROWS := 4
const DARKEST := 0.36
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


static func of(look: Dictionary) -> ImageTexture:
	var rows := Array((HATS[look.hat].strip_edges() + HEAD).split("\n"))
	if look.hat == "none" and look.hair == "none":
		rows = rows.map(func(row): return row.replace("b", "t"))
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
	return _kept(key, "\n".join(rows), look.color, {"t": _clear(PlainLook.SKINS[look.skin]), "b": _clear(PlainLook.HAIR[look.hair_color])})


# Eyes and edges are dark, so the darkest colors need to be a little lighter to show against them.
static func _clear(color: Color) -> Color:
	var more := maxf(DARKEST / color.get_luminance(), 1.0)
	return Color(color.r * more, color.g * more, color.b * more)


static func shirt(color: String) -> ImageTexture:
	return _kept("shirt " + color, SHIRT, color)


static func _kept(key: String, text: String, color: String, paint := {}) -> ImageTexture:
	if not Icons.kept.has(key):
		var shirt_color: Color = PlainLook.PEOPLE[color]
		Icons.kept[key] = Icons.make(text.strip_edges().split("\n"), {"u": shirt_color, "U": shirt_color.darkened(0.25), "l": BUCKET, "G": BUCKET.darkened(0.2)}.merged(paint))
	return Icons.kept[key]
