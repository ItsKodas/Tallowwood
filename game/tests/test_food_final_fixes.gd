extends "res://tests/stocking_land.gd"

# Review fixes for food that keeps: rotten food is waste, not food; it comes out of a fridge by hand; slot rows follow the clock;
# and yesterday's dish says so.

const FROM := Vector2(30.5, 5.5)


func _reset() -> void:
	Ages.today = 0
	Ages.now = 0.0


func test_rotten_food_is_waste_not_food(t):
	t.eq(Storing.tags_of("rotten_food"), ["Waste"], "")
	t.ok(not Ages.is_food("rotten_food"), "not food")
	t.eq(Storing.TAGS.slice(-2), ["Waste", "Pastry"], "it has a chip, the last but for pastries")
	t.ok(not Stocking.is_wanted_for({"what": "crate", "takes": {"tags": ["Food"], "items": []}}, "fill", "rotten_food"), "a Food crate doesn't want it")


func test_a_stocker_doesnt_carry_rotten_food_into_a_food_crate(t):
	shop()
	land.set_build(board, {"is_open": false})
	land.set_build(crate_in, {"takes": {"tags": ["Food"], "items": []}})
	fill(back, {"rotten_food": 20, "tomatoes": 20})
	var trip := Stocking.plan(land.state, FROM, Stocking.no_holds())
	var rotten := 0
	for pick in trip.get("pickups", []):
		if pick.item == "rotten_food":
			rotten += pick.many
	t.eq(rotten, 0, "none picked up")
	var tomatoes := 0
	for pick in trip.get("pickups", []):
		if pick.item == "tomatoes":
			tomatoes += pick.many
	t.ok(tomatoes > 0, "but the food still goes: %s" % [trip])


func test_bedtime_rotten_food_doesnt_prefer_a_food_crate(t):
	start()
	clear_land()
	var plain := put("crate", Vector2i(30, 12))
	var food := put("crate", Vector2i(34, 12))
	land.set_build(food, {"takes": {"tags": ["Food"], "items": []}})
	land.set_build(plain, {"slots": Bag.empty(Things.BUILDS.crate.slots)})
	t.eq(land.put_down_rotten(3, null), 0, "")
	t.eq(Bag.count(land.state.builds[food].slots, "rotten_food"), 0, "the Food crate is left for food")
	t.eq(Bag.count(land.state.builds[plain].slots, "rotten_food"), 3, "the plain one gets it")


func test_rotten_food_in_a_fridge_comes_out_by_hand(t):
	kitchen()
	land.set_person(SAM, {"bar": Bag.starting_bar()})
	var slots: Array = Bag.empty(Things.BUILDS.fridge.slots)
	slots[0] = {"item": "rotten_food", "count": 3}
	land.set_build(fridge, {"slots": slots})
	t.eq(land.request(SAM, "fetch", {"id": fridge, "slot": 0, "many": 3}), "", "")
	t.eq(Carry.count(land.state.people[SAM], "rotten_food"), 3, "in your hands")
	t.eq(Bag.count(land.state.builds[fridge].slots, "rotten_food"), 0, "out of the fridge")


func test_a_slot_row_follows_the_clock(t):
	Ages.today = 0
	Ages.now = 10.0
	var row := SlotRow.new(4)
	row.slots = [{"item": "tomatoes", "count": 1, "off": 50.0, "at": "shelf", "day": 0}]
	row._process(0.0)
	row._look_at(0)
	t.eq(row.colour_for(row.slots[0]), Color.WHITE, "fresh")
	var before := row.tooltip_text
	Ages.now = 40.0
	row._process(0.0)
	t.eq(row.colour_for(row.slots[0]), SlotRow.tint_of(1), "use it today")
	t.ok(row.tooltip_text != before, "the words moved on: %s" % row.tooltip_text)
	t.ok("Use it today." in row.tooltip_text, row.tooltip_text)
	row.free()
	_reset()


func test_a_dish_made_yesterday_in_a_fridge_says_so(t):
	Ages.today = 3
	t.eq(Ages.words({"item": "garden_salad", "day": 3}, "fridge"), "Keep it in a fridge. Good till tomorrow night.", "today, in a fridge")
	t.eq(Ages.words({"item": "garden_salad", "day": 2}, "fridge"), "Made yesterday. Goes off tonight.", "yesterday, in a fridge")
	t.eq(Ages.words({"item": "garden_salad", "day": 3}, "shelf"), "Goes off tonight unless it's in a fridge.", "out of a fridge")
	_reset()
