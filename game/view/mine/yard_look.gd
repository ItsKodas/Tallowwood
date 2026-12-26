class_name YardLook
extends Node3D

# What's been left in the mine's yard, in its own cells: a hut with its door and window boarded over, the old ore cart on its side with what
# was in it spilling out, long grass over all of it, the board by the mouth with the crew's hook (see CrewHook), and a bench beside that.

const BOARDS: Array[Color] = [Color("8d7c6c"), Color("9a8876"), Color("7f6f61")]
const FRAME := Color("6b5a4c")
const IRON_ROOF: Array[Color] = [Color("a5664a"), Color("8f5641"), Color("b57a58")]
const DARK := Color("2a2230")
const NAILED: Array[Color] = [Color("b59a78"), Color("a38a6b")]
const RUST: Array[Color] = [Color("8a5a44"), Color("a06a4c")]
const WHEEL := Color("5c4a44")
const ORE := Color("a08a78")
const PEG := Color("4a3f48")
# The hut: how high its walls are, and how much higher the front of its roof is than the back.
const WALLS := 1.55
const PITCH := 0.32
const HUT_WIDE := Vector2(2.7, 1.65)
# How likely there's grass in each cell of the yard, and how near the way from the cab to the mouth it stops.
const GRASS := 0.62
const WAY_IN := Rect2i(43, 50, 5, 9)

var _ore: MeshInstance3D
var _hanging: MeshInstance3D
# [mesh, transform, where on the ground] for whatever could stand in front of someone.
var covers := []


func _init() -> void:
	var hut := _hut()
	var middle := Rect2(Mine.HUT).get_center()
	hut.position = Vector3(middle.x, 0.0, middle.y - 0.1)
	add_child(hut)
	for x in range(Mine.HUT.position.x, Mine.HUT.end.x + 1):
		covers.append([hut.mesh, hut.transform, Vector2(x, Mine.HUT.end.y)])
		covers.append([hut.mesh, hut.transform, Vector2(x, Mine.HUT.position.y)])
	var cart := _cart()
	var at := Rect2(Mine.CART).get_center()
	cart.position = Vector3(at.x, 0.0, at.y)
	cart.rotation.y = -0.22
	add_child(cart)
	_ore = _lumps()
	_ore.position = cart.position
	add_child(_ore)
	var bench := _bench()
	var seat := Landings.MOUTH_BENCH.get_center()
	bench.position = Vector3(seat.x, 0.0, seat.y)
	add_child(bench)
	var hook := _hook()
	hook.position = Vector3(CrewHook.AT.x, CrewHook.HIGH, CrewHook.AT.y)
	add_child(hook)
	_hanging = MeshInstance3D.new()
	# Head up over the peg, and its handle down the board.
	_hanging.transform = Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis.from_scale(Vector3.ONE * 0.9), hook.position + Vector3(0.0, -0.52, 0.16))
	add_child(_hanging)
	_grow()


# As state.mine and whoever's playing have it now.
func catch_up() -> void:
	_ore.visible = not Session.state.get("mine", {}).get("has_cart", false)
	var tier := CrewHook.shows(Session.state)
	_hanging.visible = tier != Picks.NONE
	if _hanging.visible:
		_hanging.mesh = PersonLook.tool(Picks.TIERS.find_key(tier))


static func _bench() -> MeshInstance3D:
	var blocks := Blocks.new()
	LandingLook.put_bench(func(at: Vector3, size: Vector3, color: Color) -> void: blocks.box(at, size, color), Vector3.ZERO)
	return blocks.node()


static func _hut() -> MeshInstance3D:
	var blocks := Blocks.new()
	var half := HUT_WIDE / 2.0
	blocks.box(Vector3(0.0, 0.05, 0.0), Vector3(HUT_WIDE.x + 0.1, 0.1, HUT_WIDE.y + 0.1), FRAME)
	# Upright boards all round, some of them a bit short.
	var many := 9
	for i in many:
		var x := lerpf(-half.x + 0.15, half.x - 0.15, float(i) / (many - 1))
		var high := WALLS + PITCH * 0.5
		blocks.box(Vector3(x, high / 2.0, half.y - 0.05), Vector3(0.29, WALLS + PITCH, 0.08), BOARDS[i % 3])
		blocks.box(Vector3(x, high / 2.0 - PITCH * 0.2, -half.y + 0.05), Vector3(0.29, WALLS, 0.08), BOARDS[(i + 1) % 3])
	for i in 5:
		var z := lerpf(-half.y + 0.15, half.y - 0.15, i / 4.0)
		for side: float in [-1.0, 1.0]:
			blocks.box(Vector3(side * (half.x - 0.04), (WALLS + PITCH * i / 4.0) / 2.0, z), Vector3(0.08, WALLS + PITCH * i / 4.0, 0.32), BOARDS[(i * 2 + int(side > 0.0)) % 3])
	# The door and the window, with planks nailed across them.
	var front := half.y + 0.0
	blocks.box(Vector3(-0.62, 0.68, front), Vector3(0.68, 1.26, 0.06), DARK)
	blocks.box(Vector3(0.62, 0.95, front), Vector3(0.72, 0.56, 0.06), DARK)
	for one: Array in [[-0.62, 0.42, 0.95, 0.12], [-0.62, 0.8, 0.98, -0.16], [-0.62, 1.12, 0.92, 0.06], [0.62, 0.84, 1.0, 0.14], [0.62, 1.07, 0.98, -0.1]]:
		blocks.box(Vector3(one[0], one[1], front + 0.06), Vector3(one[2], 0.13, 0.05), NAILED[int(one[1] * 10.0) % 2], Basis(Vector3.BACK, one[3]))
	# A sheet iron roof gone to rust, sloping to the back, with one sheet slipped.
	var slope := Basis(Vector3.RIGHT, atan(PITCH / HUT_WIDE.y))
	for i in 6:
		var x := lerpf(-half.x - 0.02, half.x + 0.02, (i + 0.5) / 6.0)
		var slips := 0.16 if i == 4 else 0.0
		blocks.box(Vector3(x, WALLS + PITCH * 0.55 + 0.06 + (i % 2) * 0.02, slips), Vector3(0.49, 0.05, HUT_WIDE.y + 0.4), IRON_ROOF[i % 3], slope.rotated(Vector3.UP, 0.1 if i == 4 else 0.0))
	return blocks.node()


# On its side, open end to the front.
static func _cart() -> MeshInstance3D:
	var blocks := Blocks.new()
	var tips := Basis(Vector3.RIGHT, 1.32)
	var up := Vector3(0.0, 0.42, -0.12)
	var part := func(at: Vector3, size: Vector3, color: Color) -> void: blocks.box(up + tips * at, size, color, tips)
	part.call(Vector3(0.0, -0.22, 0.0), Vector3(1.3, 0.07, 0.7), RUST[0].darkened(0.25))
	for side: float in [-1.0, 1.0]:
		part.call(Vector3(0.0, 0.04, side * 0.36), Vector3(1.36, 0.52, 0.07), RUST[int(side > 0.0)])
		part.call(Vector3(side * 0.66, 0.04, 0.0), Vector3(0.07, 0.52, 0.72), RUST[int(side < 0.0)])
		part.call(Vector3(0.0, 0.31, side * 0.37), Vector3(1.44, 0.07, 0.1), RUST[1].lightened(0.12))
		for end: float in [-1.0, 1.0]:
			part.call(Vector3(end * 0.4, -0.36, side * 0.3), Vector3(0.3, 0.3, 0.07), WHEEL)
			part.call(Vector3(end * 0.4, -0.36, side * 0.345), Vector3(0.12, 0.12, 0.04), RUST[1])
	return blocks.node()


# The three lumps, spilt out of it.
static func _lumps() -> MeshInstance3D:
	var out := DepositLook.Facets.new()
	out.is_loose = true
	var luck := RandomNumberGenerator.new()
	luck.seed = 5
	for at: Vector3 in [Vector3(-0.32, 0.0, 0.5), Vector3(0.08, 0.0, 0.62), Vector3(0.36, 0.0, 0.44)]:
		out.bump(at, Vector3.UP, 0.42, 0.68, luck, ORE, 0.62)
	var node := MeshInstance3D.new()
	node.mesh = out.mesh(DepositLook.paint(Deposits.COPPER))
	return node


# A board on the hill's face with a peg in it. It's always there, with a pickaxe on it or not.
static func _hook() -> MeshInstance3D:
	var blocks := Blocks.new()
	blocks.box(Vector3(0.0, 0.0, 0.02), Vector3(0.7, 0.24, 0.07), NAILED[0])
	blocks.box(Vector3(0.0, 0.0, 0.035), Vector3(0.74, 0.05, 0.06), NAILED[1])
	for side: float in [-1.0, 1.0]:
		blocks.box(Vector3(side * 0.13, 0.02, 0.14), Vector3(0.05, 0.05, 0.2), PEG)
		blocks.box(Vector3(side * 0.13, 0.06, 0.23), Vector3(0.05, 0.1, 0.04), PEG)
	return blocks.node()


# Long grass, the same every time: thick round the edges, and thin where the cab stops and on the way in.
func _grow() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(Mine.IN_MINE) + 7
	var alike := {}
	for cell in Plot.cells(Mine.YARD):
		if Mine.HUT.has_point(cell) or Landings.MOUTH_BENCH_ON.has_point(cell):
			continue
		var is_way := WAY_IN.has_point(cell) or cell.y >= Mine.YARD.end.y - 2 and cell.x >= WAY_IN.position.x - 1
		if luck.randf() < GRASS * (0.12 if is_way else 1.0):
			var what := "grass" if luck.randf() < 0.85 else "weeds"
			var stands := WildLook.standing(cell, what)
			alike.get_or_add([stands.variant, what], []).append(stands.transform)
	for key: Array in alike:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = WildLook.mesh(key[1], key[0])
		many.instance_count = alike[key].size()
		for i in alike[key].size():
			many.set_instance_transform(i, alike[key][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
