extends "res://tests/stocking_land.gd"

# The Waste chip: a crate can be set for rotten food, and rotten food is never moved about by the ordinary rules.

const FROM := Vector2(30.5, 5.5)
const WASTE := {"tags": ["Waste"], "items": []}
const FOOD := {"tags": ["Food"], "items": []}


func _carries(trip: Dictionary, item: String) -> int:
	var many := 0
	for pick in trip.get("pickups", []):
		if pick.item == item:
			many += pick.many
	return many


func test_waste_is_a_tag(t):
	t.eq(Storing.TAGS.slice(-2), ["Waste", "Pastry"], "the last tag but for pastries")
	t.ok("Waste" in Storing.tags_for("crate"), "a crate can be set to it")
	t.ok(not "Waste" in Storing.tags_for("fridge"), "a fridge can't")


func test_a_crate_can_be_set_for_waste(t):
	var crate := {"what": "crate", "takes": WASTE}
	t.ok(Storing.wants(crate, "rotten_food"), "wants rotten food")
	t.ok(not Storing.wants(crate, "tomatoes"), "not tomatoes")
	t.ok(Storing.is_set_for(crate, "rotten_food"), "set for it")


func test_a_food_crate_still_turns_rotten_away(t):
	t.ok(not Storing.wants({"what": "crate", "takes": FOOD}, "rotten_food"), "")
	t.ok(Storing.wants({"what": "crate"}, "rotten_food"), "an Anything crate still takes it")


func test_rotten_is_never_a_stray(t):
	start()
	clear_land()
	var id := put("crate", Vector2i(30, 12))
	land.set_build(id, {"takes": FOOD})
	Bag.put(land.state.builds[id].slots, "rotten_food", 4)
	t.eq(Storing.strays(land.state.builds[id]), [], "none")
	Bag.put(land.state.builds[id].slots, "wood", 2)
	t.eq(Storing.strays(land.state.builds[id]), ["wood"], "wood still is")


func test_tidy_leaves_rotten_alone(t):
	start()
	clear_land()
	var food := put("crate", Vector2i(60, 40))
	put("crate", Vector2i(64, 40))
	land.set_build(food, {"takes": FOOD})
	fill(food, {"rotten_food": 6})
	t.eq(Stocking.tidy(land.state, FROM, Stocking.no_holds()), {}, "left where it is")


func test_no_fills_of_rot(t):
	shop()
	land.set_build(board, {"is_open": false})
	land.set_build(crate_in, {"takes": WASTE})
	fill(back, {"rotten_food": 20})
	var trip := Stocking.plan(land.state, FROM, Stocking.no_holds())
	t.eq(_carries(trip, "rotten_food"), 0, "no trip carries rot: %s" % [trip])
	var sources: Dictionary = Stocking.survey(land.state, Stocking.no_holds()).sources
	t.ok(not sources.has("rotten_food"), "and it is no source")
