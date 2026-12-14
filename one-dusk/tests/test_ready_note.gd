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


func test_it_says_who_is_ready(t):
	t.eq(words(crew([])), "Nobody's ready yet.", "nobody")
	t.eq(words(crew(["Alex"])), "Ready: Alex\nNot yet: Sam, Jo", "one")
	t.eq(words(crew(["Alex", "Sam"])), "Ready: Sam, Alex\nNot yet: Jo", "two")
	t.eq(words(crew(["Alex"], ["Jo"])), "Ready: Alex\nNot yet: Sam", "nobody's held up by someone who dropped out")

func test_alone_there_is_nobody_to_list(t):
	t.eq(words(crew([], ["Alex", "Jo"])), "", "just the button")

func test_the_button_is_there_until_i_press_it(t):
	t.eq(ReadyNote.deed(crew([]), "Sam"), {"ask": "ready", "args": {"phase": "pause"}}, "the pause")
	t.eq(ReadyNote.deed(crew(["Sam"]), "Sam"), {}, "already said")
	t.eq(ReadyNote.deed(view_in("prep"), "Sam").args, {"phase": "prep"}, "the prep")
	for phase in ["dusk", "practice"]:
		t.eq(ReadyNote.deed(view_in(phase), "Sam"), {}, phase)
	var view := crew([])
	view.over = true
	t.eq(ReadyNote.deed(view, "Sam"), {}, "the evening's over")
