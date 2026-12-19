extends "res://tests/helper.gd"

# Join from Discord, while playing.


# A code for this PC, so nothing here ever reaches anywhere else.
func _code() -> String:
	return JoinCode.make("127.0.0.1", 24997, "a1b2c3d4e5")

# Session.folder, a folder of its own while each test runs, so no characters file lands anywhere else.
var _folder := ""


# A whole game, with these characters made in a folder of its own, the first played as.
func _begin(tree: SceneTree, characters := [JO]) -> Array:
	_folder = "user://test_discord_join_%d_%d/" % [OS.get_process_id(), Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(_folder)
	for name: String in characters:
		Characters.add(_folder, name, Looks.surprise("female"))
	var land := Homestead.start(7)
	land.arrive(SAM, Looks.clean({"name": SAM}))
	land.stand(SAM, Plot.START)
	for id in land.state.builds.keys():
		land.change({"do": "build", "id": id, "build": null})
	land.state.wanted.clear()
	for cell in land.state.wild.keys():
		if Vector2(cell).distance_to(Plot.START) < 8.0:
			land.change({"do": "wild", "cell": cell, "what": ""})
	land.set_person(SAM, {"bar": [{"item": "wood", "count": 12}, {"item": "stone", "count": 4}] + Bag.empty(Things.BAR - 2), "pack": [{"item": "gravel", "count": 3}, {"item": "day_pack", "count": 1}] + Bag.empty(6)})
	land.take_changes()
	var was := [Session.state, Session.me, Session.world, Session.folder]
	Session.folder = _folder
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
	main.get_window().size = Vector2i(1280, 720)
	await tree.process_frame
	await tree.process_frame
	return [land, main, was]


func _end(tree: SceneTree, main: Main, was: Array) -> void:
	main.close_panel()
	main.queue_free()
	await tree.process_frame
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]
	Session.folder = was[3]
	for file in DirAccess.get_files_at(_folder):
		DirAccess.remove_absolute(_folder + file)
	DirAccess.remove_absolute(_folder)
	Characters._played_in_memory.erase(_folder)
	CharactersScreen._said_lost.erase(_folder)
	Characters._lost.erase(_folder)


func _tell(land: Homestead) -> void:
	for change in land.take_changes():
		Session.changed.emit(change)


func test_asks_before_leaving_and_waits_for_loading(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var around := main.around
	main.loading.show()
	around.on_discord_join(_code())
	await tree.process_frame
	t.ok(not around.notice.visible, "not while loading")
	main.loading.hide()
	await tree.process_frame
	await tree.process_frame
	t.ok(around.notice.visible, "then it asks")
	t.eq(around.notice._text.text, Around.LEAVE_TO_JOIN)
	around.notice.hide()
	land.arrive(JO, Looks.clean({"name": JO}))
	land.stand(JO, Plot.START + Vector2(2, 0))
	around.on_discord_join(_code())
	await tree.process_frame
	t.eq(around.notice._text.text, Around.LEAVE_TO_JOIN + Around.CLOSES_FOR_ALL, "a host with friends here is told it closes for them")
	around.notice.hide()
	t.eq(around.discord_now().where, "solo", "a game nobody can join")
	await _end(tree, main, started[2])


func test_the_switch_turns_discord_off_and_is_kept(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var main: Main = started[1]
	var path := "user://test_discord_switch.cfg"
	DirAccess.remove_absolute(path)
	ViewSettings.save_turn(2, path)
	var discord := Discord.new()
	discord.opener = func(): return null
	main.add_child(discord)
	var menu := SettingsPanel.new({"music": main.around._music, "sounds": main._sounds, "radio": main._radios.volume, "all": main.all_volume, "night": NightBrightness.new(), "ui": main.ui, "discord": discord, "settings_path": path})
	main.around.add_child(menu)
	menu.show_tab("Online")
	await tree.process_frame
	var switch: ChunkyButton = menu.find_children("*", "ChunkyButton", true, false).filter(func(button): return button.parts == [{"words": "Shown"}])[0]
	switch.pressed.emit()
	t.eq([discord.is_on(), switch.parts, ViewSettings.load_discord(path)], [false, [{"words": "Hidden"}], false])
	t.eq(ViewSettings.load_turn(path), 2, "the turn's still kept")
	switch.pressed.emit()
	t.eq([discord.is_on(), ViewSettings.load_discord(path)], [true, true])
	menu.queue_free()
	discord.queue_free()
	DirAccess.remove_absolute(path)
	await _end(tree, main, started[2])


func test_joins_from_the_menus(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var main: Main = started[1]
	var around := main.around
	around.open_way(Opening.COOP)
	await tree.process_frame
	around.on_discord_join("nonsense")
	await tree.process_frame
	t.eq([around.notice.visible, around.notice._text.text], [true, Around.BAD_DISCORD_JOIN], "a bad code says so")
	around.notice.hide()
	around.on_discord_join(_code())
	t.eq(main.loading._words, "Finding your friends", "straight in")
	var jo := Characters.playing(Characters.read(_folder))
	t.eq([around._asked_look, around._asked_token], [Characters.look_of(jo), jo.token], "as the character played as")
	main.loading.hide()
	around.notice.hide()
	await _end(tree, main, started[2])


# With nobody to play as yet, the maker comes first, and its Join goes straight in with the code, as the one just made.
func test_discord_join_with_no_character(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree, [])
	var main: Main = started[1]
	var around := main.around
	around.open()
	await tree.process_frame
	around.on_discord_join(_code())
	await tree.process_frame
	t.eq([around.notice._text.text, around.showing], [Around.NAME_FIRST, "characters"], "the maker first")
	t.eq(around._waiting_join, {"from": "discord", "code": JoinCode.tidy(_code())}, "the code waits in Around")
	around.notice.hide()
	var screen: CharactersScreen = around.screen
	t.ok(screen._makes_first and screen._creator != null, "in the maker")
	t.ok(screen._done.parts.any(func(part): return part.get("words") == "Join"), "its Done says Join")
	screen._name.text = "Jo"
	screen._done.pressed.emit()
	await tree.process_frame
	t.eq(main.loading._words, "Finding your friends", "straight in")
	var jo := Characters.playing(Characters.read(_folder))
	t.eq(jo.name, "Jo", "Jo was made")
	t.eq([around._asked_look, around._asked_token], [Characters.look_of(jo), jo.token], "as Jo")
	t.eq([around._way_in, around._steam_way], [JoinCode.tidy(_code()), {}], "with the code kept")
	t.eq(around._waiting_join, {}, "nothing waits any more")
	main.loading.hide()
	around.notice.hide()
	await _end(tree, main, started[2])


# A newer Join while the maker's open for one takes its place, with no second notice.
func test_a_newer_join_takes_the_waiting_ones_place(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree, [])
	var main: Main = started[1]
	var around := main.around
	around.open()
	await tree.process_frame
	around.on_discord_join(_code())
	await tree.process_frame
	around.notice.hide()
	var screen: CharactersScreen = around.screen
	var newer := JoinCode.make("127.0.0.1", 24998, "f6e7d8c9b0")
	around.on_discord_join(newer)
	await tree.process_frame
	t.eq([around.showing, around.screen, around.notice.visible], ["characters", screen, false], "the same maker, nothing asked")
	t.eq(around._waiting_join, {"from": "discord", "code": JoinCode.tidy(newer)}, "the newer code waits")
	screen._name.text = "Jo"
	screen._done.pressed.emit()
	await tree.process_frame
	t.eq(around._way_in, JoinCode.tidy(newer), "and it's the one joined")
	main.loading.hide()
	around.notice.hide()
	await _end(tree, main, started[2])
