extends "res://tests/helper.gd"

# The job switch in the Business app: Counter, Prep or Stocker, and what it shows for each.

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


func test_the_job_switch_has_three_choices(t):
	in_session({"Mo": person("prep")})
	var app := BusinessApp.new()
	var words := []
	for job in Staff.JOBS:
		var button := app.job_button("Mo", job)
		words.append(button.parts[0].words)
		t.eq(button.is_main, job == "prep", "only their own is main: %s" % job)
	t.eq(words, ["Counter", "Prep", "Stocker"], "")
	app.free()
	leave_session()


func test_picking_stocker_sends_the_job(t):
	in_session({"Mo": person("counter")})
	var app := BusinessApp.new()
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


func test_a_stocker_has_no_show_me_where(t):
	in_session({"Mo": person("stocker"), "Jo": person("counter", 8)})
	var app := BusinessApp.new()
	var wheres := {}
	for button in app.find_children("*", "ChunkyButton", true, false):
		var words: String = button.parts[0].get("words", "")
		if words in ["Show me where", "Move"]:
			wheres[button.visible] = wheres.get(button.visible, 0) + 1
	t.eq(wheres, {false: 1, true: 1}, "hidden for the stocker, shown for the other")
	app.free()
	leave_session()


# The smallest window at every UI size, the biggest included: the three buttons sit in the screen's width, whole.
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
		land.state.staff = {"Neville": person("stocker"), "Neville 2": person("prep", 8)}
		var phone := PhonePanel.new()
		window.add_child(phone)
		await tree.process_frame
		phone.show_app(PhonePanel.BUSINESS)
		for frame in 3:
			phone.fit(room)
			await tree.process_frame
		var size := phone.get_combined_minimum_size()
		t.ok(size.x <= room.x and size.y <= room.y, "fits the window at %s: %s of %s" % [scale, size, room])
		t.ok(phone.screen_width() <= PhonePanel.SCREEN_WIDTH + 0.5, "no wider than the screen at %s: %s" % [scale, phone.screen_width()])
		for name in land.state.staff:
			var row := 0.0
			for job in Staff.JOBS:
				var button: ChunkyButton = phone.business().job_button(name, job)
				row += button.get_combined_minimum_size().x
				t.ok(button.size.x + 0.5 >= Brush.new(button).line_size(button.parts).x, "%s's %s isn't trimmed at %s" % [name, job, scale])
			t.ok(row + 12.0 <= PhonePanel.SCREEN_WIDTH, "%s's row fits the screen at %s: %s" % [name, scale, row])
		phone.free()
		Session.state = _was[0]
		Session.me = _was[1]
		Session.world = _was[2]
	window.content_scale_mode = was[0]
	window.content_scale_factor = was[1]
	window.size = was[2]
