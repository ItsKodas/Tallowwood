extends "res://tests/helper.gd"

# Goods put down on the ground.

const HERE := Vector2i(23, 5)


func begin(goods: Dictionary) -> void:
	start([SAM, JO])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	for name in [SAM, JO]:
		land.set_person(name, {"bar": Bag.empty(Things.BAR)})
		land.stand(name, Vector2(22.5, 5.5))
	give(SAM, goods)


func drop(cell := HERE, many := 20, slot := 0) -> String:
	return land.request(SAM, "drop", {"cell": cell, "slot": slot, "many": many})


func piles() -> Array:
	return land.state.builds.values().filter(func(build): return build.what == "pile").map(func(build): return build.slots[0])


func test_down_and_up_again(t):
	begin({"wood": 15})
	t.eq([drop(HERE, 10), bar_count(SAM, "wood"), piles()], ["", 5, [{"item": "wood", "count": 10}]], "")
	var id: int = land.state.next_id - 1
	t.eq(drop(HERE), Homestead.NOT_CLEAR, "one pile to a tile")
	t.eq([land.request(SAM, "store", {"id": id, "slot": 0, "many": 5}), piles()], ["", [{"item": "wood", "count": 15}]], "more of the same goes on top")
	give(JO, {"stone": 3})
	t.eq(land.request(JO, "store", {"id": id, "slot": 0, "many": 3}), Homestead.FULL, "and nothing else does")
	t.eq([land.request(JO, "fetch", {"id": id, "slot": 0, "many": 20}), bar_count(JO, "wood"), piles(), all_of("wood")], ["", 15, [], 15], "anyone can pick it up")


func test_where_it_can_go(t):
	begin({"wood": 20, "gravel": 1})
	grow(HERE, "gum")
	t.eq(drop(), Homestead.CLEAR_IT, "")
	grow(HERE, "")
	t.eq([drop(Vector2i(23, -2)), drop(Vector2i(35, 5))], [Homestead.NOT_CLEAR, Homestead.TOO_FAR], "")
	t.eq(land.request(SAM, "place", {"what": "gravel_path", "cell": HERE, "turn": 0}), "", "")
	t.eq(drop(), "", "on a path")
	t.ok(land.in_the_way().is_open(Vector2i(22, 5), HERE), "nobody has to walk round it")
	land.set_person(SAM, {"bar": Bag.starting_bar()})
	t.eq([drop(HERE + Vector2i.DOWN), drop(HERE, 20, 8), drop(HERE, 0)], [Homestead.KEEP_TOOLS, Homestead.NONSENSE, Homestead.NONSENSE], "")


func test_nobody_builds_or_plans_one(t):
	begin({"wood": 5})
	for action in ["place", "want"]:
		t.eq(land.request(SAM, action, {"what": "pile", "cell": HERE, "turn": 0}), Homestead.NONSENSE, "")
	t.ok(not Things.CATEGORIES.any(func(category): return "pile" in Things.builds_in(category)), "or sees it in the menu")


func test_building_uses_it(t):
	begin({"wood": 6})
	drop()
	t.eq([bar_count(SAM, "wood"), land.request(SAM, "place", {"what": "crate", "cell": HERE + Vector2i(0, 2), "turn": 0}), piles()], [0, "", []], "")


func test_it_is_not_storage(t):
	begin({})
	build(SAM, "sign", Vector2i(20, 1))
	till_selling(["wood"], Vector2i(22, 3))
	give(SAM, {"wood": 12})
	var slot: int = range(Things.BAR).filter(func(i): return land.state.people[SAM].bar[i] != null and land.state.people[SAM].bar[i].item == "wood")[0]
	t.eq(drop(HERE, 12, slot), "", "")
	var id: int = land.state.next_id - 1
	t.eq([Homestead.on_offer(land.state), land.sell("wood", 2, id, Vector2.ZERO), Homestead.has_storage(land.state)], [{}, 0, false], "drivers leave it alone")
	t.eq(land.request(SAM, "not_for_sale", {"id": id}), Homestead.NONSENSE, "")
	give(JO, {"wood": 3})
	land.go_away(JO)
	land._look_after_the_absent()
	t.eq([bar_count(JO, "wood"), piles()], [3, [{"item": "wood", "count": 12}]], "nothing gets tidied onto it")
	t.eq([land.request(SAM, "take_down", {"id": id}), bar_count(SAM, "wood"), piles()], ["", 12, []], "taking it down picks it up")


func test_a_plan_can_go_over_a_pile_but_not_be_started(t):
	begin({"wood": 20})
	drop(HERE, 5)
	t.eq(Homestead.why_not_here(land.state, "crate", HERE, 0, []), Homestead.PICK_IT_UP)
	t.ok(Homestead.PICK_IT_UP in Carpentry.CAN_WAIT, "it waits until it's picked up")


func test_goods_on_the_ground_count_for_what_to_do_next(t):
	begin({"wood": 20})
	land.state.money = 0
	var says := func(): return " ".join(Guide.next(land.state).filter(func(part): return part.has("words")).map(func(part): return part.words))
	var before: String = says.call()
	t.ok("crate" in before, before)
	drop(HERE, 20)
	t.eq(says.call(), before)


# An armful is a neat heap, never more to a row than fits.
func test_armful_rows(t):
	t.eq(PersonLook.held_rows(1, 3), [1], "")
	t.eq(PersonLook.held_rows(2, 3), [2], "two side by side")
	t.eq(PersonLook.held_rows(3, 3), [2, 1], "")
	t.eq(PersonLook.held_rows(6, 3), [3, 2, 1], "")
	t.eq(PersonLook.held_rows(6, 2), [2, 2, 2], "")
	t.eq(PersonLook.held_rows(4, 1), [1, 1, 1, 1], "plates stack")
	t.eq(PersonLook.held_rows(4, 6), [3, 1], "")


# Whatever's held, and however many, it's centred between the hands and no wider than the arms can hold it.
func test_armfuls_sit_between_the_hands(t):
	for item in Things.ITEMS:
		if Person._is_tool(item) or item == Things.HOE:
			continue
		for count in [1, 2, 3, 6, 20]:
			var box := PersonLook._make_handful(item, count).get_aabb()
			var middle := box.get_center()
			t.ok(absf(middle.x) < 0.03, "%s x%d centred across: %.3f" % [item, count, middle.x])
			t.ok(box.size.x <= 0.52 and box.size.z <= 0.36, "%s x%d fits the arms: %s" % [item, count, box.size])
			t.ok(box.position.y >= PersonLook.BOTTOM - 0.01, "%s x%d sits on the hands" % [item, count])
			# One copper sheet's thinner than that, but it's flat out in both hands.
			t.ok(box.size.y > 0.03 or box.size.x * box.size.z > 0.08, "%s x%d can be seen" % [item, count])
			t.ok(box.end.y <= PersonLook.BOTTOM + 0.42, "%s x%d stays below the face: %.2f" % [item, count, box.end.y])
