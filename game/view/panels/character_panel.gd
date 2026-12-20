class_name CharacterPanel
extends ChunkyPanel

# What the backpack key (B) opens: me, with what I'm wearing, and my backpack beside me. Crafting is on C.

signal closed
signal crafting_pressed

const ME := Vector2(128.0, 330.0)
const FIRST_TURN := 0.35
const COLUMNS := 4

var pack_row := SlotRow.new(COLUMNS)
var back_slot: WearSlot
# Which backpack, and how full: so the box beside me and the slots here don't both just say Backpack.
var title := Chunky.label("", Chunky.TITLE)

var _folks: Folks
var _me := Portrait.new(Portrait.WHOLE, ME, FIRST_TURN)
var _in_hand := ""
var _back := ""


func _init(folks: Folks) -> void:
	_folks = folks
	pack_row.list = "pack"
	pack_row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var close := ChunkyButton.new([{"words": "Close"}, Keys.part("backpack")], func(): closed.emit())
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	var crafting := ChunkyButton.new([{"words": "Crafting"}, Keys.part("craft")], func(): crafting_pressed.emit())
	crafting.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var hint := Chunky.paragraph("Drag things around. Hold Shift and click a stack to send it across.", 190.0, Brush.WORDS - 1, Chunky.FAINT)
	var pack := Chunky.stack([Chunky.row([title, close], 10), pack_row, hint, crafting], 10)
	super([Chunky.row([_myself(), pack], 16)])
	refresh()


func _myself() -> Control:
	var look: Dictionary = Session.state.people[Session.me].look
	_me.can_turn = true
	# Their elbows go behind the boxes beside them.
	_me.show_behind_parent = true
	_me.mouse_filter = Control.MOUSE_FILTER_STOP
	_me.tooltip_text = "Drag to turn around"
	_me.wear(look)
	var worn := []
	var filled := Looks.filled(look)
	for one in [["Hat", "head", "hat"], ["Shirt", "top", "top"], ["Pants", "pants", "pants"], ["Shoes", "boots", "shoes"]]:
		var is_empty: bool = filled[one[2]] == "none"
		var shot := LookShot.new(one[1])
		add_child(shot, false, Node.INTERNAL_MODE_FRONT)
		shot.show_look(filled)
		worn.append(WearSlot.new(one[0], null if is_empty else shot.get_texture(), Creator.NAMES[one[2]].get(filled[one[2]], "")))
	back_slot = WearSlot.new("Backpack", null, "")
	back_slot.cells = Vector2i(29, 29)
	var out := Chunky.row([Chunky.stack(worn, 6), _me, Chunky.stack([back_slot], 6)], 0)
	out.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return out


func _process(_delta: float) -> void:
	var holds := _folks.held if Person._is_tool(_folks.held) else ""
	if holds != _in_hand:
		_in_hand = holds
		_me.figure.carry(holds)
	refresh()


func refresh() -> void:
	if not Session.is_in():
		return
	var me: Dictionary = Session.state.people[Session.me]
	pack_row.slots = me.get("pack", [])
	pack_row.usable = Carry.room_in(Carry.copy(me))
	var back: String = me.get("back", "")
	if Things.ITEMS.has(back):
		var used: int = pack_row.slots.size() - pack_row.slots.count(null)
		var words := "%s %d/%d" % [Things.ITEMS[back].name, used, pack_row.usable]
		if title.text != words:
			title.text = words
	if back != _back and Things.ITEMS.has(back):
		_back = back
		back_slot.show_picture(Icons.texture(back), "%s, %d slots. Drag another backpack here to swap" % [Things.ITEMS[back].name, Carry.slots_of(back)], 2.0)
