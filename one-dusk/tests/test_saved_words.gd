# The lines on "Carry on": which day it is, and when it was saved, in plain words.

const ZONE := 600
# Monday 14 December 2026, 8:30 pm in Brisbane.
var now := Time.get_unix_time_from_datetime_string("2026-12-14T20:30:00") - ZONE * 60


func ago(when: String) -> String:
	return SavedWords.when(Time.get_unix_time_from_datetime_string(when) - ZONE * 60, now, ZONE)


func test_when_it_was_saved(t):
	t.eq(ago("2026-12-14T20:29:30"), "just now", "seconds ago")
	t.eq(ago("2026-12-14T20:05:00"), "today, 8:05 pm", "today")
	t.eq(ago("2026-12-14T00:10:00"), "today, 12:10 am", "early today")
	t.eq(ago("2026-12-14T12:00:00"), "today, 12:00 pm", "noon")
	t.eq(ago("2026-12-13T23:59:00"), "yesterday, 11:59 pm", "before midnight is yesterday, however close")
	t.eq(ago("2026-12-09T19:00:00"), "Wednesday, 7:00 pm", "this week")
	t.eq(ago("2026-12-07T19:00:00"), "7 December", "a week ago")
	t.eq(ago("2026-12-15T09:00:00"), "15 December", "a clock that was wrong")

func test_which_day(t):
	t.eq(SavedWords.day({"evening": 1, "day": 2, "over": false}), "Evening 1, day 2", "a day")
	t.eq(SavedWords.day({"evening": 1, "day": 4, "over": true}), "Evening 1, after day 3", "the vote, or the questions")

func test_why_one_will_not_open(t):
	t.eq(SavedWords.skipped({"evening": 1, "day": 2, "why": "old version"}), "Evening 1, day 2: from an older version", "old")
	t.eq(SavedWords.skipped({"evening": 2, "day": 1, "why": "broken"}), "Evening 2, day 1: the file's damaged", "broken")
