class_name StockpilePanel
extends ChunkyPanel

# What goes in a stockpile, picked from the bulky materials the group's come across (Discovered). It asks by itself about one
# I've just put up, as a new one is for nothing yet, and clicking one that's still for nothing opens it too, or Change on one
# that's empty. Every click asks the host to set a value, so two friends choosing at once end up with the same.

signal closed
# What I asked for is what it's for now, or it's had something put in it.
signal settled

const TITLE := "What goes in it?"
const HOW := "Choose one. It can be changed whenever it's empty."
const OR_PUT := HOW + " Or put something bulky in it, and it's for that."
const NONE_KNOWN := "Nothing bulky's turned up yet. Gather some wood, and it's here to choose."
const CLEAR := "Choose nothing for now"
const MORE := "%d more to choose for after this."
const WIDTH := 480.0
const COLUMNS := 3

# The build, or the plan for one.
var id: int
# {item: ChunkyButton}
var picks := {}
# How many more of mine are waiting to be asked about.
var waiting := 0:
	set(value):
		if waiting != value:
			waiting = value
			_more.text = MORE % waiting
			_more.visible = waiting > 0

var _where := {}
# What it was for when this opened, and what I've asked for, or null.
var _was := ""
var _asked: Variant = null
var _grid := GridContainer.new()
var _why := Chunky.paragraph("", WIDTH, Brush.WORDS - 1, StorageMap.STRAY)
var _more := Chunky.label("", Brush.WORDS - 1, Chunky.FAINT)
var _clear := ChunkyButton.new([{"words": CLEAR}], _choose.bind(""))


func _init(of: int) -> void:
	id = of
	_where = _build().duplicate()
	_was = Things.piled_in(_where.what)
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 6)
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_more.visible = false
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var close := ChunkyButton.new([{"words": "Close"}, {"key": "Esc"}], func(): closed.emit())
	var how := HOW
	if known(Session.state).is_empty():
		how = NONE_KNOWN
	elif is_up():
		how = OR_PUT
	super([Chunky.label(TITLE, Chunky.TITLE), Chunky.paragraph(how, WIDTH, Brush.WORDS - 1, Chunky.FAINT), _grid, _why, _more, Chunky.row([_clear, gap, close])])
	refresh()


# What can be chosen: what's bulky that we've come across.
static func known(state: Dictionary) -> Array:
	return Things.BULKY.filter(func(item): return Discovered.knows(state, item))


# Built, so goods can go in it.
func is_up() -> bool:
	return Session.state.builds.has(id) and Session.state.builds[id].left <= 0


# Where a dragged stack can go while this is open, for SlotDrag.
func drag_targets() -> Array:
	return [{"list": "store", "area": self, "lands": _grid}] if is_up() else []


# One of my own was clicked.
func put_in(slot: int, is_right: bool) -> void:
	var stack: Variant = Session.my_bar()[slot]
	if is_up() and stack != null and not (is_right and Hands.stays_with_me(stack.item)):
		Session.ask("store", {"id": id, "slot": slot, "many": Clicks.of_stack(stack.count, is_right)})


# Its build or plan, or {} once it's gone. A plan that's been started is a build now, with a number of its own.
func _build() -> Dictionary:
	var state := Session.state
	for among: Dictionary in [state.builds, state.wanted]:
		if among.has(id):
			return among[id]
	for other: int in state.builds:
		var build: Dictionary = state.builds[other]
		if Things.is_stockpile(build.what) and Homestead.same_place(build, _where):
			id = other
			return build
	return {}


func refresh() -> void:
	var build := _build()
	if build.is_empty() or not Things.is_stockpile(build.what):
		closed.emit()
		return
	var now := Things.piled_in(build.what)
	if now == _asked or now != _was and not Bag.is_empty(build.get("slots", [])):
		settled.emit()
		return
	var items := known(Session.state)
	if picks.keys() != items:
		_show_picks(items)
	var why := Homestead.why_not_choose(build)
	for item: String in picks:
		picks[item].is_main = item == now
		picks[item].disabled = why != "" and item != now
	_why.text = why
	_why.visible = why != ""
	_clear.visible = now != ""
	_clear.disabled = why != ""


func _show_picks(items: Array) -> void:
	for part in _grid.get_children():
		_grid.remove_child(part)
		part.queue_free()
	picks = {}
	for item: String in items:
		var pick := ChunkyButton.new([{"icon": item}, {"words": Things.ITEMS[item].name}], _choose.bind(item))
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pick.pad = Vector2(12.0, 10.0)
		picks[item] = pick
		_grid.add_child(pick)


func _choose(item: String) -> void:
	_asked = item
	if item == Things.piled_in(_build().get("what", Things.BLANK_PILE)):
		settled.emit()
	else:
		Session.ask("stockpile_for", {"id": id, "item": item})
