class_name FarFace
extends RefCounted

# The face of someone out on the land, where a whole head is only 5 to 15 pixels wide. Blocks that small come out as smudges, so
# the eyes, brows, nose and mouth are drawn here a pixel at a time instead, after the ones Figure has. See far_face.gdshader, and
# Manner for who pulls which face when.

const FIELDS := ["gender", "skin", "hair_color", "beard", "eyes", "nose", "mouth", "glasses"]
# Where each is on Figure's head, and which way it looks.
const EYE := Vector3(0.0, 0.15, 0.134)
# How far out the near side of an eye is, from far off to close up. They're wider up close, and have to stay over the cheeks.
const EYES_OUT := [0.054, 0.036, 0.034, 0.034]
const NOSE := Vector3(0.0, 0.1, 0.14)
const MOUTH := Vector3(0.0, 0.056, 0.13)
const TEMPLE := Vector3(0.1, 0.215, 0.1)
const MIDDLE := Vector3(0.0, 0.11, 0.13)
const FACE_WIDTH := 0.262

const FACES := {
	"plain": {"brows": "flat", "eyes": "open", "mouth": "slight"},
	"left": {"brows": "flat", "eyes": "left", "mouth": "slight"},
	"right": {"brows": "flat", "eyes": "right", "mouth": "slight"},
	"smile": {"brows": "flat", "eyes": "open", "mouth": "smile"},
	"beam": {"brows": "flat", "eyes": "glad", "mouth": "grin"},
	"focus": {"brows": "low", "eyes": "open", "mouth": "plain"},
	"tongue": {"brows": "low", "eyes": "open", "mouth": "tongue"},
	"effort": {"brows": "angry", "eyes": "squint", "mouth": "grit"},
	"puffed": {"brows": "worried", "eyes": "open", "mouth": "open"},
	"puffing": {"brows": "worried", "eyes": "open", "mouth": "small"},
	"think": {"brows": "cocked", "eyes": "up", "mouth": "aside"},
	"tired": {"brows": "flat", "eyes": "half", "mouth": "down"},
	"yawn": {"brows": "worried", "eyes": "shut", "mouth": "yawn"},
	"asleep": {"brows": "flat", "eyes": "shut", "mouth": "plain"},
}

# Each is drawn four times, from far off to close up. K is dark, G a glint, W white, D an eyelid, E lashes, B brow, L lips, l softer ones,
# M inside the mouth, T tongue and N nose. An open eye has a lid across the top, or it stares. It's barely darker than the skin,
# because a dark line under a fringe is a frown, and so are dark parts that are close together. Eyes and brows are both of a pair as they're seen, with a space for the nose.
const BROWS := {
	"flat": [[], [], ["BB BB", ".. .."], ["BBB BBB", "... ...", "... ..."]],
	"low": [[], [], ["BB BB"], ["BBB BBB"]],
	"angry": [[], [], ["B. .B", ".B B."], ["B.. ..B", ".BB BB."]],
	"worried": [[], [], [".B B.", "B. .B"], ["..B B..", "BB. .BB"]],
	"cocked": [[], [], ["BB ..", ".. BB"], ["BBB ...", "... BBB"]],
}
const EYES := {
	# Two rows tall up close, or they look sulky. Further off that's too big for the face.
	"open": [["K K"], ["KW WK"], ["DD DD", "KW WK"], ["EEE EEE", "WKW WKW", "WKW WKW"]],
	# The same, where the skin's so dark that plain dark ones would be lost.
	"bright": [["W W"], ["KW WK"], ["DD DD", "KW WK"], ["EEE EEE", "WKW WKW", "WKW WKW"]],
	"left": [["K K"], ["KW KW"], ["DD DD", "KW KW"], ["EEE EEE", "KWW KWW", "KWW KWW"]],
	"right": [["K K"], ["WK WK"], ["DD DD", "WK WK"], ["EEE EEE", "WWK WWK", "WWK WWK"]],
	"up": [["K K"], ["WK WK"], ["WK WK", "WW WW"], ["EEE EEE", "WWK WWK", "WWW WWW"]],
	"half": [["K K"], ["KW WK"], ["EE EE", "KD DK"], ["DDD DDD", "EEE EEE", "DKW WKD"]],
	"squint": [["K K"], ["WK KW"], [".. ..", "WK KW"], ["... ...", "EEE EEE", "WKW WKW"]],
	"glad": [["K K"], ["D D"], ["KK KK", ".. .."], [".K. .K.", "K.K K.K", "... ..."]],
	"shut": [["D D"], ["D D"], [".. ..", "KK KK"], ["... ...", "KKK KKK", "... ..."]],
}
# The dark part of these is on the outside, so the two aren't close together. On a cheek that's turned this way it has to go to the
# front, or they'd be looking behind them.
const OUTWARDS := ["open", "bright", "half"]
const SWAPS := 0.05
const MOUTHS := {
	"plain": [[], ["l"], ["LL"], ["LLL"]],
	# Just up at one corner, for when nothing much is happening.
	"slight": [[], ["l"], ["LLl"], ["...l", "LLL."]],
	"smile": [[], ["L"], ["l..l", ".LL."], ["l...l", ".LLL."]],
	"grin": [[], ["L"], ["L..L", ".LL."], ["L...L", ".LLL."]],
	"tongue": [[], ["L"], ["LLT"], ["LLL", "..T"]],
	"grit": [[], ["W"], ["WWW"], ["WWW", "MMM"]],
	"open": [[], ["M"], ["M", "L"], ["MMM", "LLL"]],
	"small": [[], ["M"], ["M"], ["MMM"]],
	"aside": [[], ["L"], ["LL."], ["LL..."]],
	"down": [[], ["L"], ["LLL"], ["LLLL."]],
	"yawn": [[], ["M"], ["MMM", "LLL"], ["MMM", "MMM", "LLL"]],
}
const NOSES := {"plain": [[], [], [], ["N"]], "broad": [[], [], ["N"], ["NNN"]], "long": [[], [], ["N"], ["N", "N"]]}
# How far each mouth's lips go from the skin towards red.
const LIPS := {"plain": 0.0, "full": 0.14, "thin": -0.22}
# Glasses go on after the eyes. Plain ones are a frame round the sides and bottom of each eye, F, as high as the white of it
# and never across the top or beside the lid, or they'd be a frown. Sunnies are lenses, S, where the eyes would be, with a
# glint, Q, up close.
const FRAMES := [[], ["F F"], ["F..F F..F", "FFFF FFFF"], ["F...F F...F", "F...F F...F", "FFFFF FFFFF"]]
const LENSES := [["S S"], ["SS SS"], ["SS SS", "SS SS"], ["QSS QSS", "SSS SSS", "SSS SSS"]]
const FRAME := Color("6e6157")
const LENS := Color("36424d")
const GLINT := Color("a9bccb")
# The eyes that are simply open, which round or hooded ones change. Shut, squinting or glad eyes are the same for everyone.
const OPEN := ["open", "bright", "left", "right"]
# Any darker than this has bright eyes.
const DARK_SKIN := 0.42
# A drop of sweat running down, and how far it's got.
const DROP := [[], [], ["S"], ["S", "S"]]
const DROPS := 3
# How far over the middle of the eye the bottom row of each is, for eyes as tall as EYE_ROWS. Taller ones go further down.
const BROWS_AT := [0, 0, 1, 2]
const EYES_AT := [0, 0, -1, -1]
const EYE_ROWS := [1, 1, 2, 3]
const SWEAT := Color("d9f2f5")
const TONGUE := Color("e07a78")


# How many times a look's been turned into its part of a face's name, so the tests can see it's not every frame.
static var keys_made := 0
# How many people here wear each face key. Once nobody does, let_go can let its faces go.
static var wearers := {}


# The part of a face's name that comes from their look. Worked out once, when they put it on.
static func key_of(look: Dictionary) -> String:
	keys_made += 1
	look = Looks.filled(look)
	return str(FIELDS.map(func(field): return look[field]))


# Someone here has stopped wearing one face key and started on another. Either can be "".
static func wore(was: String, now: String) -> void:
	if was != "":
		wearers[was] = wearers.get(was, 0) - 1
		if wearers[was] <= 0:
			wearers.erase(was)
	if now != "":
		wearers[now] = wearers.get(now, 0) + 1


# Lets go of every face whose key nobody here wears, so a day of strangers doesn't fill the memory. Everyone still here keeps
# every face they've pulled, blinks included.
static func let_go() -> void:
	for name: String in Blocks.kept.keys():
		if name.begins_with("far face ") and name.contains("[") and not wearers.has(name.substr(name.find("["))):
			Blocks.kept.erase(name)


# key is key_of(look), if it's to hand. is_shut is for a blink, with the rest of the face as it was.
static func of(look: Dictionary, by: Vector3, face := "plain", is_shut := false, key := "") -> Mesh:
	var how: Dictionary = FACES[face]
	var eyes: String = "shut" if is_shut else how.eyes
	if key == "":
		key = key_of(look)
	return Blocks.keep("far face %s %s %s %s" % [how.brows, eyes, how.mouth, key], _make.bind(look, by, how, eyes))


# One drop on the side of their head, this far down out of DROPS.
static func drop(by: Vector3, down: int) -> Mesh:
	return Blocks.keep("far face drop %d" % down, func():
		var drawing := _Drawing.new({"S": SWEAT})
		for size in 4:
			drawing.add(DROP[size], size, TEMPLE * by, Vector3(0.35, 0.0, 1.0), Vector2i(0, -down), 1)
		return drawing.mesh(by))


static func paint(by: Vector3) -> ShaderMaterial:
	return Blocks.keep("far face", func():
		var out := ShaderMaterial.new()
		out.shader = preload("res://view/far_face.gdshader")
		Blocks.soften(out)
		out.set_shader_parameter("middle", MIDDLE * by)
		out.set_shader_parameter("face_width", FACE_WIDTH * by.x)
		return out)


static func _make(look: Dictionary, by: Vector3, how: Dictionary, eyes: String) -> Mesh:
	look = Looks.filled(look)
	var skin: Color = PlainLook.SKINS[look.skin]
	var lips := skin.lerp(Color("8a3b34"), 0.62 + LIPS[look.mouth]) if look.gender == "male" else skin.lerp(Color("b8574c"), 0.68 + LIPS[look.mouth])
	if eyes == "open" and skin.get_luminance() < DARK_SKIN:
		eyes = "bright"
	var drawing := _Drawing.new({"K": Figure.INK, "G": Figure.TEETH, "W": Figure.TEETH, "D": skin.darkened(0.16), "E": skin.lerp(Figure.INK, 0.4), "B": PlainLook.hair(look).darkened(0.25), "L": lips, "l": lips.lerp(skin, 0.45),
		"M": Figure.MOUTH_DARK, "T": TONGUE, "N": skin.darkened(0.14), "F": FRAME, "S": LENS, "Q": GLINT})
	for size in 4:
		var drawn_eyes: Array = LENSES[size] if look.glasses == "sunnies" else _eyes_of(eyes, size, look.eyes)
		for side in [-1, 1]:
			var at := (EYE + Vector3(side * EYES_OUT[size], 0.0, 0.0)) * by
			var normal := Vector3(side * 0.6, 0.0, 1.0)
			for pair in [[BROWS[how.brows][size], BROWS_AT[size], false], [drawn_eyes, EYES_AT[size], true]]:
				var rows: Array = pair[0].map(func(row): return row.split(" ")[0 if side < 0 else 1])
				drawing.swaps = eyes in OUTWARDS and size in [1, 2]
				var lower: int = maxi(rows.size() - EYE_ROWS[size], 0) if pair[2] else 0
				drawing.add(rows, size, at, normal, Vector2i(0, pair[1] - lower), side)
			drawing.swaps = false
			if look.glasses == "plain" and size > 0:
				var rows: Array = FRAMES[size].map(func(row): return row.split(" ")[0 if side < 0 else 1])
				# One square beside each eye far off. Closer, round each from one side to the other, starting under it.
				var from := Vector2i(side * 2, EYES_AT[size]) if size == 1 else Vector2i(-side, EYES_AT[size] - 1)
				drawing.add(rows, size, at, normal, from, side)
		drawing.add(NOSES[look.nose][size], size, NOSE * by, Vector3.BACK, Vector2i.ZERO, 0)
		var mouth: Array = MOUTHS[how.mouth][size]
		# Full lips have a soft lower one up close.
		if look.mouth == "full" and size == 3:
			var wide: int = mouth.back().length()
			mouth = mouth + ["l".repeat(wide) if wide < 3 else "." + "l".repeat(wide - 2) + "."]
		drawing.add(mouth, size, MOUTH * by, Vector3.BACK, Vector2i(0, 1 - mouth.size() if size == 3 else 0), 0)
	return drawing.mesh(by)


# An open eye's rows, for someone whose eyes are round or hooded. Round ones have a pupil a row taller, and hooded ones a lid
# where the lashes would be, or over half the eye further off. Any other eyes, shut or squinting or glad, are everyone's.
static func _eyes_of(eyes: String, size: int, kind: String) -> Array:
	var rows: Array = EYES[eyes][size].duplicate()
	if not eyes in OPEN or kind == "plain" or size == 0:
		return rows
	if kind == "round":
		var first := 0
		while first < rows.size() and not rows[first].contains("K"):
			first += 1
		if first == rows.size():
			return rows
		var above := ""
		for i in rows[first].length():
			var here: String = rows[first][i]
			above += "K" if here == "K" else " " if here == " " else rows[first - 1][i] if first > 0 else "."
		if first > 0:
			rows[first - 1] = above
		else:
			rows.push_front(above)
		return rows
	if size == 3:
		rows[0] = rows[0].replace("E", "D")
	elif size == 2:
		for i in range(1, rows.size()):
			rows[i] = rows[i].replace("W", "D")
	return rows


# Rows of letters, as squares that far_face.gdshader puts on whole pixels.
class _Drawing:
	# Whether what's added next swaps its two columns over once it's turned to the side. far_face.gdshader does it.
	var swaps := false
	var _inks: Dictionary
	var _spots := PackedVector3Array()
	var _normals := PackedVector3Array()
	var _colors := PackedColorArray()
	var _corners := PackedVector2Array()
	var _kinds := PackedVector2Array()
	var _order := PackedInt32Array()


	func _init(inks: Dictionary) -> void:
		_inks = inks


	# from is where the bottom row starts: from the nose outwards for one of a pair, which side tells apart, or else across the
	# middle.
	func add(rows: Array, size: int, at: Vector3, normal: Vector3, from: Vector2i, side: int) -> void:
		for row in rows.size():
			var line: String = rows[row]
			var first: int = 1 - line.length() if side < 0 else 0 if side > 0 else -(line.length() / 2)
			for column in line.length():
				if line[column] == ".":
					continue
				var corner := Vector2(first + column + from.x, rows.size() - 1 - row + from.y)
				var start := _spots.size()
				for one in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]:
					_spots.append(at)
					_normals.append(normal.normalized())
					_colors.append(_inks[line[column]])
					_corners.append(corner + one)
					_kinds.append(Vector2(size + (SWAPS if swaps else 0.0), 0.5 - side * 0.5))
				_order.append_array([start, start + 1, start + 2, start, start + 2, start + 3])


	func mesh(by: Vector3) -> Mesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _spots
		arrays[Mesh.ARRAY_NORMAL] = _normals
		arrays[Mesh.ARRAY_COLOR] = _colors
		arrays[Mesh.ARRAY_TEX_UV] = _corners
		arrays[Mesh.ARRAY_TEX_UV2] = _kinds
		arrays[Mesh.ARRAY_INDEX] = _order
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(0, FarFace.paint(by))
		return out
