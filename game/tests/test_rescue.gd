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


# A 6-wide driveway crossing the strip at x 20..25.
func cross_the_strip() -> void:
	for y in range(-2, 1):
		for x in range(20, 26):
			land.change({"do": "build", "id": land.state.next_id, "build": {"what": "driveway", "cell": Vector2i(x, y), "turn": 0, "left": 0}})


func test_an_ambulance_stops_clear_of_a_driveway(t):
	var car := open_up()
	cross_the_strip()
	land.stand(SAM, Vector2(23.5, -3.95))
	car.merge({"x": 23.0, "speed": 8.0}, true)
	t.eq(hit(car), "", "knocked down")
	var ends: Dictionary = Parking.driveway_ends(land.state)
	t.ok(not ends.is_empty(), "there is a driveway")
	var ambulance: Dictionary = land.traffic.vehicles.filter(func(one): return one.kind == "ambulance")[0]
	t.ok(not Parking.covers(ends, ambulance.spot, "ambulance"), "it stops clear of the driveway")


func test_an_ambulance_still_comes_when_only_driveway_is_left(t):
	var car := open_up()
	cross_the_strip()
	# Parked cars right up to either side of the driveway, so the only room left is on it.
	var ends: Dictionary = Parking.driveway_ends(land.state)
	var xs := range(4, 14, 3) + range(33, int(Plot.SIZE.x) + 1, 3)
	for x in xs:
		var parked := land.traffic.add(true, "car")
		parked.merge({"x": float(x), "spot": float(x), "y": Plot.LAYBY, "doing": Traffic.PARKED, "speed": 0.0}, true)
	land.stand(SAM, Vector2(23.5, -3.95))
	car.merge({"x": 23.0, "speed": 8.0}, true)
	t.eq(hit(car), "", "knocked down")
	var ambulances: Array = land.traffic.vehicles.filter(func(one): return one.kind == "ambulance")
	t.eq(ambulances.size(), 1, "it still comes")
	t.ok(land.rescue.calls[0].car != 0, "and is sent")
	t.ok(Parking.covers(ends, ambulances[0].spot, "ambulance"), "it has to stop on the driveway")
