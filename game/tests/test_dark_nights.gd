extends RefCounted


func test_dusk_is_not_dark(t):
	t.eq(DayLight.at(18.4).dark, 0.0, "still dusk at 18.4")
	t.eq(DayLight.at(18.9).dark, 0.0, "still dusk at 18.9")


func test_late_night_is_dark(t):
	t.eq(DayLight.at(21.0).dark, 1.0, "dark at 21")
	t.eq(DayLight.at(23.5).dark, 1.0, "dark at 23.5")
	t.eq(DayLight.at(2.0).dark, 1.0, "dark at 2, after the clock passes 24")


func test_day_is_not_dark(t):
	t.eq(DayLight.at(7.0).dark, 0.0, "light at 7")
	t.eq(DayLight.at(12.0).dark, 0.0, "light at noon")


func test_it_gets_dark_gradually(t):
	var dark: float = DayLight.at(19.3).dark
	t.ok(dark > 0.0 and dark < 1.0, "part dark at 19.3: %f" % dark)


func test_night_brightness_keeps_it_night(t):
	var low := SkyLight.night_left(0.0)
	var mid := SkyLight.night_left(0.5)
	var high := SkyLight.night_left(1.0)
	t.ok(low > 0.0, "the darkest night still has some light")
	t.ok(high < 1.0, "the lightest night is still a night")
	t.ok(low < mid and mid < high, "brighter setting, more light left")


func test_storms_light_lamps_but_dont_darken(t):
	var sky := SkyLight.new()
	sky.storm = 1.0
	sky.show_hour(12.0)
	sky.step(0.0)
	t.ok(sky.lamps() >= SkyLight.STORM_LAMPS, "lamps come on in a storm")
	t.eq(sky.dark(), 0.0, "but it isn't dark")
	sky.free()


func test_what_night_takes_is_given_back(t):
	var sky := SkyLight.new()
	sky.show_hour(23.5)
	sky.step(0.0)
	var taken := sky.taken()
	t.ok(taken.r + taken.g + taken.b > 0.0, "the night takes some light: %s" % taken)
	sky.clear()
	sky.show_hour(12.0)
	sky.step(0.0)
	t.eq(sky.taken(), Color.BLACK, "the day takes none")
	sky.free()


func test_rain_doesnt_darken_the_night_further(t):
	var night := DayLight.at(23.5)
	var wet := SkyLight.ambient_for(SkyLight.dim(night, 1.0))
	var dry := SkyLight.ambient_for(SkyLight.dim(night, 0.0))
	t.ok(absf(wet - dry) < 0.01, "rainy night %f, clear night %f" % [wet, dry])
	var day := DayLight.at(12.0)
	t.ok(SkyLight.ambient_for(SkyLight.dim(day, 1.0)) < SkyLight.ambient_for(SkyLight.dim(day, 0.0)), "by day rain still dims")


func test_night_brightness_is_kept(t):
	var path := "user://test_night.json"
	var saved := NightBrightness.new()
	saved.settings_path = path
	saved.set_volume(0.8)
	saved.save_settings()
	var loaded := NightBrightness.new()
	loaded.settings_path = path
	loaded.load_settings()
	t.eq(loaded.volume, 0.8, "the brightness comes back")
	t.eq(NightBrightness.new().settings_path, "user://night.json", "it has a file of its own")
	DirAccess.remove_absolute(path)
	saved.free()
	loaded.free()


func test_a_broken_night_file_means_the_default(t):
	var path := "user://test_night_broken.json"
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("nonsense")
	file.close()
	var loaded := NightBrightness.new()
	loaded.settings_path = path
	loaded.volume = 0.9
	loaded.load_settings()
	t.eq(loaded.volume, 0.5, "the default")
	DirAccess.remove_absolute(path)
	loaded.free()


func _light_at(x: float) -> Dictionary:
	return {"at": Vector3(x, 0, 0), "reach": 4.0, "color": Color(1, 1, 1)}


func _lights_along(count: int) -> Array:
	var lights := []
	for i in count:
		lights.append(_light_at(i + 1.0))
	return lights


func test_the_nearest_come_first(t):
	var lights := [_light_at(5), _light_at(1), _light_at(3), _light_at(9), _light_at(7)]
	var kept := LampList.nearest(lights, Vector3.ZERO, 3)
	t.eq(kept.size(), 3, "three kept")
	t.eq(kept[0]["at"].x, 1.0, "nearest first")
	t.eq(kept[1]["at"].x, 3.0, "then the next")
	t.eq(kept[2]["at"].x, 5.0, "then the third")


func test_never_more_than_the_most(t):
	t.eq(LampList.nearest(_lights_along(60), Vector3.ZERO).size(), 48, "48 of 60")


func test_past_the_most_they_fade_not_pop(t):
	var kept := LampList.nearest(_lights_along(60), Vector3.ZERO, 48)
	t.eq(kept[0]["share"], 1.0, "the nearest is at full")
	t.ok(kept[47]["share"] < 0.6, "the last one is already fading: %f" % kept[47]["share"])
	for i in range(1, kept.size()):
		t.ok(kept[i]["share"] <= kept[i - 1]["share"], "shares never rise going outward at %d" % i)


func test_with_room_for_all_none_fade(t):
	for light in LampList.nearest(_lights_along(3), Vector3.ZERO, 48):
		t.eq(light["share"], 1.0, "full share")


func test_packed_where_the_shader_reads(t):
	var light := {"at": Vector3(2, 1, 3), "reach": 5.0, "color": Color(1, 0.5, 0.25), "share": 1.0}
	var image := LampList.pack([light])
	t.eq(image.get_size(), Vector2i(48, 2), "48 wide and 2 high")
	t.eq(image.get_pixel(0, 0), Color(2, 1, 3, 5), "where and how far")
	t.eq(image.get_pixel(0, 1), Color(1, 0.5, 0.25, 0), "the colour")
	t.eq(image.get_pixel(1, 0), Color(0, 0, 0, 0), "unused columns are empty")


# A lantern, a string of lights and a campfire, all finished, on their own tiles.
func _lit_builds() -> Builds:
	var builds := Builds.new()
	builds.show_all({
		1: {"what": "lantern", "cell": Vector2i(20, 4), "turn": 0, "left": 0},
		2: {"what": "string_lights", "cell": Vector2i(24, 4), "turn": 1, "left": 0},
		3: {"what": "campfire", "cell": Vector2i(28, 4), "turn": 0, "left": 0},
	})
	await _in_tree(builds)
	return builds


# A fire's flames can only be lit once it's in the tree.
func _in_tree(builds: Builds) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child.call_deferred(builds)
	await tree.process_frame


func test_lit_lights_are_listed(t):
	var builds: Builds = await _lit_builds()
	builds.step(0.1, 23.0, 1.0, Vector2.ZERO)
	t.eq(builds.lights().size(), 5, "one lantern, three along the string, one fire")
	builds.free()


func test_unlit_lights_are_not(t):
	var builds: Builds = await _lit_builds()
	builds.step(0.1, 12.0, 0.0, Vector2.ZERO)
	t.eq(builds.lights().size(), 0, "nothing lit at noon")
	builds.free()


func test_no_engine_lights_on_lanterns(t):
	var builds: Builds = await _lit_builds()
	builds.step(0.1, 23.0, 1.0, Vector2.ZERO)
	var found := []
	var todo: Array = [builds]
	while not todo.is_empty():
		var one: Node = todo.pop_back()
		if one is OmniLight3D:
			found.append(one)
		todo.append_array(one.get_children())
	t.eq(found.size(), 0, "no engine lights")
	builds.free()


func test_a_lantern_reaches_twice_as_far(t):
	var builds := Builds.new()
	builds.show_all({1: {"what": "lantern", "cell": Vector2i(20, 4), "turn": 0, "left": 0}})
	builds.step(0.1, 23.0, 1.0, Vector2.ZERO)
	var lights := builds.lights()
	t.eq(lights.size(), 1, "one lantern")
	t.eq(lights[0]["reach"], 5.5, "reach")
	t.ok(lights[0]["at"].y > 1.0, "up at the lamp, not on the ground")
	builds.free()


func test_string_lights_lie_along_the_string(t):
	var builds := Builds.new()
	builds.show_all({2: {"what": "string_lights", "cell": Vector2i(24, 4), "turn": 0, "left": 0}})
	builds.step(0.1, 23.0, 1.0, Vector2.ZERO)
	var lights := builds.lights()
	t.eq(lights.size(), 3, "three")
	var ends: Array = [builds._drawn[2].node.transform * Vector3(-1.38, 1.7, 0.0), builds._drawn[2].node.transform * Vector3(1.38, 1.7, 0.0)]
	var middle: Vector3 = (ends[0] + ends[1]) / 2.0
	t.ok(lights[1]["at"].distance_to(middle) < 0.1, "one in the middle")
	t.ok(lights[0]["at"].distance_to(ends[0]) < lights[2]["at"].distance_to(ends[0]), "ordered from one end")
	t.ok(absf(lights[0]["at"].distance_to(middle) - 0.69) < 0.1, "a quarter point")
	for light in lights:
		t.eq(light["reach"], 2.6, "reach")
	builds.free()


func test_the_fire_flickers_in_steps(t):
	var builds := Builds.new()
	builds.show_all({3: {"what": "campfire", "cell": Vector2i(28, 4), "turn": 0, "left": 0}})
	await _in_tree(builds)
	var seen := {}
	for i in 100:
		builds.step(0.05, 23.0, 1.0, Vector2.ZERO)
		var reach: float = builds.lights()[0]["reach"]
		t.ok(reach >= 6.0 * 0.92 - 0.001 and reach <= 6.0 * 1.08 + 0.001, "within 8%%: %f" % reach)
		seen[reach] = true
	t.ok(seen.size() > 1, "it does change")
	t.ok(seen.size() < 40, "but is held between changes: %d" % seen.size())
	builds.free()


func test_work_stations_stand_out_at_night(t):
	for what in ["counter", "prep_table", "workbench", "fridge"]:
		var material: ShaderMaterial = BuildLook.mesh(what).surface_get_material(0)
		t.eq(material.get_shader_parameter("lifts_at_night"), 1.0, "%s lifts at night" % what)
	t.eq(Blocks.matte().get_shader_parameter("lifts_at_night"), 0.0, "matte does not")
	t.eq(Blocks.work().get_shader_parameter("lift"), Blocks.matte().get_shader_parameter("lift"), "work keeps matte's day lift")
	t.eq(Blocks.work().get_shader_parameter("lifts_at_night"), 1.0, "work lifts at night")
	t.eq(Blocks.person().get_shader_parameter("lifts_at_night"), 1.0, "people do")


func test_roofed_cells(t):
	var roofs := {}
	for x in range(25, 29):
		for y in range(1, 4):
			roofs[Vector2i(x, y)] = {"what": "tin", "of": 1, "turn": 0, "by": 1}
	var out := Houses.roofed({"roofs": roofs})
	t.eq(out.size(), 12, "twelve cells")
	for cell in roofs:
		t.ok(out.has(cell), "roofed %s" % cell)
	t.ok(not out.has(Vector2i(24, 1)), "not beside it")


func test_no_roofs_old_save(t):
	t.eq(Houses.roofed({}), {}, "none")
