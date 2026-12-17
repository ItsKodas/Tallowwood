extends RefCounted

# The trailer's song cut, shot list, stage, words and runner (tools/trailer). The scene scripts come in later tasks.

const Cut := preload("res://tools/trailer/cut.gd")
const Shots := preload("res://tools/trailer/shots.gd")
const Stage := preload("res://tools/trailer/stage.gd")
const Words := preload("res://tools/trailer/words.gd")
const Runner := preload("res://tools/trailer/trailer.gd")

# The land the stage tests host on.
const LAND := 7
# The owner's own settings, which a trailer run must never write.
const OWNERS := ["user://view.cfg", "user://music.json", "user://sounds.json", "user://radio.json", "user://night.json", "user://ui_size.cfg"]

const LINES := ["Grab your mates", "Clear the bush. Plant. Build.", "Open a roadside stall", "Lose track of the days",
		"Feed the dusk rush", "Wait out the storm together"]


# Where the opening piece ends, in trailer seconds (the trailer's 0 plays the song from FIRST_BEAT).
func _join() -> float:
	return Cut.FIRST_END - Cut.FIRST_BEAT


func _first_days() -> int:
	for i in Shots.SHOTS.size():
		if Shots.SHOTS[i].scene == "days":
			return i
	return -1


func _start_of(index: int) -> float:
	var at := 0.0
	for i in index:
		at += Cut.seconds(Shots.SHOTS[i].bars)
	return at


func test_trailer_is_ninety_seconds(t):
	var length: float = Shots.length()
	t.ok(length >= 88.0 and length <= 92.0, "%s seconds" % length)


func test_join_is_on_the_cut(t):
	t.ok(_first_days() >= 0, "there's a days shot")
	t.ok(absf(_start_of(_first_days()) + Cut.FIRST_BEAT - Cut.FIRST_END) < 0.02, "the days start at %s, the song's opening ends at %s" % [_start_of(_first_days()), _join()])


func test_joins_are_on_bar_lines(t):
	for song_time in [Cut.FIRST_END, Cut.SECOND_FROM]:
		var off: float = fposmod(song_time - Cut.FIRST_BEAT, Cut.bar())
		t.ok(minf(off, Cut.bar() - off) < 0.05, "%s is %s off a bar line" % [song_time, off])
	t.ok(Cut.FIRST_END > 38.0 and Cut.FIRST_END < 42.0, "the opening ends near 40 seconds")


func test_pieces_at(t):
	var length: float = Shots.length()
	var start: Array = Cut.pieces_at(0.0, length)
	t.eq(start.size(), 1, "one piece at the start")
	t.ok(absf(start[0].position - Cut.FIRST_BEAT) < 0.001, "starts on the first bar line")
	t.eq(start[0].volume, 1.0, "starts at full volume")
	t.eq(Cut.pieces_at(_join() - Cut.CROSSFADE, length).size(), 1, "one piece before the join")
	var inside: Array = Cut.pieces_at(_join(), length)
	t.eq(inside.size(), 2, "two pieces at the join")
	t.ok(absf(inside[0].position - Cut.FIRST_END) < 0.001, "the first is at the end of its piece")
	t.ok(absf(inside[1].position - Cut.SECOND_FROM) < 0.001, "the second is at its start")
	for at in [_join() - Cut.CROSSFADE * 0.49, _join(), _join() + Cut.CROSSFADE * 0.49]:
		var two: Array = Cut.pieces_at(at, length)
		t.eq(two.size(), 2, "two pieces at %s" % at)
		t.ok(absf(two[0].volume * two[0].volume + two[1].volume * two[1].volume - 1.0) < 0.001, "equal power at %s" % at)
	var after: Array = Cut.pieces_at(_join() + Cut.CROSSFADE, length)
	t.eq(after.size(), 1, "one piece after the window")
	t.ok(absf(after[0].position - (Cut.SECOND_FROM + Cut.CROSSFADE)) < 0.01, "a crossfade in, at %s" % after[0].position)
	t.eq(after[0].volume, 1.0)
	t.ok(Cut.pieces_at(length - 0.01, length)[0].volume < 0.05, "the end has faded out")
	var at := 0.0
	while at <= length:
		for piece in Cut.pieces_at(at, length):
			t.ok(piece.volume >= 0.0 and piece.volume <= 1.0, "volume %s at %s" % [piece.volume, at])
		at += 0.05


# The owner's cut, B: the opening to bar 15, then the second piece from bar 35, crossing over for two bars.
func test_the_owners_cut(t):
	t.ok(absf(Cut.FIRST_END - (Cut.FIRST_BEAT + 15.0 * Cut.bar())) < 0.001, "the opening ends at bar 15")
	t.ok(absf(Cut.SECOND_FROM - (Cut.FIRST_BEAT + 35.0 * Cut.bar())) < 0.001, "the second piece starts at bar 35")
	t.ok(absf(Cut.CROSSFADE - 2.0 * Cut.bar()) < 0.001, "a two-bar crossfade")
	var length: float = Shots.length()
	var opens: Array = Cut.pieces_at(_join() - Cut.CROSSFADE * 0.5, length)
	t.eq(opens.size(), 2, "both pieces as the crossfade opens")
	t.ok(absf(opens[0].volume - 1.0) < 0.001 and absf(opens[1].volume) < 0.001, "the first at full and the second silent as it opens: %s" % [opens])
	var closes: Array = Cut.pieces_at(_join() + Cut.CROSSFADE * 0.5 - 0.0001, length)
	t.eq(closes.size(), 2, "both pieces just before the crossfade closes")
	t.ok(absf(closes[0].volume) < 0.001 and absf(closes[1].volume - 1.0) < 0.001, "the first silent and the second at full as it closes: %s" % [closes])
	var after: Array = Cut.pieces_at(_join() + Cut.CROSSFADE * 0.5, length)
	t.eq(after.size(), 1, "only the second once it's closed")
	t.ok(absf(after[0].volume - 1.0) < 0.001 and absf(after[0].position - Cut.SECOND_FROM - Cut.CROSSFADE * 0.5) < 0.001, "the second at full: %s" % [after])


func test_second_piece_fits_in_the_song(t):
	# The trailer plays the whole WAV; the second piece has to end, faded, before its end.
	var length: float = Shots.length()
	var end: float = Cut.pieces_at(length, length)[0].position
	t.ok(end <= Cut.SONG_LENGTH - Cut.FADE_OUT, "the end is at %s of %s seconds" % [end, Cut.SONG_LENGTH])


func test_text_lines(t):
	var said := []
	for shot in Shots.SHOTS:
		if shot.text != "":
			said.append(shot.text)
	t.eq(said, LINES)


func test_cameras(t):
	for shot in Shots.SHOTS:
		var camera: Dictionary = shot.camera
		t.ok(camera.turn >= 0 and camera.turn <= 7, "%s turn" % shot.scene)
		t.ok(camera.zoom >= 0 and camera.zoom < PixelScreen.ZOOMS.size(), "%s zoom" % shot.scene)
		t.ok(camera.drift is Vector2, "%s drift" % shot.scene)


func test_shot_at(t):
	t.eq(Shots.shot_at(0.0).index, 0)
	t.eq(Shots.shot_at(_join() + 0.01).index, _first_days())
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


# A stage open on the land. Main only gets ready in a tree that's running, which it isn't until the first frame.
func _stage() -> RefCounted:
	await _frames(1)
	var stage = Stage.new()
	stage.open(_tree().root, LAND)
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
	stage.look(Plot.START, 3, 2)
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
	await _frames(3)
	for name in Stage.MATES:
		t.ok(stage.main.folks.person_of(name) != null and stage.main.folks.person_of(name).visible, "%s is drawn" % name)
	_close(stage)


func test_nothing_but_the_picture(t):
	var stage = await _stage()
	# The game shows its UI again each frame, so it has to stay hidden after some.
	await _frames(3)
	var main: Main = stage.main
	var parts := {"hotbar": main.hud, "tray": main.tray, "job sheet": main.job_sheet, "guide": main._guide, "music note": main._music_button, "names": main._overlay}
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
	t.eq(Runner.read_options(PackedStringArray(["--only", "mountains"])), {"only": "mountains"})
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
	t.ok(needed > Cut.SECOND_FROM, "past the second piece's start: %s" % needed)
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


# The first half's scenes. Each is set up on a fresh stage as the runner does it, then played through its shot a frame at a
# time, with the game stepped by the same frames, as movie mode would.

const SCENES := "res://tools/trailer/scenes/%s.gd"
const Place := preload("res://tools/trailer/place.gd")
const FRAME := 1.0 / 30.0


func _shot(name: String) -> Dictionary:
	for shot in Shots.SHOTS:
		if shot.scene == name:
			return shot
	return {}


func _scene_on(stage, name: String) -> RefCounted:
	var camera: Dictionary = _shot(name).camera
	stage.look(Plot.START, camera.turn, camera.zoom)
	var scene: RefCounted = load(SCENES % name).new()
	scene.setup(stage)
	stage.settle()
	return scene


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


func test_arrive_scene(t):
	var stage = await _stage()
	var scene := _scene_on(stage, "arrive")
	t.ok(Session.state.hour >= 6.5 and Session.state.hour <= 8.0, "morning: %s" % Session.state.hour)
	t.eq(Session.state.forced_weather.what, "clear", "clear")
	var started := {}
	for name in Stage.MATES:
		started[name] = Session.world.spot_of(name)
	_play(stage, scene, "arrive")
	for name in Stage.MATES:
		var spot: Vector2 = Session.world.spot_of(name)
		t.ok(Plot.is_land(Vector2i(spot.floor())), "%s is on the land at %s" % [name, spot])
		t.ok(spot.y > started[name].y + 2.0, "%s walked in from the road side, from %s to %s" % [name, started[name], spot])
	t.ok(Session.state.hour >= 6.5 and Session.state.hour <= 8.0, "still morning: %s" % Session.state.hour)
	_close(stage)


func test_clearing_scene(t):
	var stage = await _stage()
	var scene := _scene_on(stage, "clearing")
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


func test_stall_scene(t):
	var stage = await _stage()
	var scene := _scene_on(stage, "stall")
	t.ok(Stage.MATES.any(func(name): return stage._poses[name].work == "hammer"), "mates with hammers")
	var bbq_at := {"near": INF, "cooking": []}
	var check := func(_into):
		var bbq := Place.find("bbq")
		for name in Stage.MATES:
			if stage._poses[name].work in ["bbq", "tongs"] and not name in bbq_at.cooking:
				bbq_at.cooking.append(name)
			if bbq != 0:
				bbq_at.near = minf(bbq_at.near, Session.world.spot_of(name).distance_to(Plot.middle_of(Session.state.builds[bbq])))
	_play(stage, scene, "stall", check)
	t.eq(bbq_at.cooking, [], "no mate cooks")
	var whats: Array = Session.state.builds.values().map(func(build): return build.what)
	for what in ["prep_table", "counter", "sign", "bbq"]:
		t.ok(what in whats, "a %s: %s" % [what, whats])
	for cell in Plot.cells(Place.FLOOR):
		t.ok(Session.state.roofs.has(cell), "the roof's on over %s" % cell)
	t.ok(bbq_at.near > 1.5, "no mate stands at the barbecue: nearest %s" % bbq_at.near)
	_close(stage)


func test_first_dusk_scene(t):
	var stage = await _stage()
	var scene := _scene_on(stage, "first_dusk")
	t.ok(Session.state.hour >= 17.5 and Session.state.hour <= 18.5, "about six: %s" % Session.state.hour)
	var seen := {"queued": false, "served": false, "grilling": false, "nearest": INF}
	var counter := Place.find("counter")
	var bbq := Place.find("bbq")
	t.eq(Dishes.why_counter_closed(Session.state, counter), "", "the counter's open")
	var money: int = Session.state.money
	var check := func(_into):
		for one in Session.world.traffic.shoppers:
			if one.get("counter", 0) == counter and one.doing in ["to_queue", "queued"]:
				seen.queued = true
			if one.doing == "grilling" and one.get("grill", 0) == bbq:
				seen.grilling = true
		if Session.state.money > money:
			seen.served = true
		for name in Stage.MATES:
			seen.nearest = minf(seen.nearest, Session.world.spot_of(name).distance_to(Traffic.grill_spot(Session.state.builds[bbq])))
	_play(stage, scene, "first_dusk", check)
	t.ok(seen.nearest > 1.5, "no mate stands at the barbecue: nearest %s" % seen.nearest)
	t.ok(seen.queued, "a traveller queued at the counter")
	t.ok(seen.served, "and was served")
	t.ok(seen.grilling, "a traveller cooked at the barbecue")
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
