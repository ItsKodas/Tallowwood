class_name SleepPanel
extends ChunkyPanel

# Making sure before lying down for the night, since it's easy to press Z or click a bed by mistake.

signal closed
signal sure(bed: int)
signal taken

const WIDTH := 300.0
const TOGETHER := "Once half of everyone here is asleep, the night goes faster. Once everyone is, it's morning. You can get up again with Z."
const ALONE := "Morning comes once you're asleep."
const EARLY_TOGETHER := "It's early. Once everyone here is asleep, the rest of the day goes by fast. You can get up again with Z."
const EARLY_ALONE := "It's early. The rest of the day goes by fast, then it's morning."
const GROUND := " Sleeping on the ground leaves you sore until noon."

# Which bed, or 0 for the ground where I am.
var bed: int
# A bed I'd walk over to, and where I was when I asked.
var is_over_there := false
var asked_at := Vector2.ZERO


func _init(bed_id: int, walks_from: Variant = null) -> void:
	bed = bed_id
	is_over_there = walks_from != null
	asked_at = walks_from if is_over_there else Vector2.ZERO
	var yes := ChunkyButton.new([{"icon": "bed"}, {"words": "Sleep"}, Keys.part("sleep")], func(): sure.emit(bed))
	yes.is_main = true
	var no := ChunkyButton.new([{"words": "Not yet"}, {"key": "Esc"}], func(): closed.emit())
	var title := "Sleep in that bed?" if is_over_there else "Go to sleep in this bed?" if bed != 0 else "Go to sleep here?"
	var is_alone: bool = Session.state.people.values().filter(func(person): return person.here).size() <= 1
	var is_early: bool = Session.state.hour < Day.CAN_SLEEP_FROM
	var about := (EARLY_ALONE if is_early and is_alone else EARLY_TOGETHER if is_early else ALONE if is_alone else TOGETHER) + (GROUND if bed == 0 else "")
	super([Chunky.label(title, Chunky.TITLE), Chunky.paragraph(about, WIDTH, Brush.WORDS - 1, Chunky.FAINT), Chunky.row([yes, no], 10)])


# Nothing to ask once I'm asleep, or the bed's gone or someone else is in it.
func refresh() -> void:
	var state := Session.state
	var is_gone: bool = bed != 0 and (not state.builds.has(bed) or state.people.keys().any(func(one): return one != Session.me and state.people[one].get("bed", 0) == bed))
	if state.people[Session.me].asleep or is_gone:
		if is_gone and state.builds.has(bed):
			taken.emit()
		closed.emit()
