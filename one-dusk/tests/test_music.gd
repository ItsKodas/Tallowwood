extends RefCounted

var tree: SceneTree = Engine.get_main_loop()
var _folder := "user://test_music_%d/" % OS.get_process_id()


func make() -> Music:
	DirAccess.make_dir_recursive_absolute(_folder)
	var music := Music.new()
	music.settings_path = _folder + "music.json"
	tree.root.add_child(music)
	await tree.process_frame
	return music

func finish(music: Music) -> void:
	music.free()
	DirAccess.remove_absolute(_folder + "music.json")
	DirAccess.remove_absolute(_folder)

func write(text: String) -> void:
	DirAccess.make_dir_recursive_absolute(_folder)
	var file := FileAccess.open(_folder + "music.json", FileAccess.WRITE)
	file.store_string(text)
	file.close()

# Runs the fade to its end.
func settle(music: Music) -> void:
	for i in 10:
		music.step(Music.FADE_SECONDS / 2.0)


func test_which_track_for_which_phase(t):
	t.eq(Music.track_for("prep"), "day", "prep")
	t.eq(Music.track_for("practice"), "day", "practice")
	t.eq(Music.track_for("dusk"), "dusk", "dusk")
	t.eq(Music.track_for("pause"), "night", "pause")
	t.eq(Music.track_for(""), "night", "no phase")
	t.eq(Music.track_for("something new"), "night", "unknown")

func test_every_track_has_its_file_and_loop_point(t):
	for name in Music.TRACKS:
		var stream: AudioStreamOggVorbis = load(Music.TRACKS[name].file)
		t.ok(stream != null, "%s loads" % name)
		t.ok(Music.TRACKS[name].loop_offset < stream.get_length(), "%s loops from inside itself" % name)
	t.near(Music.TRACKS.day.loop_offset, 116.540, "day")
	t.near(Music.TRACKS.dusk.loop_offset, 36.870, "dusk")
	t.near(Music.TRACKS.night.loop_offset, 69.420, "night")
	t.near(Music.TRACKS.menu.loop_offset, 60.610, "menu")

func test_the_menu_song_plays_before_any_view(t):
	var music := await make()
	t.eq(music.track, "menu", "menu")
	t.eq(music.sounding(), ["menu"], "only the menu song")
	var player: AudioStreamPlayer = music._voices[0].player
	t.ok(player.playing, "playing")
	t.ok(player.stream.loop, "loops")
	t.near(player.stream.loop_offset, 60.610, "loop point")
	finish(music)

func test_phase_changes_fade_from_one_track_to_the_next(t):
	var music := await make()
	settle(music)
	t.near(music.fade_of("menu"), 1.0, "the menu song is full")
	Session.state_changed.emit({"phase": "prep"})
	t.eq(music.track, "day", "day now")
	t.eq(music.sounding(), ["menu", "day"], "both while it fades")
	music.step(Music.FADE_SECONDS / 2.0)
	t.near(music.fade_of("day"), 0.5, "half in")
	t.near(music.fade_of("menu"), 0.0, "the menu song's fading part is not the live track")
	t.near(music._voices[0].fade, 0.5, "half out")
	music.step(Music.FADE_SECONDS / 2.0)
	t.eq(music.sounding(), ["day"], "the menu song is gone once silent")
	finish(music)

func test_the_same_track_does_not_start_again(t):
	var music := await make()
	Session.state_changed.emit({"phase": "prep"})
	var player = music._voices[-1].player
	Session.state_changed.emit({"phase": "practice"})
	Session.state_changed.emit({"phase": "prep"})
	t.eq(music.sounding(), ["menu", "day"], "no third player")
	t.ok(music._voices[-1].player == player, "same player")
	finish(music)

func test_changing_phase_in_the_middle_of_a_fade(t):
	var music := await make()
	settle(music)
	Session.state_changed.emit({"phase": "prep"})
	music.step(Music.FADE_SECONDS * 0.4)
	Session.state_changed.emit({"phase": "dusk"})
	t.eq(music.track, "dusk", "dusk")
	t.eq(music.sounding(), ["menu", "day", "dusk"], "all three for a moment")
	t.near(music._voices[1].fade, 0.4, "day starts fading out from where it was")
	music.step(Music.FADE_SECONDS * 0.2)
	t.near(music._voices[1].fade, 0.2, "day is quieter by the step")
	music.step(Music.FADE_SECONDS * 0.5)
	t.eq(music.sounding(), ["dusk"], "day and the menu song are gone once silent")
	settle(music)
	t.eq(music.sounding(), ["dusk"], "only dusk is left")
	t.near(music.fade_of("dusk"), 1.0, "and full")
	finish(music)

func test_coming_back_to_a_track_starts_it_from_the_beginning(t):
	var music := await make()
	Session.state_changed.emit({"phase": "prep"})
	settle(music)
	var first = music._voices[0].player
	Session.state_changed.emit({"phase": "pause"})
	Session.state_changed.emit({"phase": "prep"})
	var second = music._voices[-1].player
	t.ok(first != second, "a new player")
	t.ok(second.get_playback_position() < 0.5, "from the start")
	finish(music)

func test_joining_halfway_plays_the_right_track(t):
	var music := await make()
	Session.state_changed.emit({"phase": "dusk"})
	settle(music)
	t.eq(music.sounding(), ["dusk"], "dusk straight away")
	finish(music)

func test_joining_again_and_clearing_never_leave_two(t):
	var music := await make()
	Session.state_changed.emit({"phase": "dusk"})
	settle(music)
	Session.joined.emit("Sam", Vector2(7.0, 13.5), 0.0)
	Session.state_changed.emit({"phase": "dusk"})
	Session.joined.emit("Sam", Vector2(7.0, 13.5), 0.0)
	Session.state_changed.emit({"phase": "dusk"})
	settle(music)
	await tree.process_frame
	t.eq(music.sounding(), ["dusk"], "one track")
	t.eq(music.get_child_count(), 1, "one player")
	finish(music)

func test_the_volume_is_quiet_by_default(t):
	var music := await make()
	settle(music)
	var db: float = music._voices[0].player.volume_db
	t.ok(db < -9.0 and db > -20.0, "a background level, got %s" % db)
	finish(music)

func test_volume_and_mute_change_what_is_heard(t):
	var music := await make()
	settle(music)
	var player: AudioStreamPlayer = music._voices[0].player
	music.set_volume(1.0)
	t.near(player.volume_db, 0.0, "full")
	music.set_volume(0.0)
	t.eq(player.volume_db, Music.SILENT_DB, "zero is silent")
	music.set_volume(0.5)
	music.set_muted(true)
	t.eq(player.volume_db, Music.SILENT_DB, "muted is silent")
	t.near(music.volume, 0.5, "the slider keeps its place")
	Session.state_changed.emit({"phase": "prep"})
	music.step(1.0)
	t.eq(music._voices[1].player.volume_db, Music.SILENT_DB, "a new track stays muted")
	music.set_muted(false)
	t.ok(music._voices[1].player.volume_db > Music.SILENT_DB, "and comes back")
	music.set_volume(7.0)
	t.near(music.volume, 1.0, "too high is full")
	music.set_volume(-3.0)
	t.near(music.volume, 0.0, "too low is silent")
	finish(music)

func test_the_volume_is_remembered(t):
	var music := await make()
	music.set_volume(0.8)
	music.set_muted(true)
	music.save_settings()
	music.free()
	var again := await make()
	t.near(again.volume, 0.8, "volume")
	t.ok(again.muted, "mute")
	t.eq(again._voices[0].player.volume_db, Music.SILENT_DB, "silent from the start")
	finish(again)

func test_no_settings_file_means_the_defaults(t):
	var music := await make()
	t.near(music.volume, Music.DEFAULT_VOLUME, "volume")
	t.ok(not music.muted, "not muted")
	finish(music)

func test_a_broken_settings_file_means_the_defaults(t):
	for text in ["", "{", "not json at all", "[1, 2]", "42", "null", "{}",
			'{"volume": "loud", "muted": "yes"}', '{"volume": null, "muted": 1}',
			'{"volume": 1e999, "muted": false}', '{"volume": [0.2]}']:
		write(text)
		var music := await make()
		t.near(music.volume, Music.DEFAULT_VOLUME, "volume for %s" % text)
		t.ok(not music.muted, "not muted for %s" % text)
		finish(music)

func test_odd_numbers_in_the_file_are_pulled_into_range(t):
	write('{"volume": 5, "muted": true}')
	var music := await make()
	t.near(music.volume, 1.0, "too high")
	t.ok(music.muted, "muted")
	finish(music)
	write('{"volume": -2}')
	music = await make()
	t.near(music.volume, 0.0, "too low")
	finish(music)

func test_an_unwritable_settings_path_does_not_break_anything(t):
	var music := await make()
	music.settings_path = "user://no_such_folder_%d/deeper/music.json" % OS.get_process_id()
	music.set_volume(0.3)
	music.save_settings()
	t.near(music.volume, 0.3, "still works")
	finish(music)

func test_the_button_opens_and_works_the_music(t):
	var music := await make()
	var window := Control.new()
	window.size = Vector2(1280, 720)
	tree.root.add_child(window)
	var button := MusicButton.new(music)
	button.theme = PlainLook.theme()
	window.add_child(button)
	await tree.process_frame
	await tree.process_frame
	var slider: HSlider = button._row._slider
	t.ok(not button._row.visible, "closed to begin with")
	button._open.pressed.emit()
	t.ok(button._row.visible, "open")
	slider.value = 1.0
	t.near(music.volume, 1.0, "slider sets the volume")
	button._row._mute.button_pressed = true
	t.ok(music.muted, "mute sets mute")
	t.near(JSON.parse_string(FileAccess.get_file_as_string(music.settings_path)).volume, 1.0, "mute saved it")
	for control in [button._open, slider, button._row._mute]:
		t.eq(control.focus_mode, Control.FOCUS_NONE, "never takes focus")
	t.eq(button.mouse_filter, Control.MOUSE_FILTER_IGNORE, "the gap around is not in the way")
	t.near(button.get_global_rect().end.x, 1280.0 - MusicButton.MARGIN, "right edge")
	t.near(button.get_global_rect().position.y, MusicButton.MARGIN, "top edge")
	window.free()
	finish(music)

func test_the_button_does_not_take_wasd_or_e(t):
	var music := await make()
	var button := MusicButton.new(music)
	tree.root.add_child(button)
	await tree.process_frame
	for action in ["move_left", "move_right", "move_up", "move_down", "use"]:
		var press := InputEventAction.new()
		press.action = action
		press.pressed = true
		button.get_viewport().push_input(press)
		t.ok(not button.get_viewport().is_input_handled(), "%s goes on" % action)
	button.free()
	finish(music)

func test_the_game_has_one_music_and_one_button(t):
	var main: Main = load("res://view/main.tscn").instantiate()
	main.reads_command_line = false
	tree.root.add_child(main)
	await tree.process_frame
	var found := []
	var players := 0
	for child in main.get_children():
		if child is Music:
			found.append("music")
			players = child.get_child_count()
		elif child is MusicButton:
			found.append("button")
	t.eq(found, ["music", "button"], "one of each")
	Session.joined.emit("Sam", Vector2(7.0, 13.5), 0.0)
	Session.joined.emit("Sam", Vector2(7.0, 13.5), 0.0)
	await tree.process_frame
	t.eq(players, 1, "one track before")
	t.eq(main.get_children().filter(func(c): return c is Music)[0].get_child_count(), 1, "joining again leaves one track")
	main.free()
	Session.me = ""
