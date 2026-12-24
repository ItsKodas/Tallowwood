extends RefCounted

# Tags on items and the rules of what a setup of storage takes.


func test_every_storable_item_and_dish_has_known_tags(t):
	for item in Things.STORABLE + Dishes.ALL:
		var tags := Storing.tags_of(item)
		t.ok(not tags.is_empty(), "%s has tags" % item)
		t.ok(tags.all(func(tag): return tag in Storing.TAGS), "%s only has known tags" % item)
	t.eq(Storing.tags_of("nonsense"), [], "an unknown item has none")


func test_tags_match_the_spec(t):
	t.eq(Storing.tags_of("planks"), ["Wood", "Building"])
	t.eq(Storing.tags_of("hoe"), ["Farming", "Gear"])
	t.eq(Storing.tags_of("tomatoes"), ["Produce", "Food"])
	t.eq(Storing.tags_of("loaves"), ["Food"])
	t.eq(Storing.tags_of("grass"), ["Raw", "Building"])
	t.eq(Storing.tags_of("garden_salad"), ["Meal"])
	t.eq(Storing.tags_of("find_bowser"), ["Town"])
	t.eq(Storing.tags_of("pastry_pie_wings"), ["Food", "Pastry"])
	t.eq(Storing.TAGS.slice(-3), ["Town", "Waste", "Pastry"], "town things last, before waste and then pastries")


func test_what_each_kind_can_hold(t):
	t.eq(Storing.tags_for("wood_rack"), ["Raw", "Wood", "Building"])
	t.eq(Storing.tags_for("bay"), ["Raw", "Stone", "Building"])
	t.eq(Storing.tags_for("fridge"), ["Produce", "Food", "Meal", "Pastry"])
	var all: Array = Storing.TAGS.duplicate()
	all.erase("Meal")
	t.eq(Storing.tags_for("crate"), all)
	t.eq(Storing.can_set("wood_stockpile"), false)
	t.eq(Storing.can_set("pile"), false)
	t.eq(Storing.can_set("crate"), true)
	t.eq(Storing.can_set("fridge"), true)


func test_wants(t):
	t.ok(Storing.wants({"what": "crate"}, "wood"), "bare crate wants wood")
	var food := {"what": "crate", "takes": {"tags": ["Food"], "items": []}}
	t.ok(Storing.wants(food, "tomatoes") and Storing.wants(food, "loaves"), "food takes produce and bread")
	t.ok(not Storing.wants(food, "wood"), "food doesn't take wood")
	var one := {"what": "crate", "takes": {"tags": [], "items": ["wood"]}}
	t.ok(Storing.wants(one, "wood") and not Storing.wants(one, "sticks"), "just wood")
	t.ok(not Storing.wants({"what": "fridge"}, "wood"), "a fridge can't hold it at all")
	t.ok(not Storing.is_set_for({"what": "crate"}, "wood"), "Anything isn't a setup")
	t.ok(Storing.is_set_for(one, "wood"), "a setup chosen for wood")
	var crate := {"what": "crate", "takes": {"tags": [], "items": ["wood"]}, "slots": [{"item": "wood", "count": 3}, null, {"item": "sticks", "count": 2}, null]}
	t.eq(Storing.strays(crate), ["sticks"])
	t.eq(Storing.strays({"what": "fridge", "slots": [{"item": "wood", "count": 1}]}), ["wood"], "a fridge has strays too")
	var meal := {"what": "fridge", "takes": {"tags": ["Meal"], "items": []}, "slots": [{"item": "garden_salad", "count": 1}, {"item": "lettuces", "count": 2}, {"item": "rotten_food", "count": 1}, null]}
	t.eq(Storing.strays(meal), ["lettuces"], "dishes are wanted in a Meal fridge, rotten food never a stray")
	meal.slots = [{"item": "garden_salad", "count": 1}, {"item": "rotten_food", "count": 1}]
	t.eq(Storing.strays(meal), [], "no noise")


func test_toggled(t):
	var bare := {"what": "crate"}
	var food = Storing.toggled(bare, "Food", "", true)
	t.eq(food, {"tags": ["Food"], "items": []})
	t.eq(Storing.toggled({"what": "crate", "takes": food}, "Food", "", false), null)
	var fridge := {"what": "fridge", "takes": {"tags": ["Meal"], "items": []}}
	t.eq(Storing.toggled(fridge, "Wood", "", true), fridge.takes)
	t.eq(Storing.toggled(bare, "", "tomatoes", true), {"tags": [], "items": ["tomatoes"]})
	t.eq(Storing.toggled({"what": "crate", "takes": food}, "", "tomatoes", true), {"tags": ["Food"], "items": ["tomatoes"]})


func test_cleaned_and_sound(t):
	t.eq(Storing.cleaned({"tags": ["Food", "Wood"], "items": ["tomatoes"], "by": "X"}, "wood_rack"), {"tags": ["Wood"], "items": []})
	t.eq(Storing.cleaned({"tags": ["Food", "Raw"], "items": []}, "crate"), {"tags": ["Raw", "Food"], "items": []}, "tags in list order")
	t.eq(Storing.cleaned({"tags": "Food", "items": 3}, "crate"), null)
	t.eq(Storing.cleaned("Food", "crate"), null)
	t.eq(Storing.cleaned({"tags": ["Meal"], "items": []}, "crate"), null, "nothing left")
	t.eq(Storing.is_sound({"tags": ["Nope"], "items": []}), false)
	t.ok(Storing.is_sound(null))
	t.ok(Storing.is_sound({"tags": ["Food"], "items": ["wood"], "by": "Sam"}))
	t.eq(Storing.is_sound({"tags": "Food", "items": []}), false)
	t.eq(Storing.is_sound({"tags": [], "items": ["zzz"]}), false)
