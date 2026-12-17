extends "res://tests/kitchen_land.gd"

# However slowly someone walks, or however long they stretch, they lose no more patience getting to the queue than they did
# when everyone walked alike. And the queue goes by who gets there first.


# A hungry driver is out of their car. Gives them.
func _out() -> Dictionary:
	var before := land.traffic.shoppers.size()
	land.traffic.add_hungry(["garden_salad", "fruit_cup"])
	for i in 4000:
		if land.traffic.shoppers.size() > before:
			break
		drive(0.05)
	return land.traffic.shoppers[-1]


# How much patience they have left once they're standing in the line.
func _patience_on_reaching(shopper: Dictionary) -> float:
	for i in 4000:
		if shopper.doing == "queued":
			break
		drive(0.05)
	return shopper.patience


# is_today is everyone walking alike, as they did before.
func _patience_at(speed: float, held := 0.0, is_today := false) -> float:
	kitchen()
	land.traffic.lively = not is_today
	var shopper := _out()
	shopper.speed = speed
	shopper.wait += held
	return _patience_on_reaching(shopper)


func test_slow_walkers_keep_their_patience(t):
	var slow := _patience_at(1.4)
	var usual := _patience_at(2.1, 0.0, true)
	t.ok(absf(slow - usual) < 0.1, "%s walking slowly, %s at the usual pace" % [slow, usual])


func test_held_up_keeps_patience(t):
	var stretched := _patience_at(2.1, Moving.STRETCH_SECONDS, true)
	var usual := _patience_at(2.1, 0.0, true)
	t.ok(absf(stretched - usual) < 0.1, "%s after a stretch, %s without" % [stretched, usual])


func test_first_to_arrive_orders_first(t):
	kitchen()
	land.traffic.add_hungry(["garden_salad", "fruit_cup"])
	land.traffic.add_hungry(["garden_salad", "fruit_cup"])
	for i in 4000:
		if land.traffic.shoppers.size() >= 2:
			break
		drive(0.05)
	var slow: Dictionary = land.traffic.shoppers[0]
	var fast: Dictionary = land.traffic.shoppers[1]
	t.ok(slow.joined < fast.joined, "the slow one got out first")
	t.ok(not slow.has("reached") and land.state.builds[counter].get("ticket") == null, "and isn't there yet")
	var front: Vector2 = Dishes.queue_spots(land.state, land.state.builds[counter])[0]
	for one in [[slow, Vector2(36.5, 2.5), 1.4], [fast, front + Vector2(0.0, -3.0), 2.4]]:
		one[0].merge({"at": one[1], "speed": one[2], "wait": 0.0, "way": [], "goal": Vector2i(-99, -99)}, true)
	for i in 1200:
		if land.state.builds[counter].get("ticket") != null:
			break
		drive(0.05)
	var ticket: Variant = land.state.builds[counter].get("ticket")
	t.ok(ticket != null and ticket.id == fast.id, "the one who got there first ordered: %s" % [ticket])


func test_the_back_of_the_queue_gets_more_patience_on_arrival(t):
	kitchen()
	var line := []
	for i in 3:
		line.append(_out())
		drive(2.0)
	var was := {}
	var jumps := []
	for i in 1200:
		for one in line:
			was[one.id] = one.patience
		drive(0.05)
		for one in line:
			if one.has("reached") and not one.has("jumped"):
				one.jumped = true
				jumps.append(one.patience - was[one.id])
		if jumps.size() == 3:
			break
	t.eq(jumps.size(), 3, "all three reached the line")
	if jumps.size() == 3:
		t.ok(absf(jumps[2] - jumps[0] - 2.0 * Dishes.PATIENCE_BACK) < 0.1, "%s more for the third" % (jumps[2] - jumps[0]))


func test_queued_still_give_up(t):
	kitchen()
	var shopper := _out()
	var patience := _patience_on_reaching(shopper)
	t.ok(patience <= Dishes.PATIENCE + Dishes.PATIENCE_SEAT, "no more than ever: %s" % patience)
	var waited := 0.0
	while shopper.doing in ["to_queue", "queued"] and waited < 300.0:
		drive(0.05)
		waited += 0.05
	t.eq(shopper.doing, "back", "gave up")
	t.ok(absf(waited - patience) < 0.2, "after %s, with %s patience" % [waited, patience])
