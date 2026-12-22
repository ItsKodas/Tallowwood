extends "res://tests/helper.gd"

# Wal's Cabs, on the host: ringing for a cab to town, hopping in, Coming! and Let's go, the fare, the cabs home, the last
# cab at five, and the day's end.

const ALL := [SAM, JO, "Ali", "Bo", "Cy", "Di"]
# A tick's worth of game hours, for times that land between ticks.
const TICK := 0.1
const SLACK := 0.25 / 60.0
# Where anyone at the stop can hop in from, where the first of them rings from: the cab waits as near there as it can.
const BY_THE_CAB := Vector2(0.3, -0.45)


# names on their own land with $100, no traffic coming, at hour, the first of them by the road at the land's west end.
func on_land(names := [SAM, JO], hour := 9.0) -> void:
	start(names)
	land.traffic._until_next = [1e9, 1e9]
	land.state.hour = hour
	land.change({"do": "money", "money": 100})
	land.stand(names[0], BY_THE_CAB)
	land.take_changes()


func pass_time(seconds: float) -> void:
	for i in roundi(seconds / TICK):
		land.tick(TICK)


# Ticks until done says so, for at most seconds.
func pass_until(done: Callable, seconds: float) -> void:
	for i in roundi(seconds / TICK):
		if done.call():
			return
		land.tick(TICK)


func now() -> float:
	return Pages.now(land.state)


func out() -> Dictionary:
	return land.state.taxi.out


func news(what: String) -> Array:
	return land._changes.filter(func(change): return change.do == "taxi" and change.what == what)


# Rung by whoever's first, and waiting by the road.
func cab_waiting(names := [SAM, JO], hour := 9.0) -> void:
	on_land(names, hour)
	assert(land.request(names[0], "ring_taxi", {}) == "")
	pass_time(6.0)


func hop_in_at_the_stop(name: String) -> String:
	land.stand(name, BY_THE_CAB)
	return land.request(name, "taxi_hop_in", {})


func in_town(name: String, i: int) -> void:
	land.send_to(name, Town.IN_TOWN, Town.to_sim(Town.ARRIVES[i]))


func hop_in_at_the_rank(name: String) -> String:
	land.stand(name, Town.to_sim(Town.RANK + Vector2(0.0, -1.4)))
	return land.request(name, "taxi_hop_in", {})


func is_on_the_land(name: String) -> bool:
	return Homestead.where_of(land.state, name) == Town.STOP and Plot.is_land(Vector2i(land.spot_of(name).floor()))


func test_ring_and_ride_to_town(t):
	on_land([SAM])
	t.eq(land.request(SAM, "ring_taxi", {}), "")
	t.eq(news("coming").size(), 1, "everyone hears it's coming")
	pass_time(6.0)
	t.eq(land.state.taxi.out.doing, "waiting")
	t.eq(news("here").size(), 1, "")
	land.stand(SAM, Vector2(0.3, -0.45))
	t.eq(land.request(SAM, "taxi_hop_in", {}), "")
	t.eq(Homestead.where_of(land.state, SAM), Town.RIDING)
	t.eq(land.spot_of(SAM), Town.RIDING_SPOT, "")
	var money: int = land.state.money
	t.eq(land.request(SAM, "taxi_go", {}), "")  # alone, so it leaves now
	pass_time(1.0)
	t.eq(land.state.money, money - Taxi.FARE)
	t.eq(land.today.town, Taxi.FARE, "the fare's the town's, today")
	t.eq(land.today.spent, 0, "and not what was spent on orders")
	pass_time(11.0)
	t.eq(Homestead.where_of(land.state, SAM), Town.IN_TOWN)
	t.ok(Town.is_town_spot(land.spot_of(SAM)))
	t.eq(land.state.taxi.out, {}, "the out cab's gone")
	t.eq(land.state.town.trips, {SAM: {"carried": {}, "coming": {}}}, "Sam's been to town today")
	t.eq(news("in_town").size(), 1, "")
	t.eq(land.state.money, money - Taxi.FARE, "one fare")


func test_one_fare_for_a_full_cab(t):
	cab_waiting(ALL)
	for name in ALL:
		t.eq(hop_in_at_the_stop(name), "", name)
	t.eq(out().riders, ALL, "in the order they got in")
	var money: int = land.state.money
	t.eq(land.request(SAM, "taxi_go", {}), "", "everyone's in, so it leaves now")
	pass_time(12.0)
	t.eq(land.state.money, money - Taxi.FARE, "six in, one $10")
	var spots := {}
	for i in ALL.size():
		t.eq(Homestead.where_of(land.state, ALL[i]), Town.IN_TOWN, ALL[i])
		t.eq(land.spot_of(ALL[i]), Town.to_sim(Town.ARRIVES[i]), "")
		spots[land.spot_of(ALL[i])] = true
	t.eq(spots.size(), ALL.size(), "each on their own spot")


# The most friends there can be, all in one cab: each lands on their own spot beside the rank, none on top of another.
func test_ten_riders_land_on_ten_spots(t):
	var ten := ALL + ["Ed", "Fi", "Gus", "Hal"]
	t.eq(ten.size(), Session.MOST_PLAYERS, "")
	cab_waiting(ten)
	for name in ten:
		t.eq(hop_in_at_the_stop(name), "", name)
	t.eq(land.request(SAM, "taxi_go", {}), "")
	pass_time(12.0)
	var spots: Array = []
	for name in ten:
		t.eq(Homestead.where_of(land.state, name), Town.IN_TOWN, name)
		var spot := Town.to_local(land.spot_of(name))
		t.ok(spots.all(func(other: Vector2) -> bool: return other.distance_to(spot) >= Taxi.LANDS_APART), "%s on their own spot: %s" % [name, spot])
		spots.append(spot)
	t.eq(spots.size(), 10, "")


func test_ringing_takes_no_contact_or_call(t):
	on_land()
	land.phone.add_contact(SAM, 500, "ute", false)
	land.phone.says_yes = 1.0
	var contacts: Dictionary = land.state.contacts.duplicate(true)
	var calls: Dictionary = Phone.today(land.state).duplicate(true)
	t.eq(land.request(SAM, "ring_taxi", {}), "", "")
	t.eq(land.state.contacts, contacts, "Wal isn't a contact")
	t.eq(Phone.today(land.state), calls, "nor the day's call")
	t.eq(land.request(SAM, "ring", {"id": 500}), "", "Sam can still ring someone")


func test_taxis_only_run_in_the_day(t):
	on_land()
	land.state.hour = 8.4
	t.eq(land.request(SAM, "ring_taxi", {}), Taxi.NOT_RUNNING)
	land.state.hour = 16.0
	t.eq(land.request(SAM, "ring_taxi", {}), Taxi.NOT_RUNNING)
	land.state.hour = 8.5
	t.eq(land.request(SAM, "ring_taxi", {}), "", "from half past eight")


func test_ringing_is_refused_while_one_is_about(t):
	on_land()
	t.eq(land.request(SAM, "ring_taxi", {}), "", "")
	t.eq(land.request(JO, "ring_taxi", {}), Taxi.ON_ITS_WAY, "")
	pass_time(6.0)
	t.eq(land.request(JO, "ring_taxi", {}), Taxi.WAITING, "")
	t.eq(hop_in_at_the_stop(SAM), "", "")
	t.eq(land.request(SAM, "taxi_go", {}), "", "")
	pass_time(11.0)
	t.eq(out().doing, "going", "")
	t.eq(land.request(JO, "ring_taxi", {}), Taxi.JUST_BEEN, "it's only just left with Sam")
	pass_time(11.0)
	t.eq(land.request(JO, "ring_taxi", {}), "", "and is free again once Sam's in town")


func test_ringing_needs_the_fare_and_the_stop(t):
	on_land()
	land.change({"do": "money", "money": Taxi.FARE - 1})
	t.eq(land.request(SAM, "ring_taxi", {}), Orders.TOO_DEAR, "")
	land.change({"do": "money", "money": 100})
	in_town(JO, 0)
	t.eq(land.request(JO, "ring_taxi", {}), Homestead.AWAY, "Wal's rung from the stop")
	land.send_to(JO, Town.RIDING, Town.RIDING_SPOT)
	t.eq(land.request(JO, "ring_taxi", {}), Homestead.IN_THE_CAB, "")
	land.state.awaits_start = true
	t.eq(land.request(SAM, "ring_taxi", {}), Homestead.NOT_STARTED, "")


func test_times_hold_on_any_day(t):
	cab_waiting([SAM, JO], 10.0)
	land.state.day = 5
	land.state.hour = 10.0
	# The cab as it'd be had it pulled up just now, on day 5.
	land.change({"do": "taxi_cab", "cab": "out", "taxi": out().merged({"at": now(), "until": now() + Taxi.WAITS}, true)})
	t.eq(land.request(JO, "taxi_coming", {}), "", "")
	t.near(out().holds[JO], now() + Taxi.HOLDS, "")
	pass_time(1.0)
	t.eq(out().doing, "waiting", "doesn't leave at once")
	t.ok(out().until >= out().holds[JO], "held for Jo")
	t.eq(hop_in_at_the_stop(SAM), "", "")
	t.eq(land.request(SAM, "taxi_go", {}), "", "")
	pass_time(1.0)
	t.eq(out().doing, "waiting", "Let's go waits for Jo's hold")


func test_coming_holds_it_but_not_forever(t):
	for hour in [10.0, 15.95]:
		on_land([SAM, JO], hour)
		t.eq(land.request(SAM, "ring_taxi", {}), "", "")
		pass_time(6.0)
		var pulled_up: float = out().at
		t.eq(hop_in_at_the_stop(SAM), "", "")
		var left_at := -1.0
		for i in 1200:
			if i % 100 == 0:
				t.eq(land.request(JO, "taxi_coming", {}), "", "Coming! every ten seconds")
			land.tick(TICK)
			if out().doing != "waiting":
				left_at = now()
				break
		t.ok(left_at > 0.0, "it left")
		var cap := Taxi.today_at(land.state, Taxi.LEAVES_BY)
		t.ok(left_at <= minf(pulled_up + Taxi.HOLDS_AT_MOST, cap) + SLACK, "by %.3f, %.3f after pulling up" % [left_at, left_at - pulled_up])
		t.ok(left_at <= cap + SLACK, "never after LEAVES_BY")
		if hour == 10.0:
			t.ok(left_at >= pulled_up + Taxi.HOLDS_AT_MOST - 10.0 / 60.0 - SLACK, "but held well past WAITS")


func test_lets_go_never_cuts_a_hold_short(t):
	cab_waiting()
	t.eq(hop_in_at_the_stop(SAM), "", "")
	t.eq(land.request(JO, "taxi_coming", {}), "", "")
	var held: float = out().holds[JO]
	pass_time(2.0)
	t.eq(land.request(SAM, "taxi_go", {}), "", "")
	t.ok(out().warned, "")
	t.eq(news("leaving").size(), 1, "everyone's told it's leaving")
	t.near(out().until, held, "it waits for Jo's hold")
	pass_time(15.0)
	t.eq(out().doing, "waiting", "past the warning, Jo's still coming")
	t.eq(hop_in_at_the_stop(JO), "", "")
	pass_time(1.0)
	t.eq([out().doing, out().riders], ["going", [SAM, JO]], "and off with Jo in it")


func test_lets_go_warns_when_someone_could_still_come(t):
	cab_waiting()
	t.eq(hop_in_at_the_stop(SAM), "", "")
	t.eq(land.request(SAM, "taxi_go", {}), "", "")
	t.near(out().until, now() + Taxi.WARNS, "Jo's at the stop, so a warning")
	pass_time(9.0)
	t.eq(out().doing, "waiting", "")
	pass_time(2.0)
	t.eq([out().doing, out().riders], ["going", [SAM]], "gone ten seconds later")
	cab_waiting()
	t.eq(hop_in_at_the_stop(SAM), "", "")
	t.eq(land.request(SAM, "taxi_go", {}), "", "")
	pass_time(5.0)
	t.eq(hop_in_at_the_stop(JO), "", "Jo hops in during the warning")
	pass_time(1.0)
	t.eq([out().doing, out().riders], ["going", [SAM, JO]], "and rides too")
	pass_time(11.0)
	t.eq([Homestead.where_of(land.state, SAM), Homestead.where_of(land.state, JO)], [Town.IN_TOWN, Town.IN_TOWN], "")


func test_empty_cab_costs_nothing_and_rests(t):
	cab_waiting()
	var money: int = land.state.money
	var until: float = out().until
	pass_until(func(): return out().is_empty(), 40.0)
	t.ok(now() >= until, "it waited its 30 seconds")
	t.eq(out(), {}, "and left with nobody")
	t.eq(land.state.money, money, "no fare")
	t.near(land.state.taxi.empty_until, now() + Taxi.AFTER_EMPTY, "resting")
	t.eq(land.request(SAM, "ring_taxi", {}), Taxi.JUST_BEEN, "")
	pass_time(14.0)
	t.eq(land.request(SAM, "ring_taxi", {}), Taxi.JUST_BEEN, "still")
	pass_time(1.5)
	t.eq(land.request(SAM, "ring_taxi", {}), "", "a quarter of an hour later")


func test_whoever_is_in_the_cab_says_go(t):
	cab_waiting()
	t.eq(out().by, SAM, "Sam rang")
	t.eq(hop_in_at_the_stop(JO), "", "")
	t.eq(out().by, JO, "Jo's in first")
	t.eq(land.request(SAM, "taxi_go", {}), Taxi.NOT_YOURS, "")
	t.eq(land.request(JO, "taxi_go", {}), "", "")
	t.eq(hop_in_at_the_stop(SAM), "", "")
	t.eq(out().by, JO, "Jo's still the one in first")


func test_hopping_out_again(t):
	cab_waiting()
	t.eq(hop_in_at_the_stop(JO), "", "")
	t.eq(hop_in_at_the_stop(SAM), "", "")
	t.eq(land.request(JO, "taxi_hop_out", {}), "", "")
	t.eq([out().riders, out().by], [[SAM], SAM], "Sam says go now")
	t.ok(is_on_the_land(JO), "Jo's back on the land by the stand: %s" % land.spot_of(JO))
	t.ok(land.spot_of(JO).x < 12.0, "near the cab")
	t.eq(land.request(JO, "taxi_hop_out", {}), Taxi.NO_CAB, "Jo's not in a cab")


func test_no_hopping_in_with_plates(t):
	cab_waiting()
	land.set_person(JO, {"plates": ["garden_salad"]})
	t.eq(hop_in_at_the_stop(JO), Taxi.HANDS_HAVE_PLATES, "")
	land.stand(SAM, Vector2(10.5, 3.5))
	t.eq(land.request(SAM, "taxi_hop_in", {}), Homestead.TOO_FAR, "the cab's at the west end")


func test_dropping_out_in_the_cab(t):
	cab_waiting()
	t.eq(hop_in_at_the_stop(JO), "", "")
	t.eq(hop_in_at_the_stop(SAM), "", "")
	t.eq(out().by, JO, "")
	land.go_away(JO)
	t.eq(out().riders, [SAM], "Jo isn't in it")
	t.eq(out().by, SAM, "Sam's the one in first now")
	t.eq(land.request(SAM, "taxi_go", {}), "", "everyone who's here is in")
	pass_time(12.0)
	t.eq(Homestead.where_of(land.state, SAM), Town.IN_TOWN, "")
	t.eq([land.state.people[JO].here, Homestead.where_of(land.state, JO)], [false, Town.STOP], "Jo's away, and at the stop next time")
	t.eq(land.state.town.trips.keys(), [SAM], "only Sam went")


func test_cab_home_from_the_rank(t):
	on_land([SAM, JO], 12.0)
	in_town(SAM, 0)
	in_town(JO, 1)
	var money: int = land.state.money
	t.eq(hop_in_at_the_rank(JO), "", "")
	t.eq([land.state.taxi.home.doing, land.state.taxi.home.by, land.state.taxi.home.riders], ["waiting", JO, [JO]], "")
	t.eq(land.request(SAM, "taxi_coming", {}), "", "")
	t.eq(land.request(JO, "taxi_go", {}), "", "")
	t.ok(land.state.taxi.home.until >= land.state.taxi.home.holds[SAM] - 0.0001, "Sam's hold stands")
	pass_time(5.0)
	t.eq(hop_in_at_the_rank(SAM), "", "")
	pass_time(1.0)
	t.eq(land.state.taxi.home.doing, "going", "")
	pass_time(11.0)
	t.ok(is_on_the_land(SAM) and is_on_the_land(JO), "both at the stop, on the land")
	t.ok(land.spot_of(SAM).distance_to(land.spot_of(JO)) >= 1.0, "not on top of each other")
	t.eq(land.state.money, money - Taxi.FARE, "one fare")
	t.eq(news("home").size(), 1, "")
	pass_time(4.0)
	t.eq(land.state.taxi.home, {}, "")


func test_hopping_out_in_town_lands_clear_of_friends(t):
	on_land([SAM, JO], 12.0)
	in_town(SAM, 0)
	in_town(JO, 1)
	# Between the two nearest spots, so neither is clear.
	land.stand(SAM, Town.to_sim(Town.ARRIVES[0].lerp(Town.ARRIVES[1], 0.5)))
	t.eq(hop_in_at_the_rank(JO), "", "")
	t.eq(land.request(JO, "taxi_hop_out", {}), "", "")
	t.eq(Homestead.where_of(land.state, JO), Town.IN_TOWN, "")
	t.ok(land.spot_of(JO).distance_to(land.spot_of(SAM)) >= 1.0, "not on Sam: %s" % Town.to_local(land.spot_of(JO)))
	t.eq(land.spot_of(JO), Town.to_sim(Town.ARRIVES[2]), "the first spot by the rank that's clear")


# Sam and Jo went first and stand where they landed, by the rank. Ali and Bo come in the next cab: each lands on a spot of
# their own, never on Sam or Jo.
func test_a_second_cab_lands_clear_of_the_first(t):
	var four := [SAM, JO, "Ali", "Bo"]
	cab_waiting(four)
	for name in [SAM, JO]:
		t.eq(hop_in_at_the_stop(name), "", name)
	land.stand("Ali", Plot.START_SPOTS[2] + PLAYS_AT)
	land.stand("Bo", Plot.START_SPOTS[3] + PLAYS_AT)
	t.eq(land.request(SAM, "taxi_go", {}), "", "")
	pass_until(func(): return Homestead.where_of(land.state, SAM) == Town.IN_TOWN, 30.0)
	t.eq([land.spot_of(SAM), land.spot_of(JO)], [Town.to_sim(Town.ARRIVES[0]), Town.to_sim(Town.ARRIVES[1])], "")
	pass_time(Taxi.AFTER_EMPTY * 60.0 + 1.0)
	land.stand("Ali", BY_THE_CAB)
	t.eq(land.request("Ali", "ring_taxi", {}), "", "")
	pass_time(6.0)
	for name in ["Ali", "Bo"]:
		t.eq(hop_in_at_the_stop(name), "", name)
	t.eq(land.request("Ali", "taxi_go", {}), "", "")
	pass_until(func(): return Homestead.where_of(land.state, "Ali") == Town.IN_TOWN, 30.0)
	var spots: Array = []
	for name in four:
		t.eq(Homestead.where_of(land.state, name), Town.IN_TOWN, name)
		var spot := land.spot_of(name)
		t.ok(spots.all(func(other: Vector2) -> bool: return other.distance_to(spot) >= Taxi.LANDS_APART), "%s on their own spot: %s" % [name, Town.to_local(spot)])
		spots.append(spot)
	t.eq([land.spot_of("Ali"), land.spot_of("Bo")], [Town.to_sim(Town.ARRIVES[2]), Town.to_sim(Town.ARRIVES[3])], "the next clear spots")


func test_a_second_trip_keeps_the_first(t):
	on_land([SAM])
	for trip in 2:
		t.eq(land.request(SAM, "ring_taxi", {}), "", "")
		pass_time(6.0)
		t.eq(hop_in_at_the_stop(SAM), "", "")
		t.eq(land.request(SAM, "taxi_go", {}), "", "")
		pass_time(12.0)
		t.eq(Homestead.where_of(land.state, SAM), Town.IN_TOWN, "trip %d" % trip)
		if trip == 1:
			break
		var town: Dictionary = land.state.town.duplicate(true)
		town.trips[SAM].coming["neon_star"] = 1
		land.change({"do": "town", "town": town})
		t.eq(hop_in_at_the_rank(SAM), "", "")
		t.eq(land.request(SAM, "taxi_go", {}), "", "")
		pass_time(16.0)
		t.ok(is_on_the_land(SAM), "")
	t.eq(land.state.town.trips, {SAM: {"carried": {}, "coming": {"neon_star": 1}}}, "the first trip's still there")


# Late holds and Let's go: a Coming! never makes the cab leave sooner than everyone was told.
func test_coming_never_shortens_a_warning(t):
	for go_at in [72.0, 85.0]:
		cab_waiting()
		var pulled_up: float = out().at
		t.eq(hop_in_at_the_stop(SAM), "", "")
		var ticks := 0
		while now() < pulled_up + 70.0 / 60.0:
			if ticks % 200 == 0:
				t.eq(land.request(JO, "taxi_coming", {}), "", "held")
			land.tick(TICK)
			ticks += 1
		t.eq(land.request(JO, "taxi_coming", {}), "", "Coming! at 70 s")
		t.ok(out().holds[JO] <= pulled_up + Taxi.HOLDS_AT_MOST + 0.0001, "the hold stops where the cab would")
		pass_until(func(): return now() >= pulled_up + go_at / 60.0, 20.0)
		t.eq(land.request(SAM, "taxi_go", {}), "", "Let's go at %d s" % go_at)
		var told: float = out().until
		t.ok(told >= now() + Taxi.WARNS - 0.0001, "a full warning")
		pass_time(1.0)
		t.eq(land.request(JO, "taxi_coming", {}), "", "Coming! after the warning")
		t.ok(out().until >= told - 0.0001, "until never drops: %.4f, told %.4f" % [out().until, told])
		pass_until(func(): return out().doing != "waiting", 30.0)
		t.ok(now() >= told - 0.0001, "it left when everyone was told")


func test_hopping_in_at_the_rank_needs_to_be_near_it(t):
	on_land([SAM, JO], 12.0)
	in_town(JO, 0)
	land.stand(JO, Town.to_sim(Vector2(40.5, 20.5)))
	t.eq(land.request(JO, "taxi_hop_in", {}), Homestead.TOO_FAR, "")
	t.eq(land.request(JO, "taxi_coming", {}), Taxi.NO_CAB, "no cab waiting at the rank")
	t.eq(hop_in_at_the_rank(JO), "", "")


func test_cab_home_runs_after_quarter_past_four(t):
	on_land([SAM, JO], 16.5)
	in_town(SAM, 0)
	in_town(JO, 1)
	t.eq(hop_in_at_the_rank(SAM), "", "")
	t.eq(land.request(JO, "taxi_coming", {}), "", "")
	pass_time(1.0)
	t.eq(land.state.taxi.home.doing, "waiting", "doesn't leave at once")
	t.ok(land.state.taxi.home.until > now() + Taxi.HOLDS / 2.0, "held for Jo")


# Jo's cab home is already on the road at five, with Sam left in town: Sam goes in the last cab.
func test_last_cab_home_takes_everyone(t):
	on_land([SAM, JO], 16.0 + 48.0 / 60.0)
	in_town(SAM, 0)
	in_town(JO, 1)
	var money: int = land.state.money
	t.eq(hop_in_at_the_rank(JO), "", "")
	t.eq(land.request(JO, "taxi_go", {}), "", "")
	pass_time(11.0)
	t.eq(land.state.taxi.home.doing, "going", "Jo's cab home left at 4:58")
	t.ok(land.state.hour < Taxi.LAST_HOME, "")
	pass_time(2.0)
	t.eq(Homestead.where_of(land.state, SAM), Town.RIDING, "Sam goes in the last cab")
	t.eq([land.state.taxi.last.doing, land.state.taxi.last.riders], ["going", [SAM]], "")
	t.eq(news("last").size(), 1, "")
	pass_time(15.0)
	t.ok(is_on_the_land(SAM) and is_on_the_land(JO), "both home by a quarter past")
	t.ok(land.spot_of(SAM).distance_to(land.spot_of(JO)) >= 1.0, "")
	t.eq(land.state.money, money - 2 * Taxi.FARE, "two cabs")
	t.eq([land.state.taxi.home, land.state.taxi.last], [{}, {}], "")


# 4:59, Jo waiting in the cab home and Sam still in town: at five Sam's put in with Jo, and it goes, for one fare.
func test_last_cab_home_is_the_waiting_one(t):
	on_land([SAM, JO], 16.0 + 59.0 / 60.0)
	in_town(SAM, 0)
	in_town(JO, 1)
	var money: int = land.state.money
	t.eq(hop_in_at_the_rank(JO), "", "")
	pass_time(2.0)
	t.eq([land.state.taxi.home.doing, land.state.taxi.home.riders], ["going", [JO, SAM]], "Sam's in Jo's cab")
	t.eq(land.state.taxi.last, {}, "no last cab")
	t.eq(news("last").map(func(change): return change.riders), [[SAM]], "Sam, swept in, hears why")
	t.eq(TownWords.taxi(news("last")[0], SAM, Town.RIDING), TownWords.LAST, "")
	pass_time(15.0)
	t.ok(is_on_the_land(SAM) and is_on_the_land(JO), "both home by a quarter past")
	t.eq(land.state.money, money - Taxi.FARE, "one fare")
	t.eq([land.state.taxi.home, land.state.taxi.last], [{}, {}], "")


func test_last_warning_is_for_town(t):
	on_land([SAM, JO], 16.74)
	in_town(JO, 0)
	pass_time(2.0)
	t.eq(news("last_warning").size(), 1, "")
	t.eq(news("last_warning")[0].riders, [JO], "to whoever's in town")
	pass_time(2.0)
	t.eq(news("last_warning").size(), 1, "once")


func test_fares_never_go_below_zero(t):
	on_land([SAM])
	land.change({"do": "money", "money": 25})
	t.eq(land.request(SAM, "ring_taxi", {}), "", "")
	pass_time(6.0)
	# $23 of orders before it leaves.
	land.change({"do": "money", "money": 2})
	t.eq(hop_in_at_the_stop(SAM), "", "")
	t.eq(land.request(SAM, "taxi_go", {}), "", "")
	pass_time(12.0)
	t.eq([land.state.money, land.today.town], [0, 2], "the out fare takes $2")
	t.eq(Homestead.where_of(land.state, SAM), Town.IN_TOWN, "and still goes")
	land.change({"do": "money", "money": 4})
	t.eq(hop_in_at_the_rank(SAM), "", "")
	t.eq(land.request(SAM, "taxi_go", {}), "", "")
	pass_time(12.0)
	t.eq([land.state.money, land.today.town], [0, 6], "home takes $4, never below")
	t.ok(is_on_the_land(SAM), "")


func test_fares_come_off_the_days_profit(t):
	on_land([SAM])
	land.pay_town(Taxi.FARE)
	land.end_day()
	t.eq(land.state.report.town, Taxi.FARE, "")
	t.eq(land.state.report.profit, -Taxi.FARE, "")
	t.eq(land.today.town, 0, "a new day")


func test_end_of_day_brings_everyone_home(t):
	cab_waiting()
	in_town(JO, 0)
	t.eq(hop_in_at_the_stop(SAM), "", "")
	var money: int = land.state.money
	land.end_day()
	t.ok(is_on_the_land(SAM) and is_on_the_land(JO), "both at the stop")
	t.ok(land.spot_of(SAM).distance_to(land.spot_of(JO)) >= 1.0, "")
	t.eq([land.state.taxi.out, land.state.taxi.home, land.state.taxi.last], [{}, {}, {}], "no cabs")
	t.eq(land.state.money, money, "no fare")


func test_a_new_land_and_an_opened_save_have_no_cabs(t):
	on_land()
	t.eq(land.state.taxi, Taxi.none(), "")
	land.state.taxi.out = {"by": SAM, "doing": "waiting", "at": 0.0, "until": 0.0, "warned": false, "riders": [SAM], "holds": {}}
	var opened := Homestead.new(land.state, Homestead._blank_day())
	t.eq(opened.state.taxi, Taxi.none(), "")


func test_cab_changes_reach_everyone(t):
	var state := {"taxi": Taxi.none()}
	var cab := {"by": SAM, "doing": "coming", "at": 1.0, "until": 1.0, "warned": false, "riders": [], "holds": {}}
	Homestead.apply(state, {"do": "taxi_cab", "cab": "out", "taxi": cab})
	t.eq(state.taxi.out, cab, "")
	Homestead.apply(state, {"do": "taxi", "what": "coming", "cab": "out", "by": SAM, "riders": []})
	t.eq(state.taxi.out, cab, "news changes nothing")


func test_the_stand_is_clear_of_traffic(t):
	var cab := Box.of(Taxi.STAND, Taxi.SIZE + Vector2.ONE * 0.6)
	for kind in Traffic.LENGTHS:
		for spot in [4.0, 5.0, 6.0, 7.0]:
			var back: Variant = null
			var tail: Variant = null
			var x: float = spot
			while x > Taxi.BOX.position.x - 12.0:
				var wheels: float = VehicleLook.FRONT_WHEELS[kind] * Highway.SCALE
				var ahead := Vector2(-1.0, 0.0)
				var front := Vector2(x, Traffic.across(kind, -1.0, Traffic.LEAVING, spot, x)) + ahead * wheels
				back = Highway._pulled(back, front, ahead, wheels - VehicleLook.BACK_WHEELS[kind] * Highway.SCALE)
				var along: Vector2 = (front - back).normalized()
				var middle: Vector2 = front - along * wheels
				var long: float = VehicleLook.LONG[kind] * Highway.SCALE
				var bodies: Array[Box] = []
				if VehicleLook.HITCH.has(kind):
					# The front half, then the trailer swinging behind its hitch.
					var front_end := middle + along * long / 2.0
					var back_end: Vector2 = middle + along * VehicleLook.TOWS_FROM[kind] * Highway.SCALE
					bodies.append(Box.of((front_end + back_end) / 2.0, Vector2(front_end.distance_to(back_end), 2.0 * Traffic.HALF_WIDE), along.angle()))
					var hitch: Vector2 = middle + along * VehicleLook.HITCH[kind] * Highway.SCALE
					tail = Highway._pulled(tail, hitch, ahead, (VehicleLook.HITCH[kind] - VehicleLook.TRAILER_WHEELS[kind]) * Highway.SCALE)
					var behind: Vector2 = (hitch - tail).normalized()
					var trailer_end: Vector2 = hitch + behind * VehicleLook.TRAILER_BACK[kind] * Highway.SCALE
					bodies.append(Box.of((hitch + trailer_end) / 2.0, Vector2(hitch.distance_to(trailer_end), 2.0 * Traffic.HALF_WIDE), behind.angle()))
				else:
					bodies.append(Box.of(middle, Vector2(long, 2.0 * Traffic.HALF_WIDE), along.angle()))
				for body in bodies:
					t.ok(not body.overlaps(cab), "%s leaving %d at x %.2f comes within 0.3 of the cab" % [kind, int(spot), x])
				x -= 0.05


func test_the_cab_can_be_reached_on_foot(t):
	cab_waiting()
	clear_land()
	var walker := Vector2(8.5, -0.45)
	var blocked := land.in_the_way()
	for i in 400:
		var next := Walking.step(walker, Vector2.LEFT, 0.05, blocked)
		if next == walker:
			break
		walker = next
	t.ok(walker.x < 1.0, "walked all the way west: %s" % walker)
	t.ok(Taxi.at_the_stand(land.state, walker), "")
	land.stand(SAM, walker)
	t.eq(land.request(SAM, "taxi_hop_in", {}), "", "")


func test_nothing_grows_under_the_cab(t):
	var under := []
	for cell in Plot.cells(Rect2i(Vector2i(Taxi.BOX.position.floor()), Vector2i(Taxi.BOX.size.ceil()) + Vector2i.ONE * 2)):
		if Taxi.BOX.intersects(Rect2(Vector2(cell), Vector2.ONE)):
			under.append(cell)
	t.ok(Vector2i(-7, 0) in under and Vector2i(-8, -2) in under, "the cab covers %s" % [under])
	t.ok(under.all(func(cell): return not WildLand.grows_at(cell)), "")
	var grew := 0
	for number in 40:
		var around := WildLand.around(number)
		for cell in under:
			t.ok(not around.has(cell), "%d grows %s at %s" % [number, around.get(cell), cell])
		grew += 1 if around.has(Vector2i(-11, 0)) else 0
	t.ok(grew > 0, "the verge beside it still grows things")
	t.ok(WildLand.grows_at(Vector2i(-2, 0)) and WildLand.grows_at(Vector2i(-9, 0)), "either side of it")


func test_gate_lets_town_and_riders_use_the_cab(t):
	on_land([SAM, JO], 12.0)
	in_town(JO, 0)
	land.stand(JO, Town.to_sim(Vector2(40.5, 20.5)))
	t.eq(land.request(JO, "taxi_hop_in", {}), Homestead.TOO_FAR, "")
	t.eq(land.request(JO, "taxi_coming", {}), Taxi.NO_CAB, "")
	t.eq(land.request(JO, "taxi_go", {}), Taxi.NOT_YOURS, "")
	t.eq(land.request(JO, "taxi_hop_out", {}), Homestead.AWAY, "")
	land.send_to(JO, Town.RIDING, Town.RIDING_SPOT)
	t.eq(land.request(JO, "taxi_go", {}), Taxi.NOT_YOURS, "")
	t.eq(land.request(JO, "taxi_hop_out", {}), Taxi.NO_CAB, "")
	t.eq(land.request(JO, "taxi_coming", {}), Homestead.IN_THE_CAB, "")
	t.eq(land.request(JO, "ring_taxi", {}), Homestead.IN_THE_CAB, "")


func test_the_cab_waits_by_whoever_rang(t):
	on_land([SAM, JO])
	land.stand(SAM, Vector2(60.3, 6.5))
	t.eq(land.request(SAM, "ring_taxi", {}), "")
	t.eq(Taxi.stand_of(land.state), Vector2(60.0, Taxi.STAND.y), "by Sam, at the land's front")
	pass_time(6.0)
	t.eq(out().doing, "waiting")
	land.stand(JO, Vector2(40.5, 0.5))
	t.eq(land.request(JO, "taxi_hop_in", {}), Homestead.TOO_FAR, "too far along to get in")
	land.stand(JO, Vector2(61.5, 0.5))
	t.ok(Taxi.at_the_stand(land.state, Vector2(61.5, 0.5)), "")
	t.eq(land.request(JO, "taxi_hop_in", {}), "", "beside it")


func test_the_cab_waits_on_the_land_s_front_whatever_the_end(t):
	on_land([SAM])
	land.stand(SAM, Vector2(87.5, 30.5))
	t.eq(land.request(SAM, "ring_taxi", {}), "")
	t.eq(Taxi.stand_of(land.state).x, Plot.SIZE.x - Taxi.STANDS_IN, "no further than the land's end")


func test_the_cab_keeps_off_a_way_in(t):
	on_land([SAM])
	clear_land()
	land.stand(SAM, Vector2(62.5, 1.5))
	for y in 3:
		t.ok(build(SAM, "gravel_path", Vector2i(60, y)) != 0, "path %d" % y)
	land.stand(SAM, Vector2(60.5, 6.5))
	t.eq(land.request(SAM, "ring_taxi", {}), "")
	var x := Taxi.stand_of(land.state).x
	t.ok(absf(x - 60.5) >= Taxi.CLEAR_OF + 0.5, "not across the path to the road: %s" % x)
	t.ok(absf(x - 60.5) <= Taxi.CLEAR_OF + 2.5, "but as near as it can be: %s" % x)


func test_the_cab_waits_clear_of_cars_stopped_by_the_road(t):
	on_land([SAM])
	land.traffic.vehicles.append({"id": 900, "kind": "car", "doing": Traffic.PARKED, "x": 60.0, "spot": 60.0, "y": Plot.LAYBY})
	land.stand(SAM, Vector2(60.5, 6.5))
	var x := land.taxi.stand_for(SAM)
	land.traffic.vehicles.clear()
	t.ok(x >= 60.0 + Taxi.KEEPS_BEHIND + Traffic.LENGTHS.semi / 2.0 or x <= 60.0 - Taxi.KEEPS_AHEAD - Traffic.LENGTHS.semi / 2.0, "clear of the car: %s" % x)


func test_cars_keep_clear_of_the_cab_while_it_s_about(t):
	on_land([SAM])
	land.stand(SAM, Vector2(60.5, 6.5))
	t.eq(Parking.kept_clear(land.state), {}, "nothing before it's rung")
	t.eq(land.request(SAM, "ring_taxi", {}), "")
	var clear := Parking.kept_clear(land.state)
	t.ok(clear.has(52) and clear.has(60) and clear.has(71) and not clear.has(51) and not clear.has(72), "%s" % [clear.keys()])
	var car := {"id": 901, "kind": "car", "doing": Traffic.DRIVING, "x": 200.0, "y": Plot.NEAR_LANE, "way": -1}
	t.ok(land.traffic.spots_for(car, 60.0).all(func(spot): return spot < 52.0 - 1.5 or spot > 72.0 + 1.5), "no car stops there")
	land.stand(SAM, BY_THE_CAB)
	pass_time(6.0)
	t.eq(land.request(SAM, "taxi_hop_in", {}), Homestead.TOO_FAR, "it's away along the road")
	land.stand(SAM, Vector2(60.5, 0.5))
	t.eq(land.request(SAM, "taxi_hop_in", {}), "")
	t.eq(land.request(SAM, "taxi_go", {}), "")
	pass_time(12.0)
	t.eq(Parking.kept_clear(land.state), {}, "clear again once it's gone")


func test_riders_home_land_by_the_cab(t):
	on_land([SAM])
	land.stand(SAM, Vector2(60.3, 6.5))
	t.eq(land.request(SAM, "ring_taxi", {}), "")
	pass_time(6.0)
	land.stand(SAM, Vector2(60.5, 0.5))
	t.eq(land.request(SAM, "taxi_hop_in", {}), "")
	t.eq(land.request(SAM, "taxi_hop_out", {}), "")
	t.ok(land.spot_of(SAM).distance_to(Vector2(60.5, 0.5)) < 2.0, "out beside it: %s" % land.spot_of(SAM))


func test_an_opened_save_s_cab_waits_at_the_west_end(t):
	t.eq(Taxi.stand_of({"taxi": Taxi.none()}), Taxi.STAND, "")
	t.eq(Taxi.stand_of({}), Taxi.STAND, "")
	t.eq(Taxi.keeps_clear({"taxi": Taxi.none()}), {}, "")


# A cab home picks its stand as it sets off from town: away from a car that's stopped where the last cab waited, and
# where Sam lands, by it.
func test_a_cab_home_finds_a_clear_stand(t):
	on_land([SAM], 12.0)
	land.change({"do": "taxi_cab", "cab": "stand", "taxi": 60.0})
	land.traffic.vehicles.append({"id": 900, "kind": "car", "doing": Traffic.PARKED, "x": 60.0, "spot": 60.0, "y": Plot.LAYBY})
	in_town(SAM, 0)
	t.eq(hop_in_at_the_rank(SAM), "", "")
	t.eq(land.request(SAM, "taxi_go", {}), "", "")
	var x := Taxi.stand_of(land.state).x
	land.traffic.vehicles.clear()
	t.ok(absf(x - 60.0) >= Taxi.KEEPS_BEHIND + Traffic.LENGTHS.semi / 2.0, "clear of the car: %s" % x)
	t.ok(absf(x - 60.0) <= Taxi.KEEPS_AHEAD + Traffic.LENGTHS.semi / 2.0 + 1.0, "but as near as it can be: %s" % x)
	pass_time(11.0)
	t.ok(absf(land.spot_of(SAM).x - x) < 2.0, "landed by it: %s" % land.spot_of(SAM))


# While a cab's about, or just driving on, the stand stays where it is, whoever rings. Once it's out of sight, it moves.
func test_the_stand_stays_while_a_cab_is_about(t):
	on_land([SAM, JO], 12.0)
	land.change({"do": "taxi_cab", "cab": "stand", "taxi": 60.0})
	in_town(SAM, 0)
	t.eq(hop_in_at_the_rank(SAM), "", "")
	t.eq(land.request(SAM, "taxi_go", {}), "", "")
	land.stand(JO, Vector2(20.5, 6.5))
	t.eq(land.taxi.stand_for(JO), Taxi.stand_of(land.state).x, "the cab home's coming")
	pass_until(func(): return land.state.taxi.home.is_empty(), 30.0)
	t.eq(land.taxi.stand_for(JO), Taxi.stand_of(land.state).x, "it's only just driven on")
	pass_time(Taxi.LINGERS * 60.0 + 1.0)
	t.eq(land.taxi.stand_for(JO), 20.0, "out of sight, so by Jo")


# A cab at STAND, as an opened save's, is got into from the land's west corner, facing west.
func test_a_cab_at_the_west_end_is_got_into_from_the_corner(t):
	var state := {"taxi": Taxi.none()}
	t.ok(Taxi.at_the_stand(state, Vector2(0.3, -0.45)) and Taxi.at_the_stand(state, Vector2(-0.5, 1.0)), "")
	t.ok(not Taxi.at_the_stand(state, Vector2(3.0, -0.45)), "too far along")

