extends "res://tests/helper.gd"

# New, Co-op and Load: who I'm playing as above the way in, with Change to the Characters screen and back. A whole game
# screen, with Session.folder a folder of its own so no characters or saves land anywhere else.

const SMALLEST := Vector2i(740, 620)
const LONG_NAME := "Maximilian Woods"
const FIRST_TIME_HERE := "First time here as Mia."

var _folder := ""
# Session as it was before the folder was changed: state, me, world, folder, my_token.
var _was := []


func _tree() -> SceneTree:
	return Engine.get_main_loop()


func _frames(count := 3) -> void:
	for i in count:
		await _tree().process_frame


# A folder of its own for Session, until _end.
func _use_folder() -> void:
	_folder = "user://test_opening_%d_%d/" % [OS.get_process_id(), Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(_folder)
	_was = [Session.state, Session.me, Session.world, Session.folder, Session.my_token]
	Session.folder = _folder


static func _remove_all(folder: String) -> void:
	for inside in DirAccess.get_directories_at(folder):
		_remove_all(folder + inside + "/")
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder + file)
	DirAccess.remove_absolute(folder)


# Everything in the folder goes, so the next part starts with nobody.
func _empty_folder() -> void:
	for file in DirAccess.get_files_at(_folder):
		DirAccess.remove_absolute(_folder + file)
	Characters._played_in_memory.erase(_folder)
	CharactersScreen._said_lost.erase(_folder)
	Characters._lost.erase(_folder)


# Made as the file makes them, each with a look of their own.
func _add(name: String, gender := "female", hair := "long", hat := "none") -> Dictionary:
	var look := Looks.surprise(gender)
	look.hair = hair
	look.hat = hat
	return Characters.add(_folder, name, look)


# One save with each of these in it, one after another, each wearing hat there.
func _save_with(characters: Array, hat := "straw") -> void:
	var save := {}
	for character: Dictionary in characters:
		var look := Characters.look_of(character)
		look.hat = hat
		Session.host(look, save, Session.PORT, false, character.token)
		Session.leave()
		save = Session.saves()[0]


# A whole game, as test_steam_join builds it, playing on the land until the menus are opened.
func _begin() -> Main:
	var land := Homestead.start(7)
	land.arrive(SAM, Looks.clean({"name": SAM}))
	land.stand(SAM, Plot.START)
	land.take_changes()
	Session.state = land.state
	Session.me = SAM
	Session.world = land
	var main: Main = load("res://view/main.tscn").instantiate()
	main.reads_command_line = false
	main.uses_router = false
	main.uses_discord = false
	main.uses_steam = false
	main.moves_mouse = false
	main.settings_path = "user://test_view.cfg"
	await _tree().process_frame
	_tree().root.add_child(main)
	main.around.arrives = false
	main._on_joined(Plot.START, 0.0)
	main.get_window().size = Vector2i(1280, 720)
	await _frames(2)
	return main


func _end(main: Main) -> void:
	main.around.notice.hide()
	main.loading.hide()
	Session.leave()
	main.close_panel()
	main.queue_free()
	await _tree().process_frame
	Session.state = _was[0]
	Session.me = _was[1]
	Session.world = _was[2]
	Session.folder = _was[3]
	Session.my_token = _was[4]
	Characters._played_in_memory.erase(_folder)
	CharactersScreen._said_lost.erase(_folder)
	Characters._lost.erase(_folder)
	_remove_all(_folder)


func _save_buttons(on: Control) -> Array:
	return on.find_children("*", "SaveButton", true, false)


func test_no_characters_makes_one_first(t):
	_use_folder()
	var main := await _begin()
	var around := main.around
	for way in [Opening.NEW, Opening.LOAD, Opening.COOP]:
		_empty_folder()
		around.open()
		await _frames()
		(around.screen as TitleScreen).chosen.emit(way)
		await _frames()
		t.eq(around.showing, "characters", "%s: the Characters screen" % way)
		var screen: CharactersScreen = around.screen
		t.ok(screen._makes_first and screen._creator != null, "%s: in the maker" % way)
		t.ok(screen._done.parts.any(func(part): return part.get("words") == "Done"), "%s: Done says Done" % way)
		screen._name.text = "Sam"
		screen._done.pressed.emit()
		await _frames()
		t.eq([around.showing, around._way], ["opening", way], "%s: Done goes on to that way" % way)
		t.ok(around.screen is Opening, "%s: its screen" % way)
		t.eq((around.screen as Opening).look().name, "Sam", "%s: playing as Sam" % way)
		t.eq(Session.my_token, Characters.playing(Characters.read(_folder)).token, "%s: and Session knows it" % way)
	for way in [Opening.NEW, Opening.LOAD, Opening.COOP]:
		_empty_folder()
		around.open()
		await _frames()
		(around.screen as TitleScreen).chosen.emit(way)
		await _frames()
		var screen: CharactersScreen = around.screen
		screen._name.text = "Jo"
		screen._cancel.pressed.emit()
		await _frames()
		t.eq(around.showing, "title", "%s: Cancel goes to the title" % way)
		t.eq(Characters.read(_folder).characters, [], "%s: nobody made" % way)
	await _end(main)


func test_the_characters_sign_opens_the_list(t):
	_use_folder()
	var sam := _add("Sam", "male", "buzz")
	var main := await _begin()
	var around := main.around
	around.open()
	await _frames()
	(around.screen as TitleScreen).characters_pressed.emit()
	await _frames()
	t.eq(around.showing, "characters", "the Characters screen")
	t.eq(around._way, Opening.COOP, "which isn't a way in")
	var screen: CharactersScreen = around.screen
	t.ok(not screen._makes_first and screen._creator == null, "the list")
	t.ok(main.stage.visible, "on the stage")
	screen._back.pressed.emit()
	await _frames()
	t.eq(around.showing, "title", "Back goes to the title")
	t.eq(Session.my_token, sam.token, "")
	await _end(main)


func test_change_keeps_what_was_typed(t):
	_use_folder()
	var sam := _add("Sam", "male", "buzz")
	var mia := _add("Mia", "female", "ponytail")
	var main := await _begin()
	var around := main.around
	around.open_way(Opening.COOP)
	await _frames()
	var opening: Opening = around.screen
	t.eq(opening.look(), Characters.look_of(sam), "playing as Sam")
	t.eq(main.stage.figure._look.hair, "buzz", "Sam stands there")
	opening._address.text = "12.3"
	opening._port.text = "999999"
	var typed := [opening.address(), opening.port()]
	opening.change_pressed.emit()
	await _frames()
	t.eq(around.showing, "characters", "Change opens the Characters screen")
	var screen: CharactersScreen = around.screen
	t.ok(not screen._makes_first, "the list")
	screen._rows[mia.id].pressed.emit()
	screen._play.pressed.emit()
	await _frames()
	t.eq([around.showing, around._way], ["opening", Opening.COOP], "back on Co-op")
	opening = around.screen
	t.eq([opening.address(), opening.port()], typed, "with what was typed still there")
	t.eq(opening.look(), Characters.look_of(mia), "playing as Mia")
	t.eq(main.stage.figure._look.hair, "ponytail", "and she stands there")
	t.eq(Session.my_token, mia.token, "Session knows")
	t.eq(around._typed, {}, "nothing's kept once it's back in the boxes")
	await _end(main)


func test_deleting_the_last_goes_to_the_title(t):
	_use_folder()
	var sam := _add("Sam", "male")
	var main := await _begin()
	var around := main.around
	around.open_way(Opening.COOP)
	await _frames()
	(around.screen as Opening).change_pressed.emit()
	await _frames()
	var screen: CharactersScreen = around.screen
	screen._remove(sam.id)
	await _frames()
	screen._back.pressed.emit()
	await _frames()
	t.eq(around.showing, "title", "nobody left, so the title")
	t.eq(around._typed, {}, "")
	await _end(main)


func test_load_shows_who_youd_be(t):
	_use_folder()
	var ann := _add("Ann", "female", "long", "none")
	var bob := _add("Bob", "male", "buzz", "cap")
	_save_with([ann], "straw")
	# Ann's body changes after she was there last.
	var changed := Characters.look_of(ann)
	changed.hair = "bun"
	Characters.change(_folder, ann.id, "Ann", changed)
	Characters.play_as(_folder, bob.id)
	var main := await _begin()
	var around := main.around
	around.open_way(Opening.LOAD)
	await _frames()
	var buttons := _save_buttons(around.screen)
	t.eq(buttons.size(), 1, "the one save")
	t.eq(buttons[0]._new_here, "New here.", "Bob's new there")
	t.ok(buttons[0]._fuller.contains("Ann's in this one"), "and Ann's in it, if there's room: %s" % buttons[0]._fuller)
	t.ok(buttons[0].tooltip_text.contains("Ann's in this one"), "and always on the tooltip: %s" % buttons[0].tooltip_text)
	buttons[0].pointed_at.emit()
	t.eq(main.stage.figure._look.hat, "cap", "Bob in his first outfit")
	t.eq(main.stage.figure._look.hair, "buzz", "")
	Characters.play_as(_folder, ann.id)
	around.open_way(Opening.LOAD)
	await _frames()
	buttons = _save_buttons(around.screen)
	t.eq([buttons[0]._new_here, buttons[0]._fuller], ["", ""], "Ann's been there")
	t.ok(not buttons[0].tooltip_text.contains("in this one"), "")
	buttons[0].pointed_at.emit()
	t.eq(main.stage.figure._look.hair, "bun", "her body as it is now")
	t.eq(main.stage.figure._look.hat, "straw", "with the hat the save kept")
	await _end(main)


# A deleted character can't be played, so the Load list never points at them: not Bob, nor this PC's first, which was his.
func test_new_here_never_names_the_deleted(t):
	_use_folder()
	var bob := _add("Bob", "male")
	var ann := _add("Ann", "female")
	t.eq(bob.token, Saves.token(_folder), "Bob has this PC's first token")
	_save_with([bob])
	Characters.remove(_folder, bob.id)
	Characters.play_as(_folder, ann.id)
	var main := await _begin()
	var around := main.around
	around.open_way(Opening.LOAD)
	await _frames()
	var button: SaveButton = _save_buttons(around.screen)[0]
	t.eq(button._new_here, "New here.", "Ann's new there")
	for words: String in [button.shown_new_here(), button._fuller, button.tooltip_text]:
		t.ok(not words.contains("in this one"), "nobody to switch to: %s" % words)
	await _end(main)


# A page of saves Mia's new to, with the longest everything, in the smallest window and the usual one at every UI size:
# the save's own line is always whole, "New here." goes first, and who else of mine is in it only if there's room. The
# rest is on the tooltip.
func test_new_here_never_cuts_the_save_line(t):
	_use_folder()
	var sam := _add(LONG_NAME, "male")
	var mia := _add("Mia", "female")
	# A page of them and more, so Newer and Older are there too.
	for n in Opening.MOST_SAVES + 1:
		_save_with([sam])
	var zone: int = Time.get_time_zone_from_system().bias
	var now := Time.get_unix_time_from_system()
	var midnight := floorf((now + zone * 60.0) / 86400.0) * 86400.0 - zone * 60.0
	var all := Session.saves()
	t.eq(all.size(), Opening.MOST_SAVES + 1, "")
	for n in all.size():
		var stored := Saves.read(all[n].path)
		stored.state.day = 999
		stored.state.money = 9999999
		stored.state.place_name = "Wwwwwwwwwwwwwwwwwwww"
		# Three days ago at 12:59 pm and just before: the longest way of saying when.
		stored.saved_at = midnight - 3 * 86400.0 + 12 * 3600.0 + (59 - n) * 60.0
		Saves.write(all[n].path, stored)
	var window := _tree().root
	var was := [window.content_scale_mode, window.content_scale_factor, window.size]
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	for window_size: Vector2i in [SMALLEST, Vector2i(1280, 720)]:
		window.size = window_size
		var scales := []
		for steps in range(-4, 9):
			var scale := UiSize.pixels(Vector2(window_size), steps)
			if not scales.any(func(was_scale): return is_equal_approx(was_scale, scale)):
				scales.append(scale)
		for scale: float in scales:
			window.content_scale_factor = scale
			var room := Rect2(Vector2.ZERO, Vector2(window_size) / scale)
			var at := "%s at %.2f" % [window_size, scale]
			var holder := Control.new()
			holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var stage := Stage.new()
			holder.add_child(stage)
			var screen := Opening.new(stage, Opening.LOAD, Remembered.read(_folder), Session.saves(), 0, mia, [sam.token, mia.token])
			holder.add_child(screen)
			window.add_child(holder)
			await _frames()
			t.eq(_save_buttons(screen).size(), Opening.MOST_SAVES, "a page of them")
			for button: SaveButton in _save_buttons(screen):
				t.ok(button._about.begins_with("Day 999, $9999999. ") and button._about.contains(", 12:5"), "the longest save line: %s" % button._about)
				t.ok(button.shown_new_here() in [Opening.NEW_HERE + ".", button._fuller], "%s: New here: %s" % [at, button.shown_new_here()])
				for line: String in [button.shown_new_here(), button._about]:
					t.ok(Brush.words_size(line, -1.0, SaveButton.SMALL).x <= button.about_room(), "%s: whole: %s" % [at, line])
				t.ok(button.tooltip_text.contains("%s's in this one" % LONG_NAME), "%s: who's in it, on the tooltip" % at)
			t.ok(room.encloses(screen._side.get_global_rect()), "%s: the list fits: %s in %s" % [at, screen._side.get_global_rect(), room.size])
			t.ok(screen._side.size.x <= room.size.x * 0.82, "%s: with room beside it: %s of %s" % [at, screen._side.size.x, room.size.x])
			# A save with a short line under it, as narrow as they come: the name only if it fits.
			for fuller: String in ["New here. Sam's in this one.", "New here. %s's in this one." % LONG_NAME]:
				var row := SaveButton.new("", "Day 1, $0. Just now", {}, false, Opening.NEW_HERE + ".", fuller)
				holder.add_child(row)
				await _frames(1)
				var shown := row.shown_new_here()
				t.ok(Brush.words_size(shown, -1.0, SaveButton.SMALL).x <= row.about_room(), "%s: %s fits" % [at, shown])
				var fits := Brush.words_size(fuller, -1.0, SaveButton.SMALL).x <= row.about_room()
				t.eq(shown, fuller if fits else Opening.NEW_HERE + ".", "%s: %s" % [at, fuller])
				if is_equal_approx(scale, 1.0) and fuller.contains("Sam'"):
					t.ok(fits, "%s: a short name fits" % at)
				row.free()
			holder.free()
	window.content_scale_mode = was[0]
	window.content_scale_factor = was[1]
	window.size = was[2]
	await _frames(1)
	Session.leave()
	Session.state = _was[0]
	Session.me = _was[1]
	Session.world = _was[2]
	Session.folder = _was[3]
	Session.my_token = _was[4]
	Characters._played_in_memory.erase(_folder)
	_remove_all(_folder)


# Renamed since, Ann is shown as she'll be there: with her new name, or as near as is free in that save.
func test_load_shows_the_name_youll_have(t):
	_use_folder()
	var ann := _add("Ann", "female", "long", "none")
	var bob := _add("Bob", "male", "buzz", "cap")
	_save_with([ann, bob])
	Characters.change(_folder, ann.id, "Annie", Characters.look_of(ann))
	Characters.play_as(_folder, ann.id)
	var main := await _begin()
	var around := main.around
	around.open_way(Opening.LOAD)
	await _frames()
	var save: Dictionary = Session.saves()[0]
	var opening: Opening = around.screen
	t.eq(opening.look_in(save).name, "Annie", "her new name")
	var button: SaveButton = _save_buttons(opening)[0]
	t.eq(button.tooltip_text, "With Annie, Bob", "")
	Characters.change(_folder, ann.id, "bob", Characters.look_of(ann))
	around.open_way(Opening.LOAD)
	await _frames()
	opening = around.screen
	t.eq(opening.look_in(save).name, "bob 2", "Bob's there already")
	t.eq(_save_buttons(opening)[0].tooltip_text, "With bob 2, Bob", "")
	Characters.change(_folder, ann.id, "Ann", Characters.look_of(ann))
	around.open_way(Opening.LOAD)
	await _frames()
	t.eq((around.screen as Opening).look_in(save).name, "Ann", "the same as before")
	await _end(main)


# Everyone hears who someone is now, except whoever it is, and nothing's left drawn under the old name.
func test_friends_hear_of_a_rename(t):
	_use_folder()
	var main := await _begin()
	main.folks._met[["Jo", SAM]] = 0.0
	main._overlay.say_over("Jo", "G'day")
	for change in [{"do": "renamed", "from": "Jo", "to": "Joanne"}, {"do": "renamed", "from": "Sammy", "to": SAM}]:
		Session.changed.emit(change)
	await _frames()
	t.eq(main.around.news.showing().filter(func(line): return line.contains(" now.")), ["Jo is Joanne now."], "not for my own")
	t.eq([main.folks._met.size(), main._overlay._sayings.has("Jo")], [0, false], "forgotten")
	await _end(main)


func test_hosting_sends_the_character(t):
	_use_folder()
	var sam := _add("Sam", "male", "buzz", "cap")
	var main := await _begin()
	var around := main.around
	around.open_way(Opening.NEW)
	await _frames()
	(around.screen as Opening).host_pressed.emit()
	t.eq(main.loading._words, "Growing the bush", "it starts loading")
	t.eq([around._asked_look, around._asked_token], [Characters.look_of(sam), sam.token], "as Sam, with his token")
	main.loading.hide()
	around._start(around._asked_look, {})
	await _frames()
	t.eq(Session.me, "Sam", "")
	var look: Dictionary = Session.state.people[Session.me].look
	var wanted := Characters.look_of(sam)
	for field: String in Looks.CHOICES:
		t.eq(look[field], wanted[field], "his %s" % field)
	t.eq(Session.tokens()[Session.me], sam.token, "his token")
	await _end(main)


func test_solo_save_with_two_of_mine_stays_closed(t):
	_use_folder()
	var ann := _add("Ann", "female")
	var bob := _add("Bob", "male")
	_save_with([ann, bob])
	var main := await _begin()
	var around := main.around
	for is_deleted in [false, true]:
		var which := "with Bob deleted" if is_deleted else "with Bob"
		if is_deleted:
			Characters.remove(_folder, bob.id)
			t.ok(bob.token in Characters.read(_folder).retired, "Bob's token is kept")
		Characters.play_as(_folder, ann.id)
		around.open_way(Opening.LOAD)
		await _frames()
		var save: Dictionary = Session.saves()[0]
		t.eq(save.tokens.size(), 2, "%s: both in the save" % which)
		(around.screen as Opening).carry_on_pressed.emit(save)
		main.loading.hide()
		around._start(around._asked_look, save)
		await _frames()
		t.eq([Session.is_host(), Session.is_open(), Session.me], [true, false, "Ann"], "%s: hosted closed, as Ann" % which)
		t.ok(not ConnectWords.NOT_OPEN in around.news.showing(), "%s: no word about friends" % which)
		t.eq(around._is_stuck, false, "%s: and it doesn't keep trying to open" % which)
	await _end(main)


func test_back_to_the_title_forgets_half_typing(t):
	_use_folder()
	_add("Sam", "male")
	Remembered.save(_folder, "203.0.113.5:24680", "", "")
	var main := await _begin()
	var around := main.around
	around.open_way(Opening.COOP)
	await _frames()
	var opening: Opening = around.screen
	var before := opening.address()
	t.eq(before, "203.0.113.5:24680", "")
	opening._address.text = "12.3"
	opening.change_pressed.emit()
	await _frames()
	(around.screen as CharactersScreen)._back.pressed.emit()
	await _frames()
	opening = around.screen
	t.eq(opening.address(), "12.3", "Back from Characters keeps it")
	opening.back_pressed.emit()
	await _frames()
	t.eq(around.showing, "title", "")
	around.open_way(Opening.COOP)
	await _frames()
	t.eq((around.screen as Opening).address(), before, "half an address doesn't come back")
	await _end(main)


# Whether these words are up anywhere on it.
func _shows(on: Node, text: String) -> bool:
	return on.find_children("*", "PixelLabel", true, false).any(func(label): return label.text == text and label.is_visible_in_tree())


# With no Join waiting, nothing's said about one.
func test_no_join_no_word(t):
	_use_folder()
	_add("Sam", "male")
	var main := await _begin()
	var around := main.around
	around.open()
	await _frames()
	(around.screen as TitleScreen).characters_pressed.emit()
	await _frames()
	var screen: CharactersScreen = around.screen
	t.ok(not _shows(screen, CharactersScreen.JOIN_WAITS), "not in the list")
	screen._change.pressed.emit()
	await _frames()
	t.ok(not _shows(screen, CharactersScreen.JOIN_WAITS_SHORT), "nor in the maker")
	await _end(main)


# A Discord code for this PC, so nothing here ever reaches anywhere else.
func _code() -> String:
	return JoinCode.make("127.0.0.1", 24997, "a1b2c3d4e5")


func test_join_waits_on_the_characters_screen(t):
	_use_folder()
	var sam := _add("Sam", "male")
	var mia := _add("Mia", "female")
	var main := await _begin()
	var around := main.around
	around.open()
	await _frames()
	(around.screen as TitleScreen).characters_pressed.emit()
	await _frames()
	var screen: CharactersScreen = around.screen
	around.on_discord_join(_code())
	await _frames()
	t.eq([around.showing, around.screen, around.notice.visible], ["characters", screen, false], "it waits in the list")
	t.eq(around._held_join, {"from": "discord", "text": _code()}, "held")
	t.ok(_shows(screen, CharactersScreen.JOIN_WAITS), "and says so")
	screen._change.pressed.emit()
	await _frames()
	t.ok(_shows(screen, CharactersScreen.JOIN_WAITS_SHORT), "in the maker too")
	screen._cancel.pressed.emit()
	await _frames()
	t.ok(_shows(screen, CharactersScreen.JOIN_WAITS), "and back in the list")
	screen._rows[mia.id].pressed.emit()
	screen._play.pressed.emit()
	await _frames()
	t.eq(main.loading._words, "Finding your friends", "Play as, then it joins")
	t.eq([around._asked_look, around._asked_token], [Characters.look_of(mia), mia.token], "as Mia, not %s" % sam.name)
	t.eq([around._held_join, around._way_in], [{}, JoinCode.tidy(_code())], "")
	await _end(main)


func test_cancel_drops_the_waiting_join(t):
	_use_folder()
	var main := await _begin()
	var around := main.around
	around.open()
	await _frames()
	around.on_discord_join(_code())
	await _frames()
	t.eq(around.showing, "characters", "the maker for the Join")
	t.ok(not around._waiting_join.is_empty(), "the Join waits")
	around.notice.hide()
	var screen: CharactersScreen = around.screen
	screen._name.text = "Jo"
	screen._cancel.pressed.emit()
	await _frames()
	t.eq(around.showing, "title", "Cancel goes to the title")
	t.eq(around._waiting_join, {}, "and the Join's dropped")
	t.eq(Characters.read(_folder).characters, [], "nobody made")
	t.ok(not main.loading.visible, "nothing joined")
	await _end(main)


# Joining, after the welcome: a word when the host made someone new for this character, only if there's another it could
# have been.
func test_first_time_here_is_said(t):
	_use_folder()
	var mia := _add("Mia", "female")
	var main := await _begin()
	var around := main.around
	Session.world.arrive("Mia", Looks.clean({"name": "Mia"}))
	# A joiner's: no world of its own.
	Session.world = null
	Session.me = "Mia"
	around._asked_look = Characters.look_of(mia)
	for count in [1, 2]:
		if count == 2:
			_add("Sam", "male")
		Session.is_new_here = true
		around.news.clear()
		around._on_joined(Plot.START, 0.0)
		t.eq(FIRST_TIME_HERE in around.news.showing(), count == 2, "%d characters: %s" % [count, around.news.showing()])
	Session.is_new_here = false
	around.news.clear()
	around._on_joined(Plot.START, 0.0)
	t.ok(not FIRST_TIME_HERE in around.news.showing(), "nothing when she's been here")
	await _end(main)


func test_not_friend_hints_at_other_characters(t):
	_use_folder()
	_add("Mia", "female")
	var main := await _begin()
	var around := main.around
	around._on_could_not_join(Session.NOT_FRIEND)
	t.eq(around.notice._text.text, ConnectWords.advice(Session.NOT_FRIEND, ""), "one character: as it was")
	around.notice.hide()
	_add("Sam", "male")
	around._on_could_not_join(Session.NOT_FRIEND)
	var words: String = around.notice._text.text
	t.ok(words.begins_with(ConnectWords.advice(Session.NOT_FRIEND, "")), words)
	t.ok(words.ends_with(" You might be known there as another of your characters."), words)
	await _end(main)


# New, Co-op and Load with the longest name, inside the smallest window at every size.
func test_fits_every_window(t):
	_use_folder()
	var character := Characters.add(_folder, LONG_NAME, Looks.surprise("male"))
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
		for way in [Opening.NEW, Opening.COOP, Opening.LOAD]:
			var holder := Control.new()
			holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var stage := Stage.new()
			holder.add_child(stage)
			var screen := Opening.new(stage, way, Remembered.read(_folder), [], 0, character, Characters.tokens(Characters.read(_folder)))
			holder.add_child(screen)
			window.add_child(holder)
			await _frames()
			t.ok(room.encloses(screen._side.get_global_rect()), "%s at %.2f: %s in %s" % [way, scale, screen._side.get_global_rect(), room.size])
			t.ok(screen._side.size.x <= room.size.x * 0.82, "room beside %s at %.2f: %s of %s" % [way, scale, screen._side.size.x, room.size.x])
			holder.free()
	window.content_scale_mode = was[0]
	window.content_scale_factor = was[1]
	window.size = was[2]
	await _frames(1)
	Session.folder = _was[3]
	Session.my_token = _was[4]
	_remove_all(_folder)
