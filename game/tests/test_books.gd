extends "res://tests/stocking_land.gd"

# The money the Money page in Y shows (Books). Whatever happens, a day on the page comes to what the morning card says and to
# what the top of the screen says during it, on every PC and after a save. Costs are in cents, and everything else in dollars.

const START_MONEY := 5000

# Someone else's copy of the land, which only hears the changes.
var friend := {}


func _reset() -> void:
	Ages.today = 0
	Ages.now = 0.0
	Ages.cook_now = 0.0


# A shop with money in hand, no cars, and a friend who's just joined.
func begin() -> void:
	shop()
	land.state.money = START_MONEY
	land.state.money_at_dawn = START_MONEY
	land.state.hour = 10.0
	land.state.awaits_start = false
	Ages.set_clock(land.state)
	land.take_changes()
	friend = land.state.duplicate(true)


func page() -> Dictionary:
	return land.state.books.today


func order(from: String, goods: Dictionary, way := Pages.STANDARD) -> int:
	var id: int = land.state.next_id
	var why := land.request(SAM, "order", {"from": from, "goods": goods, "way": way})
	assert(why == "", why)
	return id


func cancel(id: int) -> void:
	var why := land.request(SAM, "cancel_order", {"id": id})
	assert(why == "", why)


func sale(item: String, many: int, paid: int) -> void:
	land.today.sold[item] = {"many": land.today.sold.get(item, {}).get("many", 0) + many, "paid": land.today.sold.get(item, {}).get("paid", 0) + paid}
	land.change({"do": "money", "money": land.state.money + paid})
	land.change({"do": "sale", "item": item, "many": many, "paid": paid})


func tell_friend() -> void:
	for change in land.take_changes():
		Homestead.apply(friend, change)


# What everything on a page comes to, line by line, as someone reading it would add it up.
func lines_come_to(of_page: Dictionary) -> int:
	return Books.sales_profit(of_page) + Books.others(of_page).reduce(func(sum, one): return sum + one.much, 0)


# Today's page against the top of the screen, and on the friend's PC.
func agrees(t, note: String) -> void:
	tell_friend()
	var wages := Staff.cost_so_far(land.state)
	t.eq(Books.profit(page(), wages), Homestead.profit_today(land.state), note + ": as the top of the screen has it")
	t.eq(lines_come_to(page()), Books.profit(page()), note + ": the lines come to it")
	t.eq(friend.books, land.state.books, note + ": the same on a friend's PC")


func night_agrees(t, note: String) -> void:
	var dawn: int = land.state.money_at_dawn
	land.end_day()
	tell_friend()
	t.eq(land.state.money - dawn, land.state.report.profit, note + ": it's what the wallet gained")
	var closed: Dictionary = land.state.books.days[-1]
	t.eq(Books.profit(closed), land.state.report.profit, note + ": as the morning card has it")
	t.eq(lines_come_to(closed), land.state.report.profit, note + ": the lines come to it")
	t.eq(friend.books, land.state.books, note + ": the same on a friend's PC")
	for state: Dictionary in [land.state, friend]:
		state.awaits_start = false


func test_a_day_adds_up_everywhere(t):
	begin()
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR)})
	fill(crate_in, {"lettuces": 10})
	land.state.stock_costs.lettuces = {"many": 7.0, "cents": 3333.0}
	land.change({"do": "staff", "name": "Kim", "by": SAM, "staff": {"look": 901, "job": "needed", "works_in": Staff.ANYWHERE, "post": 0, "start": 8, "end": 16, "worked": 0.0}})
	order("veg", {"lettuces": 5, "loaves": 5})
	order("seeds", {"radish_seeds": 10})
	order("timber", {"wood": 10})
	agrees(t, "after ordering")
	fill(crate_in, {"lettuces": 7})
	sale("lettuces", 3, 17)
	sale("wood", 2, 8)
	agrees(t, "after selling")
	t.eq(page().sold.lettuces, [3, 17, 1000], "with what the lettuces cost")
	var box := put("donation_box", Vector2i(30, 8), {"coins": 0, "notes": []})
	land.traffic._donate({"id": 9001, "at": Vector2(30.5, 7.5), "doing": "sitting"}, Vector2(30.5, 7.5))
	t.ok(page().got.get(Books.DONATIONS, 0) > 0, "someone gave something")
	agrees(t, "after a donation")
	land.pay_town(6)
	agrees(t, "after a cab")
	land._sweep_boxes()
	t.eq(land.state.builds[box].coins, 0, "it's in the wallet")
	agrees(t, "after emptying the box, which counts nothing twice")
	land.state.hour = 15.0
	friend.hour = 15.0
	t.ok(Staff.cost_so_far(land.state) > 0, "Kim's been working")
	agrees(t, "with wages so far")
	land.staff.arrived({"staff": "Kim", "id": 901, "door": Vector2(30.5, 5.5)})
	land.state.staff.Kim.worked = 7.0
	night_agrees(t, "that night")
	var closed: Dictionary = land.state.books.days[-1]
	t.eq(closed.spent.get(Books.WAGES, 0), land.state.report.wages, "wages paid")
	t.ok(land.state.report.wages > 0, "and there were some")
	t.eq(page(), Books.blank(land.state.day), "a fresh page")
	agrees(t, "in the morning")
	night_agrees(t, "the next night")
	_reset()


func test_an_ambulance_is_on_the_books(t):
	begin()
	land.stand(SAM, Vector2(22.5, -3.95))
	var car := land.traffic.add(true, "car")
	car.merge({"x": 23.0, "speed": 8.0}, true)
	t.eq(land.request(SAM, "knocked", {"id": car.id}), "", "")
	for i in 600:
		land.traffic.step(0.05)
		land.rescue.step(0.05)
	t.eq(page().spent.get(Books.CARE, 0), Rescue.cost(START_MONEY), "")
	agrees(t, "after the ambulance")
	_reset()


func test_water_is_on_the_books(t):
	start([SAM], true)
	clear_land()
	land.state.money = START_MONEY
	land.state.money_at_dawn = START_MONEY
	land.state.hour = 10.0
	var tank := Water.tank_in(land.state)
	land.set_build(tank, {"water": 0})
	land.take_changes()
	friend = land.state.duplicate(true)
	t.eq(land.request(SAM, "order_water", {"many": Pages.BY}), "", "")
	t.eq(page().spent, {Books.WATER: Pages.water_price(Pages.BY)}, "")
	agrees(t, "after ordering water")
	give(SAM, Water.TANKS[1].cost)
	land.stand(SAM, Plot.middle_of(land.state.builds[tank]) + Vector2(0.0, 1.6))
	t.eq(land.request(SAM, "bigger_tank", {}), "", "")
	t.eq(page().spent.get(Books.SUPPLIES, 0), Water.TANKS[1].money, "a bigger tank's money")
	agrees(t, "after a bigger tank")


func test_water_there_was_no_room_for_comes_off(t):
	begin()
	var tank := put(Water.TANK, Vector2i(40, 20), {"water": 0})
	t.eq(land.request(SAM, "order_water", {"many": Pages.BY * 2}), "", "")
	land.set_build(tank, {"water": Water.holds(land.state.builds[tank]) - Pages.BY})
	land.orders._pour(land.state.orders.keys()[0])
	t.eq(page().spent, {Books.WATER: Pages.water_price(Pages.BY)}, "only what went in")
	agrees(t, "after the water came")
	_reset()


func test_shopping_in_town_says_what_it_was(t):
	begin()
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR)})
	var display: int = Town.displays("dots").filter(func(id): return Town.layout().builds[id].get("shows", "") == "radish_seeds")[0]
	land.send_to(SAM, Town.IN_TOWN, Town.to_sim(Vector2(Town.front_cells(Town.layout().builds[display])[0]) + Vector2.ONE * 0.5))
	t.eq(land.request(SAM, "buy", {"display": display, "deliver": false, "many": 5}), "", "")
	t.eq(page().spent, {Books.SEEDS: START_MONEY - land.state.money}, "seeds, not a cab")
	agrees(t, "after shopping")
	_reset()


# Orders.

func test_an_order_is_split_by_what_it_buys(t):
	t.eq(Books.split("veg", {"lettuces": 5}, 110), {Books.STOCK: 110}, "")
	t.eq(Books.split("seeds", {"radish_seeds": 10}, 18), {Books.SEEDS: 18}, "")
	t.eq(Books.split("timber", {"wood": 3}, 33), {Books.SUPPLIES: 33}, "")
	t.eq(Books.split(Pages.WATER, {}, 40), {Books.WATER: 40}, "")
	t.eq(Books.split("veg", {"wood": 10}, 60), {Books.SUPPLIES: 60}, "a shop that no longer sells it")
	t.eq(["wheat", "flour", "loaves", "wood", "radish_seeds"].map(Books.kind_of), [Books.STOCK, Books.STOCK, Books.STOCK, Books.SUPPLIES, Books.SEEDS], "")


func test_cancelling_the_same_day_leaves_no_trace(t):
	begin()
	cancel(order("veg", {"lettuces": 5, "loaves": 5}))
	t.eq([page().spent, page().got, land.state.money], [{}, {}, START_MONEY], "")
	agrees(t, "after cancelling")
	night_agrees(t, "that night")
	_reset()


func test_cancelling_a_later_day_is_money_back(t):
	begin()
	var id := order("timber", {"wood": 10})
	var paid: int = START_MONEY - land.state.money
	night_agrees(t, "the day it's placed")
	t.eq(land.state.books.days[-1].spent, {Books.SUPPLIES: paid}, "")
	cancel(id)
	t.eq([page().spent, page().got], [{}, {Books.BACK: paid}], "")
	agrees(t, "after cancelling")
	night_agrees(t, "the day it's cancelled")
	_reset()


# The lines on a page.

func test_costs_are_rounded_so_they_add_up(t):
	var one := Books.blank(1)
	one.sold = {"lettuces": [1, 5, 133], "tomatoes": [1, 5, 133], "radishes": [1, 5, 134]}
	t.eq(Books.lines(one).map(func(line): return line[3]).reduce(func(sum, much): return sum + much, 0), 4, "$4 altogether, not three lots of $1")
	t.eq(lines_come_to(one), 15, "")
	one.wasted = 260
	one.spent = {Books.STOCK: 20}
	t.eq(Books.others(one).map(func(each): return [each.kind, each.much]), [["wasted", -3], [Books.STOCK, -13]], "bought $20 and used $7")
	t.eq(lines_come_to(one), Books.profit(one), "")
	one.spent = {Books.STOCK: 2}
	t.eq(Books.others(one)[1].words, Books.PAID_BEFORE, "used more than was bought")
	t.eq(lines_come_to(one), Books.profit(one), "")


func test_best_profit_comes_first(t):
	var one := Books.blank(1)
	one.sold = {"lettuces": [1, 50, 4500], "tomatoes": [1, 20, 0], "radishes": [1, 9, 1200]}
	t.eq(Books.lines(one), [["tomatoes", 1, 20, 0], ["lettuces", 1, 50, 45], ["radishes", 1, 9, 12]], "")


# The days kept.

func test_two_weeks_are_kept(t):
	var state := {"day": 1, "books": {"today": Books.blank(1), "days": []}}
	for day in range(1, 21):
		Books.moved(state, {"got": {Books.DONATIONS: day}})
		Books.close(state, {"day": day, "wages": 2})
	t.eq(state.books.days.map(func(each): return each.day), range(8, 21), "the last thirteen, and today's makes fourteen")
	t.eq(state.books.days.map(Books.profit), range(6, 19), "each with its own")
	t.eq(state.books.today, Books.blank(21), "")


func test_a_very_busy_day_is_folded_but_loses_nothing(t):
	for had in [0, 400]:
		var one := Books.blank(1)
		for item in Things.ITEMS.keys().slice(0, 65):
			one.sold[item] = [1, 10, 150]
		if had > 0:
			one.sold[Books.OTHER] = [3, had, 30]
		var state := {"day": 1, "books": {"today": one, "days": []}}
		Books.close(state, {"day": 1, "wages": 0})
		var kept: Dictionary = state.books.days[0]
		t.eq(kept.sold.size(), Books.BEST, "")
		t.eq(Books.came_in(kept), 650 + had, "with $%d of other things already" % had)
		t.eq(kept.sold.values().reduce(func(sum, line): return sum + line[2], 0), 65 * 150 + (30 if had > 0 else 0), "and what they cost")


# Saves.

func test_a_save_keeps_the_books(t):
	begin()
	order("veg", {"lettuces": 5})
	sale("lettuces", 1, 5)
	land.end_day()
	sale("tomatoes", 1, 3)
	var save: Dictionary = bytes_to_var(var_to_bytes(land.saved()))
	var again := Homestead.new(save.state, save.today)
	t.eq(again.state.books, land.state.books, "")
	_reset()


func test_a_save_from_before_starts_from_what_today_has(t):
	var so_far := {"sold": {"tomatoes": {"many": 2, "paid": 6}, "gone_item": {"many": 1, "paid": 9}}, "donated": 4, "spent": 30, "town": 6, "tank": 50, "care": 5}
	var state := {"day": 9}
	Books.fill_in(state, so_far)
	t.eq(state.books.days, [], "")
	t.eq(state.books.today.sold, {"tomatoes": [2, 6, 0], Books.OTHER: [1, 9, 0]}, "what's gone from the game is with the other things")
	t.eq(Books.profit(state.books.today), 15 + 4 - 30 - 6 - 50 - 5, "")
	state = {"day": 9}
	Books.fill_in(state, {"spent": -30})
	t.eq([state.books.today.got, state.books.today.spent], [{Books.BACK: 30}, {}], "more came back than went out")


func test_a_damaged_save_still_opens(t):
	for bad: Variant in [null, 3, "x", [], {"today": 4, "days": 7}]:
		var state := {"day": 2, "books": bad}
		Books.fill_in(state, {})
		t.eq(state.books, {"today": Books.blank(2), "days": []}, str(bad))
	var state := {"day": 2, "books": {"today": {"day": 2, "sold": {"tomatoes": [1, "x", 2], "loaves": [1, 2, 3], 7: [1, 1, 1]}, "got": 4, "spent": {Books.STOCK: NAN, Books.WATER: 5, "rubbish": 9}, "wasted": INF},
		"days": [3, {"day": "x"}, {"day": 1, "sold": []}, {"day": 2}, {"day": 8}]}}
	Books.fill_in(state, {})
	t.eq(state.books.today, Books.blank(2).merged({"sold": {"loaves": [1, 2, 3]}, "spent": {Books.WATER: 5}}, true), "what's good in it is kept")
	t.eq(state.books.days, [Books.blank(1)], "and only days before today")


func test_a_page_for_another_day_isnt_todays(t):
	var state := {"day": 5, "books": {"today": Books.blank(4).merged({"got": {Books.DONATIONS: 7}}, true), "days": []}}
	Books.fill_in(state, {"donated": 2})
	t.eq([state.books.today.day, state.books.today.got], [5, {Books.DONATIONS: 2}], "")


# The graph: how far it goes up and down, and what's torn off so one huge day doesn't flatten the rest.

func _shape(days: Array) -> Dictionary:
	return MoneyGraph.shape_of(days.map(func(one): return {"day": 1, "came": one[0], "went": one[1]}))


func test_the_graph_fits_ordinary_days_whole(t):
	for days: Array in [[[0, 0]], [[5, 0]], [[0, 30]], [[20, 5], [60, 10], [200, 30], [900, 100]], [[100, 20], [130, 40], [170, 60], [220, 80], [290, 100], [380, 120]]]:
		var shape := _shape(days)
		t.ok(shape.step > 0, "%s has a line to draw" % [days])
		for one in days:
			t.ok(shape.up >= one[0] and shape.down >= one[1], "%s fits in %s" % [one, shape])


func test_a_huge_day_is_torn(t):
	var shape := _shape([[9000, 20], [300, 200], [310, 100], [280, 90], [200, 50]])
	t.ok(shape.up < 9000 and shape.up > 310, "torn above the others: %s" % [shape])
	shape = _shape([[100, 20], [110, 1400], [120, 1500], [90, 10], [80, 20], [70, 20], [60, 20], [90, 30], [100, 10], [110, 20]])
	t.ok(shape.down < 1400 and shape.up >= 120, "both big ones, below the line: %s" % [shape])
