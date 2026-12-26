class_name CharacterPanel
extends ChunkyPanel

# Me, with what I'm wearing, my backpack beside me, and crafting under that. The Backpack key opens it with crafting folded
# away, and the Craft key with it showing. With it open, the key for what's showing closes it and the other one switches, and
# the buttons that do the same say which key.
#
# It's as wide either way, so it stays in the middle and only grows downwards. In a small window I step out of the way while
# crafting shows.

signal closed
# The button that folds crafting away or brings it back.
signal fold_pressed

const ME := Vector2(128.0, 330.0)
const FIRST_TURN := 0.35
const COLUMNS := 8
# In a window too narrow for that.
const FEW_COLUMNS := 4
const ROOM := 14.0
const GAP := 16
const PACK_GAP := 10
# Between the end of my slots and the button beside them, at least.
const FOLD_GAP := 14
const BAR_WIDE := ChunkyScroll.ROOM + ChunkyScroll.BAR
const HINT_WIDE := 440.0

var pack_row := SlotRow.new(COLUMNS)
var back_slot: WearSlot
# Which backpack, and how full: so the box beside me and the slots here don't both just say Backpack.
var title := Chunky.label("", Chunky.TITLE)
var crafting: CraftPanel
var shows_crafting := false:
	set(value):
		shows_crafting = value
		_goes_to_crafting = value
		_show_fold()
# Why I can't craft where I am, or "". It folds crafting away, and the button says why.
var why_not := "":
	set(value):
		if why_not != value:
			why_not = value
			if why_not != "":
				shows_crafting = false
			_show_fold()
# How much of the screen it may have.
var room := Vector2(INF, INF)
# How tall it may be from where it's put. What doesn't fit scrolls.
var at_most := INF:
	set(value):
		at_most = value
		_arrange()

var _folks: Folks
var _sides: HBoxContainer
# My backpack, with crafting under it.
var _side: VBoxContainer
# My slots, with the button that folds crafting beside them, or under them if there's no room.
var _slots_and_fold := BoxContainer.new()
var _scroll: ChunkyScroll
var _myself_part: Control
var _heading: HBoxContainer
var _hint := Chunky.paragraph("Drag things around. Hold Shift and click a stack to send it across.", HINT_WIDE, Brush.WORDS - 1, Chunky.FAINT)
var _close: ChunkyButton
var _fold := ChunkyButton.new([], func(): fold_pressed.emit())
var _me := Portrait.new(Portrait.WHOLE, ME, FIRST_TURN)
var _in_hand := ""
# Crafting's just been opened, so if it all scrolls, the button that makes things is scrolled to, once.
var _goes_to_crafting := false
var _back := ""


func _init(folks: Folks, hands: Hands) -> void:
	_folks = folks
	pack_row.list = "pack"
	pack_row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_close = ChunkyButton.new([{"words": "Close"}, Keys.part("backpack")], func(): closed.emit())
	_fold.size_flags_horizontal = Control.SIZE_SHRINK_END | Control.SIZE_EXPAND
	_fold.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# It asks for as much as it's ever been given, so it's never given more.
	_hint.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_myself_part = _myself()
	crafting = CraftPanel.new(folks, hands)
	_heading = Chunky.row([title, _close], 10)
	for part in [pack_row, _fold]:
		_slots_and_fold.add_child(part)
	_slots_and_fold.add_theme_constant_override("separation", FOLD_GAP)
	_slots_and_fold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_side = Chunky.stack([Chunky.stack([_heading, _slots_and_fold, _hint], PACK_GAP), crafting], GAP)
	_sides = Chunky.row([_myself_part, _side], GAP)
	_scroll = ChunkyScroll.new(_sides)
	super([_scroll], ROOM)
	_show_fold()
	refresh()


# For the guide to point at.
func close_button() -> Control:
	return _close


func _show_fold() -> void:
	crafting.visible = shows_crafting
	_close.parts = [{"words": "Close"}, Keys.part("craft" if shows_crafting else "backpack")]
	_fold.parts = _fold_says(shows_crafting)
	_fold.disabled = why_not != ""
	_fold.tooltip_text = why_not
	if shows_crafting:
		crafting.refresh()
	_arrange()


static func _fold_says(is_open: bool) -> Array:
	return [{"words": "Hide crafting"}, Keys.part("backpack")] if is_open else [{"words": "Crafting"}, Keys.part("craft")]


# How wide my backpack's side is, whether or not crafting's under it, with room for the bar that scrolls it all.
func _side_wide() -> float:
	return maxf(crafting.fullest().x, _line_wide()) + BAR_WIDE


# My slots and the button beside them, with room for the most it says, so it's as wide either way.
func _line_wide() -> float:
	var brush := Brush.new(self)
	var says := maxf(brush.line_size(_fold_says(true)).x, brush.line_size(_fold_says(false)).x)
	return ceilf(pack_row.wide_with(COLUMNS) + FOLD_GAP + ceilf(says + ChunkyButton.PAD.x * 2.0))


# How tall my backpack's part is, without the hint.
func _pack_high() -> float:
	return _heading.get_combined_minimum_size().y + PACK_GAP + _slots_and_fold.get_combined_minimum_size().y


# Me and my backpack side by side, or only my backpack while crafting's under it if there isn't room for me too.
func _arrange() -> void:
	if not is_inside_tree():
		return
	# Whole units, as everything in it is, or it would scroll by part of one.
	var space := Vector2(room.x, floorf(at_most)) - Vector2.ONE * ROOM * 2.0
	var wide := _side_wide()
	_myself_part.visible = not shows_crafting or _myself_part.get_combined_minimum_size().x + GAP + wide <= space.x
	var left := space.x - (_myself_part.get_combined_minimum_size().x + GAP if _myself_part.visible else 0.0)
	pack_row.columns = COLUMNS if pack_row.wide_with(COLUMNS) + BAR_WIDE <= left else FEW_COLUMNS
	_slots_and_fold.vertical = _line_wide() + BAR_WIDE > left
	# The hint's the first thing to go when it's short of room.
	var high := _pack_high() + (GAP + crafting.fullest().y if shows_crafting else 0.0)
	_hint.visible = high + PACK_GAP + _hint.get_combined_minimum_size().y <= space.y
	# If even the least of it doesn't fit, only the whole menu scrolls, never one inside the other.
	var under := space.y - _pack_high() - GAP
	crafting.at_most = under if under >= crafting.shortest() else INF
	# Without me it takes my room too, so it's as wide as before and still in the middle.
	var side := minf(wide, left) if _myself_part.visible or is_inf(left) else minf(wide + GAP + _myself_part.get_combined_minimum_size().x, left)
	# The bar goes in the room left for it, or the menu would get wider as it starts to scroll.
	_scroll.at_most = space.y
	_side.custom_minimum_size.x = side - (BAR_WIDE if _scroll.is_long() else 0.0)


# As big as it gets in the room it has, with crafting showing and plenty being made. It's put where that would go, so folding
# crafting away or bringing it back moves nothing.
func fullest() -> Vector2:
	var me := _myself_part.get_combined_minimum_size()
	var out := Vector2(me.x + GAP + _side_wide(), maxf(me.y, _pack_high() + GAP + crafting.fullest().y))
	return (out + Vector2.ONE * ROOM * 2.0).min(room)


# How tall it needs to be for what matters on the crafting side to show.
func least_high() -> float:
	return _pack_high() + GAP + crafting.least_high() + ROOM * 2.0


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
	if _goes_to_crafting and is_finite(at_most) and crafting.position.y > 0.0 and _scroll.size.y <= _scroll.at_most:
		# Only as far as it takes, so Close stays in view if it can.
		var past := ceili(crafting.position.y + crafting.high_to_make() - _scroll.size.y)
		_scroll.scroll_vertical = maxi(past, 0)
		_goes_to_crafting = past > 0 and _scroll.is_long() and _scroll.scroll_vertical == 0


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
	pack_row.sips = me.get("sips", 0)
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
