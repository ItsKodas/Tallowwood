class_name FallenLook
extends Node3D

# The three great rocks that came down across the way into the mine (see Hill.FALLEN), in the mine's own cells: each one boulder as high as the
# timbers over it, with smaller stones packed in round it. Bronze cracks it into lumps, and then they go one at a time, from the top, till it's all
# cleared. What's done to one is seen and heard by DigLook, as with any other rock.

# How far across and how high each one is, how far out into the yard it sits, and how far it's turned, from the left.
const SIZES: Array[Vector3] = [Vector3(1.24, 1.74, 1.5), Vector3(1.34, 2.0, 1.66), Vector3(1.22, 1.5, 1.44)]
const SITS: Array[Vector2] = [Vector2(0.02, 0.72), Vector2(0.0, 0.76), Vector2(-0.02, 0.74)]
# Round one from the floor up: how wide it is there, and how high up that is, as shares of the whole.
const ROUND := [Vector2(0.94, 0.0), Vector2(1.03, 0.22), Vector2(1.0, 0.5), Vector2(0.88, 0.76), Vector2(0.6, 0.94)]
const CORNERS := 9
const SQUARE := 3.4
const ROUGH := 0.075
const ROCKS: Array[Color] = [Color("b79c86"), Color("a48a76"), Color("c6ad97")]
# What the lumps show where it's broken: paler, as nobody's seen it before.
const FRESH: Array[Color] = [Color("cdb7a2"), Color("bba48e"), Color("dac6b2")]
# The lumps one cracks into: where the middle of each is and how big, as shares of the whole. They go from the last.
const LUMPS := [
	[Vector3(-0.24, 0.2, 0.2), 0.62], [Vector3(0.25, 0.19, -0.18), 0.64], [Vector3(-0.22, 0.24, -0.24), 0.56], [Vector3(0.24, 0.22, 0.26), 0.54],
	[Vector3(-0.18, 0.58, 0.05), 0.56], [Vector3(0.22, 0.56, 0.0), 0.52], [Vector3(0.0, 0.82, 0.0), 0.46],
]
# How long the shake of a swing lasts, and how far it goes.
const SHAKES_FOR := 0.14
const SHAKES := 0.045

# {tile: {"node", "lumps"}}: how many it was last drawn with, or -1 for whole.
var _drawn := {}


# How many lumps are left of a rock that's been hit this often, or -1 while it's whole.
static func lumps_left(hits: int) -> int:
	if hits < Hill.CRACKS_AFTER:
		return -1
	var share := float(hits - Hill.CRACKS_AFTER) / (Hill.SWINGS[Hill.FALLEN] - Hill.CRACKS_AFTER)
	return clampi(ceili(LUMPS.size() * (1.0 - share)), 1, LUMPS.size())


# How high what's left of one is.
static func high_of(cell: Vector2i, hits: int) -> float:
	var high := SIZES[cell.x - int(Mine.MOUTH_FROM)].y
	var left := lumps_left(hits)
	return high if left < 0 or left > 6 else high * 0.8 if left > 4 else high * 0.5


# All of them, as they are now. Each is only made again if it's changed.
func catch_up() -> void:
	for cell in Mine.mouth():
		if not Mine.is_fallen(cell):
			if _drawn.has(cell):
				_drawn[cell].node.queue_free()
				_drawn.erase(cell)
			continue
		var left := lumps_left(Session.state.get("mine", {}).get("hits", {}).get(cell, 0))
		if _drawn.has(cell) and _drawn[cell].lumps == left:
			continue
		if _drawn.has(cell):
			_drawn[cell].node.queue_free()
		_drawn[cell] = {"node": _make(cell, left), "lumps": left}


# Something in state.mine changed (see MineState.apply).
func heard(change: Dictionary) -> void:
	if not change.field in ["hill", "hits"] or change.has("block"):
		return
	catch_up()


# One's been hit.
func shake(cell: Vector2i) -> void:
	if not _drawn.has(cell):
		return
	var node: Node3D = _drawn[cell].node
	var there := _place_of(cell)
	node.position = there + Vector3(SHAKES, 0.0, -SHAKES * 0.7)
	node.create_tween().tween_property(node, "position", there, SHAKES_FOR)


# [mesh, transform, where on the ground] for each, for whatever stands behind it: see MineLook.before.
func covers() -> Array:
	return _drawn.values().map(func(one: Dictionary) -> Array: return [one.node.mesh, one.node.transform, Vector2(one.node.position.x, one.node.position.z)])


static func _place_of(cell: Vector2i) -> Vector3:
	var off := SITS[cell.x - int(Mine.MOUTH_FROM)]
	return Vector3(cell.x + 0.5 + off.x, 0.0, cell.y + off.y)


func _make(cell: Vector2i, left: int) -> MeshInstance3D:
	var which := cell.x - int(Mine.MOUTH_FROM)
	var big := SIZES[which]
	var out := DepositLook.Facets.new()
	# Out in the daylight, so lit as what's lying about is.
	out.is_loose = true
	var luck := RandomNumberGenerator.new()
	luck.seed = which * 37 + 11
	if left < 0:
		boulder(out, luck, Vector3.ZERO, big, ROCKS)
	else:
		for i in left:
			var at: Vector3 = LUMPS[i][0]
			var wide: float = LUMPS[i][1]
			var size := big * Vector3(wide, wide * 0.78, wide)
			boulder(out, luck, at * big - Vector3(0.0, minf(size.y * 0.5, at.y * big.y), 0.0), size, FRESH if i % 2 else ROCKS)
	# Stones packed in round its foot, which stay till all of it's gone.
	for i in 6:
		var round_it := Vector2.from_angle((i + luck.randf_range(-0.3, 0.3)) * TAU / 6.0)
		out.bump(Vector3(round_it.x * big.x * 0.5, 0.0, round_it.y * big.z * 0.52), Vector3.UP, luck.randf_range(0.24, 0.42), 0.6, luck, FRESH[luck.randi() % 3], 0.0)
	# And a few that rolled out into the yard.
	for i in 4:
		out.bump(Vector3(luck.randf_range(-0.5, 0.5), 0.0, big.z * 0.5 + luck.randf_range(0.12, 0.5)), Vector3.UP, luck.randf_range(0.16, 0.3), 0.6, luck, FRESH[luck.randi() % 3], 0.0)
	var node := MeshInstance3D.new()
	node.mesh = out.mesh(DepositLook.paint(Deposits.COPPER))
	node.position = _place_of(cell)
	add_child(node)
	return node


# A rough boulder standing at foot, this big, with colours out of these.
static func boulder(out: DepositLook.Facets, luck: RandomNumberGenerator, foot: Vector3, big: Vector3, colors: Array[Color]) -> void:
	var rows := []
	var spin := luck.randf_range(-0.2, 0.2)
	for ring in ROUND.size():
		var row: Array[Vector3] = []
		for i in CORNERS:
			var way := Vector2.from_angle(spin + i * TAU / CORNERS)
			# Squarer than it's round, so it fills the way in.
			var out_to := 1.0 / pow(pow(absf(way.x), SQUARE) + pow(absf(way.y), SQUARE), 1.0 / SQUARE)
			var at := Vector3(way.x * out_to * big.x * 0.5 * ROUND[ring].x, ROUND[ring].y * big.y, way.y * out_to * big.z * 0.5 * ROUND[ring].x)
			var rough := ROUGH * minf(big.x, 1.0)
			at += Vector3(luck.randf_range(-rough, rough), luck.randf_range(-rough, rough) * (0.0 if ring == 0 else 0.8), luck.randf_range(-rough, rough))
			row.append(foot + at)
		rows.append(row)
	var none := [0.0, 0.0, 0.0]
	for ring in ROUND.size() - 1:
		for i in CORNERS:
			var next := (i + 1) % CORNERS
			var four: Array[Vector3] = [rows[ring][i], rows[ring][next], rows[ring + 1][next], rows[ring + 1][i]]
			var color: Color = colors[luck.randi() % colors.size()]
			# Darker down the sides and to the right, so it's plainly round, whatever light it's in.
			var shade := luck.randf_range(0.9, 1.06) * (0.86 + 0.045 * ring)
			for three: Array in [[0, 1, 2], [0, 2, 3]] if (i + ring) % 2 else [[0, 1, 3], [1, 2, 3]]:
				out.three(three.map(func(k: int) -> Vector3: return four[k]), -1.0, color, shade, none)
	var top := foot + Vector3(luck.randf_range(-0.08, 0.08), big.y, luck.randf_range(-0.08, 0.08))
	for i in CORNERS:
		out.three([rows[-1][i], rows[-1][(i + 1) % CORNERS], top], -1.0, colors[luck.randi() % colors.size()], 1.0, none)
