extends "res://tests/helper.gd"

# Steam: the Friends of friends switch, Invite Steam friends, and the words for a game only Steam friends can join.

const FAKE := preload("res://tests/fake_steam.gd")


const PARTY := "0123456789abcdef"


func _connect(host := 765) -> String:
	return SteamWire.connect_for(str(host), PARTY)


func _steam(main: Main) -> Array:
	var api := FAKE.new()
	var app := SteamApp.new()
	app.start(api)
	main.steam = app
	main.add_child(app)
	return [app, api]

func _begin(tree: SceneTree) -> Array:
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
	var was := [Session.state, Session.me, Session.world]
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
	Session._steam_host = ""
	Session._party = ""
	Session._link = null
	Session.friends_of_friends = false
	Session.invite_only = true
	Session._host_invite_only = true


const PATH := "user://test_steam_buttons.cfg"
const SMALLEST := Vector2i(1090, 617)


func _menu(main: Main, steam: SteamApp, tab := "Online") -> SettingsPanel:
	var menu := SettingsPanel.new(_parts(main, null, steam))
	main.around.add_child(menu)
	menu.show_tab(tab)
	return menu


func _parts(main: Main, discord: Discord, steam: SteamApp) -> Dictionary:
	return {"music": main.around._music, "sounds": main._sounds, "radio": main._radios.volume, "all": main.all_volume, "night": NightBrightness.new(), "ui": main.ui, "discord": discord, "steam": steam, "settings_path": PATH}


func _esc(main: Main, steam: SteamApp) -> EscMenu:
	var menu := EscMenu.new(null, steam)
	main.around.add_child(menu)
	return menu


func _words(under: Node) -> Array:
	var out := []
	for child in under.get_children():
		if child is PixelLabel:
			out.append(child.text)
		out += _words(child)
	return out


func _button(under: Node, words: String) -> ChunkyButton:
	var found := under.find_children("*", "ChunkyButton", true, false).filter(func(button): return button.parts.any(func(part): return part.get("words") == words))
	return found[0] if not found.is_empty() else null


func test_no_steam_rows_without_steam(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var main: Main = started[1]
	var menu := _menu(main, null)
	await tree.process_frame
	t.ok(not _words(menu).has("Friends of friends"), "not for the host")
	menu.queue_free()
	var esc := _esc(main, null)
	t.eq(_button(esc, "Invite Steam friends"), null)
	esc.queue_free()
	Session.world = null
	Session._steam_host = "765"
	menu = _menu(main, null)
	esc = _esc(main, null)
	await tree.process_frame
	t.ok(not _words(menu).has("Friends of friends"), "nor for a friend")
	t.eq(_button(esc, "Invite Steam friends"), null, "no invite button for a friend either")
	menu.queue_free()
	esc.queue_free()
	Session.world = started[0]
	await _end(tree, main, started[2])


func test_friends_of_friends_switch(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var main: Main = started[1]
	DirAccess.remove_absolute(PATH)
	var steam: SteamApp = _steam(main)[0]
	var menu := _menu(main, steam)
	await tree.process_frame
	t.ok(_words(menu).has("Friends of friends"))
	var switch := _button(menu, "Can't join")
	t.ok(switch != null, "off to start")
	switch.mouse_entered.emit()
	t.eq(menu._help.text, SettingsPanel.FRIENDS_OF_FRIENDS_TIP, "the help strip says what it does")
	switch.pressed.emit()
	t.eq([Session.friends_of_friends, switch.parts, ViewSettings.load_friends_of_friends(PATH)], [true, [{"words": "Can join"}], true])
	menu.queue_free()
	menu = _menu(main, steam)
	await tree.process_frame
	t.ok(_button(menu, "Can join") != null, "read back")
	menu.queue_free()
	DirAccess.remove_absolute(PATH)
	await _end(tree, main, started[2])


func test_joiner_invite_button(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var main: Main = started[1]
	var made := _steam(main)
	Session.world = null
	Session._steam_host = "765"
	Session._party = PARTY
	Session._host_invite_only = false
	var menu := _menu(main, made[0])
	var esc := _esc(main, made[0])
	await tree.process_frame
	t.ok(_words(menu).has("Friends of friends"), "a friend has it too, for when they host")
	_button(esc, "Invite Steam friends").pressed.emit()
	t.eq(made[1].calls_to("activateGameOverlayInviteDialogConnectString"), [["activateGameOverlayInviteDialogConnectString", _connect()]])
	menu.queue_free()
	esc.queue_free()
	Session.world = started[0]
	await _end(tree, main, started[2])


func test_invite_page_steam_only(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var main: Main = started[1]
	var made := _steam(main)
	var page := Invite.new(null, made[0])
	t.eq(page._rows_for(true)[0].words, ConnectWords.STEAM_ONLY, "no port, so no codes")
	t.eq(page._rows_for(true).filter(func(row): return row.has("copy")), [])
	t.eq(page._rows_for(false)[0].words, ConnectWords.NOT_OPEN)
	t.ok(_button(page, "Invite Steam friends") != null)
	page.free()
	t.eq(_button(Invite.new(null, null), "Invite Steam friends"), null, "not without Steam")
	await _end(tree, main, started[2])


# On the Invite page: on to start, and pressing it keeps it and tells Steam and Discord straight away.
func test_invite_only_on_the_invite_page(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var main: Main = started[1]
	DirAccess.remove_absolute(PATH)
	var made := _steam(main)
	# Out of the tree, as it opens the game when it's shown.
	var page := Invite.new(null, made[0], PATH)
	var switch := _button(page, Invite.INVITE_ONLY_ON)
	t.ok(switch != null, "on to start")
	t.ok(_words(page).has(ConnectWords.INVITE_ONLY_ON), "says what it means")
	t.eq([main.around.steam_now().invite_only, main.around.discord_now().invite_only], [true, true])
	main.around._until_discord = 1.0
	switch.pressed.emit()
	t.eq([Session.invite_only, switch.parts, ViewSettings.load_invite_only(PATH)], [false, [{"words": Invite.INVITE_ONLY_OFF}], false])
	t.ok(_words(page).has(ConnectWords.INVITE_ONLY_OFF), "and what off means")
	t.eq([main.around.steam_now().invite_only, main.around.discord_now().invite_only], [false, false])
	t.ok(main.around._until_discord <= 0.0, "Steam and Discord are told on the next frame")
	page.free()
	var discord := Discord.new()
	page = Invite.new(null, null, PATH, discord)
	t.ok(_button(page, Invite.INVITE_ONLY_OFF) != null, "the same without Steam, for Discord")
	page.free()
	page = Invite.new(null, null, PATH)
	t.eq([_button(page, Invite.INVITE_ONLY_OFF), _words(page).has(ConnectWords.INVITE_ONLY_OFF)], [null, false], "nothing to hide without Steam or Discord")
	page.free()
	discord.free()
	DirAccess.remove_absolute(PATH)
	await _end(tree, main, started[2])


# A joiner in an invite-only game gives their friends no Join and no Steam invite: only the host invites.
func test_a_joiner_follows_the_hosts_invite_only(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var main: Main = started[1]
	var made := _steam(main)
	Session.world = null
	Session._steam_host = "765"
	Session._party = PARTY
	Session.invite_only = false
	Session._host_invite_only = true
	var esc := _esc(main, made[0])
	await tree.process_frame
	t.eq(_button(esc, "Invite Steam friends"), null, "the host's choice, not mine")
	t.eq(SteamWire.presence_for(main.around.steam_now()).connect, "", "no Join on me")
	t.eq(DiscordWire.activity_for(main.around.discord_now()).has("secrets"), false)
	var page := Invite.new(null, made[0], PATH)
	t.eq(_button(page, "Invite Steam friends"), null, "nor on the Invite page")
	page.free()
	esc.queue_free()
	Session._host_invite_only = false
	esc = _esc(main, made[0])
	await tree.process_frame
	t.ok(_button(esc, "Invite Steam friends") != null, "the host's turned it off")
	t.eq(SteamWire.presence_for(main.around.steam_now()).connect, _connect(), "so Join's there")
	esc.queue_free()
	Session.world = started[0]
	await _end(tree, main, started[2])


# In Settings too, beside Friends of friends.
func test_invite_only_in_settings(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var main: Main = started[1]
	DirAccess.remove_absolute(PATH)
	var steam: SteamApp = _steam(main)[0]
	var menu := _menu(main, steam)
	await tree.process_frame
	t.ok(_words(menu).has("Invite only"))
	var row: Control = menu._content.get_children().filter(func(one): return _words(one).has("Invite only"))[0]
	var switch := _button(row, "On")
	switch.mouse_entered.emit()
	t.eq(menu._help.text, SettingsPanel.INVITE_ONLY_TIP)
	switch.pressed.emit()
	t.eq([Session.invite_only, switch.parts, ViewSettings.load_invite_only(PATH)], [false, [{"words": "Off"}], false])
	menu.queue_free()
	menu = _menu(main, null)
	await tree.process_frame
	t.ok(not _words(menu).has("Invite only"), "nothing to hide without Steam or Discord")
	menu.queue_free()
	DirAccess.remove_absolute(PATH)
	await _end(tree, main, started[2])


func test_router_news_with_steam(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var main: Main = started[1]
	var net := preload("res://tests/fake_steam_net.gd").new()
	var app := SteamApp.new()
	app.start(net.app(765))
	main.add_child(app)
	var link := Link.new()
	link.host_steam(app)
	Session._link = link
	var router := Router.new()
	router.how = Router.CLOSED
	main.around.router = router
	Session.steam = app
	main.around._on_router_changed()
	await tree.process_frame
	t.ok(main.around.news.showing().has(ConnectWords.STEAM_BUT_ROUTER), "Steam friends can still come: %s" % [main.around.news.showing()])
	t.ok(not main.around.news.showing().has(ConnectWords.NOT_LET_IN))
	Session.steam = null
	main.around.router = null
	router.free()
	link.close()
	await _end(tree, main, started[2])


func test_menu_fits_the_smallest_window(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var main: Main = started[1]
	var window := main.get_window()
	window.size = SMALLEST
	main.ui.steps = 20
	main.ui._fit()
	await tree.process_frame
	var discord := Discord.new()
	discord.opener = func(): return null
	main.add_child(discord)
	var steam: SteamApp = _steam(main)[0]
	var room := Rect2(Vector2.ZERO, main.get_viewport_rect().size)
	var esc := _esc(main, steam)
	await tree.process_frame
	t.ok(room.encloses(esc.get_global_rect()), "the Esc menu fits: %s in %s" % [esc.get_global_rect(), room])
	# The Invite page at its longest scrolls. Not the host's here, so it doesn't open the game.
	var world: Homestead = Session.world
	Session.world = null
	var page := Invite.new(null, steam, PATH, discord)
	var long := ConnectWords.ROUTER_CLOSED % [Session.PORT, "192.168.1.20"]
	for row in [ConnectWords.SEND_CODE, "code", long, ConnectWords.IN_THE_HOUSE, "code", "code", ConnectWords.BY_ADDRESS, "code"]:
		page._rows.add_child(page._to_copy("ABCD-EFGH-IJKL-MNOP-QRST-UVWX") if row == "code" else Chunky.paragraph(row, Invite.WIDTH, Brush.WORDS - 1))
	esc._show_page("Invite friends", page)
	for i in 4:
		await tree.process_frame
	t.ok(room.encloses(esc.get_global_rect()), "the Invite page fits: %s in %s" % [esc.get_global_rect(), room])
	t.ok(_button(esc, "Back") != null and room.encloses(_button(esc, "Back").get_global_rect()), "and Back's on screen")
	Session.world = world
	esc.queue_free()
	var menu := SettingsPanel.new(_parts(main, discord, steam))
	main.around.add_child(menu)
	for tab in SettingsPanel.TABS:
		menu.show_tab(tab)
		await tree.process_frame
		await tree.process_frame
		await tree.process_frame
		t.ok(room.encloses(menu.get_global_rect()), "%s fits: %s in %s" % [tab, menu.get_global_rect(), room])
		if tab == "Online":
			t.ok(_words(menu).has("Friends of friends") and _words(menu).has("Discord"))
	menu.queue_free()
	discord.queue_free()
	await _end(tree, main, started[2])
