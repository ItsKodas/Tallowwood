class_name CharacterPanel
extends ChunkyPanel

# Me, with what I'm wearing, my backpack beside me, and crafting beside that. The Backpack key opens it with crafting folded
# away, and the Craft key with it showing. With it open, the key for what's showing closes it and the other one switches, and
# the buttons that do the same say which key.
#
# In a small window I step out of the way while crafting shows, and in the smallest crafting goes under my backpack.

signal closed
# The button that folds crafting away or brings it back.
signal fold_pressed

const ME := Vector2(128.0, 330.0)
const FIRST_TURN := 0.35
const COLUMNS := 4
# With crafting under it.
const WIDE_COLUMNS := 8
const ROOM := 14.0
const GAP := 16
const PACK_GAP := 10
const HINT_WIDE := 190.0

var pack_row := SlotRow.new(COLUMNS)
var back_slot: WearSlot
# Which backpack, and how full: so the box beside me and the slots here don't both just say Backpack.
var title := Chunky.label("", Chunky.TITLE)
var crafting: CraftPanel
var shows_crafting := false:
	set(value):
		shows_crafting = value
		_goes_to_crafting = value
		stands_from = NAN
		_show_fold()
# Why I can't craft where I am, or "". It folds crafting away, and the button says why.
var why_not := "":
	set(value):
		if why_not != value:
			why_not = value
			if why_not != "":
				shows_crafting = false
			_show_fold()
# How far across it starts at least, to leave the orders showing. It's worked out again only as it opens or folds, so an order
# coming in never moves it.
var stands_from := NAN
# How much of the screen it may have.
var room := Vector2(INF, INF)
# How tall it may be from where it's put. What doesn't fit scrolls.
var at_most := INF:
	set(value):
		at_most = value
		_arrange()

var _folks: Folks
var _sides := BoxContainer.new()
var _scroll: ChunkyScroll
var _myself_part: Control
var _heading: HBoxContainer
var _hint := Chunky.paragraph("Drag things around. Hold Shift and click a stack to send it across.", HINT_WIDE, Brush.WORDS - 1, Chunky.FAINT)
var _close: ChunkyButton
var _fold := ChunkyButton.new([], func(): fold_pressed.emit())
var _me := Portrait.new(Portrait.WHOLE, ME, FIRST_TURN)
var _in_hand := ""
# Crafting's just been opened, so if it's under my backpack it's scrolled to, once.
var _goes_to_crafting := false
var _back := ""


func _init(folks: Folks, hands: Hands) -> void:
	_folks = folks
	pack_row.list = "pack"
	pack_row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	# Crafting has a Close of its own, so the one that's seen always says the key that does it.
	_close = ChunkyButton.new([{"words": "Close"}, Keys.part("backpack")], func(): closed.emit())
	_fold.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# It asks for as much as it's ever been given, so it's never given more.
	_hint.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_myself_part = _myself()
	crafting = CraftPanel.new(folks, hands)
	crafting.closed.connect(func(): closed.emit())
	_heading = Chunky.row([title, _close], 10)
	var pack := Chunky.stack([_heading, pack_row, _hint, _fold], PACK_GAP)
	for side in [_myself_part, pack, crafting]:
		_sides.add_child(side)
	_sides.add_theme_constant_override("separation", GAP)
	_sides.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll = ChunkyScroll.new(_sides)
	super([_scroll], ROOM)
	_show_fold()
	refresh()


func _show_fold() -> void:
	crafting.visible = shows_crafting
	_close.visible = not shows_crafting
	_fold.parts = [{"icon": "left"}, {"words": "Hide crafting"}, Keys.part("backpack")] if shows_crafting else [{"words": "Crafting"}, Keys.part("craft"), {"icon": "right"}]
	_fold.disabled = why_not != ""
	_fold.tooltip_text = why_not
	if shows_crafting:
		crafting.refresh()
	_arrange()


# How wide my backpack's side is, with its slots this many across.
func _pack_wide(across: int) -> float:
	return [title, _hint, _fold].reduce(func(most, part): return maxf(most, part.get_combined_minimum_size().x), pack_row.wide_with(across))


# Side by side if there's room for me too, then without me, and then one under the other.
func _arrange() -> void:
	if not is_inside_tree():
		return
	# Whole units, as everything in it is, or it would scroll by part of one.
	var space := Vector2(room.x, floorf(at_most)) - Vector2.ONE * ROOM * 2.0
	var beside := _pack_wide(COLUMNS) + GAP + crafting.fullest().x
	var is_under := shows_crafting and beside > space.x
	_myself_part.visible = not shows_crafting or _myself_part.get_combined_minimum_size().x + GAP + beside <= space.x
	# The hint's the first thing to go when it's short of room.
	var pack_high: float = [_heading, pack_row, _hint, _fold].reduce(func(sum, part): return sum + part.get_combined_minimum_size().y + PACK_GAP, -PACK_GAP)
	_hint.visible = not is_under and pack_high <= space.y
	# As tall with no Close in it, so the slots under it stay put.
	_heading.custom_minimum_size.y = _close.get_combined_minimum_size().y
	if _sides.vertical != is_under:
		_sides.vertical = is_under
	pack_row.columns = WIDE_COLUMNS if is_under else COLUMNS
	crafting.at_most = INF if is_under else space.y
	_scroll.at_most = space.y


# As big as it gets in the room it has, with crafting showing and plenty being made. It's put where that would go, so folding
# crafting away or bringing it back moves nothing.
func fullest() -> Vector2:
	var me := _myself_part.get_combined_minimum_size()
	var making := crafting.fullest()
	var folded := me.x + GAP + _pack_wide(COLUMNS)
	var beside := _pack_wide(COLUMNS) + GAP + making.x
	var space := room.x - ROOM * 2.0
	var out := Vector2(me.x + GAP + beside, maxf(me.y, making.y))
	if beside > space:
		out = Vector2(maxf(folded, making.x + ChunkyScroll.ROOM + ChunkyScroll.BAR), INF)
	elif out.x > space:
		out.x = maxf(folded, beside)
	return (out + Vector2.ONE * ROOM * 2.0).min(room)


# How tall it needs to be for what matters on the crafting side to show.
func least_high() -> float:
	return crafting.least_high() + ROOM * 2.0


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
	_show_mine()
	# Not before it's been laid out, and able to scroll.
	if _goes_to_crafting and is_finite(at_most) and _sides.vertical == (crafting.position.y > 0.0):
		_scroll.scroll_vertical = roundi(crafting.position.y)
		_goes_to_crafting = _sides.vertical and _scroll.is_long() and _scroll.scroll_vertical == 0


# Something's changed. Crafting looks for itself between times.
func refresh() -> void:
	_show_mine()
	if shows_crafting:
		crafting.refresh()


func _show_mine() -> void:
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
