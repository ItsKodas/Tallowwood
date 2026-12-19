extends RefCounted

# Hearing radios: which stations stream, for how long, and how loud. Every stream here is fed by a fake source on
# this computer, so nothing goes on the network.

const SAM := "Sam"
const SMALLEST := Vector2i(1090, 617)
const CELL := Vector2i(10, 10)
# A tile from the radio's middle, and out of earshot even of a radio turned right up (45 tiles off).
const NEAR := Vector2(10.5, 11.5)
const FAR := Vector2(55.5, 11.5)
const RATE := 24000
const STEP := 0.1


# A steady tone, as fast as the stream takes it, until stopped.
static func tone(stream: StationStream) -> void:
	var sound := PackedFloat32Array()
	sound.resize(1024)
	sound.fill(0.25)
	while not stream.is_stopping():
		stream.give(sound, sound, RATE)


# A station that never answers: it stays tuning until stopped.
static func dead_air(stream: StationStream) -> void:
	while not stream.is_stopping():
		OS.delay_msec(10)


static func wait_for(check: Callable, most_msec: int) -> bool:
	var until := Time.get_ticks_msec() + most_msec
	while Time.get_ticks_msec() < until:
		if check.call():
			return true
		OS.delay_msec(5)
	return check.call()


static func radio(station := "triplej", is_on := true, volume := 10, cell := CELL) -> Dictionary:
	return {"what": "wireless", "cell": cell, "turn": 0, "left": 0, "is_on": is_on, "station": station, "volume": volume}


# A Radios in the tree, on fake streams, with the Radio slider where it's as made. made gets every stream it starts.
func _radios(tree: SceneTree, made: Array, music: Music = null) -> Radios:
	var heard := RadioVolume.new()
	heard.settings_path = "user://test_radio.json"
	heard.volume = Volume.DEFAULT_VOLUME
	var out := Radios.new(music, heard)
	out.make_stream = func(_key: String) -> StationStream:
		var stream := StationStream.new(tone)
		made.append(stream)
		return stream
	await tree.process_frame
	tree.root.add_child(out)
	await tree.process_frame
	return out


func _steps(radios: Radios, seconds: float, ears: Vector2) -> void:
	for i in roundi(seconds / STEP):
		radios.step(STEP, ears)


func _finish(radios: Radios, made: Array, was: Dictionary) -> void:
	radios.stop_all()
	radios.free()
	for stream: StationStream in made:
		stream.stop()
		wait_for(stream.is_finished, 2000)
		stream.join()
	Session.state = was


func _with(builds: Dictionary) -> Dictionary:
	var was := Session.state
	Session.state = {"builds": builds}
	return was


func test_loudness(t):
	t.eq([RadioDial.reach(0), RadioDial.reach(1), RadioDial.reach(10)], [0.0, 6.0, 40.0], "")
	t.ok(absf(RadioDial.reach(6) - 24.889) < 0.01 and RadioDial.reach(3) < RadioDial.reach(4), "a straight line")
	t.eq([Radios.loudness(1.0, 40.0), Radios.loudness(40.0, 40.0), Radios.loudness(30.0, 24.889), Radios.loudness(1.0, 0.0)], [1.0, 0.0, 0.0, 0.0], "")
	t.ok(Radios.loudness(39.0, 40.0) > 0.0, "cranked, heard right across the land")
	t.near(Radios.loudness(30.25, 40.0), 0.4375, "three-quarters out, still well heard")
	t.ok(absf(Radios.loudness(38.0, 40.0) - 0.1) < 0.005, "near the edge, about 0.1: %s" % Radios.loudness(38.0, 40.0))
	var middle := Radios.loudness(12.0, 24.889)
	t.ok(middle > 0.0 and middle < 1.0, "between at 12, knob 6: %s" % middle)
	t.ok(Radios.loudness(6.0, 24.889) > middle and middle > Radios.loudness(20.0, 24.889), "quieter further off")


func test_distance_mix(t):
	t.eq([Radios.distance_mix(10.0, 40.0), Radios.distance_mix(12.0, 40.0), Radios.distance_mix(40.0, 40.0)], [0.0, 0.0, 1.0], "clear out to 30% of the reach")
	t.near(Radios.distance_mix(26.0, 40.0), 0.5, "")
	t.ok(Radios.clear_and_far(0.0).is_equal_approx(Vector2(1, 0)) and Radios.clear_and_far(1.0).is_equal_approx(Vector2(0, 1)), "")
	t.near(Radios.clear_and_far(0.5).x, sqrt(0.5), "equal power")


func test_choose_two_loudest(t):
	var heard := [{"id": 1, "station": "a", "loud": 0.9}, {"id": 2, "station": "b", "loud": 0.2}, {"id": 3, "station": "c", "loud": 0.6},
		{"id": 4, "station": "d", "loud": 0.4}, {"id": 5, "station": "game", "loud": 1.0}]
	t.eq(Radios.choose(heard, []), ["a", "c"], "the two loudest, game music not counted")
	t.eq(Radios.choose(heard + [{"id": 6, "station": "c", "loud": 0.5}], []), ["a", "c"], "two radios on one station count once")
	var two := [{"id": 1, "station": "a", "loud": 0.3}, {"id": 2, "station": "a", "loud": 0.3}, {"id": 3, "station": "b", "loud": 0.5}]
	t.eq(Radios.choose(two, []), ["b", "a"], "not added together")
	t.eq(Radios.choose([{"id": 1, "station": "a", "loud": 0.0}, {"id": 2, "station": "b", "loud": 0.1}], []), ["b"], "a radio at 0 is never chosen")
	t.eq(Radios.choose([], ["a"]), [], "nothing heard")


func test_choose_holds_on(t):
	var heard := [{"id": 1, "station": "a", "loud": 0.9}, {"id": 2, "station": "c", "loud": 0.5}]
	t.eq(Radios.choose(heard + [{"id": 3, "station": "e", "loud": 0.6}], ["a", "c"]), ["a", "c"], "1.2 times as loud doesn't take its place")
	t.eq(Radios.choose(heard + [{"id": 3, "station": "e", "loud": 0.65}], ["a", "c"]), ["a", "e"], "1.3 times does")
	t.eq(Radios.choose(heard + [{"id": 3, "station": "e", "loud": 0.6}], []), ["a", "e"], "nothing playing yet, so the louder")
	t.eq(Radios.choose(heard + [{"id": 3, "station": "e", "loud": 0.6}], ["a", "c", "x"]), ["a", "c"], "")


func test_streams_follow_the_listener(t):
	var tree: SceneTree = Engine.get_main_loop()
	var was := _with({1: radio()})
	var made := []
	var radios: Radios = await _radios(tree, made)
	_steps(radios, 1.2, NEAR)
	t.eq(radios.streams(), ["triplej"], "in earshot")
	t.eq(radios.heard(), [1], "with a player")
	_steps(radios, 9.9, FAR)
	t.eq(radios.streams(), ["triplej"], "kept 9.9 s after walking away")
	t.eq(radios.heard(), [], "nothing playing out of earshot")
	_steps(radios, 0.2, FAR)
	t.eq(radios.streams(), [], "stopped by 10.1 s")
	t.ok(wait_for(func() -> bool: radios.step(0.0, FAR); return radios.ending() == 0, 2000), "the thread is joined")
	Session.state.builds[1].is_on = false
	_steps(radios, 2.0, NEAR)
	t.eq(radios.streams(), [], "a radio that's off never streams")
	t.eq(radios.status_of(1), "off", "")
	Session.state.builds[1] = radio("triplej", true, 10)
	Session.state.builds[1].left = 1
	_steps(radios, 2.0, NEAR)
	t.eq(radios.streams(), [], "nor one still being built")
	t.eq(made.size(), 1, "one stream started in all")
	_finish(radios, made, was)


func test_retune_and_take_down(t):
	var tree: SceneTree = Engine.get_main_loop()
	var was := _with({1: radio()})
	var made := []
	var radios: Radios = await _radios(tree, made)
	_steps(radios, 1.2, NEAR)
	t.eq(radios.listening(1), "triplej", "")
	Session.state.builds[1].station = "doublej"
	_steps(radios, 0.5, NEAR)
	t.eq(radios.listening(1), "", "waiting a moment before the new station")
	t.eq(radios.status_of(1), "tuning", "")
	_steps(radios, 0.7, NEAR)
	t.eq(radios.listening(1), "doublej", "the player is on the new stream")
	t.eq(radios.streams(), ["doublej", "triplej"], "the old one lingers")
	_steps(radios, 10.0, NEAR)
	t.eq(radios.streams(), ["doublej"], "then stops")
	Session.state.builds[1].station = "game"
	radios.step(STEP, NEAR)
	t.eq(radios.status_of(1), "playing", "game music is never waiting")
	Session.state.builds.erase(1)
	radios.step(STEP, NEAR)
	t.eq(radios.heard(), [], "taking it down removes its player at once")
	t.eq(radios.status_of(1), "off", "")
	_finish(radios, made, was)


func test_dial_turning_opens_nothing(t):
	var tree: SceneTree = Engine.get_main_loop()
	var was := _with({1: radio()})
	var made := []
	var radios: Radios = await _radios(tree, made)
	_steps(radios, 1.2, NEAR)
	t.eq(made.size(), 1, "the first station")
	var most := 0
	for key: String in RadioDial.KEYS.slice(1) + ["sunshine"]:
		Session.state.builds[1].station = key
		_steps(radios, 0.2, NEAR)
		most = maxi(most, radios.streams().size())
	_steps(radios, 2.0, NEAR)
	t.eq(made.size(), 2, "only the station it stopped on opened")
	t.ok(most <= RadioDial.MOST_STREAMS + 1, "never more than three alive: %d" % most)
	t.eq(radios.listening(1), "sunshine", "")
	_finish(radios, made, was)


# Three stations in earshot one after another: the oldest lingering one makes way.
func test_never_more_than_three(t):
	var tree: SceneTree = Engine.get_main_loop()
	var was := _with({1: radio("triplej"), 2: radio("doublej", true, 10, CELL + Vector2i(1, 0))})
	var made := []
	var radios: Radios = await _radios(tree, made)
	_steps(radios, 1.2, NEAR)
	t.eq(radios.streams(), ["doublej", "triplej"], "two at once")
	for key: String in ["jazz", "country", "classic"]:
		Session.state.builds[2].station = key
		_steps(radios, 1.2, NEAR)
		t.ok(radios.streams().size() <= RadioDial.MOST_STREAMS + 1, "%s: %s" % [key, radios.streams()])
	t.eq(radios.streams(), ["classic", "country", "triplej"], "the oldest lingering made way")
	_finish(radios, made, was)


# The whole scene as it's played, on fake streams. Gives [land, main, was, made].
func _scene(tree: SceneTree) -> Array:
	var land := Homestead.start(7)
	land.arrive(SAM, Looks.clean({"name": SAM}))
	land.stand(SAM, Plot.START)
	land.take_changes()
	# Leaving opens the title, which reads the characters: from a folder of its own.
	var was := [Session.state, Session.me, Session.world, Session.folder]
	Session.folder = "user://test_radios_%d_%d/" % [OS.get_process_id(), Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(Session.folder)
	Session.state = land.state
	Session.me = SAM
	Session.world = land
	var main: Main = load("res://view/main.tscn").instantiate()
	main.reads_command_line = false
	main.uses_router = false
	main.uses_discord = false
	main.moves_mouse = false
	main.settings_path = "user://test_view.cfg"
	await tree.process_frame
	tree.root.add_child(main)
	main.around.arrives = false
	main._on_joined(Plot.START, 0.0)
	await tree.process_frame
	var made := []
	main._radios.make_stream = func(_key: String) -> StationStream:
		var stream := StationStream.new(tone)
		made.append(stream)
		return stream
	return [land, main, was, made]


func _end_scene(tree: SceneTree, main: Main, was: Array) -> void:
	main.queue_free()
	await tree.process_frame
	for file in DirAccess.get_files_at(Session.folder):
		DirAccess.remove_absolute(Session.folder + file)
	DirAccess.remove_absolute(Session.folder)
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]
	Session.folder = was[3]


# A radio beside me, playing (streaming, for Triple J). Gives its id.
func _playing_beside(t, land: Homestead, main: Main, station := "triplej", across := Vector2i(1, 0)) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": radio(station, true, 10, Vector2i(Plot.START.floor()) + across).merged({"by": SAM})})
	for change in land.take_changes():
		Session.changed.emit(change)
	for i in 12:
		main._radios.step(STEP, Plot.START)
	if station == "triplej":
		t.eq(main._radios.streams(), ["triplej"], "playing beside me")
	t.ok(main._radios.heard().has(id), "heard")
	return id


func test_leaving_stops_everything(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _scene(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var made: Array = started[3]
	_playing_beside(t, land, main)
	await tree.process_frame
	main.around.open()
	t.eq(main._radios.streams(), [], "nothing streams after leaving")
	t.eq(main._radios.heard(), [], "nothing plays")
	t.eq(main._radios.ending(), 0, "nothing left to join")
	t.eq(made.size(), 1, "")
	for stream: StationStream in made:
		t.ok(stream.is_finished() and not stream._thread.is_started(), "the thread is joined")
	await _end_scene(tree, main, started[2])


# The host goes: Session leaves and says so, and the notice waits for me. Nothing plays or streams meanwhile.
func test_losing_the_host_stops_everything(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _scene(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var made: Array = started[3]
	_playing_beside(t, land, main)
	var game := _playing_beside(t, land, main, "game", Vector2i(-1, 0))
	t.eq(main._radios.heard().size(), 2, "both radios heard")
	t.ok(main._radios.music.duck < 1.0, "the music is down")
	Session.leave()
	Session.lost_host.emit(false)
	await tree.process_frame
	await tree.process_frame
	t.eq(main._radios.streams(), [], "nothing streams")
	t.eq(main._radios.heard(), [], "nothing plays, not even game music: %s" % game)
	t.eq(main._radios.ending(), 0, "nothing left to join")
	t.eq(main._radios.music.duck, 1.0, "the music comes back up")
	for stream: StationStream in made:
		t.ok(not stream._thread.is_started(), "the thread is joined")
	t.ok(main._radios.is_quiet(), "")
	await _end_scene(tree, main, started[2])


func test_joiner_hears_what_is_on(t):
	var tree: SceneTree = Engine.get_main_loop()
	var was := _with({4: radio("jazz")})
	var made := []
	var radios: Radios = await _radios(tree, made)
	radios.step(0.016, NEAR)
	t.eq(radios.wanted(), ["jazz"], "wanted from the first frame")
	t.eq(radios.status_of(4), "tuning", "")
	_steps(radios, 1.1, NEAR)
	t.eq(radios.streams(), ["jazz"], "and streamed a second later")
	_finish(radios, made, was)


func test_duck(t):
	var tree: SceneTree = Engine.get_main_loop()
	var music := Music.new()
	tree.root.add_child(music)
	music.play("day")
	var was := _with({})
	var made := []
	var radios: Radios = await _radios(tree, made, music)
	radios.step(STEP, NEAR)
	t.near(radios.duck(), 1.0, "no radio")
	Session.state.builds[1] = radio("game", true, 10)
	var m := Plot.middle_of(Session.state.builds[1])
	radios.step(STEP, m + Vector2(10.0, 0.0))
	t.near(radios.duck(), 0.0, "in the clear part, knob 10: the music goes off")
	t.near(music.duck, 0.0, "the music is told")
	music.step(Music.DUCK_FADE * 1.5)
	t.eq(music._current_player().volume_db, Volume.SILENT_DB, "silent")
	t.ok(music.current_position() >= 0.0, "but still playing, so a radio on Game music keeps its place")
	radios.step(STEP, m + Vector2(26.0, 0.0))
	t.near(radios.duck(), 0.5, "halfway through the muffled part, halfway back")
	t.near(music.duck, 0.5, "the music is told")
	radios.step(STEP, m + Vector2(41.0, 0.0))
	t.near(radios.duck(), 1.0, "out of earshot, the music's all back")
	# A quiet radio 5 tiles from me, more muffled than the loud one 26 tiles off: the clearest decides.
	Session.state.builds[2] = radio("game", true, 1, CELL + Vector2i(21, 0))
	var other := Plot.middle_of(Session.state.builds[2])
	t.near(other.distance_to(m + Vector2(26.0, 0.0)), 5.0, "")
	t.near(Radios.distance_mix(5.0, RadioDial.reach(1)), 0.857, "")
	radios.step(STEP, m + Vector2(26.0, 0.0))
	t.near(radios.duck(), 0.5, "the clearer one decides")
	Session.state.builds.erase(2)
	Session.state.builds[1].is_on = false
	radios.step(STEP, NEAR)
	t.near(radios.duck(), 1.0, "switched off, back on")
	Session.state.builds[1].is_on = true
	Session.state.builds[1].left = 2
	radios.step(STEP, NEAR)
	t.near(radios.duck(), 1.0, "a radio still being built doesn't count")
	Session.state.builds[1].left = 0
	radios.volume.set_volume(0.0)
	radios.step(STEP, NEAR)
	t.near(radios.duck(), 1.0, "Radio slider at 0")
	t.eq(radios.streams(), [], "")
	radios.volume.set_volume(Volume.DEFAULT_VOLUME)
	radios.volume.set_muted(true)
	radios.step(STEP, NEAR)
	t.near(radios.duck(), 1.0, "muted")
	radios.volume.set_muted(false)
	# A radio that's on but only crackles, on a station that never answers, still turns the music off.
	radios.make_stream = func(_key: String) -> StationStream:
		var stream := StationStream.new(dead_air)
		made.append(stream)
		return stream
	Session.state.builds[1].station = "jazz"
	_steps(radios, 1.5, NEAR)
	t.eq(radios.status_of(1), "tuning", "")
	t.near(radios.duck(), 0.0, "crackling counts")
	_finish(radios, made, was)
	music.free()


# Each radio plays into a clear player and a far one, fed from the one stream, fading from one to the other.
func test_two_players_per_radio(t):
	var tree: SceneTree = Engine.get_main_loop()
	var was := _with({1: radio("triplej", true, 10)})
	var made := []
	var radios: Radios = await _radios(tree, made)
	_steps(radios, 1.2, NEAR)
	var heard: Radios.Heard = radios._players[1]
	t.ok(wait_for(func() -> bool: radios.step(0.0, NEAR); return heard.playback != null and heard.far_playback != null, 2000), "both players made")
	t.eq([heard.sound.bus, heard.far.bus], [&"Radio", &"Radio far"], "")
	t.eq(heard.crackle.bus, &"Radio", "the static stays on the clear bus")
	t.near(heard.sound.volume_db, Volume.to_db(Radios.loudness(1.0, 40.0) * radios.volume.level()), "all clear up close")
	t.near(heard.far.volume_db, Volume.to_db(0.0), "clear up close")
	var m := Plot.middle_of(Session.state.builds[1])
	radios.step(STEP, m + Vector2(26.0, 0.0))
	var loud := Radios.loudness(26.0, 40.0) * radios.volume.level()
	t.near(heard.sound.volume_db, Volume.to_db(loud * sqrt(0.5)), "half and half 26 tiles off")
	t.near(heard.far.volume_db, Volume.to_db(loud * sqrt(0.5)), "")
	t.ok(heard.far.playing and heard.far_playback != null and heard.playback != null, "both fed from the one stream")
	t.ok(heard.sound.position.is_equal_approx(heard.far.position), "both in the one place")
	_finish(radios, made, was)


func test_side_of(t):
	var e := Vector2(10.5, 11.5)
	t.near(Radios.side_of(e, e + Iso.right(0) * 5.0, Iso.right(0)), 1.0, "to my right")
	t.near(Radios.side_of(e, e - Iso.right(0) * 5.0, Iso.right(0)), -1.0, "")
	t.near(Radios.side_of(e, e + Iso.up(0) * 5.0, Iso.right(0)), 0.0, "straight ahead is centred")
	t.near(Radios.side_of(e, e - Iso.up(0) * 5.0, Iso.right(0)), 0.0, "and behind")
	t.near(Radios.side_of(e, e, Iso.right(0)), 0.0, "on top of me")
	t.near(Radios.side_of(e, e + Iso.right(0) * 5.0, Iso.right(2)), 0.0, "a quarter turn of the camera turns the side")
	t.near(Radios.side_of(e, e + Iso.right(0) * 5.0, Iso.right(1)), sqrt(0.5), "and straight on it's partway")


func test_gentle(t):
	var gap := func(side: float) -> float:
		var g: Vector2 = Radios.ears(side)
		return linear_to_db(minf(g.x, g.y) / maxf(g.x, g.y))
	t.ok(absf(gap.call(1.0) + Radios.EAR_GAP_DB) < 0.01, "EAR_GAP_DB, straight out to the side: %s" % gap.call(1.0))
	t.near(Radios.ears(0.0).x, Radios.ears(0.0).y, "")
	t.ok(Radios.ears(-1.0).x > Radios.ears(-1.0).y, "left is louder on the left")
	t.ok([-1.0, -0.5, 0.5, 1.0].all(func(side: float) -> bool: return gap.call(side) >= -Radios.EAR_GAP_DB - 0.01), "never more")


# Both of a radio's players go where Godot pans them by the side it's on, and its static too.
func test_players_placed_by_side(t):
	var tree: SceneTree = Engine.get_main_loop()
	var was := _with({1: radio("triplej", true, 10)})
	var made := []
	var radios: Radios = await _radios(tree, made)
	var m := Plot.middle_of(Session.state.builds[1])
	var screen := radios.get_viewport().get_visible_rect().size
	radios.step(STEP, m - Iso.right() * 5.0)
	var heard: Radios.Heard = radios._players[1]
	var right := screen.x / 2.0 + Radios.spread() * screen.x
	for player: AudioStreamPlayer2D in [heard.sound, heard.far, heard.crackle]:
		t.ok(absf(player.position.x - right) < 0.5, "out to my right: %.1f, %.1f" % [player.position.x, right])
		t.near(player.panning_strength, 1.0, "")
	radios.step(STEP, m - Iso.up() * 5.0)
	for player: AudioStreamPlayer2D in [heard.sound, heard.far]:
		t.ok(absf(player.position.x - screen.x / 2.0) < 0.5, "straight ahead is the middle: %.1f" % player.position.x)
	radios.step(STEP, m + Iso.right() * 5.0)
	t.ok(heard.sound.position.x < screen.x / 2.0, "out to my left")
	_finish(radios, made, was)


# A turned-up radio far off is louder than a turned-down one close by, so it gets the stream.
func test_far_cranked_radio_counts(t):
	var tree: SceneTree = Engine.get_main_loop()
	var was := _with({1: radio("triplej", true, 10, CELL + Vector2i(20, 1)), 2: radio("doublej", true, 2), 3: radio("jazz", true, 6, CELL + Vector2i(10, 1))})
	var made := []
	var radios: Radios = await _radios(tree, made)
	t.near(Radios.loudness(20.0, 40.0), 0.763, "")
	t.near(Radios.loudness(10.0, RadioDial.reach(6)) * 0.6, 0.515, "")
	_steps(radios, 1.2, NEAR)
	t.eq(radios.streams(), ["jazz", "triplej"], "the two loudest where I am, by the new loudness")
	t.eq(radios.status_of(2), "static", "")
	_finish(radios, made, was)


# The music eases down for a radio and back up, rather than jumping.
func test_music_eases_down(t):
	var music := Music.new()
	var player := AudioStreamPlayer.new()
	music.volume = 1.0
	music.muted = false
	music._voices.append({"name": "day", "player": player, "fade": 1.0, "target": 1.0})
	music.duck = 0.25
	music.step(0.0)
	t.near(player.volume_db, 0.0, "not at once")
	music.step(Music.DUCK_FADE / 2.0)
	t.ok(music.duck_now < 1.0 and music.duck_now > 0.25, "on the way down: %s" % music.duck_now)
	t.near(player.volume_db, linear_to_db(music.duck_now), "a voice's volume includes it")
	music.step(Music.DUCK_FADE)
	t.near(player.volume_db, linear_to_db(0.25), "then all the way")
	music.duck = 1.0
	music.step(Music.DUCK_FADE / 4.0)
	t.ok(music.duck_now < 1.0, "back up gently too")
	music._voices.clear()
	player.free()
	music.free()


# Three stations in earshot: the quietest is held back and plays soft static until it's one of the two loudest.
func test_held_back_crackles(t):
	var tree: SceneTree = Engine.get_main_loop()
	var was := _with({1: radio("triplej"), 2: radio("doublej", true, 10, CELL + Vector2i(1, 0)), 3: radio("jazz", true, 10, CELL + Vector2i(0, 6))})
	var made := []
	var radios: Radios = await _radios(tree, made)
	_steps(radios, 1.2, NEAR)
	t.eq(radios.streams(), ["doublej", "triplej"], "the two loudest")
	t.eq(radios.status_of(3), "static", "")
	t.eq(radios.listening(3), "", "no stream for it")
	t.ok(wait_for(func() -> bool: radios.step(0.0, NEAR); return radios.status_of(1) == "playing" and radios.status_of(2) == "playing", 2000), "the two come through")
	radios.step(0.0, NEAR)
	var held: Radios.Heard = radios._players[3]
	t.ok(held.crackle.playing, "it crackles")
	t.ok(not (radios._players[1] as Radios.Heard).crackle.playing, "the others don't")
	_finish(radios, made, was)


# One clear Radio bus and one far one, however many times Radios comes and goes.
func test_two_radio_buses(t):
	var tree: SceneTree = Engine.get_main_loop()
	var was := _with({})
	var made := []
	var first: Radios = await _radios(tree, made)
	var second: Radios = await _radios(tree, made)
	for name: String in [Radios.BUS, Radios.FAR_BUS]:
		var named := range(AudioServer.bus_count).filter(func(i: int) -> bool: return AudioServer.get_bus_name(i) == name)
		t.eq(named.size(), 1, name)
		t.eq(AudioServer.get_bus_send(named[0]), &"Master", name)
		t.near(AudioServer.get_bus_volume_db(named[0]), RadioDial.BUS_DB, name)
	var far := AudioServer.get_bus_index(Radios.FAR_BUS)
	var effects := range(AudioServer.get_bus_effect_count(far)).map(func(i: int) -> AudioEffect: return AudioServer.get_bus_effect(far, i))
	var low_pass: Array = effects.filter(func(effect: AudioEffect) -> bool: return effect is AudioEffectLowPassFilter)
	t.eq(low_pass.size(), 1, "")
	t.near((low_pass[0] as AudioEffectLowPassFilter).cutoff_hz, Radios.FAR_LOW_PASS_HZ, "treble rolled away")
	t.ok(effects.any(func(effect: AudioEffect) -> bool: return effect is AudioEffectReverb), "an echo")
	t.ok(effects[-1] is AudioEffectHardLimiter and effects[-2] is AudioEffectReverb, "the echo before the ceiling")
	t.ok(effects.any(func(effect: AudioEffect) -> bool: return effect is AudioEffectDelay and is_equal_approx((effect as AudioEffectDelay).tap1_delay_ms, Radios.SLAP_MSEC)), "a slap back off something far away")
	var clear := AudioServer.get_bus_index(Radios.BUS)
	var near_effects := range(AudioServer.get_bus_effect_count(clear)).map(func(i: int) -> AudioEffect: return AudioServer.get_bus_effect(clear, i))
	var band: Array = near_effects.filter(func(effect: AudioEffect) -> bool: return effect is AudioEffectHighPassFilter or effect is AudioEffectLowPassFilter).map(func(effect: AudioEffectFilter) -> float: return effect.cutoff_hz)
	t.eq(band, [Radios.HIGH_PASS_HZ, Radios.LOW_PASS_HZ], "a cheap speaker's narrow band")
	t.ok(near_effects.any(func(effect: AudioEffect) -> bool: return effect is AudioEffectEQ6) and near_effects.any(func(effect: AudioEffect) -> bool: return effect is AudioEffectDistortion and (effect as AudioEffectDistortion).mode == Radios.DRIVE_MODE), "a mid bump and soft overdrive")
	t.ok(not near_effects.any(func(effect: AudioEffect) -> bool: return effect is AudioEffectReverb or effect is AudioEffectDelay), "no echo up close")
	second.free()
	_finish(first, made, was)


# A song picked on a radio plays from the top and round again, whatever the music behind plays. Someone joining later
# hears the same song. Back to none, it's in step with the music again.
func test_picked_song(t):
	var tree: SceneTree = Engine.get_main_loop()
	var music := Music.new()
	tree.root.add_child(music)
	music.play("day")
	_voice(music, "day").play(40.0)
	var was := _with({1: radio("game").merged({"track": "night"})})
	var made := []
	var radios: Radios = await _radios(tree, made, music)
	radios.step(STEP, NEAR)
	var heard: Radios.Heard = radios._players[1]
	t.eq(heard.sound.stream.resource_path, Music.SONGS[Music.NIGHT].file, "the song picked, not the day's")
	t.ok(heard.sound.playing and heard.sound.get_playback_position() < 0.2, "from the top: %.2f" % heard.sound.get_playback_position())
	t.ok(heard.far.stream == heard.sound.stream and heard.far.playing, "on both players")
	t.ok((heard.sound.stream as AudioStreamOggVorbis).loop, "round again")
	t.eq(radios.song_of(1), "night", "")
	heard.sound.play(30.0)
	heard.far.play(30.0)
	radios.step(STEP, NEAR)
	t.ok(heard.sound.get_playback_position() > 29.0, "left to play on")
	var joiner: Radios = await _radios(tree, made, music)
	joiner.step(STEP, NEAR)
	t.eq((joiner._players[1] as Radios.Heard).sound.stream.resource_path, Music.SONGS[Music.NIGHT].file, "someone joining hears it too")
	joiner.free()
	# One with a rest between plays starts again straight away.
	Session.state.builds[1].track = Music.CLOSED
	radios.step(STEP, NEAR)
	t.eq(heard.sound.stream.resource_path, Music.SONGS[Music.CLOSED].file, "another song")
	t.ok(heard.sound.get_playback_position() < 0.2, "from its top")
	heard.sound.stop()
	radios.step(STEP, NEAR)
	t.ok(heard.sound.playing and heard.far.playing, "round again with no rest")
	Session.state.builds[1].track = ""
	radios.step(STEP, NEAR)
	t.ok(heard.sound.stream == music.current_stream(), "none picked: the music's song")
	t.ok(absf(heard.sound.get_playback_position() - music.current_position()) < 0.1, "in step with it")
	t.eq(radios.song_of(1), "day", "")
	_finish(radios, made, was)
	music.free()


# A radio on Game music plays the track the music plays, in step with it, and changes with it, so the two are never
# heard apart.
func test_game_music_follows_the_track(t):
	var tree: SceneTree = Engine.get_main_loop()
	var music := Music.new()
	tree.root.add_child(music)
	music.play("day")
	var day := _voice(music, "day")
	day.play(40.0)
	var was := _with({1: radio("game")})
	var made := []
	var radios: Radios = await _radios(tree, made, music)
	radios.step(STEP, NEAR)
	var heard: Radios.Heard = radios._players[1]
	t.ok(heard.sound.stream != null and heard.sound.stream == music.current_stream(), "the day track")
	t.eq(heard.sound.stream.resource_path, Music.SONGS["day"].file, "")
	t.ok(heard.sound.playing, "")
	t.ok(absf(heard.sound.get_playback_position() - day.get_playback_position()) < 0.1, "in step with the music: %.2f and %.2f" % [heard.sound.get_playback_position(), day.get_playback_position()])
	t.ok(heard.far.stream == heard.sound.stream and heard.far.playing, "the far player plays it too")
	t.ok(absf(heard.far.get_playback_position() - heard.sound.get_playback_position()) < 0.05, "in step with the clear one")
	music.play("night")
	var night := _voice(music, Music.NIGHT)
	night.play(12.0)
	radios.step(STEP, NEAR)
	t.eq(heard.sound.stream.resource_path, Music.SONGS[Music.NIGHT].file, "now the night track")
	t.ok(heard.sound.playing and absf(heard.sound.get_playback_position() - 12.0) < 0.1, "where the night track is: %.2f" % heard.sound.get_playback_position())
	# Knocked out of step (say a slow frame held its start up), it's put back, but not straight after it was started.
	var knocked := night.get_playback_position() + 0.3
	heard.sound.play(knocked)
	radios.step(STEP, NEAR)
	t.ok(absf(heard.sound.get_playback_position() - knocked) < 0.05, "left alone just after it started")
	await tree.create_timer(Radios.STEP_AGAIN_MSEC / 1000.0 + 0.1).timeout
	radios.step(STEP, NEAR)
	t.ok(absf(heard.sound.get_playback_position() - night.get_playback_position()) < 0.1, "back in step: %.2f" % heard.sound.get_playback_position())
	t.ok(absf(heard.far.get_playback_position() - night.get_playback_position()) < 0.1, "the far one too: %.2f" % heard.far.get_playback_position())
	# The calm dusk song rests between plays, and so does the radio.
	music.play(Music.CLOSED)
	var closed := _voice(music, Music.CLOSED)
	closed.stop()
	radios.step(STEP, NEAR)
	t.ok(not heard.sound.playing and not heard.far.playing, "quiet while the music rests")
	closed.play()
	radios.step(STEP, NEAR)
	t.ok(heard.sound.playing and heard.sound.get_playback_position() < 0.1, "from the start again with it")
	t.eq(made.size(), 0, "nothing streamed")
	_finish(radios, made, was)
	music.free()


# At a loop point one of the two has jumped back to the loop offset a moment before the other, so for a moment they read
# far apart. The radio is left to wrap by itself, not restarted.
func test_game_music_left_alone_at_the_loop(t):
	var tree: SceneTree = Engine.get_main_loop()
	var music := Music.new()
	tree.root.add_child(music)
	music.play("day")
	var day := _voice(music, "day")
	var length := day.stream.get_length()
	var loop_offset: float = Music.SONGS["day"].loop_offset
	day.play(length - 0.5)
	var was := _with({1: radio("game")})
	var made := []
	var radios: Radios = await _radios(tree, made, music)
	radios.step(STEP, NEAR)
	var heard: Radios.Heard = radios._players[1]
	t.ok(absf(heard.sound.get_playback_position() - (length - 0.5)) < 0.1, "near the end with the music")
	await tree.create_timer(Radios.STEP_AGAIN_MSEC / 1000.0 + 0.1).timeout
	# The music has wrapped; the radio is a few milliseconds from doing the same.
	day.play(loop_offset + 0.002)
	heard.sound.play(length - 0.004)
	var stepped: int = heard.stepped_at
	radios.step(STEP, NEAR)
	t.eq(heard.stepped_at, stepped, "not put back in step")
	t.ok(heard.sound.get_playback_position() > length - 0.1, "still at the end, to wrap by itself: %.3f" % heard.sound.get_playback_position())
	_finish(radios, made, was)
	music.free()


func _voice(music: Music, name: String) -> AudioStreamPlayer:
	for voice in music._voices:
		if voice.name == name and voice.target > 0.0:
			return voice.player
	return null


func test_radio_volume_row(t):
	var tree: SceneTree = Engine.get_main_loop()
	var plain := RadioVolume.new()
	t.eq(plain.settings_path, "user://radio.json", "its own file")
	plain.free()
	var path := "user://test_radio_volume.json"
	var saved := RadioVolume.new()
	saved.settings_path = path
	saved.set_volume(0.3)
	saved.set_muted(true)
	saved.save_settings()
	var loaded := RadioVolume.new()
	loaded.settings_path = path
	loaded.load_settings()
	t.near(loaded.volume, 0.3, "saved and loaded")
	t.eq(loaded.muted, true, "")
	DirAccess.remove_absolute(path)
	saved.free()
	loaded.free()
	# The options, in the whole scene, in the smallest window.
	var land := Homestead.start(7)
	land.arrive(SAM, Looks.clean({"name": SAM}))
	land.stand(SAM, Plot.START)
	land.take_changes()
	var was := [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = SAM
	Session.world = land
	var main: Main = load("res://view/main.tscn").instantiate()
	main.reads_command_line = false
	main.uses_router = false
	main.uses_discord = false
	main.moves_mouse = false
	main.settings_path = "user://test_view.cfg"
	await tree.process_frame
	tree.root.add_child(main)
	main.around.arrives = false
	main._on_joined(Plot.START, 0.0)
	var window := main.get_window()
	var size_was := window.size
	window.size = SMALLEST
	# With the UI as big as it goes, so the window is the least room every panel has to fit in.
	main.ui.steps = 20
	main.ui._fit()
	await tree.process_frame
	t.ok(absf(main.get_viewport_rect().size.y - UiSize.LEAST_ROOM.y) < 1.0, "the least room: %s" % main.get_viewport_rect().size)
	# As Esc opens it. (Pressing Esc itself asks a link whether friends could be here, and tests have none.)
	var night := NightBrightness.new()
	# With a Discord row too, that never reaches the real one.
	var discord := Discord.new()
	discord.opener = func(): return null
	main.add_child(discord)
	var menu := SettingsPanel.new({"music": main.around._music, "sounds": main._sounds, "radio": main._radios.volume, "all": main.all_volume, "night": night, "ui": main.ui, "discord": discord, "settings_path": "user://test_discord_view.cfg"})
	main.around.add_child(menu)
	menu.show_tab("Sound")
	await tree.process_frame
	await tree.process_frame
	t.ok(_words(menu).has("Radio"), "Settings has a Radio row: %s" % [_words(menu)])
	menu.show_tab("Online")
	await tree.process_frame
	t.ok(_words(menu).has("Discord"), "and a Discord row")
	var room := Rect2(Vector2.ZERO, main.get_viewport_rect().size)
	t.ok(room.encloses(menu.get_global_rect()), "Settings fits: %s in %s" % [menu.get_global_rect(), room])
	menu.show_tab("Controls")
	await tree.process_frame
	await tree.process_frame
	t.ok(room.encloses(menu.get_global_rect()), "the keys fit: %s in %s" % [menu.get_global_rect(), room])
	t.ok(menu.controls() != null and Keys.tip("use_facing").contains("radio"), "F mentions a radio")
	menu.queue_free()
	var button: MusicButton = main._music_button
	t.ok(not button.visible, "in game there's no corner note: Esc has the volumes")
	Session.me = ""
	await tree.process_frame
	t.ok(button.visible, "on the menu it's back")
	t.ok(not button._row.visible, "shut")
	button._toggle()
	await tree.process_frame
	await tree.process_frame
	t.ok(_words(button).has("Radio"), "the corner note has a Radio row: %s" % [_words(button)])
	t.ok(room.encloses(button._row.get_global_rect()), "and fits: %s" % button._row.get_global_rect())
	# Left open on the menu, it comes back shut after a game.
	Session.me = SAM
	await tree.process_frame
	t.ok(not button.visible, "hidden again in a game")
	Session.me = ""
	await tree.process_frame
	t.ok(button.visible and not button._row.visible, "and back on the menu, shut")
	window.size = size_was
	main.queue_free()
	await tree.process_frame
	night.free()
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]


func _words(under: Node) -> Array:
	var out := []
	for child in under.get_children():
		if child is PixelLabel:
			out.append(child.text)
		out += _words(child)
	return out
