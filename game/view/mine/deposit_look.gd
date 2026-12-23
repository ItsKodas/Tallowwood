class_name DepositLook
extends Node3D

# The lumps of ore people have dug up to (see Deposits), in the mine's own cells: each one boulder a bit under waist high, in a hollow in
# the rock its own size. It's made in two halves that meet along its crack, so the crack's a real gap between them once a light's found it,
# a third at a time, and there's nothing to see there before. HillLook cuts down whatever rock would hide one.

# How high each size is, and how far its foot keeps off the edge of its tiles.
const HIGH: Array[float] = [0.66, 0.74, 0.82]
const EGG_HIGH := 0.8
const OFF_EDGE := 0.1
const EGG_OFF_EDGE := 0.3
# Round the boulder from the floor up: how wide it is there, and how high up that is, as shares of the whole.
const ROUND := [Vector2(1.0, 0.0), Vector2(1.03, 0.34), Vector2(0.92, 0.74), Vector2(0.7, 0.96)]
const EGG_ROUND := [Vector2(0.62, 0.0), Vector2(0.93, 0.2), Vector2(1.0, 0.48), Vector2(0.84, 0.78), Vector2(0.52, 0.96)]
# How square its corners are: 2 is round.
const SQUARE := 3.2
# How many pieces it's in for each tile along the crack, and how far each corner's off where it'd be.
const PIECES := 3
const ROUGH := 0.075
# The crack: how far it is from its middle to each lip, how deep it goes, how far it wanders to either side, and how
# much lower the rock is at each lip.
const GAP := 0.1
const DEEP := 0.34
const WANDERS := Vector2(0.03, 0.14)
const DIPS := 0.045
# How wide the fresh edge along a lip is, and how often there's one.
const LIP_WIDE := 0.065
const LIPS := 0.6
# How much less ore there is right along the crack, so it's never lost in a patch of it.
const BARE := 0.3
# This share of the corners round the top of it has no ore, whichever boulder it is. And how much there is at a corner before any shows, as SHOWS is in
# deposit.gdshader.
const NO_ORE := 0.66
const SHOWS := 0.56

# A thunder egg's knobs, and how many of the ore's lumps stand out of a boulder for each of its tiles: how many, and how wide each is. And
# the stones round the foot of either.
const KNOBS := 15
const KNOB := Vector2(0.2, 0.32)
const LUMPS := 0.8
const LUMP := Vector2(0.13, 0.22)
const STONES := 1.6
const STONE := Vector2(0.12, 0.24)

const ROCKS := {
	Deposits.COPPER: [Color("6e584a"), Color("7a6252"), Color("5f4b41")],
	Deposits.EGG: [Color("8a7d76"), Color("7a6e69"), Color("978a82")],
}
const LIP := {Deposits.COPPER: Color("867468"), Deposits.EGG: Color("a89c94")}
const IN_CRACK := Color("2a1512")
const DEEPEST := Color("0c0608")

# {its first tile: [its node, what it was made from]}
var _drawn := {}


func _init(hill: HillLook) -> void:
	hill.put_together.connect(_show)
	hill.went.connect(_drop)


func _drop(piece: Vector2i) -> void:
	for first: Vector2i in _drawn.keys():
		if HillLook.piece_of(first) == piece:
			_forget(first)


func _forget(first: Vector2i) -> void:
	_drawn[first][0].queue_free()
	_drawn.erase(first)


# Every one that starts in a piece of the hill, as it is now.
func _show(piece: Vector2i) -> void:
	for cell in HillLook.tiles_of(piece):
		if Mine.deposit_at(cell) == cell:
			_show_one(cell)
		elif _drawn.has(cell):
			_forget(cell)


func _show_one(first: Vector2i) -> void:
	var byte := Mine.kind(first)
	var seen := Deposits.seen(Session.state, first)
	var from := [byte, seen.duplicate()]
	if _drawn.has(first):
		if _drawn[first][1] == from:
			return
		_forget(first)
	var node := MeshInstance3D.new()
	var middle := Rect2(Deposits.tiles(first, byte)).get_center()
	node.position = Vector3(middle.x, 0.0, middle.y)
	node.rotation.y = -PI / 2.0 * Deposits.turn_of(byte)
	node.mesh = boulder(Deposits.kind_of(byte), Deposits.size_of(byte), Hill.count_of(first), seen)
	add_child(node)
	_drawn[first] = [node, from]


# One boulder, with its crack along x, standing on the middle of its foot. The same number always makes the same one, however much of its
# crack shows.
static func boulder(kind: int, size: int, number: int, seen: Dictionary) -> ArrayMesh:
	var out := Facets.new()
	var luck := RandomNumberGenerator.new()
	luck.seed = number * 31 + 7
	var is_egg := kind == Deposits.EGG
	var half := Vector2(Deposits.SIZES[size]) / 2.0 - Vector2.ONE * (EGG_OFF_EDGE if is_egg else OFF_EDGE)
	var high: float = EGG_HIGH if is_egg else HIGH[size]
	var many := Deposits.SIZES[size].x * PIECES
	var rings: Array = EGG_ROUND if is_egg else ROUND
	var ore := FastNoiseLite.new()
	ore.seed = luck.randi() & 0x7fffffff
	ore.frequency = 1.05
	# Where the crack runs: how far along, and how far to one side.
	var crack: Array[Vector2] = []
	var side := 1.0 if luck.randf() < 0.5 else -1.0
	for i in many + 1:
		var is_end := i in [0, many]
		crack.append(Vector2(lerpf(-half.x, half.x, float(i) / many) + (0.0 if is_end else luck.randf_range(-0.05, 0.05)), side * luck.randf_range(WANDERS.x, WANDERS.y) * (0.6 if is_egg else 1.0)))
		if luck.randf() < 0.75:
			side = -side
	# How open it is at each corner along it, from 0 to 1.
	var open := range(many + 1).map(func(i: int) -> float: return _open_at(float(i) / many, seen))
	var top: int = rings.size() - 1
	# The corners of each half, ring by ring from the floor up to the lip of the crack, each ring from one end of the crack to the other. Where
	# the halves meet they've the same corners, but for how open the crack is.
	var seam := {}
	var corners := {}
	for turn: float in [-1.0, 1.0]:
		var rows := []
		for ring in top + 3:
			var row := []
			for i in many + 1:
				var is_seam: bool = i in [0, many] or ring == top + 2
				var at: Vector3
				if is_seam and seam.has([ring, i]):
					at = seam[[ring, i]]
				else:
					at = _corner(crack[i], half, turn, rings, ring, high, SQUARE if not is_egg else 2.0)
					var rough := ROUGH * (0.6 if ring == 0 or ring > top else 1.0)
					at += Vector3(luck.randf_range(-rough, rough), luck.randf_range(-rough, rough) * (0.0 if ring == 0 else 0.6), luck.randf_range(-rough, rough))
					if is_seam:
						seam[[ring, i]] = at
				row.append(at)
			rows.append(row)
		corners[turn] = rows
	# How much more or less there is all over, so that every one has its share.
	var all := []
	for turn: float in corners:
		for row: Array in corners[turn].slice(2, top + 2):
			for at: Vector3 in row.slice(1, many):
				all.append(ore.get_noise_3dv(at) * 0.5 + 0.5)
	all.sort()
	var more: float = SHOWS - all[int(all.size() * NO_ORE)]
	var ore_at := func(at: Vector3) -> float: return ore.get_noise_3dv(at) * 0.5 + 0.5 + more if kind == Deposits.COPPER else 0.0
	for turn: float in [-1.0, 1.0]:
		var rows: Array = corners[turn]
		var spread := func(ring: int, i: int) -> Vector3:
			var at: Vector3 = rows[ring][i]
			if not (i in [0, many] or ring == top + 2):
				return at
			var much: float = open[i] * clampf(float(ring) / top, 0.0, 1.0)
			return at + Vector3(0.0, -DIPS * much, turn * GAP * much)
		for ring in top + 2:
			for i in many:
				var four: Array[Vector3] = [spread.call(ring, i), spread.call(ring, i + 1), spread.call(ring + 1, i + 1), spread.call(ring + 1, i)]
				var ores := []
				for k in 4:
					var is_by_crack: bool = ring + int(k > 1) == top + 2 or i + int(k in [1, 2]) in [0, many]
					ores.append(ore_at.call(four[k]) - (BARE if is_by_crack else 0.0))
				var shade := luck.randf_range(0.93, 1.07)
				var color: Color = ROCKS[kind][luck.randi() % 3]
				for three: Array in [[0, 1, 2], [0, 2, 3]] if (i + ring) % 2 else [[0, 1, 3], [1, 2, 3]]:
					var points := three.map(func(k: int) -> Vector3: return four[k])
					out.three(points, turn, color, shade, three.map(func(k: int) -> float: return ores[k]))
		_open_up(out, luck, kind, spread, open, top, many, turn, seam)
	var tiles := Deposits.SIZES[size].x * Deposits.SIZES[size].y
	# Whatever stands out of it: on a corner of its shape, and never by the crack.
	for i in KNOBS if is_egg else int(tiles * LUMPS) if kind == Deposits.COPPER else 0:
		var ring := luck.randi_range(1, top)
		var at: Vector3 = corners[1.0 if i % 2 else -1.0][ring][luck.randi_range(1, many - 1)]
		var away := (at - Vector3(at.x * 0.5, high * 0.3, 0.0)).normalized()
		if is_egg:
			out.bump(at, away, luck.randf_range(KNOB.x, KNOB.y), 0.32, luck, ROCKS[kind][luck.randi() % 3], 0.0)
		elif ore_at.call(at) > SHOWS:
			out.bump(at, away, luck.randf_range(LUMP.x, LUMP.y), 0.5, luck, ROCKS[kind][0], 1.0)
	for i in roundi(tiles * STONES):
		var round_it := Vector2.from_angle((i + luck.randf_range(-0.3, 0.3)) * TAU / roundi(tiles * STONES))
		# Out to the edge of its square, a little past its foot.
		var foot := round_it / maxf(absf(round_it.x) / (half.x + 0.02), absf(round_it.y) / (half.y + 0.02))
		foot = foot.lerp(round_it * minf(half.x, half.y), 0.3 if is_egg else 0.12)
		out.bump(Vector3(foot.x, 0.0, foot.y), Vector3.UP, luck.randf_range(STONE.x, STONE.y), 0.7, luck, ROCKS[kind][luck.randi() % 3], 0.0)
	return out.mesh(paint(kind))


# Where a corner is before it's roughened: ring says how far up, and past the last of rings it's the top, halfway to the crack, then the crack.
static func _corner(crack: Vector2, half: Vector2, turn: float, rings: Array, ring: int, high: float, square: float) -> Vector3:
	var top := rings.size() - 1
	var scale: Vector2 = rings[mini(ring, top)]
	# How far out the side is here, from none at either end of the crack.
	var out := pow(maxf(1.0 - pow(absf(crack.x) / half.x, square), 0.0), 1.0 / square)
	var there := Vector3(crack.x * scale.x, high * scale.y, lerpf(crack.y, turn * half.y * scale.x, out))
	if ring <= top:
		return there
	return there.lerp(Vector3(there.x, high, crack.y), 0.5 if ring == top + 1 else 1.0)


# How open the crack is this much of the way along: 1 where it's been found, and closed by the end of the third.
static func _open_at(along: float, seen: Dictionary) -> float:
	var third := mini(floori(along * Deposits.THIRDS), Deposits.THIRDS - 1)
	if not seen.has(third):
		return 0.0
	for other in [third - 1, third + 1]:
		var edge := float(maxi(third, other)) / Deposits.THIRDS
		if other >= 0 and other < Deposits.THIRDS and not seen.has(other) and absf(along - edge) < 0.02:
			return 0.0
	return 1.0


# One side of the gap: down from this half's lip into the dark, and the fresh edge along it.
static func _open_up(out: Facets, luck: RandomNumberGenerator, kind: int, spread: Callable, open: Array, top: int, many: int, turn: float, seam: Dictionary) -> void:
	# Along the whole of it, from the floor at one end, over the top, to the floor at the other: [ring, i], and which way is in.
	var along := []
	for ring in range(0, top + 1):
		along.append([ring, 0, Vector3.RIGHT])
	for i in many + 1:
		along.append([top + 2, i, Vector3.DOWN])
	for ring in range(top, -1, -1):
		along.append([ring, many, Vector3.LEFT])
	for k in along.size() - 1:
		var a: Array = along[k]
		var b: Array = along[k + 1]
		var has_lip := luck.randf() < LIPS
		if open[a[1]] + open[b[1]] <= 0.0:
			continue
		var lip_a: Vector3 = spread.call(a[0], a[1])
		var lip_b: Vector3 = spread.call(b[0], b[1])
		var in_a: Vector3 = seam[[a[0], a[1]]] + a[2] * DEEP * open[a[1]]
		var in_b: Vector3 = seam[[b[0], b[1]]] + b[2] * DEEP * open[b[1]]
		out.dark([lip_a, lip_b, in_b, in_a], Vector3(0.0, 0.3, -turn), [IN_CRACK, IN_CRACK, DEEPEST, DEEPEST])
		if has_lip and a[2] == Vector3.DOWN and b[2] == Vector3.DOWN:
			var up := Vector3.UP * 0.015
			var back := up + Vector3(0.0, 0.0, turn * LIP_WIDE)
			for points: Array in [[lip_a + back, lip_b + back, lip_b + up], [lip_a + back, lip_b + up, lip_a + up]]:
				out.three(points, turn, LIP[kind], 1.0, [0.0, 0.0, 0.0])


static func paint(kind: int) -> ShaderMaterial:
	return Blocks.keep("deposit %d" % kind, func() -> ShaderMaterial:
		var out := ShaderMaterial.new()
		out.shader = preload("res://view/mine/deposit.gdshader")
		out.set_shader_parameter("grain", Blocks.keep("deposit grain", Land._noise.bind(Land.GRAIN_DOTS, 0.35)))
		return out)


# Three-cornered faces, each its own shade by how it leans, with how much ore there is at each corner.
class Facets:
	# How bright one that leans right over is, and one that's flat on top.
	const LEANING := 0.55
	const FLAT := 1.1

	var _points := PackedVector3Array()
	var _normals := PackedVector3Array()
	var _colors := PackedColorArray()
	var _how := PackedVector2Array()

	# turn is which half of the boulder it's on, with its corners going along the crack first and then up.
	func three(points: Array, turn: float, color: Color, shade: float, ore: Array) -> void:
		var normal: Vector3 = (points[1] - points[0]).cross(points[2] - points[0])
		if normal.length_squared() < 1e-8:
			return
		normal = normal.normalized() * turn
		var lit := Color(color * lerpf(LEANING, FLAT, clampf(normal.y, 0.0, 1.0)) * shade, 1.0)
		_add(points, normal, [lit, lit, lit], [Vector2(ore[0], 0.0), Vector2(ore[1], 0.0), Vector2(ore[2], 0.0)])

	# A small lump standing out of something: this wide, and as high as that share of it.
	func bump(at: Vector3, away: Vector3, wide: float, high: float, luck: RandomNumberGenerator, color: Color, ore: float) -> void:
		var side := away.cross(Vector3.RIGHT if absf(away.x) < 0.8 else Vector3.FORWARD).normalized()
		var foot := []
		var top := []
		var spin := luck.randf() * TAU
		for k in 5:
			var out := side.rotated(away, spin + k * TAU / 5.0) * wide * luck.randf_range(0.42, 0.58)
			foot.append(at - away * 0.04 + out)
			top.append(at + away * wide * high * luck.randf_range(0.8, 1.2) + out * 0.62)
		var ores := [ore, ore, ore]
		for k in 5:
			var next := (k + 1) % 5
			three([foot[k], foot[next], top[next]], 1.0, color, 1.0, ores)
			three([foot[k], top[next], top[k]], 1.0, color, 1.0, ores)
			if k in [1, 2, 3]:
				three([top[0], top[k], top[next]], 1.0, color, 1.0, ores)

	# Four corners in the crack.
	func dark(points: Array, out: Vector3, colors: Array) -> void:
		for three: Array in [[0, 1, 2], [0, 2, 3]]:
			_add(three.map(func(k: int) -> Vector3: return points[k]), out.normalized(), three.map(func(k: int) -> Color: return colors[k]), [Vector2.DOWN, Vector2.DOWN, Vector2.DOWN])

	# Godot draws the side they go clockwise from.
	func _add(points: Array, normal: Vector3, colors: Array, how: Array) -> void:
		var is_round: bool = (points[1] - points[0]).cross(points[2] - points[0]).dot(normal) > 0.0
		for k: int in [0, 2, 1] if is_round else [0, 1, 2]:
			_points.append(points[k])
			_normals.append(normal)
			_colors.append(colors[k])
			_how.append(how[k])

	func mesh(material: Material) -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _points
		arrays[Mesh.ARRAY_NORMAL] = _normals
		arrays[Mesh.ARRAY_COLOR] = _colors
		arrays[Mesh.ARRAY_TEX_UV] = _how
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(0, material)
		return out
