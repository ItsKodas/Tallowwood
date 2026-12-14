class_name Faces
extends RefCounted

# A little head and shoulders for each person, in their own hat and shirt, the same 11 by 11 as the icons.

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
	return _kept("face %s %s" % [look.color, look.hat], HATS[look.hat] + HEAD, look.color)


static func shirt(color: String) -> ImageTexture:
	return _kept("shirt " + color, SHIRT, color)


static func _kept(key: String, text: String, color: String) -> ImageTexture:
	if not Icons.kept.has(key):
		var shirt_color: Color = PlainLook.PEOPLE[color]
		Icons.kept[key] = Icons.make(text.strip_edges().split("\n"), {"u": shirt_color, "U": shirt_color.darkened(0.25), "l": BUCKET, "G": BUCKET.darkened(0.2)})
	return Icons.kept[key]
