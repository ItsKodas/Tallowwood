extends "res://tests/helper.gd"

# Opening and closing the store, and what's sold out.

var crate: int
var box: int


func begin() -> void:
	start([SAM])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	land.stand(SAM, Vector2(22.5, 3.5))
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": "sign", "cell": Vector2i(22, 1), "turn": 0, "left": 0}})
	crate = land.state.next_id
	land.change({"do": "build", "id": crate, "build": {"what": "crate", "cell": Vector2i(24, 3), "turn": 0, "left": 0, "slots": Bag.empty(Things.BUILDS.crate.slots)}})
	box = till_selling(["wood", "stone"], Vector2i(23, 3))
	land.state.builds[crate].slots[0] = {"item": "wood", "count": 5}


func open_up(is_closed: bool) -> String:
	return land.request(SAM, "open_up", {"is_closed": is_closed})


func test_everyone_is_told_its_closed(t):
	begin()
	open_up(true)
	land.state.hour = 6.0
	t.ok("closed" in str(Guide.next(land.state)), "first thing in the morning too")
	land.end_day()
	t.ok("closed" in MorningCard.notes(land.state.report)[0] and not "Drivers need a sign" in str(MorningCard.notes(land.state.report)), "")


func sign_id() -> int:
	return land.state.builds.keys().filter(func(id): return land.state.builds[id].what == "sign")[0]


func test_the_guide_points_to_business_while_closed(t):
	begin()
	land.state.money = 0
	open_up(true)
	t.eq(Guide.next(land.state), [{"icon": "sign"}, {"words": "We're closed, so nobody will buy. Click CLOSED in Business"}, Keys.part("business")], "")
	land.change({"do": "build", "id": sign_id(), "build": null})
	t.ok(Guide.next(land.state)[0] != {"icon": "sign"} or not "closed" in str(Guide.next(land.state)), "no sign, nothing to open")


func test_coins_in_a_box_count_as_paid_for_the_guide(t):
	begin()
	land.state.money = 0
	t.eq(Guide.next(land.state).back().get("words", ""), "Keep gathering. Drivers will stop.", "nothing paid yet, but goods are on offer")
	land.set_build(box, {"coins": 3})
	t.eq(Guide.next(land.state), Guide._next_building(land.state), "a box with coins and no money is paid")


func test_the_guide_asks_for_a_sign_then_a_till(t):
	begin()
	land.state.money = 0
	land.change({"do": "build", "id": sign_id(), "build": null})
	t.eq(Guide.next(land.state), [{"icon": "sign"}] + Guide._build("a road sign beside the highway"), "")
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": "sign", "cell": Vector2i(22, 1), "turn": 0, "left": 0}})
	land.change({"do": "build", "id": box, "build": null})
	t.eq(Tills.BOX, "honesty_box", "")
	t.eq(Guide.next(land.state), [{"icon": "honesty_box"}] + Guide._build("an honesty box near your crate"), "")


func test_the_guide_says_when_nothing_is_on_offer(t):
	begin()
	land.state.money = 0
	land.set_build(box, {"till": land.state.builds[box].till.merged({"items": ["stone"]}, true)})
	t.eq(Guide.next(land.state), [{"icon": "crate"}, {"words": "Put goods for sale in a crate near your till"}], "the box sells stone, the crate holds wood")
	land.set_build(box, {"till": land.state.builds[box].till.merged({"items": ["wood"]}, true)})
	land.state.keeps["wood"] = 5
	t.eq(Homestead.on_offer(land.state), {}, "")
	t.eq(Guide.next(land.state), [{"icon": "crate"}, {"words": "Store more than you're keeping, or keep less in Business"}, Keys.part("business")], "")


func test_nothing_is_on_offer_while_closed(t):
	begin()
	t.eq(Homestead.on_offer(land.state).keys(), ["wood"], "")
	t.eq([open_up(true), Homestead.on_offer(land.state), land.state.builds[box].till.items], ["", {}, ["wood", "stone"]], "the box still lists the same")
	t.eq(land.sell("wood", 2, crate, Vector2.ZERO), 2, "whoever's already here gets theirs")
	t.eq([open_up(false), Homestead.on_offer(land.state).keys()], ["", ["wood"]], "")
	land.stand(SAM, Vector2(40.5, 20.5))
	t.eq([open_up(true), land.state.is_closed], ["", true], "from anywhere")


func test_sold_out(t):
	begin()
	var offer := Homestead.on_offer(land.state)
	t.eq([offer.has("wood"), offer.has("stone")], [true, false], "")
	land.change({"do": "keep", "item": "wood", "many": 5})
	t.eq(Homestead.on_offer(land.state).has("wood"), false, "keeping them all counts")


func test_an_older_save_is_open(t):
	begin()
	var old: Dictionary = land.state.duplicate(true)
	old.erase("is_closed")
	t.eq(Homestead.new(old, land.today).state.is_closed, false, "")
