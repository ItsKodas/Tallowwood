class_name StoragePanel
extends ChunkyPanel

# What's in a crate, a rack, a bay or some shelves. Clicking a stack takes it out, and clicking one in the hotbar puts it
# in. The right button moves one.

signal closed

const HINT := "Click to move a stack, or right click for one. " + Clicks.HINT + "."

const PALLET_HINT := "Click a stack to take it, or right click for one. The pallet's gone once it's empty."

var id: int
var _slots: SlotRow
var _is_pallet := false
var _who := Chunky.label("")
var _switch := ChunkyButton.new([])


func _init(build_id: int) -> void:
	id = build_id
	var build: Dictionary = Session.state.builds[id]
	# A pallet only gets unpacked.
	_is_pallet = Things.is_loose(build.what)
	_slots = SlotRow.new(4)
	_slots.fit_to(build.slots.size())
	_slots.clicked.connect(func(slot, is_right):
		var stack: Variant = _slots.slots[slot]
		if stack != null:
			Session.ask("fetch", {"id": id, "slot": slot, "many": Clicks.of_stack(stack.count, is_right)}))
	_slots.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var put_matching := ChunkyButton.new([{"words": "Put in what matches"}, {"key": "F"}], func(): Session.ask("store_matching", {"id": id}), true)
	put_matching.tooltip_text = "Everything you're carrying that's already in here"
	var put_all := ChunkyButton.new([{"words": "Put everything in"}], func(): Session.ask("store_all", {"id": id}))
	_who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_switch.pressed.connect(func(): Session.ask("private", {"id": id, "is_private": not _is_private()}))
	var close := ChunkyButton.new([{"words": "Close"}, {"key": "E"}], func(): closed.emit())
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	var all := ChunkyButton.new([{"words": "Take everything"}, {"key": "F"}], take_all, true)
	var parts := [Chunky.label(Things.BUILDS[build.what].name, Chunky.TITLE), _slots, Chunky.paragraph(PALLET_HINT if _is_pallet else HINT, 300.0, Brush.WORDS - 1, Chunky.FAINT)]
	super(parts + ([Chunky.row([all])] if _is_pallet else [Chunky.row([_who, _switch]), Chunky.row([put_matching, put_all])]) + [close])
	for unused in [_who, _switch, put_matching, put_all] if _is_pallet else [all]:
		unused.queue_free()
	refresh()


func press_f() -> void:
	if _is_pallet:
		take_all()
	else:
		Session.ask("store_matching", {"id": id})


# As much as I've room for.
func take_all() -> void:
	var full := range(_slots.slots.size()).filter(func(i): return _slots.slots[i] != null)
	var fits := full.filter(func(i): return Bag.room_for(Session.my_bar(), _slots.slots[i].item) > 0)
	# If nothing fits, asking for one of them says why.
	for i in full.slice(0, 1) if fits.is_empty() else fits:
		Session.ask("fetch", {"id": id, "slot": i, "many": Things.STACK})


# Someone may have just taken it down.
func refresh() -> void:
	if not Session.state.builds.has(id):
		return
	_slots.slots = Session.state.builds[id].slots
	if _is_pallet:
		return
	_who.text = "Private" if _is_private() else "Drivers can buy these"
	_switch.parts = [{"words": "Let drivers buy" if _is_private() else "Make private"}]


func _is_private() -> bool:
	return Session.state.builds.has(id) and Session.state.builds[id].get("is_private", false)


# One of my own was clicked.
func put_in(slot: int, is_right: bool) -> void:
	var stack: Variant = null if _is_pallet else Session.my_bar()[slot]
	if stack != null:
		Session.ask("store", {"id": id, "slot": slot, "many": Clicks.of_stack(stack.count, is_right)})
