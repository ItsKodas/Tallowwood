extends "res://tests/helper.gd"

# Open it on my router, off: the game leaves the router alone, says which port to open, and still finds the address.

const ROUTERS := preload("res://tests/test_router.gd")
const FOLDER := "user://test_router_by_hand/"
const SETTINGS := FOLDER + "test_view.cfg"
const PORT := 24987


func _by_hand(gate, calls: Array) -> Router:
	var out := Router.new()
	out.find = func():
		calls.append(1)
		return gate
	out.web = ""
	out.asks_router = false
	return out


func _settle(router: Router) -> void:
	router._process(0.0)
	while router._thread != null:
		OS.delay_msec(1)
		router._process(0.0)


func test_by_hand_never_asks_the_router(t):
	var gate := ROUTERS.Pretend.new()
	var calls := []
	var router := _by_hand(gate, calls)
	router.want(24680)
	for i in 3:
		router._process(0.0)
		_settle(router)
	t.eq(calls.size(), 0, "never looked for a router")
	t.eq([router.how, router.port, router.is_busy()], [Router.BY_HAND, 24680, false], "")
	t.eq([gate.leases, gate.opened], [[], {}], "nothing was opened")
	router._process(Router.CHECK_SECONDS + 1.0)
	_settle(router)
	t.eq([calls.size(), router.how, router.port], [0, Router.BY_HAND, 24680], "nor when it checks again")
	router.want(0)
	_settle(router)
	t.eq([router.how, router.port], ["", 0], "want(0) clears it")
	router._exit_tree()
	t.eq(calls.size(), 0, "")
	router.free()


func test_by_hand_still_finds_the_address(t):
	var router := _by_hand(null, [])
	router.want(24680)
	_settle(router)
	t.eq(router.address, "", "not known yet")
	router._on_web_answer(HTTPRequest.RESULT_SUCCESS, 200, [], "198.51.100.7\n".to_ascii_buffer())
	t.eq([router.how, router.address, router.port], [Router.BY_HAND, "198.51.100.7", 24680], "")
	router.want(0)
	_settle(router)
	router.want(24681)
	_settle(router)
	t.eq([router.how, router.address, router.port], [Router.BY_HAND, "198.51.100.7", 24681], "already known when asked again")
	router.free()


func test_by_hand_words_name_port_and_home(t):
	var router := Router.new()
	router.how = Router.BY_HAND
	router.port = 24680
	router.here = "192.168.1.20"
	t.eq(ConnectWords.about(router), "Open port 24680 (UDP) on your router to this PC, 192.168.1.20.", "")
	router.here = ""
	var home := PcAddresses.at_home()
	t.eq(ConnectWords.about(router), ConnectWords.BY_HAND % [24680, home[0] if not home.is_empty() else ConnectWords.THIS_PC], "the PC's own address when the router isn't asked")
	router.free()


func test_by_hand_closes_a_held_port_and_opens_nothing(t):
	var gate := ROUTERS.Pretend.new()
	var calls := []
	var router := _by_hand(gate, calls)
	router.asks_router = true
	router.want(24680)
	_settle(router)
	t.eq([router.how, gate.opened], [Router.OPEN, {24680: 24680}], "open from the last host")
	router.asks_router = false
	var leases: int = gate.leases.size()
	calls.clear()
	router.want(24681)
	for i in 3:
		_settle(router)
	t.eq(gate.opened, {}, "the old one is closed")
	t.eq([gate.leases.size(), calls.size()], [leases, 0], "nothing new asked of the router")
	t.eq([router.how, router.port, router.is_busy()], [Router.BY_HAND, 24681, false], "")
	router.free()


func test_by_hand_asks_the_web_again_after_a_failure(t):
	var router := _by_hand(null, [])
	router.want(24680)
	_settle(router)
	router._on_web_answer(HTTPRequest.RESULT_SUCCESS, 200, [], "<html>Log in".to_ascii_buffer())
	t.eq(router.address, "", "no address yet")
	router._process(Router.TRY_AGAIN_SECONDS - 1.0)
	t.ok(router._since_check > Router.TRY_AGAIN_SECONDS - 2.0, "not yet")
	router._process(2.0)
	t.ok(router._since_check < 1.0, "asked again after a short while, not ten minutes")
	router._on_web_answer(HTTPRequest.RESULT_SUCCESS, 200, [], "198.51.100.7".to_ascii_buffer())
	router._process(Router.TRY_AGAIN_SECONDS + 1.0)
	t.eq(router.address, "198.51.100.7", "")
	router._process(Router.TRY_AGAIN_SECONDS + 1.0)
	t.ok(router._since_check > Router.TRY_AGAIN_SECONDS, "with an address it waits the long time")
	router.free()


func _begin(tree: SceneTree) -> Array:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var was := [Session.state, Session.me, Session.world, Session.folder]
	Session.folder = FOLDER
	var main: Main = load("res://view/main.tscn").instantiate()
	main.reads_command_line = false
	main.uses_router = false
	main.uses_discord = false
	main.uses_steam = false
	main.moves_mouse = false
	main.settings_path = SETTINGS
	await tree.process_frame
	tree.root.add_child(main)
	await tree.process_frame
	return [main, was]


func _end(tree: SceneTree, main: Main, was: Array) -> void:
	Session.leave()
	main.close_panel()
	main.queue_free()
	await tree.process_frame
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]
	Session.folder = was[3]
	for file in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER + file)
	DirAccess.remove_absolute(FOLDER)


func _frames(tree: SceneTree, router: Router) -> void:
	for i in 4:
		await tree.process_frame
		_settle(router)


func test_router_switch_waits_for_next_host(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var main: Main = started[0]
	var around: Around = main.around
	var gate := ROUTERS.Pretend.new()
	var router := Router.new()
	router.find = func(): return gate
	router.web = ""
	around.router = router
	around.add_child(router)
	ViewSettings.save_open_router(true, SETTINGS)
	around.port = PORT
	t.eq(around.host({"name": "Sam"}, {}, true), true, "hosting")
	t.ok(router.asks_router, "on when it started")
	await _frames(tree, router)
	t.eq([router.how, router.address, router.port], [Router.OPEN, ROUTERS.HOME, PORT], "asked the router")
	ViewSettings.save_open_router(false, SETTINGS)
	await _frames(tree, router)
	t.ok(router.asks_router, "changing it mid-game does nothing")
	var rows: Array = Invite.new(router, null)._rows_for(true)
	t.eq(rows.filter(func(row): return row.has("copy")).size() > 0, true, "the join code is still there")
	t.eq(router.how, Router.OPEN, "")
	# Leave and host again.
	Session.leave()
	await _frames(tree, router)
	t.eq(around.host({"name": "Sam"}, {}, true), true, "hosting again")
	t.ok(not router.asks_router, "off from the next host")
	await _frames(tree, router)
	t.eq([router.how, router.port], [Router.BY_HAND, PORT], "")
	rows = Invite.new(router, null)._rows_for(true)
	t.ok(rows.any(func(row): return row.has("words") and row.words == ConnectWords.about(router)), "the invite page says which port")
	router._on_web_answer(HTTPRequest.RESULT_SUCCESS, 200, [], "198.51.100.7".to_ascii_buffer())
	rows = Invite.new(router, null)._rows_for(true)
	t.ok(rows.any(func(row): return row.has("copy") and row.copy == Session.join_code("198.51.100.7", PORT)), "and the join code still shows")
	t.eq(gate.opened, {}, "the first host's port was closed, and nothing opened since")
	await _end(tree, main, started[1])
