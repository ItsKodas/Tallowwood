extends "res://tests/helper.gd"

# Bert's shelves: six finds on show from the start, a couple swapped every few days, never dry, and the day's town trips
# forgotten overnight. An old save gets the town and one note.


func on_land() -> void:
	start([SAM])
	land.traffic._until_next = [1e9, 1e9]
	land.take_changes()


func finds_on_show() -> Array:
	return land.state.town.shown.filter(func(i): return TownStock.is_find(i))


# Ends the day, and gives the card it made.
func sleep_through() -> Dictionary:
	land.end_day()
	return land.state.report


func mark_found(items: Array) -> void:
	var town: Dictionary = land.state.town.duplicate(true)
	for item in items:
		town.found[item] = {"by": SAM, "day": 1}
	land.change({"do": "town", "town": town})


func test_six_on_show_from_the_start(t):
	on_land()
	var shown: Array = land.state.town.shown
	t.eq(shown.size(), 6, "")
	t.eq(shown.filter(func(i): return TownStock.is_find(i)).size(), 6, "")
	t.eq(land.state.town.changes_on, land.state.day + TownStock.CHANGES_EVERY, "")


func test_a_couple_change_every_three_days(t):
	on_land()
	var start: Array = land.state.town.shown.duplicate()
	for i in 2:
		var card := sleep_through()
		t.ok(not card.has("at_berts"), "no change at the end of day %d" % (i + 1))
		t.eq(land.state.town.shown, start, "same shelves")
		land.state.awaits_start = false
	var card := sleep_through()
	var shown: Array = land.state.town.shown
	var differ := []
	for i in 6:
		if shown[i] != start[i]:
			differ.append(i)
	t.eq(differ, [0, 1], "the two oldest, first in line")
	t.eq(card.at_berts, [shown[0], shown[1]], "the card names them")
	t.ok(not start.has(shown[0]) and not start.has(shown[1]), "the new ones weren't on show")
	t.eq(shown.filter(func(i): return TownStock.is_find(i)).size(), 6, "")
	t.eq(land.state.town.since.slice(0, 2), [land.state.day, land.state.day], "since is the new day")
	t.eq(land.state.town.changes_on, 7, "next in three days")


func test_sold_slots_go_first_and_oldest_after(t):
	on_land()
	var town: Dictionary = land.state.town.duplicate(true)
	town.shown[4] = ""
	town.since = [1, 1, 1, 1, 1, 1]
	town.since[2] = 0
	land.change({"do": "town", "town": town})
	var start: Array = land.state.town.shown.duplicate()
	land.state.town.changes_on = land.state.day + 1
	sleep_through()
	var shown: Array = land.state.town.shown
	var differ := []
	for i in 6:
		if shown[i] != start[i]:
			differ.append(i)
	t.eq(differ, [2, 4], "the sold one and the oldest")
	t.ok(shown[4] != "", "no gap left")


func test_never_runs_dry(t):
	on_land()
	var all := TownStock.FINDS.duplicate()
	mark_found(all.slice(0, -1))
	var town: Dictionary = land.state.town.duplicate(true)
	town.merge(TownTrade.fresh_shelves(town.found, 1, RandomNumberGenerator.new()), true)
	land.change({"do": "town", "town": town})
	t.eq(finds_on_show(), [all[-1]], "one find")
	t.eq(land.state.town.shown.filter(func(i): return i in TownStock.ORDINARY).size(), 5, "five ordinary")
	for i in 7:
		sleep_through()
		land.state.awaits_start = false
		t.eq(land.state.town.shown.filter(func(i): return i == "").size(), 0, "no gap")
		t.eq(finds_on_show(), [all[-1]], "the last find stays on show")
	mark_found(all)
	town = land.state.town.duplicate(true)
	town.merge(TownTrade.fresh_shelves(town.found, 1, RandomNumberGenerator.new()), true)
	land.change({"do": "town", "town": town})
	t.eq(land.state.town.shown.filter(func(i): return i in TownStock.ORDINARY).size(), 6, "all ordinary")
	for i in 4:
		sleep_through()
		land.state.awaits_start = false
		t.eq(land.state.town.shown.filter(func(i): return i in TownStock.ORDINARY).size(), 6, "still six")


func test_a_sold_find_does_not_come_back(t):
	on_land()
	var gone: String = land.state.town.shown[0]
	var town: Dictionary = land.state.town.duplicate(true)
	town.found[gone] = {"by": SAM, "day": 1}
	town.shown[0] = ""
	land.change({"do": "town", "town": town})
	for i in 9:
		sleep_through()
		land.state.awaits_start = false
		t.ok(not land.state.town.shown.has(gone), "bought finds stay gone")


func test_taken_off_finds_go_back_to_the_pool(t):
	on_land()
	var first: Array = land.state.town.shown.duplicate()
	var seen := {}
	for i in 12:
		sleep_through()
		land.state.awaits_start = false
		for item in land.state.town.shown:
			seen[item] = true
	t.ok(seen.has(first[0]), "an old one is back on show by now")
	t.eq(finds_on_show().size(), 6, "")


func test_old_save_gets_fresh_shelves_and_one_note(t):
	on_land()
	var saved: Dictionary = land.state.duplicate(true)
	saved.erase("town")
	var old := Homestead.new(saved, land.today.duplicate(true))
	t.eq(old.state.town.shown.size(), 6, "six on show")
	t.eq(old.state.town.found, {}, "nothing found")
	t.eq(old.state.town.told, false, "")
	old.state.awaits_start = false
	old.end_day()
	t.ok(old.state.report.get("town_news", false), "the first card says")
	t.eq(old.state.town.told, true, "")
	old.state.awaits_start = false
	old.end_day()
	t.ok(not old.state.report.has("town_news"), "the second doesn't")


func test_trips_are_forgotten_overnight(t):
	on_land()
	var town: Dictionary = land.state.town.duplicate(true)
	town.trips[SAM] = {"carried": {"find_cooler": 1}, "coming": {}}
	land.change({"do": "town", "town": town})
	sleep_through()
	t.eq(land.state.town.trips, {}, "")
	t.eq(land.state.town.found, town.found, "what's found lasts")


# Finds nobody's bought that aren't on show: what a change day can put up.
func pool() -> Array:
	return TownStock.FINDS.filter(func(item): return not land.state.town.found.has(item) and not land.state.town.shown.has(item))


func test_a_sweep_is_filled_by_morning(t):
	# On day 1 a friend buys all six finds on show. Next morning, not a change day, every slot has an ordinary piece, three
	# different ones first, and the finds that could go up are just as they were.
	on_land()
	var town: Dictionary = land.state.town.duplicate(true)
	for slot in TownStock.SHOWS:
		town.found[town.shown[slot]] = {"by": SAM, "day": 1}
		town.shown[slot] = ""
	land.change({"do": "town", "town": town})
	var before := pool()
	var changes_on: int = land.state.town.changes_on
	t.ok(changes_on > land.state.day + 1, "tomorrow isn't a change day")
	t.eq(before.size(), TownStock.FINDS.size() - TownStock.SHOWS, "")
	var card := sleep_through()
	var shown: Array = land.state.town.shown
	t.eq(shown.filter(func(i): return i == ""), [], "no gap: %s" % [shown])
	t.ok(shown.all(func(i): return i in TownStock.ORDINARY), "ordinary pieces: %s" % [shown])
	var first_three := {}
	for item in shown.slice(0, 3):
		first_three[item] = true
	t.eq(first_three.size(), 3, "three different ones before any twice: %s" % [shown])
	t.eq(pool(), before, "no find taken from the pool")
	t.ok(not card.has("at_berts"), "an ordinary piece isn't news")
	t.eq(land.state.town.since, [land.state.day, land.state.day, land.state.day, land.state.day, land.state.day, land.state.day], "")
	t.eq(land.state.town.changes_on, changes_on, "the change days keep their pace")


func test_a_change_day_puts_finds_on_ordinary_slots(t):
	# Two sold the day before a change day, the rest finds: the sold slots get ordinary pieces, then the change day's two finds
	# go up on them, never in place of a find. Only finds are on the card.
	on_land()
	var town: Dictionary = land.state.town.duplicate(true)
	var kept: Array = [town.shown[0], town.shown[2], town.shown[3], town.shown[5]]
	for slot in [1, 4]:
		town.found[town.shown[slot]] = {"by": SAM, "day": 1}
		town.shown[slot] = ""
	land.change({"do": "town", "town": town})
	land.state.town.changes_on = land.state.day + 1
	var card := sleep_through()
	var shown: Array = land.state.town.shown
	t.eq([shown[0], shown[2], shown[3], shown[5]], kept, "the finds on show stay")
	t.ok(TownStock.is_find(shown[1]) and TownStock.is_find(shown[4]), "two finds on the sold slots: %s" % [shown])
	t.eq(card.at_berts, [shown[1], shown[4]], "")
	# A sweep on a change day: two finds and four ordinary pieces by morning.
	land.state.awaits_start = false
	town = land.state.town.duplicate(true)
	for slot in TownStock.SHOWS:
		town.found[town.shown[slot]] = {"by": SAM, "day": 2}
		town.shown[slot] = ""
	land.change({"do": "town", "town": town})
	land.state.town.changes_on = land.state.day + 1
	card = sleep_through()
	shown = land.state.town.shown
	t.eq(shown.filter(func(i): return TownStock.is_find(i)).size(), 2, "%s" % [shown])
	t.eq(shown.filter(func(i): return i in TownStock.ORDINARY).size(), 4, "")
	t.eq(card.at_berts.size(), 2, "")


func test_new_finds_take_the_oldest_ordinary_first(t):
	# Three ordinary pieces among three finds, one ordinary piece the oldest of all: on a change day, the two oldest ordinary
	# pieces make way, and the finds stay, however old.
	on_land()
	var town: Dictionary = land.state.town.duplicate(true)
	town.shown[1] = "old_milk_crate"
	town.shown[3] = "old_enamel_jug"
	town.shown[5] = "old_kero_tin"
	town.since = [0, 1, 0, 0, 2, 3]
	land.change({"do": "town", "town": town})
	var finds: Array = [town.shown[0], town.shown[2], town.shown[4]]
	land.state.town.changes_on = land.state.day + 1
	sleep_through()
	var shown: Array = land.state.town.shown
	t.eq([shown[0], shown[2], shown[4]], finds, "finds stay")
	t.ok(TownStock.is_find(shown[1]) and TownStock.is_find(shown[3]), "on the two oldest ordinary: %s" % [shown])
	t.eq(shown[5], "old_kero_tin", "the newest ordinary stays")


func test_berts_floor_spots(t):
	var kinds: Array = Town.displays("berts").map(func(id): return Town.layout().builds[id].what)
	t.eq(kinds, ["town_shelf", "town_shelf", "town_shelf", "town_floor", "town_floor", "town_floor", "town_shelf", "town_shelf", "town_shelf", "town_shelf", "town_floor", "town_table", "town_shelf"], "four for his moulds, and the last three for Christmas")
	t.ok(TownTrade.fits_slot("find_bowser", 3) and not TownTrade.fits_slot("find_bowser", 0))
	t.ok(TownTrade.fits_slot("find_thermos", 0) and TownTrade.fits_slot("old_milk_crate", 5))
	t.ok(TownTrade.fits_slot("find_thermos", 4), "small things stand on either")


func test_big_finds_go_up_only_on_the_floor_and_first(t):
	for seed in 200:
		var luck := RandomNumberGenerator.new()
		luck.seed = seed
		var shown: Array = TownTrade.fresh_shelves({}, 1, luck).shown
		for slot in 3:
			t.ok(not TownStock.is_big(shown[slot]), "seed %d shelf %d: %s" % [seed, slot, shown[slot]])
		for slot in [3, 4, 5]:
			t.ok(TownStock.is_big(shown[slot]), "seed %d floor %d: %s, with fourteen big finds unfound" % [seed, slot, shown[slot]])


# Six ordinary pieces on show, the given since, the given finds found, and tomorrow a change day.
func ordinary_shelves(since: Array, found: Array) -> void:
	var town: Dictionary = land.state.town.duplicate(true)
	town.shown = ["old_milk_crate", "old_enamel_jug", "old_kero_tin", "old_milk_crate", "old_enamel_jug", "old_kero_tin"]
	town.since = since
	for item in found:
		town.found[item] = {"by": SAM, "day": 1}
	town.changes_on = land.state.day + 1
	land.change({"do": "town", "town": town})


func test_a_change_day_puts_big_finds_on_the_floor(t):
	# Every small find found; six ordinary pieces on show; since is [2, 2, 2, 1, 1, 2], so slots 3 and 4 are the oldest and
	# change first. It's day 3, so all of them have been up a while: what only goes up tomorrow never changes tomorrow too.
	on_land()
	land.state.day = 3
	var small := TownStock.FINDS.filter(func(item): return not TownStock.is_big(item))
	ordinary_shelves([2, 2, 2, 1, 1, 2], small)
	var before: Array = land.state.town.shown.duplicate()
	var card := sleep_through()
	var shown: Array = land.state.town.shown
	t.eq([shown[1], shown[2], shown[5]], [before[1], before[2], before[5]], "still the same: %s" % [shown])
	t.ok(shown[0] in TownStock.ORDINARY and not before.has(shown[0]), "the oldest on a shelf changes too: %s" % [shown])
	t.ok(TownStock.is_big(shown[3]) and TownStock.is_big(shown[4]), "big finds on the floor: %s" % [shown])
	t.eq(card.at_berts, [shown[3], shown[4]], "")
	t.eq(MorningCard.notes(card).filter(func(line): return "Bert's" in line), ["Bert's got 2 new things in."], "")
	# With the shelves the oldest and only big finds left, no find goes on a shelf: the finds go on the floor spots, and one
	# ordinary piece on a shelf changes.
	land.state.awaits_start = false
	ordinary_shelves([1, 1, 1, 2, 2, 2], small)
	before = land.state.town.shown.duplicate()
	card = sleep_through()
	shown = land.state.town.shown
	t.eq(shown.slice(1, 3), before.slice(1, 3), "%s" % [shown])
	t.ok(shown[0] in TownStock.ORDINARY and not before.has(shown[0]), "no big find on a shelf: %s" % [shown])
	t.ok(TownStock.is_big(shown[3]) and TownStock.is_big(shown[4]) and shown[5] == before[5], "%s" % [shown])
	t.eq(card.at_berts.size(), 2, "")
	# Big and small finds unfound, since [1, 2, 2, 1, 2, 2]: slot 0 gets a small find and slot 3 a big one.
	land.state.awaits_start = false
	var town: Dictionary = land.state.town.duplicate(true)
	town.found = {}
	land.change({"do": "town", "town": town})
	ordinary_shelves([1, 2, 2, 1, 2, 2], [])
	before = land.state.town.shown.duplicate()
	card = sleep_through()
	shown = land.state.town.shown
	t.ok(TownStock.is_find(shown[0]) and not TownStock.is_big(shown[0]), "a small find on the shelf: %s" % [shown])
	t.ok(TownStock.is_big(shown[3]), "a big one on the floor: %s" % [shown])
	t.eq([shown[1], shown[2], shown[4], shown[5]], [before[1], before[2], before[4], before[5]], "")
	t.eq(card.at_berts, [shown[0], shown[3]], "")


func test_a_floor_spot_takes_a_small_find_when_no_big_one_is_left(t):
	# Every big find found, six ordinary pieces, the floor spots the oldest: the floor spots take small finds.
	on_land()
	ordinary_shelves([2, 2, 2, 1, 1, 2], TownStock.FINDS.filter(func(item): return TownStock.is_big(item)))
	sleep_through()
	var shown: Array = land.state.town.shown
	t.ok(TownStock.is_find(shown[3]) and TownStock.is_find(shown[4]), "%s" % [shown])
	t.ok(shown.all(func(item): return not TownStock.is_big(item)), "")
