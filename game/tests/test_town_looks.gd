extends RefCounted

# How the town things look: Lorna's neon and boards and Bert's finds, as builds at the stop and as icons, and the neon and
# lamps lit only when they count as lit.


func test_every_town_item_has_a_look_and_icon(t):
	for item in TownStock.LORNAS + TownStock.FINDS + TownStock.ORDINARY:
		var node := TownThingsLook.make(item)
		t.ok(node != null and node.get_child_count() > 0, item)
		node.free()
		t.ok(IconPictures.PICTURES.has(item), item)
	t.ok(IconPictures.PICTURES.has("taxi"))


# Each stands on the ground inside its cells whichever way it's turned, and is big enough to make out.
func test_each_stands_in_its_cells(t):
	for what in TownStock.LORNAS + TownStock.FINDS + TownStock.ORDINARY + ["town_table", "town_shelf", "town_floor"]:
		var shape := BuildLook.mesh(what)
		t.ok(shape.get_surface_count() > 0, "%s has a shape" % what)
		var size: Vector2i = Things.BUILDS[what].size
		for turn in 4:
			var box: AABB = BuildLook.standing(what, Vector2i(10, 10), turn) * shape.get_aabb()
			var cells := Plot.size_of(what, turn)
			t.ok(box.position.y >= -0.001, "%s turn %d: stands on the ground: %s" % [what, turn, box])
			t.ok(Rect2(10.0, 10.0, cells.x, cells.y).grow(0.001).encloses(Rect2(box.position.x, box.position.z, box.size.x, box.size.z)),
				"%s turn %d: inside its cells: %s" % [what, turn, box])
		t.ok(shape.get_aabb().size.y > 0.15, "%s can be seen: %s" % [what, shape.get_aabb()])
		t.ok(shape.get_aabb().size.y < 2.0, "%s hides nobody: %s" % [what, shape.get_aabb()])
		t.ok(size.x >= 1 and size.y >= 1, what)


func test_the_floor_spot_is_low(t):
	t.eq(TownThingsLook.TOPS.town_floor, 0.18)
	t.ok(is_equal_approx(TownThingsLook.mesh("town_floor").get_aabb().end.y, 0.18))


# What rides on a table or a ledge stands on its foot: nothing reaches below it, and it's no deeper than a ledge allows.
func test_riders_stand_on_their_feet(t):
	for what in TownStock.LORNAS + TownStock.FINDS + TownStock.ORDINARY:
		if not what in Tops.RIDERS:
			continue
		var box := BuildLook.mesh(what).get_aabb()
		var foot: Vector2 = Things.BUILDS[what].foot
		t.ok(box.position.y >= -0.001, "%s on its foot: %s" % [what, box])
		t.ok(box.size.z <= foot.y + 0.2, "%s no deeper than its foot allows: %.2f for %s" % [what, box.size.z, foot])
		t.ok(box.size.x <= 1.0, "%s fits a ledge: %.2f" % [what, box.size.x])
		# Its foot is as wide as it is, so two side by side on a table never stand in each other.
		t.ok(box.size.x <= foot.x + 0.02, "%s is no wider than its foot: %.2f for %s" % [what, box.size.x, foot])
		t.ok(box.size.y <= 0.8, "%s isn't too tall to ride: %.2f" % [what, box.size.y])


# Those that light up have a lit part, and those that don't, don't.
func test_what_lights_up_has_a_lit_part(t):
	for item in TownStock.LORNAS + TownStock.FINDS + TownStock.ORDINARY:
		var is_lit: bool = Things.BUILDS[item].has("lit")
		t.eq(TownThingsLook.lit_mesh(item) != null, is_lit, item)
		var node := TownThingsLook.make(item)
		t.eq(node.find_child("Lit", false, false) != null, is_lit, "%s: its node" % item)
		node.free()


# The seats people sit on are as high as they're drawn.
func test_seats_are_as_high_as_drawn(t):
	for what in ["find_bus_bench", "find_tractor_seat"]:
		t.ok(TownThingsLook.SEAT_TOPS.has(what), what)
		t.near(Rest.SITS[what][0], TownThingsLook.SEAT_TOPS.get(what, -1.0), "%s: sat on at its seat's top" % what)


# Every word on a board or a find is drawn at least as big as a board's, a little wider than tall so its upright strokes
# still show from the side.
func test_words_are_big_enough_to_read(t):
	for what in ["board_welcome", "board_drive_safe", "board_roos", "find_mile_post", "find_enamel_sign"]:
		var dot := TownThingsLook.word_dot(what)
		t.ok(dot.y >= TownThingsLook.BOARD_DOT - 0.0001, "%s: letters as tall as a board's: %s" % [what, dot])
		t.ok(dot.x >= dot.y, "%s: letters no narrower than tall: %s" % [what, dot])
	for what in ["find_mile_post", "find_enamel_sign"]:
		t.eq(Things.BUILDS[what].size, Vector2i(2, 1), "%s is wide enough for its words" % what)


# Unlit neon is still its own colour, a little dark, and near as thick as when it's lit.
func test_unlit_neon_keeps_its_colour(t):
	for color: Color in [TownThingsLook.PINK, TownThingsLook.BLUE]:
		var off: Color = TownThingsLook.OFF[color]
		t.ok(absf(off.h - color.h) < 0.03, "the same hue: %s for %s" % [off, color])
		t.ok(off.s > 0.4, "not grey: %s" % off)
		t.ok(off.v < color.v * 0.9, "darker: %s" % off)
	t.ok(TownThingsLook.TUBE >= TownThingsLook.TUBE_LIT * 0.8, "unlit tubes are near as thick as lit ones")


# A small lamp lights less than a lantern post, and less far.
func test_a_lamp_lights_less_than_a_lantern(t):
	for what in ["find_kero_lamp", "find_rail_lamp"]:
		var light := TownThingsLook.light_of(what)
		var color: Color = light.color
		t.ok(color.r <= Builds.LAMP_COLOR.r * 0.6 and color.g <= Builds.LAMP_COLOR.g * 0.6, "%s: dimmer: %s" % [what, color])
		t.ok(light.reach < Builds.LANTERN_REACH * 0.6, "%s: reaches less far: %.1f" % [what, light.reach])
	# Neon's halo shows round it, and OPEN's doesn't wash its letters out.
	var open: Color = TownThingsLook.light_of("neon_open").halo
	for what in ["neon_leaf", "neon_kookaburra", "neon_star", "neon_arrow"]:
		var halo: Color = TownThingsLook.light_of(what).halo
		t.ok(halo.get_luminance() > open.get_luminance(), "%s glows more round it than OPEN: %s" % [what, halo])


func test_icons_are_eleven_square_in_known_colours(t):
	for name in TownStock.LORNAS + TownStock.FINDS + TownStock.ORDINARY + ["taxi"]:
		var rows: PackedStringArray = (IconPictures.PICTURES.get(name, "") as String).strip_edges().split("\n")
		t.eq(rows.size(), IconPictures.SIZE, name)
		for row in rows:
			t.eq(row.length(), IconPictures.SIZE, "%s: %s" % [name, row])
			for letter in row:
				t.ok(letter == "." or IconPictures.COLORS.has(letter), "%s: colour %s" % [name, letter])
		t.ok(Icons.texture(name) != null, name)


# Builds of town things, drawn as Builds draws them, with the world they're in.
func drawn(builds: Dictionary, world: Dictionary) -> Builds:
	var out := Builds.new()
	out.shown = func() -> Dictionary: return world
	out.show_all(builds)
	return out


func town_build(what: String, cell: Vector2i) -> Dictionary:
	return {"what": what, "cell": cell, "turn": 0, "left": 0, "by": ""}


func is_glowing(builds: Builds, id: int) -> bool:
	var part: Node = builds._drawn[id].node.find_child("Lit", false, false)
	return part != null and part.visible


# The OPEN sign shines while we're open, day or night, and not while we're closed. The other neon and the lamps shine at
# night only, when Rest counts them as lit.
func test_neon_and_lamps_light_when_they_count(t):
	var builds := {1: town_build("neon_open", Vector2i(10, 10)), 2: town_build("neon_star", Vector2i(12, 10)),
		3: town_build("find_kero_lamp", Vector2i(14, 10)), 4: town_build("find_bowser", Vector2i(16, 10))}
	var world := {"builds": builds, "floors": {}, "walls": {}, "is_closed": false}
	var drawing := drawn(builds, world)
	for hour in [12.0, 18.5, 21.0, 3.0]:
		for is_closed in [false, true]:
			world.is_closed = is_closed
			drawing.step(0.0, hour, 1.0 if Rest.is_night(hour) else 0.0, Vector2.ZERO)
			for id in [1, 2, 3]:
				var what: String = builds[id].what
				t.eq(is_glowing(drawing, id), TownStock.is_lit(world, what, hour), "%s at %.1f, closed %s" % [what, hour, is_closed])
			t.ok(not is_glowing(drawing, 4), "the bowser never lights")
			var lamps := drawing.lights().filter(func(light): return light.at.x > 14.0 and light.at.x < 15.0)
			t.eq(not lamps.is_empty(), Rest.is_night(hour), "the lamp lights the ground at %.1f" % hour)
	drawing.free()


# Half built, nothing shines.
func test_nothing_shines_unfinished(t):
	var star := town_build("neon_star", Vector2i(10, 10))
	star.left = 1
	var world := {"builds": {1: star}, "floors": {}, "walls": {}}
	var drawing := drawn(world.builds, world)
	drawing.step(0.0, 22.0, 1.0, Vector2.ZERO)
	t.ok(not is_glowing(drawing, 1), "")
	t.eq(drawing.lights(), [], "")
	drawing.free()
