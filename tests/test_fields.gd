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
	fields.dug.connect(func(soil: Dictionary, _looks: Dictionary): heard.append(soil.size()))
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


# A land for Fields to read, on a day with no rain, or on one that has rained by now.
func land_on(day: int, number := 1, hour := 12.0) -> Dictionary:
	return {"soil": {}, "day": day, "number": number, "hour": hour, "roofs": {}}


func rainy_land() -> Dictionary:
	for number in range(1, 200):
		for day in range(Weather.FIRST_CLEAR_DAYS + 1, 40):
			var weather := Weather.day_of(number, day)
			var spells: Array = weather.spells
			if not spells.is_empty():
				var first: Dictionary = spells[0]
				return land_on(day, number, first.from + 0.25)
	return {}


func crop_on(day: int, watered: int, ready_in := 5) -> Dictionary:
	var soil := Garden.plant("radishes", day - 1)
	soil.watered = watered
	soil.ready = day + ready_in
	return soil


func test_watered_soil_is_wet_and_dry_crops_are_dry(t):
	var state := land_on(2)
	var wet := Vector2i(3, 3)
	var dry := Vector2i(4, 3)
	var bare := Vector2i(5, 3)
	var ripe := Vector2i(6, 3)
	state.soil = {wet: crop_on(2, 2), dry: crop_on(2, 1), bare: BARE, ripe: crop_on(2, 1, -1)}
	var fields := Fields.new()
	var heard := []
	fields.dug.connect(func(_soil: Dictionary, looks: Dictionary): heard.append(looks))
	fields.show_all(state.soil, 2, state)
	fields.step(2, false, state)
	t.eq(heard.size(), 2, "on being shown, and when it's drawn")
	t.eq(heard[-1], {wet: 1, dry: 2}, "watered today is wet, a growing crop from yesterday is dry, bare and ripe are as today")
	fields.free()


func test_with_no_land_every_tile_is_as_today(t):
	var fields := Fields.new()
	var heard := []
	fields.dug.connect(func(_soil: Dictionary, looks: Dictionary): heard.append(looks))
	fields.show_all({Vector2i(3, 3): crop_on(2, 1)}, 2)
	fields.step(2)
	t.eq(heard, [{}, {}], "nothing to tell it what's watered")
	fields.free()


func test_rain_wets_what_isnt_under_a_roof(t):
	var state := rainy_land()
	t.ok(not state.is_empty() and Water.has_rained(state.number, state.day, state.hour), "found a day it rained")
	var day: int = state.day
	var bare := Vector2i(3, 3)
	var roofed := Vector2i(5, 3)
	var dry := Vector2i(7, 3)
	state.soil = {bare: BARE, roofed: BARE, dry: crop_on(day, day - 1)}
	state.roofs = {roofed: {}}
	var fields := Fields.new()
	var heard := []
	fields.dug.connect(func(_soil: Dictionary, looks: Dictionary): heard.append(looks))
	fields.show_all(state.soil, day, state)
	fields.step(day, true, state)
	t.eq(heard[-1].get(bare), 1, "bare soil out in the rain is wet")
	t.ok(not heard[-1].has(roofed), "not under a roof")
	t.eq(heard[-1].get(dry), 1, "the rain waters a crop too")
	fields.free()


func test_rain_starting_remakes_every_piece(t):
	var state := land_on(2)
	state.soil = {Vector2i(3, 3): BARE, Vector2i(25, 3): BARE}
	var fields := Fields.new()
	var heard := []
	fields.dug.connect(func(_soil: Dictionary, looks: Dictionary): heard.append(looks))
	fields.show_all(state.soil, 2, state)
	fields.step(2, false, state)
	var before := fields.get_children()
	heard.clear()
	fields.step(2, false, state)
	t.eq(heard, [], "nothing new, nothing said")
	fields.step(2, true, state)
	t.eq(heard.size(), 1, "the rain coming is news")
	t.ok(before.size() == 2 and before.all(func(piece: Node) -> bool: return piece.is_queued_for_deletion()), "every piece is made again")
	fields.free()


func test_wilted_and_dead_plants_look_different(t):
	for what in Fields.PLACES:
		for stage in Garden.STAGES:
			var healthy: Mesh = Fields.mesh(what, stage)
			var wilted: Mesh = Fields.mesh(what, stage, true)
			t.ok(wilted.get_surface_count() == 1, "%s %d wilted has something to draw" % [what, stage])
			t.ok(wilted.get_aabb() != healthy.get_aabb(), "%s %d droops" % [what, stage])
			t.ok(wilted.get_aabb().size.y < healthy.get_aabb().size.y, "%s %d wilted is shorter" % [what, stage])
		var dead: Mesh = Fields.dead_mesh(what)
		t.ok(dead.get_surface_count() == 1, "dead %s has something to draw" % what)
		for stage in Garden.STAGES:
			t.ok(dead.get_aabb() != Fields.mesh(what, stage).get_aabb(), "dead %s isn't like stage %d" % [what, stage])
		t.ok(dead.get_aabb().size.y < 0.15, "dead %s lies flat: %s" % [what, dead.get_aabb()])


func test_wet_and_dry_soil_have_their_own_colours(t):
	for look in [0, 5, 16 * 3 + 15]:
		var today: Array = (Fields.ground(look) as ArrayMesh).surface_get_arrays(0)
		var wet: Array = (Fields.ground(look, 1) as ArrayMesh).surface_get_arrays(0)
		var dry: Array = (Fields.ground(look, 2) as ArrayMesh).surface_get_arrays(0)
		t.eq(wet[Mesh.ARRAY_VERTEX], today[Mesh.ARRAY_VERTEX], "look %d wet has the same rows" % look)
		t.eq(dry[Mesh.ARRAY_VERTEX], today[Mesh.ARRAY_VERTEX], "look %d dry has the same rows" % look)
		var first: Color = today[Mesh.ARRAY_COLOR][0]
		var first_wet: Color = wet[Mesh.ARRAY_COLOR][0]
		var first_dry: Color = dry[Mesh.ARRAY_COLOR][0]
		t.ok(first_wet.get_luminance() < first.get_luminance() - 0.08, "look %d wet is darker" % look)
		t.ok(first_dry.get_luminance() > first.get_luminance() + 0.04, "look %d dry is paler" % look)


func test_a_rained_on_day_says_so_to_the_ground(t):
	var land := Land.new()
	land.show_dug({Vector2i(3, 3): BARE, Vector2i(4, 3): BARE, Vector2i(5, 3): BARE}, {Vector2i(3, 3): 1, Vector2i(4, 3): 2})
	t.eq(land.dug_at(Vector2i(3, 3)), Color(1.0, 1.0, 0.0), "dug and wet")
	t.ok(absf(land.dug_at(Vector2i(4, 3)).g - 0.5) < 0.01 and land.dug_at(Vector2i(4, 3)).r == 1.0, "dug and dry")
	t.eq(land.dug_at(Vector2i(5, 3)), Color(1.0, 0.0, 0.0), "dug, as today")
	t.eq(land.dug_at(Vector2i(6, 3)), Color(0.0, 0.0, 0.0), "not dug")
	land.free()
