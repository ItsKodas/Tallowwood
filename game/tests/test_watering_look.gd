extends "res://tests/helper.gd"

# The can, the tank and the sprinkler as they look, and what the mouse does with them.


func _tank(water: int, left := 0) -> Dictionary:
	return {"what": "tank", "cell": Vector2i(10, 10), "turn": 0, "left": left, "water": water}


func _high(mesh: Mesh) -> float:
	return mesh.get_aabb().size.y


func test_the_level_strip_shows_how_full(t):
	var full: Mesh = BuildLook.tank_level(Water.TANK_HOLDS)
	var low: Mesh = BuildLook.tank_level(10)
	t.ok(full != null and low != null, "there's a strip with water in")
	t.ok(_high(full) > _high(low), "taller when it's full: %s and %s" % [_high(full), _high(low)])
	t.eq(BuildLook.tank_level(0), null, "nothing when it's dry")
	t.ok(_high(BuildLook.tank_level(Water.TANK_HOLDS * 2)) <= _high(full) + 0.001, "never more than full")
	t.ok(_high(full) < _high(BuildLook.mesh("tank")), "inside the tank's own height")


func test_the_tank_and_sprinkler_have_shapes(t):
	t.ok(_high(BuildLook.mesh("tank")) > 1.0, "a tank stands taller than a person's waist")
	var sprinkler := _high(BuildLook.mesh("sprinkler"))
	t.ok(sprinkler > 0.2 and sprinkler < 0.8, "a sprinkler's a short post: %s" % sprinkler)


func test_a_new_level_remakes_the_strip(t):
	var builds := Builds.new()
	var all := {4: _tank(0)}
	builds.show_all(all)
	t.ok(builds._drawn[4].inside.mesh == null, "a dry tank shows no water")
	all[4] = all[4].merged({"water": 60}, true)
	builds.change(4)
	var mesh: Mesh = builds._drawn[4].inside.mesh
	t.ok(mesh != null, "the rain or a can's shown")
	all[4] = all[4].merged({"water": 90}, true)
	builds.change(4)
	t.ok(builds._drawn[4].inside.mesh != null and _high(builds._drawn[4].inside.mesh) > _high(mesh), "and goes up with more")
	builds.free()


func test_what_can_be_used(t):
	var can := Things.WATERING_CAN
	t.ok(Hands.can_use(_tank(0)), "a finished tank, to see how full it is")
	t.ok(Hands.can_use(_tank(50), can), "and with the can, to fill it")
	t.ok(not Hands.can_use(_tank(0, 3), can), "not one still going up")
	var pond := {"what": "pond", "cell": Vector2i(10, 10), "turn": 0, "left": 0}
	t.ok(Hands.can_use(pond, can), "a pond fills the can")
	t.ok(not Hands.can_use(pond), "but there's nothing else to do with one")
	t.ok(not Hands.can_use(pond, Things.HOE), "or with a hoe")
	t.ok(not Hands.can_use(pond.merged({"left": 1}, true), can), "or one still going up")
	t.ok(not Hands.can_use({"what": "sprinkler", "cell": Vector2i(10, 10), "turn": 0, "left": 0}, can), "a sprinkler waters by itself")


func test_a_row_to_water(t):
	var along_x := Hands.row_of(Vector2i(3, 3), Vector2i(9, 4))
	t.eq(along_x, range(3, 10).map(func(x: int) -> Vector2i: return Vector2i(x, 3)), "the 7 tiles of y 3")
	var along_y := Hands.row_of(Vector2i(3, 3), Vector2i(3, 20))
	t.eq(along_y, range(3, 13).map(func(y: int) -> Vector2i: return Vector2i(3, y)), "no more than a can waters")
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
	var lines: Array = EscMenu.KEYS.filter(func(row: Array) -> bool: return "tank" in row[1] and "Shift" in row[1])
	t.eq(lines.size(), 1, "one line for the can")
