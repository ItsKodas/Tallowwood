extends RefCounted

# The bench itself, loaded by bench_people.gd once everything's ready.
#
# How quick strangers and players are to step and draw, with 20 strangers and 6 of us, then 40 and 10. Not one of the tests:
# it needs a window, and its numbers go by the PC.
#
#   godot --path game -s tests/bench_people.gd --position 4640,90
#
# Prints the slowest 1 in 100 frames, the slowest frame, posing time a frame, the host's stepping time a frame, draw calls a
# person, and how long new people take to make.

const SECONDS := 60.0
const RUNS := [[20, 6], [40, 10]]

var root: Window
var _tree: SceneTree
var _land: Homestead
var _highway: Highway
var _luck := RandomNumberGenerator.new()


func run(tree: SceneTree) -> void:
	_tree = tree
	root = tree.root
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_luck.seed = 3
	var helper: RefCounted = load("res://tests/helper.gd").new()
	helper.start()
	helper.clear_land()
	_land = helper.land
	_land.traffic._until_next = [1e9, 1e9]
	_land.traffic._until_hungry = 1e9
	Session.state = _land.state
	_land.state.hour = 17.0
	for cell in [Vector2i(14, 4), Vector2i(14, 5), Vector2i(19, 9), Vector2i(20, 9), Vector2i(21, 9)]:
		helper.grow(cell, "rock")
	helper.build(helper.SAM, "crate", Vector2i(16, 7))
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 22.0
	camera.basis = Iso.camera_basis(0)
	camera.position = Vector3(18.0, 0.0, 7.0) + camera.basis.z * 40.0
	root.add_child(camera)
	var light := DirectionalLight3D.new()
	light.rotation = Vector3(-0.9, 0.6, 0.0)
	root.add_child(light)
	for run in RUNS:
		await _run(run[0], run[1])
	_made()


func _run(strangers: int, players: int) -> void:
	_highway = Highway.new()
	root.add_child(_highway)
	_land.traffic.shoppers.clear()
	for i in strangers:
		_land.traffic.shoppers.append({"id": 100 + i, "at": Vector2(_luck.randi_range(9, 26), _luck.randi_range(1, 12)) + Vector2.ONE * 0.5, "facing": 0.0, "way": [], "doing": "in", "item": "", "wait": 0.0, "carries": "", "seat": {}, "speed": Moving.speed_of(100 + i, Kinds.of(100 + i, "car"))})
	var ours := []
	for i in players:
		var one := Person.new()
		one.wear(Looks.clean({}))
		root.add_child(one)
		ours.append(one)
	var frames := []
	var posing := []
	var host := []
	var draws := []
	var time := 0.0
	var frame := 0
	var last := Time.get_ticks_usec()
	while time < SECONDS:
		await _tree.process_frame
		var now := Time.get_ticks_usec()
		var seconds := minf((now - last) / 1e6, 0.1)
		frames.append(now - last)
		last = now
		time += seconds
		frame += 1
		# Somewhere new for whoever's got where they were going: the bench's doing, so not counted.
		for one in _land.traffic.shoppers:
			if one.way.is_empty():
				var to := Vector2i(_luck.randi_range(9, 26), _luck.randi_range(1, 12))
				var way: Variant = Plot.way(Vector2i((one.at - one.get("aside", Vector2.ZERO)).floor()), {to: true}, _land.in_the_way())
				one.way = way if way != null else []
		var started := Time.get_ticks_usec()
		_land.traffic.crowd_frame(seconds)
		for one in _land.traffic.shoppers:
			if not one.way.is_empty():
				_land.traffic._walk(one, seconds)
		host.append(Time.get_ticks_usec() - started)
		if frame % 6 == 0:
			_highway.hear(_land.traffic.packed())
		for i in ours.size():
			var angle := time * 0.4 + i
			ours[i].stand_at(Vector2(18.0, 7.0) + Vector2.from_angle(angle) * (3.0 + i * 0.3), angle + PI / 2.0, seconds)
		_highway.players = ours.map(func(one): return Vector2(one.position.x, one.position.z))
		_highway.near = _highway.players[0]
		started = Time.get_ticks_usec()
		_highway.step(seconds, 0.0)
		posing.append(Time.get_ticks_usec() - started)
		draws.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	var frames_in_order := frames.duplicate()
	frames.sort()
	print("%d strangers, %d of us, %d frames:" % [strangers, players, frames.size()])
	print("  slowest 1 in 100 frames %.1f ms, slowest %.1f ms, slowest after the first second %.1f ms" % [frames[int(frames.size() * 0.99)] / 1000.0, frames[-1] / 1000.0, _after_first_second(frames_in_order)])
	print("  posing %.2f ms a frame on average, %.2f ms at most" % [_average(posing) / 1000.0, posing.max() / 1000.0])
	print("  host stepping %.3f ms a frame on average, %.2f ms at most" % [_average(host) / 1000.0, host.max() / 1000.0])
	print("  draw calls %.1f a person (%.0f a frame)" % [_average(draws) / (strangers + players), _average(draws)])
	for one in ours:
		one.queue_free()
	_highway.queue_free()
	await _tree.process_frame


# How long making someone new takes: one car's driver, and a friend joining who sees 40 at once.
func _made() -> void:
	var highway := Highway.new()
	root.add_child(highway)
	var started := Time.get_ticks_usec()
	highway.hear({"vehicles": PackedFloat32Array(), "people": PackedFloat32Array([5000, 10.5, 4.5, 0.0, -1, -1.0])})
	print("one new driver %.2f ms" % ((Time.get_ticks_usec() - started) / 1000.0))
	var people := PackedFloat32Array()
	for i in 40:
		people.append_array(PackedFloat32Array([6000 + i, 10.5 + i * 0.3, 4.5, 0.0, -1, -1.0]))
	started = Time.get_ticks_usec()
	highway.hear({"vehicles": PackedFloat32Array(), "people": people})
	print("a friend joining with 40 about %.2f ms" % ((Time.get_ticks_usec() - started) / 1000.0))
	highway.queue_free()


# The slowest frame once everyone's been made and everything's warmed up.
static func _after_first_second(frames: Array) -> float:
	var time := 0.0
	var most := 0.0
	for one in frames:
		time += one / 1e6
		if time > 1.0:
			most = maxf(most, one)
	return most / 1000.0


static func _average(list: Array) -> float:
	var all := 0.0
	for one in list:
		all += one
	return all / maxf(list.size(), 1.0)
