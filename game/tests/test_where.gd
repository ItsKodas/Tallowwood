extends "res://tests/playing_together.gd"

# Where everyone is: at the stop, in the cab, or in town. Only the stop's people count at the stop, the clock and the night go
# by everyone connected, and the host drops any place that comes from somewhere someone's already left.

const HELPER := preload("res://tests/helper.gd")
const SAM := "Sam"
const JO := "Jo"

var land: Homestead
var _helper: RefCounted
var crate := 0


# Sam and Jo on their own land, as the land tests have it, with a crate by Sam.
func _on_land() -> void:
	_helper = HELPER.new()
	_helper.start([SAM, JO])
	land = _helper.land
	crate = _helper.build(SAM, "crate", Vector2i(24, 6))


func test_where_of_reads_nothing_as_the_stop(t):
	var state := {"people": {SAM: {"here": true}, JO: {"here": true, "where": Town.IN_TOWN}}}
	t.eq(Homestead.where_of(state, SAM), Town.STOP, "no where is the stop")
	t.eq(Homestead.where_of(state, JO), Town.IN_TOWN, "")
	t.eq(Homestead.where_of(state, "Nobody"), Town.STOP, "nor for someone who isn't there")


func test_friends_in_town_dont_make_the_stop_busier(t):
	_on_land()
	# A counter beside Jo, with Sam well away from it: only Jo could serve there.
	var counter: int = _helper.till_selling(["wood"], Vector2i(21, 6), "counter")
	land.stand(SAM, Vector2(60.5, 10.5))
	t.ok(land.traffic.could_serve(counter), "Jo could serve at the stop")
	land.send_to(JO, Town.IN_TOWN, Town.to_sim(Town.ARRIVES[1]))
	t.near(land.more_hands(), 1.0, "only Sam's hands at the stop")
	t.eq(land.people_here(), [SAM], "")
	t.eq(land.connected().size(), 2, "both still here")
	t.eq(Taxi.who_is_at(land.state, Town.IN_TOWN), [JO], "")
	t.eq(land.spots_here(), [Vector2(60.5, 10.5)], "only Sam's spot is at the stop")
	t.ok(not land.traffic.could_serve(counter), "Jo can't serve from town")
	t.eq([Homestead.where_of(land.state, JO), land.state.people[JO].landed, land.state.people[JO].moves], [Town.IN_TOWN, Town.to_sim(Town.ARRIVES[1]), 1], "")
	t.eq(land.spot_of(JO), Town.to_sim(Town.ARRIVES[1]), "the host keeps Jo far off")
	land.send_to(SAM, Town.RIDING, Town.RIDING_SPOT)
	t.eq(land.people_here(), [], "nobody's at the stop")
	t.eq(Taxi.who_is_at(land.state, Town.IN_TOWN), [SAM, JO], "riding counts as away too")


func test_the_clock_runs_with_everyone_in_town(t):
	_on_land()
	for name in [SAM, JO]:
		land.send_to(name, Town.IN_TOWN, Town.to_sim(Town.ARRIVES[0]))
	var hour: float = land.state.hour
	land.tick(60.0)
	t.near(land.state.hour, hour + 1.0, "an hour a minute, as always")


# Asleep at the stop while a friend's in town: the night doesn't go by without them.
func test_the_night_waits_for_friends_in_town(t):
	_on_land()
	land.state.hour = 21.0
	land.send_to(JO, Town.IN_TOWN, Town.to_sim(Town.ARRIVES[0]))
	t.eq(land.request(SAM, "lie_down", {"bed": 0}), "", "")
	var day: int = land.state.day
	for i in 10:
		land.tick(0.5)
	t.eq(land.state.day, day, "Jo's still up, in town")


func test_town_refuses_stop_actions(t):
	_on_land()
	land.change({"do": "money", "money": 100})
	land.send_to(JO, Town.IN_TOWN, Town.to_sim(Town.ARRIVES[1]))
	t.eq(land.request(JO, "swing", {"slot": 0, "cells": []}), Homestead.AWAY, "")
	t.eq(land.request(JO, "store", {"id": crate, "slot": 0, "many": 1}), Homestead.AWAY, "")
	t.eq(land.request(JO, "order", {"from": "seeds", "goods": {"radish_seeds": 1}, "way": "standard"}), "", "the phone works anywhere")
	t.eq(land.request(JO, "keep", {"item": "wood", "many": 3}), "", "and so does Business")
	t.eq(land.request(SAM, "swing", {"slot": 0, "cells": []}) == Homestead.AWAY, false, "Sam's at the stop")


func test_everything_anywhere_gets_past_the_gate(t):
	_on_land()
	for place in [[Town.IN_TOWN, Town.to_sim(Town.ARRIVES[1])], [Town.RIDING, Town.RIDING_SPOT]]:
		land.send_to(JO, place[0], place[1])
		for action in Homestead.ANYWHERE:
			var why := land.request(JO, action, {})
			t.ok(why != Homestead.AWAY and why != Homestead.IN_THE_CAB, "%s from %s: %s" % [action, place[0], why])
	t.ok(["till_sells", "till_open", "till_news", "open_up"].all(func(action): return action in Homestead.ANYWHERE), "Business's own")


func test_riders_refuse_stop_actions(t):
	_on_land()
	land.send_to(JO, Town.RIDING, Town.RIDING_SPOT)
	t.eq(land.request(JO, "store", {"id": crate, "slot": 0, "many": 1}), Homestead.IN_THE_CAB, "")
	t.eq(land.request(JO, "order", {"from": "seeds", "goods": {"radish_seeds": 1}, "way": "standard"}) == Homestead.IN_THE_CAB, false, "the phone works in the cab")
	t.ok(land.request(JO, "taxi_hop_out", {}) != Homestead.IN_THE_CAB, "getting out isn't refused for being in the cab")


func test_getting_in_lets_go_of_the_stop(t):
	_on_land()
	var bench: int = _helper.build(SAM, "bench", Vector2i(20, 7))
	var area := Plot.area(land.state.builds[bench])
	land.stand(JO, Vector2(area.get_center().x, area.end.y + 0.4))
	t.eq(land.request(JO, "sit", {"id": bench, "place": 1}), "", "Jo sits")
	land.change({"do": "carrying", "name": JO, "id": crate})
	land.change({"do": "heading", "name": JO, "to": {"id": crate}})
	land._till_edits[JO] = {crate: []}
	var shopper := {"id": 999, "chatting": JO, "wait": 100.0}
	land.traffic.shoppers.append(shopper)
	land.send_to(JO, Town.RIDING, Town.RIDING_SPOT)
	land.traffic.shoppers.erase(shopper)
	t.eq(land.state.people[JO].seat, {}, "Jo's off the bench")
	t.ok(not land.state.carrying.has(JO) and not land.state.heading.has(JO), "carrying nothing, heading nowhere")
	t.eq(shopper.chatting, "", "the chat's over")
	t.eq(land._till_edits.get(JO), {crate: []}, "Business edits are kept, for Y in the cab")
	t.eq(land.spot_of(JO), Town.RIDING_SPOT, "")
	land.stand(SAM, Vector2(area.get_center().x, area.end.y + 0.4))
	t.eq(land.request(SAM, "sit", {"id": bench, "place": 1}), "", "")
	t.eq(land.state.people[SAM].seat.get("place"), 1, "Sam has Jo's seat")


func test_stale_place_is_dropped(t):
	var sam := hosting()
	var jo := joining(JO)
	var spot: Vector2 = jo._places[JO].position
	jo.move(spot, 0.0, "", "", 0)
	run(0.5)
	sam.world.send_to(JO, Town.RIDING, Town.RIDING_SPOT)
	_seen[sam].places.erase(JO)
	jo.move(spot + Vector2(1.0, 0.0), 0.0, "", "", 0)
	run(0.5)
	t.eq(sam.world.spot_of(JO), Town.RIDING_SPOT, "where the host has Jo")
	t.eq(sam._places[JO].position, Town.RIDING_SPOT, "and where everyone's told Jo is")
	t.ok(not _seen[sam].places.has(JO), "nobody hears the old place")
	t.eq(jo.state.people[JO].moves, 1, "Jo's PC hears of the move")
	# Riding, even with the new count, there's nowhere to walk.
	jo.move(spot, 0.0, "", "", 1)
	run(0.5)
	t.eq(sam.world.spot_of(JO), Town.RIDING_SPOT, "")
	t.ok(not _seen[sam].places.has(JO), "")


func test_the_host_drops_its_own_stale_places_too(t):
	var sam := hosting()
	sam.world.send_to(SAM, Town.IN_TOWN, Town.to_sim(Town.ARRIVES[0]))
	run(0.2)
	t.eq(sam._places[SAM].position, Town.to_sim(Town.ARRIVES[0]), "put where the host landed")
	sam.move(Plot.START, 0.0, "", "", 0)
	t.eq(sam.world.spot_of(SAM), Town.to_sim(Town.ARRIVES[0]), "a stop place with the old count goes nowhere")
	sam.move(Plot.START, 0.0, "", "", 1)
	t.eq(sam.world.spot_of(SAM), Town.to_sim(Town.ARRIVES[0]), "nor one that isn't in town")
	sam.move(Town.to_sim(Vector2(20.5, 20.5)), 0.0, "", "", 1)
	t.eq([sam.world.spot_of(SAM), sam._places[SAM].position], [Town.to_sim(Vector2(20.5, 20.5)), Town.to_sim(Vector2(20.5, 20.5))], "walking in town")


func test_rejoin_and_reload_never_freeze_anyone(t):
	var sam := hosting()
	var jo := joining(JO)
	sam.world.send_to(JO, Town.RIDING, Town.RIDING_SPOT)
	run(0.5)
	jo.leave()
	run(2.0)
	t.eq([sam.state.people[JO].here, Homestead.where_of(sam.state, JO)], [false, Town.STOP], "Jo's gone, and back at the stop next time")
	var again := joining(JO)
	t.eq(again.me, JO, "")
	t.ok(Plot.is_land(Vector2i(sam._places[JO].position.floor())), "Jo comes back on the land: %s" % sam._places[JO].position)
	# As Folks takes it on entering.
	var moves: int = again.state.people[JO].get("moves", 0)
	t.eq(moves, 1, "")
	again.move(Vector2(40.5, 8.5), 0.0, "", "", moves)
	run(0.5)
	t.eq(_seen[sam].places.get(JO, {}).get("position"), Vector2(40.5, 8.5), "Jo's places are heard")
	t.eq(sam.world.spot_of(JO), Vector2(40.5, 8.5), "")
	sam.world.set_person(JO, {"bar": Bag.starting_bar()})
	run(0.3)
	t.eq([sam._places[JO].position, sam.world.spot_of(JO)], [Vector2(40.5, 8.5), Vector2(40.5, 8.5)], "the next person change snaps Jo nowhere")
	# The host rides, then opens the save again.
	sam.world.send_to(SAM, Town.RIDING, Town.RIDING_SPOT)
	run(0.3)
	sam.save()
	var save: Dictionary = sam.saves()[0]
	again.leave()
	sam.leave()
	t.eq(sam.host({"name": SAM}, save, _port), OK, "")
	begin(sam)
	t.eq([Homestead.where_of(sam.state, SAM), sam.state.people[SAM].get("moves", 0)], [Town.STOP, 0], "")
	t.ok(Plot.is_land(Vector2i(sam._places[SAM].position.floor())), "the host's back at the stop: %s" % sam._places[SAM].position)
	sam.move(Vector2(41.5, 8.5), 0.0, "", "", sam.state.people[SAM].get("moves", 0))
	t.eq(sam.world.spot_of(SAM), Vector2(41.5, 8.5), "the host's own moves are heard")


# Folks takes my count from the state whenever it enters a game, because Main isn't made again between games.
func test_folks_takes_moves_on_entering(t):
	var was := [Session.state, Session.me]
	var one := Homestead.start(7)
	one.arrive(SAM, Looks.clean({"name": SAM}))
	one.send_to(SAM, Town.RIDING, Town.RIDING_SPOT)
	one.send_to(SAM, Town.IN_TOWN, Town.to_sim(Town.ARRIVES[0]))
	Session.state = one.state
	Session.me = SAM
	var folks := Folks.new()
	folks.enter(Plot.START, 0.0)
	t.eq(folks.moves, 2, "")
	var other := Homestead.start(8)
	other.arrive(SAM, Looks.clean({"name": SAM}))
	Session.state = other.state
	folks.enter(Plot.START, 0.0)
	t.eq(folks.moves, 0, "a new game starts again from nothing")
	folks.free()
	Session.state = was[0]
	Session.me = was[1]


func test_stale_town_place_after_home_is_dropped(t):
	var sam := hosting()
	var jo := joining(JO)
	sam.world.send_to(JO, Town.IN_TOWN, Town.to_sim(Town.ARRIVES[1]))
	run(0.3)
	jo.move(Town.to_sim(Vector2(20.5, 20.5)), 0.0, "", "", 1)
	run(0.3)
	t.eq(sam.world.spot_of(JO), Town.to_sim(Vector2(20.5, 20.5)), "walking in town")
	jo.move(Vector2(30.0, 3.0), 0.0, "", "", 1)
	run(0.3)
	t.eq(sam.world.spot_of(JO), Town.to_sim(Vector2(20.5, 20.5)), "a place at the stop isn't one in town")
	sam.world.send_to(JO, Town.STOP, Vector2(2.0, 1.0))
	jo.move(Town.to_sim(Vector2(21.5, 20.5)), 0.0, "", "", 1)
	run(0.5)
	t.eq([sam.world.spot_of(JO), sam._places[JO].position], [Vector2(2.0, 1.0), Vector2(2.0, 1.0)], "Jo's at (2, 1), never at the land's edge")
	jo.move(Vector2(2.5, 1.0), 0.0, "", "", 2)
	run(0.3)
	t.eq(sam.world.spot_of(JO), Vector2(2.5, 1.0), "and walks on from there")


func test_saved_in_town_loads_at_stop(t):
	var sam := hosting()
	var jo := joining(JO)
	sam.world.send_to(JO, Town.IN_TOWN, Town.to_sim(Town.ARRIVES[1]))
	sam.world.send_to(SAM, Town.IN_TOWN, Town.to_sim(Town.ARRIVES[0]))
	run(0.3)
	sam.save()
	var save: Dictionary = sam.saves()[0]
	jo.leave()
	sam.leave()
	t.eq(sam.host({"name": SAM}, save, _port), OK, "")
	begin(sam)
	var again := joining(JO)
	t.eq(again.me, JO, "")
	for name in [SAM, JO]:
		var person: Dictionary = sam.state.people[name]
		t.eq([Homestead.where_of(sam.state, name), person.has("landed"), person.get("moves", 0)], [Town.STOP, false, 0], name)
	t.eq(sam.state.taxi, Taxi.none(), "no cab")
	var blocked := Plot.blocked(sam.state)
	t.eq(sam._places[SAM].position, Walking.way_out(Plot.START_SPOTS[0], blocked), "the host at the first start spot")
	t.eq(sam._places[JO].position, Walking.way_out(Plot.START_SPOTS[1], blocked), "Jo at the next")
	t.eq(sam.world.spot_of(JO), sam._places[JO].position, "")


func test_opening_a_save_resets_where_everyone_is(t):
	var state: Dictionary = Homestead.start(7).state
	state.people[SAM] = {"look": Looks.clean({"name": SAM}), "bar": Bag.starting_bar(), "sore_until": 0.0, "asleep": false, "bed": 0, "seat": {}, "out": {}, "here": false, "where": Town.RIDING, "landed": Town.RIDING_SPOT, "moves": 4}
	var opened := Homestead.new(state, Homestead._blank_day())
	var person: Dictionary = opened.state.people[SAM]
	t.eq([person.where, person.has("landed"), person.moves], [Town.STOP, false, 0], "")


func test_leaving_in_town(t):
	_on_land()
	_helper.give(JO, {"wood": 5})
	land.send_to(JO, Town.IN_TOWN, Town.to_sim(Town.ARRIVES[1]))
	land.go_away(JO)
	t.eq([land.state.people[JO].here, Homestead.where_of(land.state, JO)], [false, Town.STOP], "away, and at the stop next time")
	land.end_day()
	t.ok(JO in land.state.report.stored_for, "what Jo carried went to storage")
	t.eq(Bag.count(land.state.builds[crate].slots, "wood"), 5, "")


# The day's end puts anyone away at the stop first (Taxi.bring_everyone_home).
func test_the_day_ends_with_everyone_at_the_stop(t):
	_on_land()
	land.send_to(SAM, Town.IN_TOWN, Town.to_sim(Town.ARRIVES[0]))
	land.send_to(JO, Town.RIDING, Town.RIDING_SPOT)
	land.end_day()
	t.eq(Taxi.who_is_at(land.state, Town.IN_TOWN), [], "")
	t.eq(land.people_here(), [SAM, JO], "")
	t.ok([SAM, JO].all(func(name): return Plot.is_land(Vector2i(land.spot_of(name).floor()))), "both on the land")
	t.eq(land.state.report.passed_out, [SAM, JO], "both counted as up all night, as anyone at the stop would be")


func test_no_traffic_for_town_players(t):
	var sam := hosting()
	var jo := joining(JO)
	run(1.0)
	t.ok(_seen[jo].traffic > 3, "Jo hears the road at the stop")
	sam.world.send_to(JO, Town.IN_TOWN, Town.to_sim(Town.ARRIVES[1]))
	run(0.3)
	_seen[jo].traffic = 0
	_seen[sam].traffic = 0
	run(1.0)
	t.eq(_seen[jo].traffic, 0, "not in town")
	t.ok(_seen[sam].traffic > 3, "Sam still does")
	sam.world.send_to(JO, Town.RIDING, Town.RIDING_SPOT)
	run(0.3)
	_seen[jo].traffic = 0
	run(1.0)
	t.eq(_seen[jo].traffic, 0, "nor riding on the road")
	# In the cab while it waits at the stand, the road's right there.
	var now := Pages.now(sam.state)
	sam.state.taxi = {"out": {"by": JO, "doing": "waiting", "at": now, "until": now + 1.0, "warned": false, "riders": [JO], "holds": {}}, "home": {}, "last": {}, "empty_until": 0.0}
	run(1.0)
	t.ok(_seen[jo].traffic > 3, "but in the cab at the stand")
