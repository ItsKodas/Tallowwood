extends "res://tests/helper.gd"

# The fryer on the host: a click puts food in, lowers, shakes, lifts and takes, judged on the cook clock when it was made. A
# lifted batch tips into the hotboxes beside it and the rest hangs. Two clicks at once do one thing. Nothing is sent while it
# cooks, and at night the oil's food burns and the rest rots, counted once.

const AT := Vector2i(20, 9)
const SPOT := Vector2(20.5, 8.4)

var fryer := 0


func _clock(cook: float) -> void:
	land.state.cook_clock = cook
	Ages.set_clock(land.state)


func _reset() -> void:
	Ages.today = 0
	Ages.now = 0.0
	Ages.cook_now = 0.0


# Sam and Jo by a fryer Sam set down from the hotbar, with the cook clock at nothing.
func begin(names := [SAM, JO]) -> void:
	start(names)
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	land.traffic._until_hungry = 1e9
	land.state.hour = 12.0
	_clock(0.0)
	for name in names:
		land.stand(name, SPOT)
	fryer = set_down_fryer(AT)
	land.take_changes()


func set_down_fryer(cell: Vector2i) -> int:
	var bar: Array = land.state.people[SAM].bar.duplicate(true)
	bar[8] = {"item": "fryer", "count": 1}
	land.set_person(SAM, {"bar": bar})
	var said := land.request(SAM, "set_down", {"what": "fryer", "cell": cell, "turn": 0, "slot": 8})
	assert(said == "", said)
	return land.state.next_id - 1


func put(what: String, cell: Vector2i, slots := []) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": what, "cell": cell, "turn": 0, "left": 0, "by": SAM}})
	var row: Array = Bag.empty(Things.BUILDS[what].slots)
	for i in slots.size():
		row[i] = slots[i]
	land.set_build(id, {"slots": row})
	return id


func me(name := SAM) -> Dictionary:
	return land.state.people[name]


func the(id := 0) -> Dictionary:
	return land.state.builds[fryer if id == 0 else id]


func acts(id := 0) -> int:
	return the(id).get("acts", 0)


func fry(name: String, does: String, all := false, id := 0, slot := 0, seen := -1, now := -1.0) -> String:
	return land.request(name, "fry", {"id": fryer if id == 0 else id, "does": does, "all": all, "slot": slot, "seen": acts(id) if seen < 0 else seen,
		"now": land.state.cook_clock if now < 0.0 else now})


func carry(name: String, item: String, many: int, list := "pack", stamp := {}) -> void:
	var held := land.carried(name)
	Carry.put_in(held, list, item, many, stamp)
	land.set_carried(name, held)


func carries(name: String) -> Dictionary:
	return {"cut_chips": Carry.count(me(name), "cut_chips"), "wings": Carry.count(me(name), "wings")}


func next(name := SAM, slot := 0) -> String:
	var bar: Array = me(name).bar
	return Frying.next(the(), bar[slot].item if bar[slot] != null else "", carries(name), land.state.cook_clock)


# Four portions of chips in, lowered at the cook clock's now, and shaken at 21 s if shake.
func four_in(shake := true, name := SAM, id := 0) -> float:
	carry(name, "cut_chips", 4)
	assert(fry(name, "put_in", true, id) == "")
	var down: float = land.state.cook_clock
	assert(fry(name, "lower", false, id) == "")
	if shake:
		_clock(down + 21.0)
		assert(fry(name, "shake", false, id) == "")
	return down


func fried_news(changes: Array) -> Array:
	return changes.filter(func(one): return one.do == "fried")


func test_put_in_one_and_shift_fills(t):
	begin()
	carry(SAM, "cut_chips", 6)
	t.eq(me().bar[0].item, Things.AXE, "Sam holds the axe")
	t.eq(next(), "put_in", "")
	t.eq(fry(SAM, "put_in"), "", "")
	t.eq([the().basket.food, the().basket.count], ["cut_chips", 1], "one goes in")
	t.eq(fry(SAM, "put_in"), "", "")
	t.eq(the().basket.count, 2, "")
	t.eq(fry(SAM, "put_in", true), "", "")
	t.eq(the().basket.count, 4, "Shift fills it")
	t.eq(Carry.count(me(), "cut_chips"), 2, "and only what fits came out of the bag")
	t.eq(the().basket.in_by, [SAM], "Sam's name once")
	t.eq([acts(), the().last_by], [3, SAM], "")
	t.eq(next(), "lower", "")
	_reset()


func test_put_in_order(t):
	begin()
	var bar: Array = me().bar.duplicate(true)
	bar[3] = {"item": "cut_chips", "count": 2, "day": 5}
	land.set_person(SAM, {"bar": bar})
	carry(SAM, "cut_chips", 3, "pack", {"day": 4})
	t.eq(fry(SAM, "put_in", false, 0, 3), "", "")
	t.eq([me().bar[3].count, Bag.count(me().pack, "cut_chips")], [2, 2], "the bag's go in first, as they're older")
	# In one stack: the oldest first.
	begin()
	carry(SAM, "cut_chips", 2, "pack", {"day": 5})
	carry(SAM, "cut_chips", 2, "pack", {"day": 4})
	t.eq(fry(SAM, "put_in"), "", "")
	var days := {}
	for slot in me().pack:
		if slot != null and slot.item == "cut_chips":
			for lot in Bag.lots_of(slot):
				days[lot.day] = lot.count
	t.eq(days, {4: 1, 5: 2}, "day 4 went in first")
	_reset()


func test_chips_and_wings_dont_mix(t):
	begin()
	carry(SAM, "cut_chips", 1)
	t.eq(fry(SAM, "put_in"), "", "")
	carry(SAM, "wings", 3)
	t.eq(next(), "lower", "only wings carried")
	t.eq(fry(SAM, "put_in"), "", "a put in that isn't due does nothing")
	t.eq([the().basket.food, the().basket.count, Carry.count(me(), "wings")], ["cut_chips", 1, 3], "")
	_reset()


func test_nothing_is_sent_while_it_cooks(t):
	begin()
	four_in(false)
	land.take_changes()
	for i in 80:
		land.tick(1.0)
	var about_it := land.take_changes().filter(func(one): return one.do == "build" and one.id == fryer)
	t.eq(about_it, [], "no fryer change while it cooks")
	t.near(land.state.cook_clock, 80.0, "")
	t.eq(Frying.stage(the().basket, land.state.cook_clock), Frying.OVERCOOKED, "yet it's cooked on")
	_reset()


func test_shake_is_recorded(t):
	begin()
	carry(SAM, "cut_chips", 4)
	fry(SAM, "put_in", true)
	fry(SAM, "lower")
	t.eq(the().basket.down_at, 0.0, "")
	t.eq(the().basket.down_by, SAM, "")
	_clock(21.0)
	t.eq(next(), "shake", "")
	t.eq(fry(JO, "shake"), "", "")
	t.eq(the().basket.shaken_by, JO, "")
	t.eq(next(), "wait", "")
	_reset()


func test_lift_into_the_hotbox(t):
	begin()
	var box := put("hotbox", AT + Vector2i(2, 0))
	four_in()
	_clock(50.0)
	var hot := Ages.now + Hot.HOTBOX_HOURS
	land.take_changes()
	t.eq(fry(SAM, "lift"), "", "")
	var slot: Dictionary = the(box).slots[0]
	t.eq([slot.item, slot.count, slot.day], ["hot_chips", 4, Ages.today], "tipped into the hotbox")
	t.near(slot.hot, hot, "hot for ten hours")
	t.eq([the().basket, the().get("hanging", {})], [{}, {}], "nothing hangs")
	var record := {"dish": "hot_chips", "many": 4, "in_by": [SAM], "down_by": SAM, "shaken_by": SAM, "lifted_by": SAM, "well": 1.0}
	t.eq(land.today.fried, [record], "")
	var news := fried_news(land.take_changes())
	t.eq(news, [record.merged({"do": "fried", "to_hotbox": 4, "id": fryer, "at": Plot.middle_of(the())})], "with a place, for the tip")
	news[0].in_by.append(JO)
	t.eq(land.today.fried[0].in_by, [SAM], "the news is a copy")
	t.eq(next(), "nothing", "")
	_reset()


func test_no_hotbox_it_hangs(t):
	begin()
	four_in()
	_clock(50.0)
	t.eq(fry(SAM, "lift"), "", "")
	t.eq(the().hanging, {"item": "hot_chips", "count": 4, "cold_at": 110.0}, "")
	t.eq(next(), "take", "")
	t.eq(fry(SAM, "take"), "", "")
	t.eq(me().plates, Plates.of(["hot_chips", "hot_chips"], {"cold_at": 110.0}), "")
	t.eq(the().hanging.count, 2, "")
	t.eq(fry(JO, "take"), "", "")
	t.eq(me(JO).plates, Plates.of(["hot_chips", "hot_chips"], {"cold_at": 110.0}), "")
	t.eq(the().hanging, {}, "")
	t.eq(next(JO), "nothing", "a fifth has nothing to take")
	var was := acts()
	t.eq(fry(JO, "take"), "", "")
	t.eq(acts(), was, "and changes nothing")
	_reset()


func test_full_hotbox_the_rest_hangs(t):
	begin()
	var full_of_wings := []
	for i in 7:
		full_of_wings.append({"item": "chicken_wings", "count": 20, "day": Ages.today, "hot": Ages.now + 5.0})
	var near := put("hotbox", AT + Vector2i(1, 0), full_of_wings + [{"item": "hot_chips", "count": 18, "day": Ages.today, "hot": Hot.in_hotbox()}])
	var far := put("hotbox", AT + Vector2i(2, 0), full_of_wings + [{"item": "hot_chips", "count": 19, "day": Ages.today, "hot": Hot.in_hotbox()}])
	t.eq(Frying.hotboxes_for(land.state, the()), [near, far], "")
	four_in()
	_clock(50.0)
	land.take_changes()
	t.eq(fry(SAM, "lift"), "", "")
	t.eq([Hot.hot_count(the(near).slots, "hot_chips"), Hot.hot_count(the(far).slots, "hot_chips")], [20, 20], "2 in the nearest, 1 in the next")
	t.eq(the().hanging.count, 1, "and 1 hangs")
	t.eq(fried_news(land.take_changes())[0].to_hotbox, 3, "")
	t.eq(2 + 1 + the().hanging.count, 4, "as many out as went in")
	# Both full: it all hangs.
	t.eq(fry(SAM, "take"), "", "")
	_clock(200.0)
	four_in()
	_clock(250.0)
	t.eq(fry(SAM, "lift"), "", "")
	t.eq(the().hanging.count, 4, "")
	t.eq([Hot.hot_count(the(near).slots, "hot_chips"), Hot.hot_count(the(far).slots, "hot_chips")], [20, 20], "")
	_reset()


func test_hotbox_taken_down_mid_cook(t):
	begin()
	var box := put("hotbox", AT + Vector2i(2, 0))
	four_in()
	_clock(30.0)
	t.eq(land.request(SAM, "take_down", {"id": box}), "", "")
	_clock(50.0)
	land.take_changes()
	t.eq(fry(SAM, "lift"), "", "")
	t.eq(the().hanging.count, 4, "it all hangs")
	t.eq(fried_news(land.take_changes())[0].to_hotbox, 0, "")
	_reset()


func test_burnt_lift(t):
	begin()
	four_in()
	_clock(90.0)
	land.take_changes()
	t.eq(next(), "lift", "")
	t.eq(fry(SAM, "lift"), "", "")
	t.eq(the().hanging, {"item": Ages.BURNT, "count": 4, "cold_at": 0.0}, "")
	t.eq(land.today.burnt, 4, "")
	t.eq(land.today.fried.size(), 1, "")
	t.eq(land.today.fried[0].well, 0.0, "")
	t.eq(fried_news(land.take_changes()), [], "no fried news")
	t.eq(fry(SAM, "take"), "", "")
	t.eq(Carry.count(me(), Ages.BURNT), 4, "burnt food in Sam's carry")
	t.eq([me().get("plates", []), the().hanging], [[], {}], "")
	_reset()


func test_two_lift_at_once(t):
	begin()
	four_in()
	_clock(50.0)
	var seen := acts()
	t.eq(fry(SAM, "lift", false, 0, 0, seen), "", "")
	t.eq(fry(JO, "lift", false, 0, 0, seen), "Sam got there first.", "")
	t.eq(land.today.fried.size(), 1, "one record")
	t.eq(the().hanging.count, 4, "one batch")
	_reset()


func test_a_late_click_still_counts(t):
	begin()
	four_in()
	_clock(65.8)
	t.eq(fry(SAM, "lift", false, 0, 0, -1, 64.5), "", "")
	t.near(land.today.fried[0].well, 1.0 - 0.5 * 13.5 / 14.0, "judged at 64.5: not overcooked")
	t.eq(the().hanging.cold_at, 124.5, "")
	# Too late is judged at the furthest it's trusted back.
	land.set_build(fryer, {"hanging": {}})
	_clock(200.0)
	four_in()
	_clock(267.0)
	t.eq(fry(SAM, "lift", false, 0, 0, -1, 260.0), "", "")
	t.eq(the().hanging.cold_at, 265.5 + Hot.HANDS_SECONDS, "1.5 s back")
	t.near(land.today.fried[1].well, 0.25, "overcooked")
	# A now ahead of the host's is judged at the host's.
	land.set_build(fryer, {"hanging": {}})
	_clock(300.0)
	four_in(true, JO)
	_clock(364.0)
	t.eq(fry(JO, "lift", false, 0, 0, -1, 370.0), "", "")
	t.near(land.today.fried[2].well, 1.0 - 0.5 * 13.0 / 14.0, "not at 70 s")
	t.eq(the().hanging.cold_at, 364.0 + Hot.HANDS_SECONDS, "")
	_reset()


func test_take_with_full_hands(t):
	begin()
	four_in()
	_clock(50.0)
	fry(SAM, "lift")
	land.set_person(SAM, {"plates": Plates.of(["garden_salad", "garden_salad"])})
	t.eq(fry(SAM, "take"), Dishes.HANDS_FULL, "")
	t.eq([the().hanging.count, me().plates.size()], [4, 2], "")
	# A flashlight with no room in the bag for it.
	land.set_person(SAM, {"plates": [], "off_hand": {"item": "flashlight", "count": 1}, "light_on": true})
	fill_bar(SAM)
	fill_pack(SAM)
	t.eq(fry(SAM, "take"), Dishes.NO_ROOM_FOR_LIGHT, "")
	t.eq([the().hanging.count, me().plates, me().off_hand.item], [4, [], "flashlight"], "nothing changed")
	_reset()


func test_out_of_reach(t):
	begin()
	carry(JO, "cut_chips", 4)
	land.stand(JO, SPOT + Vector2(10.0, 0.0))
	var why := land.why_not_reach(JO, the())
	t.eq(why, Homestead.TOO_FAR, "")
	t.eq(fry(JO, "put_in"), why, "")
	t.eq(the().get("basket", {}), {}, "")
	_reset()


func test_leaving_keeps_it_cooking(t):
	begin()
	four_in()
	land.go_away(SAM)
	_clock(50.0)
	t.eq(Frying.stage(the().basket, 50.0), Frying.COOKED, "it kept cooking")
	t.eq(fry(JO, "lift"), "", "")
	t.eq(the().hanging.count, 4, "Jo lifted it")
	t.eq(land.today.fried[0].lifted_by, JO, "")
	_reset()


func test_end_of_day(t):
	begin()
	land.set_build(fryer, {"basket": {"food": "cut_chips", "count": 2, "in_by": [SAM]}})
	var oil := set_down_fryer(AT + Vector2i(2, 0))
	land.set_build(oil, {"basket": {"food": "wings", "count": 3, "in_by": [SAM], "down_at": 10.0, "down_by": SAM}})
	var hanging := set_down_fryer(AT + Vector2i(4, 0))
	land.set_build(hanging, {"basket": {}, "hanging": {"item": "hot_chips", "count": 4, "cold_at": 70.0}})
	var burnt := set_down_fryer(AT + Vector2i(6, 0))
	land.set_build(burnt, {"basket": {}, "hanging": {"item": Ages.BURNT, "count": 2, "cold_at": 0.0}})
	land.take_changes()
	land.end_day()
	var report: Dictionary = land.take_changes().filter(func(one): return one.do == "morning").back().report
	t.eq([report.burnt, report.rotted], [3, 6], "the oil's food burnt, the raw and hanging food rotted")
	t.eq([the().basket, the().hanging], [{}, {"item": Ages.ROTTEN, "count": 2, "cold_at": 0.0}], "raw and up")
	t.eq([the(oil).basket, the(oil).hanging], [{}, {"item": Ages.BURNT, "count": 3, "cold_at": 0.0}], "in the oil")
	t.eq(the(hanging).hanging, {"item": Ages.ROTTEN, "count": 4, "cold_at": 0.0}, "hanging")
	t.eq(the(burnt).hanging, {"item": Ages.BURNT, "count": 2, "cold_at": 0.0}, "burnt from earlier")
	land.end_day()
	report = land.take_changes().filter(func(one): return one.do == "morning").back().report
	t.eq([report.burnt, report.rotted], [0, 0], "counted once")
	_reset()


func test_take_down_needs_it_empty(t):
	begin()
	carry(SAM, "cut_chips", 1)
	fry(SAM, "put_in")
	t.eq(land.request(SAM, "take_down", {"id": fryer}), Homestead.NOT_EMPTY, "food in the basket")
	fry(SAM, "lower")
	t.eq(land.request(SAM, "take_down", {"id": fryer}), Homestead.NOT_EMPTY, "in the oil")
	_clock(50.0)
	fry(SAM, "lift")
	t.eq(land.request(SAM, "take_down", {"id": fryer}), Homestead.NOT_EMPTY, "hanging")
	fry(SAM, "take")
	t.eq(land.request(SAM, "take_down", {"id": fryer}), "", "")
	t.eq(bar_count(SAM, "fryer"), 1, "the fryer comes back")
	_reset()


func test_a_client_sees_the_same(t):
	begin()
	var copy: Dictionary = land.state.duplicate(true)
	var follow := func():
		for one in land.take_changes():
			Homestead.apply(copy, one)
	four_in()
	follow.call()
	t.eq(copy.builds[fryer], the(), "")
	for at in [30.0, 70.0, 80.0]:
		var host: Dictionary = the().basket
		var client: Dictionary = copy.builds[fryer].basket
		t.eq([Frying.stage(client, at), Frying.cue(client, at), Frying.smokes(client, at), Frying.alarms(copy, [fryer], at)],
			[Frying.stage(host, at), Frying.cue(host, at), Frying.smokes(host, at), Frying.alarms(land.state, [fryer], at)], str(at))
	t.eq(Frying.alarms(copy, [fryer], 80.0).size(), 1, "the alarm's going at 80 s")
	_reset()


func test_a_joiner_hears_the_alarm(t):
	begin()
	var other := set_down_fryer(AT + Vector2i(3, 0))
	land.stand(SAM, SPOT + Vector2(3.0, 0.0))
	four_in(false, SAM, other)
	land.stand(SAM, SPOT)
	four_in(true, JO)
	_clock(51.0)
	t.eq(fry(JO, "lift"), "", "")
	t.eq(fry(JO, "take"), "", "")
	_clock(78.0)
	var joiner: Dictionary = land.state.duplicate(true)
	Ages.set_clock(joiner)
	t.ok(not Frying.alarms(joiner, [fryer, other], Ages.cook_now).is_empty(), "the alarm")
	t.eq(joiner.people[JO].plates.size(), 2, "")
	t.ok(Hot.steams(joiner.people[JO]), "Jo's plates steam")
	_reset()


func test_f_lowers_a_part_basket(t):
	begin()
	t.eq(fry(SAM, "lower"), "", "an empty basket isn't lowered")
	t.eq([the().get("basket", {}), acts()], [{}, 0], "")
	carry(SAM, "cut_chips", 4)
	fry(SAM, "put_in")
	t.eq(next(), "put_in", "")
	t.eq(fry(SAM, "lower"), "", "")
	t.eq([Frying.is_down(the().basket), the().basket.count, the().basket.down_by], [true, 1, SAM], "lowered with 1 in")
	_reset()


func test_old_save_loads(t):
	begin()
	var saved: Dictionary = land.saved()
	saved.state.erase("cook_clock")
	saved.today.erase("burnt")
	saved.today.erase("fried")
	# Plates as they were kept until 0.16.0.
	var day: int = saved.state.day
	saved.state.people[SAM].merge({"plates": ["garden_salad", "hot_chips"], "old_plates": ["garden_salad"], "home_plates": [], "warm": [{"dish": "hot_chips", "cold_at": 110.0}]}, true)
	land = Homestead.new(saved.state, saved.today)
	land.arrive(SAM, Looks.clean({"name": SAM}))
	land.stand(SAM, SPOT)
	land.state.awaits_start = false
	t.eq([land.state.cook_clock, land.today.burnt, land.today.fried], [0.0, 0, []], "")
	t.eq(me().plates, [{"dish": "garden_salad", "day": day - 1}, {"dish": "hot_chips", "day": day, "cold_at": 110.0}], "")
	t.ok(not me().has("old_plates") and not me().has("warm"), "")
	land.end_day()
	var report: Dictionary = land.take_changes().filter(func(one): return one.do == "morning").back().report
	t.eq(report.burnt, 0, "")
	_reset()


func test_bad_asks(t):
	begin()
	var box := put("hotbox", AT + Vector2i(2, 0))
	t.eq(fry(SAM, "put_in", false, box), Homestead.NONSENSE, "not a fryer")
	var unfinished: int = land.state.next_id
	land.change({"do": "build", "id": unfinished, "build": {"what": "fryer", "cell": AT + Vector2i(0, 2), "turn": 0, "left": 1, "by": SAM}})
	carry(SAM, "cut_chips", 1)
	t.eq(fry(SAM, "put_in", false, unfinished), Homestead.NONSENSE, "not finished")
	t.eq(Carry.count(me(), "cut_chips"), 1, "")
	# Wings never need a shake.
	land.set_build(fryer, {"basket": {"food": "wings", "count": 4, "in_by": [SAM], "down_at": 0.0, "down_by": SAM}})
	_clock(30.0)
	var was := acts()
	t.eq(fry(SAM, "shake"), Frying.LIFT_WORDS, "told it's cooking")
	t.eq([the().basket.has("shaken_by"), acts()], [false, was], "wings aren't shaken")
	t.eq(fry(SAM, "wait"), Homestead.NONSENSE, "not a step")
	t.eq(fry(SAM, "put_in", false, 0, 99), Homestead.NONSENSE, "no such slot")
	t.eq(land.request(SAM, "fry", {"id": fryer, "does": "put_in"}), Homestead.NONSENSE, "")
	_reset()


func test_a_nan_now_is_the_hosts(t):
	begin()
	four_in()
	_clock(50.0)
	t.eq(fry(SAM, "lift", false, 0, 0, -1, NAN), "", "")
	t.eq(the().hanging.cold_at, 110.0, "judged at the host's clock")
	_reset()


func test_stale_clicks(t):
	begin()
	four_in()
	_clock(50.0)
	var seen := acts()
	t.eq(fry(SAM, "lift", false, 0, 0, seen), "", "")
	var after := acts()
	t.eq(fry(SAM, "lift", false, 0, 0, seen), "", "my own double-click is quiet")
	t.eq(fry(JO, "lift", false, 0, 0, seen), "Sam got there first.", "")
	t.eq([acts(), land.today.fried.size(), the().hanging.count], [after, 1, 4], "and changes nothing")
	_reset()


func test_burnt_with_no_room(t):
	begin()
	four_in()
	_clock(90.0)
	fry(SAM, "lift")
	fill_bar(SAM)
	fill_pack(SAM)
	var was := acts()
	land.take_changes()
	t.eq(fry(SAM, "take"), land.no_room(), "")
	t.eq([the().hanging.count, acts(), Carry.count(me(), Ages.BURNT)], [4, was, 0], "nothing changed")
	t.eq(land.take_changes(), [], "")
	_reset()


func test_fryer_news(t):
	begin()
	var at := Plot.middle_of(the())
	carry(SAM, "cut_chips", 4)
	var news := func(): return land.take_changes().filter(func(one): return one.do == "fryer")
	news.call()
	fry(SAM, "put_in")
	t.eq(news.call(), [{"do": "fryer", "id": fryer, "did": "put_in", "by": SAM, "at": at, "many": 1}], "")
	fry(SAM, "put_in", true)
	t.eq(news.call()[0].many, 3, "")
	fry(JO, "lower")
	t.eq(news.call(), [{"do": "fryer", "id": fryer, "did": "lower", "by": JO, "at": at, "many": 4}], "")
	_clock(21.0)
	fry(SAM, "shake")
	t.eq(news.call(), [{"do": "fryer", "id": fryer, "did": "shake", "by": SAM, "at": at, "many": 4}], "")
	_clock(50.0)
	fry(SAM, "lift")
	t.eq(news.call(), [{"do": "fryer", "id": fryer, "did": "lift", "by": SAM, "at": at, "many": 4}], "")
	fry(JO, "take")
	t.eq(news.call(), [{"do": "fryer", "id": fryer, "did": "take", "by": JO, "at": at, "many": 2}], "")
	_reset()


func test_a_rename_mid_fry(t):
	begin()
	carry(SAM, "cut_chips", 2)
	carry(JO, "cut_chips", 2)
	fry(JO, "put_in", true)
	fry(SAM, "put_in", true)
	fry(SAM, "lower")
	_clock(21.0)
	var seen := acts()
	fry(SAM, "shake")
	var copy: Dictionary = land.state.duplicate(true)
	land.take_changes()
	land.go_away(SAM)
	land.rename_person(SAM, "Sammy")
	for one in land.take_changes():
		Homestead.apply(copy, one)
	var basket: Dictionary = the().basket
	t.eq([basket.in_by, basket.down_by, basket.shaken_by, the().last_by], [[JO, "Sammy"], "Sammy", "Sammy", "Sammy"], "")
	t.eq(copy.builds[fryer], the(), "every PC renames it")
	t.eq(fry(JO, "shake", false, 0, 0, seen), "Sammy got there first.", "")
	_clock(50.0)
	t.eq(fry(JO, "lift"), "", "")
	t.eq(land.today.fried[0].shaken_by, "Sammy", "")
	_reset()


# A click from a PC whose cook clock is ahead of the host's: the host judges it at its own time, when it's still cooking, so
# the clicker is told so, not nothing.
func test_a_click_ahead_of_the_host_hears_it_is_cooking(t):
	begin()
	four_in(false)
	_clock(19.5)
	var seen := acts()
	t.eq(fry(SAM, "shake", false, 0, 0, seen, 20.5), Frying.SHAKE_WORDS, "still cooking here")
	t.eq(acts(), seen, "nothing done")
	t.ok(not the().basket.has("shaken_by"), "not shaken")
	_clock(21.0)
	t.eq(fry(SAM, "shake"), "", "due now")
	_clock(44.0)
	t.eq(fry(SAM, "lift", false, 0, 0, acts(), 45.5), Frying.LIFT_WORDS, "not cooked yet here")
	t.eq(the().get("hanging", {}).get("count", 0), 0, "not lifted")
	_reset()
