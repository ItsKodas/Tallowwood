class_name CharacterPanel
extends ChunkyPanel

# The left of what Tab opens: me, with what I'm wearing, and my backpack under me. Crafting is on C. The phone beside it
# has the Close.

signal crafting_pressed

const ME := Vector2(78.0, 200.0)
const FIRST_TURN := 0.35
const COLUMNS := 4
# The backpack's grid always has this many rows, so a bigger backpack fills it in and moves nothing.
const PACK_ROWS := 4
# The worn boxes are smaller than they'd be alone, so five fit in a row about as wide as the grid.
const WORN_CELLS := Vector2i(19, 19)
# The pictures in the clothes boxes, a little smaller than they are in the big boxes they were drawn for.
const WORN_PICTURE := 0.8
# The least tall I get when the window is short, and the most tall otherwise (ME).
const ME_LEAST := 64.0

var pack_row := SlotRow.new(COLUMNS)
var back_slot: WearSlot
# Which backpack, and how full: so the box beside me and the slots here don't both just say Backpack.
var title := Chunky.label("", Chunky.TITLE)

var _folks: Folks
var _me := Portrait.new(Portrait.WHOLE, ME, FIRST_TURN)
var _in_hand := ""
var _back := ""
var _column: VBoxContainer
var _worn: HBoxContainer
var _grid_room: VBoxContainer
var _hint: PixelLabel
# How much of the window the screen has. Set by whoever places it; while it's empty I'm my full height.
var room := Vector2.ZERO:
	set(value):
		# Main places it every frame, and fitting re-wraps the hint, so only a change is fitted.
		if value == room:
			return
		room = value
		if is_node_ready():
			_fit()


func _init(folks: Folks) -> void:
	_folks = folks
	pack_row.list = "pack"
	pack_row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pack_row.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var crafting := ChunkyButton.new([{"words": "Crafting"}, Keys.part("craft")], func(): crafting_pressed.emit())
	crafting.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	# A longer name is trimmed, never widens the column.
	title.can_trim = true
	title.size_flags_horizontal = Control.SIZE_FILL
	_hint = Chunky.paragraph("Drag things around. Hold Shift and click a stack to send it across.", 100.0, Brush.WORDS - 1, Chunky.FAINT)
	_grid_room = Chunky.stack([pack_row], 0)
	_column = Chunky.stack([title, _myself(), _worn, _grid_room, _hint, crafting], 6)
	super([_column])
	refresh()


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit()


# The column is as wide as the wider of the grid and the worn row, and as tall for the grid as its biggest backpack.
func _fit() -> void:
	var each := Pixels.of(self)
	var grid := (Vector2(COLUMNS, PACK_ROWS) * (SlotRow.CELL + SlotRow.GAP) - Vector2.ONE * SlotRow.GAP) * each
	_grid_room.custom_minimum_size.y = grid.y
	var wide := maxf(grid.x, _worn.get_combined_minimum_size().x)
	_column.custom_minimum_size.x = wide
	_hint.wraps_at = wide
	_hint.fit()
	# Whatever else is here is fixed, so a short window takes it out of me.
	if room.y > 0.0:
		var others := _column.get_combined_minimum_size().y + 28.0 - _me.custom_minimum_size.y
		_me.custom_minimum_size.y = clampf(room.y - others, ME_LEAST, ME.y)
	else:
		_me.custom_minimum_size.y = ME.y


func _myself() -> Control:
	var look: Dictionary = Session.state.people[Session.me].look
	_me.can_turn = true
	_me.mouse_filter = Control.MOUSE_FILTER_STOP
	_me.tooltip_text = "Drag to turn around"
	_me.wear(look)
	_me.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var worn := []
	for one in [["Hat", "head", "hat"], ["Shirt", "top", "top"], ["Pants", "pants", "pants"], ["Boots", "boots", ""]]:
		var is_empty: bool = look.get(one[2], "") == "none"
		var shot := LookShot.new(one[1])
		add_child(shot, false, Node.INTERNAL_MODE_FRONT)
		shot.show_look(look)
		var box := WearSlot.new(one[0], null if is_empty else shot.get_texture(), "Work boots" if one[2] == "" else Creator.NAMES[one[2]][look[one[2]]])
		box.cells = WORN_CELLS
		if not is_empty:
			box.show_picture(shot.get_texture(), box.tooltip_text, WORN_PICTURE)
		worn.append(box)
	back_slot = WearSlot.new("Backpack", null, "")
	back_slot.cells = WORN_CELLS
	worn.append(back_slot)
	_worn = Chunky.row(worn, 0)
	_worn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return _me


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
		back_slot.show_picture(Icons.texture(back), "%s, %d slots. Drag another backpack here to swap" % [Things.ITEMS[back].name, Carry.slots_of(back)])
