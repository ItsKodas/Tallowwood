class_name BlownLeaves
extends Node3D

# Leaves that come off the trees in the gusts and tumble away, gold fluff off wattles in bloom and purple off jacarandas, and a few
# faint streaks that run along with the strongest gusts.

const MOST := {Breeze.FULL: 220, Breeze.LESS: 70, Breeze.STILL: 0}
const MOST_STREAKS := 4
const STREAK_SECONDS := 1.8
# None are red or orange, or one lying on the ground looks like something to pick up.
const COLORS := [Color("dfd096"), Color("a9bd62"), Color("c9b87c"), Color("8fae55"), Color("b3a56a")]
# How long one lies about.
const LIES_FOR := 5.0
# How far each way from the middle of the view leaves come off trees, and how often it's worked out which trees those are.
const NEAR := Vector2(20.0, 16.0)
const LOOKS_EVERY := 1.5
# A gust this strong picks them up again, and this strong has streaks in it.
const LIFTS := 0.75
const STREAKS_FROM := 0.55


class Leaf:
	var at: Vector3
	var way := Vector2.ZERO
	var turn: float
	var flips: float
	# How fast it's coming down, and how fast it ends up coming down.
	var drops := 0.0
	var settles: float
	var lies := LIES_FOR
	var size: float
	var color: Color


var _leaves: Array[Leaf] = []
var _many := MultiMesh.new()
var _owed := 0.0
var _trees := []
var _until_look := 0.0
# [[node, how far through it is]]
var _streaks := []
var _until_streak := 1.0
var _luck := RandomNumberGenerator.new()


func _init() -> void:
	_many.transform_format = MultiMesh.TRANSFORM_3D
	_many.use_colors = true
	_many.mesh = Blocks.keep("blown leaf mesh", _leaf_mesh)
	_many.instance_count = MOST[Breeze.FULL]
	_many.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = _many
	node.custom_aabb = AABB(Vector3(-100.0, -5.0, -100.0), Vector3(400.0, 30.0, 400.0))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func clear() -> void:
	_leaves.clear()
	_many.visible_instance_count = 0
	_until_look = 0.0
	_trees = []
	for streak: Array in _streaks:
		streak[0].queue_free()
	_streaks.clear()


# One of each, to get them ready behind the loading screen. See FirstLook.
func show_paints(at: Vector3) -> void:
	_many.set_instance_transform(0, Transform3D(Basis.IDENTITY, at))
	_many.set_instance_color(0, COLORS[0])
	_many.visible_instance_count = 1
	_add_streak(at)


# trees_near is called with where the middle of the view is and how far each way to look, and gives [[spot, what, how high its foot is]].
func step(seconds: float, breeze: Breeze, middle: Vector2, trees_near: Callable) -> void:
	if not breeze.is_outside:
		clear()
		return
	_until_look -= seconds
	if _until_look <= 0.0:
		_until_look = LOOKS_EVERY
		_trees = trees_near.call(middle, NEAR) if MOST[Breeze.choice] > 0 else []
	_let_go(seconds, breeze)
	_blow(seconds, breeze, middle)
	_streak(seconds, breeze, middle)


# A few on a still day, and a lot as a gust shakes them off.
func _let_go(seconds: float, breeze: Breeze) -> void:
	var most: int = MOST[Breeze.choice]
	if _trees.is_empty() or most == 0:
		return
	_owed += seconds * (10.0 + 90.0 * breeze.force) * most / MOST[Breeze.FULL]
	while _owed >= 1.0:
		_owed -= 1.0
		var tree: Array = _trees[_luck.randi() % _trees.size()]
		if _leaves.size() < most and _luck.randf() < 0.06 + breeze.gust_at(tree[0]) * 1.2:
			_leaves.append(_leaf_off(tree))


func _leaf_off(tree: Array) -> Leaf:
	var what: String = tree[1]
	var high: float = WildLook.TALL[what]
	var out := Vector2.from_angle(_luck.randf() * TAU) * _luck.randf_range(0.3, 0.9 if what == "wattle" else 1.5)
	var leaf := Leaf.new()
	leaf.at = Vector3(tree[0].x + out.x, tree[2] + _luck.randf_range(high * 0.6, high), tree[0].y + out.y)
	leaf.turn = _luck.randf() * TAU
	leaf.flips = _luck.randf_range(2.5, 5.0)
	leaf.settles = _luck.randf_range(0.55, 0.95)
	leaf.size = _luck.randf_range(0.7, 1.05)
	leaf.color = COLORS[_luck.randi() % COLORS.size()]
	var blossom := SeasonLook.blossom_on(what, tree[0])
	if _luck.randf() < blossom * 0.75:
		leaf.settles *= 0.6
		leaf.size *= 0.6 if what == "wattle" else 0.8
		leaf.color = WildLook.GOLD[_luck.randi() % WildLook.GOLD.size()] if what == "wattle" else WildLook.PETALS
	return leaf


func _blow(seconds: float, breeze: Breeze, middle: Vector2) -> void:
	var way := breeze.way * (0.25 + breeze.force * 0.7)
	var settling := 1.0 - exp(-seconds * 2.5)
	var kept: Array[Leaf] = []
	for leaf in _leaves:
		var spot := Vector2(leaf.at.x, leaf.at.z)
		var gust := breeze.gust_at(spot)
		var basis: Basis
		if leaf.at.y > 0.03:
			leaf.way = leaf.way.lerp(way + breeze.way * gust * 3.4, settling)
			var flip := leaf.turn + breeze.clock * leaf.flips
			leaf.at += Vector3(leaf.way.x + sin(flip) * 0.35, sin(flip * 1.7) * 0.22 * (0.4 + gust) - leaf.drops * (1.0 - gust * 0.75), leaf.way.y + cos(flip * 0.8) * 0.35) * seconds
			leaf.at.y = maxf(leaf.at.y, 0.03)
			leaf.drops = move_toward(leaf.drops, leaf.settles, seconds * 0.7)
			basis = Basis(Vector3.UP, flip * 0.6) * Basis(Vector3.RIGHT, sin(flip) * 1.2)
		else:
			leaf.lies -= seconds
			basis = Basis(Vector3.UP, leaf.turn)
			if gust > LIFTS and _luck.randf() < seconds * 1.5:
				leaf.at.y = 0.12
				leaf.drops = -0.35
				leaf.lies = minf(leaf.lies, LIES_FOR * 0.5)
		if leaf.lies <= 0.0 or absf(spot.x - middle.x) > NEAR.x * 1.4 or absf(spot.y - middle.y) > NEAR.y * 1.6:
			continue
		_many.set_instance_transform(kept.size(), Transform3D(basis.scaled(Vector3.ONE * leaf.size * minf(leaf.lies, 1.0)), leaf.at))
		_many.set_instance_color(kept.size(), leaf.color)
		kept.append(leaf)
	_leaves = kept
	_many.visible_instance_count = _leaves.size()


func _streak(seconds: float, breeze: Breeze, middle: Vector2) -> void:
	for i in range(_streaks.size() - 1, -1, -1):
		_streaks[i][1] += seconds / STREAK_SECONDS
		_streaks[i][0].set_instance_shader_parameter("into", _streaks[i][1])
		if _streaks[i][1] >= 1.0:
			_streaks[i][0].queue_free()
			_streaks.remove_at(i)
	_until_streak -= seconds
	if Breeze.choice != Breeze.FULL or _until_streak > 0.0 or _streaks.size() >= MOST_STREAKS:
		return
	_until_streak = 0.2
	var at := middle + Vector2(_luck.randf_range(-0.7, 0.7) * NEAR.x, _luck.randf_range(-0.55, 0.55) * NEAR.y)
	if breeze.gust_at(at) > STREAKS_FROM and _luck.randf() < 0.4:
		_add_streak(Vector3(at.x, _luck.randf_range(0.9, 2.3), at.y)).rotation.y = -breeze.way.angle()


func _add_streak(at: Vector3) -> MeshInstance3D:
	var number := _luck.randi() % 3
	var node := MeshInstance3D.new()
	node.mesh = Blocks.keep("wind streak %d" % number, _streak_mesh.bind(number))
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 4.0
	add_child(node)
	node.set_instance_shader_parameter("into", 0.0)
	_streaks.append([node, 0.0])
	return node


static func leaf_paint() -> ShaderMaterial:
	return Blocks.keep("blown leaf", _painted.bind(preload("res://view/leaf.gdshader")))


static func streak_paint() -> ShaderMaterial:
	return Blocks.keep("wind streak", _painted.bind(preload("res://view/wind_streak.gdshader")))


static func _painted(shader: Shader) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = shader
	return out


static func _leaf_mesh() -> Mesh:
	return Blocks.new().face([Vector3(-0.13, 0.0, 0.0), Vector3(0.0, 0.0, 0.07), Vector3(0.13, 0.0, 0.0), Vector3(0.0, 0.0, -0.07)], Vector3.UP, Color.WHITE).mesh(leaf_paint())


# A long line, gently up and down and side to side, that wind_streak.gdshader draws a bit of at a time.
static func _streak_mesh(number: int) -> Mesh:
	var luck := RandomNumberGenerator.new()
	luck.seed = number
	var long := luck.randf_range(5.0, 7.0)
	var wave := luck.randf() * TAU
	var path := PackedVector3Array()
	for i in 27:
		var along := i / 26.0
		path.append(Vector3(along * long, sin(along * 5.0 + wave) * 0.22, sin(along * 3.0 + wave) * 0.3))
	var points := PackedVector3Array()
	var ways := PackedVector3Array()
	var ups := PackedVector2Array()
	var order := PackedInt32Array()
	for i in path.size():
		var way := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		for side: float in [-1.0, 1.0]:
			points.append(path[i])
			ways.append(way)
			ups.append(Vector2(i / (path.size() - 1.0), side))
		if i > 0:
			var at := i * 2
			order.append_array([at - 2, at - 1, at, at - 1, at + 1, at])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = ways
	arrays[Mesh.ARRAY_TEX_UV] = ups
	arrays[Mesh.ARRAY_INDEX] = order
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	out.surface_set_material(0, streak_paint())
	return out
