extends "res://tests/helper.gd"

# Steam: what the game tells it, and Join from it.

const FAKE := preload("res://tests/fake_steam.gd")


const PARTY := "0123456789abcdef"

# Session.folder, a folder of its own while each test runs, so no characters file lands anywhere else.
var _folder := ""


func _connect(host := 765) -> String:
	return SteamWire.connect_for(str(host), PARTY)


func _steam(main: Main) -> Array:
	var api := FAKE.new()
	var app := SteamApp.new()
	app.start(api)
	main.steam = app
	main.add_child(app)
	return [app, api]

# A whole game, with these characters made in a folder of its own, the first played as.
func _begin(tree: SceneTree, characters := [JO]) -> Array:
	_folder = "user://test_steam_join_%d_%d/" % [OS.get_process_id(), Time.get_ticks_usec()]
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
	var was := [Session.state, Session.me, Session.world, Session.folder, Session.my_token]
	Session.folder = _folder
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
	Session.my_token = was[4]
	for file in DirAccess.get_files_at(_folder):
		DirAccess.remove_absolute(_folder + file)
	DirAccess.remove_absolute(_folder)
	Characters._played_in_memory.erase(_folder)
	CharactersScreen._said_lost.erase(_folder)
	Characters._lost.erase(_folder)


func _tell(land: Homestead) -> void:
	for change in land.take_changes():
		Session.changed.emit(change)




func test_the_game_tells_steam_what_im_doing(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var main: Main = started[1]
	var api = _steam(main)[1]
	await tree.create_timer(Around.DISCORD_SECONDS * 1.5).timeout
	var shown := {}
	for call in api.calls_to("setRichPresence"):
		shown[call[1]] = call[2]
	t.eq([shown.get("steam_display"), shown.get("connect")], ["#Solo", ""], "playing alone, nobody can join")
	var now := main.around.steam_now()
	var discord := main.around.discord_now()
	t.eq(now.steam_host, Session.steam_host())
	now.erase("steam_host")
	t.eq(now, discord, "the same states as Discord")
	await _end(tree, main, started[2])


func _frames(tree: SceneTree, count := 4) -> void:
	for i in count:
		await tree.process_frame


# Loading never finishes without a screen to draw on, so tests see it start, then do what it does last.
func _loaded(tree: SceneTree, main: Main) -> void:
	await tree.process_frame
	main.loading.hide()
	main.around._try_to_join()
	await tree.process_frame


func test_steam_join_from_the_menus(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var main: Main = started[1]
	var around := main.around
	around.open_way(Opening.COOP)
	await tree.process_frame
	var jo := Characters.playing(Characters.read(_folder))
	around.on_steam_join(_connect())
	t.eq(main.loading._words, "Finding your friends", "it starts loading")
	t.eq([around._asked_look, around._asked_token], [Characters.look_of(jo), jo.token], "as the character played as")
	await _loaded(tree, main)
	t.eq(around._steam_way, {"host": 765, "party": PARTY}, "straight in, by Steam")
	t.eq(around.notice._text.text, ConnectWords.advice(Session.CANT_REACH, "", true), "Steam's own words when it can't get through")
	around.notice.hide()
	around._try_to_join()
	await _frames(tree)
	t.eq(around.notice._text.text, ConnectWords.advice(Session.CANT_REACH, "", true), "Try again goes by Steam again")
	around.notice.hide()
	around.open_way(Opening.COOP)
	t.eq(around._steam_way, {}, "Back forgets it")
	await _end(tree, main, started[2])


func test_steam_join_asks_before_leaving_and_waits_for_loading(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var around := main.around
	main.loading.show()
	around.on_steam_join(_connect())
	await tree.process_frame
	t.ok(not around.notice.visible, "not while loading")
	main.loading.hide()
	await _frames(tree, 2)
	t.eq([around.notice.visible, around.notice._text.text], [true, Around.LEAVE_TO_JOIN])
	around.notice.hide()
	land.arrive(JO, Looks.clean({"name": JO}))
	land.stand(JO, Plot.START + Vector2(2, 0))
	around.on_steam_join(_connect())
	await tree.process_frame
	t.eq(around.notice._text.text, Around.LEAVE_TO_JOIN + Around.CLOSES_FOR_ALL, "a host with friends here is told it closes for them")
	around.notice.hide()
	await _end(tree, main, started[2])


# With nobody to play as yet, the maker comes first, and its Join goes straight in by Steam as the one just made.
func test_steam_join_with_no_character(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree, [])
	var main: Main = started[1]
	var around := main.around
	around.open()
	await tree.process_frame
	around.on_steam_join(_connect())
	await tree.process_frame
	t.eq([around.notice._text.text, around.showing], [Around.NAME_FIRST, "characters"], "the maker first")
	t.eq(Around.NAME_FIRST, "Make your character, then press Join.", "")
	t.eq(around._waiting_join, {"from": "steam", "way": {"host": 765, "party": PARTY}}, "the Join waits in Around")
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
	t.eq(around._waiting_join, {}, "nothing waits any more")
	await _loaded(tree, main)
	t.eq(around._steam_way, {"host": 765, "party": PARTY}, "by Steam")
	t.eq(around.notice._text.text, ConnectWords.advice(Session.CANT_REACH, "", true), "Steam's own words when it can't get through")
	around.notice.hide()
	await _end(tree, main, started[2])


func test_bad_steam_join(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var main: Main = started[1]
	var around := main.around
	around.open_way(Opening.COOP)
	await tree.process_frame
	around.on_steam_join("rubbish")
	await tree.process_frame
	t.eq([around.notice.visible, around.notice._text.text], [true, Around.BAD_STEAM_JOIN])
	around.notice.hide()
	await _end(tree, main, started[2])
