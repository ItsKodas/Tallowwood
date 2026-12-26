extends "res://tests/stocking_land.gd"

# What goods were bought for, followed from the truck to the sale or the bin (StockCosts). Everything here goes through what
# really makes, sells or loses the goods, so a cost that's dropped, counted twice or worked out before the goods have gone shows.
# Costs are in cents.

const OVEN_AT := Vector2i(34, 5)
const FRYER_AT := Vector2i(20, 14)


func _reset() -> void:
	Ages.today = 0
	Ages.now = 0.0
	Ages.cook_now = 0.0


# Sam on clear land with these in the hotbar and nothing else.
func begin(goods := {}) -> void:
	start([SAM])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	land.traffic._until_hungry = 1e9
	land.state.hour = 12.0
	land.state.cook_clock = 0.0
	Ages.set_clock(land.state)
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR), "pack": []})
	give(SAM, goods)


# Already here, and this is what they cost altogether.
func cost(item: String, many: int, cents: int) -> void:
	land.state.stock_costs[item] = {"many": float(many), "cents": float(cents)}


# What every one of these still about cost, in whole cents.
func left(item: String) -> int:
	return roundi(land.state.stock_costs.get(item, {}).get("cents", 0.0))


func carrying(item: String) -> float:
	return land.state.stock_costs.get(item, {}).get("many", 0.0)


func page() -> Dictionary:
	return land.state.books.today


# After something's really been sold: what the page says it made is what the wallet and the honesty boxes took.
func paid_for(t) -> void:
	t.eq(Books.profit(page(), Staff.cost_so_far(land.state)), Homestead.profit_today(land.state), "the page has the money that came in")


# Out of Sam's hotbar, as if they went somewhere nothing hears of.
func lose(item: String, many: int) -> void:
	var bar: Array = land.state.people[SAM].bar.duplicate(true)
	assert(Bag.take(bar, item, many) == many)
	land.set_person(SAM, {"bar": bar})


func wait(seconds: float) -> void:
	land.state.cook_clock += seconds
	Ages.cook_now = land.state.cook_clock


func by(id: int) -> void:
	land.stand(SAM, Plot.middle_of(land.state.builds[id]) + Vector2(0.0, 0.9))


func bake(id: int, does: String) -> String:
	return land.request(SAM, "bake", {"id": id, "does": does, "slot": 0, "seen": int(land.state.builds[id].get("acts", 0)), "now": NAN})


func fry(id: int, does: String, all := false) -> String:
	return land.request(SAM, "fry", {"id": id, "does": does, "all": all, "slot": 0, "seen": int(land.state.builds[id].get("acts", 0)), "now": land.state.cook_clock})


# Sharing what was paid.

func test_grown_and_bought_ones_share_the_cost(t):
	begin({"lettuces": 20})
	land.costs.bought("veg", {"lettuces": 10}, 200)
	lose("lettuces", 1)
	t.eq(land.costs.sold("lettuces", 1), 1000, "half were grown, so it's half of $20")
	t.eq([left("lettuces"), carrying("lettuces")], [19000, 9.5], "")
	t.eq(land.costs.sold("lettuces", 1, true), 1000, "the same, asked before it's gone")


func test_never_more_than_a_bought_one(t):
	begin({"lettuces": 20})
	land.costs.bought("veg", {"lettuces": 10}, 200)
	lose("lettuces", 19)
	t.eq(land.costs.sold("lettuces", 1, true), 2000, "ten of them carry a cost and there's one, but it's still $20")


# Goods somewhere that isn't counted would be charged too much when some are sold, and called wasted at night.
func test_goods_are_counted_wherever_they_are(t):
	begin({"stone": 1})
	fill(put("crate", Vector2i(30, 12)), {"wood": 2})
	put("bin", Vector2i(32, 12), {"rubbish": [{"item": "tomatoes", "count": 3}, null]})
	put("oven", Vector2i(34, 12), {"tray": {"food": "flour", "count": 4, "in_at": 0.0, "in_by": SAM}})
	put("fryer", Vector2i(36, 12), {"basket": {"food": "wings", "count": 5}, "hanging": {"item": "hot_chips", "count": 6, "cold_at": 60.0}})
	land.set_person(SAM, {"pack": [{"item": "gravel", "count": 7}], "off_hand": {"item": "flowers", "count": 8}, "plates": Plates.of(["garden_salad", "garden_salad"])})
	land.state.work = {SAM: {"jobs": [{"item": "planks", "many": 9, "by": SAM}], "ready": {"bricks": 10}, "left": 1.0}}
	land.staff.walkers.append({"name": "Kim", "carries": "fruit_cup", "loads": [{"item": "pumpkins", "many": 11}]})
	var there := land.costs._there()
	there.erase("")
	var for_planks: int = Things.RECIPES.planks.takes.wood * 9
	t.eq(there, {"stone": 1, "wood": 2 + for_planks, "tomatoes": 3, "loaves": 4, "wings": 5, "hot_chips": 6, "gravel": 7, "flowers": 8, "garden_salad": 2,
		"bricks": 10, "fruit_cup": 1, "pumpkins": 11}, "")


func test_what_was_grown_costs_nothing(t):
	begin({"lettuces": 5})
	lose("lettuces", 1)
	t.eq([land.costs.sold("lettuces", 1), land.state.stock_costs], [0, {}], "")
	_reset()


func test_delivery_is_shared_by_price(t):
	begin()
	var goods := {"wings": 4, "butter": 2}
	var worth := Pages.price("butcher", goods)
	land.costs.bought("butcher", goods, worth + 11)
	t.eq(left("wings"), roundi((worth + 11) * 100.0 * Pages.price("butcher", {"wings": 4}) / worth), "wings carry the most of it")
	t.eq(left("wings") + left("butter"), (worth + 11) * 100, "and all of it's there")


func test_an_order_its_shop_no_longer_sells(t):
	begin()
	land.costs.bought("veg", {"wood": 10, "lettuces": 5}, 60)
	t.eq([left("wood"), left("lettuces")], [4000, 2000], "shared by how many there are")
	land.state.stock_costs = {}
	land.costs.bought("veg", {"wood": 10}, 60)
	t.eq(left("wood"), 6000, "and none of it's lost")


func test_seeds_and_the_town_carry_none(t):
	begin()
	land.costs.bought("seeds", {"radish_seeds": 10}, 18)
	land.costs.bought(TownTrade.FROM, {"lettuces": 5}, 50)
	t.eq(land.state.stock_costs, {}, "")


func test_an_order_brings_its_cost_with_it(t):
	begin()
	land.state.money = 500
	land.state.hour = 10.0
	t.eq(land.request(SAM, "order", {"from": "timber", "goods": {"wood": 10}, "way": Pages.STANDARD}), "", "")
	var paid := 500 - int(land.state.money)
	t.eq(land.state.stock_costs, {}, "not till it's here")
	land.state.day += 3
	for i in 2400:
		land.orders.step(0.05)
		land.traffic.step(0.05)
	t.eq(all_of("wood"), 10, "on a pallet")
	t.eq([left("wood"), carrying("wood")], [paid * 100, 10.0], "delivery and all")


# Made into something else.

func test_a_salad_carries_what_went_in(t):
	kitchen()
	cost("lettuces", 4, 8000)
	t.eq(land.request(SAM, "prep", {"id": table, "dish": "garden_salad"}), "", "")
	drive(Dishes.HAND_SECONDS + 0.5)
	t.eq(land.request(SAM, "prep_done", {"id": table, "dish": "garden_salad", "again": false}), "", "")
	t.eq([left("lettuces"), carrying("lettuces")], [6000, 3.0], "one of four lettuces")
	t.eq([left("garden_salad"), carrying("garden_salad")], [2000, 5.0], "over five plates")


func test_crafting_moves_the_cost(t):
	begin()
	var bench := build(SAM, "workbench", Vector2i(23, 5))
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR)})
	give(SAM, {"wood": 5})
	cost("wood", 5, 500)
	t.eq(land.request(SAM, "make", {"id": bench, "item": "planks", "many": 3}), "", "")
	t.eq(left("wood") + left("planks"), 500, "nothing's lost while it's on the bench")
	for i in 200:
		land.making.benches.staffed(bench, "Pat")
		land.making.step(0.05)
	t.eq([left("wood"), left("planks"), carrying("planks")], [200, 300, 6.0], "three of the five")


func test_the_mill_moves_the_cost(t):
	begin()
	var mill := put("hand_mill", OVEN_AT)
	by(mill)
	give(SAM, {"wheat": 5})
	cost("wheat", 5, 1000)
	t.eq(land.request(SAM, "mill", {"id": mill}), "", "")
	t.eq([left("wheat"), left("flour")], [600, 400], "two sheaves a bag")


func test_pastries_carry_the_dough_and_filling(t):
	begin()
	var prep := put("prep_table", OVEN_AT)
	by(prep)
	var filling: int = Pastries.SHAPES.roll.uses
	give(SAM, {"flour": 2, "butter": 1, "wings": filling})
	cost("flour", 2, 300)
	cost("butter", 1, 200)
	cost("wings", filling, 1000)
	t.eq(land.request(SAM, "dough", {"id": prep, "kind": Pastries.BUTTER}), "", "")
	t.eq([left("flour"), left("butter"), left(Pastries.BUTTER)], [0, 0, 500], "a ball of dough")
	t.eq(land.request(SAM, "shape", {"id": prep, "shape": "roll", "fillings": ["wings"], "dough": Pastries.BUTTER}), "", "")
	var raw := Pastries.raw_of(Pastries.id_of("roll", ["wings"], false))
	t.eq([left("wings"), left(Pastries.BUTTER), left(raw), carrying(raw)], [0, 0, 1500, float(Pastries.SHAPES.roll.tray)], "over the tray")


func test_bread_carries_the_flour(t):
	begin()
	var oven := put("oven", OVEN_AT)
	by(oven)
	give(SAM, {"flour": 4})
	cost("flour", 4, 1200)
	t.eq(bake(oven, "put_in"), "", "")
	t.eq([left("flour"), left("loaves"), carrying("loaves")], [600, 600, 4.0], "half the flour, over a tray of four")
	wait(Baking.BAKES.flour.bakes + 1.0)
	t.eq(bake(oven, "take"), "", "")
	t.eq([left("loaves"), page().wasted], [600, 0], "the same out of the oven")


func test_burnt_bread_is_wasted(t):
	begin()
	var oven := put("oven", OVEN_AT)
	by(oven)
	give(SAM, {"flour": 2})
	cost("flour", 2, 600)
	t.eq(bake(oven, "put_in"), "", "")
	wait(Baking.BAKES.flour.bakes + Baking.BAKES.flour.burns + 1.0)
	t.eq(bake(oven, "take"), "", "")
	t.eq([page().wasted, land.state.stock_costs], [600, {}], "")


# Four wings from the butcher, in the oil till this many seconds on, and lifted.
func fried_wings(seconds: float) -> int:
	begin({"wings": 4})
	cost("wings", 4, 3600)
	var fryer := put("fryer", FRYER_AT)
	by(fryer)
	assert(fry(fryer, "put_in", true) == "")
	assert(fry(fryer, "lower") == "")
	wait(seconds)
	assert(fry(fryer, "lift") == "")
	return fryer


func test_fried_wings_carry_the_raw_ones(t):
	var fryer := fried_wings(Frying.FOODS.wings.cooked + 5.0)
	t.eq([left("wings"), left("chicken_wings"), carrying("chicken_wings")], [0, 3600, 4.0], "")
	t.eq(fry(fryer, "take"), "", "")
	t.eq([left("chicken_wings"), land.costs._there().get("chicken_wings", 0)], [3600, 4], "two in my hands, two hanging")
	land.set_person(SAM, {"plates": land.state.people[SAM].plates.slice(1)})
	t.eq(land.costs.sold("chicken_wings", 1), 900, "a quarter, already out of my hands")
	t.eq(land.costs.sold("chicken_wings", 1, true), 900, "and one still in them")
	_reset()


func test_burnt_wings_are_wasted(t):
	fried_wings(Frying.FOODS.wings.burnt + 5.0)
	t.eq([page().wasted, land.state.stock_costs], [3600, {}], "")
	_reset()


# Sold.

func test_the_last_plate_is_charged_in_full(t):
	kitchen()
	land.state.people[SAM].plates = Plates.of(["garden_salad"])
	cost("garden_salad", 1, 400)
	land.traffic.add_hungry(["garden_salad"])
	t.ok(drive_until(func(): return land.state.builds[counter].get("ticket") != null, 120.0), "")
	land._spots[SAM] = Dishes.behind(land.state, land.state.builds[counter])
	t.eq(land.request(SAM, "serve", {"id": counter}), "", "")
	t.eq([page().sold.garden_salad, land.state.stock_costs], [[1, Dishes.price("garden_salad"), 400], {}], "")
	paid_for(t)


func test_the_last_plate_staff_serve_is_too(t):
	shop()
	land._spots[SAM] = Vector2(60.5, 45.5)
	fill(fridge, {"garden_salad": 1})
	cost("garden_salad", 1, 400)
	worker("counter", counter)
	land.traffic.add_hungry(["garden_salad"])
	for i in 6000:
		drive_staff(0.05)
		if page().sold.has("garden_salad"):
			break
	t.eq([page().sold.get("garden_salad"), land.state.stock_costs], [[1, Dishes.price("garden_salad"), 400], {}], "")
	paid_for(t)


# A café with one salad in the fridge that cost $4, and somebody waiting for it.
func one_ordered() -> Dictionary:
	shop()
	fill(fridge, {"garden_salad": 1})
	cost("garden_salad", 1, 400)
	land._spots[SAM] = Vector2(5.5, 30.5)
	assert(land.request(SAM, "till_orders", {"id": counter, "takes_orders": true}) == "")
	var car := land.traffic.add_hungry(["garden_salad"])
	assert(drive_until(func(): return land.state.builds[counter].get("ticket") != null, 240.0))
	land._spots[SAM] = Dishes.behind(land.state, land.state.builds[counter])
	assert(land.request(SAM, "serve", {"id": counter}) == "")
	return land.traffic.shopper(car.id)


func step_all(seconds: float) -> void:
	for i in int(seconds / 0.05):
		land.traffic.step(0.05)
		land.kitchen.step(0.05)
		land.staff.step(0.05)
		land.service.step(0.05)


func test_a_plate_brought_out_is_charged_in_full(t):
	var one := one_ordered()
	step_all(10.0)
	land._spots[SAM] = Vector2(21.5, 10.5)
	t.eq(land.request(SAM, "take_plate", {"id": fridge, "dish": "garden_salad"}), "", "")
	land._spots[SAM] = one.at + Vector2(0.7, 0.0)
	t.eq(land.request(SAM, "bring", {"id": one.id}), "", "")
	t.eq([page().sold.garden_salad[2], land.state.stock_costs], [400, {}], "")
	paid_for(t)


func test_a_plate_staff_bring_out_is_too(t):
	one_ordered()
	land._spots[SAM] = Vector2(5.5, 30.5)
	worker("counter", counter)
	for i in 6000:
		step_all(0.05)
		if page().sold.has("garden_salad"):
			break
	t.eq([page().sold.get("garden_salad", [0, 0, 0])[2], land.state.stock_costs], [400, {}], "")
	paid_for(t)


func test_goods_over_the_counter_carry_their_cost(t):
	kitchen()
	var crate := put("crate", Vector2i(26, 10))
	fill(crate, {"wood": 20})
	cost("wood", 10, 5000)
	land.request(SAM, "till_sells", {"id": counter, "what": "wood", "is_on": true})
	land._spots[SAM] = Dishes.behind(land.state, land.state.builds[counter])
	land.traffic.else_roll = 0.9
	var car: Dictionary = land.traffic.add(true, "car", ["wood"])
	car.many = 4
	t.ok(drive_until(func(): return land.state.builds[counter].get("ticket") != null), "")
	t.eq(land.kitchen.serve(SAM, counter), "", "")
	t.eq(page().sold.wood, [4, 4 * Things.ITEMS.wood.price, 1000], "four of twenty, half of them bought at $5")
	t.eq(left("wood"), 4000, "")
	paid_for(t)


func test_an_honesty_box_goes_by_what_was_paid(t):
	shop()
	fill(crate_in, {"wood": 20})
	cost("wood", 20, 6000)
	var box := put(Tills.BOX, Vector2i(24, 11), {"till": Tills.only(["wood"]), "coins": 0, "notes": []})
	t.eq(Zones.zone_of(land.state, box), zone, "in the shop")
	t.eq(land.box_sale("wood", 4, box, 0.5), 4, "")
	t.eq(page().sold.wood, [4, 2 * Things.ITEMS.wood.price, 1200], "half paid for, and all of it cost something")
	paid_for(t)


# Gone to waste.

func test_good_food_in_a_bin_is_wasted_that_night(t):
	begin({"loaves": 10})
	cost("loaves", 10, 5000)
	var bin := put("bin", Vector2i(24, 6))
	by(bin)
	var put_in := func(many: int) -> String: return land.request(SAM, "bin_put", {"id": bin, "slot": 0, "many": many, "list": "bar", "item": "loaves"})
	t.eq(put_in.call(6), "", "")
	t.eq([page().wasted, left("loaves")], [0, 5000], "it can still come out")
	t.eq(land.request(SAM, "bin_take", {"id": bin, "slot": 0, "many": 2, "item": "loaves"}), "", "")
	land._empty_bins()
	t.eq([page().wasted, left("loaves")], [2000, 3000], "four of ten")


func test_hot_plates_in_a_bin_are_wasted_now(t):
	begin()
	land.set_person(SAM, {"plates": Plates.of(["chicken_wings", "chicken_wings"], {"cold_at": 60.0})})
	cost("chicken_wings", 2, 1800)
	var bin := put("bin", Vector2i(24, 6))
	by(bin)
	t.eq(land.request(SAM, "bin_plates", {"id": bin}), "", "")
	t.eq([page().wasted, land.state.stock_costs], [1800, {}], "")
	_reset()


func test_food_gone_off_is_wasted_once(t):
	kitchen()
	Ages.set_clock(land.state)
	fill(fridge, {"garden_salad": 5})
	cost("garden_salad", 5, 2000)
	land.end_day()
	t.eq([land.state.books.days[-1].wasted, left("garden_salad")], [0, 2000], "a fridge keeps it the first night")
	land.end_day()
	t.eq([land.state.books.days[-1].wasted, land.state.stock_costs], [2000, {}], "and not the second")
	land.end_day()
	t.eq(land.state.books.days[-1].wasted, 0, "")
	_reset()


# The night would find these anyway, but the page should say so when it happens.
func test_waste_shows_as_soon_as_it_happens(t):
	begin()
	var crate := put("crate", Vector2i(30, 12))
	fill(crate, {"lettuces": 3})
	cost("lettuces", 3, 6000)
	land.ageing.run()
	land.state.day += 7
	Ages.set_clock(land.state)
	t.eq(land.ageing.run(), 3, "")
	t.eq([page().wasted, land.state.stock_costs], [6000, {}], "gone off on a shelf in the day")
	page().wasted = 0
	var bin := put("bin", Vector2i(33, 12))
	by(bin)
	land.state.cook_clock = 100.0
	Ages.set_clock(land.state)
	land.set_person(SAM, {"plates": Plates.of(["chicken_wings"], {"cold_at": 60.0})})
	cost("chicken_wings", 1, 900)
	t.eq(land.request(SAM, "bin", {"id": bin}), "", "")
	t.eq([page().wasted, land.state.stock_costs], [900, {}], "a plate gone cold in my hands, thrown out")
	page().wasted = 0
	var hotbox := put("hotbox", Vector2i(31, 14))
	var slots: Array = land.state.builds[hotbox].slots.duplicate(true)
	slots[0] = {"item": "chicken_wings", "count": 2, "day": Ages.today, "hot": Ages.now - 1.0}
	land.set_build(hotbox, {"slots": slots})
	by(hotbox)
	cost("chicken_wings", 2, 1800)
	t.eq(land.request(SAM, "throw_out", {"id": hotbox}), "", "")
	t.eq([page().wasted, land.state.stock_costs], [1800, {}], "dried out in a hotbox, thrown out")
	page().wasted = 0
	cost("garden_salad", 1, 400)
	land.staff._plate_back({"name": "Kim", "at": Vector2(21.0, 11.5), "carries": "garden_salad", "fridge": 0})
	t.eq([page().wasted, land.state.stock_costs], [400, {}], "a plate staff had nowhere to put")
	_reset()


func test_what_nothing_heard_of_is_settled_at_night(t):
	begin({"loaves": 10, "wood": 10})
	cost("loaves", 10, 5000)
	cost("wood", 10, 3000)
	lose("loaves", 4)
	lose("wood", 4)
	land.end_day()
	t.eq(land.state.books.days[-1].wasted, 2000, "food that's gone was wasted, and wood was built with")
	t.eq([left("loaves"), left("wood")], [3000, 1800], "")
	_reset()


# A save.

func test_a_damaged_save_keeps_only_whats_good(t):
	for bad: Variant in [null, 3, "x", []]:
		var state := {"stock_costs": bad}
		StockCosts.drop_bad(state)
		t.eq(state.stock_costs, {}, str(bad))
	var state := {"stock_costs": {"loaves": {"many": 2, "cents": 300}, "gone_item": {"many": 1, "cents": 5}, "wood": {"many": NAN, "cents": 5}, "stone": {"many": 1.0, "cents": INF},
		"wings": {"many": -1.0, "cents": 5.0}, "butter": 4, 7: {"many": 1, "cents": 1}}}
	StockCosts.drop_bad(state)
	t.eq(state.stock_costs, {"loaves": {"many": 2.0, "cents": 300.0}}, "")
	state = {}
	StockCosts.drop_bad(state)
	t.eq(state.stock_costs, {}, "and one from before there were any")


# The strongest check: a whole truck stop with staff cooking, carrying and selling, and every bit of food on it costing $1. However
# it's cooked, sold or binned, no cost may be lost, and none may be made up. Its luck is different every run.

func _sold_cents(of_page: Dictionary) -> int:
	return of_page.sold.values().reduce(func(sum, line): return sum + line[2], 0)


func _left_cents() -> float:
	return land.state.stock_costs.values().reduce(func(sum, one): return sum + one.cents, 0.0)


# Every food whose cost isn't carried by exactly as many as there are.
func _adrift() -> Dictionary:
	var there := land.costs._there()
	var out := {}
	for item: String in Things.ITEMS:
		if Books.is_food(item) and absf(carrying(item) - there.get(item, 0)) > 0.01:
			out[item] = [carrying(item), there.get(item, 0)]
	return out


func test_a_busy_day_loses_no_cost(t):
	var save: Dictionary = bytes_to_var(var_to_bytes(Presets.save_of("everything", SAM)))
	land = Homestead.new(save.state, save.today)
	land.arrive(SAM, Looks.clean({"name": SAM}))
	land.stand(SAM, Vector2(44, 9))
	land.set_person(SAM, {"asleep": false})
	# Nothing's picked, as what's grown costs nothing.
	for cell in land.state.soil.keys():
		land.change({"do": "soil", "cell": cell, "soil": null})
	# The fridges and hotboxes are empty and there are makings for salads, so staff have to cook, and there's good food in a bin.
	for id: int in land.state.builds:
		if land.state.builds[id].what in ["fridge", "hotbox"]:
			fill(id, {})
	for one: Dictionary in land.state.staff.values():
		if one.job == "prep":
			var storage := Kitchen.cooks_from(land.state, land.state.builds[one.post]).filter(func(id): return land.state.builds[id].what in ["crate", "shelves"])
			fill(storage[0], {"lettuces": 10, "tomatoes": 10, "radishes": 10})
	put("bin", Vector2i(60, 40), {"rubbish": [{"item": "tomatoes", "count": 3}]})
	land.state.stock_costs = {}
	var there := land.costs._there()
	t.ok(Dishes.MADE.keys().all(func(dish): return dish == "cut_chips" or there.get(dish, 0) == 0), "no plates yet")
	var began := 0
	for item: String in there:
		if Books.is_food(item) and there[item] > 0:
			cost(item, there[item], there[item] * 100)
			began += there[item] * 100
	land.state.awaits_start = false
	land.state.hour = 11.0
	# Till a meal they've cooked is sold.
	for i in 5000:
		land.tick(0.1)
		if page().sold.keys().any(func(item): return Dishes.MADE.has(item)):
			break
	var sold := _sold_cents(page())
	t.ok(page().sold.keys().any(func(item): return Dishes.MADE.has(item) and page().sold[item][2] > 0), "staff cooked something and sold it, with what it cost")
	paid_for(t)
	t.eq(_adrift(), {}, "during the day")
	# Each sale and each loss is rounded to a cent.
	t.ok(absf(_left_cents() + sold + page().wasted - began) < 30.0, "during the day, out by %.1f" % (_left_cents() + sold + page().wasted - began))
	land.end_day()
	var closed: Dictionary = land.state.books.days[-1]
	t.ok(closed.wasted >= 300, "with the bin's")
	t.eq(_adrift(), {}, "in the morning")
	var out_by: float = _left_cents() + _sold_cents(closed) + closed.wasted - began
	t.ok(absf(out_by) < 30.0, "in the morning, out by %.1f" % out_by)
	_reset()
