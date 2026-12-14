class_name Main
extends Control

# The game's scene. It passes on what Session says to the land and the people, and what's pressed to my hands.

# Starts a game from the command line, for testing. Friends' copies don't have it.
const SECOND_CLICK_MSEC := 350
const TRY_OUT := "res://tools/try_out.gd"
const EYE_HEIGHT := 0.7
# Any smaller and the character screen doesn't fit.
const SMALLEST_WINDOW := Vector2i(740, 620)
const DAWN_SECONDS := 1.6
const DARK := Color("17131f")

var screen := PixelScreen.new()
var folks := Folks.new()
var hands: Hands
var hud := Hud.new()
# The picture behind the title screen, and the one behind the opening. null until they're first needed.
var title: TitleView = null
var stage: Stage = null
var around: Around
var loading := Loading.new()
var ui := UiSize.new()
# The build menu, some storage or the sign, if one's open.
var panel: ChunkyPanel = null
# Off in tests, so nothing starts by itself.
var reads_command_line := true
# Off in tests, so they never open anything on a real router.
var uses_router := true

var _wild := WildLand.new()
var _builds := Builds.new()
var _houses := Houses.new()
var _wishes := Wishes.new()
var _highway := Highway.new()
var _hiding: Hiding
var _sky := SkyLight.new()
var _overlay: Overlay
var _guide := Guide.new()
var _music_button: MusicButton
var _shots := Node.new()
var _night := ColorRect.new()
var _darkness := 0.0
var _around_number := -1
# Whether the land has ever been drawn, and whether it's being drawn for the first time now, behind the loading screen.
var _has_drawn_land := false
var _is_drawing_land := false
var _pointer := Vector2.ZERO
# When a right click last stopped what I was placing. Another one straight after doesn't mean anything else.
var _stopped_at := -SECOND_CLICK_MSEC


func _ready() -> void:
	DisplayServer.window_set_min_size(SMALLEST_WINDOW)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	theme = PlainLook.theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hands = Hands.new(folks, screen, _wild, _houses)
	var land := Land.new()
	_builds.paths_changed.connect(land.show_paths)
	for part in [land, _wild, _builds, _houses, _wishes, _highway, _sky, folks, hands]:
		screen.world.add_child(part)
	_hiding = Hiding.new([_wild.before, _builds.before, _houses.before, _highway.before])
	_overlay = Overlay.new(self)
	_night.color = DARK
	_night.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_night.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var music := Music.new()
	_music_button = MusicButton.new(music, ui)
	around = Around.new(self, music)
	for layer in [ui, screen, _overlay, _night, _guide, hud, _shots, music, _music_button, around, loading, FullScreen.new()]:
		add_child(layer)
	Session.joined.connect(_on_joined)
	Session.changed.connect(_on_changed)
	Session.answered.connect(func(_action, why): hands.hear_answer(why))
	Session.player_moved.connect(folks.hear)
	Session.traffic_moved.connect(_highway.hear)
	hands.said.connect(func(text): around.news.say(text, 2.5))
	hands.opened.connect(open_build)
	hud.slot_clicked.connect(_on_slot_clicked)
	hud.slot_dragged.connect(func(from, to): Session.ask("shift", {"from": from, "to": to}))
	hud.sleep_pressed.connect(sleep)
	hud.hammer_clicked.connect(hands.pick_hammer)
	hud.shape_picked.connect(hands.pick_shape)
	empty()
	if reads_command_line:
		_start_from(Options.read(OS.get_cmdline_user_args()))


func _process(delta: float) -> void:
	var is_in := Session.is_in()
	Session.wants_pause = around.has_menu()
	screen.rests = not is_in
	for layer in [screen, _overlay, _night, hud, _guide]:
		layer.visible = is_in
	if _is_drawing_land:
		screen.rests = false
		screen.visible = true
	if not is_in:
		return
	var state := Session.state
	if not Session.is_paused():
		hands.step(delta, _pointer, _has_mouse())
		folks.step(delta)
		_wild.step(delta)
		_sky.show_hour(state.hour)
		_sky.step(delta)
		_builds.step(delta, fposmod(state.hour, 24.0), _sky.light.lamps, folks.spot)
		_highway.step(delta, _sky.light.lamps)
		_houses.step(delta, folks.spot, folks.spots() + _highway.spots())
		_hiding.step(delta, folks.seen_spots())
	else:
		hands.let_go()
	var middle := folks.spot
	screen.look_at_spot(Vector3(middle.x, EYE_HEIGHT, middle.y))
	hud.show_state(state, Session.me, hands.slot, hands.has_hammer_out)
	hud.line = _what_now()
	hud.show_shapes(hands.mode, hands.what, hands.drafting.wants())
	_overlay.note = hands.note
	_overlay.pointer = _pointer
	_guide.show_state(state, hud.corner(), hands.has_hammer_out)
	_guide.visible = not panel is BuildMenu
	_darken(delta)
	# It's the other menu once my hammer's out, or put away.
	if panel is BuildMenu and panel.with_hammer != hands.has_hammer_out:
		open_menu()
	_place_panel()


func _exit_tree() -> void:
	Blocks.kept.clear()
	Icons.kept.clear()
	BuildShot.kept.clear()
	Brush.kept_font = null
	Brush.kept_grains.clear()


# The mouse means the land, not a panel or a menu.
func _has_mouse() -> bool:
	return panel == null and not around.has_menu() and around.showing == "" and not around.notice.visible


func show_title(is_up: bool) -> void:
	if is_up and title == null:
		title = TitleView.new()
		add_child(title)
		move_child(title, screen.get_index() + 1)
	if title != null:
		title.visible = is_up


func show_stage(is_up: bool) -> void:
	if is_up and stage == null:
		stage = Stage.new()
		add_child(stage)
		move_child(stage, screen.get_index() + 1)
	if stage != null:
		stage.visible = is_up
		if is_up:
			stage.start()


# Everything up to the title screen. The character's screen is drawn too, so nothing has to stop before there's land.
func load_game(last: Callable) -> void:
	loading.run("Getting ready", [
		func():
			show_title(true)
			return Loading.one_by_one(title.parts()),
		func():
			show_title(false)
			show_stage(true)
			return Loading.one_by_one(stage.parts()),
		show_stage.bind(false),
	], last)


# last is what starts or joins a game.
func load_land(words: String, last: Callable) -> void:
	if _has_drawn_land:
		loading.run(words, [], last)
		return
	_is_drawing_land = true
	loading.run(words, FirstLook.steps(screen, _sky, _wild, _builds, _houses, _highway, folks, hands), func():
		_is_drawing_land = false
		_has_drawn_land = true
		empty()
		last.call())


# The same as closing the window, which nothing hears about when the game quits by itself.
func close_game() -> void:
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
	get_tree().quit()


# Whatever's held down may be let go of in another window, where nobody tells me.
func _notification(what: int) -> void:
	# The save and goodbye go first, because the router can take seconds to answer.
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		Session.leave()
		if around.router != null and around.router.is_busy():
			get_window().mode = Window.MODE_MINIMIZED
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and hands != null:
		hands.press(false)


# Nobody here and nothing going on.
func empty() -> void:
	close_panel()
	hands.reset()
	folks.clear()
	_hiding.clear()
	_highway.clear()
	_overlay.clear()
	_sky.clear()
	_darkness = 0.0


# What Session says.

func _on_joined(spot: Vector2, facing: float) -> void:
	empty()
	var state := Session.state
	if _around_number != state.number:
		_around_number = state.number
		_wild.grow_around(state.number)
	_wild.show_all(state.wild)
	_builds.show_all(state.builds)
	_houses.show_all(state)
	_wishes.show_all(state.wanted)
	folks.enter(spot, facing)


func _on_changed(change: Dictionary) -> void:
	match change.do:
		"wild":
			_wild.change(change.cell)
			folks.ground_changed()
		"build":
			_builds.change(change.id)
			folks.ground_changed()
			if panel != null and panel.get("id") == change.id and change.build == null:
				close_panel()
		"piece":
			_houses.change()
			folks.ground_changed()
		"plans":
			_houses.change()
		"wanted":
			_wishes.change(change.id)
		"piece_removed":
			folks.reach_for(change.by)
			_float_goods(change.gives, Edges.middle(change.at))
		"person":
			folks.change(change.name)
		"hit":
			_show_hit(change)
		"tap":
			folks.land(change.by)
			_builds.tap(change.id)
		"made":
			if Session.state.builds.has(change.id):
				folks.craft(change.by, change.item, Plot.middle(Plot.area(Session.state.builds[change.id])))
		"placed":
			folks.reach_for(change.by)
		"sale":
			_overlay.float_up("coin", "+$%d" % change.paid, change.at)
		"removed":
			folks.reach_for(change.by)
			_float_goods(change.gives, Plot.middle(Plot.area(change)))
		"morning":
			close_panel()
			hands.stop()
			_sky.clear()
			_darkness = 1.0
	if panel != null and change.do in ["build", "person", "keep", "plans", "piece"]:
		panel.refresh()


func _show_hit(hit: Dictionary) -> void:
	folks.land(hit.by)
	var middle := Vector2(hit.cell) + Vector2.ONE * 0.5
	if hit.is_last:
		_wild.fall(hit.cell, hit.what, middle - _spot_of(hit.by))
	else:
		_wild.shake(hit.cell)
	_wild.chips(hit.cell, hit.what)
	if hit.by == Session.me:
		_float_goods(hit.gives, middle)


func _float_goods(gives: Dictionary, at: Vector2) -> void:
	for item in gives:
		_overlay.float_up(item, "+%d" % gives[item], at)


func _spot_of(player: String) -> Vector2:
	var places := folks.name_places()
	return Vector2(places[player].x, places[player].z) if places.has(player) else folks.spot


# Panels.

# many is how much of a pile to pick up.
func open_build(id: int, many := Clicks.of_stack(Things.STACK, false)) -> void:
	var build: Dictionary = Session.state.builds[id]
	if Things.is_loose(build.what):
		Session.ask("fetch", {"id": id, "slot": 0, "many": many})
	elif build.has("slots"):
		_open(StoragePanel.new(id))
	elif build.has("sells"):
		_open(SignPanel.new(id))
	elif Things.BUILDS[build.what].get("makes", false):
		_open(BenchPanel.new(id))
	else:
		Session.ask("lie_down", {"bed": id})


func open_menu() -> void:
	hands.stop()
	var menu := BuildMenu.new(_shots, hands.has_hammer_out, func(item): return Homestead.has_of(Session.state, Session.me, folks.spot, item))
	menu.picked.connect(func(what):
		close_panel()
		hands.start_placing(what))
	menu.piece_picked.connect(func(what):
		close_panel()
		hands.start_drawing(what))
	menu.swap_pressed.connect(func():
		if hands.has_hammer_out:
			hands.pick_slot(hands.slot)
		else:
			hands.pick_hammer())
	menu.take_down_pressed.connect(func():
		close_panel()
		hands.start_taking_down())
	_open(menu)


func _open(with: ChunkyPanel) -> void:
	close_panel()
	panel = with
	panel.connect("closed", close_panel)
	add_child(panel)
	move_child(panel, around.get_index())


func close_panel() -> void:
	if panel != null:
		panel.queue_free()
		panel = null


# The build menu and the bench stay to the left, so there's land to look at, and someone sawing. Walking away from what's open closes it.
func _place_panel() -> void:
	if panel == null:
		return
	panel.reset_size()
	var room := Vector2(size.x, hud.top_of_bar())
	panel.position = ((room - panel.size) / 2.0).round().max(Vector2.ZERO)
	if panel is BuildMenu:
		panel.position = Vector2(Hud.MARGIN, maxf(roundf((room.y - panel.tallest()) / 2.0), 0.0))
		return
	if panel is BenchPanel:
		panel.position.x = Hud.MARGIN
	if Plot.far_from(folks.spot, Plot.area(Session.state.builds[panel.id])) > Homestead.REACH + 0.4:
		close_panel()


# What I can do right now, for the line above the hotbar.
func _what_now() -> Array:
	var state := Session.state
	if state.people[Session.me].asleep:
		var here := Session.people_here()
		var asleep := here.filter(func(name): return state.people[name].asleep).size()
		return [{"words": "%d of %d asleep" % [asleep, here.size()] if here.size() > 1 else "Good night"}, {"key": "Z"}, {"words": "Get up"}]
	if hands.mode == Hands.TAKING_DOWN:
		return [{"words": "Click what to take down. You get everything back."}, {"key": "Esc"}, {"words": "Stop"}]
	if hands.mode == Hands.DRAWING:
		var other := Hands.other_kind(hands.what)
		var parts := [{"words": Things.PIECES[hands.what].name}]
		if other != hands.what:
			parts += [{"key": "R"}, {"words": Things.PIECES[other].name.get_slice(" ", 0)}]
		return parts + [{"key": "Esc"}, {"words": "Stop"}]
	if hands.mode == Hands.PLACING:
		var why := hands.why_not()
		if hands.would_plan():
			why = "%s You can still plan it" % Carpentry.still_needs(Things.BUILDS[hands.what].cost, hands.has_of)
		return [{"words": Things.BUILDS[hands.what].name if why == "" else why}, {"key": "R"}, {"words": "Turn"}, {"key": "Esc"}, {"words": "Stop"}]
	if hands.target.has("id") or hands.target.has("want") and hands.why_not_start(hands.target.want) == "":
		return [{"icon": "hammer"}, {"words": "Hold the mouse button to build it"}]
	if hands.target.has("piece") and hands.why_not_build(hands.target.piece) == "":
		return [{"icon": "hammer"}, {"words": "Hold the mouse button to build it"}]
	if panel == null and hands.usable() != 0:
		var build: Dictionary = state.builds[hands.usable()]
		if Things.is_loose(build.what):
			return [{"key": "F"}, {"words": "Pick up %s" % Things.some(build.slots[0].item, build.slots[0].count)}]
		if build.has("slots"):
			return [{"words": "Click to open"}, {"key": "F"}, {"words": "Put in what matches"}]
		if Things.BUILDS[build.what].get("makes", false):
			return [{"words": "Click to open"}]
		return [{"key": "F"}, {"words": "Choose what to sell" if build.has("sells") else "Sleep here"}]
	if panel == null and hands.can_put_down() and not hands.has_put_down:
		return [{"words": "Right click the ground to put it down"}]
	return []


# What's pressed.

func _on_slot_clicked(slot: int, is_right: bool) -> void:
	if panel is StoragePanel:
		panel.put_in(slot, is_right)
	else:
		hands.pick_slot(slot)


func sleep() -> void:
	close_panel()
	hands.stop()
	Session.ask("lie_down", {"bed": 0})


# Wherever the mouse is, even over a panel.
func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_pointer = event.position
	if event is InputEventMouseButton and event.pressed:
		Clicks.remember()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if panel != null:
			close_panel()
		elif hands.mode != "" and not around.has_menu():
			hands.stop()
		else:
			around.press_esc()
		return
	if not Session.is_in() or around.has_menu() or around.notice.visible:
		return
	if event is InputEventMouseButton:
		_hear_mouse(event)
	elif event is InputEventKey and event.pressed and not event.echo and folks.keys.are_free():
		_hear_key(event)


func _hear_mouse(event: InputEventMouseButton) -> void:
	match event.button_index:
		MOUSE_BUTTON_LEFT:
			hands.press(event.pressed)
		MOUSE_BUTTON_RIGHT:
			if event.pressed and hands.mode != "":
				hands.stop()
				_stopped_at = Time.get_ticks_msec()
			elif event.pressed and Time.get_ticks_msec() - _stopped_at < SECOND_CLICK_MSEC:
				pass
			elif event.pressed and panel == null and not folks.is_asleep():
				hands.put_in_at_pointer()
		MOUSE_BUTTON_WHEEL_UP:
			if event.pressed:
				hands.pick_slot(hands.slot - 1)
		MOUSE_BUTTON_WHEEL_DOWN:
			if event.pressed:
				hands.pick_slot(hands.slot + 1)


func _hear_key(event: InputEventKey) -> void:
	if folks.is_asleep():
		if event.physical_keycode == KEY_Z:
			Session.ask("get_up")
		return
	match event.physical_keycode:
		KEY_E:
			if panel != null:
				close_panel()
			else:
				open_menu()
		KEY_F:
			if panel is StoragePanel:
				Session.ask("store_matching", {"id": panel.id})
			elif panel != null:
				close_panel()
			elif hands.usable() != 0:
				if Session.state.builds[hands.usable()].has("slots") and not Things.is_loose(Session.state.builds[hands.usable()].what):
					Session.ask("store_matching", {"id": hands.usable()})
				else:
					open_build(hands.usable(), Things.STACK)
		KEY_R:
			hands.turn_it()
		KEY_B:
			hands.pick_hammer()
		KEY_Z:
			sleep()
		KEY_MINUS, KEY_KP_SUBTRACT:
			screen.zoom(-1)
		KEY_EQUAL, KEY_KP_ADD:
			screen.zoom(1)
		_:
			var number: int = event.physical_keycode - KEY_1
			if number >= 0 and number < Things.BAR:
				hands.pick_slot(number)


# Dark once everyone's asleep, then light again in the morning.
func _darken(seconds: float) -> void:
	var is_night_over := Session.people_here().all(func(name): return Session.state.people[name].asleep)
	_darkness = move_toward(_darkness, 1.0 if is_night_over else 0.0, seconds / DAWN_SECONDS)
	_night.color.a = smoothstep(0.0, 1.0, _darkness)


# A second copy on one PC needs its own folder, because the host tells people apart by what's in it. Any other option is
# for try_out.gd.
func _start_from(options: Dictionary) -> void:
	get_window().title = Brand.NAME
	WindowSize.fit(get_window())
	if options.has("copy"):
		Session.folder = "user://copy_%d/" % options.copy.to_int()
		DirAccess.make_dir_recursive_absolute(Session.folder)
		options.erase("copy")
	if not options.is_empty() and ResourceLoader.exists(TRY_OUT):
		add_child(load(TRY_OUT).new(self, options))
	else:
		load_game(around.open)
