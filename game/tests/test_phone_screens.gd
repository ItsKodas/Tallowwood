extends "res://tests/helper.gd"

# The phone on screen: every app fits the smallest window, and its buttons ask for the right things.

const ROOM := UiSize.LEAST_ROOM - Vector2.ONE * Hud.MARGIN * 2.0

var _was := []


func in_session() -> void:
	# A real window, the smallest there is, with a unit to each pixel, so words are as big as they would be.
	var root: Window = Engine.get_main_loop().root
	_window = [root.size, root.content_scale_size]
	root.size = Vector2i(UiSize.LEAST_ROOM)
	root.content_scale_size = Vector2i(UiSize.LEAST_ROOM)
	start([SAM])
	land.state.hour = 10.0
	land.state.money = 5000
	_was = [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = SAM
	Session.world = land


var _window := []


func leave_session() -> void:
	var root: Window = Engine.get_main_loop().root
	root.size = _window[0]
	root.content_scale_size = _window[1]
	Session.state = _was[0]
	Session.me = _was[1]
	Session.world = _was[2]


# On screen for a couple of frames, laid out for the smallest window.
func shown(phone: PhonePanel) -> PhonePanel:
	var tree: SceneTree = Engine.get_main_loop()
	tree.root.add_child(phone)
	for frame in 3:
		phone.fit(ROOM)
		await tree.process_frame
	return phone


# Whether it's all inside the smallest window, and nothing's pushed the screen wider than the phone.
func fits(t, phone: PhonePanel, what: String) -> void:
	phone.fit(ROOM)
	var size := phone.get_combined_minimum_size()
	t.ok(size.x <= ROOM.x and size.y <= ROOM.y, "%s fits: %s" % [what, size])
	t.ok(phone.screen_width() <= PhonePanel.SCREEN_WIDTH + 0.5, "%s is no wider than the screen: %s" % [what, phone.screen_width()])


func test_every_screen_fits(t):
	in_session()
	for i in Pages.MOST_ORDERS:
		land.state.orders[100 + i] = {"from": Pages.BUSINESSES.keys()[i], "goods": {"stone": 3, "gravel": 2, "bricks": 1, "glass": 4}, "paid": 99, "by": "Somebody Long", "due": 300.0, "is_out": false}
	var phone: PhonePanel = await shown(PhonePanel.new())
	fits(t, phone, "home")
	var home_size := phone.get_combined_minimum_size()
	t.ok(home_size.y > home_size.x * 1.25, "an upright handset, even with little on it: %s" % home_size)
	phone.show_app(PhonePanel.DELIVERY)
	await Engine.get_main_loop().process_frame
	fits(t, phone, "the delivery list, with six orders coming")
	for who in Pages.BUSINESSES:
		phone.delivery().show_one(who)
		await Engine.get_main_loop().process_frame
		fits(t, phone, who)
	land.state.staff = {"Narelle": {"look": 7, "job": "counter", "post": 0, "start": 9, "end": 17, "worked": 0.0}, "Stavros": {"look": 8, "job": "prep", "post": 0, "start": 22, "end": 6, "worked": 0.0}}
	phone.show_app(PhonePanel.CONTACTS)
	await Engine.get_main_loop().process_frame
	fits(t, phone, "contacts with nobody")
	for i in Phone.MOST_CONTACTS:
		land.phone.add_contact(SAM, 300 + i, "caravan", false)
	await Engine.get_main_loop().process_frame
	fits(t, phone, "twelve contacts")
	land.state.staff.Narelle.look = 300
	phone.contacts().show_one(300)
	await Engine.get_main_loop().process_frame
	fits(t, phone, "one contact")
	phone.free()
	leave_session()


func test_contact_buttons_ask(t):
	in_session()
	land.phone.add_contact(SAM, 300, "ute", false)
	put("help_wanted", Vector2i(18, 7))
	var phone: PhonePanel = await shown(PhonePanel.new(PhonePanel.CONTACTS))
	var asked := []
	var hear := func(action, _why): asked.append(action)
	Session.answered.connect(hear)
	var app := phone.contacts()
	app.show_one(300)
	app.ring_button.pressed.emit()
	app.show_one(300)
	app.work_button.pressed.emit()
	app.show_one(300)
	app.drop_button.pressed.emit()
	t.eq(asked, ["ring", "offer_work"], "a ring, an offer, and nothing yet for one click on Delete")
	t.ok(land.state.contacts[SAM].has(300), "still there")
	app.drop_button.pressed.emit()
	t.eq(asked.back(), "drop_contact", "the second click deletes")
	t.eq(land.state.contacts[SAM], {}, "")
	Session.answered.disconnect(hear)
	phone.free()
	leave_session()


func test_offer_work_greyed(t):
	in_session()
	land.phone.add_contact(SAM, 300, "ute", false)
	var phone: PhonePanel = await shown(PhonePanel.new(PhonePanel.CONTACTS))
	phone.contacts().show_one(300)
	await Engine.get_main_loop().process_frame
	t.ok(phone.contacts().work_button.disabled, "no sign, so no offering work")
	t.eq(phone.contacts().work_why.text, Phone.NO_SIGN, "and it says why")
	land.state.staff = {"Narelle": {"look": 300, "job": "counter", "post": 0, "start": 9, "end": 17, "worked": 0.0}}
	phone.contacts().show_one(300)
	await Engine.get_main_loop().process_frame
	t.eq(phone.contacts().work_button, null, "nobody offers work to someone who works here")
	phone.free()
	leave_session()


func test_delivery_orders_as_before(t):
	in_session()
	var phone: PhonePanel = await shown(PhonePanel.new(PhonePanel.DELIVERY))
	var app := phone.delivery()
	app.show_one("seeds")
	await Engine.get_main_loop().process_frame
	app._boxes.radish_seeds.many = 3
	app.refresh()
	t.ok(not app._order.disabled, "something picked")
	app._order.pressed.emit()
	var orders: Array = land.state.orders.values()
	t.eq(orders.size(), 1, "")
	t.eq([orders[0].from, orders[0].goods, orders[0].paid], ["seeds", {"radish_seeds": 3}, 3 + Pages.fee("seeds", Pages.STANDARD)], "Dot's, three radish seeds, standard")
	t.eq(app.from, "", "and back to everyone")
	phone.free()
	leave_session()


func test_why_not_is_unchanged(t):
	start()
	land.state.money = 10
	t.eq(DeliveryApp.why_not(land.state, {}, 0), "", "")
	t.eq(DeliveryApp.why_not(land.state, {"stone": Things.STACK * (Pages.STACKS + 1)}, 0), Orders.TOO_MUCH % [Pages.STACKS + 1, Pages.STACKS], "")
	t.eq(DeliveryApp.why_not(land.state, {"stone": 1}, 11), "That's more than the $10 we have.", "")
	for i in Pages.MOST_ORDERS:
		land.state.orders[i + 1] = {}
	t.eq(DeliveryApp.why_not(land.state, {"stone": 1}, 1), Orders.TOO_MANY % Pages.MOST_ORDERS, "")


func test_no_yellow_pages_left(t):
	var found := []
	var folders := ["res://"]
	while not folders.is_empty():
		var folder: String = folders.pop_back()
		for sub in DirAccess.get_directories_at(folder):
			if not sub in ["tests", ".godot"]:
				folders.append(folder.path_join(sub))
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".gd") and "Yellow Pages" in FileAccess.get_file_as_string(folder.path_join(file)):
				found.append(file)
	t.eq(found, [], "")


func put(what: String, cell: Vector2i) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": what, "cell": cell, "turn": 0, "left": 0, "by": SAM}})
	return id


# Finishing a call puts the phone back, but a call cut short by leaving or the morning doesn't.
func test_phone_back_after_a_call(t):
	var tree: SceneTree = Engine.get_main_loop()
	in_session()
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
	for frame in 2:
		await tree.process_frame
	var call := {"do": "call", "by": SAM, "id": 500, "lines": Phone.call_lines(land.state, "yes", 500)}
	Session.changed.emit(call)
	await tree.process_frame
	t.ok(main.talk != null, "the call shows")
	main.talk.finished.emit()
	await tree.process_frame
	t.ok(main.panel is PhonePanel and main.panel.app == PhonePanel.CONTACTS, "back on Contacts after")
	main.close_panel()
	Session.changed.emit(call)
	await tree.process_frame
	main.end_talk()
	await tree.process_frame
	t.eq(main.panel, null, "not when the call was cut short")
	Session.changed.emit({"do": "drove_by", "by": SAM, "id": 500})
	Session.changed.emit({"do": "drove_by", "by": "Jo", "id": 501})
	t.eq(main.around.news.showing().filter(func(words): return words.contains("drove by")), [Phone.DROVE_BY % RestTalk.name_of(land.state, 500)], "whoever rang hears they drove by")
	Session.changed.emit({"do": "drove_by", "by": SAM, "id": 501, "why": "park"})
	t.eq(main.around.news.showing().filter(func(words): return words.contains("Nowhere to park")), [Phone.DROVE_BY_PARK % RestTalk.name_of(land.state, 501)], "and when there was nowhere to park")
	main.free()
	DirAccess.remove_absolute("user://test_view.cfg")
	leave_session()


# A left click on the parking map, at a spot on the ground.
func click_map(map: ParkingMap, ground: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = map.to_window(ground) / map._scale
	map._gui_input(event)


func move_map(map: ParkingMap, ground: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = map.to_window(ground) / map._scale
	map._gui_input(event)


func test_parking_app_fits(t):
	in_session()
	var phone: PhonePanel = await shown(PhonePanel.new(PhonePanel.PARKING))
	fits(t, phone, "parking with no bays")
	t.eq(spilled(phone), [], "nothing spills out with no bays")
	var long := put("long_bay", Vector2i(4, -2))
	land.state.builds[long].turn = 1
	land.state.builds[long].parks = "deliveries"
	land.state.no_parking = {}
	for x in Plot.SIZE.x:
		land.state.no_parking[x] = "Somebody Long"
	phone.parking().pick(long)
	phone.parking()._is_stale = true
	for frame in 3:
		await Engine.get_main_loop().process_frame
	fits(t, phone, "a long delivery bay picked, the road all marked, and warnings")
	t.eq(spilled(phone), [], "nothing spills out with a bay picked and warnings")
	t.ok(phone.parking().setting_button("big_rigs") != null, "a long bay can be for big rigs")
	t.ok(phone.parking().setting_button("big_rigs").is_visible_in_tree(), "and its buttons show")
	phone.free()
	leave_session()


func test_parking_app_asks(t):
	in_session()
	var bay := put("parking_bay", Vector2i(20, -2))
	land.state.builds[bay].turn = 1
	var phone: PhonePanel = await shown(PhonePanel.new(PhonePanel.PARKING))
	var app := phone.parking()
	# The map shows only part of the road now: the part round where these tests play.
	app.map.look_along(Plot.START.x + PLAYS_AT.x)
	var asked := []
	var hear := func(action, _why): asked.append(action)
	Session.answered.connect(hear)
	click_map(app.map, Parking.drawn_middle(land.state.builds[bay]), true)
	click_map(app.map, Parking.drawn_middle(land.state.builds[bay]), false)
	t.eq(app.map.picked_id, bay, "clicking a bay picks it")
	app.refresh()
	t.eq(app.setting_button("big_rigs"), null, "a parking bay isn't for big rigs")
	app.setting_button("closed").pressed.emit()
	t.eq(Parking.setting(land.state.builds[bay]), "closed", "its setting changes")
	click_map(app.map, Vector2(5.5, -1.5), true)
	move_map(app.map, Vector2(8.5, -5.0))
	t.eq(asked, ["parking"], "nothing's sent while dragging")
	t.ok(app.map.marks_now().has(7), "but it shows on my phone")
	click_map(app.map, Vector2(8.5, -5.0), false)
	t.eq(asked, ["parking", "no_parking"], "one ask when the drag ends")
	t.eq(land.state.no_parking.keys(), [5, 6, 7, 8], "")
	t.eq(land.state.no_parking[5], SAM, "marked by me")
	click_map(app.map, Vector2(6.5, -1.0), true)
	click_map(app.map, Vector2(7.5, -1.0), false)
	t.eq(land.state.no_parking.keys(), [5, 8], "starting on a mark clears it")
	click_map(app.map, Vector2(30.5, 5.0), true)
	click_map(app.map, Vector2(33.5, 5.0), false)
	t.eq(asked.size(), 3, "a click on the land does nothing")
	Session.answered.disconnect(hear)
	phone.free()
	leave_session()


func test_parking_words_fit_with_the_longest_name(t):
	in_session()
	land.state.no_parking = {10: "WWWWWWWWWWWWWWWW"}
	put("gravel_path", Vector2i(30, 0))
	put("gravel_path", Vector2i(30, 1))
	var phone: PhonePanel = await shown(PhonePanel.new(PhonePanel.PARKING))
	var app := phone.parking()
	app.map.look_along(Plot.START.x + PLAYS_AT.x)
	app._is_stale = true
	for at in [Vector2(10.5, -1.5), Vector2(20.5, -1.5), Vector2(30.5, -1.5)]:
		move_map(app.map, at)
		app.refresh()
		await Engine.get_main_loop().process_frame
		fits(t, phone, "pointing at %s: %s" % [at, app._pointing.text])
	t.eq(app._pointing.text, ParkingApp.PATH_END, "a path to the road says so")
	phone.free()
	leave_session()


# Car parks on the phone.

func warnings_of(app: ParkingApp) -> Array:
	return app._warnings.get_children().map(func(part: PixelLabel) -> String: return part.text)


func lay(what: String, cell: Vector2i, turn := 0) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": what, "cell": cell, "turn": turn, "left": 0, "by": SAM}})
	return id


func lay_area(from: Vector2i, to: Vector2i) -> void:
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			lay("driveway", Vector2i(x, y))


func test_parking_app_lists_unused_spaces(t):
	in_session()
	var kit = preload("res://tests/test_car_parks.gd").new()
	var leave: Array = []
	for y in range(10, 16):
		for x in [18, 19]:
			leave.append(Vector2i(x, y))
	kit.sample(-1, leave)
	land = kit.land
	Session.state = land.state
	Session.world = land
	var phone: PhonePanel = await shown(PhonePanel.new(PhonePanel.PARKING))
	var app := phone.parking()
	app._is_stale = true
	app.refresh()
	await Engine.get_main_loop().process_frame
	# The gap cuts off the 8 spaces left of it, and the 2 beside it face no lane. Cars can't drive out of (20, 16) or into
	# the two hard against the lane's right end, (34, 6) and (34, 16).
	t.eq(warnings_of(app), ["10 spaces unused: no way in", "2 spaces unused: doesn't face a lane", "1 space unused: no way out"], "one line for each reason")
	t.eq(app._count.text, "Parks %d tonight" % (Parking.capacity(land.state) + 10), "the 10 spaces cars can use count tonight")
	fits(t, phone, "unused spaces")
	phone.free()
	leave_session()


func test_parking_app_with_every_warning(t):
	in_session()
	land.state.no_parking = {}
	for x in Plot.SIZE.x:
		land.state.no_parking[x] = SAM
	# Facing grass.
	lay("car_space", Vector2i(60, 30))
	# No way in: a lane nobody can reach.
	lay_area(Vector2i(60, 50), Vector2i(65, 55))
	lay("car_space", Vector2i(60, 46), 2)
	# Too narrow for two-way.
	lay_area(Vector2i(70, 50), Vector2i(73, 55))
	lay("car_space", Vector2i(70, 46), 2)
	# An open area.
	lay_area(Vector2i(10, 50), Vector2i(20, 60))
	lay("car_space", Vector2i(10, 46), 2)
	var phone: PhonePanel = await shown(PhonePanel.new(PhonePanel.PARKING))
	var app := phone.parking()
	app._is_stale = true
	app.refresh()
	await Engine.get_main_loop().process_frame
	var warnings := warnings_of(app)
	t.eq(warnings.size(), 5, "no truck, no big rigs, and 3 lines for 4 reasons: %s" % [warnings])
	t.eq(warnings[-1], LaneMap.MORE_UNUSED % 2, "the last two reasons together")
	fits(t, phone, "every warning")
	t.eq(spilled(phone), [], "nothing spills out with every warning")
	phone.free()
	leave_session()


func test_the_longest_reason_fits_the_hover_line(t):
	in_session()
	for words in [LaneMap.OPEN_AREA, LaneMap.two_way_words(5), ParkingApp.DRIVEWAY_END, LaneMap.NO_WAY_IN, LaneMap.NOT_FACING]:
		t.ok(Brush.words_size(words, -1.0, Brush.WORDS - 1).x <= PhonePanel.SCREEN_WIDTH, "fits on one line: %s" % words)
	leave_session()


func test_parking_app_with_nothing_built(t):
	in_session()
	var phone: PhonePanel = await shown(PhonePanel.new(PhonePanel.PARKING))
	var app := phone.parking()
	var said := app._below.find_children("*", "PixelLabel", true, false).map(func(label: PixelLabel) -> String: return label.text)
	t.ok(ParkingApp.NO_PARKING_YET in said, "says how to start: %s" % [said])
	t.ok(ParkingApp.HOW.ends_with("Nobody parks across a path or road to the highway. The wheel slides along the highway."), "")
	fits(t, phone, "nothing built")
	phone.free()
	leave_session()


func test_parking_app_hover_words(t):
	in_session()
	var kit = preload("res://tests/test_car_parks.gd").new()
	kit.sample(-1)
	land = kit.land
	Session.state = land.state
	Session.world = land
	var phone: PhonePanel = await shown(PhonePanel.new(PhonePanel.PARKING))
	var app := phone.parking()
	app.map.look_along(22.0)
	app._is_stale = true
	app.refresh()
	move_map(app.map, Vector2(22.5, -1.5))
	app.refresh()
	t.eq(app._pointing.text, ParkingApp.DRIVEWAY_END, "the way in")
	t.ok(app.map.driveway_ends.has(22), "tinted on the map")
	move_map(app.map, Vector2(13.0, 18.0))
	app.refresh()
	t.eq(app._pointing.text, ParkingApp.CAR_SPACE, "a space cars use")
	# The space hard against the lane's end: step 1 has nothing against it, but there's no route in.
	var why := CarParkRoute.why_not(LaneMap.of(land.state), Vector2i(10, 16))
	move_map(app.map, Vector2(11.0, 18.0))
	app.refresh()
	t.ok(why != "", "cars can't use the end space")
	t.eq(app._pointing.text, why, "and pointing at it says why")
	phone.free()
	leave_session()


# Storage and Parking turn the phone sideways.

# Sized and placed as Main does it, in the room it's given.
func laid(phone: PhonePanel, within := ROOM) -> void:
	phone.room = within
	phone.fit(within)
	phone.reset_size()
	phone.position = ((within - phone.size) / 2.0).round().max(Vector2.ZERO)


# Once it's finished turning.
func turned(phone: PhonePanel, within := ROOM) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	await tree.create_timer(PhonePanel.TURN_SECONDS + 0.1).timeout
	for frame in 3:
		laid(phone, within)
		await tree.process_frame
	laid(phone, within)


func is_near(size: Vector2, want: Vector2) -> bool:
	return absf(size.x - want.x) <= 4.0 and absf(size.y - want.y) <= 4.0


# How much of it shows, with everything it's in.
func shows(item: CanvasItem) -> float:
	var alpha := 1.0
	while item != null:
		alpha *= item.modulate.a * item.self_modulate.a
		item = item.get_parent() as CanvasItem
	return alpha


# Every control showing in the phone that isn't inside it. What's in a scroll is clipped to it, so only the scroll counts.
func spilled(phone: PhonePanel) -> Array:
	var outside := phone.get_global_rect().grow(0.5)
	var scrolls := phone.find_children("*", "ScrollContainer", true, false)
	return phone.find_children("*", "Control", true, false).filter(func(part: Control) -> bool:
		return part.is_visible_in_tree() and not scrolls.any(func(scroll: Node) -> bool: return scroll.is_ancestor_of(part)) \
			and not outside.encloses(part.get_global_rect())).map(func(part: Control) -> String:
			return "%s %s" % [part.get_class(), part.get_global_rect()])


func test_storage_turns_the_phone_sideways(t):
	in_session()
	var phone: PhonePanel = await shown(PhonePanel.new())
	laid(phone)
	var upright := phone.size
	t.ok(PhonePanel.APPS.keys().find(PhonePanel.STORAGE) == PhonePanel.APPS.keys().find(PhonePanel.PARKING) + 1, "on the home screen after Parking")
	t.eq(PhonePanel.APPS[PhonePanel.STORAGE], {"name": "Storage", "icon": "crate"}, "")
	phone.show_app(PhonePanel.STORAGE)
	t.ok(phone.is_sideways, "sideways for Storage")
	t.ok(phone.storage() != null, "the Storage app is open")
	await Engine.get_main_loop().process_frame
	t.ok(phone.rotation != 0.0, "it turns")
	var words := phone.find_children("*", "PixelLabel", true, false).filter(func(label: PixelLabel) -> bool: return label.is_visible_in_tree() and shows(label) > 0.0)
	t.eq(words.map(func(label: PixelLabel) -> String: return label.text), [], "no words show while it's turning")
	await turned(phone)
	t.eq(phone.rotation, 0.0, "and it's done turning")
	t.eq(phone.scale, Vector2.ONE, "")
	var wide := (UiSize.LEAST_ROOM * PhonePanel.WIDE_SHARE).min(ROOM)
	t.ok(is_near(phone.size, wide), "%s, near %s" % [phone.size, wide])
	t.ok(Rect2(Vector2.ZERO, UiSize.LEAST_ROOM).encloses(phone.get_global_rect()), "inside the window: %s" % phone.get_global_rect())
	t.ok(not phone._scroll.is_ancestor_of(phone.storage()), "the screen doesn't scroll: the wheel's for the map")
	t.eq(shows(phone.storage()), 1.0, "the app shows once it's sideways")
	t.eq(spilled(phone), [], "nothing spills out")
	phone.back_button.pressed.emit()
	t.ok(not phone.is_sideways, "Back turns it upright")
	t.eq(phone.app, PhonePanel.HOME, "")
	await turned(phone)
	t.eq(phone.rotation, 0.0, "")
	t.ok(absf(phone.size.x - upright.x) <= 0.5, "as wide as before: %s, was %s" % [phone.size, upright])
	fits(t, phone, "home after Storage")
	phone.free()
	leave_session()


func test_parking_turns_the_phone_sideways(t):
	in_session()
	var bay := put("parking_bay", Vector2i(20, -2))
	land.state.builds[bay].turn = 1
	var phone: PhonePanel = await shown(PhonePanel.new())
	laid(phone)
	var upright := phone.size
	phone.show_app(PhonePanel.PARKING)
	t.ok(phone.is_sideways, "sideways for Parking")
	t.ok(phone.parking() != null, "the Parking app is open")
	await Engine.get_main_loop().process_frame
	t.ok(phone.rotation != 0.0, "it turns, as it does for Storage")
	await turned(phone)
	t.eq(phone.rotation, 0.0, "and it's done turning")
	var wide := (UiSize.LEAST_ROOM * PhonePanel.WIDE_SHARE).min(ROOM)
	t.ok(is_near(phone.size, wide), "%s, near %s" % [phone.size, wide])
	t.ok(not phone._scroll.is_ancestor_of(phone.parking()), "the screen doesn't scroll: the wheel's for the road")
	t.eq(shows(phone.parking()), 1.0, "the app shows once it's sideways")
	t.eq(spilled(phone), [], "nothing spills out")
	var app := phone.parking()
	var map := app.map
	# The map has the room beside the panel: bigger than it was upright, and all of it drawn.
	t.ok(map.size.x > PhonePanel.SCREEN_WIDTH, "the map's wider than the upright screen: %s" % map.size)
	t.ok(map.get_global_rect().end.x <= app.panel.get_global_rect().position.x, "the panel's beside it")
	t.ok(map.tile * map.view.size.x >= map.window.x - 0.5 and map.tile * map.view.size.y >= map.window.y - 0.5, "the road and land fill it: %s tiles of %d" % [map.view.size, map.tile])
	t.ok(map.view.size.x >= ParkingMap.WIDE and map.view.size.y >= ParkingMap.TALL, "at least as much road and land as before: %s" % map.view.size)
	t.ok(map.tile > floori(PhonePanel.SCREEN_WIDTH / ParkingMap.WIDE), "bays are bigger to click: %d" % map.tile)
	# A click on the bay, where it's drawn now, still picks it.
	map.look_along(Parking.drawn_middle(land.state.builds[bay]).x)
	click_map(map, Parking.drawn_middle(land.state.builds[bay]), true)
	click_map(map, Parking.drawn_middle(land.state.builds[bay]), false)
	t.eq(map.picked_id, bay, "clicking a bay picks it")
	app.refresh()
	t.ok(app.setting_button("closed") != null and app.setting_button("closed").is_visible_in_tree(), "its buttons show in the panel")
	for frame in 2:
		await Engine.get_main_loop().process_frame
	t.eq(spilled(phone), [], "nothing spills out with a bay picked")
	phone.back_button.pressed.emit()
	t.ok(not phone.is_sideways, "Back turns it upright")
	t.eq(phone.app, PhonePanel.HOME, "")
	await turned(phone)
	t.eq(phone.rotation, 0.0, "")
	t.ok(absf(phone.size.x - upright.x) <= 0.5, "as wide as before: %s, was %s" % [phone.size, upright])
	fits(t, phone, "home after Parking")
	phone.free()
	leave_session()


# The wheel slides the road along, and stops at either end of it.
func test_parking_wheel_slides_the_road(t):
	in_session()
	var phone: PhonePanel = await shown(PhonePanel.new(PhonePanel.PARKING))
	await turned(phone)
	var map := phone.parking().map
	var middle := map.size / 2.0
	var wheel := func(button: MouseButton) -> void:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = true
		event.position = middle
		map._gui_input(event)
	map.look_along(Plot.SIZE.x / 2.0)
	var was := map.view.position.x
	wheel.call(MOUSE_BUTTON_WHEEL_UP)
	t.near(map.view.position.x, was + ParkingMap.SLIDES, "up slides it one way")
	wheel.call(MOUSE_BUTTON_WHEEL_DOWN)
	wheel.call(MOUSE_BUTTON_WHEEL_DOWN)
	t.near(map.view.position.x, was - ParkingMap.SLIDES, "down the other")
	for i in 40:
		wheel.call(MOUSE_BUTTON_WHEEL_UP)
	t.ok(map.view.end.x <= Plot.SIZE.x + 0.001, "it stops at one end of the road: %s" % map.view)
	t.ok(absf(map.to_window(Vector2(map.view.position.x, ParkingMap.FROM)).x - map.window.x) <= 0.5, "the road reaches the map's edge, no further: %s" % map.view)
	for i in 40:
		wheel.call(MOUSE_BUTTON_WHEEL_DOWN)
	t.near(map.view.position.x, 0.0, "and at the other")
	phone.free()
	leave_session()


# The map keeps the same bit of road in the middle as the window changes, and grows its tiles to fill the room.
func test_parking_map_grows_with_the_window(t):
	in_session()
	var root: Window = Engine.get_main_loop().root
	var phone: PhonePanel = await shown(PhonePanel.new(PhonePanel.PARKING))
	var map := phone.parking().map
	map.look_along(40.0)
	await turned(phone)
	var small := map.tile
	var middle := map.view.get_center().x
	var window := Vector2(1600.0, 900.0)
	root.size = Vector2i(window)
	root.content_scale_size = Vector2i(window)
	var room: Vector2 = window - Vector2.ONE * Hud.MARGIN * 2.0
	for frame in 3:
		laid(phone, room)
		await Engine.get_main_loop().process_frame
	laid(phone, room)
	t.ok(map.tile > small, "bigger tiles with more room: %d, was %d" % [map.tile, small])
	t.ok(absf(map.view.get_center().x - middle) <= 1.0, "still looking along the same road: %s, was %s" % [map.view.get_center().x, middle])
	t.ok(map.view.size.x >= ParkingMap.WIDE and map.view.size.y >= ParkingMap.TALL, "%s" % map.view.size)
	t.eq(spilled(phone), [], "nothing spills out")
	phone.free()
	leave_session()


func test_sideways_phone_fits_the_smallest_window(t):
	for which in PhonePanel.SIDEWAYS:
		await _sideways_fits(t, which)


func _sideways_fits(t, which: String) -> void:
	in_session()
	var root: Window = Engine.get_main_loop().root
	var phone: PhonePanel = await shown(PhonePanel.new(which))
	t.ok(phone.is_sideways, "opens sideways on " + which)
	for window in [UiSize.LEAST_ROOM, Vector2(1600.0, 900.0), UiSize.LEAST_ROOM]:
		root.size = Vector2i(window)
		root.content_scale_size = Vector2i(window)
		var room: Vector2 = window - Vector2.ONE * Hud.MARGIN * 2.0
		for frame in 3:
			laid(phone, room)
			await Engine.get_main_loop().process_frame
		laid(phone, room)
		var want: Vector2 = (window * PhonePanel.WIDE_SHARE).min(room)
		t.ok(is_near(phone.size, want), "%s at %s: %s, near %s" % [which, window, phone.size, want])
		t.ok(Rect2(Vector2.ZERO, window).encloses(phone.get_global_rect()), "%s inside the window at %s" % [which, window])
		t.eq(spilled(phone), [], "%s: nothing spills out at %s" % [which, window])
	phone.free()
	leave_session()


func test_other_apps_stay_upright(t):
	in_session()
	var phone: PhonePanel = await shown(PhonePanel.new())
	t.ok(not phone.is_sideways, "home")
	for which in [PhonePanel.DELIVERY, PhonePanel.CONTACTS]:
		phone.show_app(PhonePanel.STORAGE)
		await turned(phone)
		phone.show_app(which)
		t.eq(phone.is_sideways, false, which)
		await turned(phone)
		t.eq(phone.rotation, 0.0, "")
		fits(t, phone, which + " after Storage")
	phone.free()
	leave_session()


func test_reopening_comes_back_sideways(t):
	var tree: SceneTree = Engine.get_main_loop()
	in_session()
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
	for frame in 2:
		await tree.process_frame
	main.toggle_phone(PhonePanel.STORAGE)
	await tree.process_frame
	t.ok(main.panel is PhonePanel and main.panel.is_sideways, "Storage, sideways")
	var p := InputEventKey.new()
	p.physical_keycode = KEY_P
	p.pressed = true
	main._hear_key(p)
	await tree.process_frame
	t.eq(main.panel, null, "P closes it")
	main._hear_key(p)
	for frame in 3:
		await tree.process_frame
	t.ok(main.panel is PhonePanel, "P opens it again")
	t.eq(main.panel.app, PhonePanel.STORAGE, "on Storage")
	t.ok(main.panel.is_sideways, "sideways")
	# Between the clock in the corner and the hotbar.
	var top := main.hud.corner().end.y
	var room := Vector2(main.size.x, main.hud.top_of_bar() - top) - Vector2.ONE * Hud.MARGIN
	var wide := (UiSize.LEAST_ROOM * PhonePanel.WIDE_SHARE).min(room)
	t.ok(is_near(main.panel.size, wide), "%s, near %s" % [main.panel.size, wide])
	var phone_rect: Rect2 = main.panel.get_global_rect()
	t.ok(Rect2(0.0, top, main.size.x, main.hud.top_of_bar() - top).encloses(phone_rect), "under the clock and above the hotbar: %s" % phone_rect)
	t.ok(not phone_rect.intersects(main.hud.corner()), "the clock shows: %s" % main.hud.corner())
	main.close_panel()
	main.free()
	DirAccess.remove_absolute("user://test_view.cfg")
	leave_session()


func test_back_goes_up_one_screen(t):
	in_session()
	var phone: PhonePanel = await shown(PhonePanel.new(PhonePanel.DELIVERY))
	phone.delivery().show_one(Pages.BUSINESSES.keys()[0])
	phone.go_back()
	t.eq([phone.app, phone.delivery().from], [PhonePanel.DELIVERY, ""], "back to the delivery list")
	phone.go_back()
	t.eq(phone.app, PhonePanel.HOME, "then home")
	phone.free()
	# What it let go of is freed by the next frame, and mustn't hear the window shrink first.
	await Engine.get_main_loop().process_frame
	leave_session()


func test_back_on_home_does_nothing_and_is_faded(t):
	in_session()
	var phone: PhonePanel = await shown(PhonePanel.new())
	t.ok(phone.back_button.disabled, "faded on the home screen")
	phone.go_back()
	t.eq(phone.app, PhonePanel.HOME, "and does nothing there")
	phone.show_app(PhonePanel.DELIVERY)
	t.ok(not phone.back_button.disabled, "lit in an app")
	phone.free()
	await Engine.get_main_loop().process_frame
	leave_session()


func test_home_goes_home_from_any_app(t):
	in_session()
	var phone: PhonePanel = await shown(PhonePanel.new())
	for which in PhonePanel.APPS:
		phone.show_app(which)
		phone.go_home()
		await turned(phone)
		t.eq([phone.app, phone.is_sideways], [PhonePanel.HOME, false], "home from %s" % which)
	phone.free()
	leave_session()


func test_no_back_at_the_top(t):
	in_session()
	var phone: PhonePanel = await shown(PhonePanel.new())
	for which in PhonePanel.APPS:
		phone.show_app(which)
		await turned(phone)
		var backs := phone.find_children("*", "ChunkyButton", true, false).filter(func(button: ChunkyButton) -> bool: return button.parts.has({"words": "Back"}))
		t.eq(backs.size(), 0, "no Back button in %s" % which)
	phone.free()
	leave_session()


func test_close_names_the_phone_key(t):
	in_session()
	var phone: PhonePanel = await shown(PhonePanel.new())
	t.eq(phone.close_button.parts, [{"words": "Close"}, Keys.part("phone")], "Close and its key")
	var shut := [0]
	phone.closed.connect(func(): shut[0] += 1)
	phone.close_button.pressed.emit()
	t.eq(shut[0], 1, "closed once")
	phone.free()
	leave_session()


func test_bar_tips_are_pixel_text(t):
	in_session()
	var phone: PhonePanel = await shown(PhonePanel.new())
	var want: String = Brush.tip("x").get_class()
	t.eq(phone.back_button._make_custom_tooltip("Back").get_class(), want, "Back's tip is pixel text")
	t.eq(phone.home_button._make_custom_tooltip("Home").get_class(), want, "Home's tip is pixel text")
	phone.free()
	leave_session()


# Sideways, the bar runs the whole height of the phone: Back at the top, Home in the middle, Close at the bottom.
func test_sideways_bar_spreads_end_to_end(t):
	in_session()
	var phone: PhonePanel = await shown(PhonePanel.new(PhonePanel.STORAGE))
	await turned(phone)
	t.ok(phone.is_sideways, "sideways")
	var bar := phone._bar.get_global_rect()
	var back := phone.back_button.get_global_rect()
	var home := phone.home_button.get_global_rect()
	var close := phone.close_button.get_global_rect()
	t.ok(bar.size.y >= phone._screen.size.y - 1.0, "the bar is as tall as the screen: %s, %s" % [bar.size.y, phone._screen.size.y])
	t.ok(back.position.y - bar.position.y <= 1.0, "Back at the top: %s in %s" % [back, bar])
	t.ok(bar.end.y - close.end.y <= 1.0, "Close at the bottom: %s in %s" % [close, bar])
	t.ok(absf(home.get_center().y - bar.get_center().y) <= 2.0, "Home in the middle: %s in %s" % [home, bar])
	phone.free()
	leave_session()


# Back and Home are drawn big both ways up, so they're easy to hit.
func test_back_and_home_are_big(t):
	in_session()
	var tree: SceneTree = Engine.get_main_loop()
	var plain := PhonePanel.ArrowButton.new(func(): pass)
	var ring := PhonePanel.HomeButton.new(func(): pass)
	tree.root.add_child(plain)
	tree.root.add_child(ring)
	for app in [PhonePanel.HOME, PhonePanel.STORAGE]:
		var phone: PhonePanel = await shown(PhonePanel.new(app))
		await turned(phone)
		t.ok(phone.back_button.get_combined_minimum_size().y >= plain.get_combined_minimum_size().y * 1.3, "Back is big on %s: %s, plain %s" % [app, phone.back_button.get_combined_minimum_size(), plain.get_combined_minimum_size()])
		t.ok(phone.home_button.get_combined_minimum_size().y >= ring.get_combined_minimum_size().y * 1.3, "Home is big on %s: %s, plain %s" % [app, phone.home_button.get_combined_minimum_size(), ring.get_combined_minimum_size()])
		phone.free()
	plain.free()
	ring.free()
	leave_session()


# Backspace is Back while the phone's open, and on the home screen it does nothing.
func test_backspace_goes_back(t):
	var tree: SceneTree = Engine.get_main_loop()
	in_session()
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
	for frame in 2:
		await tree.process_frame
	main.toggle_phone(PhonePanel.DELIVERY)
	await tree.process_frame
	var back := InputEventKey.new()
	back.physical_keycode = KEY_BACKSPACE
	back.pressed = true
	main._hear_key(back)
	await tree.process_frame
	t.ok(main.panel is PhonePanel, "still open")
	t.eq(main.panel.app, PhonePanel.HOME, "back to the home screen")
	main._hear_key(back)
	await tree.process_frame
	t.ok(main.panel is PhonePanel, "on the home screen it stays open")
	t.eq(main.panel.app, PhonePanel.HOME, "")
	t.eq(Keys.clashes(), [], "Backspace is shared with Undo a string, not a clash")
	main.free()
	leave_session()


# A game on screen with the phone's keys working, for the tests below.
func _main_with_phone() -> Main:
	var tree: SceneTree = Engine.get_main_loop()
	in_session()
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
	for frame in 2:
		await tree.process_frame
	return main


func _done_with(main: Main) -> void:
	main.close_panel()
	main.free()
	DirAccess.remove_absolute("user://test_view.cfg")
	PhonePanel.last_app = PhonePanel.HOME
	PhonePanel.last_page = null
	leave_session()


func _esc(main: Main) -> void:
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	main._unhandled_input(esc)
	await Engine.get_main_loop().process_frame


func _phone_key(main: Main) -> void:
	var tab := InputEventKey.new()
	tab.physical_keycode = KEY_TAB
	tab.keycode = KEY_TAB
	tab.pressed = true
	main._hear_key(tab)
	for frame in 2:
		await Engine.get_main_loop().process_frame


# Esc is Back on the phone: up one screen at a time, and it only puts the phone away from the home screen.
func test_esc_goes_back_and_closes_only_from_home(t):
	var main: Main = await _main_with_phone()
	var shop: String = Pages.BUSINESSES.keys()[0]
	main.toggle_phone(PhonePanel.DELIVERY)
	await Engine.get_main_loop().process_frame
	main.panel.delivery().show_one(shop)
	await _esc(main)
	t.ok(main.panel is PhonePanel, "Esc on a shop keeps the phone open")
	t.eq([main.panel.app, main.panel.delivery().from], [PhonePanel.DELIVERY, ""], "and goes back to the list")
	await _esc(main)
	t.ok(main.panel is PhonePanel, "Esc on the list keeps it open")
	t.eq(main.panel.app, PhonePanel.HOME, "and goes home")
	await _esc(main)
	t.eq(main.panel, null, "Esc on the home screen puts it away")
	_done_with(main)


# Tab puts the phone away and brings it back on the very page it was on.
func test_tab_brings_the_phone_back_where_it_was(t):
	var main: Main = await _main_with_phone()
	var shop: String = Pages.BUSINESSES.keys()[1]
	main.toggle_phone(PhonePanel.DELIVERY)
	await Engine.get_main_loop().process_frame
	main.panel.delivery().show_one(shop)
	await _phone_key(main)
	t.eq(main.panel, null, "Tab puts it away")
	await _phone_key(main)
	t.ok(main.panel is PhonePanel, "Tab gets it out")
	t.eq([main.panel.app, main.panel.delivery().from], [PhonePanel.DELIVERY, shop], "on the same shop")
	_done_with(main)


# Storage comes back on the tab it was on, with the same storage picked.
func test_tab_brings_storage_back_on_its_tab(t):
	var main: Main = await _main_with_phone()
	main.toggle_phone(PhonePanel.STORAGE)
	await Engine.get_main_loop().process_frame
	main.panel.storage().show_tab(StorageApp.ZONES_TAB)
	await _phone_key(main)
	await _phone_key(main)
	t.ok(main.panel is PhonePanel, "out again")
	t.eq([main.panel.app, main.panel.storage().tab], [PhonePanel.STORAGE, StorageApp.ZONES_TAB], "on the Zones tab")
	_done_with(main)


# Opening the phone at an app on purpose, as Set up does, starts that app afresh rather than where it was left.
func test_opening_at_an_app_starts_it_afresh(t):
	var main: Main = await _main_with_phone()
	main.toggle_phone(PhonePanel.DELIVERY)
	await Engine.get_main_loop().process_frame
	main.panel.delivery().show_one(Pages.BUSINESSES.keys()[0])
	main.close_panel()
	main.toggle_phone(PhonePanel.DELIVERY)
	await Engine.get_main_loop().process_frame
	t.eq(main.panel.delivery().from, "", "the list of everyone")
	_done_with(main)


# A shop that's no longer listed by the time the phone comes back out: the list instead.
func test_a_page_thats_gone_comes_back_as_the_list(t):
	in_session()
	PhonePanel.last_app = PhonePanel.DELIVERY
	PhonePanel.last_page = "no such shop"
	var phone: PhonePanel = await shown(PhonePanel.new(PhonePanel.DELIVERY, true))
	t.eq([phone.app, phone.delivery().from], [PhonePanel.DELIVERY, ""], "the list")
	phone.free()
	PhonePanel.last_app = PhonePanel.HOME
	PhonePanel.last_page = null
	await Engine.get_main_loop().process_frame
	leave_session()


# Leaving a game forgets where the phone was, so the next game's Tab doesn't open on a page of this one.
func test_leaving_a_game_forgets_the_phones_page(t):
	var main: Main = await _main_with_phone()
	main.toggle_phone(PhonePanel.DELIVERY)
	await Engine.get_main_loop().process_frame
	main.panel.delivery().show_one(Pages.BUSINESSES.keys()[1])
	main.empty()
	await Engine.get_main_loop().process_frame
	t.eq([PhonePanel.last_app, PhonePanel.last_page], [PhonePanel.HOME, null], "")
	_done_with(main)


# A bay number that's something else in this world isn't picked as a bay.
func test_parking_comes_back_only_to_a_bay(t):
	var main: Main = await _main_with_phone()
	var fridge := 9001
	land.state.builds[fridge] = {"what": "fridge", "cell": Vector2i(40, 10), "turn": 0}
	PhonePanel.last_app = PhonePanel.PARKING
	PhonePanel.last_page = fridge
	main.toggle_phone()
	await Engine.get_main_loop().process_frame
	t.eq([main.panel.app, main.panel.parking().map.picked_id], [PhonePanel.PARKING, 0], "on Parking, with nothing picked")
	land.state.builds.erase(fridge)
	_done_with(main)
