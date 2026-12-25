extends "res://tests/helper.gd"

# The Off hand: a flashlight, or the plates being carried. With the Off hand picked, a click turns the flashlight on and off.


func put(what: String, cell: Vector2i, extra := {}) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": what, "cell": cell, "turn": 0, "left": 0}.merged(extra, true)})
	return id


func me() -> Dictionary:
	return land.state.people[SAM]


func bar_slot_of(item: String) -> int:
	for i in me().bar.size():
		if me().bar[i] != null and me().bar[i].item == item:
			return i
	return -1


func into_off_hand() -> String:
	return land.request(SAM, "carry_move", {"from_list": "bar", "from": bar_slot_of("flashlight"), "to_list": "off", "to": 0, "item": "flashlight"})


func test_a_flashlight_is_made_at_the_workbench(t):
	t.eq(Things.RECIPES.flashlight, {"takes": {"glass": 1, "sticks": 2}, "gives": 1, "seconds": 3.0}, "")
	t.eq(Bag.stack_of("flashlight"), 1, "one to a slot")
	t.ok("flashlight" in Things.STORABLE, "kept in storage like anything")
	t.ok("flashlight" in Things.OFF_HAND, "and it goes in the Off hand")


func test_into_and_out_of_the_off_hand(t):
	start()
	give(SAM, {"flashlight": 1})
	t.eq(me().get("off_hand"), null, "empty to start, even without the field")
	t.eq(into_off_hand(), "", "dragged in")
	t.eq(me().off_hand, {"item": "flashlight", "count": 1}, "")
	t.eq(bar_slot_of("flashlight"), -1, "out of the hotbar")
	t.eq(land.request(SAM, "light", {}), "", "H")
	t.eq(me().light_on, true, "on")
	t.eq(land.request(SAM, "light", {}), "", "")
	t.eq(me().light_on, false, "and off")
	land.request(SAM, "light", {})
	var empty: int = me().bar.find(null)
	t.eq(land.request(SAM, "carry_move", {"from_list": "off", "from": 0, "to_list": "bar", "to": empty, "item": "flashlight"}), "", "dragged out")
	t.eq([me().off_hand, me().light_on], [null, false], "and it goes off")
	t.eq(me().bar[empty], {"item": "flashlight", "count": 1}, "")
	t.eq(land.request(SAM, "light", {}), Homestead.NOTHING_TO_LIGHT, "nothing to turn on")


func test_only_a_flashlight_goes_in(t):
	start()
	give(SAM, {"stone": 3})
	t.eq(land.request(SAM, "carry_move", {"from_list": "bar", "from": bar_slot_of("stone"), "to_list": "off", "to": 0, "item": "stone"}), Homestead.ONLY_FLASHLIGHT, "")
	t.eq(me().get("off_hand"), null, "")
	t.eq(land.request(SAM, "carry_move", {"from_list": "off", "from": 0, "to_list": "bar", "to": 0, "item": "flashlight"}), Homestead.NONSENSE, "nothing there to take")


func test_plates_move_the_flashlight_to_the_bag(t):
	start()
	clear_land()
	give(SAM, {"flashlight": 1})
	into_off_hand()
	land.request(SAM, "light", {})
	var dish := "garden_salad"
	var fridge := put("fridge", Vector2i((Plot.START_SPOTS[0] + PLAYS_AT).floor()) + Vector2i(1, 1), {"slots": [{"item": dish, "count": 3}, null, null, null]})
	t.eq(land.request(SAM, "take_plate", {"id": fridge, "dish": dish}), "", "a plate")
	t.eq(Plates.dishes(me()), [dish], "")
	t.eq([me().off_hand, me().light_on], [null, false], "the flashlight's out of the Off hand")
	t.ok(bar_slot_of("flashlight") >= 0, "and in the hotbar")
	var slot := bar_slot_of("flashlight")
	t.eq(land.request(SAM, "carry_move", {"from_list": "bar", "from": slot, "to_list": "off", "to": 0, "item": "flashlight"}), Homestead.HANDS_HAVE_PLATES, "not back in while plates are")


func test_no_room_for_the_flashlight_means_no_plates(t):
	start()
	clear_land()
	give(SAM, {"flashlight": 1})
	into_off_hand()
	var dish := "garden_salad"
	for list in ["bar", "pack"]:
		for i in me()[list].size():
			me()[list][i] = {"item": "stone", "count": Bag.stack_of("stone")}
	var fridge := put("fridge", Vector2i((Plot.START_SPOTS[0] + PLAYS_AT).floor()) + Vector2i(1, 1), {"slots": [{"item": dish, "count": 3}, null, null, null]})
	t.eq(land.request(SAM, "take_plate", {"id": fridge, "dish": dish}), Dishes.NO_ROOM_FOR_LIGHT, "")
	t.eq(me().get("plates", []), [], "no plate")
	t.eq(me().off_hand, {"item": "flashlight", "count": 1}, "the flashlight stays")


func test_an_old_save_has_an_empty_off_hand(t):
	start()
	me().erase("off_hand")
	me().erase("light_on")
	t.eq(land.request(SAM, "light", {}), Homestead.NO_FLASHLIGHT, "")
	t.eq(me().get("light_on", false), false, "")
	var saved := land.saved()
	var back := Homestead.new(saved.state, saved.today)
	t.eq(back.state.people[SAM].get("off_hand"), null, "")
