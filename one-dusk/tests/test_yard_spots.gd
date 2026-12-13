func vehicle(id: int, square: int, squares: int) -> Dictionary:
	return {"id": id, "square": square, "squares": squares}


func test_parked_vehicles_cover_their_squares(t):
	var parked := vehicle(1, 4, 3)
	t.eq(YardSpots.vehicle_rect(parked, [parked]), Rect2(Vector2(Layout.yard_cell(4)), Vector2(3, 1)), "squares 4 to 6")

func test_waiting_vehicles_queue_off_the_walkable_map(t):
	var all := [vehicle(1, 0, 3), vehicle(2, 3, 1), vehicle(3, 0, 2), vehicle(4, 0, 1), vehicle(5, 0, 3)]
	var queue := all.filter(func(v): return v.square == 0).map(func(v): return YardSpots.vehicle_rect(v, all))
	for i in queue.size():
		t.ok(queue[i].position.y >= Tuning.GRID_HEIGHT, "below the map")
		for j in i:
			t.ok(not queue[i].grow(0.1).intersects(queue[j]), "%d is clear of %d" % [i, j])
	t.ok(queue[0].position.x > queue[1].end.x, "the first to arrive is at the front")

func test_diners_stand_beside_their_own_vehicle(t):
	var parked := vehicle(1, 4, 2)
	var rect := YardSpots.vehicle_rect(parked, [parked])
	var spots := [YardSpots.beside(rect, 0), YardSpots.beside(rect, 1)]
	for spot in spots:
		t.ok(spot.x > rect.position.x and spot.x < rect.end.x, "next to it")
		t.ok(spot.y < rect.position.y and spot.y > rect.position.y - 1.0, "on the kitchen side")
	t.ok(spots[0].distance_to(spots[1]) > 0.4, "not inside each other")

func test_seats(t):
	var benches := [Vector2i(8, 9), Vector2i(10, 9)]
	var taken := []
	for i in 6:
		var seat := YardSpots.free_seat(benches, taken)
		t.ok(not taken.has(seat), "seat %d" % i)
		t.ok(benches.any(func(cell): return Rect2(cell, Vector2.ONE).has_point(YardSpots.seat_spot(seat))), "on a bench")
		taken.append(seat)
	t.eq(YardSpots.free_seat(benches, taken), Vector3i(-1, -1, -1), "all full")


func test_what_each_diner_shows(t):
	var view := {"yard": {"orders": [2, 3], "bell": {"held": [4]}}}
	var diner := func(id: int, patience: float, served := false): return {"id": id, "patience": patience, "served": served}
	t.eq(DinerSigns.of(diner.call(1, 80.0), view), "order", "nobody has asked them yet")
	t.eq(DinerSigns.of(diner.call(2, 80.0), view), "wait", "order's in")
	t.eq(DinerSigns.of(diner.call(4, 80.0), view), "wait", "held by the bell counts")
	t.eq(DinerSigns.of(diner.call(1, 10.0), view), "order_soon", "about to give up on ordering")
	t.eq(DinerSigns.of(diner.call(3, 10.0), view), "wait_soon", "about to give up on food")
	t.eq(DinerSigns.of(diner.call(2, 50.0, true), view), "", "eating")
	t.eq(DinerSigns.of(diner.call(2, 0.0), view), "", "given up")
	for sign_name in ["order", "wait", "order_soon", "wait_soon", "hit", "miss", "flawed", "refused", "hungry", "park", "park_soon", "loose"]:
		t.ok(DinerSigns.PICTURES.has(sign_name), "a picture for " + sign_name)
		t.ok(DinerSigns.PICTURES[sign_name].all(func(row): return row.length() == DinerSigns.WIDTH), "all rows the same width")
