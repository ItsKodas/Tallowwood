class_name CharacterPanel
extends ChunkyPanel

# The left of what Tab opens: me, with my clothes stacked down my left and my backpack's box on my right, and my backpack's
# slots under us. Crafting is on C. The phone beside it has the Close.

signal crafting_pressed

const ME := Vector2(78.0, 200.0)
const FIRST_TURN := 0.35
const COLUMNS := 4
# The backpack's grid always has this many rows, so a bigger backpack fills it in and moves nothing.
const PACK_ROWS := 4
# The worn boxes are smaller than they'd be alone, so the column stays narrow.
const WORN_CELLS := Vector2i(19, 19)
# A short window shrinks the clothes boxes, down to this, before anything else.
const WORN_LEAST := 10
const STACK_GAP := 4
# The pictures in the clothes boxes at WORN_CELLS, a little smaller than in the big boxes they were drawn for.
const WORN_PICTURE := 0.8
const HINT := "Drag things around. Hold Shift and click a stack to send it across."

var pack_row := SlotRow.new(COLUMNS)
var back_slot: WearSlot
# Which backpack, and how full: so the box beside me and the slots here don't both just say Backpack.
var title := Chunky.label("", Chunky.TITLE)

var _folks: Folks
var _me := Portrait.new(Portrait.WHOLE, ME, FIRST_TURN)
var _in_hand := ""
var _back := ""
var _column: VBoxContainer
# The four clothes boxes, down my left.
var _stack: VBoxContainer
# The clothes, me and the backpack's box.
var _row: HBoxContainer
var _clothes: Array[WearSlot] = []
var _grid_room: VBoxContainer
# How much of the window the screen has. Set by whoever places it; while it's empty I'm my full height.
var room := Vector2.ZERO:
	set(value):
		# Main places it every frame, and fitting lays out the clothes again, so only a change is fitted.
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
	# How to use it shows when it's pointed at, so the column has room for my clothes beside me.
	pack_row.hint = HINT
	_grid_room = Chunky.stack([pack_row], 0)
	_column = Chunky.stack([title, _myself(), _grid_room, crafting], 6)
	super([_column])
	refresh()


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit()


# The column is as wide as the wider of the grid and the row with me in it, and as tall for the grid as its biggest
# backpack. I'm as tall as my clothes' stack, and a short window shrinks the clothes boxes until it all fits.
func _fit() -> void:
	var each := Pixels.of(self)
	var grid := (Vector2(COLUMNS, PACK_ROWS) * (SlotRow.CELL + SlotRow.GAP) - Vector2.ONE * SlotRow.GAP) * each
	_grid_room.custom_minimum_size.y = grid.y
	for cells in range(WORN_CELLS.x, WORN_LEAST - 1, -1):
		_size_clothes(cells)
		var wide := maxf(grid.x, _row.get_combined_minimum_size().x)
		_column.custom_minimum_size.x = wide
		_me.custom_minimum_size.y = _stack.get_combined_minimum_size().y
		if room.y <= 0.0 or _column.get_combined_minimum_size().y + 28.0 <= room.y:
			return


func _size_clothes(cells: int) -> void:
	for box in _clothes:
		if box.cells.x == cells:
			continue
		box.cells = Vector2i(cells, cells)
		box.scale_picture(WORN_PICTURE * cells / WORN_CELLS.x)
		box._fit()


func _myself() -> Control:
	var look: Dictionary = Session.state.people[Session.me].look
	_me.can_turn = true
	_me.mouse_filter = Control.MOUSE_FILTER_STOP
	_me.tooltip_text = "Drag to turn around"
	_me.wear(look)
	# My elbows go behind the boxes beside me.
	_me.show_behind_parent = true
	for one in [["Hat", "head", "hat"], ["Shirt", "top", "top"], ["Pants", "pants", "pants"], ["Boots", "boots", ""]]:
		var is_empty: bool = look.get(one[2], "") == "none"
		var shot := LookShot.new(one[1])
		add_child(shot, false, Node.INTERNAL_MODE_FRONT)
		shot.show_look(look)
		# Nothing on is a plain box, and pointing at it just says Hat.
		var tip: String = "" if is_empty else "Work boots" if one[2] == "" else Creator.NAMES[one[2]][look[one[2]]]
		var box := WearSlot.new(one[0], null, tip)
		box.captioned = false
		box.cells = WORN_CELLS
		if not is_empty:
			box.show_picture(shot.get_texture(), tip, WORN_PICTURE)
		_clothes.append(box)
	back_slot = WearSlot.new("Backpack", null, "")
	back_slot.captioned = false
	back_slot.cells = WORN_CELLS
	_stack = Chunky.stack(_clothes, STACK_GAP)
	_row = Chunky.row([_stack, _me, Chunky.stack([back_slot], 0)], 0)
	_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_row.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return _row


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
