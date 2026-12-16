extends RefCounted

const BARE := {"what": ""}


func test_a_tile_knows_which_sides_have_more_soil(t):
	var soil := {Vector2i(5, 5): BARE, Vector2i(6, 5): BARE, Vector2i(5, 4): BARE}
	t.eq(Fields.look_of(Vector2i(5, 5), soil) % 16, 2 + 4, "soil to the right and behind")
	t.eq(Fields.look_of(Vector2i(6, 5), soil) % 16, 1, "soil to the left only")
	t.eq(Fields.look_of(Vector2i(9, 9), {Vector2i(9, 9): BARE}) % 16, 0, "a tile on its own joins nothing")
	var ways := {}
	for x in 8:
		ways[Fields.look_of(Vector2i(x, 0), {}) / 16] = true
	t.ok(ways.size() > 1 and ways.keys().all(func(way): return way >= 0 and way < Fields.LOOKS), "tiles in a row aren't all dug the same way")


func test_every_look_of_soil_can_be_made(t):
	for look in Fields.LOOKS * 16:
		var mesh: Mesh = Fields.ground(look)
		t.ok(mesh.get_surface_count() == 1, "look %d has something to draw" % look)
		t.ok(mesh.get_aabb().size.y < 0.2, "look %d stays low enough for the plants on top" % look)
		var box := mesh.get_aabb()
		t.ok(box.position.x >= -0.5 and box.end.x <= 0.5 and box.position.z >= -0.5 and box.end.z <= 0.5,
				"look %d stays in its own tile, off any path or floor next door: %s" % [look, box])


func test_the_ground_hears_of_every_change(t):
	var fields := Fields.new()
	var heard := []
	fields.dug.connect(func(soil): heard.append(soil.size()))
	var soil := {Vector2i(3, 3): BARE}
	fields.show_all(soil, 1)
	fields.step(1)
	t.eq(heard, [1, 1], "on being shown, and when it's drawn")
	heard.clear()
	fields.step(1)
	t.eq(heard, [], "nothing new, nothing said")
	soil[Vector2i(4, 3)] = BARE
	fields.change(Vector2i(4, 3))
	fields.step(1)
	t.eq(heard, [2], "a newly dug tile")
	fields.free()


func test_digging_beside_a_tile_remakes_it_across_pieces(t):
	var fields := Fields.new()
	var soil := {Vector2i(Fields.PIECE - 1, 2): BARE}
	fields.show_all(soil, 1)
	fields.step(1)
	var before: Node = fields.get_child(0)
	soil[Vector2i(Fields.PIECE, 2)] = BARE
	fields.change(Vector2i(Fields.PIECE, 2))
	fields.step(1)
	t.ok(before.is_queued_for_deletion(), "the tile next door, in the next piece, is made again so its rows run on")
	fields.free()
