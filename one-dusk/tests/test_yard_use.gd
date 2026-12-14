extends "res://tests/pages_kit.gd"

# E at a vehicle, or beside one of its people at a bench, and what the prompt says about it.

const PARKED := "vehicle:8"


func use(station: String, view: Dictionary, mine := {}) -> Dictionary:
	return StationUse.at(station, view, "Sam", mine)

func words(station: String, view: Dictionary, mine := {}) -> String:
	return StationWords.prompt(station, view, "Sam", mine)

func asks(deed: Dictionary) -> Array:
	return [deed.get("ask"), deed.get("args")]


func test_a_vehicle_on_the_road_gets_a_park(t):
	var view := busy_yard()
	t.ok(use("vehicle:9", view).has("place"), "choose where with the mouse")
	t.eq(words("vehicle:9", view), "E: park the caravan", "and it says so")
	view.yard.squares = 5
	t.ok(use("vehicle:9", view).get("say", "").contains("room"), "nowhere for it to go")
	t.ok(not words("vehicle:9", view).contains("E: "), "so nothing is offered: " + words("vehicle:9", view))

func test_one_press_takes_an_order(t):
	var view := busy_yard()
	t.eq(asks(use("vehicle:7", view)), ["take_order", {"diner": 20}], "the semi's driver")
	t.ok(not use("vehicle:7", view).has("done"), "the diner does the talking")
	view.yard.bell.hold_left = 30.0
	t.ok(use("vehicle:7", view).done.contains("bell"), "unless the bell is holding orders, and then it says so")
	view.yard.orders = []
	t.eq(asks(use(PARKED, view)), ["take_order", {"diner": 21}], "the first of two")
	view.yard.orders = [21]
	t.eq(asks(use(PARKED, view)), ["take_order", {"diner": 22}], "then the other")

func test_one_waiting_diner_is_served_at_once(t):
	var view := busy_yard()
	give_plate(view, 80)
	view.yard.orders = [22]
	t.eq(asks(use(PARKED, view)), ["serve", {"diner": 22}], "only one has ordered")
	t.eq(words(PARKED, view), "E: serve the passenger", "which one")

func test_two_waiting_diners_are_a_choice(t):
	var view := busy_yard()
	give_plate(view, 80)
	t.ok(use(PARKED, view).has("open"), "a panel")
	t.eq(words(PARKED, view), "E: serve one of them", "and it says so")
	t.eq(asks(use(PARKED, view, {"ticket": 22})), ["serve", {"diner": 22}], "a ticket in hand has already settled it")
	t.eq(words(PARKED, view, {"ticket": 22}), "E: serve the passenger", "and it says who")
	t.ok(use(PARKED, view, {"ticket": 20}).has("open"), "someone else's ticket hasn't")

func test_nobody_is_offered_food_by_empty_hands(t):
	var view := busy_yard()
	t.ok(not words(PARKED, view).contains("E: "), words(PARKED, view))
	t.ok(use(PARKED, view).say.contains("pass"), "where to get a plate: " + use(PARKED, view).say)

func test_a_loose_board_is_fixed_at_the_vehicle_and_not_at_a_bench(t):
	var view := busy_yard()
	view.yard.vehicles[1].loose = true
	var deed := use(PARKED, view)
	t.eq(asks(deed), ["patch", {"vehicle": 8}], "beside the ute")
	t.ok(deed.still.call(view, "Sam"), "worth starting")
	t.eq(words(PARKED, view), "E: fix their tray board", "and it says so")
	t.ok(not use(PARKED, view, {"at_bench": true}).has("ask"), "not from a bench across the yard")
	view.yard.vehicles[1].loose = false
	t.ok(not deed.still.call(view, "Sam"), "someone else fixed it")
	view.yard.vehicles.remove_at(1)
	t.ok(not deed.still.call(view, "Sam"), "they've gone")

func test_nothing_left_to_do(t):
	var view := busy_yard()
	for one in view.yard.diners:
		one.served = true
	t.eq([use(PARKED, view), words(PARKED, view)], [{}, "They're all done"], "fed")
	t.eq([use("vehicle:99", view), words("vehicle:99", view)], [{}, ""], "gone")
