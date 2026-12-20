extends "res://tests/helper.gd"

# Buying in Tallowwood: small things in your bag, big ones (or any you'd rather not carry) on tomorrow's free town pallet,
# finds gone for good once bought, and the pallet kept off the phone.

var _was := []


# names on their own land with $500 at 10 am, no traffic coming.
func open_up(names := [SAM, JO]) -> void:
	start(names)
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	land.state.hour = 10.0
	land.change({"do": "money", "money": 500})
	for name in names:
		land.set_person(name, {"bar": Bag.empty(Things.BAR)})
	land.take_changes()


# The display Lorna shows item on.
func lornas(item: String) -> int:
	for id: int in Town.displays("lornas"):
		if Town.layout().builds[id].shows == item:
			return id
	return -1


# Bert's display for slot, with item put on show there.
func berts(slot: int, item: String) -> int:
	var town: Dictionary = land.state.town.duplicate(true)
	town.shown[slot] = item
	land.change({"do": "town", "town": town})
	return Town.displays("berts")[slot]


# name in town, standing in front of the display.
func at(name: String, display: int) -> void:
	var build: Dictionary = Town.layout().builds[display]
	land.send_to(name, Town.IN_TOWN, Town.to_sim(Vector2(Town.front_cells(build)[0]) + Vector2.ONE * 0.5))


func buy(name: String, display: int, deliver := false) -> String:
	return land.request(name, "buy", {"display": display, "deliver": deliver})


func town_orders() -> Array:
	return land.state.orders.values().filter(func(one): return one.from == "town")


func bought() -> Array:
	return land._changes.filter(func(change): return change.do == "town_bought")


func wait_for(seconds: float) -> void:
	for i in int(seconds / 0.05):
		land.orders.step(0.05)
		land.traffic.step(0.05)


func test_small_thing_goes_in_your_bag(t):
	open_up()
	var star := lornas("neon_star")
	at(SAM, star)
	t.eq(buy(SAM, star), "", "")
	t.eq(land.state.money, 500 - 45, "")
	t.eq(land.today.town, 45, "counted as town spending")
	t.eq(bar_count(SAM, "neon_star"), 1, "in Sam's bar")
	t.eq(land.state.town.trips[SAM].carried, ["neon_star"], "")
	t.eq(town_orders(), [], "nothing on the pallet")
	t.eq(bought(), [{"do": "town_bought", "by": SAM, "item": "neon_star", "is_coming": false}], "")
	t.eq(TownTrade.on_display(land.state, star), "neon_star", "Lorna always has another")


func test_big_thing_comes_on_tomorrows_pallet(t):
	open_up()
	var bowser := berts(0, "find_bowser")
	at(SAM, bowser)
	t.eq(buy(SAM, bowser), "", "")
	t.eq(land.state.money, 500 - 150, "")
	var orders := town_orders()
	t.eq(orders.size(), 1, "")
	t.eq(orders[0].due, (land.state.day + 1) * 24.0 + 8.0, "first thing tomorrow")
	t.eq([orders[0].paid, orders[0].by, orders[0].buyers, orders[0].goods, orders[0].is_out], [0, SAM, [SAM], {"find_bowser": 1}, false], "free")
	t.eq(Orders.counted(land.state), 0, "not one of the phone's orders")
	t.eq(bar_count(SAM, "find_bowser"), 0, "not in the bag")
	t.eq(land.state.town.trips[SAM].coming, ["find_bowser"], "")
	t.eq(bought().back().is_coming, true, "")


func test_full_bag_offers_the_pallet(t):
	open_up()
	var star := lornas("neon_star")
	at(SAM, star)
	fill_bar(SAM)
	fill_pack(SAM)
	var before: int = land.state.money
	t.eq(land.request(SAM, "buy", {"display": star, "deliver": false}), TownTrade.FULL)
	t.eq(land.state.money, before, "nothing paid")
	t.eq(land.request(SAM, "buy", {"display": star, "deliver": true}), "")
	t.eq(town_orders().size(), 1, "on the pallet instead")
	t.eq(land.state.money, before - 45, "")


func test_a_find_is_gone_for_good(t):
	open_up()
	var lamp := berts(1, "find_kero_lamp")
	at(SAM, lamp)
	at(JO, lamp)
	t.eq(buy(SAM, lamp), "", "")
	t.eq(land.state.town.shown[1], "", "the slot's sold")
	t.eq(land.state.town.found.find_kero_lamp, {"by": SAM, "day": land.state.day}, "")
	t.eq(bar_count(SAM, "find_kero_lamp"), 1, "")
	t.eq(buy(JO, lamp), TownTrade.SOLD, "")


func test_ordinary_pieces_stay_on_show(t):
	open_up()
	var crate := berts(2, "old_milk_crate")
	at(SAM, crate)
	t.eq(buy(SAM, crate), "", "")
	t.eq(land.state.town.shown[2], "old_milk_crate", "there's always one more milk crate")
	t.eq(land.state.town.found, {}, "")


func test_one_find_two_buyers(t):
	open_up()
	var clock := berts(3, "find_servo_clock")
	at(SAM, clock)
	at(JO, clock)
	var answers := [buy(SAM, clock), buy(JO, clock)]
	land.tick(0.05)
	t.eq(answers, ["", TownTrade.SOLD], "")
	t.eq(land.state.money, 500 - 50, "only one paid")
	t.eq([bar_count(SAM, "find_servo_clock"), bar_count(JO, "find_servo_clock")], [1, 0], "")


func test_shops_shut_outside_nine_to_five(t):
	open_up()
	var star := lornas("neon_star")
	var cooler := berts(0, "find_cooler")
	at(SAM, star)
	at(JO, cooler)
	land.state.hour = 8.9
	t.eq(buy(SAM, star), "Lorna's is shut. Opens at 9.", "")
	land.state.hour = 17.0
	t.eq(buy(JO, cooler), "Bert's is shut. Opens at 9.", "")
	t.eq(land.state.money, 500, "")
	land.state.hour = 9.0
	t.eq(buy(SAM, star), "", "open at nine")


func test_what_cant_be_bought(t):
	open_up()
	var star := lornas("neon_star")
	at(SAM, star)
	t.eq(buy(SAM, Town.counter("lornas")), Homestead.NONSENSE, "a counter's no display")
	t.eq(buy(SAM, 3), Homestead.NONSENSE, "nor is a build at the stop")
	t.eq(land.request(SAM, "buy", {"display": star}), Homestead.NONSENSE, "")
	t.eq(buy(SAM, Town.displays("berts")[5]), Homestead.TOO_FAR, "Bert's is next door")
	land.change({"do": "money", "money": 44})
	t.eq(buy(SAM, star), Orders.TOO_DEAR, "")
	t.eq([land.state.money, bar_count(SAM, "neon_star")], [44, 0], "")


func test_buying_from_the_stop_is_refused(t):
	open_up()
	var star := lornas("neon_star")
	t.eq(land.request(SAM, "buy", {"display": star, "deliver": false}), TownTrade.NOT_IN_TOWN)
	land.send_to(JO, Town.RIDING, Town.RIDING_SPOT)
	t.eq(buy(JO, star), Homestead.IN_THE_CAB, "")
	t.eq(land.state.money, 500, "")


func test_a_full_pallet_starts_another(t):
	# Eight boards fill one pallet, the ninth starts another for the same morning, and past MOST_PALLETS full it's refused.
	open_up()
	land.change({"do": "money", "money": 5000})
	var board := lornas("board_welcome")
	at(SAM, board)
	for i in Pages.STACKS:
		t.eq(buy(SAM, board), "", "board %d" % i)
	t.eq(town_orders().size(), 1, "one pallet so far")
	t.eq(buy(SAM, board), "", "the ninth")
	var ids := TownTrade.todays_orders(land.state)
	t.eq(ids.size(), 2, "a second pallet")
	t.eq(land.state.orders[ids[1]].goods, {"board_welcome": 1}, "")
	t.eq(land.state.orders[ids[1]].due, land.state.orders[ids[0]].due, "the same morning")
	t.eq([land.state.orders[ids[1]].by, land.state.orders[ids[1]].buyers, land.state.orders[ids[1]].from], [SAM, [SAM], "town"], "")
	# Something small still fits on the first while there's room: here there isn't, so it goes on the second.
	for i in Pages.STACKS * (TownTrade.MOST_PALLETS - 1) - 1:
		t.eq(buy(SAM, board), "", "")
	t.eq(TownTrade.todays_orders(land.state).size(), TownTrade.MOST_PALLETS, "")
	var money: int = land.state.money
	t.eq(buy(SAM, board), TownTrade.PALLET_FULL, "")
	t.eq(land.state.money, money, "the last isn't paid for")
	t.eq(land.state.town.trips[SAM].coming.size(), Pages.STACKS * TownTrade.MOST_PALLETS, "")
	t.eq(Orders.counted(land.state), 0, "none of them the phone's")


func test_the_ninth_and_tenth_buyers_get_a_second_pallet(t):
	# Ten friends each buy a board. The first eight are on one pallet and the last two on another; both come next morning,
	# each saying who it's from, and neither counts towards the phone's six orders.
	var names := []
	for i in 10:
		names.append("Friend%d" % i)
	open_up(names)
	land.change({"do": "money", "money": 1000})
	var board := lornas("board_roos")
	for name in names:
		at(name, board)
		t.eq(buy(name, board), "", name)
	var ids := TownTrade.todays_orders(land.state)
	t.eq(ids.size(), 2, "")
	t.eq(land.state.orders[ids[0]].buyers, names.slice(0, 8), "")
	t.eq(land.state.orders[ids[1]].buyers, names.slice(8), "the ninth and tenth")
	t.eq(Orders.counted(land.state), 0, "")
	for i in Pages.MOST_ORDERS:
		t.eq(land.request(names[0], "order", {"from": "seeds", "goods": {"radish_seeds": 1}, "way": Pages.STANDARD}), "", "phone order %d" % i)
	t.eq(Orders.counted(land.state), Pages.MOST_ORDERS, "")
	for id: int in land.state.orders.keys():
		if land.state.orders[id].from != "town":
			t.eq(land.request(names[0], "cancel_order", {"id": id}), "", "")
	for i in names.size():
		land.send_to(names[i], Town.STOP, Plot.START_SPOTS[i] + PLAYS_AT)
	land.take_changes()
	land.state.day += 1
	land.state.hour = 8.1
	wait_for(120.0)
	var pallets: Array = land.state.builds.values().filter(func(one): return one.what == "pallet" and one.has("from_town"))
	t.eq(pallets.size(), 2, "both on the ground")
	t.eq(pallets.map(func(one): return one.from_town), [names.slice(0, 8), names.slice(8)], "")
	t.eq(land.state.orders.values().filter(func(one): return one.from == "town"), [], "")


func test_six_phone_orders_still_go_with_a_town_pallet(t):
	open_up()
	var bowser := berts(0, "find_bowser")
	at(SAM, bowser)
	t.eq(buy(SAM, bowser), "", "")
	for i in Pages.MOST_ORDERS:
		t.eq(land.request(JO, "order", {"from": "seeds", "goods": {"radish_seeds": 1}, "way": Pages.STANDARD}), "", "order %d" % i)
	t.eq(land.request(JO, "order", {"from": "seeds", "goods": {"radish_seeds": 1}, "way": Pages.STANDARD}), Orders.TOO_MANY % Pages.MOST_ORDERS, "")
	t.eq(Orders.counted(land.state), Pages.MOST_ORDERS, "")


func test_town_orders_come_only_from_buying(t):
	open_up()
	var bowser := berts(0, "find_bowser")
	at(SAM, bowser)
	buy(SAM, bowser)
	var id: int = land.state.orders.keys()[0]
	t.eq(land.request(SAM, "cancel_order", {"id": id}), Homestead.NONSENSE, "nobody cancels the town pallet")
	t.eq(land.state.orders.size(), 1, "")
	t.eq(land.request(SAM, "order", {"from": "town", "goods": {"find_cooler": 1}, "way": Pages.STANDARD}), Homestead.NONSENSE, "")
	t.eq(land.state.orders.size(), 1, "")


func test_town_pallet_is_tagged_with_buyers(t):
	open_up()
	var bowser := berts(0, "find_bowser")
	var board := lornas("board_roos")
	at(SAM, bowser)
	at(JO, board)
	t.eq(buy(SAM, bowser), "", "")
	t.eq(buy(JO, board), "", "")
	t.eq(buy(SAM, bowser), TownTrade.SOLD, "")
	var orders := town_orders()
	t.eq(orders.size(), 1, "one pallet for both")
	t.eq([orders[0].by, orders[0].buyers, orders[0].goods], [SAM, [SAM, JO], {"find_bowser": 1, "board_roos": 1}], "")
	land.take_changes()
	land.state.day += 1
	land.state.hour = 8.1
	wait_for(60.0)
	var pallets: Array = land.state.builds.values().filter(func(one): return one.what == "pallet")
	t.eq(pallets.size(), 1, "on the ground")
	t.eq(pallets[0].get("from_town"), [SAM, JO], "")
	t.eq([Bag.count(pallets[0].slots, "find_bowser"), Bag.count(pallets[0].slots, "board_roos")], [1, 1], "")
	var delivered := land._changes.filter(func(change): return change.do == "delivered")
	t.eq(delivered.size(), 1, "")
	t.eq(delivered[0].get("buyers"), [SAM, JO], "")
	t.eq(land.state.orders, {}, "")


func test_phone_pallets_have_no_buyers(t):
	open_up()
	land.request(SAM, "order", {"from": "seeds", "goods": {"radish_seeds": 1}, "way": Pages.STANDARD})
	land.take_changes()
	land.state.day += 1
	land.state.hour = 8.1
	wait_for(60.0)
	var pallets: Array = land.state.builds.values().filter(func(one): return one.what == "pallet")
	t.eq(pallets.size(), 1, "")
	t.ok(not pallets[0].has("from_town"), "")
	t.ok(not land._changes.filter(func(change): return change.do == "delivered")[0].has("buyers"), "")


func test_phone_never_shows_the_town_order(t):
	open_up([SAM])
	_was = [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = SAM
	Session.world = land
	var bowser := berts(0, "find_bowser")
	at(SAM, bowser)
	buy(SAM, bowser)
	var app := DeliveryApp.new()
	app.show_all()
	t.eq(app._coming.get_child_count(), 0, "nothing on its way, as far as the phone knows")
	var rows := app.get_children().filter(func(one): return one is BusinessRow)
	t.ok(rows.all(func(row): return row._kind.name != "From town"), "not in the phone book")
	t.eq(rows.size(), Pages.BUSINESSES.size() - 1, "")
	land.request(SAM, "order", {"from": "seeds", "goods": {"radish_seeds": 1}, "way": Pages.STANDARD})
	app.show_all()
	t.eq(app._coming.get_child_count(), 2, "a heading and Dot's card")
	var cancels := app.find_children("*", "ChunkyButton", true, false).filter(func(button): return button.parts.any(func(part): return part.get("words", "") == "Cancel"))
	t.eq(cancels.size(), 1, "only Dot's can be cancelled")
	for i in Pages.MOST_ORDERS - 2:
		land.request(SAM, "order", {"from": "seeds", "goods": {"radish_seeds": 1}, "way": Pages.STANDARD})
	t.eq(DeliveryApp.why_not(land.state, {"radish_seeds": 1}, 1), "", "five on the way, and the town pallet doesn't count")
	app.free()
	Session.state = _was[0]
	Session.me = _was[1]
	Session.world = _was[2]


func test_a_new_land_has_six_on_show(t):
	open_up()
	var town: Dictionary = land.state.town
	t.eq(town.shown.size(), TownStock.SHOWS, "")
	t.ok(town.shown.all(func(item): return TownStock.is_find(item)), "all finds: %s" % [town.shown])
	t.eq(town.since, [land.state.day, land.state.day, land.state.day, land.state.day, land.state.day, land.state.day], "")
	t.eq([town.found, town.trips, town.told, town.changes_on], [{}, {}, false, land.state.day + TownStock.CHANGES_EVERY], "")


func test_fresh_shelves_leave_out_what_was_found(t):
	var luck := RandomNumberGenerator.new()
	luck.seed = 3
	var found := {}
	for item in TownStock.FINDS:
		if item != "find_cream_can":
			found[item] = {"by": SAM, "day": 1}
	var shelves: Dictionary = TownTrade.fresh_shelves(found, 4, luck)
	t.eq(shelves.shown, ["find_cream_can", "old_milk_crate", "old_enamel_jug", "old_kero_tin", "old_milk_crate", "old_enamel_jug"], "a small one goes on a shelf")
	t.eq(shelves.since, [4, 4, 4, 4, 4, 4], "")
	found = {}
	for item in TownStock.FINDS:
		if item != "find_bowser":
			found[item] = {"by": SAM, "day": 1}
	shelves = TownTrade.fresh_shelves(found, 4, luck)
	t.eq(shelves.shown, ["old_milk_crate", "old_enamel_jug", "old_kero_tin", "find_bowser", "old_milk_crate", "old_enamel_jug"], "a big one on the floor")
	t.eq(shelves.since, [4, 4, 4, 4, 4, 4], "")
	var a: Array = TownTrade.fresh_shelves({}, 1, luck).shown
	var b: Array = TownTrade.fresh_shelves({}, 1, luck).shown
	t.ok(a != b or TownTrade.fresh_shelves({}, 1, luck).shown != a, "shuffled")


func test_opening_a_save_keeps_its_town(t):
	open_up()
	var lamp := berts(1, "find_kero_lamp")
	at(SAM, lamp)
	buy(SAM, lamp)
	var saved: Dictionary = land.state.duplicate(true)
	var again := Homestead.new(saved.duplicate(true), {})
	t.eq([again.state.town.shown, again.state.town.since, again.state.town.found], [saved.town.shown, saved.town.since, saved.town.found], "")
	var old: Dictionary = saved.duplicate(true)
	old.erase("town")
	again = Homestead.new(old, {})
	t.eq([again.state.town.shown.size(), again.state.town.found, again.state.town.trips], [TownStock.SHOWS, {}, {}], "an old save gets a fresh town")


func test_a_find_already_found_cannot_be_bought_again(t):
	open_up()
	var clock := berts(2, "find_servo_clock")
	var town: Dictionary = land.state.town.duplicate(true)
	town.found["find_servo_clock"] = {"by": JO, "day": 1}
	land.change({"do": "town", "town": town})
	at(SAM, clock)
	t.eq(buy(SAM, clock), TownTrade.SOLD, "a shelf change or edited save can't put it back")
	t.eq([land.state.money, bar_count(SAM, "find_servo_clock")], [500, 0], "nothing paid or carried")


func test_an_unknown_shelf_item_is_replaced_on_load(t):
	var rng := RandomNumberGenerator.new()
	var shown := ["find_cooler", "not_a_thing", "find_servo_clock", "", "old_kero_tin", "find_bowser"]
	var state := {"day": 5, "town": {"shown": shown, "since": [1, 1, 1, 1, 1, 1], "found": {"find_cooler": {"by": SAM, "day": 2}}}}
	TownTrade.fill_in(state, rng)
	t.eq(state.town.shown.size(), 6, "")
	for item in state.town.shown:
		t.ok(item in TownStock.FINDS or item in TownStock.ORDINARY, "%s is real" % item)
	t.ok(not state.town.shown.has("find_cooler"), "found stays found")
	t.eq(state.town.found.keys(), ["find_cooler"], "found kept")
	var fine := {"day": 5, "town": {"shown": ["find_cooler", "", "find_servo_clock", "old_kero_tin", "find_bowser", "find_mile_post"], "since": [1, 1, 1, 1, 1, 1], "found": {}}}
	var before: Array = fine.town.shown.duplicate()
	TownTrade.fill_in(fine, rng)
	t.eq(fine.town.shown, before, "a good town, sold slot and all, isn't reset")
