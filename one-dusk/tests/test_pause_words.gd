extends "res://tests/pages_kit.gd"

# What the card between days says about the night: a few plain lines that are true, and never about a person.

const CREW := {"Bartholomew": "cook+yard_boss", "Clementine": "grower", "Wilhelmina": "fire+builder"}


func plates(results: Array) -> Array:
	return results.map(func(result): return {
		"dish": "parmy", "result": result.get_slice(" ", 0), "flaw": result.get_slice(" ", 1) if result.contains(" ") else "",
		"pay": 16, "says": "Ta, Clementine.", "parts_by": ["Clementine"], "saved_by": "Wilhelmina", "col": false})

func night(changes := {}) -> Dictionary:
	return {"takings": 86, "plates": [], "drove_on": [], "left_hungry": [], "patches": []}.merged(changes, true)

func hungry(count: int) -> Array:
	return range(count).map(func(_i): return {"vehicle": "ute", "col": false, "order": ""})


func test_a_good_night(t):
	t.eq(PauseWords.lines(night({"plates": plates(["hit", "hit", "hit"])})), ["3 plates went out.", "Every one hit the spot.", "Nobody went hungry."], "all well")

# Whoever sent a plate back left without eating.
func test_a_plate_sent_back_is_someone_hungry(t):
	t.ok(not PauseWords.lines(night({"plates": plates(["hit", "refused", "refused"])})).has("Nobody went hungry."), "two of them did")

func test_a_mixed_night(t):
	var lines := PauseWords.lines(night({
		"plates": plates(["hit", "flawed cold", "flawed cold", "miss", "refused"]), "left_hungry": hungry(2),
		"drove_on": [{"vehicle": "caravan", "col": false, "diners": 2}], "patches": [{"vehicle": "ute", "col": false, "by": "Wilhelmina"}],
	}))
	t.eq(lines, [
		"5 plates went out.", "One hit the spot.", "2 had gone cold.", "2 people left hungry, and 2 drove on without a park.", "One loose tray board fixed.",
	], "five lines")

func test_the_biggest_trouble_is_the_one_it_mentions(t):
	for one in [["flawed heavy", "sat a bit heavy"], ["flawed harsh", "too bitter"], ["flawed watery", "watery"], ["miss", "weren't what they were after"], ["refused", "came back"]]:
		var lines := PauseWords.lines(night({"plates": plates(["hit", "flawed cold", one[0], one[0]])}))
		t.ok(lines[2].contains(one[1]), "%s: %s" % [one[0], lines[2]])

func test_a_night_when_nothing_went_out(t):
	var lines := PauseWords.lines(night({"left_hungry": hungry(1)}))
	t.eq(lines, ["No plates went out.", "One person left hungry.", "The kettle's on."], "still kind")

func test_every_night_gets_three_to_five_lines_with_no_names(t):
	var results := ["hit", "miss", "refused", "flawed cold", "flawed heavy", "flawed harsh", "flawed watery"]
	for mask in 128:
		var some := range(7).filter(func(i): return mask & (1 << i)).map(func(i): return results[i])
		for extra in [{}, {"left_hungry": hungry(3)}, {"drove_on": [{"vehicle": "ute", "col": false, "diners": 1}]}, {"left_hungry": hungry(1), "patches": [{"by": "Clementine"}, {"by": "Clementine"}]}]:
			var lines := PauseWords.lines(night(extra.merged({"plates": plates(some)})))
			t.ok(lines.size() >= 3 and lines.size() <= 5, "%d lines for %s %s" % [lines.size(), some, extra.keys()])
			for player in CREW:
				t.ok(not "\n".join(lines).contains(player), "no names")
			for line in lines:
				t.ok(line.length() <= 60, "short: " + line)

# Real nights on evening 1, as the bots play them.
func test_evening_one_never_names_anyone(t):
	var world := World.start(1, CREW)
	var bots := {}
	for player in CREW:
		bots[player] = Bot.new()
	var pauses := 0
	for look in 4000:
		var view := world.view_for_players()
		if view.phase == "pause" and not view.last_night.is_empty():
			pauses += 1
			for player in CREW:
				t.ok(not "\n".join(PauseWords.lines(view.last_night) + [PauseWords.tomorrow(view)]).contains(player), player)
		if world.state.over:
			break
		for player in CREW:
			bots[player].act(view, player, CREW[player], func(action, args): return world.request(player, action, args))
		world.tick(0.5)
	t.ok(pauses >= 3, "%d pauses" % pauses)

func test_a_hint_about_tomorrow(t):
	var view := view_in("pause")
	view.forecast = {"weather": "hot", "guess": {"smoky": 1, "hearty": 3, "mild": 3, "light": 5}, "radio": "", "heard_by": ""}
	t.eq(PauseWords.tomorrow(view), "Tomorrow: a scorcher, and plenty after something fresh.", "the biggest group")
	view.forecast.guess.hearty = 5
	t.eq(PauseWords.tomorrow(view), "Tomorrow: a scorcher, and plenty after a big feed or something fresh.", "two as big")
	view.forecast.guess.mild = 5
	t.eq(PauseWords.tomorrow(view), "Tomorrow: a scorcher.", "three as big says nothing about who")
	view.forecast.guess = {}
	t.eq(PauseWords.tomorrow(view), "", "nothing once there's no tomorrow")
