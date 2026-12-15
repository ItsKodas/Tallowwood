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
	phone.show_app(PhonePanel.DELIVERY)
	await Engine.get_main_loop().process_frame
	fits(t, phone, "the delivery list, with six orders coming")
	for who in Pages.BUSINESSES:
		phone.delivery().show_one(who)
		await Engine.get_main_loop().process_frame
		fits(t, phone, who)
	phone.show_app(PhonePanel.BUSINESS)
	await Engine.get_main_loop().process_frame
	fits(t, phone, "business with nobody")
	land.state.staff = {"Narelle": {"look": 7, "job": "counter", "post": 0, "start": 9, "end": 17, "worked": 0.0}, "Stavros": {"look": 8, "job": "prep", "post": 0, "start": 22, "end": 6, "worked": 0.0}}
	land.state.report = {"day": 1, "profit": -1234}
	land.state.takings = {"day": land.state.day, "paid": 98765}
	await Engine.get_main_loop().process_frame
	fits(t, phone, "business with two staff")
	phone.free()
	leave_session()


func test_business_sets_staff(t):
	in_session()
	land.state.staff = {"Narelle": {"look": 7, "job": "counter", "post": 0, "start": 9, "end": 17, "worked": 0.0}}
	var phone: PhonePanel = await shown(PhonePanel.new(PhonePanel.BUSINESS))
	var asked := []
	var hear := func(action, _why): asked.append(action)
	Session.answered.connect(hear)
	phone.business().job_button("Narelle").pressed.emit()
	Session.answered.disconnect(hear)
	t.eq(asked, ["staff_set"], "")
	t.eq(land.state.staff.Narelle.job, "prep", "swapped to the other job")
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
