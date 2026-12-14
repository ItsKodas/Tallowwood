class_name StoragePanel
extends ChunkyPanel

# What's in a crate, a rack, a bay or some shelves. Clicking a stack takes it out, and clicking one in the hotbar puts it
# in. The right button moves one.

signal closed

const HINT := "Click to move a stack. Right click to move one."

var id: int
var _slots: SlotRow


func _init(build_id: int) -> void:
	id = build_id
	var build: Dictionary = Session.state.builds[id]
	_slots = SlotRow.new(4)
	_slots.fit_to(build.slots.size())
	_slots.clicked.connect(func(slot, is_right): Session.ask("fetch", {"id": id, "slot": slot, "many": 1 if is_right else Things.STACK}))
	_slots.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var put_all := ChunkyButton.new([{"icon": "crate"}, {"words": "Put everything in"}], func(): Session.ask("store_all", {"id": id}), true)
	var close := ChunkyButton.new([{"words": "Close"}, {"key": "F"}], func(): closed.emit())
	super([Chunky.label(Things.BUILDS[build.what].name, Chunky.TITLE), _slots, Chunky.paragraph(HINT, 300.0, Brush.WORDS - 1, Chunky.FAINT), Chunky.row([put_all, close])])
	refresh()


# Someone may have just taken it down.
func refresh() -> void:
	if not Session.state.builds.has(id):
		return
	_slots.slots = Session.state.builds[id].slots


# One of my own was clicked.
func put_in(slot: int, is_right: bool) -> void:
	if Session.my_bar()[slot] != null:
		Session.ask("store", {"id": id, "slot": slot, "many": 1 if is_right else Things.STACK})
