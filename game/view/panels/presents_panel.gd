class_name PresentsPanel
extends ChunkyPanel

# The presents under the tree: the ones for me, a name to put on what's in my hand, and the ones I've wrapped that are still waiting.
# From the mailbox it's only the ones that are there already, for a stop with no tree up. What it all means is in Christmas.

signal closed

const WIDTH := 330.0
const TITLE := "Under the tree"
const AT_MAILBOX := "Presents"
const FOR_ME := "For you"
const FROM_ME := "From you"
const FROM := "From %s"
const FROM_TOWN := "From everyone in town"
const OPEN := "Open"
const OPENS := "Opens %s"
const WRAP := "Wrap %s for"
const IS_FOR := "%s, for %s"
const TAKE_BACK := "Take back"
const NOTHING := "Nothing for you yet."
const NOBODY := "Nobody else has played here yet, but the town leaves you one at Christmas."
const SMALL := Brush.WORDS - 1

# The tree or mailbox it's for. Main shuts it when I walk off.
var id: int
# Gives which hotbar slot's in my hand.
var _slot: Callable
# How much of the screen there is for it, set by Main. A long list scrolls, with the names and Close always in sight under it.
var room := Vector2.INF:
	set(value):
		if room != value:
			room = value
			_fit()
var _title := Chunky.label(TITLE, Chunky.TITLE)
var _lists := Chunky.stack([], 10)
var _scroll := ChunkyScroll.new(_lists)
var _wrapping := Chunky.stack([], 5)
var _shown := []
# What I've asked for that hasn't come back yet, said here if it can't be.
var _why := Chunky.paragraph(" ", WIDTH, SMALL, PlainLook.RATINGS.poor)


func _init(build_id: int, slot: Callable) -> void:
	id = build_id
	_slot = slot
	_why.visible = false
	var close := ChunkyButton.new([{"words": "Close"}, {"key": "Esc"}], func() -> void: closed.emit())
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	_lists.custom_minimum_size.x = WIDTH
	super([_title, _scroll, _wrapping, _why, close])
	refresh()


func _ready() -> void:
	Session.answered.connect(_hear_answer)


func _exit_tree() -> void:
	Session.answered.disconnect(_hear_answer)


# What's in my hand changes with no change from the host, so it looks for itself.
func _process(_delta: float) -> void:
	refresh()


func refresh() -> void:
	var state := Session.state
	if not state.builds.has(id):
		closed.emit()
		return
	var me := Session.me
	var is_tree: bool = state.builds[id].what == Christmas.TREE
	var held: Variant = _held() if is_tree and Christmas.is_on(state) else null
	var now := [int(state.day), Christmas.is_on(state), Christmas.waiting_for(state, me), Christmas.from(state, me), held, Christmas.names_for(state, me)]
	if now == _shown:
		return
	_shown = now
	for rows: Control in [_lists, _wrapping]:
		for part in rows.get_children():
			rows.remove_child(part)
			part.queue_free()
	_title.text = TITLE if is_tree else AT_MAILBOX
	_show_mine(state, me)
	_show_from_me(state, me)
	_wrapping.visible = is_tree
	if is_tree:
		_show_wrap(state, me, held)
	_fit()


func _fit() -> void:
	_scroll.at_most = INF
	if is_finite(room.y):
		_scroll.at_most = maxf(60.0, room.y - (get_combined_minimum_size().y - _scroll.get_combined_minimum_size().y))


func _show_mine(state: Dictionary, me: String) -> void:
	var rows := [Chunky.label(FOR_ME, Brush.WORDS + 1)]
	for present: int in Christmas.waiting_for(state, me):
		var one: Dictionary = state.christmas.presents[present]
		var from := FROM % one.by if one.by != "" else FROM_TOWN
		var end: Control = _button(OPEN, func() -> void: _ask("open_present", {"at": id, "id": present}), true) if Christmas.can_open(state, one) \
				else Chunky.label(OPENS % Seasons.words(one.on), SMALL, Chunky.FAINT)
		rows.append(_row("present", from, end))
	if rows.size() == 1:
		rows.append(Chunky.label(NOTHING, SMALL, Chunky.FAINT))
	_lists.add_child(Chunky.stack(rows, 5))


func _show_wrap(state: Dictionary, me: String, held: Variant) -> void:
	if not Christmas.is_on(state):
		_wrapping.add_child(Chunky.paragraph(Christmas.NOT_ON, WIDTH, SMALL, Chunky.FAINT))
		return
	var names := Christmas.names_for(state, me)
	if held == null or names.is_empty():
		_wrapping.add_child(Chunky.paragraph(NOBODY if names.is_empty() else Christmas.NOTHING_HELD, WIDTH, SMALL, Chunky.FAINT))
		return
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 4)
	flow.add_theme_constant_override("v_separation", 4)
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flow.custom_minimum_size.x = WIDTH
	for name: String in names:
		flow.add_child(_button(name, func() -> void: _wrap(name)))
	_wrapping.add_child(ChunkyLine.new([{"icon": held.item}, {"words": WRAP % Things.some(held.item, held.count)}]))
	_wrapping.add_child(flow)


func _show_from_me(state: Dictionary, me: String) -> void:
	var rows := [Chunky.label(FROM_ME, Brush.WORDS + 1)]
	for present: int in Christmas.from(state, me):
		var one: Dictionary = state.christmas.presents[present]
		rows.append(_row(one.slot.item, IS_FOR % [Things.some(one.slot.item, one.slot.count), one.to], _button(TAKE_BACK, func() -> void: _ask("open_present", {"at": id, "id": present}))))
	if rows.size() > 1:
		_lists.add_child(Chunky.stack(rows, 5))


# What's in my hand that could be wrapped, or null.
func _held() -> Variant:
	var bar := Session.my_bar()
	var slot: int = _slot.call()
	var held: Variant = bar[slot] if slot >= 0 and slot < bar.size() else null
	return null if held == null or Ages.is_waste(held.item) else {"item": held.item, "count": held.count}


func _wrap(name: String) -> void:
	var held: Variant = _held()
	if held != null:
		_ask("wrap", {"at": id, "slot": _slot.call(), "item": held.item, "to": name})


func _ask(action: String, args: Dictionary) -> void:
	_why.visible = false
	_fit()
	Session.ask(action, args)


func _hear_answer(action: String, why: String) -> void:
	if action in ["wrap", "open_present"]:
		_why.text = why
		_why.visible = why != ""
		_fit()


static func _button(words: String, does: Callable, is_main := false) -> ChunkyButton:
	var out := ChunkyButton.new([{"words": words, "size": SMALL}], does, is_main)
	out.pad = Vector2(7.0, 4.0)
	return out


static func _row(icon: String, words: String, end: Control) -> Control:
	var text := Chunky.label(words, SMALL)
	text.can_trim = true
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var out := Chunky.row([ChunkyLine.new([{"icon": icon}]), text, end], 8)
	out.custom_minimum_size.x = WIDTH
	return out
