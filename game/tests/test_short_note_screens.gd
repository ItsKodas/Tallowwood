extends "res://tests/stocking_land.gd"

# What a shop is short of, said in the Storage app, on the menu board and on the sign.

const ROOM := UiSize.LEAST_ROOM - Vector2.ONE * Hud.MARGIN * 2.0
const SHORT := "Shop 1 has all it needs."
const WIDE := "WWWWWWWWWWWW"
const OTHER := "MMMMMMMMMMMM"
const FOOD := {"tomatoes": 20, "lettuces": 2, "radishes": 2}
const BY_THE_SIGN := " 20 on the shelves by the help wanted sign."

var _was := []
var _window := []
var _sign := 0
var _room := ROOM


func in_session() -> void:
	var root: Window = Engine.get_main_loop().root
	_window = [root.size, root.content_scale_size]
	root.size = Vector2i(UiSize.LEAST_ROOM)
	root.content_scale_size = Vector2i(UiSize.LEAST_ROOM)
	shop()
	_was = [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = SAM
	Session.world = land
	_sign = put("sign", Vector2i(24, 4), {"sells": []})
	assert(Zones.zone_of(land.state, _sign) == zone)


func leave_session() -> void:
	var root: Window = Engine.get_main_loop().root
	root.size = _window[0]
	root.content_scale_size = _window[1]
	Session.state = _was[0]
	Session.me = _was[1]
	Session.world = _was[2]


func opened() -> PhonePanel:
	var tree: SceneTree = Engine.get_main_loop()
	var phone := PhonePanel.new(PhonePanel.STORAGE)
	tree.root.add_child(phone)
	await tree.create_timer(PhonePanel.TURN_SECONDS + 0.1).timeout
	for frame in 3:
		laid(phone)
		await tree.process_frame
	laid(phone)
	return phone


func laid(phone: PhonePanel) -> void:
	phone.room = _room
	phone.fit(_room)
	phone.reset_size()
	phone.position = ((_room - phone.size) / 2.0).round().max(Vector2.ZERO)


func picks(phone: PhonePanel, ids: Array) -> StorageApp:
	var app := phone.storage()
	app.pick(ids)
	for frame in 3:
		app.refresh()
		laid(phone)
		await Engine.get_main_loop().process_frame
	return app


# Frames for this long, with the app asked to refresh each, as the phone does.
func wait(seconds: float, app: StorageApp = null) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < end:
		if app != null:
			app.refresh()
		await tree.process_frame


func shown(panel: ChunkyPanel) -> ChunkyPanel:
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(panel)
	for frame in 3:
		await tree.process_frame
	return panel


# One line of note is level with the tabs' words. Two lines use the row's height, with the tabs and the note inside it.
func level(t, app: StorageApp, row: Control, what: String) -> void:
	var note := app.short_note.get_global_rect()
	var one_line := app.short_note.size.y < Brush.words_size(" ", -1.0, StorageApp.WORDS).y * 1.5
	for button: Control in app.tab_buttons.values():
		t.ok(row.get_global_rect().grow(0.5).encloses(button.get_global_rect()), "the tab's inside the row: %s" % what)
		if one_line:
			var off := note.get_center().y - button.get_global_rect().get_center().y
			t.ok(absf(off) <= 1.0, "a one-line note is level with the tabs' words (%.1f out): %s" % [off, what])
	t.ok(row.get_global_rect().grow(0.5).encloses(note), "the note's inside the row: %s" % what)


func the_line(app: StorageApp) -> String:
	return app.short_note.text


func said(label: PixelLabel) -> String:
	return label.text if label.visible else ""


func paint(id: int, cell: Vector2i, is_on: bool) -> void:
	assert(land.request(SAM, "zone_paint", {"id": id, "from": cell, "to": cell, "is_on": is_on}) == "")


# A stall far from the kitchen: a sign selling these, in a zone of its own, with a crate beside it. Gives its zone and sign.
func a_stall(sells: Array, cell := Vector2i(50, 20)) -> Array:
	var stand := put("sign", cell, {"sells": sells})
	var box := put("crate", cell + Vector2i(0, 2))
	var id := Zones.zone_of(land.state, stand)
	assert(id != 0 and id != zone and Zones.zone_of(land.state, box) == id)
	return [id, stand, box]


func test_the_storage_app_shows_a_picked_crates_shop(t):
	in_session()
	var phone := await opened()
	var app := await picks(phone, [crate_in])
	t.eq(Stocking.note(land.state, zone) != "", true, "the kitchen is short of something")
	t.eq(the_line(app), Stocking.note(land.state, zone), "")
	t.eq(app.short_note.color, News.COLORS[News.WARNING], "")
	t.ok(not app.short_note.can_trim, "it's never cut")
	fill(crate_in, FOOD)
	await wait(0.6, app)
	t.eq(the_line(app), Stocking.ALL_IT_NEEDS % land.state.zones[zone].name, "")
	t.eq(app.short_note.color, Chunky.FAINT, "")
	# A fridge goes by its table's kitchen.
	app = await picks(phone, [fridge])
	t.eq(the_line(app), Stocking.note(land.state, zone), "")
	phone.free()
	leave_session()


func test_the_zones_tab_shows_the_picked_zones_note(t):
	in_session()
	var phone := await opened()
	var app := await picks(phone, [])
	t.eq(the_line(app), " ", "nothing picked")
	app.show_tab(StorageApp.ZONES_TAB)
	app.zones.pick(zone)
	app.refresh()
	t.eq(the_line(app), Stocking.note(land.state, zone), "")
	t.ok(the_line(app) != " ", "")
	app.zones.pick(0)
	app.refresh()
	t.eq(the_line(app), " ", "back to the list")
	phone.free()
	leave_session()


func test_no_note_for_the_back_store_or_two_shops(t):
	in_session()
	var stall := a_stall(["tomatoes"])
	var phone := await opened()
	var app := await picks(phone, [back])
	t.eq(Zones.zone_of(land.state, back), 0, "")
	t.eq(the_line(app), " ", "the back store")
	app = await picks(phone, [crate_in, stall[2]])
	t.ok(Stocking.note(land.state, zone) != "" and Stocking.note(land.state, stall[0]) != "", "both are short")
	t.eq(the_line(app), " ", "two shops")
	app = await picks(phone, [crate_in, back])
	t.eq(the_line(app), " ", "a shop and the back store")
	app = await picks(phone, [stall[2]])
	t.eq(the_line(app), Stocking.note(land.state, stall[0]), "")
	phone.free()
	leave_session()


func test_the_note_follows_a_change(t):
	in_session()
	var phone := await opened()
	var app := await picks(phone, [crate_in])
	var short := the_line(app)
	var menu: MenuPanel = await shown(MenuPanel.new(board))
	var sign: SignPanel = await shown(SignPanel.new(_sign))
	t.eq([said(menu._shop), said(sign._where)], [short, short], "")
	fill(crate_in, FOOD)
	var all := Stocking.ALL_IT_NEEDS % land.state.zones[zone].name
	await wait(0.6, app)
	t.eq([the_line(app), said(menu._shop), said(sign._where)], [all, all, all], "all within 0.6 s, with no change after the fill")
	t.eq([menu._shop.color, sign._where.color, app.short_note.color], [Chunky.FAINT, Chunky.FAINT, Chunky.FAINT], "")
	fill(crate_in, {})
	await wait(0.6, app)
	t.eq([the_line(app), said(menu._shop), said(sign._where)], [short, short, short], "and back")
	menu.free()
	sign.free()
	phone.free()
	leave_session()


func test_the_menu_board_shows_its_shops_note(t):
	in_session()
	var panel: MenuPanel = await shown(MenuPanel.new(board))
	t.eq(said(panel._shop), Stocking.note(land.state, zone), "")
	t.eq(panel._shop.color, News.COLORS[News.WARNING], "")
	t.eq(panel._shop.wraps_at, MenuPanel.WIDTH, "")
	var own := Zones.cell_of(land.state, land.state.builds[counter])
	paint(zone, own, false)
	t.eq(Zones.zone_of(land.state, counter), 0, "")
	panel.refresh()
	t.eq(said(panel._shop), "Not in a shop", "it still wins outside every zone")
	panel.free()
	leave_session()


func test_the_sign_shows_its_shops_note(t):
	in_session()
	var panel: SignPanel = await shown(SignPanel.new(_sign))
	t.eq(said(panel._where), Stocking.note(land.state, zone), "")
	t.eq(panel._where.wraps_at, SignPanel.WIDTH, "")
	var own := Zones.cell_of(land.state, land.state.builds[_sign])
	paint(zone, own, false)
	t.eq(Zones.zone_of(land.state, _sign), 0, "")
	panel.refresh()
	t.eq(said(panel._where), "Not in a shop", "")
	panel.free()
	leave_session()


# Frames for this long, each one asking all three screens to refresh, as a change arriving would.
func refresh_all(seconds: float, app: StorageApp, menu: MenuPanel, sign: SignPanel) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < end:
		app.refresh()
		menu.refresh()
		sign.refresh()
		await tree.process_frame


# The note is worked out once each half second, not on each refresh: a fill with nothing else changing shows only after it.
func test_the_note_is_worked_out_only_each_half_second(t):
	in_session()
	var phone := await opened()
	var app := await picks(phone, [crate_in])
	var menu: MenuPanel = await shown(MenuPanel.new(board))
	var sign: SignPanel = await shown(SignPanel.new(_sign))
	var short := Stocking.note(land.state, zone)
	t.eq([the_line(app), said(menu._shop), said(sign._where)], [short, short, short], "")
	fill(crate_in, FOOD)
	var all := Stocking.ALL_IT_NEEDS % land.state.zones[zone].name
	# The phone and the panels count their own half second from when they last worked it out, a few frames ago.
	await refresh_all(0.25, app, menu, sign)
	t.eq([the_line(app), said(menu._shop), said(sign._where)], [short, short, short], "still the old note inside the half second")
	await refresh_all(0.5, app, menu, sign)
	t.eq([the_line(app), said(menu._shop), said(sign._where)], [all, all, all], "and the new one after it")
	menu.free()
	sign.free()
	phone.free()
	leave_session()


# The panel and the words inside it fit the smallest window.
func fits(t, panel: ChunkyPanel, room: Vector2, what: String) -> void:
	var rect := panel.get_global_rect()
	t.ok(Rect2(Vector2.ZERO, room).encloses(rect), "%s inside the window: %s in %s" % [what, rect, room])
	for label: PixelLabel in panel.find_children("*", "PixelLabel", true, false):
		if label.is_visible_in_tree():
			var wraps := maxf(label.wraps_at, label.size.x) if label.wraps_at > 0.0 else -1.0
			t.ok(Brush.words_size(label.text, wraps, label.font_size).x <= label.size.x + 0.5, "%s: \"%s\" isn't cut" % [what, label.text])
			t.ok(label.get_global_rect().end.x <= rect.end.x + 0.5, "%s: \"%s\" is inside the panel" % [what, label.text])


func test_the_widest_note_fits(t):
	in_session()
	var tree: SceneTree = Engine.get_main_loop()
	var window := tree.root
	# Short of strawberries at a stall, with some on shelves in the back store by a help wanted sign.
	var stall := a_stall(["strawberries"])
	var away := Vector2i(70, 20)
	put("help_wanted", away)
	var shelves := put("shelves", away + Vector2i(2, 0))
	assert(Zones.zone_of(land.state, shelves) == 0)
	fill(shelves, {"strawberries": 20, "wraps": 20, "pumpkins": 20, "tomatoes": 20})
	land.request(SAM, "zone", {"do": "rename", "id": stall[0], "name": WIDE})
	var strawberries: String = WIDE + " is short: 20 strawberries." + BY_THE_SIGN
	t.eq(Stocking.note(land.state, stall[0]), strawberries, "")
	# A dish with an ingredient there's none of in the shop.
	land.set_build(board, {"menu": ["pumpkin_wrap"]})
	var none_here := Stocking.note(land.state, zone)
	t.ok(none_here.begins_with("Pumpkin and tomato wraps: no ") and none_here.ends_with(BY_THE_SIGN), none_here)
	# Nothing spare, with the goods in another shop.
	var other := a_stall(["strawberries"], Vector2i(30, 50))
	land.request(SAM, "zone", {"do": "rename", "id": other[0], "name": OTHER})
	fill(shelves, {})
	fill(other[2], {"strawberries": 20})
	var in_shop: String = Stocking.note(land.state, stall[0])
	t.eq(in_shop, WIDE + " is short: 20 strawberries. None spare. 20 in " + OTHER + ".", "")
	# What the brief says is widest, whatever's really there.
	var notes := [strawberries, none_here, in_shop, WIDE + " is short: 20 strawberries." + BY_THE_SIGN,
		"Pumpkin and tomato wraps: no pineapples here." + BY_THE_SIGN,
		"Pumpkin and tomato wraps: no packs of wraps here. 20 on the gravel stockpile by the help wanted sign."]
	# The app's line, in the smallest window: not trimmed.
	var phone := await opened()
	var app := await picks(phone, [stall[2]])
	t.eq(the_line(app), in_shop, "")
	var tabs: Control = app.tab_buttons[StorageApp.STORAGE_TAB].get_parent()
	app.short_note.text = " "
	await tree.process_frame
	await tree.process_frame
	var row_tall := tabs.size.y
	# The phone keeps refreshing the app, so its own note is held off while the widest are measured.
	app._short_at = Time.get_ticks_msec() + 1000000000
	for words in notes:
		app.short_note.text = words
		await tree.process_frame
		await tree.process_frame
		t.eq(app.short_note.text, words, "it's the widest note that's measured")
		var tall := Brush.words_size(" ", -1.0, StorageApp.WORDS).y
		var lines := roundi(app.short_note.size.y / tall)
		print("  app note %s wide, %d lines: %s" % [app.short_note.size.x, lines, words])
		t.ok(lines <= 2, "two lines at most: %s" % words)
		t.ok(Brush.words_size(words, app.short_note.size.x, StorageApp.WORDS).x <= app.short_note.size.x + 0.5, "no word is cut: %s" % words)
		t.eq(tabs.size.y, row_tall, "the row's no taller: %s" % words)
		t.ok(phone.get_global_rect().grow(0.5).encloses(app.short_note.get_global_rect()), "inside the phone: %s" % words)
		level(t, app, tabs, "1090x617: " + words)
	# A short one, which is a single line.
	app.short_note.text = SHORT
	await tree.process_frame
	await tree.process_frame
	t.eq(roundi(app.short_note.size.y / Brush.words_size(" ", -1.0, StorageApp.WORDS).y), 1, "the short one's one line")
	level(t, app, tabs, "1090x617 short")
	phone.free()
	# The panels, at the largest size and the usual one.
	var was := [window.content_scale_mode, window.content_scale_factor, window.size]
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	window.size = Vector2i(UiSize.LEAST_ROOM)
	for steps in [0, 8]:
		var scale := UiSize.pixels(UiSize.LEAST_ROOM, steps)
		window.content_scale_factor = scale
		var room := UiSize.LEAST_ROOM / scale
		# The Storage app's row, at this size.
		_room = room - Vector2.ONE * Hud.MARGIN * 2.0
		var sized := await opened()
		var sized_app := await picks(sized, [stall[2]])
		var sized_tabs: Control = sized_app.tab_buttons[StorageApp.STORAGE_TAB].get_parent()
		sized_app._short_at = Time.get_ticks_msec() + 1000000000
		for words in notes + [SHORT]:
			sized_app.short_note.text = words
			await tree.process_frame
			await tree.process_frame
			level(t, sized_app, sized_tabs, "step %d: %s" % [steps, words])
		sized.free()
		_room = ROOM
		for words in notes:
			var board_panel := MenuPanel.new(board)
			var sign_panel := SignPanel.new(stall[1])
			for panel: ChunkyPanel in [board_panel, sign_panel]:
				tree.root.add_child(panel)
				panel.position = Vector2(Hud.MARGIN, Hud.MARGIN)
			var lines := [board_panel._shop, sign_panel._where]
			# Not refreshed while the widest are measured.
			board_panel.set_process(false)
			sign_panel.set_process(false)
			for line: PixelLabel in lines:
				line.text = words
				line.visible = true
			sign_panel._tall = -1.0
			sign_panel._fit()
			for frame in 3:
				await tree.process_frame
			for panel: ChunkyPanel in [board_panel, sign_panel]:
				panel.reset_size()
			await tree.process_frame
			for line: PixelLabel in lines:
				t.eq(line.text, words, "it's the widest note that's measured")
				t.ok(line.size.x <= line.wraps_at + 0.5, "the paragraph is no wider than its panel: %s" % words)
			fits(t, board_panel, room, "menu board at %s: %s" % [scale, words])
			fits(t, sign_panel, room, "sign at %s: %s" % [scale, words])
			t.ok(sign_panel.get_global_rect().end.y <= room.y - Hud.MARGIN + 0.5, "the sign's list gives way at %s: %s" % [scale, sign_panel.get_global_rect()])
			board_panel.free()
			sign_panel.free()
	window.content_scale_mode = was[0]
	window.content_scale_factor = was[1]
	window.size = was[2]
	leave_session()
