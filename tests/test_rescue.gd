extends "res://tests/helper.gd"

# Walking out onto the highway, and the ambulance.

const ON_ROAD := Vector2(22.5, -3.95)


func open_up(money := 300) -> Dictionary:
	start([SAM, JO])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	land.state.money = money
	land.stand(SAM, ON_ROAD)
	var car := land.traffic.add(true, "car")
	car.merge({"x": 23.0, "speed": 8.0}, true)
	return car


func hit(car: Dictionary) -> String:
	return land.request(SAM, "knocked", {"id": car.id})


func wait_for(seconds: float) -> void:
	for i in int(seconds / 0.05):
		land.traffic.step(0.05)
		land.rescue.step(0.05)


func test_out_cold_and_back_up(t):
	var car := open_up()
	t.eq(hit(car), "", "")
	var person: Dictionary = land.state.people[SAM]
	t.ok(Rescue.is_out(person), "out cold")
	t.ok(Plot.is_land(Vector2i(person.out.at.floor())), "on the grass, not the road")
	t.eq(land.request(SAM, "drop", {"cell": Vector2i(22, 1), "slot": 0, "many": 1}), Homestead.NONSENSE, "they can't do anything")
	t.eq(hit(car), Homestead.NONSENSE, "or be hit twice")
	wait_for(Rescue.LONGEST + 0.5)
	t.ok(not Rescue.is_out(land.state.people[SAM]), "never out for long")
	t.eq([land.state.money, land.today.care], [285, 15], "a little of the money")
	wait_for(40.0)
	t.eq(land.rescue.calls.size(), 0, "the paramedics have gone")
	t.eq(land.traffic.vehicles.filter(func(one): return one.kind == "ambulance").size(), 0, "and so has the ambulance")


func test_what_it_costs(t):
	t.eq([0, 3, 50, 300, 5000].map(Rescue.cost), [0, 3, 5, 15, 40], "never more than there is")


func test_only_by_something_that_could_have(t):
	var car := open_up()
	car.speed = 1.0
	t.eq(hit(car), Homestead.NONSENSE, "too slow")
	car.speed = 8.0
	land.stand(SAM, Vector2(22.5, 6.0))
	t.eq(hit(car), Homestead.NONSENSE, "nowhere near the road")
	t.eq(land.request(SAM, "knocked", {"id": 999}), Homestead.NONSENSE, "no such car")


func test_leaving_while_out(t):
	var car := open_up()
	hit(car)
	land.go_away(SAM)
	wait_for(60.0)
	t.eq([land.state.money, land.rescue.calls.size()], [300, 0], "nobody pays, and the road's clear again")


func test_the_night_ends_it(t):
	var car := open_up()
	hit(car)
	land.rescue.clear()
	t.ok(not Rescue.is_out(land.state.people[SAM]), "")
