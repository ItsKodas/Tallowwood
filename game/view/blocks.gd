class_name Blocks
extends RefCounted

# Builds one mesh out of plain colored shapes. One mesh is one thing to draw, however many shapes are in it.
# Positions are in map units: x and z along the map, y up. Colors from lamp() light up after dark.

# Materials and meshes that many things share, by name. Main empties it on the way out.
static var kept := {}
# Who's hidden, as go_thin() was last told: [Vector4(middle, how hidden)].
static var thin := []

const VIVID := 0.62
# What matte and everything ordinary gets. See block.gdshaderinc.
const MATTE_LIFT := 0.13
const PEOPLE_LIFT := 0.24
const PEOPLE_SUNLIT := 0.2
const PEOPLE_DEPTH := 1.3
# How much of the season a bush takes on, where long grass takes it all.
const BUSH_TURNS := 0.45
# How high crops are to the wind, and how much of it they give to.
const CROP_TALL := 1.3
const CROP_GIVES := 0.55

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()


static func keep(name: String, make: Callable) -> Resource:
	if not kept.has(name):
		kept[name] = make.call()
	return kept[name]


# What nearly every block is made of.
static func matte() -> ShaderMaterial:
	return keep("matte", _shaded.bind(preload("res://view/block.gdshader")))


# For the walls between me and the room I'm in, on the way down, and the low ones that come instead. See cutaway.gdshaderinc.
# A building with no roof has its own, because nothing else there goes.
static func falling(is_open := false) -> ShaderMaterial:
	return keep("falling %s" % is_open, _fading.bind(1))


static func rising(is_open := false) -> ShaderMaterial:
	return keep("rising %s" % is_open, _fading.bind(2))


static func _fading(fades: int) -> ShaderMaterial:
	var out := _shaded(preload("res://view/block.gdshader"))
	out.set_shader_parameter("fades", fades)
	return out


# What can still be seen of them.
static func seen_through() -> ShaderMaterial:
	return keep("seen through", func():
		var out := ShaderMaterial.new()
		out.shader = preload("res://view/seen_through.gdshader")
		return out)


# tall is from tall_of, so a tree's moves with it.
static func hole(tall := 0.0) -> ShaderMaterial:
	return keep("hole %s" % tall, func():
		var out := ShaderMaterial.new()
		out.shader = preload("res://view/hole.gdshader")
		out.set_shader_parameter("tall", tall)
		return out)


static func glass(fades := false, is_open := false) -> ShaderMaterial:
	return keep("glass %s %s" % [fades, is_open], func():
		var out := ShaderMaterial.new()
		out.shader = preload("res://view/glass.gdshader")
		out.set_shader_parameter("fades", 1 if fades else 0)
		return out)


# For goods and anything else people carry, so it stands out even with the light behind it.
static func vivid() -> ShaderMaterial:
	return keep("vivid", _shaded.bind(preload("res://view/block.gdshader"), VIVID, 1.0))


# For the counter, prep table, workbench and fridge, which stay readable at night.
static func work() -> ShaderMaterial:
	return keep("work", _shaded.bind(preload("res://view/block.gdshader"), MATTE_LIFT, 1.0))


# For people, and for what's in their hands. It looks the same as vivid, but it never goes thin.
static func person() -> ShaderMaterial:
	return keep("person", _shaded.bind(preload("res://view/person.gdshader"), VIVID, 1.0))


# The same for skin, hair and clothes, whose colors come out much nearer to how they were picked.
static func people() -> ShaderMaterial:
	return keep("people", func():
		var out := _shaded(preload("res://view/person.gdshader"), PEOPLE_LIFT, 1.0)
		out.set_shader_parameter("depth", PEOPLE_DEPTH)
		soften(out)
		return out)


static func soften(material: ShaderMaterial) -> void:
	material.set_shader_parameter("lift", PEOPLE_LIFT)
	material.set_shader_parameter("softly", 0.75)
	material.set_shader_parameter("sunlit", PEOPLE_SUNLIT)


# For trees, whose leaves go thinner than their trunks. what is one of WildLook.THINS.
static func tree(what: String) -> ShaderMaterial:
	return keep("tree " + what, _tree.bind(what))


# Everything of the land's own that moves in the wind. Crops are ours, so they aren't in it: they grow indoors too.
static func growing() -> Array:
	return [bush(), sapling()] + WildLook.THINS.keys().map(tree)


# How high the top of what this is made of is, for the wind, or 0 for anything that keeps still.
static func tall_of(material: Material) -> float:
	return material.get_shader_parameter("tall") if material is ShaderMaterial and material.get_shader_parameter("tall") != null else 0.0


# For grass, wires and bulbs: too thin to have a dark line drawn around them.
static func fine() -> ShaderMaterial:
	return keep("fine", _shaded.bind(preload("res://view/fine.gdshader")))


# The same two for what grows or lies about on the land, which stops at walls. See indoors.gdshaderinc.
static func wild() -> ShaderMaterial:
	return keep("wild", _shaded.bind(preload("res://view/block.gdshader")))


static func wild_fine() -> ShaderMaterial:
	return keep("wild fine", _turning.bind(preload("res://view/fine.gdshader"), 1.0))


# For bushes, whose green goes some of the way with the season. See season.gdshaderinc.
static func bush() -> ShaderMaterial:
	return keep("bush", _swaying.bind(WildLook.TALL.bush, 1.0, BUSH_TURNS))


static func sapling() -> ShaderMaterial:
	return keep("sapling", _swaying.bind(WildLook.TALL.sapling, 1.0, 0.0))


# For what's growing in our own soil, which gives less than what's wild. As bright as vivid, so it's easy to see how it's going.
static func crop() -> ShaderMaterial:
	return keep("crop", _swaying.bind(CROP_TALL, CROP_GIVES, 0.0, VIVID, 1.0))


static func _swaying(tall: float, gives: float, turns: float, lift := MATTE_LIFT, lifts_at_night := 0.0) -> ShaderMaterial:
	var out := _shaded(preload("res://view/tree.gdshader"), lift, lifts_at_night)
	out.set_shader_parameter("tall", tall)
	out.set_shader_parameter("gives", gives)
	out.set_shader_parameter("turns", turns)
	return out


static func _turning(shader: Shader, turns: float) -> ShaderMaterial:
	var out := _shaded(shader)
	out.set_shader_parameter("turns", turns)
	return out


static func roof() -> ShaderMaterial:
	return keep("roof", _hanging.bind(preload("res://view/roof.gdshader")))


# The ends and edges of one.
static func eaves() -> ShaderMaterial:
	return keep("eaves", _hanging.bind(preload("res://view/block.gdshader")))


# Gutters and downpipes, which go right down to the walls' feet when I'm inside. See Gutters.
static func gutters() -> ShaderMaterial:
	return keep("gutters", func():
		var out := _shaded(preload("res://view/block.gdshader"))
		out.set_shader_parameter("over_from", 0.3)
		return out)


# Rain dripping, running and pouring off roofs.
static func roof_water() -> ShaderMaterial:
	return keep("roof water", func():
		var out := _painted(preload("res://view/roof_water.gdshader"))
		out.set_shader_parameter("over_from", -1.0)
		return out)


# How hard it's raining on every roof, and how heavy the rain is, both from 0 to 1.
static func rain_on_roofs(wet: float, heavy: float) -> void:
	for material in [roof(), roof_water()]:
		material.set_shader_parameter("wet", wet)
		material.set_shader_parameter("heavy", heavy)


# What's up under a roof from in the room: the back of its ends, and what a lamp hangs by. See lining.gdshader.
static func lining() -> ShaderMaterial:
	return keep("lining", _shaded.bind(preload("res://view/lining.gdshader")))


static func _hanging(shader: Shader) -> ShaderMaterial:
	var out := _shaded(shader)
	out.set_shader_parameter("over_from", 1.4)
	return out


# Christmas bulbs, which twinkle. See bulbs.gdshader.
static func bulbs() -> ShaderMaterial:
	return keep("bulbs", _shaded.bind(preload("res://view/bulbs.gdshader")))


# For things that shine by themselves, whatever the light.
static func bright() -> ShaderMaterial:
	return keep("bright", _painted.bind(preload("res://view/shining.gdshader")))


# How bright every lamp and window is, from 0 to 1.
static func light_lamps(brightness: float) -> void:
	for material in [matte(), falling(), falling(true), rising(), rising(true), vivid(), work(), person(), people(), fine(), wild(), wild_fine(), roof(), eaves(), gutters(), roof_water(), bulbs(), crop()] + growing():
		material.set_shader_parameter("lamps", brightness)


# The pale edge around what my tool would hit.
static func picked() -> ShaderMaterial:
	return keep("picked", _shaded.bind(preload("res://view/picked.gdshader")))


# people are who something hides: the middle of each, and how hidden they are. See thin.gdshaderinc.
static func go_thin(people: Array) -> void:
	thin = people.duplicate()
	var hidden := PackedVector4Array(people)
	hidden.resize(Session.MOST_PLAYERS)
	for material in [matte(), falling(), falling(true), rising(), rising(true), vivid(), work(), crop(), picked(), wild(), roof(), eaves(), gutters(), roof_water(), glass(), glass(true), glass(true, true)] + growing():
		material.set_shader_parameter("hidden", hidden)
		material.set_shader_parameter("hidden_count", mini(people.size(), Session.MOST_PLAYERS))


# room has a white pixel for every tile of the building I'm in, and shut is how far in I am, from 0 to 1. See cutaway.gdshaderinc.
# bounce is how much daylight there is all around it.
static func cut_away(room: Texture2D, shut: float, bounce := Color.BLACK, beams := {}) -> void:
	for material in [matte(), falling(), rising(), vivid(), work(), crop(), fine(), wild(), wild_fine(), roof(), eaves(), gutters(), roof_water(), glass(), glass(true), Houses.plan_paint(), Houses.plan_paint(true)] + MoveLooks.paints() + growing():
		material.set_shader_parameter("room", room)
		material.set_shader_parameter("shut", shut)
		material.set_shader_parameter("bounce", Vector3(bounce.r, bounce.g, bounce.b))
		_shine_in(material, beams, 1.0)
	for material in [person(), people(), kept.get("far face")]:
		if material != null:
			material.set_shader_parameter("bounce", Vector3(bounce.r, bounce.g, bounce.b) * shut)
			_shine_in(material, beams, shut)


# beams is {from, to, color} from Houses. See sunglow.gdshaderinc.
static func _shine_in(material: ShaderMaterial, beams: Dictionary, share: float) -> void:
	material.set_shader_parameter("beam_count", beams.get("to", []).size())
	if not beams.is_empty():
		material.set_shader_parameter("beams_from", beams.from)
		material.set_shader_parameter("beams_to", beams.to)
		material.set_shader_parameter("beam_color", Vector3(beams.color.r, beams.color.g, beams.color.b) * share)


# floors has a white pixel for every tile that's walled in.
static func keep_plants_out(floors: Texture2D) -> void:
	for material in [wild(), wild_fine(), picked()] + growing():
		material.set_shader_parameter("floors", floors)


static func _shaded(shader: Shader, lift := MATTE_LIFT, lifts_at_night := 0.0) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = shader
	out.set_shader_parameter("lift", lift)
	out.set_shader_parameter("lifts_at_night", lifts_at_night)
	return out


static func _tree(what: String) -> ShaderMaterial:
	var out := _shaded(preload("res://view/tree.gdshader"))
	for field in WildLook.THINS[what]:
		out.set_shader_parameter(field, WildLook.THINS[what][field])
	out.set_shader_parameter("blooms", WildLook.BLOOMS.get(what, 0))
	out.set_shader_parameter("tall", WildLook.TALL[what])
	return out


static func _painted(shader: Shader) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = shader
	return out


static func lamp(color: Color) -> Color:
	return Color(color, 0.0)


func box(middle: Vector3, size: Vector3, color: Color, turn := Basis.IDENTITY) -> Blocks:
	var half := size / 2.0
	for axis in 3:
		for side in [-1.0, 1.0]:
			var out := Vector3.ZERO
			out[axis] = side
			var a := Vector3.ZERO
			a[(axis + 1) % 3] = 1.0
			var b := out.cross(a)
			var corners := []
			for corner in [a + b, a - b, -a - b, -a + b]:
				corners.append(middle + turn * ((out + corner) * half))
			_flat(corners, turn * out, color)
	return self


# One flat side of something, with its corners in order round the edge.
func face(corners: Array, normal: Vector3, color: Color) -> Blocks:
	_flat(corners, normal, color)
	return self


# A cylinder or a cone standing on a point, or lying down if turned.
func tube(bottom: Vector3, height: float, radius: float, top_radius: float, color: Color, sides := 8, turn := Basis.IDENTITY) -> Blocks:
	var low := []
	var high := []
	for i in sides:
		var around := Vector3.FORWARD.rotated(Vector3.UP, (i + 0.5) * TAU / sides)
		low.append(bottom + turn * (around * radius))
		high.append(bottom + turn * (around * top_radius + Vector3.UP * height))
	for i in sides:
		var next := (i + 1) % sides
		var normal: Vector3 = (high[next] - low[i]).cross(high[i] - low[next])
		var middle: Vector3 = (low[i] + low[next]) / 2.0 - bottom
		normal = normal.normalized() * signf(normal.dot(middle - turn * Vector3.UP * middle.dot(turn * Vector3.UP)))
		_flat([low[i], low[next], high[next], high[i]], normal, color)
	_flat(high, turn * Vector3.UP, color)
	_flat(low, turn * Vector3.DOWN, color)
	return self


# A body part: eight-sided rings from the bottom up, each [height, half as wide, half as deep, across, forward].
func loft(rings: Array, color: Color, at := Vector3.ZERO) -> Blocks:
	var rounds := rings.map(_round.bind(at))
	for i in rounds.size() - 1:
		var inside: Vector3 = (rounds[i][0] + rounds[i][4] + rounds[i + 1][0] + rounds[i + 1][4]) / 4.0
		for side in 8:
			var next := (side + 1) % 8
			var corners := [rounds[i][side], rounds[i][next], rounds[i + 1][next], rounds[i + 1][side]]
			var normal: Vector3 = (corners[2] - corners[0]).cross(corners[3] - corners[1]).normalized()
			var out: Vector3 = (corners[0] + corners[2]) / 2.0 - inside
			_flat(corners, normal * (1.0 if normal.dot(out) >= 0.0 else -1.0), color)
	_flat(rounds.back(), Vector3.UP, color)
	_flat(rounds[0], Vector3.DOWN, color)
	return self


static func _round(ring: Array, at: Vector3) -> Array:
	var middle := at + Vector3(ring[3] if ring.size() > 3 else 0.0, ring[0], ring[4] if ring.size() > 4 else 0.0)
	var flat := 0.64
	return [Vector2(flat, 1), Vector2(1, flat), Vector2(1, -flat), Vector2(flat, -1), Vector2(-flat, -1), Vector2(-1, -flat), Vector2(-1, flat), Vector2(-flat, 1)].map(
		func(spot): return middle + Vector3(spot.x * ring[1], 0.0, spot.y * ring[2]))


# A rounded lump: leaves, stones, hats.
func lump(middle: Vector3, size: Vector3, color: Color, sides := 7) -> Blocks:
	var rings := [[-0.5, 0.45], [-0.2, 0.95], [0.18, 0.9], [0.5, 0.4]]
	for ring in 3:
		var low := []
		var high := []
		for i in sides:
			var around := Vector3.FORWARD.rotated(Vector3.UP, (i + 0.5 * (middle.x + middle.z)) * TAU / sides) * 0.5
			low.append(middle + (around * rings[ring][1] + Vector3.UP * rings[ring][0]) * size)
			high.append(middle + (around * rings[ring + 1][1] + Vector3.UP * rings[ring + 1][0]) * size)
		for i in sides:
			var next := (i + 1) % sides
			var outwards: Vector3 = ((low[i] + high[next]) / 2.0 - middle) / (size * size)
			_flat([low[i], low[next], high[next], high[i]], outwards.normalized(), color)
		if ring == 2:
			_flat(high, Vector3.UP, color)
	return self


# One leaf from where it's held to its tip, seen from both sides: its half by the stem and its half by the tip, then both again from behind.
func leaf(root: Vector3, tip: Vector3, wide: float, color: Color) -> Blocks:
	var middle := root.lerp(tip, 0.45)
	var outwards := Vector3(root.x, 0.0, root.z)
	var side := (tip - root).cross(outwards).normalized() * wide * 0.5
	var normal := (outwards + Vector3.UP * 0.6).normalized()
	for corners: Array in [[root, middle + side, middle - side], [tip, middle - side, middle + side], [root, middle - side, middle + side], [tip, middle + side, middle - side]]:
		for corner: Vector3 in corners:
			_points.append(corner)
			_normals.append(normal)
			_colors.append(color)
	return self


# All of it so far, this much of the way to one color but as light or dark as it was next to the rest.
func tint(to: Color, much: float) -> Blocks:
	for i in _colors.size():
		var was := _colors[i]
		var tinted := was.lerp(to * lerpf(0.6, 1.25, was.get_luminance()), much)
		tinted.a = was.a
		_colors[i] = tinted
	return self


# How many corners so far, so a piece added after can be told apart.
func size() -> int:
	return _points.size()


# Makes the corners from from up to to (or the end) by times as far from middle, side to side and front to back.
func widen(from: int, middle: Vector3, by: float, to := -1) -> void:
	var stretch := Vector3(by, 1.0, by)
	for i in range(from, _points.size() if to < 0 else to):
		_points[i] = middle + (_points[i] - middle) * stretch
		_normals[i] = (_normals[i] / stretch).normalized()


# Turns the corners from from on by turn, about 0, 0, 0, then moves them by at: for shapes such as a loft or a lump that can't
# be turned as they're made.
func turn_from(from: int, turn: Basis, at := Vector3.ZERO) -> void:
	for i in range(from, _points.size()):
		_points[i] = at + turn * _points[i]
		_normals[i] = (turn * _normals[i]).normalized()


# by makes it that much bigger each way. A person's shared shapes carry how much of each of their colours every corner takes,
# in uv and uv2; see PersonLook.
func mesh(material: Material = matte(), by := Vector3.ONE, uv := PackedVector2Array(), uv2 := PackedVector2Array()) -> ArrayMesh:
	var out := ArrayMesh.new()
	if _points.is_empty():
		return out
	if by != Vector3.ONE:
		for i in _points.size():
			_points[i] *= by
			_normals[i] = (_normals[i] / by).normalized()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	if not uv.is_empty():
		arrays[Mesh.ARRAY_TEX_UV] = uv
	if not uv2.is_empty():
		arrays[Mesh.ARRAY_TEX_UV2] = uv2
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	out.surface_set_material(0, material)
	return out


func node(material: Material = matte()) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = mesh(material)
	return out


# Corners go round the edge either way. Godot draws the side they go clockwise from.
func _flat(corners: Array, normal: Vector3, color: Color) -> void:
	var order := corners.duplicate()
	if (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(normal) > 0.0:
		order.reverse()
	for i in range(1, order.size() - 1):
		# One at a time, as making a list of three each time takes three times as long, and a big roof has thousands.
		_points.append(order[0])
		_points.append(order[i])
		_points.append(order[i + 1])
		_normals.append(normal)
		_normals.append(normal)
		_normals.append(normal)
		_colors.append(color)
		_colors.append(color)
		_colors.append(color)
