extends RefCounted

# The bench itself, loaded by bench_people.gd once everything's ready.
#
# How quick strangers and players are to step and draw, with 20 strangers and 6 of us, then 40 and 10. Not one of the tests:
# it needs a window, and its numbers go by the PC.
#
#   godot --path game -s tests/bench_people.gd --position 4640,90
#
# Prints how long making every body shape takes, as behind the loading screen, then the slowest 1 in 100 frames, the slowest
# frame, posing time a frame, the host's stepping time a frame and draw calls a person. Then a car pulling in, a friend joining,
# and memory, static and video, as two rounds of 300 strangers come and go, each staying a second and pulling a few faces.

const SECONDS := 60.0
const RUNS := [[20, 6], [40, 10]]

var root: Window
var _tree: SceneTree
var _land: Homestead
var _highway: Highway
var _luck := RandomNumberGenerator.new()
# The players' looks have their own luck, so the strangers walk the same ways as before there were looks to draw.
var _dress := RandomNumberGenerator.new()


func run(tree: SceneTree) -> void:
	_tree = tree
	root = tree.root
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_luck.seed = 3
	_dress.seed = 3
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
	var began := Time.get_ticks_usec()
	var warming := 1
	while not PersonLook.warm(PersonLook.WARM_LOADING):
		warming += 1
		await _tree.process_frame
	print("making every body shape: %.0f ms over %d frames (%d shapes)" % [(Time.get_ticks_usec() - began) / 1000.0, warming, PersonLook.every_shape().size()])
	for run in RUNS:
		await _run(run[0], run[1])
	await _made()
	await _memory()


func _run(strangers: int, players: int) -> void:
	_highway = Highway.new()
	root.add_child(_highway)
	_land.traffic.shoppers.clear()
	for i in strangers:
		_land.traffic.shoppers.append({"id": 100 + i, "at": Vector2(_luck.randi_range(9, 26), _luck.randi_range(1, 12)) + Vector2.ONE * 0.5, "facing": 0.0, "way": [], "doing": "in", "item": "", "wait": 0.0, "carries": "", "seat": {}, "speed": Moving.speed_of(100 + i, Kinds.of(100 + i, "car"))})
	var ours := []
	for i in players:
		var one := Person.new()
		one.wear(Looks.surprise(["male", "female"][i % 2], _dress))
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


# A car pulling in: the frame its driver's dressed against the frame before, with their shapes made, and with one shape still
# to make. Then a friend joining, who sees 40 at once.
func _made() -> void:
	var highway := Highway.new()
	root.add_child(highway)
	highway.hear({"vehicles": PackedFloat32Array(), "people": PackedFloat32Array()})
	var before := []
	var pulls_in := []
	var cold := []
	for i in 20:
		var id := 5000 + i
		var look := highway.look_of(id)
		if i % 2 == 1:
			Blocks.kept.erase(PersonLook.parts(look)[1].name)
		var started := Time.get_ticks_usec()
		highway.step(1.0 / 60.0, 0.0)
		before.append(Time.get_ticks_usec() - started)
		highway.hear({"vehicles": PackedFloat32Array(), "people": PackedFloat32Array([id, 10.5 + i * 0.2, 4.5, 0.0, -1, -1.0])})
		started = Time.get_ticks_usec()
		highway.step(1.0 / 60.0, 0.0)
		(cold if i % 2 == 1 else pulls_in).append(Time.get_ticks_usec() - started)
		await _tree.process_frame
	print("a car pulls in: %.2f ms longer at most, its shapes made; %.2f ms longer with a shape to make" % [(pulls_in.max() - _average(before)) / 1000.0, (cold.max() - _average(before)) / 1000.0])
	highway.queue_free()
	highway = Highway.new()
	root.add_child(highway)
	var started := Time.get_ticks_usec()
	var people := PackedFloat32Array()
	for i in 40:
		people.append_array(PackedFloat32Array([6000 + i, 10.5 + i * 0.3, 4.5, 0.0, -1, -1.0]))
	started = Time.get_ticks_usec()
	highway.hear({"vehicles": PackedFloat32Array(), "people": people})
	print("a friend joining with 40 about %.2f ms" % ((Time.get_ticks_usec() - started) / 1000.0))
	highway.queue_free()
	# The same, before any shapes are made: the ones with shapes at once, the rest a shape a frame.
	for key in Blocks.kept.keys():
		if key is String and key.begins_with(PersonLook.SHAPES):
			Blocks.kept.erase(key)
	highway = Highway.new()
	root.add_child(highway)
	var unmade := PersonLook.every_shape().filter(func(part): return not Blocks.kept.has(part.name)).size()
	started = Time.get_ticks_usec()
	highway.hear({"vehicles": PackedFloat32Array(), "people": people})
	var joined := (Time.get_ticks_usec() - started) / 1000.0
	print("shapes unmade as they join: %d of %d" % [unmade, PersonLook.every_shape().size()])
	var slowest := 0.0
	var frames := 0
	while not highway._waiting.is_empty():
		started = Time.get_ticks_usec()
		highway.step(1.0 / 60.0, 0.0)
		slowest = maxf(slowest, (Time.get_ticks_usec() - started) / 1000.0)
		frames += 1
		await _tree.process_frame
	print("a friend joining with 40 before any shapes: %.2f ms, then %.2f ms a frame at most, all there after %d frames" % [joined, slowest, frames])
	highway.queue_free()


# Memory, static and video, and the time a frame takes, as two rounds of 300 different strangers come and go, five at a
# time, each staying a second and pulling a few faces. The second round is like a second hour: it should hardly grow.
func _memory() -> void:
	var highway := Highway.new()
	root.add_child(highway)
	highway.hear({"vehicles": PackedFloat32Array(), "people": PackedFloat32Array()})
	await _tree.process_frame
	var memory := [_memory_now()]
	var frame := Performance.get_monitor(Performance.TIME_PROCESS)
	for lap in 2:
		for batch in 60:
			var people := PackedFloat32Array()
			for i in 5:
				people.append_array(PackedFloat32Array([20000 + lap * 1000 + batch * 5 + i, 10.5 + i, 4.5, 0.0, -1, -1.0]))
			highway.hear({"vehicles": PackedFloat32Array(), "people": people})
			for f in 60:
				highway.step(1.0 / 60.0, 0.0)
				if f == 30:
					for one in highway._shoppers.values():
						for face in ["smile", "left", "beam"]:
							FarFace.of(one.person._look, PersonLook.HEAD, face, false, one.person._face_key)
				await _tree.process_frame
		highway.hear({"vehicles": PackedFloat32Array(), "people": PackedFloat32Array()})
		for f in 70:
			highway.step(1.0 / 60.0, 0.0)
			await _tree.process_frame
		memory.append(_memory_now())
	print("memory, static and video: %.1f MB before, %.1f MB after 300 strangers, %.1f MB after 600: %.1f MB more in the second round; a frame %.2f ms before, %.2f ms after" % [memory[0], memory[1], memory[2], memory[2] - memory[1], frame * 1000.0, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0])
	highway.queue_free()


static func _memory_now() -> float:
	return (OS.get_static_memory_usage() + Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / 1048576.0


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
