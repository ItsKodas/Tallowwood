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
	t.eq(DayLight.at(18.6).dark, 0.0, "still light at dusk, 18.6")
	var dark: float = DayLight.at(19.3).dark
	t.ok(dark > 0.0 and dark < 1.0, "part dark at 19.3: %f" % dark)
	t.near(DayLight.at(19.6).dark, 0.5, "half dark at 19.6")
	var later: float = DayLight.at(20.0).dark
	t.ok(later > 0.5 and later < 1.0, "darker still at 8 pm: %f" % later)
	t.eq(DayLight.at(21.0).dark, 1.0, "fully dark by 9 pm")


# The 9 pm key only moves dark. Everything else is on the line from 19.6 to 22.0, as it was before the key.
func test_nine_pm_is_on_the_line(t):
	var before: Dictionary = DayLight.KEYS.filter(func(key): return key.hour == 19.6)[0]
	var after: Dictionary = DayLight.KEYS.filter(func(key): return key.hour == 22.0)[0]
	var nine := DayLight.at(21.0)
	var share := (21.0 - 19.6) / (22.0 - 19.6)
	for name in nine:
		if name in ["hour", "dark"]:
			continue
		var want = lerp(before[name], after[name], share)
		if want is Color:
			for part in 3:
				t.ok(absf(nine[name][part] - want[part]) < 0.001, "%s at 9 pm: %s, the line gives %s" % [name, nine[name], want])
		else:
			t.ok(absf(nine[name] - want) < 0.001, "%s at 9 pm: %s, the line gives %s" % [name, nine[name], want])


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


# What the night takes, added to what's left, is the sky's light as it was before nights got dark: what a room had then.
# Worked out here from the constants and the engine's own lights, not with SkyLight's sums.
func test_what_night_takes_adds_up_to_the_old_light(t):
	for hour in [20.0, 23.5]:
		var sky := SkyLight.new()
		sky.show_hour(hour)
		sky.step(0.0)
		var by := DayLight.at(hour)
		# Before, the sky's light was all there at night, with the moon up and the lamps on.
		var sky_was: float = by.ambient_energy * SkyLight.SKY_BY_NIGHT
		var fill_was: float = by.ambient_energy * SkyLight.FILL_SHARE
		var sky_color: Color = sky._environment.ambient_light_color.srgb_to_linear()
		var fill_color: Color = sky._fill.light_color.srgb_to_linear()
		var was: Color = sky_color * sky_was + fill_color * fill_was
		var now: Color = sky_color * sky._environment.ambient_light_energy + fill_color * sky._fill.light_energy
		var taken := sky.taken()
		t.ok(now.r < was.r, "the night takes some at %s" % hour)
		for part in 3:
			t.ok(absf(now[part] + taken[part] - was[part]) < 0.001, "at %s, left %s and taken %s make the old %s" % [hour, now, taken, was])
		sky.free()


# A step of no time, as the Night row takes while the game waits, leaves the clock and the weather where they are.
func test_a_step_of_no_time_keeps_the_hour(t):
	var sky := SkyLight.new()
	sky.wet = 0.4
	sky.show_hour(23.5)
	sky.step(0.0)
	sky.show_hour(2.0)
	sky.step(0.0)
	t.eq(sky._shown, 23.5, "the clock shown hasn't moved")
	t.eq(sky.wet, 0.4, "nor the rain")
	sky.night_brightness = 1.0
	var dim_energy: float = sky._environment.ambient_light_energy
	sky.step(0.0)
	t.ok(sky._environment.ambient_light_energy > dim_energy, "but a brighter night shows")
	t.eq(sky._shown, 23.5, "still the same hour")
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


func test_rain_doesnt_dim_the_moon(t):
	var night := DayLight.at(23.5)
	t.near(SkyLight.dim(night, 1.0).sun_energy, SkyLight.dim(night, 0.0).sun_energy, "the moon on a rainy night and a clear one")
	var day := DayLight.at(12.0)
	t.ok(SkyLight.dim(day, 1.0).sun_energy < SkyLight.dim(day, 0.0).sun_energy, "by day rain still dims the sun")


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
	var fresh := NightBrightness.new()
	t.eq(fresh.settings_path, "user://night.json", "it has a file of its own")
	DirAccess.remove_absolute(path)
	saved.free()
	loaded.free()
	fresh.free()


func test_the_night_slider_tip_is_pixel_text(t):
	var slider := ChunkySlider.new()
	var tip: Object = slider._make_custom_tooltip("How bright nights are")
	t.ok(tip is PixelLabel, "pixel letters: %s" % tip)
	tip.free()
	slider.free()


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


# A camera looking along -z, with a screen 10 units wide and 6 high.
func test_only_lights_that_can_show_are_listed(t):
	var near := {"at": Vector3(3, 1, 0), "reach": 4.0, "color": Color(1, 1, 1)}
	var pool_reaches_in := {"at": Vector3(8, 1, 0), "reach": 4.0, "color": Color(1, 1, 1)}
	var far := {"at": Vector3(40, 1, 0), "reach": 4.0, "color": Color(1, 1, 1)}
	var far_up := {"at": Vector3(0, 8, 0), "reach": 4.0, "color": Color(1, 1, 1)}
	var seen := LampList.in_view([near, pool_reaches_in, far, far_up], Vector3.ZERO, Basis.IDENTITY, Vector2(5, 3))
	t.eq(seen.size(), 2, "two can show")
	t.ok(near in seen, "the near one")
	t.ok(pool_reaches_in in seen, "one off the side whose pool reaches onto the screen")
	t.ok(not far in seen, "not the far one")
	t.ok(not far_up in seen, "nor one past the top, by more than its reach")
	# Along the way the camera looks, a light is no further across the screen, however far it is.
	var behind := {"at": Vector3(0, 0, -50), "reach": 4.0, "color": Color(1, 1, 1)}
	t.eq(LampList.in_view([behind], Vector3.ZERO, Basis.IDENTITY, Vector2(5, 3)).size(), 1, "straight along the camera's line")


# More than MOST lights can show: a long line of them straight ahead of a camera looking along -z, so all are on screen,
# and a few beside it, nearer but just off the side. Walking sideways brings those on screen one by one. No listed light's
# share may jump as they come in.
func test_lights_coming_on_screen_dont_make_others_pop(t):
	var lights := []
	for i in 60:
		lights.append({"at": Vector3(0, 0, -10.0 - i), "reach": 1.0, "color": Color(1, 1, 1)})
	for k in 5:
		lights.append({"at": Vector3(7.5 + k, 0, 0), "reach": 1.0, "color": Color(1, 1, 1)})
	var half_seen := Vector2(5, 3)
	var was := {}
	var biggest := 0.0
	for step in 61:
		var middle := Vector3(step * 0.05, 0, 0)
		var shares := {}
		for light in LampList.shown(lights, middle, Basis.IDENTITY, half_seen):
			shares[light["at"]] = light["share"]
		for at in shares:
			if was.has(at):
				biggest = maxf(biggest, absf(shares[at] - was[at]))
		was = shares
	t.ok(LampList.in_view(lights, Vector3(3, 0, 0), Basis.IDENTITY, half_seen).size() > LampList.MOST, "more than the most can show")
	t.ok(biggest < 0.1, "the biggest change in a share for a small step sideways: %f" % biggest)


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


func test_a_light_being_moved_is_not_listed(t):
	var builds: Builds = await _lit_builds()
	builds.lifted = 1
	builds.step(0.1, 23.0, 1.0, Vector2.ZERO)
	t.eq(builds.lights().size(), 4, "the string and the fire, not the lantern in my hands")
	t.ok(builds.lights().all(func(light): return light["reach"] != Builds.LANTERN_REACH), "no lantern")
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
	var ends: Array = [builds._drawn[2].node.transform * Vector3(-1.38, Builds.STRING_HIGH, 0.0), builds._drawn[2].node.transform * Vector3(1.38, Builds.STRING_HIGH, 0.0)]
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


# In the whole scene at night: a far lantern isn't handed to the shaders, and the Night row shows straight away, even while
# the Esc menu has the game waiting.
func test_in_the_scene(t):
	var tree: SceneTree = Engine.get_main_loop()
	var land := Homestead.start(7)
	land.arrive("Sam", Looks.clean({"name": "Sam"}))
	land.state.hour = 23.0
	land.take_changes()
	var was := [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = "Sam"
	Session.world = land
	var main: Main = load("res://view/main.tscn").instantiate()
	main.reads_command_line = false
	main.uses_router = false
	main.moves_mouse = false
	main.settings_path = "user://test_view.cfg"
	await tree.process_frame
	tree.root.add_child(main)
	main.around.arrives = false
	main._on_joined(Plot.START, 0.0)
	var here := Vector2i(Plot.START)
	main._builds.show_all({
		1: {"what": "lantern", "cell": here + Vector2i(2, 0), "turn": 0, "left": 0},
		2: {"what": "lantern", "cell": here + Vector2i(80, 0), "turn": 0, "left": 0},
	})
	for frame in 3:
		await tree.process_frame
	t.eq(main._builds.lights().size(), 2, "both lanterns are lit")
	var shown := main.lights_shown()
	t.eq(shown.size(), 1, "only the near one is handed over: %s" % [shown])
	if shown.size() == 1:
		t.ok(Vector2(shown[0]["at"].x, shown[0]["at"].z).distance_to(Plot.START) < 4.0, "the near one")
	# Moving the slider while nothing steps the sky.
	var hour: float = main._sky._shown
	main.set_night_brightness(0.0)
	var darkest: float = main._sky._environment.ambient_light_energy
	main.set_night_brightness(1.0)
	t.ok(main._sky._environment.ambient_light_energy > darkest, "brighter at once: %f after %f" % [main._sky._environment.ambient_light_energy, darkest])
	t.eq(main._sky._shown, hour, "and the clock shown hasn't moved")
	main.free()
	DirAccess.remove_absolute("user://test_view.cfg")
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]
