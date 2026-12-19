extends "res://tests/helper.gd"

# Digging, planting and picking, and letting the grass grow back.

const HERE := Vector2i(22, 5)


func open_up() -> void:
	start([SAM, JO])
	clear_land()
	land.stand(SAM, Vector2(22.5, 4.0))


func tend(slot: int, cell := HERE) -> String:
	land._time += 1.0
	return land.request(SAM, "tend", {"cell": cell, "slot": slot})


func slot_of(item: String) -> int:
	var bar: Array = land.state.people[SAM].bar
	for i in bar.size():
		if bar[i] != null and bar[i].item == item:
			return i
	return -1


func test_from_grass_to_dinner(t):
	open_up()
	give(SAM, {"hoe": 1, "radish_seeds": 1})
	t.eq(tend(slot_of("radish_seeds")), "", "seeds do nothing on grass")
	t.ok(not land.state.soil.has(HERE), "so there's no soil yet")
	t.eq(tend(slot_of("hoe")), "", "dug")
	t.eq(tend(slot_of("radish_seeds")), "", "planted")
	t.eq(bar_count(SAM, "radish_seeds"), 0, "the seed's gone in")
	t.eq(tend(slot_of("hoe")), Farming.NOTHING_TO_PICK, "a hoe won't hurt it")
	land.state.day += Things.CROPS.radishes.days
	t.eq(tend(slot_of("hoe")), "", "picked")
	t.eq([bar_count(SAM, "radishes"), land.state.soil[HERE]], [1, Garden.BARE], "and the soil's ready for more")


func test_a_pickaxe_lets_the_grass_back(t):
	open_up()
	give(SAM, {"hoe": 1, "radish_seeds": 1})
	tend(slot_of("hoe"))
	t.eq(tend(slot_of("pickaxe")), "", "")
	t.ok(not land.state.soil.has(HERE), "it's grass again")
	tend(slot_of("hoe"))
	tend(slot_of("radish_seeds"))
	tend(slot_of("pickaxe"))
	t.eq(land.state.soil[HERE].what, "radishes", "never what's growing")


func test_strawberries_come_again(t):
	open_up()
	var soil := Garden.plant("strawberries", 1)
	var picked := 0
	for day in range(1, 60):
		if Garden.is_ripe(soil, day):
			soil = Garden.picked(soil, day)
			picked += 1
	t.eq([picked, soil], [Things.CROPS.strawberries.times, Garden.BARE], "then they're done")


# Seeds have to be worth buying, but never a way to make money without growing anything.
# How it looked before the stage went by days left, for a crop that's never had to wait.
func _stage_by_days_in(soil: Dictionary, day: int) -> int:
	if Garden.is_ripe(soil, day):
		return Garden.STAGES - 1
	return 0 if day <= soil.planted else 1 if (day - soil.from) * 2 <= soil.ready - soil.from else 2


func test_a_crop_that_waited_looks_no_further_on(t):
	for what: String in Things.CROPS:
		var soil := Garden.plant(what, 5)
		var days: int = Things.CROPS[what].days
		for day in range(4, 5 + days + 2):
			t.eq(Garden.stage(soil, day), _stage_by_days_in(soil, day), "%s on day %d looks as it did" % [what, day])
	# Three dry days for one, and the other planted three days later, so both have the same days left.
	var waited := Garden.plant("pineapples", 5)
	waited.ready += 3
	var fresh := Garden.plant("pineapples", 8)
	t.eq(waited.ready, fresh.ready)
	for day in range(9, fresh.ready + 1):
		t.eq(Garden.stage(waited, day), Garden.stage(fresh, day), "day %d" % day)
	t.eq(Garden.stage(waited, 12), 1, "still in leaf, with 4 of its 8 days left")
	# A strawberry that's been picked keeps its leaves until it's ripe again.
	var berries := Garden.picked(Garden.plant("strawberries", 1), 5)
	t.eq([Garden.stage(berries, 5), Garden.stage(berries, 6), Garden.stage(berries, 7)], [2, 2, Garden.STAGES - 1])


func test_what_they_earn(t):
	for what in Things.CROPS:
		var crop: Dictionary = Things.CROPS[what]
		# Seed potatoes aren't sold yet: a later task adds them once the plant is drawn.
		if not Pages.BUSINESSES.seeds.sells.has(crop.seed):
			continue
		var cost: int = Pages.BUSINESSES.seeds.sells[crop.seed]
		var times: int = crop.get("times", 1)
		var days: int = crop.days + crop.get("again", 0) * (times - 1)
		var a_day: float = float(Things.ITEMS[what].price * crop.gives * times - cost) / days
		t.ok(a_day >= 1.8 and a_day <= 3.5, "%s earn $%.2f a day for each tile" % [what, a_day])


func test_digging_where_you_cant(t):
	open_up()
	give(SAM, {"hoe": 1})
	grow(HERE, "rock")
	t.eq(tend(slot_of("hoe")), Homestead.CLEAR_IT, "")
	t.eq(tend(slot_of("hoe"), Vector2i(40, 20)), Homestead.TOO_FAR, "")
	t.eq(tend(99), Homestead.NONSENSE, "")


func test_old_and_broken_saves(t):
	open_up()
	var save: Dictionary = bytes_to_var(var_to_bytes(land.saved()))
	save.state.erase("soil")
	save.state.erase("orders")
	land = Homestead.new(save.state, save.today)
	t.eq([land.state.soil, land.state.orders], [{}, {}], "from before there were any")
	save.state.soil = {HERE: {"what": "bananas"}, Vector2i(-9, 3): Garden.BARE, "x": 3, Vector2i(3, 3): Garden.plant("pumpkins", 2)}
	save.state.orders = {3: {"from": "nobody"}, "y": 1}
	land = Homestead.new(save.state, save.today)
	t.eq([land.state.soil.keys(), land.state.orders], [[Vector2i(3, 3)], {}], "only what makes sense is kept")
	var old := Garden.plant("pumpkins", 2)
	old.erase("watered")
	old.erase("dry")
	var odd := Garden.plant("radishes", 2)
	odd.dry = "x"
	odd.dead = "yes"
	save.state.soil = {Vector2i(3, 3): old, Vector2i(4, 3): odd}
	save.state.day = 6
	land = Homestead.new(save.state, save.today)
	t.eq([land.state.soil[Vector2i(3, 3)].watered, land.state.soil[Vector2i(3, 3)].dry], [6, 0], "old crops count as watered today")
	t.eq([land.state.soil[Vector2i(4, 3)].dry, land.state.soil[Vector2i(4, 3)].has("dead")], [0, false], "nonsense is put right")


func dry_night(soil: Dictionary, day: int, counts := true) -> Dictionary:
	return Garden.overnight(soil, day, false, counts)


func test_the_dry_days_table(t):
	var soil := Garden.plant("radishes", 5)
	var ready: int = soil.ready
	var dries := [1, 2, 3, 4, 5, 6]
	for day in range(5, 11):
		var before := soil.duplicate()
		soil = dry_night(soil, day)
		t.eq(before.dry, soil.dry - 1, "a new dictionary each time")
		t.eq(soil.dry, dries[day - 5], "day %d" % day)
		t.eq(soil.ready, ready + day - 4, "waits a day")
		t.eq(Garden.is_wilted(soil), soil.dry >= 3, "wilted on day %d" % day)
		t.ok(not Garden.is_dead(soil), "alive on day %d" % day)
	soil = dry_night(soil, 11)
	t.eq(soil.dry, 7)
	t.ok(Garden.is_dead(soil), "dead on day 11")
	t.ok(not Garden.is_wilted(soil), "dead isn't wilted")
	t.ok(not Garden.is_ripe(soil, 99), "dead isn't ripe")
	t.eq(Garden.ripe({"soil": {HERE: soil}}, 99), {}, "nothing to pick")
	var fresh := Garden.overnight(Garden.plant("radishes", 5), 5, true, true)
	t.eq([fresh.dry, fresh.ready], [0, ready], "watered")


func test_watering_brings_it_back(t):
	var soil := Garden.plant("radishes", 5)
	soil.dry = 5
	var back := Garden.overnight(soil, 6, true, true)
	t.eq([back.dry, Garden.is_wilted(back), back.ready], [0, false, soil.ready])


func test_away_planter_only_waits(t):
	var soil := Garden.plant("radishes", 5)
	var ready: int = soil.ready
	for day in range(5, 12):
		soil = dry_night(soil, day, false)
	t.eq([soil.dry, soil.ready, Garden.is_dead(soil)], [0, ready + 7, false])


func test_ripe_and_dead_dont_count(t):
	var soil := Garden.plant("radishes", 5)
	t.eq(dry_night(soil, soil.ready), soil, "ripe")
	soil.dead = true
	t.eq(dry_night(soil, 5), soil, "dead")


func test_planting_and_picking_count_as_watered(t):
	var soil := Garden.plant("radishes", 4)
	t.eq([soil.watered, soil.dry], [4, 0])
	var berries := Garden.plant("strawberries", 1)
	berries.dry = 2
	var again := Garden.picked(berries, 9)
	t.eq([again.watered, again.dry], [9, 0])


func test_dead_soil_does_nothing(t):
	open_up()
	give(SAM, {"hoe": 1, "radish_seeds": 1})
	var soil := Garden.plant("radishes", land.state.day - 3)
	soil.dead = true
	land.state.soil[HERE] = soil
	for item in ["radish_seeds", "hoe", "pickaxe", ""]:
		t.eq(Farming.job(land.state, HERE, item), "", "nothing with %s" % item)
	for item in ["radish_seeds", "hoe"]:
		t.eq(tend(slot_of(item)), Farming.DEAD, "%s is told how to clear it" % item)
	t.eq(Farming.DEAD, "It's dead.", "the host names no key")
	t.ok(Hands.dead_words().contains(Hands.clear_dead()) and Hands.dig_it_up().contains("press B, click it, then Del"), "I'm told in the same words as digging up")
	t.eq(land.request(SAM, "clear_soil", {"cell": HERE}), "", "cleared")
	t.eq([land.state.soil[HERE], bar_count(SAM, "radish_seeds")], [Garden.BARE, 1], "bare, and no seeds back")
