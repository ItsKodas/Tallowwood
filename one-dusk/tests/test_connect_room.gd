func test_nobody_starts_inside_somebody_else(t):
	var taken := []
	for i in ConnectRoom.START_SPOTS.size():
		var spot := ConnectRoom.free_spot(taken)
		for other in taken:
			t.ok(spot.distance_to(other) >= ConnectRoom.ELBOW_ROOM, "person %d" % (i + 1))
		taken.append(spot)

func test_skips_a_spot_someone_walked_to(t):
	var near_first: Vector2 = ConnectRoom.START_SPOTS[0] + Vector2(0.5, 0.5)
	t.eq(ConnectRoom.free_spot([near_first]), ConnectRoom.START_SPOTS[1], "the next one")
	t.ok(ConnectRoom.free_spot(ConnectRoom.START_SPOTS) in ConnectRoom.START_SPOTS, "still somewhere if all are taken")
