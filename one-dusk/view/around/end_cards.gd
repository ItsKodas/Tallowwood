class_name EndCards
extends RefCounted

# The small cards after the last day: the private vote, how it went, waiting, and thanks.

const WIDTH := 400.0
const VOTE := "One more day together?"
const PRIVATE := "Nobody sees who said what."
const WAITING := "Your answer's in. Waiting for the others."
const ANOTHER := "One more day it is!"
const ANOTHER_NEXT := "Get tomorrow ready the same way as before."
const ENOUGH := "That's the evening done. Good work, everyone."
const ENOUGH_NEXT := "Just a few quick questions to finish."
const THANKS := "Thanks! That's everything."
const YOU_CAN_GO := "You can leave whenever you like."
const KEEP_OPEN := "Please keep the game open. I'll tell you here once everyone's finished."
const ALL_DONE := "Everyone's finished their questions."
const HERE_DONE := "Everyone who's still here has finished. Someone dropped out and can still come back to answer."
const STOP_WAITING := "Stop hosting? Someone who dropped out hasn't answered yet, and won't be able to."
const REPORT := "The report has what people wrote, so open it when nobody can see your screen."


static func vote() -> ChunkyPanel:
	var yes := ChunkyButton.new([{"words": "Yes, one more"}], Session.answer_another_day.bind(true))
	var no := ChunkyButton.new([{"words": "No, I'm done"}], Session.answer_another_day.bind(false))
	return _card(VOTE, PRIVATE, [yes, no])


static func waiting() -> ChunkyPanel:
	return ChunkyPanel.new([Chunky.label(WAITING)])


static func result(another_day: bool, on_close: Callable) -> ChunkyPanel:
	var next := ChunkyButton.new([{"words": "Righto" if another_day else "Next"}], on_close, true)
	return _card(ANOTHER if another_day else ENOUGH, ANOTHER_NEXT if another_day else ENOUGH_NEXT, [next])


static func thanks(leave: Callable) -> ChunkyPanel:
	return _card(THANKS, YOU_CAN_GO, [ChunkyButton.new([{"words": "Leave"}], leave)])


static func hosts_thanks() -> ChunkyPanel:
	return _card(THANKS, KEEP_OPEN, [])


# open and show_folder are for the report, which nobody sees until it's asked for.
static func all_done(open: Callable, show_folder: Callable, leave: Callable) -> ChunkyPanel:
	return _report(ALL_DONE, open, show_folder, leave)


# The same for whoever's still here. Never says who isn't.
static func here_done(open: Callable, show_folder: Callable, leave: Callable) -> ChunkyPanel:
	return _report(HERE_DONE, open, show_folder, leave)


static func _report(title: String, open: Callable, show_folder: Callable, leave: Callable) -> ChunkyPanel:
	return _card(title, REPORT, [
		ChunkyButton.new([{"icon": "board"}, {"words": "Open the report"}], open, true),
		ChunkyButton.new([{"words": "Show its folder"}], show_folder), ChunkyButton.new([{"words": "Stop hosting"}], leave),
	])


static func _card(title: String, words: String, buttons: Array) -> ChunkyPanel:
	var rows := [Chunky.paragraph(title, WIDTH, Chunky.TITLE), Chunky.paragraph(words, WIDTH)]
	if not buttons.is_empty():
		rows.append(Chunky.row(buttons, 10))
	return ChunkyPanel.new(rows, 18.0, 12)
