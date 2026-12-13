const CREW := {"Sam": "cook", "Alex": "fire", "Jo": "grower"}
const SAUCE := {"pot": "sauce"}
const MEAT := {"pot": "meat"}
const FOUR_PINE := ["dry_pine", "dry_pine", "dry_pine", "dry_pine"]
const FOUR_GUM := ["dry_gum", "dry_gum", "dry_gum", "dry_gum"]
const SMOKE_LOGS := ["dry_pine", "green_gum", "dry_pine", "green_gum"]


func ready(w: World, player: String) -> Dictionary:
	return w.request(player, "ready", {"phase": w.state.phase})

func everyone_ready(w: World) -> void:
	for player in w.state.players:
		if w.state.players[player].connected:
			ready(w, player)

func prep(evening := 1) -> World:
	var w := World.start(evening, CREW)
	everyone_ready(w)
	return w

func play_to_pause(w: World) -> void:
	w.tick(Tuning.PREP_SECONDS + Tuning.DUSK_SECONDS)

# Dusk ends early once nobody's left to come (R34), so this keeps it going to the last second.
func keep_dusk_going(w: World) -> void:
	w.state.yard.coming.append(Evenings.day(1, 1, 5).vehicles.back().merged({"arrives": 239.0, "number": 99, "col": false, "from_sign": false, "loose": false}, true))

# Straight to dusk, with this long left of it.
func late_dusk(seconds_left: float) -> World:
	var w := prep()
	everyone_ready(w)
	keep_dusk_going(w)
	w.tick(Tuning.DUSK_SECONDS - seconds_left)
	return w

func next_day(w: World) -> void:
	play_to_pause(w)
	everyone_ready(w)

func held(w: World, player: String) -> Dictionary:
	return w.state.crates[w.state.players[player].holding.id]

func potted(w: World, pot := "sauce") -> Dictionary:
	return w.state.crates[w.state.pots[pot].crate]

func crates_of(w: World, kind: String) -> Array:
	return w.state.crates.values().filter(func(c): return c.kind == kind)

func light_fire(w: World, player: String, logs: Array, pot := "sauce") -> void:
	w.request(player, "lay_fire", {"logs": logs, "label": "fire"})
	w.request(player, "light", {"pot": pot, "fire": w.state.rack.back().id})

func hill_in_pot(w: World, logs := FOUR_PINE) -> void:
	w.request("Sam", "pick", {"bed": "hill"})
	w.request("Sam", "load_pot", SAUCE)
	light_fire(w, "Alex", logs)

func refused(t, w: World, player: Variant, action: Variant, args: Variant, why: String, note: String) -> void:
	var before := w.snapshot()
	var answer := w.request(player, action, args)
	t.eq(answer.ok, false, note + " ok")
	t.eq(answer.why, why, note + " why")
	t.eq(w.state, before, note + " state")

func accepted(t, w: World, player: String, action: String, args: Dictionary, note: String) -> void:
	t.eq(w.request(player, action, args), {"ok": true, "why": ""}, note)


# The clock and the days.

func test_everyone_starts_with_a_plan(t):
	var w := World.start(1, CREW)
	t.eq(w.state.phase, "pause", "phase"); t.eq(w.state.day, 1, "day")
	w.tick(500.0)
	t.eq(w.state.phase, "pause", "no timer"); t.near(w.state.clock, 0.0, "clock"); t.near(w.state.now, 0.0, "now")
	t.eq(w.state.board, ["parmy", "roll"], "default board")
	accepted(t, w, "Sam", "set_board", {"dishes": ["salad", "parmy"]}, "board in the pause")
	t.eq(w.state.board, ["salad", "parmy"], "new board")
	t.eq(w.state.money, 40, "money"); t.eq(crates_of(w, "pickle").size(), 1, "pickle at the start")
	t.eq(crates_of(w, "beef").size(), 0, "goods come when the pause ends")

func test_day_runs_on_the_clock(t):
	var w := prep()
	t.eq(w.state.phase, "prep", "prep")
	w.tick(149.0)
	t.eq(w.state.phase, "prep", "still prep")
	w.tick(1.0)
	t.eq(w.state.phase, "dusk", "dusk"); t.near(w.state.clock, 0.0, "clock restarts")
	keep_dusk_going(w)
	w.tick(240.0)
	t.eq(w.state.phase, "pause", "pause"); t.eq(w.state.day, 2, "day about to start")
	w.tick(1000.0)
	t.eq(w.state.phase, "pause", "waits"); t.near(w.state.clock, 0.0, "stopped"); t.near(w.state.now, 390.0, "now")
	var old_ids: Array = w.state.crates.keys()
	ready(w, "Sam"); ready(w, "Alex")
	t.eq(w.state.phase, "pause", "Jo isn't ready")
	ready(w, "Jo")
	t.eq(w.state.phase, "prep", "everyone is")
	var fresh := []
	for id in w.state.crates:
		if not old_ids.has(id):
			fresh.append(w.state.crates[id].kind)
	fresh.sort()
	t.eq(fresh, ["beef", "bread", "bread", "cheese", "chicken"], "day 2 goods")

func test_everyone_ready_in_prep_starts_dusk(t):
	var w := prep()
	t.eq(w.state.players.Sam.ready, false, "ready resets")
	w.tick(20.0)
	ready(w, "Sam"); ready(w, "Alex")
	t.eq(w.state.phase, "prep", "one to go")
	ready(w, "Jo")
	t.eq(w.state.phase, "dusk", "dusk at once"); t.near(w.state.clock, 0.0, "clock")

func test_only_connected_players_hold_things_up(t):
	var w := World.start(1, CREW)
	w.set_connected("Jo", false)
	ready(w, "Sam"); ready(w, "Alex")
	t.eq(w.state.phase, "prep", "Jo is away")
	ready(w, "Sam")
	w.set_connected("Alex", false)
	w.tick(0.1)
	t.eq(w.state.phase, "dusk", "the last one waited on drops out")
	var empty := World.start(1, CREW)
	for player in empty.state.players:
		empty.set_connected(player, false)
	empty.tick(1.0)
	t.eq(empty.state.phase, "pause", "nobody here, nothing starts")

func test_small_ticks_and_big_ticks_agree(t):
	var big := prep()
	var small := prep()
	for w: World in [big, small]:
		hill_in_pot(w)
		w.request("Sam", "stir", SAUCE)
	big.tick(160.0)
	for i in 1600:
		small.tick(0.1)
	t.eq(small.state.phase, "dusk", "small ticks reach dusk on time"); t.eq(big.state.phase, "dusk", "big")
	for key in ["kg", "sweet", "sharp", "bitter"]:
		t.near(potted(small)[key], potted(big)[key], key)

func test_the_evening_ends_after_day_three(t):
	var w := prep()
	next_day(w); next_day(w)
	t.eq(w.state.day, 3, "day 3"); t.eq(w.state.over, false, "not yet")
	play_to_pause(w)
	t.eq(w.state.over, true, "over"); t.eq(w.state.phase, "pause", "pause"); t.eq(w.state.day, 4, "day about to start")
	refused(t, w, "Sam", "ready", {"phase": "pause"}, "That's the evening done.", "ready")
	everyone_ready(w)
	w.tick(10.0)
	t.eq(w.state.phase, "pause", "no day 4")
	refused(t, w, "Sam", "pick", {"bed": "creek"}, "That's the evening done.", "pick")
	w.state.last_day = 4
	w.state.over = false
	everyone_ready(w)
	t.eq(w.state.phase, "prep", "carries on"); t.eq(crates_of(w, "beef").size(), 2, "day 4 goods")
	play_to_pause(w)
	t.eq(w.state.over, true, "over again")


# Beds and spoilage.

func test_picking_stops_ripening(t):
	var w := prep()
	accepted(t, w, "Jo", "pick", {"bed": "hill"}, "pick")
	var id: int = w.state.players.Jo.holding.id
	t.near(w.state.crates[id].sweet, 9.0, "ripeness 2")
	w.request("Jo", "put", {"spot": "shelf"})
	next_day(w)
	t.near(w.state.crates[id].sweet, 9.0, "same on day 2")
	play_to_pause(w)
	t.ok(w.state.crates.has(id), "lasts until the pause ends")
	everyone_ready(w)
	t.eq(w.state.crates.has(id), false, "gone on day 3")

func test_beds_ripen_until_picked_and_run_out(t):
	var w := prep()
	w.request("Jo", "pick", {"bed": "hill"}); w.request("Jo", "put", {"spot": "ground"})
	next_day(w)
	w.request("Jo", "pick", {"bed": "hill"})
	t.near(held(w, "Jo").sweet, 10.0, "hill ripeness 3 on day 2")
	w.request("Alex", "pick", {"bed": "creek"})
	t.near(held(w, "Alex").sweet, 9.0, "creek ripeness 2 on day 2"); t.near(held(w, "Alex").kg, 8.0, "creek kg")
	refused(t, w, "Sam", "pick", {"bed": "hill"}, "There's nothing left to pick there.", "hill had two")
	t.eq(w.state.beds.creek.crates, 3, "creek had four")

func test_second_evening_swaps_the_beds(t):
	var w := prep(2)
	w.request("Jo", "pick", {"bed": "hill"}); w.request("Sam", "pick", {"bed": "creek"})
	t.near(held(w, "Jo").sweet, 6.0, "hill is the day"); t.near(held(w, "Sam").sweet, 9.0, "creek is the day plus one")
	next_day(w)
	t.eq(w.state.beds.hill.ripeness, 2, "hill day 2"); t.eq(w.state.beds.creek.ripeness, 3, "creek day 2")

func test_old_food_goes_but_pickle_wood_and_planks_stay(t):
	var w := prep()
	var first_beef: int = crates_of(w, "beef")[0].id
	next_day(w)
	t.eq(crates_of(w, "beef").size(), 2, "yesterday's beef is still good")
	t.eq(w.state.wood, {"dry_gum": 24, "dry_pine": 16, "green_gum": 8, "planks": 16}, "wood adds up")
	next_day(w)
	t.eq(w.state.crates.has(first_beef), false, "two days is enough")
	t.eq(crates_of(w, "beef").size(), 2, "beef on day 3"); t.eq(crates_of(w, "bread").size(), 4, "bread on day 3")
	t.eq(crates_of(w, "pickle").size(), 1, "pickle keeps")

func test_food_thrown_out_leaves_hands_and_pot_empty(t):
	var w := prep()
	w.request("Sam", "pick", {"bed": "hill"}); w.request("Sam", "load_pot", SAUCE)
	w.request("Sam", "lid", {"pot": "sauce", "on": true})
	w.request("Jo", "pick", {"bed": "creek"})
	next_day(w)
	t.ok(w.state.pots.sauce.crate != null, "still in the pot on day 2"); t.ok(w.state.players.Jo.holding != null, "still held")
	next_day(w)
	t.eq(w.state.pots.sauce.crate, null, "pot"); t.eq(w.state.pots.sauce.lid, false, "lid"); t.eq(w.state.players.Jo.holding, null, "hands")


# Carrying.

func test_two_people_one_crate(t):
	var w := prep()
	var id: int = crates_of(w, "beef")[0].id
	t.eq(w.state.crates[id].where, "road", "starts at the roadside")
	accepted(t, w, "Sam", "take", {"crate": id}, "first")
	refused(t, w, "Alex", "take", {"crate": id}, "Sam's got that one.", "second")
	t.eq(crates_of(w, "beef").size(), 1, "one crate")
	t.eq(w.state.crates[id].where, "held:Sam", "where"); t.eq(w.state.players.Sam.holding, {"what": "crate", "id": id}, "Sam's hands")
	t.eq(w.state.players.Alex.holding, null, "Alex's hands")

func test_crates_move_between_road_shelf_and_ground(t):
	var w := prep()
	var id: int = crates_of(w, "bread")[0].id
	for spot in ["shelf", "ground"]:
		accepted(t, w, "Sam", "take", {"crate": id}, "take")
		accepted(t, w, "Sam", "put", {"spot": spot}, "put")
		t.eq(w.state.crates[id].where, spot, spot); t.eq(w.state.players.Sam.holding, null, "hands free")
	accepted(t, w, "Alex", "take", {"crate": id}, "take from the ground")
	refused(t, w, "Alex", "put", {"spot": "held:Sam"}, "You can't put it there.", "odd spot")
	refused(t, w, "Sam", "put", {"spot": "shelf"}, "You're not carrying a crate.", "empty hands")

func test_take_says_why_not(t):
	var w := prep()
	var beef: int = crates_of(w, "beef")[0].id
	var bread: int = crates_of(w, "bread")[0].id
	w.request("Sam", "take", {"crate": beef})
	refused(t, w, "Sam", "take", {"crate": bread}, "Your hands are full.", "full hands")
	refused(t, w, "Sam", "take", {"crate": beef}, "You've already got that one.", "own crate")
	w.request("Sam", "load_pot", MEAT)
	refused(t, w, "Alex", "take", {"crate": beef}, "That one's in the pot.", "in the pot")
	refused(t, w, "Alex", "take", {"crate": 9999}, "There's none of that one left.", "no such crate")
	w.state.crates[bread].portions = 0
	refused(t, w, "Alex", "take", {"crate": bread}, "There's none of that one left.", "used up")


# The pot.

func test_pot_cooks_with_the_lit_fire(t):
	var w := prep()
	hill_in_pot(w)
	for i in 3:
		accepted(t, w, "Sam", "stir", SAUCE, "stir")
		w.tick(10.0)
	t.near(potted(w).kg, 2.0, "kg"); t.near(potted(w).bitter, 0.0, "bitter"); t.near(potted(w).sharp, 10.0, "sharp")
	t.eq(potted(w).cooked, true, "cooked")

func test_unstirred_flame_burns(t):
	var w := prep()
	hill_in_pot(w)
	for i in 300:
		w.tick(0.1)
	t.near(potted(w).bitter, 1.5, "bitter"); t.near(potted(w).kg, 2.0, "kg")

func test_one_stir_lasts_ten_seconds(t):
	var w := prep()
	hill_in_pot(w)
	w.request("Sam", "stir", SAUCE)
	w.tick(15.0)
	t.near(potted(w).bitter, 0.25, "five seconds unstirred")

func test_lid_stops_the_cooking_but_heats(t):
	var w := prep()
	hill_in_pot(w, SMOKE_LOGS)
	accepted(t, w, "Sam", "lid", {"pot": "sauce", "on": true}, "lid on")
	w.tick(10.0)
	t.near(potted(w).kg, 4.0, "kg"); t.near(potted(w).bitter, 0.0, "bitter")
	accepted(t, w, "Sam", "lid", {"pot": "sauce", "on": false}, "lid off")
	w.tick(40.0)
	t.near(potted(w).kg, 3.0, "kg after"); t.near(potted(w).bitter, 0.0, "tomatoes take no smoke")

func test_a_crate_is_hot_after_ten_lit_seconds(t):
	var w := prep()
	hill_in_pot(w)
	for i in 100:
		w.tick(0.1)
	accepted(t, w, "Sam", "pull_pot", SAUCE, "pull")
	var sauce := held(w, "Sam")
	t.near(sauce.hot_until, w.state.now + 120.0, "hot for two minutes")
	t.eq(sauce.where, "held:Sam", "in hand"); t.eq(w.state.pots.sauce.crate, null, "pot empty")
	var quick := prep()
	hill_in_pot(quick)
	quick.tick(9.0)
	quick.request("Sam", "pull_pot", SAUCE)
	t.near(held(quick, "Sam").hot_until, 0.0, "nine seconds isn't enough")

func test_time_without_a_fire_does_not_heat(t):
	var w := prep()
	w.request("Sam", "pick", {"bed": "hill"}); w.request("Sam", "load_pot", SAUCE)
	w.tick(30.0)
	t.near(potted(w).kg, 4.0, "no fire, no boiling"); t.eq(potted(w).cooked, false, "raw")
	light_fire(w, "Alex", FOUR_GUM)
	w.tick(5.0)
	w.request("Sam", "pull_pot", SAUCE)
	t.near(held(w, "Sam").hot_until, 0.0, "only five lit seconds")

func test_reheating_under_the_lid(t):
	var w := prep()
	hill_in_pot(w)
	w.tick(10.0)
	w.request("Sam", "pull_pot", SAUCE); w.tick(130.0)
	t.ok(held(w, "Sam").hot_until < w.state.now, "gone cold")
	accepted(t, w, "Sam", "load_pot", SAUCE, "back in")
	var before: Dictionary = potted(w).duplicate(true)
	w.request("Sam", "lid", {"pot": "sauce", "on": true})
	w.request("Alex", "feed", {"pot": "sauce", "log": "dry_pine"})
	w.tick(10.0)
	accepted(t, w, "Sam", "pull_pot", SAUCE, "out again")
	t.near(held(w, "Sam").hot_until, w.state.now + 120.0, "hot again")
	t.near(held(w, "Sam").kg, before.kg, "kg kept"); t.near(held(w, "Sam").bitter, before.bitter, "bitter kept")
	t.eq(w.state.pots.sauce.lid, false, "lid comes off with the crate")

func test_heating_starts_again_for_each_load(t):
	var w := prep()
	hill_in_pot(w)
	w.tick(8.0)
	w.request("Sam", "pull_pot", SAUCE); w.request("Sam", "load_pot", SAUCE)
	w.tick(8.0)
	w.request("Sam", "pull_pot", SAUCE)
	t.near(held(w, "Sam").hot_until, 0.0, "eight and eight isn't sixteen")

func raw_beef_in_pot(w: World) -> void:
	w.request("Sam", "take", {"crate": crates_of(w, "beef")[0].id}); w.request("Sam", "load_pot", MEAT)

func burn_for(w: World, log: String, seconds: float) -> void:
	w.request("Alex", "feed", {"pot": "meat", "log": log})
	w.state.pots.meat.fire.seconds_left = seconds
	w.tick(seconds)

func test_food_cools_over_a_dead_fire(t):
	var w := prep()
	raw_beef_in_pot(w)
	burn_for(w, "dry_gum", 20.0)
	t.eq(w.state.pots.meat.fire.heat, "", "fire's out"); t.near(potted(w, "meat").hot_until, 140.0, "hot in the pot")
	w.tick(30.0)
	w.request("Sam", "pull_pot", MEAT)
	t.near(held(w, "Sam").hot_until, 140.0, "pulling adds no time")
	w.request("Sam", "load_pot", MEAT)
	w.tick(91.0)
	w.request("Sam", "pull_pot", MEAT)
	t.ok(held(w, "Sam").hot_until < w.state.now, "cold after two minutes over a dead fire")

func test_a_fire_going_out_starts_the_heating_again(t):
	var w := prep()
	raw_beef_in_pot(w)
	burn_for(w, "dry_gum", 6.0)
	w.tick(5.0)
	burn_for(w, "dry_gum", 6.0)
	t.near(potted(w, "meat").hot_until, 0.0, "six and six with a gap")
	var swapped := prep()
	raw_beef_in_pot(swapped)
	swapped.request("Alex", "feed", {"pot": "meat", "log": "dry_gum"}); swapped.tick(6.0)
	swapped.request("Alex", "feed", {"pot": "meat", "log": "dry_pine"}); swapped.tick(6.0)
	t.near(potted(swapped, "meat").hot_until, 132.0, "one fire taking over from another isn't a gap")

func test_only_the_burning_part_of_a_step_keeps_food_hot(t):
	var w := prep()
	raw_beef_in_pot(w)
	w.request("Alex", "feed", {"pot": "meat", "log": "dry_gum"})
	w.tick(0.1)
	w.tick(50.0)
	t.near(potted(w, "meat").hot_until, 165.0, "45 seconds of fire, then two minutes")

func test_pot_refusals(t):
	var w := prep()
	refused(t, w, "Sam", "load_pot", SAUCE, "You're not carrying a crate.", "load nothing")
	refused(t, w, "Sam", "pull_pot", SAUCE, "The pot's empty.", "pull nothing")
	refused(t, w, "Sam", "stir", SAUCE, "The pot's empty.", "stir nothing")
	refused(t, w, "Sam", "lid", {"pot": "sauce", "on": true}, "The pot's empty.", "cover nothing")
	w.request("Sam", "pick", {"bed": "hill"}); w.request("Sam", "load_pot", SAUCE)
	refused(t, w, "Sam", "stir", SAUCE, "There's no fire under the pot.", "stir with no fire")
	refused(t, w, "Sam", "lid", {"pot": "sauce", "on": false}, "The lid's already off.", "already off")
	light_fire(w, "Alex", FOUR_PINE)
	w.request("Sam", "lid", {"pot": "sauce", "on": true})
	refused(t, w, "Sam", "stir", SAUCE, "Take the lid off first.", "stir through the lid")
	refused(t, w, "Jo", "lid", {"pot": "sauce", "on": true}, "The lid's already on.", "already on")
	w.request("Jo", "pick", {"bed": "creek"})
	refused(t, w, "Jo", "load_pot", SAUCE, "There's already something in the pot.", "pot full")
	refused(t, w, "Jo", "pull_pot", SAUCE, "Your hands are full.", "pull with full hands")

func test_each_pot_takes_its_own_food(t):
	for kind in ["chicken", "cheese", "bread", "pickle"]:
		var w := prep()
		accepted(t, w, "Sam", "take", {"crate": crates_of(w, kind)[0].id}, "take " + kind)
		for pot in [SAUCE, MEAT]:
			refused(t, w, "Sam", "load_pot", pot, "That doesn't go in a pot.", kind)
	var w := prep()
	w.request("Jo", "pick", {"bed": "hill"}); w.request("Alex", "take", {"crate": crates_of(w, "beef")[0].id})
	refused(t, w, "Jo", "load_pot", MEAT, "Tomatoes go in the sauce pot.", "tomato in the meat pot")
	refused(t, w, "Alex", "load_pot", SAUCE, "Beef goes in the meat pot.", "beef in the sauce pot")
	accepted(t, w, "Jo", "load_pot", SAUCE, "tomato"); accepted(t, w, "Alex", "load_pot", MEAT, "beef")
	w.request("Alex", "feed", {"pot": "meat", "log": "dry_pine"}); w.tick(10.0)
	accepted(t, w, "Sam", "pull_pot", MEAT, "anyone may use either")
	t.eq(held(w, "Sam").cooked, true, "beef is cooked")
	accepted(t, w, "Sam", "load_pot", MEAT, "cooked beef goes back in")

func test_two_pots_cook_apart(t):
	var w := prep()
	hill_in_pot(w)
	w.request("Alex", "take", {"crate": crates_of(w, "beef")[0].id}); w.request("Alex", "load_pot", MEAT)
	light_fire(w, "Alex", SMOKE_LOGS, "meat")
	w.request("Sam", "lid", {"pot": "sauce", "on": true})
	w.tick(20.0)
	t.near(potted(w).kg, 4.0, "sauce is covered"); t.near(potted(w, "meat").kg, 3.5, "meat isn't"); t.near(potted(w, "meat").smoke_bitter, 1.0, "and smokes")
	t.near(potted(w).bitter, 0.0, "no smoke in the sauce"); t.near(potted(w).hot_until, 140.0, "both are hot"); t.near(potted(w, "meat").hot_until, 140.0, "both")
	w.request("Jo", "feed", {"pot": "meat", "log": "dry_gum"})
	t.eq(w.state.pots.meat.fire.heat, "coals", "one fire changes"); t.eq(w.state.pots.sauce.fire.heat, "flame", "the other doesn't")
	w.request("Sam", "lid", {"pot": "sauce", "on": false}); w.request("Sam", "stir", SAUCE)
	w.take_events(); w.tick(50.0)
	t.eq(w.take_events().map(func(e): return [e.type, e.pot]), [["fire_out", "meat"]], "which fire went out")
	t.ok(w.state.pots.sauce.fire.seconds_left > 0.0, "sauce still has its fire")
	w.request("Alex", "pull_pot", MEAT)
	t.eq(w.state.pots.meat.crate, null, "meat's out"); t.ok(w.state.pots.sauce.crate != null, "sauce isn't")

# Sam picks from the creek and chops it, then it goes on a lit fire.
func chopped_in_pot(style: String, logs := FOUR_PINE) -> World:
	var w := prep()
	w.request("Sam", "pick", {"bed": "creek"})
	if style != "":
		w.request("Sam", "chop", {"style": style})
	w.request("Sam", "load_pot", SAUCE)
	light_fire(w, "Alex", logs)
	return w

func test_fine_boils_twice_as_fast(t):
	var fine := chopped_in_pot("fine", FOUR_GUM)
	fine.tick(25.0)
	t.near(potted(fine).kg, 6.0, "2 kg in 25 s of coals"); t.near(potted(fine).sharp, 12.0, "sharp goes with it")
	for style in ["", "chunky"]:
		var w := chopped_in_pot(style, FOUR_GUM)
		w.tick(25.0)
		t.near(potted(w).kg, 7.0, "1 kg, %s" % style)

func test_fine_burns_twice_as_fast(t):
	for style in {"": 1.0, "chunky": 1.0, "fine": 2.0}:
		var speed: float = {"": 1.0, "chunky": 1.0, "fine": 2.0}[style]
		var burning := chopped_in_pot(style)
		burning.tick(20.0)
		t.near(potted(burning).bitter, speed, "burnt, " + style)
		var smoking := chopped_in_pot(style, SMOKE_LOGS)
		smoking.tick(20.0)
		t.near(potted(smoking).kg, 8.0 - 0.5 * speed, "boiled on smoke, " + style); t.near(potted(smoking).bitter, 0.0, "no smoke in it, " + style)
		var stirred := chopped_in_pot(style)
		stirred.request("Sam", "stir", SAUCE)
		stirred.tick(10.0)
		t.near(potted(stirred).bitter, 0.0, "a stir still lasts 10 s, " + style)

func test_chunky_stays_hot_for_four_minutes(t):
	var hot := {"": 120.0, "fine": 120.0, "chunky": 240.0}
	for style in hot:
		var w := chopped_in_pot(style, FOUR_GUM)
		w.tick(10.0)
		w.request("Sam", "pull_pot", SAUCE)
		t.near(held(w, "Sam").hot_until - w.state.now, hot[style], "hot, " + style)

func test_chop_refusals(t):
	var w := prep()
	refused(t, w, "Sam", "chop", {"style": "fine"}, "You're not carrying a crate.", "empty hands")
	w.request("Sam", "take", {"crate": crates_of(w, "beef")[0].id})
	refused(t, w, "Sam", "chop", {"style": "fine"}, "Only tomatoes need chopping.", "beef")
	w.request("Sam", "put", {"spot": "shelf"})
	w.request("Sam", "pick", {"bed": "hill"})
	refused(t, w, "Sam", "chop", {"style": "diced"}, "Chop it fine or chunky.", "no such style")
	refused(t, w, "Sam", "chop", {}, World.NONSENSE, "no style")
	accepted(t, w, "Sam", "chop", {"style": "chunky"}, "chunky")
	t.eq(held(w, "Sam").cut, "chunky", "cut")
	refused(t, w, "Sam", "chop", {"style": "fine"}, "That one's already chopped.", "once per crate")
	w.request("Alex", "pick", {"bed": "hill"})
	w.request("Alex", "load_pot", SAUCE)
	light_fire(w, "Jo", FOUR_PINE)
	w.tick(1.0)
	w.request("Alex", "pull_pot", SAUCE)
	refused(t, w, "Alex", "chop", {"style": "fine"}, "That one's already been in the pot.", "cooked")

func test_whoever_chops_gets_credit(t):
	var w := prep()
	w.request("Sam", "pick", {"bed": "creek"})
	var id: int = held(w, "Sam").id
	w.request("Sam", "put", {"spot": "shelf"})
	w.request("Alex", "take", {"crate": id})
	w.request("Alex", "chop", {"style": "fine"})
	t.eq(w.state.crates[id].by, ["Sam", "Alex"], "picked and chopped")
	t.ok(not w.view_for_players().crates[id].has("by"), "but players aren't told")
	t.eq(w.view_for_players().crates[id].cut, "fine", "anyone can see the cut")

func test_chopping_is_for_prep_and_dusk(t):
	var w := World.start(1, CREW)
	t.eq(w.request("Sam", "chop", {"style": "fine"}).why, "Nothing moves until everyone's ready.", "pause")
	var dusk := late_dusk(100.0)
	dusk.request("Sam", "pick", {"bed": "hill"})
	accepted(t, dusk, "Sam", "chop", {"style": "fine"}, "dusk")

func test_there_are_only_two_pots(t):
	var w := prep()
	w.request("Jo", "pick", {"bed": "hill"})
	var tries := {"load_pot": {}, "pull_pot": {}, "lid": {"on": true}, "stir": {}, "light": {"fire": 1}, "feed": {"log": "dry_gum"}}
	for action in tries:
		refused(t, w, "Jo", action, tries[action], "That didn't make sense. Give it another go.", action + " with no pot")
		refused(t, w, "Jo", action, tries[action].merged({"pot": "soup"}), "There's no pot there.", action + " on a third pot")

func test_the_pot_says_when_meat_is_smoky_enough(t):
	var w := prep()
	w.state.wood.green_gum = 8
	raw_beef_in_pot(w)
	light_fire(w, "Alex", SMOKE_LOGS, "meat")
	t.eq(w.view_for_players().pots.meat.says, "", "raw")
	w.tick(79.0)
	t.eq(w.view_for_players().pots.meat.says, "", "a second short")
	w.tick(1.0)
	t.eq(w.view_for_players().pots.meat.says, "Smoky enough.", "80 s on smoke")
	var meat := potted(w, "meat")
	t.eq(Food.words(meat), "quite savoury, quite rich, a bit bitter", "taste words are the same as ever")
	meat.hot_until = w.state.now + 60.0
	t.eq(Food.judge("roll", [meat, Food.make("bread"), Food.make("tomato", "hill", 3).merged({"kg": 2.0, "cooked": true, "sweet": 10.0}, true)], null, "smoky", w.state.now).result, "hit", "and it's true")
	w.request("Sam", "pull_pot", MEAT)
	t.eq(w.state.pots.meat.says, "", "an empty pot says nothing")
	w.request("Sam", "load_pot", MEAT)
	t.eq(w.state.pots.meat.says, "Smoky enough.", "back in for a reheat")

func test_only_smoked_meat_is_smoky_enough(t):
	var w := prep()
	raw_beef_in_pot(w)
	light_fire(w, "Alex", FOUR_PINE, "meat")
	w.tick(80.0)
	t.eq(potted(w, "meat").cooked, true, "cooked"); t.near(potted(w, "meat").kg, 2.0, "right through")
	t.eq(w.state.pots.meat.says, "", "flame-cooked isn't smoky, and meat isn't stirred")
	var sauce := prep()
	hill_in_pot(sauce, SMOKE_LOGS)
	sauce.tick(150.0)
	t.eq(sauce.state.pots.sauce.says, "Boiled right down.", "sauce never says it's smoky")

const CATCHING := "Catching on the bottom. Give it a stir."

func test_sauce_says_when_it_has_boiled_down(t):
	var w := prep()
	hill_in_pot(w, FOUR_GUM)
	w.tick(49.0)
	t.eq(w.view_for_players().pots.sauce.says, "", "nearly")
	w.tick(1.0)
	t.eq(w.view_for_players().pots.sauce.says, "Boiled right down.", "2 kg")
	w.tick(100.0)
	t.eq(w.state.pots.sauce.fire.heat, "", "fire's out"); t.eq(w.state.pots.sauce.says, "Boiled right down.", "still is")
	w.request("Sam", "pull_pot", SAUCE)
	t.eq(w.state.pots.sauce.says, "", "empty")
	w.request("Sam", "load_pot", SAUCE)
	t.eq(w.state.pots.sauce.says, "Boiled right down.", "back in")

func test_sauce_says_when_it_is_catching(t):
	var w := prep()
	hill_in_pot(w)
	accepted(t, w, "Sam", "stir", SAUCE, "stir")
	w.tick(9.75)
	t.eq(w.state.pots.sauce.says, "", "stirred less than 10 s ago")
	w.tick(0.25)
	t.eq(w.view_for_players().pots.sauce.says, CATCHING, "10 s"); t.near(potted(w).sweet, 9.0, "and no Sweet lost yet")
	w.tick(30.0)
	t.near(potted(w).kg, 2.0, "boiled down"); t.eq(w.state.pots.sauce.says, CATCHING, "that comes first")
	w.request("Sam", "stir", SAUCE)
	t.eq(w.state.pots.sauce.says, "Boiled right down.", "a stir settles it")
	w.tick(10.0)
	w.request("Sam", "lid", {"pot": "sauce", "on": true})
	t.eq(w.state.pots.sauce.says, "Boiled right down.", "so does the lid")
	w.request("Sam", "lid", {"pot": "sauce", "on": false})
	t.eq(w.state.pots.sauce.says, CATCHING, "until it comes off")
	w.request("Alex", "feed", {"pot": "sauce", "log": "dry_gum"})
	t.eq(w.state.pots.sauce.says, "Boiled right down.", "coals don't catch")

func test_catching_shows_before_any_sweet_is_lost(t):
	for style in ["", "fine", "chunky"]:
		var w := chopped_in_pot(style)
		var sweet: float = potted(w).sweet
		var seen_at := -1.0
		for i in 80:
			if seen_at < 0.0 and w.state.pots.sauce.says == CATCHING:
				seen_at = potted(w).sweet
			w.tick(0.25)
		t.near(seen_at, sweet, "never stirred, " + style)
		t.ok(potted(w).sweet < sweet, "and it does burn, " + style)

func test_sauce_is_too_wet_to_take_the_smoke(t):
	var too_wet := "Too wet to take the smoke."
	var w := prep()
	hill_in_pot(w, SMOKE_LOGS)
	t.eq(w.view_for_players().pots.sauce.says, too_wet, "raw")
	w.tick(79.0)
	t.eq(w.view_for_players().pots.sauce.says, too_wet, "part-boiled")
	w.tick(1.0)
	t.eq(w.view_for_players().pots.sauce.says, "Boiled right down.", "boiled down"); t.near(potted(w).bitter, 0.0, "no smoke in it")
	var swapped := prep()
	hill_in_pot(swapped, SMOKE_LOGS)
	swapped.request("Alex", "feed", {"pot": "sauce", "log": "dry_gum"})
	t.eq(swapped.state.pots.sauce.says, "", "coals")
	swapped.request("Alex", "feed", {"pot": "sauce", "log": "dry_pine"})
	t.eq(swapped.state.pots.sauce.says, CATCHING, "flame")
	swapped.request("Alex", "feed", {"pot": "sauce", "log": "green_gum"})
	t.eq(swapped.state.pots.sauce.says, too_wet, "back on smoke")
	swapped.state.pots.sauce.fire.seconds_left = 1.0
	swapped.tick(2.0)
	t.eq(swapped.state.pots.sauce.says, "", "fire's out")

func test_the_fire_going_out_stops_it_catching(t):
	var w := prep()
	hill_in_pot(w)
	w.tick(20.0)
	t.eq(w.state.pots.sauce.says, CATCHING, "on a flame")
	w.state.pots.sauce.fire.seconds_left = 1.0
	w.tick(2.0)
	t.eq(w.state.pots.sauce.says, "", "out")


# Wood and fire.

func test_wrong_logs(t):
	var w := prep()
	var wood: Dictionary = w.state.wood.duplicate()
	refused(t, w, "Alex", "lay_fire", {"logs": ["dry_gum", "dry_gum", "dry_gum"], "label": "slow"}, "A laid fire takes four logs.", "three gum")
	var mixed := "Those won't burn together. Use four dry gum, four dry pine, or two dry pine and two green gum."
	refused(t, w, "Alex", "lay_fire", {"logs": ["dry_gum", "dry_gum", "dry_pine", "dry_pine"], "label": "x"}, mixed, "odd mix")
	refused(t, w, "Alex", "lay_fire", {"logs": ["planks", "planks", "planks", "planks"], "label": "x"}, mixed, "planks")
	refused(t, w, "Alex", "lay_fire", {"logs": [1, null, {}, []], "label": "x"}, mixed, "not logs")
	refused(t, w, "Alex", "lay_fire", {"logs": FOUR_GUM, "label": "x".repeat(25)}, "Keep the label to 24 letters.", "long label")
	t.eq(w.state.wood, wood, "wood untouched"); t.eq(w.state.rack, [], "rack empty")
	w.state.wood.dry_gum = 3
	refused(t, w, "Alex", "lay_fire", {"logs": FOUR_GUM, "label": "slow"}, "There isn't enough dry gum left.", "short of wood")

func test_laid_fires_burn_their_time(t):
	for laid in [[FOUR_GUM, "coals", 120.0], [FOUR_PINE, "flame", 90.0], [SMOKE_LOGS, "smoke", 160.0]]:
		var w := prep()
		accepted(t, w, "Alex", "lay_fire", {"logs": laid[0], "label": " For Sam "}, "lay")
		var bundle: Dictionary = w.state.rack[0]
		t.eq(bundle.heat, laid[1], "heat"); t.eq(bundle.label, "For Sam", "label")
		t.eq(w.state.pots.sauce.fire.heat, "", "not lit yet")
		accepted(t, w, "Sam", "light", {"pot": "sauce", "fire": bundle.id}, "light")
		t.eq(w.state.pots.sauce.fire.heat, laid[1], "lit"); t.near(w.state.pots.sauce.fire.seconds_left, laid[2], "time"); t.eq(w.state.rack, [], "off the rack")
		refused(t, w, "Jo", "light", {"pot": "sauce", "fire": bundle.id}, "That fire isn't on the rack.", "twice")
	var after := prep()
	light_fire(after, "Alex", SMOKE_LOGS)
	t.eq(after.state.wood, {"dry_gum": 12, "dry_pine": 6, "green_gum": 2, "planks": 8}, "wood used")

func test_everyday_fire(t):
	for log in {"dry_gum": "coals", "dry_pine": "flame", "green_gum": "smoke"}:
		var w := prep()
		accepted(t, w, "Alex", "feed", {"pot": "sauce", "log": log}, "feed")
		t.eq(w.state.pots.sauce.fire.heat, {"dry_gum": "coals", "dry_pine": "flame", "green_gum": "smoke"}[log], log)
		t.near(w.state.pots.sauce.fire.seconds_left, 45.0, "one log")
	var w := prep()
	refused(t, w, "Alex", "feed", {"pot": "sauce", "log": "planks"}, "That won't burn.", "planks")
	w.state.wood.dry_gum = 0
	refused(t, w, "Alex", "feed", {"pot": "sauce", "log": "dry_gum"}, "There isn't enough dry gum left.", "none left")

func test_same_heat_adds_time_and_different_heat_takes_over(t):
	var w := prep()
	w.state.wood.dry_gum = 20
	light_fire(w, "Alex", FOUR_GUM)
	w.tick(20.0)
	w.request("Alex", "feed", {"pot": "sauce", "log": "dry_gum"})
	t.near(w.state.pots.sauce.fire.seconds_left, 145.0, "fed the same")
	light_fire(w, "Alex", FOUR_GUM)
	t.near(w.state.pots.sauce.fire.seconds_left, 265.0, "lit the same")
	w.request("Jo", "feed", {"pot": "sauce", "log": "dry_pine"})
	t.eq(w.state.pots.sauce.fire.heat, "flame", "fed different"); t.near(w.state.pots.sauce.fire.seconds_left, 45.0, "old time lost")
	t.eq(w.state.pots.sauce.fire.by, ["Jo"], "Jo's fire now")
	light_fire(w, "Alex", SMOKE_LOGS)
	t.eq(w.state.pots.sauce.fire.heat, "smoke", "lit different"); t.near(w.state.pots.sauce.fire.seconds_left, 160.0, "fresh time")

func test_fire_dies(t):
	var w := prep()
	w.request("Sam", "pick", {"bed": "creek"}); w.request("Sam", "load_pot", SAUCE)
	w.request("Alex", "feed", {"pot": "sauce", "log": "dry_pine"})
	w.tick(44.9)
	t.eq(w.take_events(), [], "still burning")
	w.tick(0.2)
	var events := w.take_events()
	t.eq(events.size(), 1, "one event"); t.eq(events[0].type, "fire_out", "fire_out"); t.eq(typeof(events[0].id), TYPE_INT, "id")
	t.eq(w.take_events(), [], "taken once")
	t.eq(w.state.pots.sauce.fire.heat, "", "out"); t.near(potted(w).kg, 5.0, "cooked for 45 s")
	w.tick(60.0)
	t.near(potted(w).kg, 5.0, "no more cooking"); t.eq(w.take_events(), [], "no more events")

func test_last_nights_stir_is_forgotten(t):
	var w := late_dusk(10.0)
	hill_in_pot(w)
	w.tick(9.0)
	w.request("Sam", "stir", SAUCE); w.tick(1.0)
	var before: float = potted(w).bitter
	everyone_ready(w)
	w.request("Alex", "feed", {"pot": "sauce", "log": "dry_pine"})
	w.tick(5.0)
	t.near(potted(w).bitter, before + 0.25, "burns from the start")

func test_nothing_is_hot_the_next_morning(t):
	var w := late_dusk(30.0)
	hill_in_pot(w)
	w.tick(29.0)
	w.request("Sam", "pull_pot", SAUCE); w.request("Sam", "load_pot", SAUCE)
	w.tick(1.0)
	t.eq(w.state.phase, "pause", "night"); t.eq(w.state.pots.sauce.fire.heat, "", "fire's out")
	everyone_ready(w)
	t.ok(potted(w).hot_until <= w.state.now, "cold")
	w.request("Alex", "feed", {"pot": "sauce", "log": "dry_pine"})
	w.tick(9.5)
	w.request("Sam", "pull_pot", SAUCE)
	t.ok(held(w, "Sam").hot_until <= w.state.now, "last night's heat doesn't count")


# Board, crock and shop.

func test_board_rules(t):
	var w := prep()
	accepted(t, w, "Alex", "set_board", {"dishes": ["roll", "salad"]}, "prep")
	refused(t, w, "Alex", "set_board", {"dishes": ["roll"]}, "The board needs two dishes.", "one")
	refused(t, w, "Alex", "set_board", {"dishes": ["roll", "salad", "parmy"]}, "The board needs two dishes.", "three")
	refused(t, w, "Alex", "set_board", {"dishes": ["roll", "roll"]}, "Pick two different dishes.", "same")
	refused(t, w, "Alex", "set_board", {"dishes": ["roll", "lasagne"]}, "We can only do the parmy, the roll or the salad.", "unknown")
	refused(t, w, "Alex", "set_board", {"dishes": [1, {}]}, "We can only do the parmy, the roll or the salad.", "wrong types")
	refused(t, w, "Alex", "set_board", {"dishes": [&"parmy", "roll"]}, "We can only do the parmy, the roll or the salad.", "not a plain string")
	everyone_ready(w)
	refused(t, w, "Alex", "set_board", {"dishes": ["parmy", "roll"]}, "Too late for that, it's dusk.", "dusk")
	t.eq(w.state.board, ["roll", "salad"], "kept")

func test_crock_opens_on_day_three(t):
	var w := prep()
	refused(t, w, "Jo", "open_crock", {}, "The crock isn't ready until day 3.", "day 1")
	next_day(w)
	refused(t, w, "Jo", "open_crock", {}, "The crock isn't ready until day 3.", "day 2")
	next_day(w)
	accepted(t, w, "Jo", "open_crock", {}, "day 3")
	var pickles := crates_of(w, "pickle")
	t.eq(pickles.size(), 2, "one more pickle"); t.eq(pickles[1].where, "shelf", "on the shelf"); t.eq(pickles[1].by, ["Jo"], "by")
	refused(t, w, "Sam", "open_crock", {}, "The crock's empty.", "twice")

func test_nobody_sells_beef(t):
	var w := prep()
	refused(t, w, "Sam", "buy", {"item": "beef"}, "Nobody sells that out here.", "one crate a day")
	refused(t, w, "Sam", "buy", {"item": "ute"}, "Nobody sells that out here.", "unknown")


# Who did what.

func test_work_is_remembered_once_each(t):
	var w := prep()
	w.request("Jo", "pick", {"bed": "hill"}); w.request("Jo", "put", {"spot": "shelf"})
	var id: int = crates_of(w, "tomato")[0].id
	w.request("Sam", "take", {"crate": id}); w.request("Sam", "load_pot", SAUCE)
	t.eq(w.state.crates[id].by, ["Jo", "Sam"], "picked and loaded")
	light_fire(w, "Alex", FOUR_PINE)
	w.tick(1.0)
	w.request("Jo", "stir", SAUCE); w.request("Sam", "stir", SAUCE); w.tick(1.0)
	w.request("Sam", "pull_pot", SAUCE)
	t.eq(w.state.crates[id].by, ["Jo", "Sam", "Alex"], "everyone, once")

func test_carrying_and_unlit_fires_earn_no_credit(t):
	var w := prep()
	w.request("Alex", "lay_fire", {"logs": FOUR_PINE, "label": ""})
	var id: int = crates_of(w, "beef")[0].id
	w.request("Jo", "take", {"crate": id}); w.request("Jo", "put", {"spot": "shelf"})
	w.request("Sam", "take", {"crate": id}); w.request("Sam", "load_pot", MEAT); w.tick(5.0)
	t.eq(w.state.crates[id].by, ["Sam"], "only the loader")


# Requests from other people's PCs, and copies of the state.

func test_bad_requests_are_refused(t):
	var w := prep()
	var nonsense := "That didn't make sense. Give it another go."
	refused(t, w, "Robin", "ready", {"phase": "prep"}, "You're not on the crew.", "unknown player")
	for action in ["dance", "", null, 7, ["pick"], {}]:
		refused(t, w, "Sam", action, {}, nonsense, "unknown action %s" % [action])
	for args in [null, 3, "bed", []]:
		refused(t, w, "Sam", "pick", args, nonsense, "args aren't a dictionary")
	var junk := [null, 1.5, NAN, "x", 3, true, [], {}]
	var wants := {
		"pick": ["bed", TYPE_STRING], "take": ["crate", TYPE_INT], "put": ["spot", TYPE_STRING],
		"load_pot": ["pot", TYPE_STRING], "pull_pot": ["pot", TYPE_STRING], "stir": ["pot", TYPE_STRING],
		"lid": ["on", TYPE_BOOL], "light": ["fire", TYPE_INT], "feed": ["log", TYPE_STRING],
		"set_board": ["dishes", TYPE_ARRAY], "ready": ["phase", TYPE_STRING], "buy": ["item", TYPE_STRING],
	}
	for action in wants:
		refused(t, w, "Sam", action, {}, nonsense, action + " with nothing")
		for value in junk:
			if typeof(value) != wants[action][1]:
				refused(t, w, "Sam", action, {wants[action][0]: value}.merged(SAUCE), nonsense, "%s with %s" % [action, value])
	refused(t, w, "Sam", "lay_fire", {"logs": FOUR_GUM}, nonsense, "no label")
	refused(t, w, "Sam", "lay_fire", {"logs": "dry_gum", "label": "x"}, nonsense, "logs aren't a list")
	refused(t, w, "Sam", "pick", {"bed": "moon"}, "There's no bed there.", "unknown bed")

func test_nothing_moves_in_the_pause(t):
	var w := World.start(1, CREW)
	var why := "Nothing moves until everyone's ready."
	var pickle: int = crates_of(w, "pickle")[0].id
	var tries := {
		"pick": {"bed": "hill"}, "take": {"crate": pickle}, "put": {"spot": "shelf"}, "load_pot": SAUCE, "pull_pot": SAUCE,
		"lid": {"pot": "sauce", "on": true}, "stir": SAUCE, "lay_fire": {"logs": FOUR_GUM, "label": "x"}, "light": {"pot": "sauce", "fire": 1},
		"feed": {"pot": "sauce", "log": "dry_gum"}, "open_crock": {}, "buy": {"item": "beef"},
	}
	for action in tries:
		refused(t, w, "Sam", action, tries[action], why, action)

func test_practice_runs_with_no_timer(t):
	var w := prep()
	w.state.phase = "practice"
	hill_in_pot(w)
	w.tick(600.0)
	t.eq(w.state.phase, "practice", "still practice"); t.near(w.state.now, 600.0, "time passes"); t.near(potted(w).kg, 2.0, "cooks")
	refused(t, w, "Sam", "set_board", {"dishes": ["roll", "salad"]}, "Not just now.", "board")

func test_ready_refusals(t):
	var w := prep()
	ready(w, "Sam")
	refused(t, w, "Sam", "ready", {"phase": "prep"}, "You're already ready.", "twice")
	w.tick(180.0)
	refused(t, w, "Sam", "ready", {"phase": "dusk"}, "Too late for that, it's dusk.", "dusk")

func test_a_second_press_does_not_skip_the_next_phase(t):
	var w := World.start(1, {"Sam": "cook"})
	accepted(t, w, "Sam", "ready", {"phase": "pause"}, "first press")
	t.eq(w.state.phase, "prep", "prep starts")
	refused(t, w, "Sam", "ready", {"phase": "pause"}, "That part's over. Press ready again if you still mean it.", "second press")
	t.eq(w.state.phase, "prep", "prep isn't skipped")

func test_dropping_out_and_coming_back(t):
	var w := prep()
	ready(w, "Sam")
	w.set_connected("Sam", false)
	t.eq(w.state.players.Sam.connected, false, "away"); t.eq(w.state.players.Sam.ready, false, "ready is cleared")
	for action in [["pick", {"bed": "hill"}], ["ready", {"phase": "prep"}]]:
		refused(t, w, "Sam", action[0], action[1], "You've dropped out. Join again to keep going.", action[0])
	w.set_connected("Sam", true)
	accepted(t, w, "Sam", "pick", {"bed": "hill"}, "back again")
	ready(w, "Sam")
	w.set_connected("Sam", true)
	t.eq(w.state.players.Sam.ready, true, "already here, still ready")
	var before := w.snapshot()
	w.set_connected("Robin", true)
	t.eq(w.state, before, "unknown player")

func busy_world() -> World:
	var w := prep()
	w.request("Jo", "pick", {"bed": "hill"}); w.request("Jo", "load_pot", SAUCE)
	light_fire(w, "Alex", FOUR_PINE)
	w.request("Alex", "lay_fire", {"logs": SMOKE_LOGS, "label": "later"})
	w.request("Sam", "stir", SAUCE)
	w.request("Sam", "take", {"crate": crates_of(w, "beef")[0].id})
	w.tick(7.3)
	return w

func test_what_a_dropout_carried_goes_on_the_ground_where_they_stood(t):
	for phase in ["prep", "dusk", "pause"]:
		var w := prep()
		if phase != "prep":
			everyone_ready(w)
		w.request("Jo", "pick", {"bed": "hill"})
		var id: int = w.state.players.Jo.holding.id
		if phase == "pause":
			w.tick(Tuning.DUSK_SECONDS)
		t.eq(w.state.phase, phase, "phase")
		w.put_down("Jo", Vector2(3.5, 7.0))
		w.set_connected("Jo", false)
		t.eq(w.state.players.Jo.holding, null, phase + " hands")
		t.eq(w.state.crates[id].where, "ground", phase + " where")
		t.eq(w.state.crates[id].position, Vector2(3.5, 7.0), phase + " position")
		t.ok(w.state.crates[id].keys().all(func(key): return typeof(key) == TYPE_STRING), phase + " plain keys")

func test_a_dropouts_chopped_crate_stays_chopped_and_the_pots_cook_on(t):
	for phase in ["practice", "prep", "dusk", "pause"]:
		var w := prep()
		if phase in ["dusk", "pause"]:
			everyone_ready(w)
		w.request("Sam", "take", {"crate": crates_of(w, "beef")[0].id}); w.request("Sam", "load_pot", MEAT)
		w.request("Sam", "pick", {"bed": "hill"}); w.request("Sam", "load_pot", SAUCE)
		light_fire(w, "Alex", FOUR_GUM, "meat")
		light_fire(w, "Alex", FOUR_GUM, "sauce")
		w.request("Jo", "pick", {"bed": "creek"})
		accepted(t, w, "Jo", "chop", {"style": "chunky"}, "chop")
		var id: int = w.state.players.Jo.holding.id
		if phase == "pause":
			w.tick(Tuning.DUSK_SECONDS)
		else:
			w.state.phase = phase
		t.eq(w.state.phase, phase, "phase")
		var pots: Dictionary = w.state.pots.duplicate(true)
		w.put_down("Jo", Vector2(6.5, 3.5))
		w.set_connected("Jo", false)
		t.eq(w.state.pots, pots, phase + ": the pots are left alone")
		t.ok(pots.sauce.crate != null and pots.meat.crate != null, phase + ": both in use")
		var seen: Dictionary = w.view_for_players().crates[id]
		t.eq([seen.where, seen.cut, seen.position], ["ground", "chunky", Vector2(6.5, 3.5)], phase + ": where everyone can see it")
		if phase != "pause":
			accepted(t, w, "Sam", "take", {"crate": id}, "someone else takes it")
			refused(t, w, "Sam", "chop", {"style": "fine"}, "That one's already chopped.", phase + ": still chopped")

func test_a_crate_forgets_its_spot_once_picked_up(t):
	var w := prep()
	w.request("Jo", "pick", {"bed": "hill"})
	var id: int = w.state.players.Jo.holding.id
	w.put_down("Jo", Vector2(3.5, 7.0))
	accepted(t, w, "Sam", "take", {"crate": id}, "someone else takes it")
	t.ok(not w.state.crates[id].has("position"), "no old position")

func test_a_dropouts_plate_goes_on_the_pass(t):
	var w := prep()
	everyone_ready(w)
	for kind in ["tomato", "bread"]:
		if kind == "tomato":
			w.request("Jo", "pick", {"bed": "creek"})
		else:
			w.request("Jo", "take", {"crate": crates_of(w, kind)[0].id})
		w.request("Jo", "put", {"spot": "shelf"})
	w.state.board = ["parmy", "salad"]
	var parts := ["tomato", "pickle", "bread"].map(func(kind): return crates_of(w, kind).filter(func(c): return c.where == "shelf")[0].id)
	accepted(t, w, "Jo", "plate", {"dish": "salad", "crates": parts}, "plate")
	var plate: int = w.state.players.Jo.holding.id
	w.put_down("Jo", Vector2(3.5, 7.0))
	t.eq(w.state.players.Jo.holding, null, "hands")
	t.eq(w.state.plates[plate].where, "pass", "on the pass")
	accepted(t, w, "Sam", "take_plate", {"plate": plate}, "someone else takes it")

func test_putting_down_nothing_changes_nothing(t):
	var w := prep()
	var before := w.snapshot()
	w.put_down("Jo", Vector2.ZERO)
	w.put_down("Nobody", Vector2.ZERO)
	t.eq(w.state, before, "state")

func test_snapshot_round_trip(t):
	var w := busy_world()
	var copy := World.from_snapshot(w.snapshot())
	t.eq(copy.state, w.state, "same to start")
	w.tick(60.0); copy.tick(60.0)
	t.eq(copy.state, w.state, "same after a minute")
	w.request("Jo", "pick", {"bed": "creek"}); copy.request("Jo", "pick", {"bed": "creek"})
	t.eq(copy.state, w.state, "same ids")

# A state like the one from before each pot had its own fire, and before the chopping board.
func test_a_snapshot_from_an_older_build_is_refused(t):
	var now := busy_world().snapshot()
	var one_pot := now.duplicate(true)
	one_pot.erase("pots")
	one_pot.merge({"pot": {"crate": null, "lid": false, "lit_seconds": 0.0, "stirred_until": 0.0}, "fire": Kitchen.NO_FIRE.duplicate(true)})
	var quiet_pots := now.duplicate(true)
	quiet_pots.pots.meat.erase("says")
	var uncut := now.duplicate(true)
	uncut.crates.values().back().erase("cut")
	for old in [one_pot, quiet_pots, uncut, {}]:
		t.eq(World.from_snapshot(old), null, "missing something")
	t.ok(World.from_snapshot(now) != null, "this build's own")

func test_snapshots_are_copies(t):
	var w := busy_world()
	var before := w.snapshot()
	var shot := w.snapshot()
	var other := World.from_snapshot(shot)
	shot.players.Sam.holding.id = -1
	shot.crates.clear()
	shot.rack[0].by.append("Robin")
	t.eq(w.state, before, "changing a snapshot leaves the world alone")
	t.eq(other.state, before, "and the world made from it")

func test_state_survives_being_sent(t):
	var w := busy_world()
	var sent: Dictionary = bytes_to_var(var_to_bytes(w.state))
	t.eq(sent, w.state, "equal")
	var copy := World.from_snapshot(sent)
	for each: World in [w, copy]:
		each.tick(5.0)
		each.request("Sam", "put", {"spot": "shelf"}); each.request("Sam", "pull_pot", SAUCE); each.request("Sam", "put", {"spot": "ground"})
	t.eq(copy.state, w.state, "carries on the same")

func test_request_arguments_are_not_kept(t):
	var w := prep()
	var dishes := ["salad", "roll"]
	w.request("Sam", "set_board", {"dishes": dishes})
	dishes[0] = "parmy"
	t.eq(w.state.board, ["salad", "roll"], "board")

func test_ids_never_repeat(t):
	var w := prep()
	var seen := {}
	for day in 3:
		w.request("Alex", "feed", {"pot": "sauce", "log": "dry_pine"})
		w.request("Alex", "lay_fire", {"logs": FOUR_GUM, "label": ""})
		play_to_pause(w)
		for id in w.state.crates:
			t.eq(w.state.crates[id].id, id, "crate knows its id")
			t.eq(seen.get(id, "crate"), "crate", "crate id is only ever a crate")
			seen[id] = "crate"
		for event in w.take_events():
			t.eq(seen.has(event.id), false, "event id is new")
			seen[event.id] = "event"
		everyone_ready(w)

func test_crates_have_plain_string_keys(t):
	for crate in prep().state.crates.values():
		t.ok(crate.keys().all(func(key): return typeof(key) == TYPE_STRING), crate.kind)
