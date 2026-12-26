class_name ControlsPage
extends VBoxContainer

# Settings' Controls tab: every action in its group, with its key and a spare. Click a cap and press a key or the middle
# or a side mouse button to change it. Esc or a click anywhere stops. Right click empties a spare. The keys nobody can
# change are listed last, greyed.

const WAITING := "Press a key"
const CLASH := "%s is also %s"
const SURE := "Sure?"
const SURE_SAY := "Click again to reset everything"
const MOVED := "%s is now %s"
const DEFAULT := "  Default: %s"
# How long a row moved by another stays lit, and how long Reset all waits for the second click.
const LIT_SECONDS := 3.0
const SURE_SECONDS := 3.0
const COLUMN_GAP := 24
# The keys that never change, what they do, and what pointing at them says.
const FIXED := [
	["Esc", "this menu, and stopping things", "Open this menu. It stops what you're doing, placing or setting first"],
	["F11 / Alt+Enter", "full screen", "Full screen and back"],
	["Left click", "use what's in your hand", "Use what's in your hand. Hold to keep going. Open storage, pick up a pile, or fill the can or your water bottle at the tank or a tap. Ponds fill the can too"],
	["Right click", "put it away", "Put what's in your hand in storage, or on the ground. Tools stay with you. In build mode it cancels the plan you're pointing at"],
	["Right drag", "look around in build mode", "In build mode, drag with the right button to move the view"],
	["Wheel", "the hotbar; Ctrl + wheel zooms", "Pick from the hotbar. Hold Ctrl and scroll to zoom"],
	["Ctrl / Shift + click", "10, 100, or both for 1,000", "Click for 10 at once, Shift for 100, or both for 1,000"],
	["Shift + drag", "a line; Ctrl + Shift an area", "Drag to draw a line or water a row. Ctrl + Shift for an area. With nothing picked in build mode, it draws a box"],
	["Shift + click a stack", "send it across", "Send a whole stack to the other side"],
	["Ctrl + Z", "undo", "Take back the string you just hung"],
	["Enter", "yes", "Say yes to what's asked"],
]
# Build mode's one switch, at the top of its group: the walking keys move the view there, and the Pan keys walk.
const SWAP := "Swap with walking"
const SWAP_TIP := "In build mode, the walking keys move the view and the Pan keys walk. On foot nothing changes"
const HOTBAR := ["hotbar_1", "hotbar_2", "hotbar_3", "hotbar_4", "hotbar_5", "hotbar_6", "hotbar_7", "hotbar_8", "hotbar_9"]

# Reset all, for the Settings panel to put beside Back.
var reset_all: ChunkyButton
# The Fixed group's title, the last thing to scroll to.
var fixed_title: PixelLabel
# Swap with walking's On / Off.
var swap: ChunkyButton

var _help: Callable
# What I last put in the strip.
var _said := ""
# {"id", "slot"} of the cap waiting for a key, or empty.
var _waiting := {}
# id -> [main cap, spare cap]; the hotbar's have only a main.
var _caps := {}
# id -> its row, which lights when another moved it.
var _rows := {}
# id -> seconds left lit.
var _lit := {}
var _groups := {}
var _resets := {}
var _columns := Chunky.row([], COLUMN_GAP)
var _two := true
var _sure_left := 0.0
var _version := -1
# How many of my rows and caps the pointer is in.
var _over := 0
# The names, and the room each cap sits in, so they line up. Measured again when the UI size changes.
var _names: Array[PixelLabel] = []
var _slots: Array[Control] = []


# help says things in the strip along the bottom of the panel.
func _init(help: Callable) -> void:
	_help = help
	add_theme_constant_override("separation", 18)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for group: String in Keys.GROUPS:
		_groups[group] = _group(group)
	add_child(_columns)
	add_child(_fixed())
	reset_all = ChunkyButton.new([{"words": "Reset all"}], _press_reset_all)
	reset_all.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_lay_out(true)
	_measure()
	_refresh()


func _ready() -> void:
	get_window().size_changed.connect(_refit)
	_refit()


func _refit() -> void:
	_measure()
	_check_width.call_deferred()


# Words and caps are a different number of units at each UI size.
func _measure() -> void:
	var wide := 0.0
	for action in Keys.ACTIONS:
		wide = maxf(wide, Brush.words_size(action["name"]).x)
	for line: Array in FIXED:
		wide = maxf(wide, Brush.words_size(line[0], -1.0, Brush.WORDS - 1).x)
	wide = maxf(wide, Brush.words_size(SWAP).x)
	for name in _names:
		name.at_least = ceilf(wide)
	var room := ceilf(Brush.words_size("Backspace").x + Brush.KEY_PAD + ChunkyButton.PAD.x * 2.0)
	for slot in _slots:
		slot.custom_minimum_size.x = room


func _notification(what: int) -> void:
	# Reset all lives in the panel's bottom row. If it never got there, it goes with me.
	if what == NOTIFICATION_PREDELETE and is_instance_valid(reset_all) and reset_all.get_parent() == null:
		reset_all.free()


func is_waiting() -> bool:
	return not _waiting.is_empty()


func cancel() -> void:
	if _waiting.is_empty():
		return
	_waiting = {}
	_refresh()


func is_lit(id: String) -> bool:
	return _lit.has(id)


# The cap for an action's main (slot 0) or spare (slot 1), or null if it has none.
func cap_for(id: String, slot: int) -> Cap:
	var caps: Array = _caps.get(id, [])
	return caps[slot] if slot < caps.size() else null


func reset_button(group: String) -> ChunkyButton:
	return _resets.get(group)


func _process(delta: float) -> void:
	if _version != Keys.version:
		_refresh()
	if not _lit.is_empty():
		for id in _lit.keys():
			_lit[id] -= delta
			if _lit[id] <= 0.0:
				_lit.erase(id)
				_light_rows()
	if _sure_left > 0.0:
		_sure_left -= delta
		if _sure_left <= 0.0:
			reset_all.parts = [{"words": "Reset all"}]
			if _said == SURE_SAY:
				_say("")


# Before anything else hears it: while a cap waits, every key and button press is mine.
func _input(event: InputEvent) -> void:
	if _waiting.is_empty() or not (event is InputEventKey or event is InputEventMouseButton) or not event.pressed:
		return
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.echo:
		return
	if event is InputEventKey and (event.physical_keycode == KEY_ESCAPE or event.keycode == KEY_ESCAPE):
		cancel()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		cancel()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		var spare := _spare_at(event.position)
		if spare != null:
			cancel()
			_empty(spare.id)
			return
	var binding := Keys.binding_from(event)
	if binding.is_empty():
		var why := Keys.refusal(event)
		_say(why if why != "" else Keys.FIXED_SAY)
		return
	var id: String = _waiting["id"]
	var slot: int = _waiting["slot"]
	var before := Keys.clashes()
	_waiting = {}
	var got := Keys.give(id, slot, binding)
	for other: String in got["moved"]:
		_lit[other] = LIT_SECONDS
	_refresh()
	# A clash matters more than what moved.
	if _say_clash(before, [id]):
		return
	var moved: Array[String] = got["moved"]
	if not moved.is_empty() and not Keys.bindings(moved[0]).is_empty():
		_say(MOVED % [_name(moved[0]), Keys.label(Keys.bindings(moved[0])[0])])
	else:
		_say(_tip(id))


func _wait(id: String, slot: int) -> void:
	_waiting = {"id": id, "slot": slot}
	_refresh()


func _empty(id: String) -> void:
	Keys.clear_spare(id)
	_refresh()


# The spare cap the pointer is on, if any. One scrolled out of sight isn't, though it's still under the tabs or Back.
func _spare_at(at: Vector2) -> Cap:
	var scroll := _scroll()
	if scroll != null and not scroll.get_global_rect().has_point(at):
		return null
	for id in _caps:
		var spare := cap_for(id, 1)
		if spare != null and spare.is_visible_in_tree() and spare.get_global_rect().has_point(at):
			return spare
	return null


func _scroll() -> ChunkyScroll:
	var up := get_parent()
	while up != null and not up is ChunkyScroll:
		up = up.get_parent()
	return up


# Says the first clash that wasn't there before, naming the one that isn't mine. True if there was one.
func _say_clash(before: Array, mine: Array) -> bool:
	for pair: Array in Keys.clashes():
		if before.has(pair):
			continue
		var me: String = pair[0] if mine.has(pair[0]) else pair[1]
		var other: String = pair[1] if me == pair[0] else pair[0]
		var shared: Array = Keys.bindings(me).filter(func(binding): return _held_by(other, binding))
		if shared.is_empty():
			continue
		_say(CLASH % [Keys.label(shared[0]), _name(other)])
		return true
	return false


func _held_by(id: String, binding: Dictionary) -> bool:
	return Keys.bindings(id).any(func(have: Dictionary): return have.keys() == binding.keys() and have.values() == binding.values())


func _name(id: String) -> String:
	for action in Keys.ACTIONS:
		if action["id"] == id:
			return action["name"]
	return id


# What pointing at a row says: its longer line, and its default if that's not what it is now.
func _tip(id: String) -> String:
	var now := Keys.bindings(id)
	var first: Dictionary = Keys.defaults(id)[0]
	var moved: bool = now.is_empty() or now[0].keys() != first.keys() or now[0].values() != first.values()
	return Keys.tip(id) + (DEFAULT % Keys.label(first) if moved else "")


func _enter(id: String) -> void:
	_over += 1
	if _waiting.is_empty():
		_say(_tip(id))


func _enter_fixed(tip: String) -> void:
	_over += 1
	if _waiting.is_empty():
		_say(tip)


func _leave() -> void:
	_over = maxi(_over - 1, 0)
	_clear_help.call_deferred()


func _clear_help() -> void:
	if _over == 0 and _waiting.is_empty():
		_say("")


func _say(words: String) -> void:
	_said = words
	_help.call(words)


func _pointed(part: Control, on_enter: Callable) -> void:
	part.mouse_entered.connect(on_enter)
	part.mouse_exited.connect(_leave)


func _group(group: String) -> VBoxContainer:
	var title := Chunky.label(group)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var reset := ChunkyButton.new([{"words": "Reset", "size": Brush.WORDS - 2}], _reset_group.bind(group))
	reset.pad = Vector2(6.0, 3.0)
	reset.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_resets[group] = reset
	var rows: Array = [Chunky.row([title, reset], 10)]
	if group == "Build mode":
		rows.append(_swap_row())
	for action in Keys.ACTIONS:
		if action["group"] != group or action["id"] in HOTBAR.slice(1):
			continue
		rows.append(_hotbar_row() if action["id"] == HOTBAR[0] else _row(action["id"], action["name"]))
	var out := Chunky.stack(rows, 6)
	out.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return out


func _row(id: String, name: String) -> Control:
	var label := Chunky.label(name)
	_names.append(label)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var caps := [_cap(id, 0), _cap(id, 1)]
	_caps[id] = caps
	var row := Row.new()
	row.add_theme_constant_override("separation", 10)
	for part: Control in [label, _slot(caps[0]), _slot(caps[1])]:
		row.add_child(part)
	_rows[id] = row
	_pointed(row, _enter.bind(id))
	return row


# Swap with walking, which moves no key: it only swaps what the walking and Pan keys do in build mode.
func _swap_row() -> Control:
	var label := Chunky.label(SWAP)
	_names.append(label)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	swap = ChunkyButton.new(_swap_words(), _press_swap)
	swap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var slot := Chunky.row([swap])
	_slots.append(slot)
	var row := Row.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(label)
	row.add_child(slot)
	_pointed(row, _enter_fixed.bind(SWAP_TIP))
	return row


func _swap_words() -> Array:
	return [{"words": "On" if Keys.build_swap else "Off"}]


func _press_swap() -> void:
	cancel()
	Keys.set_build_swap(not Keys.build_swap)
	_refresh()
	_say(SWAP_TIP)


# Nine small caps on one row, mains only.
func _hotbar_row() -> Control:
	var label := Chunky.label("Hotbar")
	_names.append(label)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var row := Row.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(label)
	var caps := Chunky.row([], 3)
	for id: String in HOTBAR:
		var cap := _cap(id, 0)
		cap.pad = Vector2(2.0, 2.0)
		_caps[id] = [cap]
		_rows[id] = row
		caps.add_child(cap)
	row.add_child(caps)
	_pointed(row, _enter.bind(HOTBAR[0]))
	return row


# Each cap sits in room as wide as a long key's, so the spares line up.
func _slot(cap: Cap) -> Control:
	var out := Chunky.row([cap])
	_slots.append(out)
	return out


func _cap(id: String, slot: int) -> Cap:
	var cap := Cap.new([], _wait.bind(id, slot))
	cap.id = id
	cap.slot = slot
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cap.gui_input.connect(_cap_input.bind(cap))
	_pointed(cap, _enter.bind(id))
	return cap


# Right click empties a spare.
func _cap_input(event: InputEvent, cap: Cap) -> void:
	if cap.slot == 1 and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		cap.accept_event()
		_empty(cap.id)


func _fixed() -> VBoxContainer:
	fixed_title = Chunky.label("Fixed", Brush.WORDS, Chunky.FAINT)
	var rows: Array = [fixed_title]
	for line: Array in FIXED:
		var keys := Chunky.label(line[0], Brush.WORDS - 1, PlainLook.FAINT)
		_names.append(keys)
		var row := Chunky.row([keys, Chunky.label(line[1], Brush.WORDS - 1, PlainLook.FAINT)], 10)
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		_pointed(row, _enter_fixed.bind(line[2]))
		rows.append(row)
	return Chunky.stack(rows, 6)


# Groups go down two columns, about half the rows each, or one.
func _lay_out(two: bool) -> void:
	_two = two
	for column in _columns.get_children():
		for group in column.get_children():
			column.remove_child(group)
		_columns.remove_child(column)
		column.queue_free()
	var columns := [Chunky.stack([], 18)]
	if two:
		columns.append(Chunky.stack([], 18))
	var total := 0
	for group: String in Keys.GROUPS:
		total += _groups[group].get_child_count()
	var so_far := 0
	for group: String in Keys.GROUPS:
		var column: VBoxContainer = columns[1] if two and so_far * 2 >= total else columns[0]
		column.add_child(_groups[group])
		so_far += _groups[group].get_child_count()
	for column: VBoxContainer in columns:
		column.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		_columns.add_child(column)


# Two columns only if they fit the window at this UI size, the panel widening for them. Else one, which scrolls.
func _check_width() -> void:
	if not is_inside_tree():
		return
	var wide := 0.0
	for group: String in Keys.GROUPS:
		wide = maxf(wide, _groups[group].get_combined_minimum_size().x)
	var room := SettingsPanel.WIDTH
	var panel := _panel()
	if panel != null:
		room = maxf(room, get_viewport_rect().size.x - SettingsPanel.ROOM * 2.0 - (panel.size.x - size.x))
	var two := wide * 2.0 + COLUMN_GAP <= room
	if two != _two:
		_lay_out(two)


func columns() -> int:
	return 2 if _two else 1


func _panel() -> SettingsPanel:
	var up := get_parent()
	while up != null and not up is SettingsPanel:
		up = up.get_parent()
	return up


# Every cap as the keys are now: what's on it, whether it clashes, and whether it's waiting.
func _refresh() -> void:
	_version = Keys.version
	if swap != null:
		swap.parts = _swap_words()
	var marked := {}
	for pair: Array in Keys.clashes():
		for i in 2:
			var mine: String = pair[i]
			var theirs: String = pair[1 - i]
			var keys := Keys.bindings(mine)
			for slot in keys.size():
				if _held_by(theirs, keys[slot]):
					marked["%s/%d" % [mine, slot]] = true
	for id: String in _caps:
		var keys := Keys.bindings(id)
		var caps: Array = _caps[id]
		for slot in caps.size():
			var cap: Cap = caps[slot]
			var is_waiting: bool = _waiting.get("id") == id and _waiting.get("slot") == slot
			cap.is_empty = slot >= keys.size() and not is_waiting
			cap.is_main = is_waiting
			cap.clashes = marked.has("%s/%d" % [id, slot])
			if is_waiting:
				cap.parts = [{"words": WAITING}]
			elif slot < keys.size():
				cap.parts = [{"key": Keys.label(keys[slot])}]
			else:
				cap.parts = [{"words": "+"}]
	_light_rows()


func _light_rows() -> void:
	for id: String in _rows:
		_rows[id].lit = false
	for id: String in _lit:
		if _rows.has(id):
			_rows[id].lit = true


func _reset_group(group: String) -> void:
	cancel()
	var ids := Keys.ACTIONS.filter(func(action): return action["group"] == group).map(func(action): return action["id"])
	var before := Keys.clashes()
	Keys.reset(ids)
	# Build mode's Reset puts Swap with walking back as well.
	if group == "Build mode" and Keys.build_swap != Keys.SWAP_DEFAULT:
		Keys.set_build_swap(Keys.SWAP_DEFAULT)
	_refresh()
	_say_clash(before, ids)


func _press_reset_all() -> void:
	cancel()
	if _sure_left <= 0.0:
		_sure_left = SURE_SECONDS
		reset_all.parts = [{"words": SURE}]
		_say(SURE_SAY)
		return
	_sure_left = 0.0
	reset_all.parts = [{"words": "Reset all"}]
	var before := Keys.clashes()
	Keys.reset_all()
	if Keys.build_swap != Keys.SWAP_DEFAULT:
		Keys.set_build_swap(Keys.SWAP_DEFAULT)
	_refresh()
	if not _say_clash(before, Keys.ACTIONS.map(func(action): return action["id"])):
		_say("")


# A row that lights up when another moved its key.
class Row extends HBoxContainer:
	var lit := false:
		set(value):
			if lit != value:
				lit = value
				queue_redraw()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _draw() -> void:
		if lit:
			draw_rect(Rect2(Vector2(-4.0, -2.0), size + Vector2(8.0, 4.0)), ChunkyButton.LIT)


# A key cap: dashed with a + when nothing's on it, tinted when it clashes.
class Cap extends ChunkyButton:
	var id := ""
	var slot := 0
	var is_empty := false:
		set(value):
			if is_empty != value:
				is_empty = value
				queue_redraw()
	var clashes := false:
		set(value):
			if clashes != value:
				clashes = value
				queue_redraw()

	func _init(with: Array, on_press: Callable) -> void:
		super(with, on_press)

	func _draw() -> void:
		if not is_empty:
			super()
			if clashes:
				self_modulate = PlainLook.RATINGS.poor
			return
		self_modulate = Color.WHITE
		var brush := Brush.new(self)
		var each := brush.each
		if is_hovered():
			draw_rect(Rect2(Vector2.ZERO, size).grow(-each), ChunkyButton.LIT)
		var ink := Color(Chunky.FAINT, 0.8)
		# Dashes round the edge, one dot on and two off.
		var x := each
		while x < size.x - each:
			draw_rect(Rect2(x, 0.0, each, each), ink)
			draw_rect(Rect2(x, size.y - each, each, each), ink)
			x += each * 3.0
		var y := each
		while y < size.y - each:
			draw_rect(Rect2(0.0, y, each, each), ink)
			draw_rect(Rect2(size.x - each, y, each, each), ink)
			y += each * 3.0
		brush.line(parts, ((size - brush.line_size(parts)) / 2.0).round(), Chunky.FAINT)
