extends "res://tests/helper.gd"

# One person's controls on Y's Staff tab, opened with their card's Edit: the job switch and Works in, and what their card says.

const ROOM := UiSize.LEAST_ROOM - Vector2.ONE * Hud.MARGIN * 2.0

var _was := []
var _window := []


func in_session(staff: Dictionary) -> void:
	# A real window, the smallest there is, with a unit to each pixel, so words are as big as they would be.
	var root: Window = Engine.get_main_loop().root
	_window = [root.size, root.content_scale_size]
	root.size = Vector2i(UiSize.LEAST_ROOM)
	root.content_scale_size = Vector2i(UiSize.LEAST_ROOM)
	start([SAM])
	_was = [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = SAM
	Session.world = land
	land.state.staff = staff


func leave_session() -> void:
	var root: Window = Engine.get_main_loop().root
	root.size = _window[0]
	root.content_scale_size = _window[1]
	Session.state = _was[0]
	Session.me = _was[1]
	Session.world = _was[2]


func person(job: String, look := 7) -> Dictionary:
	return {"look": look, "job": job, "post": 0, "start": 9, "end": 17, "worked": 0.0}


# A zone made and named here. Gives its id.
func zone_called(called: String) -> int:
	var id: int = land.state.next_zone
	assert(land.request(SAM, "zone", {"do": "make"}) == "")
	assert(land.request(SAM, "zone", {"do": "rename", "id": id, "name": called}) == "")
	return id


func test_the_job_switch_has_every_job(t):
	in_session({"Mo": person("prep")})
	var app := StaffTab.new()
	t.eq(app.job_button("Mo", "prep"), null, "only their card till Edit")
	app.card_of("Mo").edit_button.pressed.emit()
	t.eq(Staff.JOBS.map(func(job): return app.job_button("Mo", job).parts[0].words), ["Whatever's needed", "Counter", "Prep", "Stocker", "Farmhand"], "")
	t.eq(Staff.JOBS.map(func(job): return app.job_button("Mo", job).is_main), [false, false, true, false, false], "")
	app.free()
	leave_session()


func test_works_in_is_each_zone_then_anywhere(t):
	in_session({"Mo": person("needed")})
	var cafe := zone_called("Cafe")
	var stall := zone_called("Stall")
	var app := StaffTab.new()
	app.edit("Mo")
	var zones := [cafe, stall, Staff.ANYWHERE]
	t.eq(zones.map(func(z): return app.zone_button("Mo", z).parts[0].words), ["Cafe", "Stall", "Anywhere"], "")
	t.eq(zones.map(func(z): return app.zone_button("Mo", z).is_main), [false, false, true], "no works_in: Anywhere")
	app.zone_button("Mo", stall).pressed.emit()
	t.eq(land.state.staff.Mo.works_in, stall, "")
	app.refresh()
	t.eq(app.zone_button("Mo", stall).is_main, true, "")
	land.request(SAM, "zone", {"do": "rename", "id": stall, "name": "Market"})
	app.refresh()
	t.eq(app.zone_button("Mo", stall).parts[0].words, "Market", "follows a new name")
	land.request(SAM, "zone", {"do": "delete", "id": stall})
	app.refresh()
	t.eq([app.zone_button("Mo", stall), app.zone_button("Mo", Staff.ANYWHERE).is_main], [null, true], "a deleted zone: Anywhere")
	app.free()
	leave_session()


func test_only_counter_and_prep_have_show_me_where(t):
	in_session({"Mo": person("stocker"), "Jo": person("counter", 8), "Al": person("needed", 9), "Bea": person("prep", 10)})
	var app := StaffTab.new()
	t.ok(app.find_children("*", "PixelLabel", true, false).any(func(l): return l.text == StaffTab.NOTE), "the note")
	var shown := []
	for name in land.state.staff:
		app.edit(name)
		for button in app.find_children("*", "ChunkyButton", true, false):
			if button.parts[0].get("words", "") in ["Show me where", "Move"] and button.get_parent().visible:
				shown.append(name)
	t.eq(shown, ["Jo", "Bea"], "")
	app.free()
	leave_session()


func lines_of(app: StaffTab) -> Array:
	return app.find_children("*", "PixelLabel", true, false).map(func(l): return l.text)


# The card says when picking a post moved Works in, and when someone else already works that till.
func test_the_card_says_when_works_in_moved_or_the_till_is_taken(t):
	in_session({"Jo": person("counter", 8), "Kim": person("counter", 8)})
	land.state.hour = 12.0
	var app := StaffTab.new()
	var taken := func() -> Array: return lines_of(app).filter(func(l): return l.ends_with("Helping out instead."))
	t.eq(taken.call(), [], "two Counter hands with no post share nothing")
	var till: int = land.state.next_id
	land.change({"do": "build", "id": till, "build": Plot.anywhere("counter", Vector2(12.5, 12.5), 0).merged({"left": 0, "by": SAM})})
	for name in ["Jo", "Kim"]:
		land.state.staff[name].post = till
	var stall := zone_called("Stall")
	app.refresh()
	t.eq(taken.call(), [StaffTab.TAKEN % ["Jo", "counter"]], "on Kim's card only")
	land.state.staff.Jo.end = 11
	app.refresh()
	t.eq(taken.call(), [], "Jo's off shift: Kim works it, and the card says nothing")
	land.state.staff.Jo.moved_to = stall
	app.refresh()
	t.ok(lines_of(app).has(StaffTab.MOVED % "Stall"), "")
	land.request(SAM, "zone", {"do": "delete", "id": stall})
	app.refresh()
	t.ok(not lines_of(app).any(func(l): return l.begins_with("Works in ") and l.ends_with("to match the post.")), "MOVED goes with its zone")
	t.ok(not StaffTab.MOVED.contains("they") and not StaffTab.TAKEN.contains("they"), "")
	app.free()
	leave_session()


func test_picking_stocker_sends_the_job(t):
	in_session({"Mo": person("counter")})
	var app := StaffTab.new()
	app.edit("Mo")
	var asked := []
	var hear := func(action, _why): asked.append(action)
	Session.answered.connect(hear)
	app.job_button("Mo", "counter").pressed.emit()
	t.eq(asked, [], "pressing theirs sends nothing")
	app.job_button("Mo", "stocker").pressed.emit()
	Session.answered.disconnect(hear)
	t.eq(asked, ["staff_set"], "")
	t.eq(land.state.staff.Mo.job, "stocker", "")
	app.free()
	leave_session()


# The smallest window at every UI size, the biggest included: Y fits, and the three buttons sit in the tab's width, whole.
func test_the_job_switch_fits(t):
	var tree: SceneTree = Engine.get_main_loop()
	var window := tree.root
	var was := [window.content_scale_mode, window.content_scale_factor, window.size]
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	window.size = Vector2i(UiSize.LEAST_ROOM)
	for steps in range(-4, 9):
		var scale := UiSize.pixels(UiSize.LEAST_ROOM, steps)
		window.content_scale_factor = scale
		var room := UiSize.LEAST_ROOM / scale - Vector2.ONE * Hud.MARGIN * 2.0
		start([SAM])
		_was = [Session.state, Session.me, Session.world]
		Session.state = land.state
		Session.me = SAM
		Session.world = land
		land.state.staff = {"Neville": person("needed"), "Neville 2": person("counter", 8), "Neville 3": person("prep", 9), "Neville 4": person("stocker", 7)}
		for each in 8:
			zone_called("W".repeat(Zones.NAME_LETTERS - 1) + "ABCDEFGH"[each])
		var panel := BusinessPanel.new(BusinessPanel.STAFF, 0)
		panel.room = room
		window.add_child(panel)
		for frame in 3:
			await tree.process_frame
		var size := panel.get_combined_minimum_size()
		t.ok(size.x <= room.x and size.y <= room.y, "fits the window at %s: %s of %s" % [scale, size, room])
		for name in land.state.staff:
			panel.staff_tab.edit(name)
			for frame in 2:
				await tree.process_frame
			var wide := panel.get_combined_minimum_size().x
			t.ok(wide <= room.x, "with %s's controls it's no wider than the window at %s: %s of %s" % [name, scale, wide, room.x])
			# Taken now: the cards may have needed a scroll bar, and one person's controls not.
			var tab_rect := panel.staff_tab.get_global_rect()
			t.ok(tab_rect.position.x >= panel.get_global_rect().position.x and tab_rect.end.x <= panel.get_global_rect().end.x, "the tab stays inside the panel at %s" % scale)
			var buttons: Array = Staff.JOBS.map(func(job): return panel.staff_tab.job_button(name, job))
			for zone in land.state.zones.keys() + [Staff.ANYWHERE]:
				buttons.append(panel.staff_tab.zone_button(name, zone))
			for button: ChunkyButton in buttons:
				t.ok(button.size.x + 0.5 >= Brush.new(button).line_size(button.parts).x, "%s's %s isn't trimmed at %s" % [name, button.parts[0].words, scale])
				t.ok(tab_rect.encloses(button.get_global_rect()), "%s's %s is inside the tab at %s" % [name, button.parts[0].words, scale])
		panel.free()
		Session.state = _was[0]
		Session.me = _was[1]
		Session.world = _was[2]
	window.content_scale_mode = was[0]
	window.content_scale_factor = was[1]
	window.size = was[2]
