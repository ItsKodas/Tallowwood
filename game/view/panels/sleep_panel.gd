class_name SleepPanel
extends ChunkyPanel

# Making sure before lying down for the night, since it's easy to press Z or click a bed by mistake. By day it asks when to
# wake up: when a delivery's due, on any hour until the evening, or in the morning.

signal closed
# wake is the hour to get up today, or 0 for in the morning.
signal sure(bed: int, wake: float)
signal taken

const WIDTH := 300.0
const TOGETHER := "Once half of everyone here is asleep, the night goes faster. Once everyone is, it's morning. You can get up again with Z."
const ALONE := "Morning comes once you're asleep."
const WHEN := "When would you like to wake up?"
const EARLY_TOGETHER := "Time goes by fast once everyone here is asleep. You can get up again with {sleep}."
const EARLY_ALONE := "Time goes by fast while you're asleep. You can get up again with {sleep}."
const GROUND := " Sleeping on the ground leaves you sore until noon."
const EARLY_GROUND := " A whole night on the ground leaves you sore until noon."
const DELIVERY := "When the delivery's due, %s"
const A_ROW := 4

# Which bed, or 0 for the ground where I am.
var bed: int
# A bed I'd walk over to, and where I was when I asked.
var is_over_there := false
var asked_at := Vector2.ZERO
# Asked by day, so it stops asking about today once there's none of it left.
var is_early := false


func _init(bed_id: int, walks_from: Variant = null) -> void:
	bed = bed_id
	is_over_there = walks_from != null
	asked_at = walks_from if is_over_there else Vector2.ZERO
	is_early = not Day.wake_hours(Session.state.hour).is_empty()
	var yes := ChunkyButton.new([{"icon": "bed"}, {"words": "In the morning" if is_early else "Sleep"}, Keys.part("sleep")], func(): sure.emit(bed, 0.0))
	yes.is_main = true
	var no := ChunkyButton.new([{"words": "Not yet"}, {"key": "Esc"}], func(): closed.emit())
	var is_alone: bool = Session.state.people.values().filter(func(person): return person.here).size() <= 1
	var title := WHEN if is_early else "Sleep in that bed?" if is_over_there else "Go to sleep in this bed?" if bed != 0 else "Go to sleep here?"
	var about := (EARLY_ALONE if is_early and is_alone else EARLY_TOGETHER if is_early else ALONE if is_alone else TOGETHER)
	if bed == 0:
		about += EARLY_GROUND if is_early else GROUND
	var parts := [Chunky.label(title, Chunky.TITLE), Chunky.paragraph(about.replace("{sleep}", Keys.cap("sleep")), WIDTH, Brush.WORDS - 1, Chunky.FAINT)]
	if is_early:
		parts.append(_times())
	super(parts + [Chunky.row([yes, no], 10)])


# Each time to get up today: when the next delivery's due, then every hour until the evening.
func _times() -> Control:
	var out := Chunky.stack([], 6)
	var due := Pages.next_today(Session.state)
	if due > 0.0:
		out.add_child(ChunkyButton.new([{"icon": "crate"}, {"words": DELIVERY % Day.words(due)}], func(): sure.emit(bed, due)))
	var grid := GridContainer.new()
	grid.columns = A_ROW
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	for hour: float in Day.wake_hours(Session.state.hour):
		var button := ChunkyButton.new([{"words": Day.words(hour)}], func(): sure.emit(bed, hour))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(button)
	out.add_child(grid)
	return out


# Nothing to ask once I'm asleep, or the bed's gone or someone else is in it.
func refresh() -> void:
	var state := Session.state
	var is_gone: bool = bed != 0 and (not state.builds.has(bed) or state.people.keys().any(func(one): return one != Session.me and state.people[one].get("bed", 0) == bed))
	if state.people[Session.me].asleep or is_gone:
		if is_gone and state.builds.has(bed):
			taken.emit()
		closed.emit()
