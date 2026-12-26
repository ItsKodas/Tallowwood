class_name BinPanel
extends ChunkyPanel

# What's in a wheelie bin. Clicking or dragging anything of mine throws it out, and the same the other way takes it back, till
# the bin's emptied at the end of the day. Anything dear asks first.

signal closed

const HINT := "Click or drag something in to throw it out, or back out to keep it. It's emptied at the end of each day."
const ASK := "Throw out %s?"
const WORTH := "Worth about $%d. You can take it back till the end of the day."
const NO_PRICE := "You can take it back till the end of the day."
const YES := "Throw it out"
const NO := "Keep it"
const WASTE := "Throw out what's gone off"
const PLATES := "Throw out the plates"
const COLUMNS := 8

var id: int
# My backpack, so it can be thrown out of as well as the hotbar.
var pack_row := SlotRow.new(COLUMNS)
# {list, slot, many, item} waiting on a yes, or {}.
var asking := {}
var yes_button: ChunkyButton
var no_button: ChunkyButton
var _slots := SlotRow.new(COLUMNS)
var _ask_words := Chunky.label("", Chunky.TITLE)
var _worth_words := Chunky.paragraph("", 300.0)
var _question: Control
var _usual: Control
var _waste: ChunkyButton
var _plates: ChunkyButton


func _init(build_id: int) -> void:
	id = build_id
	_slots.fit_to(Bin.HOLDS)
	_slots.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_slots.clicked.connect(func(slot, is_right):
		var stack: Variant = _slots.slots[slot]
		if stack != null:
			Session.ask("bin_take", {"id": id, "slot": slot, "many": Clicks.of_stack(stack.count, is_right), "item": stack.item}))
	pack_row.list = "pack"
	pack_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pack_row.clicked.connect(func(slot, is_right): _click("pack", slot, is_right))
	_waste = ChunkyButton.new([{"words": WASTE}], func(): Session.ask("bin", {"id": id}))
	_plates = ChunkyButton.new([{"words": PLATES}], func(): Session.ask("bin_plates", {"id": id}))
	var close := ChunkyButton.new([{"words": "Close"}, {"key": "Esc"}], func(): closed.emit())
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	yes_button = ChunkyButton.new([{"words": YES}], _throw_it)
	no_button = ChunkyButton.new([{"words": NO}], stop_asking)
	no_button.is_main = true
	_question = Chunky.stack([_ask_words, _worth_words, Chunky.row([yes_button, no_button], 10)], 6)
	_question.visible = false
	var pack := Chunky.stack([Chunky.label("Your backpack", Brush.WORDS - 1, Chunky.FAINT), pack_row], 4)
	_usual = Chunky.stack([Chunky.paragraph(HINT, 300.0, Brush.WORDS - 1, Chunky.FAINT), pack, Chunky.row([_waste, _plates, gap, close])])
	super([Chunky.label(Things.BUILDS[Bin.WHAT].name, Chunky.TITLE), _slots, _question, _usual])
	refresh()


# Has a stack dragged out of the bin, or out of my backpack, follow the mouse.
func drag_with(drag: SlotDrag) -> void:
	pack_row.drag_started.connect(func(slot): drag.start("pack", pack_row, slot))
	_slots.drag_started.connect(func(slot): drag.start("store", _slots, slot))


# Where a dragged stack can go while this is open, for SlotDrag, as with StoragePanel.
func drag_targets() -> Array:
	return [{"list": "pack", "row": pack_row}, {"list": "store", "area": self, "lands": _slots}]


func refresh() -> void:
	if not Session.is_in() or not Session.state.builds.has(id):
		return
	var me: Dictionary = Session.state.people[Session.me]
	pack_row.slots = me.get("pack", [])
	pack_row.sips = me.get("sips", 0)
	pack_row.usable = Carry.room_in(Carry.copy(me))
	_slots.slots = Bin.rubbish(Session.state.builds[id])
	_waste.visible = Homestead.has_waste(me)
	_plates.visible = not me.get("plates", []).is_empty()
	# What it's asking about has gone from there.
	if not asking.is_empty() and not _is_still_there():
		stop_asking()


# One of my hotbar's was clicked.
func put_in(slot: int, is_right: bool) -> void:
	_click("bar", slot, is_right)


# A right click never throws a tool out: a plain click or a drag does.
func _click(list: String, slot: int, is_right: bool) -> void:
	var stack: Variant = _mine(list)[slot]
	if stack == null or is_right and Hands.stays_with_me(stack.item):
		return
	var many := Clicks.of_stack(stack.count, is_right)
	if not asks_first(list, slot, many):
		Session.ask("bin_put", {"id": id, "list": list, "slot": slot, "many": many, "item": stack.item})


# Whether this has to be asked about before it goes in, and if so it's being asked. Ctrl and Shift take more than the one stack.
func asks_first(list: String, slot: int, many: int) -> bool:
	var row := _mine(list)
	if slot >= row.size() or row[slot] == null:
		return false
	var item: String = row[slot].item
	many = mini(many, Bag.count(row, item))
	if not Bin.is_dear(item, many):
		stop_asking()
		return false
	asking = {"id": id, "list": list, "slot": slot, "many": many, "item": item}
	_ask_words.text = ASK % ("the " + Things.ITEMS[item].name.to_lower() if many == 1 else Things.some(item, many))
	var worth := Bin.worth(item, many)
	_worth_words.text = WORTH % worth if worth > 0 else NO_PRICE
	# As big as what it covers, so the window and the slots in it stay put.
	if _usual.visible:
		_question.custom_minimum_size = _usual.size
	_question.visible = true
	_usual.visible = false
	return true


func stop_asking() -> void:
	asking = {}
	_question.visible = false
	_usual.visible = true


func _throw_it() -> void:
	var what := asking
	stop_asking()
	if not what.is_empty():
		Session.ask("bin_put", what)


func _mine(list: String) -> Array:
	return Session.my_bar() if list == "bar" else Session.state.people[Session.me].get("pack", [])


func _is_still_there() -> bool:
	var row := _mine(asking.list)
	return asking.slot < row.size() and row[asking.slot] != null and row[asking.slot].item == asking.item
