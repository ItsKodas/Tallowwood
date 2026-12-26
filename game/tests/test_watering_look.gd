extends "res://tests/helper.gd"

# The can, the tank and the sprinkler as they look, and what the mouse does with them.


func _tank(water: int, left := 0) -> Dictionary:
	return {"what": "tank", "cell": Vector2i(10, 10), "turn": 0, "left": left, "water": water}


func _high(mesh: Mesh) -> float:
	return mesh.get_aabb().size.y


func test_the_level_strip_shows_how_full(t):
	for size in Water.TANKS.size():
		var holds: int = Water.TANKS[size].holds
		var full: Mesh = BuildLook.tank_level(holds, size)
		var low: Mesh = BuildLook.tank_level(holds / 10, size)
		t.ok(full != null and low != null, "there's a strip with water in, size %d" % size)
		t.ok(_high(full) > _high(low), "taller when it's full: %s and %s" % [_high(full), _high(low)])
		t.eq(BuildLook.tank_level(0, size), null, "nothing when it's dry")
		t.ok(_high(BuildLook.tank_level(holds * 2, size)) <= _high(full) + 0.001, "never more than full")
		t.ok(_high(full) < _high(BuildLook.mesh_of(_tank(0).merged({"size": size}))), "inside the tank's own height")


func test_the_tank_and_sprinkler_have_shapes(t):
	t.ok(_high(BuildLook.mesh("tank")) > 1.0, "a tank stands taller than a person's waist")
	var sprinkler := _high(BuildLook.mesh("sprinkler"))
	t.ok(sprinkler > 0.2 and sprinkler < 0.8, "a sprinkler's a short post: %s" % sprinkler)


func test_a_new_level_remakes_the_strip(t):
	var builds := Builds.new()
	var all := {4: _tank(0)}
	builds.show_all(all)
	t.ok(builds._drawn[4].inside.mesh == null, "a dry tank shows no water")
	all[4] = all[4].merged({"water": 200}, true)
	builds.change(4)
	var mesh: Mesh = builds._drawn[4].inside.mesh
	t.ok(mesh != null, "the rain or a can's shown")
	all[4] = all[4].merged({"water": 450}, true)
	builds.change(4)
	t.ok(builds._drawn[4].inside.mesh != null and _high(builds._drawn[4].inside.mesh) > _high(mesh), "and goes up with more")
	builds.free()


func test_what_can_be_used(t):
	var can := Things.WATERING_CAN
	t.ok(Hands.can_use(_tank(0)), "a finished tank, to see how full it is")
	t.ok(Hands.can_use(_tank(50), can), "and with the can, to fill it")
	var pond := {"what": "pond", "cell": Vector2i(10, 10), "turn": 0, "left": 0}
	t.ok(Hands.can_use(pond, can), "a pond fills the can")
	t.ok(not Hands.can_use(pond), "but there's nothing else to do with one")
	t.ok(not Hands.can_use(pond, Things.HOE), "or with a hoe")
	t.ok(not Hands.can_use(pond.merged({"left": 1}, true), can), "or one still going up")
	start([SAM], true)
	clear_land()
	var was := _as_sam()
	var sprinkler := {"what": "sprinkler", "cell": Vector2i(45, 13), "turn": 0, "left": 0}
	land.change({"do": "build", "id": 900, "build": sprinkler})
	t.ok(Hands.can_use(sprinkler), "one that isn't joined, to join it up")
	t.eq(land.request(SAM, "join_up", {"ids": [900]}), "")
	t.ok(not Hands.can_use(sprinkler, can), "and then it waters by itself")
	var tap := {"what": "garden_tap", "cell": Vector2i(45, 12), "turn": 0, "left": 0}
	t.ok(Hands.can_use(tap, can), "a tap fills the can")
	t.ok(Hands.can_use(tap), "and it's for a drink with nothing in hand, once it's joined")
	_put_back(was, [])


func test_a_row_to_water(t):
	var along_x := Hands.row_of(Vector2i(3, 3), Vector2i(9, 4))
	t.eq(along_x, range(3, 10).map(func(x: int) -> Vector2i: return Vector2i(x, 3)), "the 7 tiles of y 3")
	var along_y := Hands.row_of(Vector2i(3, 3), Vector2i(3, 20))
	t.eq(along_y, range(3, 15).map(func(y: int) -> Vector2i: return Vector2i(3, y)), "no more than a can waters")
	t.eq(Hands.row_of(Vector2i(8, 5), Vector2i(6, 1)), [Vector2i(8, 5), Vector2i(8, 4), Vector2i(8, 3), Vector2i(8, 2), Vector2i(8, 1)], "backwards too")
	t.eq(Hands.row_of(Vector2i(8, 5), Vector2i(8, 5)), [Vector2i(8, 5)], "just the one")


func test_the_can_in_hand_and_on_the_ground(t):
	var rows: Array = IconPictures.PICTURES[Things.WATERING_CAN].strip_edges().split("\n")
	t.eq(rows.size(), IconPictures.SIZE, "an icon as tall as the rest")
	t.ok(rows.all(func(row: String) -> bool: return row.length() == IconPictures.SIZE), "and as wide")
	t.ok(rows.any(func(row: String) -> bool: return "u" in row), "with water in it")
	var held: Mesh = PersonLook.tool(Things.WATERING_CAN)
	var stick: Mesh = PersonLook.tool("nothing")
	t.ok(held.get_aabb() != stick.get_aabb(), "a can, not a stick")
	t.ok(PersonLook.TOOLS.has(Things.WATERING_CAN), "made smaller in someone's hand")
	var blocks := Blocks.new()
	GoodsLook.pile(blocks, Things.WATERING_CAN, 1, BuildLook.spaces("pile")[0])
	var ground := blocks.mesh()
	t.ok(ground.get_aabb().size.y > 0.2, "it stands on the ground as a can")
	t.ok(BuildLook.spaces("pile")[0].encloses(ground.get_aabb()), "inside a pile's room")


func test_how_to_play_has_the_can(t):
	var lines: Array = ControlsPage.FIXED.filter(func(row: Array) -> bool: return row[0] == "Shift + drag" and "water a row" in row[2])
	t.eq(lines.size(), 1, "Shift says it waters a row with the can")
	t.eq(ControlsPage.FIXED.filter(func(row: Array) -> bool: return row[0] == "Left click" and "fill the can" in row[2]).size(), 1, "and Click says where to fill it")


# Bare land on a clear day, Sam with the can and some water, and tomatoes that want water along y 12 from x 4 to x 22.
func _garden(water := Water.CAN_HOLDS) -> void:
	start([SAM])
	clear_land()
	for n in range(1, 200):
		var day := Weather.day_of(n, 5)
		if day.kind == "clear":
			land.state.number = n
			break
	land.state.day = 5
	land.state.hour = 12.0
	for x in range(4, 23):
		land.state.soil[Vector2i(x, 12)] = Garden.plant("tomatoes", 4, SAM)
	var bar: Array = land.state.people[SAM].bar.duplicate(true)
	bar[0] = {"item": Things.WATERING_CAN, "count": 1}
	land.set_person(SAM, {"bar": bar, "water": water})
	land.stand(SAM, Vector2(18.5, 13.5))
	land.take_changes()


func test_a_row_only_counts_what_i_can_reach(t):
	_garden()
	var spot := Vector2(18.5, 13.5)
	var row := Hands.row_of(Vector2i(4, 12), Vector2i(13, 12))
	var near := Hands.in_reach(row, spot, Plot.blocked(land.state))
	t.ok(not near.is_empty() and near.size() < row.size(), "some of it's too far: %s" % [near])
	t.ok(near.all(func(cell: Vector2i) -> bool: return Plot.far_from(spot, Rect2i(cell, Vector2i.ONE)) <= Water.ROW_REACH + Homestead.REACH_SLACK), "")
	t.eq(Hands.in_reach(Hands.row_of(Vector2i(4, 3), Vector2i(4, 10)), spot, Plot.blocked(land.state)), [], "none of this one")
	# The host waters exactly the ones I'd mark.
	t.eq(land.request(SAM, "water_row", {"slot": 0, "cells": row}), "")
	var watered := row.filter(func(cell: Vector2i) -> bool: return land.state.soil[cell].get("watered", -1) == land.state.day)
	t.eq(watered, near, "the same tiles")


# Hands in the scene's place: Folks, the screen and the land, with the pointer on whatever tile under says.
func _hands(under: Array) -> Array:
	var folks := Folks.new()
	folks.spot = Vector2(18.5, 13.5)
	var parts := [PixelScreen.new(), WildLand.new(), Houses.new()]
	var hands := Hands.new(folks, parts[0], parts[1], parts[2])
	hands.ground_under = func(_pointer: Vector2) -> Vector2: return Vector2(under[0]) + Vector2(0.5, 0.5)
	return [hands, folks] + parts


func _shift(is_down: bool) -> void:
	var key := InputEventKey.new()
	key.keycode = KEY_SHIFT
	key.physical_keycode = KEY_SHIFT
	key.pressed = is_down
	Input.parse_input_event(key)
	Input.flush_buffered_events()


func _mouse(is_down: bool) -> void:
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.pressed = is_down
	Input.parse_input_event(button)
	Input.flush_buffered_events()


func test_shift_and_drag_sends_one_row(t):
	_garden()
	var was := [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = SAM
	Session.world = land
	var asked := []
	var hear := func(action: String, why: String) -> void: asked.append([action, why])
	Session.answered.connect(hear)
	var under := [Vector2i(12, 12)]
	var made := _hands(under)
	var hands: Hands = made[0]
	# Pressed with Shift held starts a row, and nothing goes until it's let go.
	_shift(true)
	_mouse(true)
	hands.press(true)
	hands.step(0.1, Vector2.ZERO, true)
	t.ok(hands.is_dragging(), "a row's being drawn")
	t.ok(Input.is_key_pressed(KEY_SHIFT), "the test can hold Shift")
	under[0] = Vector2i(19, 12)
	hands.step(0.1, Vector2.ZERO, true)
	t.eq(asked, [], "nothing yet")
	t.ok(hands.note.begins_with("Water 8 tiles"), "says how many: %s" % hands.note)
	_mouse(false)
	hands.press(false)
	hands.step(0.1, Vector2.ZERO, true)
	hands.step(0.1, Vector2.ZERO, true)
	t.eq(asked, [["water_row", ""]], "sent once")
	t.ok(not hands.is_dragging(), "and done")
	t.eq(land.state.people[SAM].water, Water.CAN_HOLDS - 8, "8 tiles watered")
	# Letting go, as opening the map or the window losing the mouse does, drops it without sending.
	for drop: Callable in [hands.let_go]:
		asked.clear()
		under[0] = Vector2i(21, 12)
		_mouse(true)
		hands.press(true)
		hands.step(0.1, Vector2.ZERO, true)
		t.ok(hands.is_dragging(), "another row")
		drop.call()
		hands.step(0.1, Vector2.ZERO, true)
		_mouse(false)
		hands.press(false)
		hands.step(0.1, Vector2.ZERO, true)
		t.ok(not hands.is_dragging(), "dropped")
		t.eq(asked, [], "and nothing sent")
		t.eq(land.state.people[SAM].water, Water.CAN_HOLDS - 8, "the can's no emptier")
	# A row that's all too far says so, and sends nothing.
	under[0] = Vector2i(4, 3)
	_mouse(true)
	hands.press(true)
	hands.step(0.1, Vector2.ZERO, true)
	under[0] = Vector2i(4, 10)
	hands.step(0.1, Vector2.ZERO, true)
	t.eq(hands.note, Hands.CLOSER, "too far")
	_mouse(false)
	hands.press(false)
	hands.step(0.1, Vector2.ZERO, true)
	t.eq(asked, [], "nothing sent for it")
	_shift(false)
	Session.answered.disconnect(hear)
	for part: Object in made:
		part.free()
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]


func test_pointing_beside_a_sprinkler_tells_of_the_crop(t):
	_garden()
	var id := build(SAM, "sprinkler", Vector2i(20, 13))
	t.ok(id != 0 and land.state.builds[id].left <= 0, "a sprinkler beside the tomatoes")
	land.take_changes()
	var was := [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = SAM
	Session.world = land
	var under := [Vector2i(20, 13)]
	var made := _hands(under)
	var hands: Hands = made[0]
	hands.stands_on = func(cell: Vector2i) -> Array:
		return land.state.builds.keys().filter(func(one: int) -> bool: return Plot.area(land.state.builds[one]).has_point(cell))
	var name: String = Things.BUILDS.sprinkler.name
	# A whole step would ask the screen's camera, which isn't in a window here, so just what the note's made from.
	var told := Hands.tell_of_water(land.state, hands._water_build_at_pointer())
	t.ok(told.begins_with(name), "on it, it's the sprinkler: %s" % told)
	under[0] = Vector2i(20, 12)
	t.eq(Hands.tell_of_water(land.state, hands._water_build_at_pointer()), "", "beside it, it's not")
	t.ok(hands._tell_of_soil() != "", "but the tomatoes: %s" % hands._tell_of_soil())
	for part: Object in made:
		part.free()
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]


# Session as the scene has it, for Sam on this land, and how to put it back.
func _as_sam() -> Array:
	var was := [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = SAM
	Session.world = land
	return was


func _put_back(was: Array, made: Array) -> void:
	for part: Object in made:
		part.free()
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]


func _shown(hands: Hands) -> Array:
	return hands._sprinkle_marks.filter(func(one: MeshInstance3D) -> bool: return one.visible)


func test_a_sprinkler_shows_where_it_waters(t):
	_garden()
	land.change({"do": "build", "id": 900, "build": _tank(100).merged({"cell": Vector2i(16, 9)}, true)})
	var id := build(SAM, "sprinkler", Vector2i(20, 13))
	t.ok(id != 0, "a sprinkler")
	var was := _as_sam()
	var under := [Vector2i(20, 13)]
	var made := _hands(under)
	var hands: Hands = made[0]
	hands.stands_on = func(cell: Vector2i) -> Array:
		return land.state.builds.keys().filter(func(one: int) -> bool: return Plot.area(land.state.builds[one]).has_point(cell))
	# A whole step would ask the screen's camera, which isn't in a window here.
	t.eq(hands._show_water_at_pointer(), "\n".join([Things.BUILDS.sprinkler.name, Pipes.NOT_JOINED, Hands.CLICK_TO_JOIN]), "pointing at it")
	var shown := _shown(hands)
	t.eq(shown.size(), Water.SPRINKLES.size(), "its 12 tiles")
	var spots := shown.map(func(one: MeshInstance3D) -> Vector2: return Vector2(one.position.x, one.position.z))
	for offset in Water.SPRINKLES:
		t.ok(Vector2(Vector2i(20, 13) + offset) + Vector2(0.5, 0.5) in spots, "the tile at %s" % offset)
	t.eq(land.request(SAM, "join_up", {"ids": [id]}), "")
	t.ok(not Pipes.NOT_JOINED in hands._show_water_at_pointer(), "joined up")
	for one in hands._sprinkle_marks:
		one.visible = false
	under[0] = Vector2i(16, 9)
	t.ok(hands._show_water_at_pointer().begins_with(Water.TANKS[0].name), "pointing at the tank")
	t.eq(_shown(hands), [], "marks none of it")
	_put_back(was, made)


func test_placing_a_sprinkler_says_if_it_isnt_joined(t):
	_garden()
	land.change({"do": "build", "id": 900, "build": _tank(100).merged({"cell": Vector2i(16, 9)}, true)})
	land.change({"do": "pipes", "cells": [Vector2i(18, 9), Vector2i(19, 9), Vector2i(20, 9)], "is_on": true, "by": SAM})
	var was := _as_sam()
	var under := [Vector2i(20, 14)]
	var made := _hands(under)
	var hands: Hands = made[0]
	hands.start_placing("sprinkler")
	hands.step(0.1, Vector2.ZERO, true)
	t.ok(Pipes.NOT_JOINED in hands.note, "no pipe: %s" % hands.note)
	t.eq(_shown(hands).size(), Water.SPRINKLES.size(), "but its tiles are shown")
	under[0] = Vector2i(20, 9)
	hands.step(0.1, Vector2.ZERO, true)
	t.ok(not Pipes.NOT_JOINED in hands.note, "on the end of one: %s" % hands.note)
	_put_back(was, made)


func test_a_dead_crop_says_how_to_clear_it(t):
	_garden()
	var cell := Vector2i(18, 12)
	land.state.soil[cell].dead = true
	var was := _as_sam()
	var made := _hands([cell])
	var hands: Hands = made[0]
	var folks: Folks = made[1]
	var heard := []
	hands.said.connect(func(text: String) -> void: heard.append(text))
	t.eq(hands._tell_of_crop(), "Dead tomatoes\n" + Hands.clear_dead(), "pointing at it")
	for item: String in [Things.HOE, "tomato_seeds", Things.WATERING_CAN, Things.PICKAXE]:
		heard.clear()
		hands._quiet_for.clear()
		folks.held = item
		hands._explain_soil()
		t.eq(heard, [Hands.dead_words()], "clicking with %s" % item)
	_put_back(was, made)


func test_right_click_on_a_pond_fills_the_can(t):
	_garden(2)
	var pond := build(SAM, "pond", Vector2i(19, 14))
	t.ok(pond != 0, "a pond beside Sam")
	var was := _as_sam()
	var asked := []
	var hear := func(action: String, why: String) -> void: asked.append([action, why])
	Session.answered.connect(hear)
	var made := _hands([Vector2i(19, 14)])
	var hands: Hands = made[0]
	hands.step(0.1, Vector2.ZERO, true)
	t.eq(made[1].held, Things.WATERING_CAN, "the can's in hand")
	hands.put_in_at_pointer()
	t.eq(asked, [["fill", ""]], "it fills")
	t.eq(land.state.people[SAM].water, Water.CAN_HOLDS, "to the top")
	t.eq(Bag.count(land.state.people[SAM].bar, Things.WATERING_CAN), 1, "and the can's still in hand")
	Session.answered.disconnect(hear)
	_put_back(was, made)
