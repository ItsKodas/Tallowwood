extends "res://tests/pages_kit.gd"

# What vehicles and the people in them are called, on tickets and everywhere else.


func test_a_vehicle_is_known_by_its_color(t):
	var view := busy_yard()
	t.eq(YardWords.vehicle(view.yard.vehicles[0], view), "the blue semi", "semi 7")
	t.eq(YardWords.vehicle(vehicle(6, "ute", 1), view), "the red ute", "ute 6")
	t.eq(YardWords.vehicle(vehicle(7, "semi", 1, {"col": true}), view), "Col's semi", "Col's")

func test_every_cab_has_its_own_word(t):
	t.eq(VehicleLook.CAB_NAMES.size(), VehicleLook.CABS.size(), "one each")
	for i in VehicleLook.CAB_NAMES.size():
		t.eq(VehicleLook.CAB_NAMES.count(VehicleLook.CAB_NAMES[i]), 1, VehicleLook.CAB_NAMES[i])

func test_two_that_look_the_same_are_told_apart(t):
	var view := busy_yard()
	view.yard.vehicles = [vehicle(7, "ute", 1), vehicle(13, "ute", 6), vehicle(14, "ute", 3)]
	t.eq(YardWords.vehicle(view.yard.vehicles[0], view), "the blue ute further from the Sign", "low squares are far from it")
	t.eq(YardWords.vehicle(view.yard.vehicles[1], view), "the blue ute nearer the Sign", "high ones are near it")
	t.eq(YardWords.vehicle(view.yard.vehicles[2], view), "the cream ute", "only the two that match")

func test_people_are_known_by_their_seat(t):
	var view := busy_yard()
	var names: Array = view.yard.diners.map(func(one): return YardWords.who(one, view))
	t.eq(names, ["the driver of the blue semi", "the driver of the cream ute", "the passenger in the cream ute"], "all three")
	view.yard.vehicles[0].col = true
	t.eq(YardWords.who(view.yard.diners[0], view), "Col", "everyone knows Col")
	t.eq(YardWords.heading(view.yard.diners[0], view), "Col's semi", "on a ticket")
	t.eq(YardWords.heading(view.yard.diners[2], view), "Cream ute, passenger", "on a ticket")
