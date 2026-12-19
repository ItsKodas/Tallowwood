extends "res://tests/build_main.gd"

# Holding something, the storage that holds some of it shows a little tag: its picture and how many.


func settle() -> void:
	for change in land.take_changes():
		Session.changed.emit(change)
	await frames()


func bar_slot_of(item: String) -> int:
	var bar: Array = land.state.people[SAM].bar
	for i in bar.size():
		if bar[i] != null and bar[i].item == item:
			return i
	return -1


# Storage of this kind at cell, holding many of item, and its id.
func pile_of(what: String, item: String, many: int, cell: Vector2i) -> int:
	var id: int = land.state.next_id
	var slots := Bag.empty(Things.BUILDS[what].slots)
	Bag.put(slots, item, many)
	land.change({"do": "build", "id": id, "build": {"what": what, "cell": cell, "turn": 0, "left": 0, "by": SAM, "slots": slots}})
	return id


func near(offset: Vector2i) -> Vector2i:
	return Vector2i(main.folks.spot.floor()) + offset


func test_holding_grass_marks_the_storage_with_grass(t):
	await open_main()
	var hay := pile_of("grass_stockpile", "grass", 70, near(Vector2i(3, 0)))
	pile_of("wood_stockpile", "wood", 30, near(Vector2i(-4, 0)))
	pile_of("grass_stockpile", "grass", 0, near(Vector2i(0, 3)))
	give(SAM, {"grass": 5})
	await settle()
	main.hands.pick_slot(bar_slot_of("grass"))
	await frames()
	t.eq(main._overlay.storage_marks(), [{"id": hay, "item": "grass", "count": 70}], "only the one with grass in it")
	close_main()


func test_nothing_in_hand_marks_nothing(t):
	await open_main()
	pile_of("grass_stockpile", "grass", 70, near(Vector2i(3, 0)))
	give(SAM, {"grass": 5})
	await settle()
	main.hands.pick_slot(land.state.people[SAM].bar.find(null))
	await frames()
	t.eq(main._overlay.storage_marks(), [], "an empty box")
	main.hands.pick_slot(bar_slot_of("grass"))
	main.hands.pick_off_hand()
	await frames()
	t.eq(main._overlay.storage_marks(), [], "the Off hand")
	close_main()


func test_hidden_in_build_mode_and_behind_a_panel(t):
	await open_main()
	pile_of("grass_stockpile", "grass", 70, near(Vector2i(3, 0)))
	give(SAM, {"grass": 5})
	await settle()
	main.hands.pick_slot(bar_slot_of("grass"))
	press(KEY_B)
	await frames()
	t.eq(main._overlay.storage_marks(), [], "build mode")
	press(KEY_B)
	main.open_character()
	await frames()
	t.eq(main._overlay.storage_marks(), [], "a panel")
	close_main()


func test_goods_on_the_ground_are_not_storage(t):
	await open_main()
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": "pile", "cell": near(Vector2i(3, 0)), "turn": 0, "left": 0, "slots": [{"item": "grass", "count": 20}]}})
	give(SAM, {"grass": 5})
	await settle()
	main.hands.pick_slot(bar_slot_of("grass"))
	await frames()
	t.eq(main._overlay.storage_marks(), [], "")
	close_main()


# A kitchen's fridge only gets slots once something's put in it.
func test_a_fridge_with_nothing_in_yet(t):
	await open_main()
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": "fridge", "cell": near(Vector2i(3, 0)), "turn": 0, "left": 0, "by": SAM}})
	var hay := pile_of("grass_stockpile", "grass", 70, near(Vector2i(-4, 0)))
	give(SAM, {"grass": 5})
	await settle()
	main.hands.pick_slot(bar_slot_of("grass"))
	await frames()
	t.eq(main._overlay.storage_marks(), [{"id": hay, "item": "grass", "count": 70}], "")
	close_main()


func test_not_while_it_is_being_built(t):
	await open_main()
	var hay := pile_of("grass_stockpile", "grass", 70, near(Vector2i(3, 0)))
	land.state.builds[hay].left = 3
	give(SAM, {"grass": 5})
	await settle()
	main.hands.pick_slot(bar_slot_of("grass"))
	await frames()
	t.eq(main._overlay.storage_marks(), [], "")
	close_main()
