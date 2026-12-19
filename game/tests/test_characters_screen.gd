extends RefCounted

# The Characters screen: up to six, each to make, change, delete and play as, all beside the highway, in a folder of its own.

const SMALLEST := Vector2i(740, 620)

var _folder := ""


func _tree() -> SceneTree:
	return Engine.get_main_loop()


func _frames(count := 3) -> void:
	for i in count:
		await _tree().process_frame


func _make() -> String:
	_folder = "user://test_characters_screen_%d_%d/" % [OS.get_process_id(), Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(_folder)
	return _folder


func _remove() -> void:
	for file in DirAccess.get_files_at(_folder):
		DirAccess.remove_absolute(_folder + file)
	DirAccess.remove_absolute(_folder)
	Characters._played_in_memory.erase(_folder)
	CharactersScreen._said_lost.erase(_folder)
	Characters._lost.erase(_folder)


# Made as the file makes them, each with a look of their own.
func _add(name: String, gender := "female", hair := "long") -> Dictionary:
	var look := Looks.surprise(gender)
	look.hair = hair
	return Characters.add(_folder, name, look)


# Built on a stage, as Around builds it. asked keeps every question, as {words, choices}.
func _screen(makes_first := false, done_words := "Done") -> Dictionary:
	var holder := Control.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stage := Stage.new()
	holder.add_child(stage)
	var asked: Array = []
	var screen := CharactersScreen.new(stage, _folder, makes_first, done_words, func(words, choices, _esc): asked.append({"words": words, "choices": choices}))
	holder.add_child(screen)
	_tree().root.add_child(holder)
	return {"holder": holder, "stage": stage, "screen": screen, "asked": asked}


# Whether these words are up anywhere on it.
func _shows(on: Node, text: String) -> bool:
	return on.find_children("*", "PixelLabel", true, false).any(func(label): return label.text == text and label.is_visible_in_tree())


func _on_disk(name: String) -> Dictionary:
	for character: Dictionary in Characters.read(_folder).characters:
		if character.name == name:
			return character
	return {}


# The longest a name can be, in letters as wide as most names have.
const LONG_NAME := "Maximilian Woods"


# Six, the first with the longest name, in their own folder. newer makes it a file from a newer version.
func _six(newer := false) -> void:
	_make()
	var characters := []
	for n in Characters.MOST:
		characters.append({"id": "id%d" % n, "token": Saves.new_token(), "name": LONG_NAME if n == 0 else "Character %d" % n,
			"look": Looks.surprise("male" if n % 2 == 0 else "female")})
	Saves.write(_folder + Characters.FILE, {"format": 2 if newer else 1, "characters": characters, "playing": "id0", "retired": []})


func _damaged() -> void:
	_make()
	var file := FileAccess.open(_folder + Characters.FILE, FileAccess.WRITE)
	file.store_string("{ not whole")
	file.close()


# The list, the newer list, every page of the maker, and the maker with the lost line: all inside the window.
func test_fits_every_window(t):
	var window := _tree().root
	var was := [window.content_scale_mode, window.content_scale_factor, window.size]
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	window.size = SMALLEST
	var scales := []
	for steps in range(-4, 9):
		var scale := UiSize.pixels(Vector2(SMALLEST), steps)
		if not scales.any(func(was_scale): return is_equal_approx(was_scale, scale)):
			scales.append(scale)
	for scale: float in scales:
		window.content_scale_factor = scale
		var room := Rect2(Vector2.ZERO, Vector2(SMALLEST) / scale)
		for newer in [false, true]:
			_six(newer)
			var made := _screen()
			var screen: CharactersScreen = made.screen
			# With everything there can be: a Join waiting too.
			screen.join_waits = true
			await _frames()
			t.ok(_shows(screen, CharactersScreen.JOIN_WAITS), "the Join line at %.2f" % scale)
			var which := "the newer list" if newer else "the list"
			t.ok(room.encloses(screen._side.get_global_rect()), "%s at %.2f: %s in %s" % [which, scale, screen._side.get_global_rect(), room.size])
			t.ok(screen._side.size.x <= room.size.x * 0.82, "room beside %s at %.2f: %s of %s" % [which, scale, screen._side.size.x, room.size.x])
			for row in screen._rows.values():
				t.ok(room.encloses(row.get_global_rect()), "a row at %.2f: %s" % [scale, row.get_global_rect()])
			var longest: Variant = screen._rows["id0"]
			t.eq(Brush.trimmed(LONG_NAME, longest.name_room()), LONG_NAME, "the longest name isn't cut at %.2f" % scale)
			t.eq(longest.about, CharactersScreen.PLAYING_AS, "and is played as")
			if not newer:
				screen._change.pressed.emit()
				await _frames()
				for page: String in screen._creator._pages:
					screen._creator.show_page(page)
					await _frames(2)
					t.ok(room.encloses(screen._side.get_global_rect()), "the maker on %s at %.2f: %s in %s" % [page, scale, screen._side.get_global_rect(), room.size])
					t.ok(room.encloses(screen._done.get_global_rect()), "Done on %s at %.2f" % [page, scale])
					t.ok(room.encloses(screen._join_line.get_global_rect()), "the Join line on %s at %.2f" % [page, scale])
			made.holder.free()
			_remove()
		_damaged()
		var made := _screen(true, "Join")
		made.screen.join_waits = true
		await _frames()
		t.ok(_shows(made.screen, CharactersScreen.LOST), "the lost line at %.2f" % scale)
		t.ok(_shows(made.screen, CharactersScreen.JOIN_WAITS_SHORT), "and the Join line at %.2f" % scale)
		t.ok(room.encloses(made.screen._side.get_global_rect()), "the maker beside the lost line at %.2f: %s in %s" % [scale, made.screen._side.get_global_rect(), room.size])
		made.holder.free()
		_remove()
	window.content_scale_mode = was[0]
	window.content_scale_factor = was[1]
	window.size = was[2]
	await _frames(1)


func test_rows_say_who_is_played(t):
	_make()
	var sam := _add("Sam", "male", "buzz")
	var mia := _add("Mia", "female", "ponytail")
	var made := _screen()
	var screen: CharactersScreen = made.screen
	await _frames()
	t.eq(screen._rows.size(), 2, "a row each")
	t.eq(screen._rows[sam.id].about, CharactersScreen.PLAYING_AS, "Sam is played as")
	t.eq(screen._rows[mia.id].about, "", "Mia isn't")
	t.eq(CharactersScreen.PLAYING_AS, "Playing as", "the words")
	t.eq(made.stage.figure._look.hair, "buzz", "Sam stands there first")
	screen._rows[mia.id].mouse_entered.emit()
	var mine := Characters.look_of(mia)
	for field: String in Looks.CHOICES:
		t.eq(made.stage.figure._look[field], mine[field], "pointing at Mia wears her %s" % field)
	screen._rows[mia.id].mouse_exited.emit()
	t.eq(made.stage.figure._look.hair, "buzz", "and Sam again after")
	made.holder.free()
	_remove()


func test_new_character_is_saved_on_done(t):
	_make()
	_add("Sam", "male")
	var made := _screen()
	var screen: CharactersScreen = made.screen
	await _frames()
	screen._new_button.pressed.emit()
	await _frames()
	t.ok(screen._creator != null and screen._creator.is_inside_tree(), "the maker is open")
	t.eq(screen._name.text, "", "with no name yet")
	screen._name.text = "Mia"
	screen._done.pressed.emit()
	await _frames()
	t.eq(_on_disk("Mia").name, "Mia", "Mia is in the file")
	t.eq(Characters.read(_folder).characters.size(), 2, "beside Sam")
	t.ok(screen._creator == null, "back to the list")
	t.eq(screen._rows.size(), 2, "with a row for Mia")
	made.holder.free()
	for n in Characters.MOST - 2:
		_add("More %d" % n)
	made = _screen()
	await _frames()
	t.ok(made.screen._new_button == null, "no New with six")
	made.holder.free()
	_remove()


func test_done_needs_a_name(t):
	_make()
	var made := _screen()
	var screen: CharactersScreen = made.screen
	await _frames()
	screen._new_button.pressed.emit()
	await _frames()
	screen._name.text = "  "
	screen._done.pressed.emit()
	await _frames()
	t.ok(screen._creator != null and screen._creator.is_inside_tree(), "the maker stays open")
	t.eq(made.asked.back().words if not made.asked.is_empty() else "", "Choose a name first", "and asks for a name")
	t.eq(Characters.read(_folder).characters, [], "nobody was made")
	made.holder.free()
	_remove()


func test_change_and_cancel(t):
	_make()
	var mia := _add("Mia", "female", "long")
	var made := _screen()
	var screen: CharactersScreen = made.screen
	await _frames()
	screen._change.pressed.emit()
	await _frames()
	t.eq(screen._name.text, "Mia", "her name is there")
	t.eq(screen._creator.look.hair, "long", "and her look")
	screen._creator._buttons.hair.buzz.pressed.emit()
	screen._cancel.pressed.emit()
	await _frames()
	t.eq(_on_disk("Mia").look.hair, "long", "Cancel leaves her as she was")
	t.ok(screen._creator == null, "back to the list")
	t.eq(made.stage.figure._look.hair, "long", "and she stands there as she was")
	screen._change.pressed.emit()
	await _frames()
	screen._creator._buttons.hair.buzz.pressed.emit()
	screen._name.text = "Mya"
	screen._done.pressed.emit()
	await _frames()
	t.eq(_on_disk("Mya").look.get("hair"), "buzz", "Done changes her")
	t.eq(_on_disk("Mya").id, mia.id, "the same character")
	t.eq(Characters.read(_folder).characters.size(), 1, "and nobody new")
	made.holder.free()
	_remove()


func test_delete_asks_first(t):
	_make()
	var mia := _add("Mia", "female")
	var bob := _add("Bob", "male")
	var made := _screen()
	var screen: CharactersScreen = made.screen
	await _frames()
	screen._rows[mia.id].pressed.emit()
	screen._delete.pressed.emit()
	t.eq(made.asked.size(), 1, "asks first")
	t.eq(made.asked[0].words, "Delete Mia? Mia stays in the saves she's played, but you can't play her there again.", "the words")
	t.eq(Characters.read(_folder).characters.size(), 2, "nobody gone yet")
	made.asked[0].choices["Delete"].call()
	await _frames()
	t.eq(_on_disk("Mia"), {}, "Delete takes her away")
	t.eq(Characters.read(_folder).playing, bob.id, "Bob is played as now")
	t.eq(screen._rows.keys(), [bob.id], "only Bob's row is left")
	screen._rows[bob.id].pressed.emit()
	screen._delete.pressed.emit()
	t.eq(made.asked[1].words, "Delete Bob? Bob stays in the saves he's played, but you can't play him there again.", "he")
	made.asked[1].choices.values()[0].call()
	t.eq(_on_disk("Bob").name, "Bob", "the first choice keeps him")
	made.asked[1].choices["Delete"].call()
	await _frames()
	t.eq(Characters.read(_folder).characters, [], "the last can go too")
	t.ok(screen._new_button != null, "and New is still there")
	t.ok(screen._play.disabled, "with nobody to play as")
	made.holder.free()
	_remove()


func test_makes_first_mode(t):
	_make()
	var made := _screen(true, "Join")
	var screen: CharactersScreen = made.screen
	var heard := {"made": 0, "cancelled": 0, "left": 0}
	screen.made.connect(func(): heard.made += 1)
	screen.cancelled.connect(func(): heard.cancelled += 1)
	screen.left.connect(func(_played): heard.left += 1)
	await _frames()
	t.ok(screen._creator != null and screen._creator.is_inside_tree(), "the maker straight away")
	t.ok(screen._done.parts.any(func(part): return part.get("words") == "Join"), "Done says Join")
	screen._name.text = "Mia"
	screen._done.pressed.emit()
	await _frames()
	t.eq(heard.made, 1, "made")
	t.eq(Characters.playing(Characters.read(_folder)).get("name"), "Mia", "Mia is played as")
	made.holder.free()
	_add("Sam", "male")
	made = _screen(true, "Done")
	screen = made.screen
	screen.made.connect(func(): heard.made += 1)
	screen.cancelled.connect(func(): heard.cancelled += 1)
	await _frames()
	t.ok(screen._done.parts.any(func(part): return part.get("words") == "Done"), "Done says Done")
	screen._name.text = "Jo"
	screen._cancel.pressed.emit()
	t.eq(heard.cancelled, 1, "cancelled")
	t.eq(heard.made, 1, "not made")
	t.eq(_on_disk("Jo"), {}, "Jo wasn't made")
	t.eq(heard.left, 0, "never left the list")
	made.holder.free()
	_remove()


func test_newer_file_only_plays(t):
	_make()
	var one := {"id": "aaaa1111", "token": Saves.new_token(), "name": "Sam", "look": Looks.clean({"gender": "male"})}
	var two := {"id": "bbbb2222", "token": Saves.new_token(), "name": "Mia", "look": Looks.clean({"gender": "female"})}
	Saves.write(_folder + Characters.FILE, {"format": 2, "characters": [one, two], "playing": one.id, "retired": []})
	var made := _screen()
	var screen: CharactersScreen = made.screen
	var played := []
	screen.left.connect(func(was_played): played.append(was_played))
	await _frames()
	t.ok(_shows(screen, "These characters were made by a newer version."), "says why")
	t.ok(screen._new_button == null, "no New")
	t.ok(screen._change == null, "no Change")
	t.ok(screen._delete == null, "no Delete")
	screen._rows[two.id].pressed.emit()
	screen._play.pressed.emit()
	t.eq(played, [true], "Play as still works")
	t.eq(Characters.read(_folder).playing, two.id, "Mia, for now")
	t.eq(int(Saves.read(_folder + Characters.FILE).format), 2, "the file is as it was")
	made.holder.free()
	_remove()


func test_lost_characters_are_said_once(t):
	_damaged()
	var made := _screen()
	await _frames()
	t.ok(Characters.read(_folder).lost, "they were lost")
	t.ok(_shows(made.screen, "Some characters couldn't be read."), "said the first time")
	made.holder.free()
	made = _screen()
	await _frames()
	t.ok(not _shows(made.screen, "Some characters couldn't be read."), "not the second")
	made.holder.free()
	_remove()


func test_play_as_and_back(t):
	_make()
	var sam := _add("Sam", "male")
	var mia := _add("Mia", "female")
	var made := _screen()
	var screen: CharactersScreen = made.screen
	var played := []
	screen.left.connect(func(was_played): played.append(was_played))
	await _frames()
	screen._rows[mia.id].pressed.emit()
	t.eq(Characters.read(_folder).playing, sam.id, "choosing isn't playing")
	screen._play.pressed.emit()
	t.eq(Characters.read(_folder).playing, mia.id, "Play as plays her")
	screen._back.pressed.emit()
	t.eq(played, [true, false], "Play as, then Back")
	made.holder.free()
	_remove()


func test_esc_cancels_then_goes_back(t):
	_make()
	var sam := _add("Sam", "male", "buzz")
	var made := _screen()
	var screen: CharactersScreen = made.screen
	var played := []
	screen.left.connect(func(was_played): played.append(was_played))
	await _frames()
	screen._change.pressed.emit()
	await _frames()
	screen._creator._buttons.hair.curly.pressed.emit()
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	screen._input(esc)
	await _frames()
	t.ok(screen._creator == null, "Esc in the maker is Cancel")
	t.eq(Characters.read(_folder).characters[0].look.hair, "buzz", "and changes nothing")
	t.eq(played, [], "still here")
	screen._input(esc)
	t.eq(played, [false], "Esc in the list is Back")
	t.eq(Characters.read(_folder).playing, sam.id, "Back plays nobody new")
	made.holder.free()
	_remove()


# Someone who's played before, with both files damaged: the title rebuilds slot 1 from the cfg and writes it before the
# screen opens, and the screen still says some were lost, once.
func test_lost_characters_are_said_after_a_rebuild(t):
	_damaged()
	var file := ConfigFile.new()
	file.set_value(Remembered.PART, "name", "Koda")
	file.set_value(Remembered.PART, "hair", "bun")
	file.save(_folder + Remembered.FILE)
	var old := FileAccess.open(_folder + Characters.FILE + Characters.OLD, FileAccess.WRITE)
	old.store_string("not whole either")
	old.close()
	# As the title reads it, with the saves.
	t.eq(Characters.read(_folder, func(): return []).characters.size(), 1, "slot 1 rebuilt")
	var made := _screen()
	await _frames()
	t.eq(made.screen._rows.size(), 1, "the list, with Koda")
	t.ok(_shows(made.screen, CharactersScreen.LOST), "says some were lost")
	made.holder.free()
	t.ok(not Characters.read(_folder).lost, "said, so not again")
	made = _screen()
	await _frames()
	t.ok(not _shows(made.screen, CharactersScreen.LOST), "not the second time")
	made.holder.free()
	_remove()


# Both files damaged and nobody left, so it opens straight into the maker: it's said there, once.
func test_lost_characters_are_said_in_the_maker(t):
	_damaged()
	var made := _screen(true, "Join")
	await _frames()
	t.ok(made.screen._creator != null, "the maker")
	t.ok(_shows(made.screen, "Some characters couldn't be read."), "says it beside Done")
	made.holder.free()
	made = _screen(true, "Join")
	await _frames()
	t.ok(not _shows(made.screen, "Some characters couldn't be read."), "not the second time")
	made.holder.free()
	_remove()


# Made, but who's played as couldn't be kept: Done again keeps trying, and never makes them twice.
func test_done_again_never_makes_two(t):
	_make()
	# A folder where characters.old should go, so copying the file there before a write fails.
	DirAccess.make_dir_absolute(_folder + Characters.FILE + Characters.OLD)
	t.expect_error("Failed to open")
	var made := _screen(true, "Join")
	var screen: CharactersScreen = made.screen
	var heard := []
	screen.made.connect(func(): heard.append("made"))
	await _frames()
	screen._name.text = "Mia"
	screen._done.pressed.emit()
	t.eq(made.asked.back().words if not made.asked.is_empty() else "", CharactersScreen.CANT_SAVE, "says it couldn't save")
	t.eq(heard, [], "not made yet")
	t.ok(screen._creator != null, "the maker stays")
	screen._done.pressed.emit()
	t.eq(Characters.read(_folder).characters.size(), 1, "Done again doesn't make her twice")
	DirAccess.remove_absolute(_folder + Characters.FILE + Characters.OLD)
	screen._done.pressed.emit()
	t.eq(heard, ["made"], "made once it can be kept")
	var data := Characters.read(_folder)
	t.eq(data.characters.size(), 1, "still only one")
	t.eq(Characters.playing(data).get("name"), "Mia", "and she's played as")
	made.holder.free()
	_remove()
