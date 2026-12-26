extends RefCounted

# The fryer's rules, on bare baskets and a bare state: stages, cues, the next click, how well a batch went, the alarm, and
# which hotboxes a batch tips into. Everything here is worked out from stamps and a cook clock time, so nothing ticks.

const NOW := 1000.0


# A basket lowered this many seconds before NOW.
func _down(seconds: float, food := "cut_chips", count := 4, more := {}) -> Dictionary:
	return {"food": food, "count": count, "in_by": ["Sam"], "down_at": NOW - seconds, "down_by": "Sam"}.merged(more, true)


func _shaken(seconds: float) -> Dictionary:
	return _down(seconds, "cut_chips", 4, {"shaken_by": "Sam"})


func _up(food: String, count: int) -> Dictionary:
	return {"food": food, "count": count, "in_by": ["Sam"]}


func _fryer(basket := {}, hanging := {}) -> Dictionary:
	return {"what": "fryer", "cell": Vector2i(10, 10), "turn": 0, "left": 0, "basket": basket, "hanging": hanging, "acts": 0,
		"last_by": ""}


func test_chip_stages(t) -> void:
	for s in [10.0, 44.0]:
		t.eq(Frying.stage(_down(s), NOW), Frying.RAW, "chips at %s" % s)
	for s in [45.0, 64.0]:
		t.eq(Frying.stage(_down(s), NOW), Frying.COOKED, "chips at %s" % s)
	for s in [65.0, 84.0]:
		t.eq(Frying.stage(_down(s), NOW), Frying.OVERCOOKED, "chips at %s" % s)
	t.eq(Frying.stage(_down(85.0), NOW), Frying.BURNT, "chips at 85")
	t.eq(Frying.stage(_up("cut_chips", 4), NOW), Frying.RAW, "up is raw")
	t.eq(Frying.seconds_in(_up("cut_chips", 4), NOW), 0.0, "no time while up")
	t.near(Frying.seconds_in(_down(12.5), NOW), 12.5, "seconds in the oil")


func test_wing_stages(t) -> void:
	t.eq(Frying.stage(_down(74.0, "wings"), NOW), Frying.RAW, "wings at 74")
	t.eq(Frying.stage(_down(75.0, "wings"), NOW), Frying.COOKED, "wings at 75")
	t.eq(Frying.stage(_down(94.9, "wings"), NOW), Frying.COOKED, "wings at 94.9")
	t.eq(Frying.stage(_down(95.0, "wings"), NOW), Frying.OVERCOOKED, "wings at 95")
	t.eq(Frying.stage(_down(115.0, "wings"), NOW), Frying.BURNT, "wings at 115")


func test_cues(t) -> void:
	t.eq(Frying.cue(_down(10.0), NOW), "busy", "chips at 10")
	t.eq(Frying.cue(_down(19.9), NOW), "busy", "chips at 19.9")
	t.eq(Frying.cue(_down(20.0), NOW), "thick", "chips at 20, not shaken")
	t.eq(Frying.cue(_shaken(30.0), NOW), "busy", "chips at 30, shaken")
	t.eq(Frying.cue(_shaken(50.0), NOW), "calm", "chips at 50")
	t.eq(Frying.cue(_down(50.0), NOW), "calm", "unshaken chips at 50 are cooked")
	t.eq(Frying.cue(_shaken(70.0), NOW), "smoking", "chips at 70")
	t.eq(Frying.cue(_shaken(100.0), NOW), "smoking", "chips at 100")
	t.eq(Frying.cue(_shaken(106.0), NOW), "", "chips at 106")
	t.eq(Frying.cue(_up("cut_chips", 4), NOW), "", "up")
	t.eq(Frying.cue({}, NOW), "", "empty")
	for s in [0.0, 10.0, 20.0, 30.0, 50.0, 74.0, 80.0, 100.0, 120.0]:
		t.ok(Frying.cue(_down(s, "wings"), NOW) != "thick", "wings at %s never thick" % s)
	t.eq(Frying.cue(_down(30.0, "wings"), NOW), "busy", "wings at 30")
	t.eq(Frying.cue(_down(80.0, "wings"), NOW), "calm", "wings at 80")
	t.ok(Frying.smokes(_shaken(70.0), NOW), "smoke at 70")
	t.ok(Frying.smokes(_shaken(100.0), NOW), "smoke at 100")
	t.ok(not Frying.smokes(_shaken(64.0), NOW), "no smoke while cooked")
	t.ok(Frying.smokes(_shaken(104.9), NOW), "smoke at 104.9")
	t.ok(not Frying.smokes(_shaken(105.0), NOW), "no smoke at exactly 105")
	t.ok(not Frying.smokes(_shaken(106.0), NOW), "no smoke at 106")
	t.ok(not Frying.smokes(_up("cut_chips", 4), NOW), "no smoke while up")


func test_food_to_put(t) -> void:
	t.eq(Frying.food_to_put("cut_chips", {"cut_chips": 2, "wings": 3}, {}), "cut_chips", "chips in hand, wings in the bag")
	t.eq(Frying.food_to_put("wings", {"wings": 1, "cut_chips": 3}, {}), "wings", "wings in hand, chips in the bag")
	t.eq(Frying.food_to_put("axe", {"axe": 1, "wings": 3, "cut_chips": 3}, {}), "cut_chips", "the axe in hand, both in the bag")
	t.eq(Frying.food_to_put("axe", {"axe": 1, "wings": 3}, {}), "wings", "only wings carried")
	t.eq(Frying.food_to_put("cut_chips", {"cut_chips": 2}, _up("wings", 2)), "wings", "a basket of wings")
	t.eq(Frying.food_to_put("axe", {"axe": 1}, {}), "", "nothing to put in")


func test_next(t) -> void:
	var chips_in_bag := {"axe": 1, "cut_chips": 3}
	t.eq(Frying.next(_fryer({}, {"item": "hot_chips", "count": 4, "cold_at": NOW + 60.0}), "axe", {}, NOW), "take",
		"food hanging")
	t.eq(Frying.next(_fryer(_down(21.0)), "axe", {}, NOW), "shake", "shake due")
	t.eq(Frying.next(_fryer(_down(10.0)), "axe", {}, NOW), "wait", "before the shake")
	t.eq(Frying.next(_fryer(_shaken(30.0)), "axe", {}, NOW), "wait", "shaken, not yet cooked")
	t.eq(Frying.next(_fryer(_shaken(50.0)), "axe", {}, NOW), "lift", "cooked")
	t.eq(Frying.next(_fryer(_down(90.0)), "axe", {}, NOW), "lift", "burnt")
	t.eq(Frying.next(_fryer(), "axe", {"axe": 1, "wings": 2}, NOW), "put_in", "an empty basket, only wings in the bag")
	t.eq(Frying.next(_fryer(_up("cut_chips", 2)), "axe", chips_in_bag, NOW), "put_in", "2 in, chips in the bag")
	t.eq(Frying.next(_fryer(_up("cut_chips", 2)), "axe", {"axe": 1}, NOW), "lower", "2 in, none carried")
	t.eq(Frying.next(_fryer(_up("cut_chips", 2)), "axe", {"axe": 1, "wings": 3}, NOW), "lower", "chips and wings don't mix")
	t.eq(Frying.next(_fryer(_up("cut_chips", 4)), "cut_chips", {"cut_chips": 2}, NOW), "lower", "4 in, chips in hand")
	t.eq(Frying.next(_fryer(), "axe", {"axe": 1}, NOW), "nothing", "nothing carried, an empty basket")
	t.eq(Frying.next(_fryer(_down(19.9)), "axe", {}, NOW), "wait", "just before the shake")
	t.eq(Frying.next(_fryer({"down_at": NOW - 5.0, "down_by": "Sam"}), "axe", {}, NOW), "lift", "lowered with no food")
	t.eq(Frying.next(_fryer(_down(5.0, "cut_chips", 0)), "axe", {}, NOW), "lift", "lowered with a count of 0")


func test_waiting_words(t) -> void:
	t.eq(Frying.waiting_words(_fryer(_down(10.0)), NOW), "Cooking. Shake it when the oil goes quiet", "chips not shaken")
	t.eq(Frying.waiting_words(_fryer(_shaken(30.0)), NOW), "Cooking. Lift it when the bubbling calms", "chips shaken")
	t.eq(Frying.waiting_words(_fryer(_down(30.0, "wings")), NOW), "Cooking. Lift it when the bubbling calms", "wings")
	t.eq(Frying.waiting_words(_fryer(), NOW), "Put cut chips or raw wings in the basket", "an empty basket")


func test_how_well(t) -> void:
	t.near(Frying.how_well(_shaken(50.0), NOW), 1.0, "shaken, lifted at 50")
	t.near(Frying.how_well(_down(50.0), NOW), 0.6, "unshaken at 50")
	t.near(Frying.how_well(_shaken(58.0), NOW), 0.75, "half way from just right to overcooked")
	t.near(Frying.how_well(_shaken(70.0), NOW), 0.25, "shaken at 70")
	t.near(Frying.how_well(_down(50.0), NOW, true), 0.6, "a friend's, lifted for them, and still unshaken")
	t.near(Frying.how_well(_shaken(70.0), NOW, true), 0.25, "helped too late")
	t.near(Frying.how_well(_down(70.0), NOW), 0.0, "unshaken at 70")
	t.near(Frying.how_well(_down(80.0, "wings"), NOW), 1.0, "wings at 80")
	t.near(Frying.how_well(_shaken(90.0), NOW), 0.0, "burnt")
	t.near(Frying.how_well(_down(120.0, "wings"), NOW), 0.0, "burnt wings")


func test_alarm_window(t) -> void:
	t.ok(Frying.is_alarming(_down(75.0), NOW), "alarming at 75")
	t.ok(Frying.is_alarming(_down(89.0), NOW), "alarming at 89")
	t.ok(not Frying.is_alarming(_down(74.0), NOW), "not at 74")
	t.ok(not Frying.is_alarming(_down(90.0), NOW), "not at 90")
	t.ok(not Frying.is_alarming(_up("cut_chips", 4), NOW), "not while up")
	t.ok(not Frying.is_alarming({}, NOW), "not when empty")
	t.ok(Frying.is_alarming(_down(105.0, "wings"), NOW), "wings at 105")
	t.ok(not Frying.is_alarming(_down(104.0, "wings"), NOW), "wings not at 104")


func _land() -> Dictionary:
	return {"builds": {}, "next_id": 1, "zones": {}}


func _put(state: Dictionary, what: String, cell: Vector2i, more := {}) -> int:
	var id: int = state.next_id
	state.next_id += 1
	state.builds[id] = {"what": what, "cell": cell, "turn": 0, "left": 0}.merged(more, true)
	return id


func test_one_alarm_per_zone(t) -> void:
	var state := _land()
	var tiles := {}
	for x in range(20, 26):
		for y in range(20, 26):
			tiles[Vector2i(x, y)] = true
	state.zones[1] = {"name": "Shop 1", "cells": tiles, "by": "Sam", "is_auto": true, "is_painted": false}
	Zones.changed()
	var burning := {"basket": _down(80.0), "hanging": {}}
	var a := _put(state, "fryer", Vector2i(21, 21), burning)
	var b := _put(state, "fryer", Vector2i(23, 23), burning)
	var outside := _put(state, "fryer", Vector2i(40, 40), burning)
	var quiet := _put(state, "fryer", Vector2i(22, 22), {"basket": _down(30.0), "hanging": {}})
	var unlisted := _put(state, "fryer", Vector2i(50, 50), burning)
	var got := Frying.alarms(state, [b, quiet, outside, a], NOW)
	t.eq(got.size(), 2, "one for the zone, one outside every zone")
	var in_zone: Array = got.filter(func(alarm): return alarm.zone == 1)
	t.eq(in_zone.size(), 1, "one alarm in the zone")
	t.eq(in_zone[0].id, a, "the zone's alarm carries the lower id")
	t.eq(in_zone[0].at, Plot.middle_of(state.builds[a]), "at the fryer")
	var out: Array = got.filter(func(alarm): return alarm.zone == 0)
	t.eq(out.size(), 1, "one alarm outside every zone")
	t.eq(out[0].id, outside, "the fryer outside")
	t.ok(got.all(func(alarm): return alarm.id != unlisted), "a fryer not in the list is ignored")
	t.eq(Frying.alarms(state, [quiet], NOW), [], "nothing alarming")
	state.zones.clear()
	Zones.changed()


func test_hotboxes_for(t) -> void:
	var state := _land()
	var fryer := _put(state, "fryer", Vector2i(10, 10), {"basket": {}, "hanging": {}})
	var two := _put(state, "hotbox", Vector2i(12, 10))
	var one := _put(state, "hotbox", Vector2i(11, 10))
	var three := _put(state, "hotbox", Vector2i(13, 10))
	var unfinished := _put(state, "hotbox", Vector2i(10, 11), {"left": 1})
	var _fridge := _put(state, "fridge", Vector2i(9, 9))
	var got := Frying.hotboxes_for(state, state.builds[fryer])
	t.eq(got, [one, two], "the 1.0 one, then the 2.0 one")
	t.ok(not unfinished in got, "an unfinished one is skipped")
	t.ok(not three in got, "3 tiles is too far")


# Hotboxes set down off the grid, so their middles can be anywhere.
func test_hotboxes_at_the_edge(t) -> void:
	var state := _land()
	var fryer := _put(state, "fryer", Vector2i(10, 10), {"basket": {}, "hanging": {}})
	var edge := _put(state, "hotbox", Vector2i(13, 10), {"at": Vector2(13.0, 10.5), "angle": 0})
	var beyond := _put(state, "hotbox", Vector2i(10, 13), {"at": Vector2(10.5, 13.01), "angle": 0})
	t.eq(Frying.hotboxes_for(state, state.builds[fryer]), [edge], "exactly 2.5 tiles is in, just beyond isn't")
	t.ok(not beyond in Frying.hotboxes_for(state, state.builds[fryer]), "just beyond")
	state.builds.erase(edge)
	var low := _put(state, "hotbox", Vector2i(10, 11), {"at": Vector2(10.5, 11.5), "angle": 0})
	var high := _put(state, "hotbox", Vector2i(9, 10), {"at": Vector2(9.5, 10.5), "angle": 0})
	var kept: Dictionary = state.builds[low]
	state.builds.erase(low)
	state.builds[low] = kept  # so the lower id is gone through last
	t.eq(Frying.hotboxes_for(state, state.builds[fryer]), [low, high], "as near: the lower id first")
