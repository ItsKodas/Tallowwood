class_name SleepPanel
extends ChunkyPanel

# Making sure before lying down for the night, since it's easy to press Z or click a bed by mistake.

signal closed
signal sure(bed: int)

const WIDTH := 300.0
const ABOUT := "Once half of everyone here is asleep, the night goes faster. You can get up again with Z."

# Which bed, or 0 for the ground where I am.
var bed: int


func _init(bed_id: int) -> void:
	bed = bed_id
	var yes := ChunkyButton.new([{"icon": "bed"}, {"words": "Sleep"}, {"key": "Z"}], func(): sure.emit(bed))
	yes.is_main = true
	var no := ChunkyButton.new([{"words": "Not yet"}, {"key": "Esc"}], func(): closed.emit())
	var title := "Go to sleep in this bed?" if bed != 0 else "Go to sleep here?"
	super([Chunky.label(title, Chunky.TITLE), Chunky.paragraph(ABOUT, WIDTH, Brush.WORDS - 1, Chunky.FAINT), Chunky.row([yes, no], 10)])


# Nothing to ask once I'm asleep, or the bed's gone or someone else is in it.
func refresh() -> void:
	var state := Session.state
	var is_gone: bool = bed != 0 and (not state.builds.has(bed) or state.people.keys().any(func(one): return one != Session.me and state.people[one].get("bed", 0) == bed))
	if state.people[Session.me].asleep or is_gone:
		closed.emit()
