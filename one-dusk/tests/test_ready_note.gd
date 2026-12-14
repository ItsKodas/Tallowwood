extends "res://tests/pages_kit.gd"

# The note in the bottom left corner: who's ready, and my button.


func words(view: Dictionary) -> String:
	return ReadyNote.words(view, "Sam")

func crew(ready: Array, away := []) -> Dictionary:
	var view := view_in("pause")
	view.players = {}
	for player in ["Sam", "Alex", "Jo"]:
		view.players[player] = {"badge": "cook", "holding": null, "ready": ready.has(player), "connected": not away.has(player)}
	return view


func looks() -> Dictionary:
	var out := {}
	for player in ["Sam", "Alex", "Jo"]:
		out[player] = Looks.clean({"name": player})
	return out

func ticks(view: Dictionary) -> Array:
	return ReadyNote.faces(view, looks()).map(func(face): return [face.look.name, face.is_ready])


func test_a_face_for_each_of_us_with_a_tick_for_ready(t):
	t.eq(ticks(crew([])), [["Sam", false], ["Alex", false], ["Jo", false]], "nobody")
	t.eq(ticks(crew(["Alex"])), [["Sam", false], ["Alex", true], ["Jo", false]], "one")
	t.eq(ticks(crew(["Alex"], ["Jo"])), [["Sam", false], ["Alex", true]], "nobody's held up by someone who dropped out")

func test_once_i_am_ready_it_says_who_is_not(t):
	t.eq(words(crew(["Alex"])), "", "my button's there instead")
	t.eq(words(crew(["Sam"])), "Waiting for Alex and Jo", "two")
	t.eq(words(crew(["Sam", "Alex"])), "Waiting for Jo", "one")
	t.eq(words(crew(["Sam", "Alex"], ["Jo"])), "", "not someone who dropped out")

func test_alone_there_is_nobody_to_show(t):
	t.eq([ticks(crew([], ["Alex", "Jo"])), words(crew([], ["Alex", "Jo"]))], [[], ""], "just the button")

func test_the_button_is_there_until_i_press_it(t):
	t.eq(ReadyNote.deed(crew([]), "Sam"), {"ask": "ready", "args": {"phase": "pause"}}, "the pause")
	t.eq(ReadyNote.deed(crew(["Sam"]), "Sam"), {}, "already said")
	t.eq(ReadyNote.deed(view_in("prep"), "Sam").args, {"phase": "prep"}, "the prep")
	for phase in ["dusk", "practice"]:
		t.eq(ReadyNote.deed(view_in(phase), "Sam"), {}, phase)
	var view := crew([])
	view.over = true
	t.eq(ReadyNote.deed(view, "Sam"), {}, "the evening's over")

func test_everyone_is_told_who_the_day_is_waiting_for(t):
	var view := crew(["Sam", "Alex"], ["Jo"])
	t.eq(ReadyNote.holding_up(view), "", "nobody")
	view.awaited = ["Jo"]
	t.eq(ReadyNote.holding_up(view), "Waiting a minute for Jo to come back.", "ready or not")
	view.awaited = ["Jo", "Alex"]
	t.eq(ReadyNote.holding_up(view), "Waiting a minute for Jo and Alex to come back.", "two")
	view.awaited = ["Jo", "Alex", "Kit"]
	t.eq(ReadyNote.holding_up(view), "Waiting a minute for 3 people to come back.", "more than fits")
