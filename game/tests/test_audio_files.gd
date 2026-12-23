extends RefCounted

# The songs and sounds as open files, and what happens without them.

const NOWHERE := "user://no_audio_here"


func test_opens_the_real_files(t):
	var day := AudioFiles.open("res://music/day.ogg")
	t.ok(day != null and day.get_length() > 100.0, "a song")
	t.eq(day.resource_path, "res://music/day.ogg", "it knows which it is")
	t.ok(AudioFiles.open("res://music/day.ogg") == day, "the same one again, so a radio can stay in step")
	t.eq(AudioFiles.missing(), [], "all there")


# The build copies whole folders, so nothing may be in them that the game doesn't play.
func test_the_folders_hold_just_what_is_played(t):
	var there := []
	for folder in ["res://music", "res://sounds"]:
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".ogg"):
				there.append(folder.path_join(file))
	var wanted := Music.files() + Sounds.files()
	there.sort()
	wanted.sort()
	t.eq(there, wanted, "")


func test_without_them_the_game_is_silent(t):
	var tree: SceneTree = Engine.get_main_loop()
	# The first test of a run starts before the window's in the tree.
	await tree.process_frame
	var was := AudioFiles.folder
	AudioFiles.folder = ProjectSettings.globalize_path(NOWHERE)
	t.eq(AudioFiles.missing().size(), Music.files().size() + Sounds.files().size(), "all missing")
	t.eq(AudioFiles.open("res://sounds/bell-1.ogg"), null, "")
	var sounds := Sounds.new()
	tree.root.add_child(sounds)
	sounds.play("bell")
	sounds.keep("here", "wind", 1.0)
	t.eq(sounds.sounding(), ["here"], "going round, silently")
	var music := Music.new()
	tree.root.add_child(music)
	for song in Music.SONGS:
		music.play(song)
		music.step(0.1)
		t.ok(music.current_stream() != null, song)
		t.ok(Music.song_stream(song) == Music.song_stream(song), "%s: the same silence, or a radio would start it over and over" % song)
	var view := TitleView.new()
	var title := TitleScreen.new(view, false)
	tree.root.add_child(view)
	tree.root.add_child(title)
	t.ok(title.silent != null, "the title says so")
	for each in [title, view, music, sounds]:
		each.free()
	AudioFiles.folder = was


func test_a_file_that_is_not_a_song(t):
	var was := AudioFiles.folder
	AudioFiles.folder = ProjectSettings.globalize_path("user://bad_audio")
	DirAccess.make_dir_recursive_absolute(AudioFiles.folder.path_join("sounds"))
	var path := AudioFiles.path_of("res://sounds/cloth-1.ogg")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("not a song")
	file.close()
	t.expect_error("Ogg Vorbis decoding failed")
	t.eq(AudioFiles.open("res://sounds/cloth-1.ogg"), null, "")
	t.ok("res://sounds/cloth-1.ogg" in AudioFiles.missing(), "counted as missing")
	DirAccess.remove_absolute(path)
	AudioFiles.folder = was
	AudioFiles._broken.clear()
