extends RefCounted

# How the town things look: Lorna's neon and boards, Bert's finds, and Ray's, Col's and Dot's own things, as builds at the
# stop and as icons, and the neon and lamps lit only when they count as lit. Also the phone stock on the shops' displays.

# Bert's eight finds that came after step 1's twelve.
const NEW_FINDS := ["find_phone_box", "find_truck_grille", "find_wagon_wheel", "find_delivery_bike", "find_oil_rack", "find_water_bag",
	"find_thermos", "find_school_bell"]


func town_items() -> Array:
	return TownStock.ALL


func test_every_town_item_has_a_look_and_icon(t):
	for item in town_items():
		var node := TownThingsLook.make(item)
		t.ok(node != null and node.get_child_count() > 0, item)
		node.free()
		t.ok(IconPictures.PICTURES.has(item), item)
	t.ok(IconPictures.PICTURES.has("taxi"))


# Each stands on the ground inside its cells whichever way it's turned, and is big enough to make out.
func test_each_stands_in_its_cells(t):
	for what in town_items() + ["town_table", "town_shelf", "town_floor"]:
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
	for what in town_items():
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


# Those that light up have a lit part, and those that don't, don't. Bunting counts as lit by day, but it never shines.
func test_what_lights_up_has_a_lit_part(t):
	for item in town_items():
		var is_lit: bool = Things.BUILDS[item].get("lit", "") in [TownStock.LIT_OPEN, TownStock.LIT_NIGHT]
		t.eq(TownThingsLook.lit_mesh(item) != null, is_lit, item)
		var node := TownThingsLook.make(item)
		t.eq(node.find_child("Lit", false, false) != null, is_lit, "%s: its node" % item)
		node.free()


# The seats people sit on are as high as they're drawn.
func test_seats_are_as_high_as_drawn(t):
	t.eq(TownThingsLook.SEAT_TOPS.camp_chair, 0.32)
	for what in ["find_bus_bench", "find_tractor_seat", "camp_chair"]:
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
	for name in town_items() + ["taxi"]:
		var rows: PackedStringArray = (IconPictures.PICTURES.get(name, "") as String).strip_edges().split("\n")
		t.eq(rows.size(), IconPictures.SIZE, name)
		for row in rows:
			t.eq(row.length(), IconPictures.SIZE, "%s: %s" % [name, row])
			for letter in row:
				t.ok(letter == "." or IconPictures.COLORS.has(letter), "%s: colour %s" % [name, letter])
		t.ok(Icons.texture(name) != null, name)


# Ray's, Col's and Dot's phone stock stands on their displays as itself.
func test_phone_stock_has_a_look_on_display(t):
	for shop in TownStock.BUSINESSES:
		for item in Pages.BUSINESSES[TownStock.BUSINESSES[shop]].sells:
			var node := TownThingsLook.make(item)
			t.ok(node.get_child_count() > 0 and TownThingsLook.mesh(item).get_aabb().size.y > 0.0, item)
			t.ok(node.find_child("Lit", false, false) == null, "%s never shines" % item)
			node.free()
	# The packs stand upright, as big as they are.
	for pack in [["day_pack", Vector3(0.34, 0.42, 0.2)], ["hiking_pack", Vector3(0.4, 0.62, 0.26)]]:
		var box := TownThingsLook.mesh(pack[0]).get_aabb()
		t.ok(box.position.y >= -0.001, "%s stands on its foot: %s" % [pack[0], box])
		t.ok(absf(box.size.y - pack[1].y) < 0.06, "%s is as tall as it is: %s" % [pack[0], box.size])
		t.ok(absf(box.size.x - pack[1].x) < 0.08, "%s is as wide as it is: %s" % [pack[0], box.size])
	# Dot's seeds are the piles a shelf shows, no wider than a display.
	for item in Pages.BUSINESSES.seeds.sells:
		var box := TownThingsLook.mesh(item).get_aabb()
		t.ok(box.size.x <= 1.6 + 0.001 and box.size.z <= 0.7 + 0.001, "%s fits a display: %s" % [item, box.size])


# Ray's, Col's and Dot's own things are as tall as they're meant to be.
func test_their_own_things_are_their_height(t):
	for what in [["valve_radio", 0.56], ["camp_chair", 0.8], ["bunting", 1.5], ["canvas_awning", 1.9], ["pot_fern", 0.45], ["pot_frangipani", 1.3]]:
		var high := TownThingsLook.mesh(what[0]).get_aabb().end.y
		t.ok(absf(high - what[1]) < 0.06, "%s: %.2f high" % [what[0], high])


func test_bunting_never_shines(t):
	t.eq([TownThingsLook.lit_mesh("bunting"), TownThingsLook.light_of("bunting")], [null, {}])
	var builds := {1: town_build("bunting", Vector2i(10, 10))}
	var drawing := drawn(builds, {"builds": builds, "floors": {}, "walls": {}})
	for hour in [12.0, 22.0]:
		drawing.step(0.0, hour, 1.0 if Rest.is_night(hour) else 0.0, Vector2.ZERO)
		t.ok(not is_glowing(drawing, 1), "at %.1f" % hour)
		t.eq(drawing.lights(), [], "no light at %.1f" % hour)
	drawing.free()


# The valve radio is no bigger than VALVE_SIZE, and its dial lights at its own dial, not the wireless's.
func test_the_valve_radio_shows_its_dial(t):
	var box := TownThingsLook.mesh("valve_radio").get_aabb()
	var most := TownThingsLook.VALVE_SIZE
	t.ok(box.size.x <= most.x + 0.001 and box.size.y <= most.y + 0.001 and box.size.z <= most.z + 0.001, "no bigger than VALVE_SIZE: %s" % box.size)
	t.ok(box.size.y >= most.y - 0.01, "as tall as VALVE_SIZE: %s" % box.size)
	t.ok(BuildLook.dial_light() != BuildLook.dial_light(TownThingsLook.VALVE_DIAL), "two dial lights")
	t.ok(BuildLook.dial_light(TownThingsLook.VALVE_DIAL) == BuildLook.dial_light(TownThingsLook.VALVE_DIAL), "kept")
	var light := BuildLook.dial_light(TownThingsLook.VALVE_DIAL).get_aabb()
	t.ok(light.get_center().distance_to(TownThingsLook.VALVE_DIAL + Vector3(0.0, 0.0, -0.002)) < 0.002, "on the valve's dial: %s" % light)
	t.ok(light.position.z < box.position.z + 0.01, "in front of the case: %s" % light)
	var all := {7: town_build("valve_radio", Vector2i(4, 4)).merged(RadioDial.fields({}))}
	var drawing := drawn(all, {"builds": all, "floors": {}, "walls": {}})
	var one: Dictionary = drawing._drawn[7]
	t.ok(one.has("dial"), "a valve radio has a dial light")
	t.ok(one.has("dial") and one.dial.mesh == BuildLook.dial_light(TownThingsLook.VALVE_DIAL), "at the valve's dial")
	t.ok(one.has("dial") and not one.dial.visible, "dark while it's off")
	all[7] = all[7].merged({"is_on": true, "station": "jazz", "volume": 3, "tuned_by": "Sam"}, true)
	drawing.change(7)
	t.ok(one.has("dial") and one.dial.visible, "lit once it's tuned in")
	# Someone just behind its dial, as the camera sees it: the light goes out with the case.
	var spot: Vector3 = one.node.transform * TownThingsLook.VALVE_DIAL
	var behind := spot - Iso.camera_basis().z * 1.0
	var was: Array = Blocks.thin
	Blocks.thin = [Vector4(behind.x, behind.y, behind.z, 1.0)]
	drawing.light_dials()
	t.ok(not one.dial.visible, "out while the case is thin")
	Blocks.thin = was
	drawing.free()


# Bert's new finds stand inside their feet, so what they're drawn as is what bumps into things, whichever way they're set down.
func test_the_new_finds_stand_on_their_feet(t):
	for what in NEW_FINDS:
		t.ok(what in TownStock.FINDS, what)
		var box := TownThingsLook.mesh(what).get_aabb()
		var foot: Vector2 = Things.BUILDS[what].foot
		var room := Rect2(-foot / 2.0, foot).grow(0.001)
		t.ok(room.encloses(Rect2(box.position.x, box.position.z, box.size.x, box.size.z)), "%s inside its foot %s: %s" % [what, foot, box])
		t.ok(box.position.y >= -0.001, "%s on the ground: %s" % [what, box])
	# As big as they are.
	for what in [["find_phone_box", 2.0], ["find_thermos", 0.32], ["find_school_bell", 0.28]]:
		var high := TownThingsLook.mesh(what[0]).get_aabb().end.y
		t.ok(absf(high - what[1]) < 0.05, "%s: %.2f high" % [what[0], high])
	t.ok(absf(TownThingsLook.mesh("find_truck_grille").get_aabb().size.x - 1.7) < 0.12, "the grille's 1.7 wide")
	t.ok(absf(TownThingsLook.mesh("find_oil_rack").get_aabb().size.x - 0.45) < 0.03, "the oil rack's 0.45 wide")
	# Words nowhere on them.
	for what in NEW_FINDS:
		t.eq(TownThingsLook.word_dot(what), Vector2.ZERO, what)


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
