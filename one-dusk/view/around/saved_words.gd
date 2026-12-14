class_name SavedWords
extends RefCounted

# A saved day in one line: which it is, and when it was saved.

const DAYS := ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
const MONTHS := ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
const WHY := {"old version": "from an older version", "broken": "the file's damaged"}
const JUST_NOW_SECONDS := 60.0
const A_WEEK := 7


# From Session.saved_days(). Once it's over, all that's left is the vote or the questions.
static func day(saved: Dictionary) -> String:
	return "Evening %d, after day %d" % [saved.evening, saved.day - 1] if saved.over else "Evening %d, day %d" % [saved.evening, saved.day]


# From Session.skipped_days.
static func skipped(saved: Dictionary) -> String:
	return "Evening %d, day %d: %s" % [saved.evening, saved.day, WHY[saved.why]]


# zone is how many minutes this PC's clock is ahead of UTC.
static func when(saved_at: float, now: float, zone: int) -> String:
	var then := Time.get_datetime_dict_from_unix_time(int(saved_at) + zone * 60)
	var days_ago := _day_number(now, zone) - _day_number(saved_at, zone)
	if days_ago < 0 or days_ago >= A_WEEK:
		return "%d %s" % [then.day, MONTHS[then.month - 1]]
	if days_ago == 0 and now - saved_at < JUST_NOW_SECONDS:
		return "just now"
	var which: String = "today" if days_ago == 0 else "yesterday" if days_ago == 1 else DAYS[then.weekday]
	return "%s, %d:%02d %s" % [which, posmod(then.hour - 1, 12) + 1, then.minute, "am" if then.hour < 12 else "pm"]


static func _day_number(at: float, zone: int) -> int:
	return floori((at + zone * 60.0) / 86400.0)
