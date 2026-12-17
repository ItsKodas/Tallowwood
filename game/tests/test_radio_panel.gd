extends RefCounted

# The radio's panel, and setting a radio down from the hotbar, in the whole scene as it's played.

const SAM := "Sam"
const JO := "Jo"
const SMALLEST := Vector2i(1090, 617)
# Beside where I stand, and a free tile a little further off.
const BESIDE := Vector2i(24, 4)
const FREE := Vector2i(25, 6)
# Where everyone started when the land was smaller, cleared round so the tiles here mean what they did.
const START := Plot.START + preload("res://tests/helper.gd").PLAYS_AT


func _start(tree: SceneTree) -> Array:
	var land := Homestead.start(7)
	land.arrive(SAM, Looks.clean({"name": SAM}))
	land.stand(SAM, START)
	for id in land.state.builds.keys():
		land.change({"do": "build", "id": id, "build": null})
	land.state.wanted.clear()
	for cell in land.state.wild.keys():
		if Vector2(cell).distance_to(START) < 8.0:
			land.change({"do": "wild", "cell": cell, "what": ""})
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR)})
	land.take_changes()
	var was := [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = SAM
	Session.world = land
	var main: Main = load("res://view/main.tscn").instantiate()
	main.reads_command_line = false
	main.uses_router = false
	main.uses_discord = false
	main.moves_mouse = false
	main.settings_path = "user://test_view.cfg"
	await tree.process_frame
	tree.root.add_child(main)
	main.around.arrives = false
	main._on_joined(START, 0.0)
	await tree.process_frame
	return [land, main, was]


func _end(tree: SceneTree, main: Main, was: Array) -> void:
	main.close_panel()
	main.queue_free()
	await tree.process_frame
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]


# What the host has changed, told to everyone here.
func _tell(land: Homestead) -> void:
	for change in land.take_changes():
		Session.changed.emit(change)


func _radio(land: Homestead, cell := BESIDE, more := {}) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": "wireless", "cell": cell, "turn": 0, "left": 0, "by": SAM}.merged(RadioDial.fields({})).merged(more, true)})
	_tell(land)
	return id


func _hold(land: Homestead, item: String) -> void:
	var bar := Bag.empty(Things.BAR)
	Bag.put(bar, item, 1)
	land.set_person(SAM, {"bar": bar})
	_tell(land)


# A click of the left button, with the mouse over this spot, through the hands as main passes it on.
func _click(main: Main, spot: Vector3) -> void:
	main._pointer = main.screen.on_screen(spot)
	main.hands.press(true)
	main.hands.step(0.016, main._pointer, true)
	main.hands.press(false)
	main.hands.step(0.016, main._pointer, true)


func _top_of(part: MeshInstance3D) -> Vector3:
	var box := part.global_transform * part.get_aabb()
	return Vector3(box.get_center().x, box.end.y, box.get_center().z)


# The radio's aerial reaches above the rest, so the top of it all is thin air.
func _middle_of(part: MeshInstance3D) -> Vector3:
	return (part.global_transform * part.get_aabb()).get_center()


func _tile(cell: Vector2i) -> Vector3:
	return Vector3(cell.x + 0.5, 0.0, cell.y + 0.5)


func _labels(under: Node) -> Array:
	var out := []
	for child in under.get_children():
		if child is PixelLabel:
			out.append(child)
		out += _labels(child)
	return out


# A press of the left button on the knob, a drag with it held, a turn of the wheel, and letting go.
func _knob_button(knob: RadioKnob, is_down: bool) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = is_down
	press.button_mask = MOUSE_BUTTON_MASK_LEFT if is_down else 0
	knob._gui_input(press)


func _knob_drag(knob: RadioKnob, steps: float, is_held := true) -> void:
	var motion := InputEventMouseMotion.new()
	# Ending at the middle, where up and right turn it.
	motion.position = knob.size / 2.0
	motion.relative = Vector2(0.0, -RadioKnob.DRAG_STEP * steps * Pixels.of(knob))
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT if is_held else 0
	knob._gui_input(motion)


func _knob_wheel(knob: RadioKnob, button: MouseButton) -> void:
	for is_down in [true, false]:
		var wheel := InputEventMouseButton.new()
		wheel.button_index = button
		wheel.pressed = is_down
		knob._gui_input(wheel)


func test_knob_turns(t):
	var tree: SceneTree = Engine.get_main_loop()
	var knob := RadioKnob.new(11)
	tree.root.add_child(knob)
	await tree.process_frame
	var emitted := []
	knob.turned.connect(func(value: int) -> void: emitted.append(value))
	_knob_button(knob, true)
	_knob_drag(knob, 3.0)
	t.eq([knob.value, emitted.size()], [3, 3], "a click per stop")
	_knob_drag(knob, 0.5)
	_knob_drag(knob, 0.25)
	t.eq(knob.value, 3, "less than a stop's drag doesn't turn it")
	_knob_drag(knob, 0.25)
	t.eq(knob.value, 4, "but it adds up while held")
	_knob_drag(knob, -1.0)
	t.eq(knob.value, 3, "down turns it back")
	var sideways := InputEventMouseMotion.new()
	sideways.position = knob.size / 2.0
	sideways.relative = Vector2(RadioKnob.DRAG_STEP * Pixels.of(knob), 0.0)
	sideways.button_mask = MOUSE_BUTTON_MASK_LEFT
	knob._gui_input(sideways)
	t.eq(knob.value, 4, "right turns it on")
	_knob_drag(knob, -1.0)
	_knob_button(knob, false)
	_knob_wheel(knob, MOUSE_BUTTON_WHEEL_DOWN)
	t.eq(knob.value, 2, "")
	_knob_wheel(knob, MOUSE_BUTTON_WHEEL_UP)
	t.eq(knob.value, 3, "")
	_knob_wheel(knob, MOUSE_BUTTON_WHEEL_DOWN)
	_knob_button(knob, true)
	_knob_drag(knob, 40.0)
	t.eq(knob.value, 10, "stops at the last, no wrap")
	var count := emitted.size()
	_knob_drag(knob, 5.0)
	t.eq(emitted.size(), count, "nothing more past the last stop")
	_knob_drag(knob, -1.0)
	t.eq(knob.value, 9, "and back from it straight away")
	_knob_drag(knob, 1.0)
	_knob_button(knob, false)
	_knob_drag(knob, -3.0, false)
	t.eq(knob.value, 10, "only while held")
	count = emitted.size()
	knob.value = 4
	t.eq([knob.value, emitted.size()], [4, count], "setting it says nothing")
	knob.value = 20
	t.eq(knob.value, 10, "")
	knob.turn_by(-30)
	t.eq([knob.value, emitted.size()], [0, count + 1], "once for a big turn")
	knob.turn_by(-1)
	t.eq(emitted.size(), count + 1, "and not at all for none")
	_knob_button(knob, true)
	_knob_drag(knob, 0.9999)
	_knob_button(knob, false)
	t.eq(knob.value, 1, "a drag a hair short of a stop, from rounding, still reaches it")
	t.eq(knob.focus_mode, Control.FOCUS_NONE, "walking keys still work")
	knob.queue_free()
	await tree.process_frame


# A drag round the knob's middle, a quarter of the way, in small moves, from straight up (clockwise) or from the right
# (anticlockwise). Neither moves up or right overall, so only the twist turns it.
func _knob_twist(knob: RadioKnob, clockwise: bool) -> void:
	var middle := knob.size / 2.0
	var away := 12.0 * Pixels.of(knob)
	var from := -PI / 2.0 if clockwise else 0.0
	var by := PI / 2.0 if clockwise else -PI / 2.0
	var last := middle + Vector2.from_angle(from) * away
	for i in range(1, 19):
		var to := middle + Vector2.from_angle(from + by * i / 18.0) * away
		var motion := InputEventMouseMotion.new()
		motion.position = to
		motion.relative = to - last
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		knob._gui_input(motion)
		last = to


func test_knob_twists(t):
	var tree: SceneTree = Engine.get_main_loop()
	var knob := RadioKnob.new(11)
	tree.root.add_child(knob)
	await tree.process_frame
	knob.value = 5
	_knob_button(knob, true)
	_knob_twist(knob, true)
	_knob_button(knob, false)
	t.ok(knob.value >= 6, "a clockwise quarter turn turns it on: %d" % knob.value)
	knob.value = 5
	_knob_button(knob, true)
	_knob_twist(knob, false)
	_knob_button(knob, false)
	t.ok(knob.value <= 4, "and anticlockwise turns it back: %d" % knob.value)
	knob.queue_free()
	await tree.process_frame


func _lit(panel: RadioPanel) -> Array:
	var out := []
	for i in panel._stations.size():
		if panel._stations[i].button_pressed:
			out.append(i)
	return out


func test_panel_tunes(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var id := _radio(land)
	main.open_build(id)
	t.ok(main.panel is RadioPanel, "a radio opens its own panel")
	var panel: RadioPanel = main.panel
	t.eq(panel._station.text, "Triple J", "")
	t.eq([panel._stations.size(), panel._stations.map(func(button: ChunkyButton) -> String: return button.parts[0].words)], [11, RadioDial.STATIONS.map(func(one: Dictionary) -> String: return one.name)], "every station, in dial order")
	t.ok(panel._stations.all(func(button: ChunkyButton) -> bool: return button.toggle_mode and button.focus_mode == Control.FOCUS_NONE), "")
	t.eq(_lit(panel), [], "nothing's lit while it's off")
	t.eq([panel._switch.parts, panel._switch.is_main], [[{"words": "Off"}], false], "")
	panel._switch.pressed.emit()
	_tell(land)
	t.eq(_lit(panel), [0], "the one it's tuned to is lit once it's on")
	var radio: Dictionary = land.state.builds[id]
	t.eq([radio.is_on, radio.station, radio.volume, radio.tuned_by], [true, "triplej", RadioDial.VOLUME, SAM], "On turns it on")
	t.eq([panel._switch.parts, panel._switch.is_main], [[{"words": "On"}], true], "")
	t.eq([panel._tuning.value, panel._volume.value], [0, RadioDial.VOLUME], "the knobs show what it's on")
	panel._tuning.turn_by(1)
	_tell(land)
	t.eq(land.state.builds[id].station, "doublej", "the next one along")
	t.eq([panel._station.text, _lit(panel)], ["Double J", [1]], "")
	panel._tuning.turn_by(-5)
	_tell(land)
	t.eq(land.state.builds[id].station, "triplej", "no wrap at the first")
	t.eq(panel._tuning.value, 0, "")
	land.set_build(id, {"station": "game"})
	_tell(land)
	t.eq([panel._tuning.value, panel._station.text, _lit(panel)], [10, "Game music", [10]], "someone else's tuning moves the knob")
	panel._tuning.turn_by(1)
	_tell(land)
	t.eq(land.state.builds[id].station, "game", "no wrap at the last")
	land.set_build(id, {"volume": 10})
	_tell(land)
	t.eq(panel._volume.value, 10, "")
	panel._volume.turn_by(1)
	_tell(land)
	t.eq(land.state.builds[id].volume, 10, "no louder than 10")
	panel._volume.turn_by(-1)
	_tell(land)
	t.eq(land.state.builds[id].volume, 9, "")
	t.eq(panel._blocks.lit, 9, "")
	panel._stations[5].pressed.emit()
	_tell(land)
	t.eq(land.state.builds[id].station, "jazz", "a click on the list tunes straight away")
	t.eq(_lit(panel), [5], "only the one playing is lit")
	t.eq(panel._tuning.value, 5, "and the knob turns to it")
	# A click on the one that's lit leaves it lit (a toggle button would put itself out).
	panel._stations[5].button_pressed = false
	panel._stations[5].pressed.emit()
	t.eq(_lit(panel), [5], "")
	panel._switch.pressed.emit()
	_tell(land)
	t.eq([land.state.builds[id].is_on, land.state.builds[id].station, land.state.builds[id].volume], [false, "jazz", 9], "Off keeps the rest")
	t.eq([panel._switch.parts, panel._switch.is_main], [[{"words": "Off"}], false], "")
	t.eq(_lit(panel), [], "off puts the list out")
	panel._stations[3].pressed.emit()
	_tell(land)
	t.eq([land.state.builds[id].station, _lit(panel)], ["classic", []], "a click while it's off tunes it, lighting nothing")
	panel._stations[5].pressed.emit()
	_tell(land)
	t.ok(panel._tuned_by.modulate.a == 1.0 and panel._tuned_by.text == "Tuned by Sam", "who tuned it last: %s" % panel._tuned_by.text)
	t.eq(panel._no_signal.modulate.a, 0.0, "nothing says there's no signal yet")
	# Tuning while it's off is fine, as today.
	panel._tuning.turn_by(1)
	_tell(land)
	t.eq([land.state.builds[id].is_on, land.state.builds[id].station], [false, "country"], "")
	land.change({"do": "build", "id": id, "build": null})
	_tell(land)
	t.eq(main.panel, null, "it closes once the radio's gone")
	await _end(tree, main, started[2])


func test_window_dark_when_off(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var id := _radio(land)
	var status := [""]
	main._open(RadioPanel.new(id, func(_id: int) -> String: return status[0]))
	var panel: RadioPanel = main.panel
	await tree.process_frame
	t.eq([panel._window.fill, panel._station.modulate.a, panel._blocks.modulate.a], [Brush.DARK, 0.0, 0.0], "off")
	t.eq([panel.fill, panel.line], [GoodsLook.RADIO_WOOD, Paint.SLATS], "the radio's own walnut")
	panel._switch.pressed.emit()
	_tell(land)
	await tree.process_frame
	t.eq([panel._window.fill, panel._station.modulate.a, panel._blocks.modulate.a], [RadioPanel.LIT, 1.0, 1.0], "on")
	t.eq(panel._station.color, Brush.DARK, "dark words on the lit window")
	t.eq(panel._no_signal.modulate.a, 0.0, "")
	status[0] = RadioPanel.NO_SIGNAL
	await tree.process_frame
	t.eq(panel._no_signal.modulate.a, 1.0, "No signal shows in the lit window")
	panel._switch.pressed.emit()
	_tell(land)
	await tree.process_frame
	t.eq([panel._window.fill, panel._no_signal.modulate.a], [Brush.DARK, 0.0], "a radio that's off says nothing about the signal")
	await _end(tree, main, started[2])


# A player who joined sees their press come back a little later. Two quick presses both count, and the first answer
# doesn't put the station back while the second is on its way.
func test_panel_keeps_quick_presses(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var id := _radio(land, BESIDE, {"is_on": true})
	main.open_build(id)
	var panel: RadioPanel = main.panel
	var before: Dictionary = land.state.builds[id].duplicate(true)
	panel._tuning.turn_by(1)
	var first := land.take_changes()
	# Not here yet, as far as that player can see.
	land.state.builds[id] = before.duplicate(true)
	panel._tuning.turn_by(1)
	var second := land.take_changes()
	t.eq(land.state.builds[id].station, "unearthed", "the second press goes on from the first")
	land.state.builds[id] = before.duplicate(true)
	for change in first:
		Homestead.apply(land.state, change)
		Session.changed.emit(change)
	t.eq([panel._station.text, panel._tuning.value], ["Triple J Unearthed", 2], "the first answer doesn't undo the second press")
	for change in second:
		Homestead.apply(land.state, change)
		Session.changed.emit(change)
	t.eq([land.state.builds[id].station, panel._station.text], ["unearthed", "Triple J Unearthed"], "")
	# Someone else tuning it shows straight away.
	land.set_build(id, {"station": "jazz", "tuned_by": JO})
	_tell(land)
	t.eq([panel._station.text, panel._tuning.value, _lit(panel)], ["ABC Jazz", 5, [5]], "")
	t.eq(panel._tuned_by.text, "Tuned by Jo", "")
	# A press the host turns down doesn't leave the panel waiting for ever.
	land.stand(SAM, Vector2(2.5, 2.5))
	panel._tuning.turn_by(1)
	_tell(land)
	t.eq(land.state.builds[id].station, "jazz", "too far away to tune it")
	t.eq([panel._station.text, panel._tuning.value, _lit(panel)], ["ABC Jazz", 5, [5]], "and the panel shows what it's really on")
	await _end(tree, main, started[2])


# On Game music the window shows the song, and < and > go back and on through every song, round from the last to the
# first. Quick presses all land, and someone else's skip shows straight away.
func test_panel_skips_songs(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var id := _radio(land, BESIDE, {"is_on": true})
	var behind := ["day"]
	main._open(RadioPanel.new(id, func(_id: int) -> String: return "", func(_id: int) -> String: return behind[0] if land.state.builds[id].get("track", "") == "" else land.state.builds[id].track))
	var panel: RadioPanel = main.panel
	await tree.process_frame
	var songs := RadioDial.songs()
	t.eq([panel._songs.modulate.a, panel._back.disabled], [0.0, true], "no songs on a live station")
	land.set_build(id, {"station": "game"})
	_tell(land)
	await tree.process_frame
	t.eq([panel._songs.modulate.a, panel._back.disabled, panel._forward.disabled], [1.0, false, false], "on Game music")
	t.eq(panel._song.text, "Open Road", "the song the music plays behind")
	t.ok(panel._back.focus_mode == Control.FOCUS_NONE and panel._forward.focus_mode == Control.FOCUS_NONE, "walking keys still work")
	panel._forward.pressed.emit()
	_tell(land)
	var after_day: String = songs[songs.find("day") + 1]
	t.eq([land.state.builds[id].track, land.state.builds[id].tuned_by], [after_day, SAM], "on from the music's song")
	t.eq(panel._song.text, RadioDial.song_name(after_day), "")
	panel._back.pressed.emit()
	panel._back.pressed.emit()
	_tell(land)
	t.eq(land.state.builds[id].track, songs[songs.find("day") - 1], "back twice")
	land.set_build(id, {"track": songs[0]})
	_tell(land)
	panel._back.pressed.emit()
	_tell(land)
	t.eq(land.state.builds[id].track, songs[-1], "back from the first goes round to the last")
	panel._forward.pressed.emit()
	_tell(land)
	t.eq(land.state.builds[id].track, songs[0], "and on from the last to the first")
	# Two quick presses before the host answers: the second goes on from the first.
	var before: Dictionary = land.state.builds[id].duplicate(true)
	panel._forward.pressed.emit()
	var first := land.take_changes()
	land.state.builds[id] = before.duplicate(true)
	panel._forward.pressed.emit()
	var second := land.take_changes()
	t.eq(land.state.builds[id].track, songs[2], "the second press goes on from the first")
	land.state.builds[id] = before.duplicate(true)
	for change in first + second:
		Homestead.apply(land.state, change)
		Session.changed.emit(change)
	t.eq(panel._song.text, RadioDial.song_name(songs[2]), "")
	land.set_build(id, {"track": "night", "tuned_by": JO})
	_tell(land)
	t.eq([panel._song.text, panel._tuned_by.text], ["Night Shift", "Tuned by Jo"], "someone else's skip shows")
	panel._switch.pressed.emit()
	_tell(land)
	await tree.process_frame
	t.eq([panel._songs.modulate.a, panel._forward.disabled], [0.0, true], "off, the window's dark")
	await _end(tree, main, started[2])


# The longest names fit on one line in the smallest window, and in one that's resized after it opens. Nothing changes
# its size, so nothing jumps under the mouse.
func test_panel_fits(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var window := main.get_window()
	var was := window.size
	var id := _radio(land)
	var status := [""]
	var longest: String = RadioDial.songs().reduce(func(a: String, b: String) -> String: return b if Brush.words_size(RadioDial.song_name(b), -1.0, Brush.WORDS).x > Brush.words_size(RadioDial.song_name(a), -1.0, Brush.WORDS).x else a)
	main._open(RadioPanel.new(id, func(_id: int) -> String: return status[0], func(_id: int) -> String: return longest))
	var panel: RadioPanel = main.panel
	await tree.process_frame
	await tree.process_frame
	var untuned := panel.size
	land.set_build(id, {"tuned_by": "Wilhelmina-Rose", "is_on": true})
	_tell(land)
	status[0] = "no_signal"
	await tree.process_frame
	await tree.process_frame
	t.eq(panel._no_signal.modulate.a, 1.0, "No signal shows")
	t.eq(panel.size, untuned, "the same size on, with who tuned it and No signal, as off")
	for size in [Vector2i(1280, 720), SMALLEST]:
		window.size = size
		await tree.process_frame
		await tree.process_frame
		var list_size: int = panel._stations[0].parts[0].get("size", Brush.WORDS)
		t.ok(Brush.dot(panel._station.font_size) > Brush.dot(list_size), "the name is drawn bigger than the list on %dx%d: %d against %d" % [size.x, size.y, Brush.dot(panel._station.font_size), Brush.dot(list_size)])
		var widths := []
		for key in ["sunshine", "unearthed", "game"]:
			for is_on in [true, false]:
				land.set_build(id, {"station": key, "is_on": is_on})
				_tell(land)
				await tree.process_frame
				await tree.process_frame
				var room: Rect2 = panel.get_global_rect()
				var at := "%s %s on %dx%d" % [key, "on" if is_on else "off", size.x, size.y]
				t.ok(Rect2(Vector2.ZERO, main.get_viewport_rect().size).encloses(room), "inside the window: %s in %s, %s" % [room, main.get_viewport_rect().size, at])
				for part: Control in panel._stations + [panel._tuning, panel._volume, panel._switch, panel._window, panel._back, panel._forward]:
					t.ok(room.encloses(part.get_global_rect()), "%s is inside, %s" % [part, at])
				for part: Control in [panel._back, panel._song, panel._forward]:
					t.ok(panel._window.get_global_rect().encloses(part.get_global_rect()), "%s in the radio's window, %s" % [part, at])
				if key == "game" and is_on:
					t.eq([panel._song.text, panel._songs.modulate.a], [RadioDial.song_name(longest), 1.0], "the longest song's name shows")
				for label: PixelLabel in _labels(panel):
					if not label.is_visible_in_tree() or label.modulate.a == 0.0:
						continue
					t.ok(room.encloses(label.get_global_rect()), "%s is inside, %s" % [label.text, at])
					if not label.can_trim:
						t.ok(Brush.words_size(label.text, -1.0, label.font_size).x <= label.size.x + 0.5, "%s on one line, %s" % [label.text, at])
				for button: ChunkyButton in panel._stations + [panel._switch, panel._back, panel._forward]:
					t.ok(button.size.x + 0.5 >= button.custom_minimum_size.x, "%s has room, %s" % [button.parts, at])
				widths.append(room.size)
		for i in widths.size():
			t.eq(widths[i], widths[0], "the panel stays the same size whatever the station, on or off: %d" % i)
		var with_it := panel.size
		status[0] = ""
		await tree.process_frame
		await tree.process_frame
		t.eq(panel._no_signal.modulate.a, 0.0, "")
		t.eq(panel.size, with_it, "the same size without No signal on %dx%d" % [size.x, size.y])
		status[0] = "no_signal"
	window.size = was
	await _end(tree, main, started[2])


func test_setting_down_from_hands(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	_hold(land, "wireless")
	main.hands.pick_slot(0)
	await tree.process_frame
	_click(main, _tile(FREE))
	_tell(land)
	var made: Array = land.state.builds.values().filter(func(build: Dictionary) -> bool: return build.what == "wireless")
	t.eq(made.size(), 1, "a radio")
	if made.size() == 1:
		t.eq([made[0].cell, made[0].left, made[0].station], [FREE, 0, RadioDial.FIRST], "finished, where I clicked")
	t.eq(Session.my_bar()[0], null, "out of my hands")
	main.hands.step(0.016, main._pointer, true)
	t.ok(not main.hands._ghost.visible, "nothing left to set down")
	# Another slot puts it away. (Over a crate's top it goes on the crate: see test_radio_tops_view.gd.)
	_hold(land, "wireless")
	await tree.process_frame
	main.hands.step(0.016, main.screen.on_screen(_tile(FREE + Vector2i(0, 1))), true)
	t.ok(main.hands._ghost.visible, "the outline again")
	main.hands.pick_slot(1)
	main.hands.step(0.016, main.screen.on_screen(_tile(FREE + Vector2i(0, 1))), true)
	t.ok(not main.hands._ghost.visible, "gone with another slot")
	await _end(tree, main, started[2])


func test_using_a_radio_opens_the_panel(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var id := _radio(land)
	var building := _radio(land, Vector2i(21, 6), {"left": 2})
	t.ok(Hands.can_use(land.state.builds[id]), "a finished radio")
	t.ok(not Hands.can_use(land.state.builds[building]), "not one still going up")
	await tree.process_frame
	_click(main, _middle_of(main._builds._drawn[id].shape))
	t.ok(main.panel is RadioPanel and main.panel.id == id, "a click opens its panel")
	t.eq(main._what_now(), [], "nothing to say with the panel open")
	main.close_panel()
	main.hands.step(0.016, main._pointer, true)
	t.eq(main._what_now(), [{"key": "F"}, {"words": "Tune the radio"}], "F tunes it from beside it")
	await _end(tree, main, started[2])


# It's made already, so setting it down takes no planks or glass, and is never only a plan.
func test_setting_down_needs_no_planks(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	_hold(land, "wireless")
	main.hands.pick_slot(0)
	t.ok(not Homestead.can_afford(land.state, SAM, START, "wireless"), "nothing to build one with")
	await tree.process_frame
	main._pointer = main.screen.on_screen(_tile(FREE))
	main.hands.step(0.016, main._pointer, true)
	t.ok(main.hands._ghost.visible, "the outline follows the pointer")
	t.eq(main.hands.why_not_set_down(), "", "")
	t.eq(main.hands._ghost_paint.get_shader_parameter("tint"), Color.WHITE, "and it's not red")
	t.ok(main.hands._ghost.material_override == main.hands._ghost_paint, "not drawn as a plan")
	t.eq(main._what_now()[0], {"words": "Click to set it down"}, "")
	_click(main, _tile(FREE))
	_tell(land)
	t.eq(land.state.wanted.size(), 0, "no plan")
	t.eq(land.state.builds.values().filter(func(build: Dictionary) -> bool: return build.what == "wireless").size(), 1, "set down")
	await _end(tree, main, started[2])


func _asked(into: Array) -> Callable:
	return func(action: String, _why: String) -> void: into.append(action)


func _unbuilt(land: Homestead, cell: Vector2i) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": "crate", "cell": cell, "turn": 0, "left": 3, "by": SAM, "slots": Bag.empty(Things.BUILDS.crate.slots)}})
	_tell(land)
	return id


# The click that sets it down does nothing else, even with the button held a little: no swing at something nearby that's
# still going up.
func test_a_set_down_click_does_nothing_else(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var crate := _unbuilt(land, Vector2i(23, 5))
	_hold(land, "wireless")
	main.hands.pick_slot(0)
	await tree.process_frame
	var asked := []
	var hear := _asked(asked)
	Session.answered.connect(hear)
	main._pointer = main.screen.on_screen(_tile(FREE))
	main.hands.press(true)
	for i in 4:
		main.hands.step(0.016, main._pointer, true)
		_tell(land)
	main.hands.press(false)
	for i in 60:
		main.hands.step(0.05, main._pointer, true)
		_tell(land)
	Session.answered.disconnect(hear)
	t.eq(asked, ["set_down"], "only set down")
	t.eq(land.state.builds[crate].left, 3, "the crate wasn't hammered")
	await _end(tree, main, started[2])


# With a radio in hand, what's still going up is built as it is with anything else in my hand.
# Outside build mode a click doesn't build, and a radio in my hand isn't put down on something half built either.
func test_holding_a_radio_over_a_half_built_one(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var crate := _unbuilt(land, BESIDE)
	_hold(land, "wireless")
	main.hands.pick_slot(0)
	await tree.process_frame
	var asked := []
	var hear := _asked(asked)
	Session.answered.connect(hear)
	main._pointer = main.screen.on_screen(_middle_of(main._builds._drawn[crate].shape))
	main.hands.step(0.016, main._pointer, true)
	t.ok(not main.hands._ghost.visible, "no outline over it")
	main.hands.press(true)
	for i in 40:
		main.hands.step(0.05, main._pointer, true)
		_tell(land)
	main.hands.press(false)
	main.hands.step(0.05, main._pointer, true)
	Session.answered.disconnect(hear)
	t.ok(not "hammer" in asked and not "set_down" in asked, "nothing asked: %s" % [asked])
	t.ok(land.state.builds.has(crate) and land.state.builds[crate].left > 0, "it's still to finish")
	t.eq(Session.my_bar()[0], {"item": "wireless", "count": 1}, "still in my hands")
	await _end(tree, main, started[2])
