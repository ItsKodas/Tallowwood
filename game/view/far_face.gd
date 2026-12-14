class_name FarFace
extends RefCounted

# The face of someone out on the land, where a whole head is only 5 to 15 pixels wide. Blocks that small come out as smudges, so
# the eyes, brows, nose and mouth are drawn here a pixel at a time instead, after the ones Figure has. See far_face.gdshader.

const FIELDS := ["gender", "skin", "hair_color", "beard"]
# Where each is on Figure's head, and which way it looks.
const EYE := Vector3(0.054, 0.148, 0.134)
const NOSE := Vector3(0.0, 0.112, 0.14)
const MOUTH := Vector3(0.0, 0.056, 0.13)
const MIDDLE := Vector3(0.0, 0.11, 0.13)
const FACE_WIDTH := 0.262

# From far off to close up. Eyes are the one on the right of the picture, from the nose outwards, and the other's the mirror of it.
# K is dark, W white, B brow, L lips and N nose.
const EYES := {
	"male": [["K"], ["K", "K"], ["BB", "KW", "KW"], ["BBB", "...", "KKW", "KKW", "KKW"]],
	"female": [["K"], ["K", "K"], ["KW", "KW", "KW"], ["BBB", "...", "KKW", "KKW", "KKW"]],
}
const SHUT := [["K"], ["K"], ["KK"], ["KKK"]]
# Which row from the bottom is level with the middle of the eye.
const EYE_LEVEL := [0, 1, 1, 1]
const NOSES := [[], [], [], ["N", "N"]]
const MOUTHS := [[], ["L"], ["L.L", ".L."], ["L...L", ".LLL."]]


static func of(look: Dictionary, by: Vector3, is_asleep := false) -> Mesh:
	return Blocks.keep("far face %s %s" % [is_asleep, FIELDS.map(func(field): return look[field])], _make.bind(look, by, is_asleep))


static func paint(by: Vector3) -> ShaderMaterial:
	return Blocks.keep("far face", func():
		var out := ShaderMaterial.new()
		out.shader = preload("res://view/far_face.gdshader")
		Blocks.soften(out)
		out.set_shader_parameter("middle", MIDDLE * by)
		out.set_shader_parameter("face_width", FACE_WIDTH * by.x)
		return out)


static func _make(look: Dictionary, by: Vector3, is_asleep: bool) -> Mesh:
	var skin: Color = PlainLook.SKINS[look.skin]
	var lips := skin.lerp(Color("a3473f"), 0.62 if look.gender == "male" else 0.8)
	var inks := {"K": Figure.INK, "W": Figure.TEETH, "B": PlainLook.hair(look).darkened(0.25), "L": lips, "N": skin.darkened(0.22)}
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for size in 4:
		for side in [-1, 1]:
			var rows: Array = SHUT[size] if is_asleep else EYES[look.gender][size]
			_draw(tool, rows, size, EYE * Vector3(side, 1.0, 1.0) * by, Vector3(side * 0.6, 0.0, 1.0), Vector2i(0, 0 if is_asleep else EYE_LEVEL[size]), side, inks)
		if not NOSES[size].is_empty():
			_draw(tool, NOSES[size], size, NOSE * by, Vector3.BACK, Vector2i.ZERO, 0, inks)
		if not MOUTHS[size].is_empty():
			_draw(tool, MOUTHS[size], size, MOUTH * by, Vector3.BACK, Vector2i(MOUTHS[size][0].length() / 2, 0), 0, inks)
	var out := tool.commit()
	out.surface_set_material(0, paint(by))
	return out


# from is which pixel of it goes right on the spot, counting from the left and from the bottom. side is -1 to mirror it.
static func _draw(tool: SurfaceTool, rows: Array, size: int, at: Vector3, normal: Vector3, from: Vector2i, side: int, inks: Dictionary) -> void:
	for row in rows.size():
		for column in rows[row].length():
			var ink: String = rows[row][column]
			if ink == ".":
				continue
			var x: int = -column if side < 0 else column - from.x
			var y: int = rows.size() - 1 - row - from.y
			for corner in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				tool.set_color(inks[ink])
				tool.set_normal(normal.normalized())
				tool.set_uv(Vector2(x, y) + corner)
				tool.set_uv2(Vector2(size, 0.5 - side * 0.5))
				tool.add_vertex(at)
