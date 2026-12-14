extends "res://tests/hands_kit.gd"

# The yard, the pass, the radio, the Sign and building, from the key or the click to the host and back.

const KERB := Vector2(11.5, 15.6)


# Straight to dusk, with the first vehicle on the road and me at the kerb beside it.
func play_dusk() -> int:
	await play("pause")
	for phase in ["pause", "prep"]:
		Session.world.request("Sam", "ready", {"phase": phase})
	Session.world.tick(1.0)
	main.crew._looking_around = 0.0
	await look()
	var id: int = state().yard.vehicles[0].id
	main.crew.spot = KERB
	main.crew.facing = PI / 2.0
	await frames(3)
	return id

# Once the host has sent everyone a fresh view.
func look() -> void:
	Session._has_news = true
	await frames(4)

func stand_by_vehicle(id: int) -> void:
	var rect := YardSpots.vehicle_rect(state().yard.vehicles.filter(func(one): return one.id == id)[0], state().yard.vehicles)
	main.crew.spot = Vector2(rect.get_center().x, rect.position.y - 0.6)
	main.crew.facing = PI / 2.0
	await frames(3)

func stock_shelves() -> void:
	for kind in ["chicken", "cheese", "bread", "beef", "tomato"]:
		var crate := Food.make(kind, "hill" if kind == "tomato" else "")
		if kind in ["beef", "tomato"]:
			crate.merge({"cooked": true, "kg": 2.0, "hot_until": 500.0}, true)
		Kitchen.add_crate(Session.world, crate, "shelf")

func point_at(spot: Vector2) -> Vector2:
	await frames(40)
	var at := main.screen.on_screen(Vector3(spot.x, 0.0, spot.y))
	var event := InputEventMouseMotion.new()
	event.position = at
	event.global_position = at
	tree.root.push_input(event, true)
	await frames(2)
	return at

func square(number: int) -> Vector2:
	return Vector2(Layout.yard_cell(number)) + Vector2(0.5, 0.5)

func finish_work() -> void:
	await frames(2)
	for i in 4:
		main.hands.work.step(3.0, main.crew.spot)
	await settle()

func speech() -> Array:
	return main.place.yard.bubbles().map(func(one): return one.says)


func test_the_mouse_finds_the_ground(t):
	await play()
	await frames(2)
	for spot in [Vector2(3.0, 14.0), Vector2(12.5, 7.5), Vector2(20.0, 11.0)]:
		var found := main.screen.on_ground(main.screen.on_screen(Vector3(spot.x, 0.0, spot.y)))
		t.ok(found.distance_to(spot) < 0.01, "%s came back as %s" % [spot, found])
	await finish()

func test_parking_with_the_mouse(t):
	var id: int = await play_dusk()
	t.eq(main.station, "vehicle:%d" % id, "beside it")
	await press_e()
	t.ok(main.placing.is_open(), "choosing where")
	t.ok(main._overlay.prompt.contains("Esc"), "how to get out of it: " + main._overlay.prompt)
	var other: Dictionary = state().yard.vehicles[0].merged({"id": 900, "square": 1, "squares": 1, "kind": "ute", "col": false, "seconds_left": 900.0}, true)
	state().yard.vehicles.append(other)
	await look()
	await click(await point_at(square(1)))
	t.ok(main.placing.is_open(), "still choosing")
	t.eq([state().yard.vehicles[0].square, main.hands.refusals.showing()], [0, ["There's already someone there."]], "a red square says why")
	var there := await point_at(square(6))
	t.ok(main.placing.outline.visible, "the squares it would take are outlined")
	await click(there)
	t.eq(state().yard.vehicles[0].square, 5, "a green one parks it, with the square I clicked in the middle")
	t.ok(not main.placing.is_open() and main.keys.are_free(), "all done")
	await finish()

func test_leaving_the_parking_for_later(t):
	var id: int = await play_dusk()
	for code in [KEY_E, KEY_ESCAPE]:
		await press_e()
		t.ok(main.placing.is_open(), "open")
		await press(code)
		t.ok(not main.placing.is_open(), "closed")
	await press_e()
	main.crew.spot += Vector2(1.0, 0.0)
	await frames(2)
	t.ok(not main.placing.is_open(), "walking off leaves it too")
	await press_e()
	Session.world.request("Sam", "park", {"vehicle": id, "square": 1})
	await look()
	t.ok(not main.placing.is_open(), "someone else parked it")
	t.eq(main.hands.refusals.showing(), [], "which needs no telling off")
	await finish()

func test_an_order_is_spoken_and_then_served(t):
	var id: int = await play_dusk()
	Session.world.request("Sam", "park", {"vehicle": id, "square": 1})
	await look()
	for i in 400:
		main.place.yard._process(0.05)
	await stand_by_vehicle(id)
	await press_e()
	await look()
	var says: String = state().yard.diners[0].says
	t.ok(says != "" and speech().has(says), "they say it themselves: %s" % [speech()])
	stock_shelves()
	main.crew.spot = Vector2(16.0, 5.5)
	main.crew.facing = -PI / 2.0
	await look()
	await press_e()
	t.ok(await click_button("Pick up"), "the ticket")
	t.eq(main.hands.ticket, state().yard.diners[0].id, "mine")
	await frames(2)
	t.ok(main.place.yard._mark.visible, "and they're marked in the yard")
	t.ok(await click_button("Make it"), "make it")
	t.eq([title(), main.hands.work.word], ["", "plate"], "it takes a moment")
	await look()
	t.ok(main._hud._goal.text.begins_with("Stay at the pass"), "the goal is about that now: " + main._hud._goal.text)
	await finish_work()
	t.eq(holding().what, "plate", "in hand")
	await press_e()
	t.ok(await click_button("Taste"), "taste it")
	t.ok(main.hands.refusals.showing().size() == 1 and not main.hands.refusals.showing()[0].contains("hands"), "the host says how: %s" % [main.hands.refusals.showing()])
	await press(KEY_ESCAPE)
	await stand_by_vehicle(id)
	await press_e()
	t.eq([holding(), state().yard.diners.filter(func(one): return not one.served).size()], [null, 0], "served")
	await look()
	t.eq(main.hands.ticket, 0, "and the ticket's done with")
	await finish()

func test_answering_the_radio(t):
	await play()
	t.ok(main._radio_note.visible, "everyone can see it's calling")
	await go_to("radio")
	await press_e()
	t.eq(title(), "The radio", "it talks")
	var news: String = Evenings.DAYS[[1, 1]].radio
	t.ok(panel()._lines.text.contains(news.get_slice("\n", 0)), panel()._lines.text)
	t.ok(not main._radio_note.visible, "and stops calling")
	await press_e()
	t.eq(title(), "", "closed")
	await finish()

func test_saying_ready(t):
	await play("pause")
	t.ok(main.ready_note.visible, "there's a button")
	t.ok(await click_ready(), "press it")
	t.eq(state().phase, "prep", "only me here, so off we go")
	await look()
	t.ok(await click_ready(), "and again when I'm set for dusk")
	t.eq(state().phase, "dusk", "dusk")
	await look()
	t.ok(not main.ready_note.visible, "nothing to be ready for")
	await finish()

func click_ready() -> bool:
	var button: Button = main.ready_note.find_children("*", "Button", true, false)[0]
	if not button.is_visible_in_tree():
		return false
	await click(button.get_global_rect().get_center())
	return true

func test_building_a_bench(t):
	await play()
	main.crew._looking_around = 0.0
	main.crew.spot = Vector2(15.5, 10.5)
	await frames(2)
	await press_e()
	t.eq(title(), "Build something", "open")
	t.ok(await click_button("Build"), "a bench")
	await click(await point_at(Vector2(3.5, 8.5)))
	t.eq(main.hands.work.word, "", "not over there")
	await click(await point_at(Vector2(17.5, 10.5)))
	t.eq(main.hands.work.word, "build", "hammering away")
	t.ok(absf(angle_difference(main.crew.facing, 0.0)) < 0.1, "facing it")
	await finish_work()
	t.eq(state().builds.map(func(one): return one.cell), [Vector2i(17, 10)], "built")
	await finish()

func test_dropping_out_lets_go_of_everything(t):
	var id: int = await play_dusk()
	main.hands.ticket = 5
	await press_e()
	t.ok(main.placing.is_open(), "parking vehicle %d" % id)
	Session.lost_host.emit()
	t.eq([main.placing.is_open(), main.hands.ticket, main.keys.are_free()], [false, 0, true], "all let go")
	await finish()

# The music button and the ready button are both under the panels, and the placing layer is under the music button.
func test_the_music_button_can_still_be_clicked(t):
	await play()
	var button: Button = main.find_children("*", "MusicButton", true, false)[0]._open
	var slider: Control = main.find_children("*", "MusicButton", true, false)[0]._panel
	await click(button.get_global_rect().get_center())
	t.ok(slider.visible, "it opens")
	await finish()
