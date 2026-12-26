class_name StaffCard
extends ChunkyPanel

# One person on Y's Staff tab: what they do, how good they are at it, where, when, what they're paid a day and what they make us a day, with
# anything that needs seeing to, and Edit, which opens their controls. Two fit side by side.

# Their Edit: I'd like to change what they do.
signal edit(name: String)

const GAP := 8
const WIDTH := (TillCard.WIDTH - GAP) / 2.0
const ROOM := 8.0
const WORDS := TillCard.WORDS
const EDIT := "Edit"
# What each line's called, down the left.
const JOB := "Job"
const SKILL := "Skill"
const WORKS_IN := "Works in"
const HOURS := "Hours"
const PAY := "Pay"
const PROFIT := "Profit"
const HOURS_ARE := "%s to %s"
const A_DAY := "$%d a day"
const A_DAY_LOST := "-$%d a day"
# Before their first day's done.
const NEW := "Not known yet"
const PROFIT_IS := "What this worker's serving, restocking, cooking and picking earned you, less pay, on an average day. It counts as things sell, over the last 7 days worked. Watering, tidying and what stock cost you aren't counted."

var who: String
var edit_button: ChunkyButton
# What they make us a day.
var profit: PixelLabel


func _init(name: String, one: Dictionary) -> void:
	who = name
	var state: Dictionary = Session.state
	var zone := Staff.zone_shown(state, one)
	var lines := [
		[JOB, StaffTab.JOB_NAMES.get(one.job, "")],
		[SKILL, skill_words(one)],
		[WORKS_IN, StaffTab.ANYWHERE if zone == Staff.ANYWHERE else state.zones[zone].name],
		[HOURS, HOURS_ARE % [StaffTab.clock(one.start), StaffTab.clock(one.end)]],
		[PAY, A_DAY % (Staff.hours_of(one) * Staff.WAGE)],
	]
	var made: Variant = StaffWorth.a_day(one)
	profit = Chunky.label(profit_words(made), WORDS, Chunky.FAINT if made == null else PlainLook.RATINGS.poor if made < 0 else PlainLook.RATINGS.good)
	var rows := lines.map(func(each): return _line(each[0], Chunky.label(each[1], WORDS)))
	rows[1].tooltip_text = skill_tip(one)
	rows[1].mouse_filter = Control.MOUSE_FILTER_PASS
	var parts := [StaffTab.face_of(name, one, WIDTH - ROOM * 2.0), Chunky.stack(rows, 3)]
	for warning: String in StaffTab.warnings(name, one):
		parts.append(Chunky.paragraph(warning, WIDTH - ROOM * 2.0, WORDS, News.COLORS[News.WARNING]))
	# Cards side by side are as tall as each other, with Edit at the foot of both.
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parts.append(gap)
	edit_button = ChunkyButton.new([{"words": EDIT, "size": WORDS}], func(): edit.emit(who))
	edit_button.pad = StorageApp.Chip.ROOM
	edit_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	edit_button.is_main = StaffTab.wants_post(one)
	var last := _line(PROFIT, profit)
	last.tooltip_text = PROFIT_IS
	last.mouse_filter = Control.MOUSE_FILTER_PASS
	last.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	last.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parts.append(Chunky.row([last, edit_button], 6))
	super([Chunky.stack(parts, 6)], ROOM)
	line = TillCard.EDGE
	custom_minimum_size.x = WIDTH
	size_flags_vertical = Control.SIZE_FILL
	# The list behind it still scrolls.
	mouse_filter = Control.MOUSE_FILTER_PASS


# The step they're on at their job, and for Whatever's needed what at.
static func skill_words(one: Dictionary) -> String:
	var area := Skills.area_of(one)
	var words: String = Skills.STEPS[Skills.step(one, area)]
	return words if Skills.OF_JOB.has(one.job) or Skills.step(one, area) == 0 else "%s, %s" % [words, Skills.NAMES[area].to_lower()]


static func skill_tip(one: Dictionary) -> String:
	return "\n".join(Skills.AREAS.map(func(area): return "%s: %s" % [Skills.NAMES[area], Skills.STEPS[Skills.step(one, area)]]))


static func profit_words(made: Variant) -> String:
	return NEW if made == null else (A_DAY if made >= 0 else A_DAY_LOST) % absi(made)


# What it is, faint, then what it says, lined up with the others.
static func _line(is_what: String, says: PixelLabel) -> TipRow:
	var what := Chunky.label(is_what, WORDS, Chunky.FAINT)
	what.at_least = ceilf(Brush.words_size(WORKS_IN, -1.0, WORDS).x)
	var out := TipRow.new()
	out.add_theme_constant_override("separation", 10)
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Never wider than the card, so two always fit side by side.
	says.can_trim = true
	says.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	out.add_child(what)
	out.add_child(says)
	return out


# A row that can say something as it's pointed at, in the game's own letters.
class TipRow extends HBoxContainer:
	func _make_custom_tooltip(for_text: String) -> Object:
		return PixelLabel.new(for_text, Brush.LIGHT, Brush.WORDS, StaffTab.WIDTH * 0.7)
