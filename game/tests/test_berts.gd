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
	mark_found(all.slice(0, 11))
	var town: Dictionary = land.state.town.duplicate(true)
	town.merge(TownTrade.fresh_shelves(town.found, 1, RandomNumberGenerator.new()), true)
	land.change({"do": "town", "town": town})
	t.eq(finds_on_show(), [all[11]], "one find")
	t.eq(land.state.town.shown.filter(func(i): return i in TownStock.ORDINARY).size(), 5, "five ordinary")
	for i in 7:
		sleep_through()
		land.state.awaits_start = false
		t.eq(land.state.town.shown.filter(func(i): return i == "").size(), 0, "no gap")
		t.eq(finds_on_show(), [all[11]], "the last find stays on show")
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
	town.trips[SAM] = {"carried": ["find_cooler"], "coming": []}
	land.change({"do": "town", "town": town})
	sleep_through()
	t.eq(land.state.town.trips, {}, "")
	t.eq(land.state.town.found, town.found, "what's found lasts")
