extends RefCounted

# The trailer's song cut, shot list, stage, words and runner (tools/trailer).

const Cut := preload("res://tools/trailer/cut.gd")
const Shots := preload("res://tools/trailer/shots.gd")
const Stage := preload("res://tools/trailer/stage.gd")
const Words := preload("res://tools/trailer/words.gd")
const Runner := preload("res://tools/trailer/trailer.gd")

# The land the stage tests host on.
const LAND := 7
# The owner's own settings, which a trailer run must never write.
const OWNERS := ["user://view.cfg", "user://music.json", "user://sounds.json", "user://radio.json", "user://night.json", "user://ui_size.cfg"]

const LINES := ["Run a truck stop with your mates", "It starts with a patch of bush", "Clear it together", "Build it a wall at a time", "Sell whatever you like", "Go into town",
		"Dig your own mine", "Make your own tools", "Then the sun goes down", "And everyone turns up hungry", "Better with friends"]


# The first shot after the join, where the song goes round again.
func _first_after_join() -> int:
	return _named("bakery")


func _named(scene: String) -> int:
	return Shots.SHOTS.find_custom(func(shot): return shot.scene == scene)


func _start_of(index: int) -> float:
	var at := 0.0
	for i in index:
		at += Cut.seconds(Shots.SHOTS[i].bars)
	return at


func test_trailer_fits_steam(t):
	var length: float = Shots.length()
	t.ok(length >= 60.0 and length <= 90.0, "%s seconds" % length)


func test_join_is_on_the_cut(t):
	t.ok(absf(_start_of(_first_after_join()) - Cut.join()) < 0.001, "the bakery starts at %s, the song's first piece ends at %s" % [_start_of(_first_after_join()), Cut.join()])


func test_joins_are_on_bar_lines(t):
	for song_time in [Cut.FIRST_FROM + Cut.lands(), Cut.FIRST_END, Cut.SECOND_FROM]:
		var off: float = fposmod(song_time - Cut.FIRST_BEAT, Cut.bar())
		t.ok(minf(off, Cut.bar() - off) < 0.001, "%s is %s off a bar line" % [song_time, off])


# The song's loud, quiet and loudest parts are on the shots they're for.
func test_shots_are_where_the_song_changes(t):
	var lands := Cut.lands()
	t.ok(absf(_start_of(_named("kitchen")) - lands) < 0.001, "the full band comes in on the kitchen")
	t.ok(absf(_start_of(_named("bush")) - lands - 4.0 * Cut.BAR) < 0.001, "the song stops dead on the bush")
	t.ok(absf(_start_of(_named("sundown")) - lands - 19.0 * Cut.BAR) < 0.001, "it takes its breath on the sundown")
	t.ok(absf(_start_of(_named("rush_in")) - lands - 20.0 * Cut.BAR) < 0.001, "and it's loudest for the rush")


func test_volumes(t):
	var length: float = Shots.length()
	t.eq(Cut.volumes(0.0, length), [1.0, 0.0] as Array[float], "the first piece at full from the start")
	t.eq(Cut.volumes(Cut.join() - Cut.CROSSFADE, length), [1.0, 0.0] as Array[float], "and up to the join")
	t.ok(Cut.volumes(Cut.join(), length)[1] > 0.999, "the second at full on the bar line")
	t.eq(Cut.volumes(length, length), [0.0, 0.0] as Array[float], "faded out by the end")
	t.eq(Cut.distance_volume(Cut.lands()), 1.0, "the band's all there where it lands")
	t.eq(Cut.nearness(Cut.lands()), 1.0, "with nothing muffled")
	t.ok(absf(Cut.join() + Cut.ahead()[1] - Cut.SECOND_FROM) < 0.001, "the second piece is at its start at the join")
	t.ok(absf(Cut.join() + Cut.ahead()[0] - Cut.FIRST_END) < 0.001, "the first is at its end there")
	var at := 0.0
	while at <= length - Cut.FADE_OUT:
		var loud: Array = Cut.volumes(at, length)
		t.ok(absf(loud[0] + loud[1] - 1.0) < 0.001, "as loud all the way through, at %s: %s" % [at, loud])
		at += 0.05


func test_text_lines(t):
	var said := []
	for i in Shots.SHOTS.size():
		var text := Shots.text_of(i)
		if text.text != "" and not text.carries_on:
			said.append(text.text)
	t.eq(said, LINES)


# One line over three shots is up the whole time, and doesn't start again at each cut.
func test_a_line_carries_over_cuts(t):
	var bakery := _named("bakery")
	t.ok(not Shots.text_of(bakery).carries_on, "the bakery starts it")
	t.ok(absf(Shots.text_of(bakery).seconds - Cut.seconds(4.0)) < 0.001, "for all three shots: %s" % Shots.text_of(bakery).seconds)
	t.ok(Shots.text_of(bakery + 1).carries_on and Shots.text_of(bakery + 2).carries_on, "the next two carry it on")


func test_cameras(t):
	for shot in Shots.SHOTS:
		var camera: Dictionary = shot.camera
		t.ok(camera.turn >= 0 and camera.turn <= 7, "%s turn" % shot.scene)
		t.ok(camera.zoom >= 0 and camera.zoom < PixelScreen.ZOOMS.size(), "%s zoom" % shot.scene)
		t.ok(camera.drift is Vector2, "%s drift" % shot.scene)


func test_shot_at(t):
	t.eq(Shots.shot_at(0.0).index, 0)
	t.eq(Shots.shot_at(Cut.join() + 0.01).index, _first_after_join())
	var last: Dictionary = Shots.shot_at(Shots.length())
	t.eq(last.index, Shots.SHOTS.size() - 1, "the fade out stays on the last shot")
	var second: Dictionary = Shots.shot_at(Cut.seconds(Shots.SHOTS[0].bars) + 0.5)
	t.eq(second.index, 1)
	t.ok(absf(second.into - 0.5) < 0.001, "into the shot")


func _tree() -> SceneTree:
	return Engine.get_main_loop()


func _frames(many: int) -> void:
	for i in many:
		await _tree().process_frame


# When each of the owner's files was last written, or -1 if it isn't there.
func _owners_times() -> Dictionary:
	var out := {}
	for path in OWNERS:
		out[path] = FileAccess.get_modified_time(path) if FileAccess.file_exists(path) else -1
	return out


# A stage open on the land, or on one of the game's part-grown stops. Main only gets ready in a tree that's running, which it isn't
# until the first frame.
func _stage(stop := "") -> RefCounted:
	await _frames(1)
	var stage = Stage.new()
	stage.open(_tree().root, LAND, stop)
	return stage


# Closes it and takes away what the trailer keeps, as the runner would leave it, so the tests leave nothing behind.
func _close(stage) -> void:
	stage.close()
	for file in [Stage.SETTINGS, Stage.UI_SIZE]:
		DirAccess.remove_absolute(file)
	_remove_folder(Stage.SAVES)


func _remove_folder(folder: String) -> void:
	if not DirAccess.dir_exists_absolute(folder):
		return
	for inside in DirAccess.get_directories_at(folder):
		_remove_folder(folder + inside + "/")
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder + file)
	DirAccess.remove_absolute(folder)


func _owners_saves() -> Array:
	return Array(DirAccess.get_files_at("user://")).filter(func(name): return name.begins_with(Session.SAVE_START))


func test_stage_keeps_off_the_owners_files(t):
	var times := _owners_times()
	var saves := _owners_saves()
	var stage = await _stage()
	t.eq(Session.folder, Stage.SAVES, "saves go to the trailer's folder")
	t.eq(stage.main.settings_path, Stage.SETTINGS, "settings go to the trailer's file")
	await _frames(2)
	# Turning the camera is what writes the view settings.
	stage.main.turn_camera(3)
	for i in 120:
		if not stage.main._is_turning:
			break
		await _frames(1)
	t.eq(Iso.turn, 3, "turned")
	_close(stage)
	t.eq(Session.folder, "user://", "the folder is put back")
	t.eq(_owners_times(), times, "the owner's settings are untouched")
	t.eq(_owners_saves(), saves, "no save among the owner's")
	t.ok(not FileAccess.file_exists(Stage.SETTINGS) and not DirAccess.dir_exists_absolute(Stage.SAVES), "nothing of the trailer's left")


func test_four_mates(t):
	var stage = await _stage()
	var people: Dictionary = Session.state.people
	t.eq(people.size(), Stage.MATES.size() + 1, "the host and the mates")
	for name in Stage.MATES:
		t.ok(people.has(name), name)
	t.ok(people.has(Session.me), "the host")
	var women := people.values().filter(func(person): return person.look.gender == "female")
	t.eq(women.size(), 2, "two women")
	var colors := {}
	for person in people.values():
		colors[person.look.color] = true
	t.eq(colors.size(), people.size(), "every colour different")
	# As the runner does before a shot's first frame.
	stage.settle()
	await _frames(1)
	for name in Stage.MATES:
		t.ok(stage.main.folks.person_of(name) != null and stage.main.folks.person_of(name).visible, "%s is drawn" % name)
	_close(stage)


func test_nothing_but_the_picture(t):
	var stage = await _stage()
	# The game shows its UI again each frame, so it has to stay hidden after some.
	await _frames(3)
	var main: Main = stage.main
	var parts := {"hotbar": main.hud, "tray": main.tray, "job sheet": main.job_sheet, "guide": main._guide, "orders": main.orders_list, "people": main.people_list, "tiredness": main._tiredness, "music note": main._music_button, "names": main._overlay}
	for part in parts:
		t.ok(not parts[part].visible, "no %s" % part)
	t.ok(not main.folks.person_of(Session.me).visible, "the host, who is the camera, isn't seen")
	t.ok(not main.around.awaits_start(), "the day has started")
	t.eq(main.around.showing, "", "no morning card")
	# A window with no screen has no cursor to hide, and always says it's visible.
	if DisplayServer.get_name() != "headless":
		t.eq(Input.mouse_mode, Input.MOUSE_MODE_HIDDEN, "no cursor")
	_close(stage)


func test_game_music_stays_quiet(t):
	var stage = await _stage()
	stage.quiet_music()
	stage.weather("storm")
	t.eq(Weather.now(Session.state, Session.state.hour).what, "storm", "a storm")
	# The clock's change is what makes the music follow the sky.
	Session.world.change({"do": "clock", "hour": Session.state.hour})
	for i in 10:
		Session.step(0.2)
		await _frames(1)
	t.eq(stage.music.sounding(), [] as Array[String], "the game's music is silent")
	# A radio a scene puts down plays nothing either.
	t.ok(stage.main.around._radio.muted, "radios muted")
	t.eq(stage.main.around._radio.level(), 0.0, "radios silent")
	_close(stage)


func test_timing_follows_frames(t):
	var runner = Runner.new()
	runner.options = {"cut_only": true, "silent": true}
	_tree().root.add_child(runner)
	runner.set_process(false)
	for i in 60:
		runner._process(1.0 / 60.0)
		# However long a frame really takes.
		if i % 10 == 0:
			OS.delay_msec(30)
	t.ok(absf(runner.clock - 1.0) < 0.001, "the clock reads %s" % runner.clock)
	runner.free()


func test_options(t):
	t.eq(Runner.read_options(PackedStringArray()), {})
	t.eq(Runner.read_options(PackedStringArray(["--from", "stall"])), {"from": "stall"})
	t.eq(Runner.read_options(PackedStringArray(["--only", "town"])), {"only": "town"})
	t.eq(Runner.read_options(PackedStringArray(["--cut-only"])), {"cut_only": true})
	var runner = Runner.new()
	runner.options = {"from": "stall", "cut_only": true, "silent": true}
	_tree().root.add_child(runner)
	runner.set_process(false)
	var stall := 0.0
	for shot in Shots.SHOTS:
		if shot.scene == "stall":
			break
		stall += Cut.seconds(shot.bars)
	t.ok(absf(runner.clock - stall) < 0.001, "starts at the stall")
	runner.free()


func test_words(t):
	var words = Words.new()
	_tree().root.add_child(words)
	words.show_line("Grab your mates", 5.2)
	t.eq(words.line.text, "Grab your mates", "the line")
	t.ok(words.line is PixelLabel, "in the game's pixel letters, which are Brush.font()")
	t.eq(words.font(), Brush.font(), "Brush.font()")
	t.eq(words.alpha(), 0.0, "faded out at the start")
	words.step(2.6)
	t.eq(words.alpha(), 1.0, "shown in the middle")
	words.step(2.6)
	t.ok(words.alpha() < 0.001, "faded out at the end")
	words.free()


func test_song_needs_only_what_the_cut_plays(t):
	var needed: float = Runner.song_needed()
	t.ok(needed > Cut.FIRST_END, "past the first piece's end: %s" % needed)
	t.ok(needed <= Cut.SONG_LENGTH, "within the song: %s of %s" % [needed, Cut.SONG_LENGTH])
	var missing: String = Runner.song_problem("C:/nowhere/no song.wav")
	t.ok(missing.contains("isn't there") and missing.contains("C:/nowhere/no song.wav"), "says it's missing, and where: %s" % missing)
	if FileAccess.file_exists(Cut.song()):
		t.eq(Runner.song_problem(Cut.song()), "", "the real song will do")


# A shot's first frame is drawn before Main has had a frame of its own: settling it first means no dark frame at the cut,
# and what the scene put there is already showing.
func test_first_frame_is_ready(t):
	var stage = await _stage()
	var id: int = stage.put("crate", Vector2i(40, 8))
	stage.settle()
	t.eq(stage.main._night.color.a, 0.0, "no dark over the picture")
	for i in Stage.MATES.size():
		var person: Node3D = stage.main.folks.person_of(Stage.MATES[i])
		t.ok(person != null, "%s is there" % Stage.MATES[i])
		if person != null:
			t.ok(Vector2(person.position.x, person.position.z).distance_to(Plot.START_SPOTS[i + 1]) < 0.1, "%s is standing where they were put, at %s" % [Stage.MATES[i], person.position])
	t.ok(Session.state.builds.has(id), "the crate's in the world")
	t.eq(stage.main._builds.on_cell(Vector2i(40, 8)), [id], "and shown")
	_close(stage)


# The scenes. Each is set up on a fresh stage as the runner does it, then played through its shot a frame at a time, with the game
# stepped by the same frames, as movie mode would.

const SCENES := "res://tools/trailer/scenes/%s.gd"
const Place := preload("res://tools/trailer/place.gd")
const FRAME := 1.0 / 30.0


func _shot(name: String) -> Dictionary:
	return Shots.SHOTS[_named(name)]


# A fresh stage with the shot's scene set up on it, turned as the runner turns it.
func _scene_stage(name: String) -> Array:
	var camera: Dictionary = _shot(name).camera
	ViewSettings.save_turn(camera.turn, Stage.SETTINGS)
	var scene: RefCounted = load(SCENES % name).new()
	var stage = await _stage(scene.stop)
	stage.look(Plot.START, camera.turn, camera.zoom)
	scene.setup(stage)
	stage.settle()
	return [stage, scene]


# The game makes a traveller's body a shape a frame too, so they'd pop in over a shot's first frames. Anyone already out of
# their car when a shot starts is there, dressed, from its first frame.
func test_travellers_there_from_the_first_frame(t):
	Blocks.kept.clear()
	var stage = (await _scene_stage("rush_kitchen"))[0]
	var highway: Highway = stage.main._highway
	t.ok(highway._shoppers.size() > 0, "someone's out of their car")
	t.eq(highway._waiting.keys(), [], "nobody waiting to be dressed")
	_close(stage)


# Plays the shot through, calling each(into) after every frame.
func _play(stage, scene, name: String, each := Callable()) -> void:
	var length: float = Cut.seconds(_shot(name).bars)
	var into := 0.0
	while into < length:
		scene.step(stage, into, length)
		Session.step(FRAME)
		if each.is_valid():
			each.call(into)
		into += FRAME


func test_clearing_scene(t):
	var made: Array = await _scene_stage("clearing")
	var stage = made[0]
	var scene = made[1]
	var works := []
	for name in Stage.MATES:
		works.append(stage._poses[name].work)
	for work in ["scythe", "axe", "hoe"]:
		t.ok(work in works, "someone's using the %s: %s" % [work, works])
		t.ok(work in Messages.WORK, "%s is something people are seen doing" % work)
	t.ok(Stage.MATES.any(func(name): return stage._poses[name].held == "wood"), "someone's carrying wood")
	var wild_at_start: int = Session.state.wild.size()
	_play(stage, scene, "clearing")
	t.ok(Session.state.wild.size() < wild_at_start, "the wild went down: %s to %s" % [wild_at_start, Session.state.wild.size()])
	t.ok(not Session.state.soil.is_empty(), "a row's hoed")
	_close(stage)


func test_walls_scene(t):
	var made: Array = await _scene_stage("walls")
	var stage = made[0]
	t.eq(Session.state.roofs.size(), 0, "open ground at the start")
	_play(stage, made[1], "walls")
	for cell in Plot.cells(Place.SHOP):
		t.ok(Session.state.roofs.has(cell), "the roof's on over %s" % cell)
	for wall in Place.shop_walls():
		t.ok(Session.state.walls.has(wall[0]), "a %s at %s" % [wall[1], wall[0]])
	_close(stage)


# The bakery's customers buy from full shelves, and its line isn't served away before the shot.
func test_bakery_scene(t):
	var made: Array = await _scene_stage("bakery")
	var stage = made[0]
	t.ok(Session.world.traffic.shoppers.size() > 0, "customers: %s" % Session.world.traffic.shoppers.size())
	_play(stage, made[1], "bakery")
	t.ok(Session.state.builds[Place.all_of("shelves")[0]].slots.any(func(one): return one != null), "something on the shelves")
	_close(stage)


# A rush: a line at the counter, somebody on the deck, and the car park filling.
func test_rush_scene(t):
	var made: Array = await _scene_stage("rush_kitchen")
	var stage = made[0]
	t.ok(Session.state.hour >= 18.0 and Session.state.hour <= 19.5, "dusk: %s" % Session.state.hour)
	var traffic: Traffic = Session.world.traffic
	var parked: Array = traffic.vehicles.filter(func(one): return one.doing == Traffic.PARKED or one.bay != 0)
	t.ok(parked.size() >= 6, "cars parked: %s" % parked.size())
	t.ok(traffic.shoppers.size() >= 6, "travellers about: %s" % traffic.shoppers.size())
	var money: int = Session.state.money
	_play(stage, made[1], "rush_kitchen")
	t.ok(Session.state.money > money, "they sold something: %s to %s" % [money, Session.state.money])
	_close(stage)


# The mouse is hidden, but the game still marks what's under where it last was, and rings whoever's under it. Neither
# shows in the trailer.
func test_nothing_marked_under_the_pointer(t):
	var stage = await _stage()
	var main: Main = stage.main
	# A tree in reach, with the axe in hand.
	Session.world.change({"do": "wild", "cell": Vector2i(45, 6), "what": "gum"})
	main.hands.slot = Session.my_bar().find_custom(func(one): return one != null and one.item == Things.AXE)
	var under := main.screen.on_screen(Vector3(45.5, 0.5, 6.5))
	main._pointer = under
	stage.mate("Jo", Vector2(46.5, 3.4), 0.0, "", "")
	await _frames(4)
	main._pointer = under
	await _frames(2)
	for part in ["_mark", "_far_mark", "_box_mark", "_edge", "_ghost"]:
		t.ok(not main.hands.get(part).visible, "no %s" % part)
	t.ok(not main.folks._ring.visible, "nobody ringed")
	t.eq(main.hands.note, "", "no note by the pointer")
	_close(stage)


# Every shot in shots.gd has its scene.
func test_every_scene_has_a_script(t):
	for shot in Shots.SHOTS:
		t.ok(ResourceLoader.exists(SCENES % shot.scene), "scenes/%s.gd" % shot.scene)


func test_end_card(t):
	var words = Words.new()
	_tree().root.add_child(words)
	var scene: RefCounted = load(SCENES % "fire").new()
	var stage = await _stage(scene.stop)
	stage.words = words
	scene.setup(stage)
	t.ok(not words._mark.visible, "no name before it starts")
	_play(stage, scene, "fire")
	for name in Stage.MATES:
		t.ok(not Session.state.people[name].get("seat", {}).is_empty(), "%s is sitting by the fire by the end" % name)
	t.ok(words._mark.visible and words._mark.modulate.a >= 0.999, "the wordmark's up")
	t.eq(words._last.map(func(one): return one.text), Words.LAST_LINES)
	for one in words._last:
		t.ok(one.visible and one.modulate.a > 0.0, "%s is coming up" % one.text)
	words.free()
	await _throw_lands()
	_close(stage)


# The title's line is gone before the end card comes up, so the two are never up together.
func test_line_gone_before_the_card(t):
	var card: float = load(SCENES % "fire").new().CARD
	t.ok(_shot("fire").reads < card, "the line reads for %s bars, and the card's at %s" % [_shot("fire").reads, card])


func test_opening_scene(t):
	var made: Array = await _scene_stage("highway")
	var stage = made[0]
	var title: TitleView = stage.main.title
	t.ok(title.visible and not stage.main.around.screen.visible, "the title's picture, without its buttons")
	t.eq(title._sign.modulate.a, 0.0, "no name yet")
	stage.words = Words.new()
	_tree().root.add_child(stage.words)
	made[1].step(stage, 0.0, 1.0)
	t.eq(stage.words._black.color.a, 1.0, "out of black")
	_play(stage, made[1], "highway")
	t.ok(not stage.words._black.visible, "and clear of it")
	stage.words.free()
	t.ok(title._sign.modulate.a >= 0.999, "the name's up by the end")
	_close(stage)


# The game never moves a shot's camera: everywhere the runner puts it, over the whole shot, is somewhere the game leaves it be, and
# it's at the shot's turn from the first frame.
# The camera is the host player's spot, and the game pushes a player out of a wall or furniture a few pixels a frame. That
# shows as a jump when the push starts or stops, and on a shot's first frame, which the game hasn't stepped yet. At the stop
# stage.let_camera_through sees to it, so it's the town and the mine this really checks.
func test_cameras_stand_clear_to_the_stall(t):
	# The opening is the title's picture, with no camera of its own.
	await _check_cameras(t, _named("kitchen"), _named("stall"))


func test_cameras_stand_clear_to_the_rush(t):
	await _check_cameras(t, _named("stall") + 1, _named("rush_in"))


func test_cameras_stand_clear_to_the_end(t):
	await _check_cameras(t, _named("rush_in") + 1, Shots.SHOTS.size() - 1)


func _check_cameras(t, first: int, last: int) -> void:
	for i in range(first, last + 1):
		var shot: Dictionary = Shots.SHOTS[i]
		var made: Array = await _scene_stage(shot.scene)
		var stage = made[0]
		var scene = made[1]
		t.eq(Iso.turn, shot.camera.turn, "%s's turn" % shot.scene)
		t.ok(not stage.main._is_turning, "%s: not gliding round to it" % shot.scene)
		var from: Vector2 = stage.main.folks.spot
		var drift := Iso.map_direction(shot.camera.drift)
		var length := Cut.seconds(shot.bars)
		# The last shot is held through the music's fade.
		var until := length + (Cut.FADE_OUT if i == Shots.SHOTS.size() - 1 else 0.0)
		var stuck := []
		var into := 0.0
		while into < until:
			stage.look(from + drift * clampf(into / length, 0.0, 1.0), stage.turn, stage.zoom)
			scene.step(stage, into, length)
			stage.let_camera_through()
			var spot: Vector2 = stage.main.folks.spot
			if not Walking.is_free(spot, stage.main.folks.blocked()):
				stuck.append("%.2f s at %s" % [into, spot])
			Session.step(FRAME)
			into += FRAME
		t.eq(stuck.slice(0, 3), [], "%s: the camera stands clear (%d frames not)" % [shot.scene, stuck.size()])
		if shot.scene == "fire":
			await _throw_lands()
		_close(stage)


# The game plays the thud of a throw a moment after it (view/land_sounds.gd), and that has to come before it's closed.
func _throw_lands() -> void:
	await _tree().create_timer(Larks.FLIES + 0.1).timeout


# At the end the runner takes away the trailer's own settings and save folders, and nothing else: a folder with anything
# else in it stays, and the owner's files are left alone.
func test_clean_up_takes_only_the_trailers(t):
	var owners := _owners_times()
	for file in [Stage.SETTINGS, Stage.UI_SIZE]:
		FileAccess.open(file, FileAccess.WRITE).store_string("x")
	var deepest: String = Stage.SAVES + Session.EARLIER + Session.OLDER
	DirAccess.make_dir_recursive_absolute(deepest)
	FileAccess.open(deepest + Session.SAVE_START + "1" + Session.SAVE_END, FileAccess.WRITE).store_string("x")
	FileAccess.open(Stage.SAVES + "keep.txt", FileAccess.WRITE).store_string("x")
	for file in [Saves.TOKEN_FILE, Door.FILE]:
		FileAccess.open(Stage.SAVES + file, FileAccess.WRITE).store_string("x")
	Stage.clean_up()
	t.ok(not FileAccess.file_exists(Stage.SAVES + Saves.TOKEN_FILE) and not FileAccess.file_exists(Stage.SAVES + Door.FILE), "the game's token and door key from hosting gone")
	t.ok(not FileAccess.file_exists(Stage.SETTINGS) and not FileAccess.file_exists(Stage.UI_SIZE), "the trailer's settings gone")
	t.ok(not DirAccess.dir_exists_absolute(Stage.SAVES + Session.EARLIER), "its emptied save folders gone")
	t.ok(FileAccess.file_exists(Stage.SAVES + "keep.txt"), "but not anything else, nor the folder it's in")
	DirAccess.remove_absolute(Stage.SAVES + "keep.txt")
	Stage.clean_up()
	t.ok(not DirAccess.dir_exists_absolute(Stage.SAVES), "the save folder goes once it's empty")
	t.eq(_owners_times(), owners, "the owner's files untouched")


# While filming, the runner stops at the first error anything logs.
func test_errors_are_caught(t):
	var catcher = Runner.ErrorCatcher.new()
	OS.add_logger(catcher)
	t.expect_error("a broken trailer scene")
	push_error("a broken trailer scene")
	OS.remove_logger(catcher)
	t.ok(catcher.first().contains("a broken trailer scene"), "caught: %s" % catcher.first())


# The end card's soft dark band is behind the wordmark and both its lines.
func test_end_card_band(t):
	var words = Words.new()
	_tree().root.add_child(words)
	words.end_card(-1.0)
	t.ok(not words._card_band.visible, "no band before the card")
	words.end_card(Cut.BAR + Words.CARD_FADE)
	t.ok(words._card_band.visible and words._card_band.modulate.a >= 0.999, "the band's up with the card")
	var band: Rect2 = words._card_band.get_rect()
	var mark: Rect2 = words._mark.get_rect()
	var last: Rect2 = words._last.back().get_rect()
	t.ok(band.position.y <= mark.position.y and band.end.y >= last.end.y, "the band covers the card, top to bottom: %s, %s, %s" % [band, mark, last])
	words.free()
