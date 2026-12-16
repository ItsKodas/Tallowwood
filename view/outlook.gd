class_name Outlook
extends RefCounted

# What I can see from where I'm standing: how far it is to the nearest wall each way round. Windows and open doors don't stop
# it, so from indoors that's a cone out through each of them. A picture one pixel high says the same to indoors_only.gdshader.

const WAYS := 720
const TURN := TAU / WAYS
# It gets darker from here, and nothing's seen past the end. The same as in the shader.
const SEES_TO := 17.0
const FADES_FROM := 10.0
# How far into a wall still counts as seen, so its face is.
const INTO := 0.2

var picture := ImageTexture.create_from_image(Image.create_empty(WAYS, 1, false, Image.FORMAT_RF))
var eye := Vector2.ZERO

static var _directions := PackedVector2Array()
var _far := PackedFloat32Array()


func _init() -> void:
	if _directions.is_empty():
		for i in WAYS:
			_directions.append(Vector2.from_angle(i * TURN))
	_far.resize(WAYS)
	_far.fill(SEES_TO)


# walls are lines that can't be seen through, two ends for each, one after another.
func look(from: Vector2, walls: PackedVector2Array) -> void:
	eye = from
	_far.fill(SEES_TO)
	for i in range(0, walls.size(), 2):
		var a := walls[i] - from
		if a.length_squared() > SEES_TO * SEES_TO:
			continue
		var b := walls[i + 1] - from
		var along := b - a
		var flat := a.cross(along)
		# Looking right along it.
		if absf(flat) < 0.0005:
			continue
		var first := a.angle()
		var wide := angle_difference(first, b.angle())
		if wide < 0.0:
			first += wide
			wide = -wide
		for way in range(ceili(first / TURN - 0.01), floori((first + wide) / TURN + 0.01) + 1):
			var at := posmod(way, WAYS)
			var across := _directions[at].cross(along)
			if across != 0.0:
				var far := flat / across
				if far >= 0.0 and far < _far[at]:
					_far[at] = far
	picture.update(Image.create_from_data(WAYS, 1, false, Image.FORMAT_RF, _far.to_byte_array()))


# Whether any of what's here can be seen. reach is how far it goes from the middle.
func sees(at: Vector2, reach := 0.0) -> bool:
	var off := at - eye
	var far := off.length()
	if far <= reach + INTO:
		return true
	if far - reach > SEES_TO:
		return false
	var half := ceili(asin(minf(reach / far, 1.0)) / TURN)
	var middle := roundi(off.angle() / TURN)
	for way in range(middle - half, middle + half + 1):
		if _far[posmod(way, WAYS)] + INTO >= far - reach:
			return true
	return false


# The ends of a wall on this edge.
static func ends(edge: Vector2i) -> PackedVector2Array:
	var middle := Edges.middle(edge)
	var half := Vector2(0.0, 0.5) if edge.x & 1 == 0 else Vector2(0.5, 0.0)
	return PackedVector2Array([middle - half, middle + half])
