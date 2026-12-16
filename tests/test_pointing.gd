extends RefCounted

const SAM := "Sam"
const KINDS := ["fence", "wall", "planter", "stump", "campfire", "birdbath", "crate", "counter", "lantern", "bbq"]
const BESIDE := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


func _start(tree: SceneTree) -> Array:
	var land := Homestead.start(7)
	land.arrive(SAM, Looks.clean({"name": SAM}))
	land.take_changes()
	var was := [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = SAM
	Session.world = land
	var main: Main = load("res://view/main.tscn").instantiate()
	main.reads_command_line = false
	main.uses_router = false
	main.uses_discord = false
	main.moves_mouse = false
	main.settings_path = "user://test_view.cfg"
	await tree.process_frame
	tree.root.add_child(main)
	main.around.arrives = false
	main._on_joined(Plot.START, 0.0)
	await tree.process_frame
	return [land, main, was]


func _end(tree: SceneTree, main: Main, was: Array) -> void:
	main.screen.turn_to(0)
	main.queue_free()
	await tree.process_frame
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]


func _put(land: Homestead, builds: Dictionary) -> Dictionary:
	for id in land.state.builds.keys():
		land.change({"do": "build", "id": id, "build": null})
	land.state.wanted.clear()
	var ids := {}
	for cell in builds:
		var id: int = land.state.next_id
		var extra: Dictionary = builds[cell] if builds[cell] is Dictionary else {"what": builds[cell]}
		land.change({"do": "build", "id": id, "build": {"cell": cell, "turn": 0, "left": 0, "by": SAM}.merged(extra, true)})
		ids[cell] = id
	for change in land.take_changes():
		Session.changed.emit(change)
	return ids


func _top_of(part: MeshInstance3D) -> Vector3:
	var box := part.global_transform * part.get_aabb()
	return Vector3(box.get_center().x, box.end.y, box.get_center().z)


func _pick(main: Main, spot: Vector3) -> int:
	main.hands._pointer = main.screen.on_screen(spot)
	return main.hands._build_at_pointer(func(_build): return true)


# Small things in a row: pointing at the top of one picks that one, never its neighbour, from any side.
func test_pointing_at_one_of_a_row_picks_it(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var middle := Vector2i(Plot.START.floor()) + Vector2i(3, 3)
	var wrong := []
	for what in KINDS:
		var builds := {middle: what}
		for across in BESIDE:
			builds[middle + across] = what
		var ids := _put(land, builds)
		await tree.process_frame
		var shape: MeshInstance3D = main._builds._drawn[ids[middle]].shape
		var box := shape.global_transform * shape.get_aabb()
		for turn in 4:
			main.screen.turn_to(turn)
			await tree.process_frame
			if _pick(main, Vector3(box.get_center().x, box.end.y, box.get_center().z)) != ids[middle]:
				wrong.append("%s turned %d" % [what, turn])
	t.eq(wrong, [], "the one pointed at, every time")
	await _end(tree, main, started[2])


# A path tile, or bare ground, beside something (and not hidden behind it) is what's picked, not the thing.
func test_pointing_beside_something_picks_the_tile(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var middle := Vector2i(Plot.START.floor()) + Vector2i(3, 3)
	var wrong := []
	for what in ["crate", "bench", "lantern", "planter", "fence"]:
		for across in BESIDE:
			var tile: Vector2i = middle + across * (2 if what == "bench" and across.x > 0 else 1)
			for turn in 4:
				main.screen.turn_to(turn)
				var nearer := Iso.nearer()
				# Behind it, the thing's picture really is in the way.
				if Vector2(across).dot(nearer) < 0.0:
					continue
				var ids := _put(land, {middle: what, tile: "stone_path"})
				await tree.process_frame
				# All over the tile, but not right on its edge.
				var spots := []
				for x in [0.2, 0.5, 0.8]:
					for y in [0.2, 0.5, 0.8]:
						spots.append(Vector3(tile.x + x, 0.0, tile.y + y))
				if spots.any(func(spot): return _pick(main, spot) != ids[tile]):
					wrong.append("path beside %s, %s, turned %d" % [what, across, turn])
				_put(land, {middle: what})
				await tree.process_frame
				if spots.any(func(spot): return _pick(main, spot) != 0):
					wrong.append("grass beside %s, %s, turned %d" % [what, across, turn])
	t.eq(wrong, [], "the tile under the pointer")
	await _end(tree, main, started[2])


# One crate behind another as the camera sees it: all of the front one's top picks the front one. Gravel, the goods on a
# pile or pallet, a crate still going up, and a path under string lights can all be picked too.
func test_pointing_at_what_is_drawn(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var middle := Vector2i(Plot.START.floor()) + Vector2i(3, 3)
	var wrong := []
	for turn in 4:
		main.screen.turn_to(turn)
		var nearer := Iso.nearer()
		var behind: Vector2i = middle - Vector2i(int(signf(nearer.x)), int(signf(nearer.y)))
		var ids := _put(land, {middle: "crate", behind: "crate"})
		await tree.process_frame
		var shape: MeshInstance3D = main._builds._drawn[ids[middle]].shape
		var box := shape.global_transform * shape.get_aabb()
		for x in [0.15, 0.5, 0.85]:
			for z in [0.15, 0.5, 0.85]:
				var spot := Vector3(box.position.x + box.size.x * x, box.end.y, box.position.z + box.size.z * z)
				if _pick(main, spot) != ids[middle]:
					wrong.append("front crate's top at %s, %s, turned %d" % [x, z, turn])
	main.screen.turn_to(0)
	var pile := Bag.empty(1)
	Bag.put(pile, "wood", 5)
	var pallet := Bag.empty(8)
	Bag.put(pallet, "stone", 20)
	var odd := {
		"gravel": {middle: "gravel_path", middle + Vector2i(0, -1): "crate"},
		"pile": {middle: {"what": "pile", "slots": pile}},
		"pallet": {middle: {"what": "pallet", "slots": pallet}},
		"crate going up": {middle: {"what": "crate", "left": 2}},
	}
	for name in odd:
		var ids := _put(land, odd[name])
		await tree.process_frame
		var one: Dictionary = main._builds._drawn[ids[middle]]
		var spot := Vector3(middle.x + 0.5, 0.0, middle.y + 0.5)
		if name in ["pile", "pallet"]:
			spot = _top_of(one.inside)
		elif name == "crate going up":
			spot = _top_of(one.stakes)
		if _pick(main, spot) != ids[middle]:
			wrong.append(name)
	var lights := middle + Vector2i(-1, 0)
	var ids := _put(land, {lights: "string_lights", middle: "stone_path"})
	await tree.process_frame
	if _pick(main, Vector3(middle.x + 0.5, 0.0, middle.y + 0.5)) != ids[middle]:
		wrong.append("path under string lights")
	t.eq(wrong, [], "whatever's drawn there")
	await _end(tree, main, started[2])


# A turned bench, a crate in front standing in the way of one behind, plans only where they're marked out, string lights
# by their own tiles, a crate going up by its frame, and whatever's gone thin round someone hidden seen through.
func test_pointing_odd_cases(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var middle := Vector2i(Plot.START.floor()) + Vector2i(3, 3)
	var wrong := []
	main.screen.turn_to(0)
	var nearer := Iso.nearer()
	var behind: Vector2i = middle - Vector2i(int(signf(nearer.x)), int(signf(nearer.y)))
	var ids := _put(land, {middle: {"what": "bench", "turn": 1}})
	await tree.process_frame
	if _pick(main, _top_of(main._builds._drawn[ids[middle]].shape)) != ids[middle]:
		wrong.append("turned bench")
	ids = _put(land, {middle: "crate", behind: "crate"})
	await tree.process_frame
	main.hands._pointer = main.screen.on_screen(_top_of(main._builds._drawn[ids[middle]].shape))
	if main.hands._build_at_pointer(func(build): return build.cell == behind) != 0:
		wrong.append("the crate behind, through the one in front")
	var path := middle + Vector2i(1, 0)
	ids = _put(land, {path: "stone_path"})
	land.state.wanted[99] = {"what": "crate", "cell": middle, "turn": 0, "left": 2, "by": SAM}
	main.hands._pointer = main.screen.on_screen(Vector3(path.x + 0.2, 0.0, path.y + 0.5))
	if main.hands.wish_at_pointer() != 0:
		wrong.append("a plan from the tile beside it")
	main.hands._pointer = main.screen.on_screen(Vector3(middle.x + 0.5, 0.0, middle.y + 0.5))
	if main.hands.wish_at_pointer() != 99:
		wrong.append("a plan where it's marked out")
	ids = _put(land, {middle: "shelves"})
	await tree.process_frame
	main.hands._pointer = main.screen.on_screen(_top_of(main._builds._drawn[ids[middle]].shape))
	# On the ground the pointer looks through to, behind the shelves.
	var hidden_cell := Vector2i(main.hands._ground(main.hands._pointer).floor())
	t.ok(not Plot.area(land.state.builds[ids[middle]]).has_point(hidden_cell), "the ground looked through to is behind them")
	land.state.wanted[98] = {"what": "crate", "cell": hidden_cell, "turn": 0, "left": 2, "by": SAM}
	if main.hands.wish_at_pointer() != 0:
		wrong.append("a plan behind shelves, through them")
	var pile := Bag.empty(1)
	Bag.put(pile, "wood", 5)
	ids = _put(land, {middle: {"what": "pile", "slots": pile}})
	land.state.wanted[97] = {"what": "crate", "cell": middle, "turn": 0, "left": 2, "by": SAM}
	await tree.process_frame
	main.hands._pointer = main.screen.on_screen(_top_of(main._builds._drawn[ids[middle]].inside))
	if main.hands.wish_at_pointer() != 97:
		wrong.append("a plan waiting on a pile")
	ids = _put(land, {middle: "string_lights"})
	await tree.process_frame
	if _pick(main, Vector3(middle.x + 1.5, 0.0, middle.y + 0.5)) != ids[middle]:
		wrong.append("string lights by their tile")
	ids = _put(land, {middle: {"what": "crate", "left": 2}})
	await tree.process_frame
	if _pick(main, _top_of(main._builds._drawn[ids[middle]].shape)) != ids[middle]:
		wrong.append("a crate going up, by its frame")
	ids = _put(land, {middle: "shelves"})
	await tree.process_frame
	var shape: MeshInstance3D = main._builds._drawn[ids[middle]].shape
	var box := shape.global_transform * shape.get_aabb()
	var middle_of := box.get_center()
	var someone := middle_of - Vector3(nearer.x, 0.0, nearer.y) * 0.9
	Blocks.thin = [Vector4(someone.x, 0.6, someone.z, 1.0)]
	if _pick(main, middle_of) == ids[middle]:
		wrong.append("shelves gone thin round someone behind them")
	if _pick(main, Vector3(middle_of.x, 0.05, middle_of.z)) != ids[middle]:
		wrong.append("the foot of the shelves, which never goes")
	Blocks.thin = []
	t.eq(wrong, [], "the one meant")
	await _end(tree, main, started[2])


# A parking bay on the roadside strip is picked where its lines are painted, nearer the road than its tiles, from any side,
# and never the bay beside it.
func test_pointing_at_a_bay_on_the_strip(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var cell := Vector2i(20, -2)
	var wrong := []
	var ids := _put(land, {cell: {"what": "parking_bay", "turn": 1}, cell + Vector2i(7, 0): {"what": "parking_bay", "turn": 1}})
	await tree.process_frame
	var bay: Dictionary = land.state.builds[ids[cell]]
	t.ok(Parking.is_on_strip(bay), "on the strip")
	var lines := Parking.drawn_rect(bay)
	for turn in 4:
		main.screen.turn_to(turn)
		await tree.process_frame
		for x in [0.05, 0.5, 0.95]:
			for y in [0.2, 0.5, 0.8]:
				var spot := lines.position + lines.size * Vector2(x, y)
				if _pick(main, Vector3(spot.x, 0.0, spot.y)) != ids[cell]:
					wrong.append("%.2f, %.2f, turned %d" % [spot.x, spot.y, turn])
				# By what's drawn there, not only by being the nearest.
				elif main.hands._build_seen_at_pointer(func(_build): return true) != ids[cell]:
					wrong.append("not seen at %.2f, %.2f, turned %d" % [spot.x, spot.y, turn])
	t.eq(wrong, [], "the bay, wherever its lines are")
	await _end(tree, main, started[2])
