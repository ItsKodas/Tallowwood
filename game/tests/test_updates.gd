extends RefCounted

# The title screen saying a newer version's out.

const PAGE := "https://github.com/ItsKodas/Tallowwood/releases/tag/v0.4.2"


func test_which_is_newer(t):
	for each in [["0.4.2", "0.4.1", true], ["0.4.1", "0.4.1", false], ["0.4.1", "0.4.1-discord-test", false], ["0.4.0", "0.4.1", false],
			["0.5", "0.4.9", true], ["1.0.0", "0.10.3", true], ["0.10.0", "0.9.9", true], ["0.4.1.1", "0.4.1", true], ["nonsense", "0.4.1", false]]:
		t.eq(Updates.is_newer(each[0], each[1]), each[2], "%s against %s" % [each[0], each[1]])


func test_reading_what_github_says(t):
	var said := {"tag_name": "v0.4.2", "html_url": PAGE, "name": "Tallowwood 0.4.2"}
	t.eq(Updates.read_release(JSON.stringify(said).to_utf8_buffer()), {"version": "0.4.2", "page": PAGE})
	t.eq(Updates.read_release(JSON.stringify(said.merged({"html_url": "https://example.com/v0.4.2"}, true)).to_utf8_buffer()).page, PAGE, "the page is ours, whatever it says")
	for tag in ["v0.4.2/../../evil", "v0.4.2\\..\\x", "v0.4.2-beta", "v0.4.2?x=1"]:
		t.eq(Updates.read_release(JSON.stringify(said.merged({"tag_name": tag}, true)).to_utf8_buffer()), {}, tag)
	t.eq(Updates.read_release(JSON.stringify(said.merged({"tag_name": "latest"}, true)).to_utf8_buffer()), {}, "a version's numbers")
	t.eq(Updates.read_release("<html>".to_utf8_buffer()), {}, "")
	t.eq(Updates.read_release(JSON.stringify({"message": "Not Found"}).to_utf8_buffer()), {}, "no releases yet")


func test_asked_again_when_there_was_no_answer(t):
	var was := [Updates.latest, Updates._asked]
	Updates.latest = {}
	# Cut off by leaving the title before it came.
	var updates := Updates.new("0.4.1")
	Updates._asked = true
	updates._request = HTTPRequest.new()
	updates.add_child(updates._request)
	updates._exit_tree()
	t.eq([Updates._asked, updates._request], [false, null], "left before it came")
	# Couldn't get through at all.
	Updates._asked = true
	updates._request = HTTPRequest.new()
	updates.add_child(updates._request)
	updates._on_answer(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray())
	t.eq(Updates._asked, false, "no internet")
	# Any real answer counts, so GitHub isn't asked over and over.
	Updates._asked = true
	updates._request = HTTPRequest.new()
	updates.add_child(updates._request)
	updates._on_answer(HTTPRequest.RESULT_SUCCESS, 403, PackedStringArray(), PackedByteArray())
	t.eq([Updates._asked, Updates.latest], [true, {}], "too many asks today")
	updates.free()
	Updates.latest = was[0]
	Updates._asked = was[1]


func test_only_the_real_game_asks(t):
	t.eq(TitleScreen.asks_for_updates, false, "never from the editor or tests")


func test_asked_once_a_run(t):
	var tree: SceneTree = Engine.get_main_loop()
	var was := [Updates.latest, Updates._asked]
	Updates.latest = {"version": "0.4.2", "page": PAGE}
	var heard := []
	for mine in ["0.4.1", "0.4.2"]:
		var updates := Updates.new(mine)
		updates.found.connect(func(version, page): heard.append([mine, version, page]))
		tree.root.add_child(updates)
		await tree.process_frame
		t.eq(updates.get_child_count(), 0, "%s: no asking again" % mine)
		updates.queue_free()
	t.eq(heard, [["0.4.1", "0.4.2", PAGE]], "only an older one hears")
	Updates.latest = was[0]
	Updates._asked = was[1]


func test_the_title_says_so_and_opens_the_page(t):
	var tree: SceneTree = Engine.get_main_loop()
	var root := tree.root
	var was := [root.size, root.content_scale_size, TitleScreen.opener, Session.folder, Session.my_token]
	# The title reads the characters: from a folder of its own.
	Session.folder = "user://test_updates_%d_%d/" % [OS.get_process_id(), Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(Session.folder)
	var main: Main = load("res://view/main.tscn").instantiate()
	main.reads_command_line = false
	main.uses_router = false
	main.uses_discord = false
	main.moves_mouse = false
	main.settings_path = "user://test_view.cfg"
	root.add_child(main)
	main.around.open()
	for size in [Vector2i(UiSize.LEAST_ROOM), Vector2i(1024, 768), Vector2i(1920, 1080)]:
		root.size = size
		root.content_scale_size = size
		main.ui._fit()
		for i in 4:
			await tree.process_frame
		var title: TitleScreen = main.around.screen
		var opened := []
		TitleScreen.opener = func(page): opened.append(page)
		title.show_newer("0.4.2", PAGE)
		title.show_newer("0.4.2", PAGE)
		await tree.process_frame
		await tree.process_frame
		var newer := title.newer
		t.eq(title.find_children("*", "ChunkyButton", true, false).size(), 1, "%s: once" % size)
		t.eq(newer.parts, [{"words": TitleScreen.NEWER % [Brand.NAME, "0.4.2"]}], "%s: says which" % size)
		var box := newer.get_global_rect()
		t.ok(main.get_viewport_rect().encloses(box), "%s: on the screen: %s" % [size, box])
		var others: Array = [main.title._sign, main._music_button] + title._buttons + [title._exit, title._credit]
		for other: Control in others:
			t.ok(not other.is_visible_in_tree() or not other.get_global_rect().intersects(box), "%s: clear of %s" % [size, other])
		newer.pressed.emit()
		t.eq(opened, [PAGE], "%s: the button opens the page" % size)
		# The same one stays as the window changes size.
	root.size = was[0]
	root.content_scale_size = was[1]
	TitleScreen.opener = was[2]
	main.queue_free()
	await tree.process_frame
	for file in DirAccess.get_files_at(Session.folder):
		DirAccess.remove_absolute(Session.folder + file)
	DirAccess.remove_absolute(Session.folder)
	Session.folder = was[3]
	Session.my_token = was[4]
