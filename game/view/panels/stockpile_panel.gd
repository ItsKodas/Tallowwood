class_name StockpilePanel
extends ChunkyPanel

# What goes in a stockpile, picked from the bulky materials the group's come across (Discovered). It asks by itself about one
# I've just put up, as a new one is for nothing yet, and clicking one that's still for nothing opens it too, or Change on one
# that's empty. Every click asks the host to set a value, so two friends choosing at once end up with the same.

signal closed
# What I asked for is what they're for now, or it's had something put in it.
signal settled
# It's asking about the ones waiting too now, or no longer.
signal asks_others

const TITLE := "What goes in it?"
const TITLE_BOTH := "What goes in both?"
const TITLE_ALL := "What goes in all %d?"
const HOW := "Choose one. It can be changed whenever it's empty."
const OR_PUT := HOW + " Or put something bulky in it, and it's for that."
const HOW_ALL := "Choose one for all of them. Each can be changed whenever it's empty."
const NONE_KNOWN := "Nothing bulky's turned up yet. Gather some wood, and it's here to choose."
const CLEAR := "Choose nothing for now"
const SAME := "Same for the other one"
const SAME_ALL := "Same for the other %d"
const WIDTH := 480.0
const COLUMNS := 3
# Where there's no room for that beside what it's asking about.
const NARROW := 300.0
const NARROW_COLUMNS := 2

# What it's asking about, built or planned: the one it opened for, and any more that were picked out with it.
var ids: Array
var id: int:
	get:
		return ids[0]
# {item: ChunkyButton}
var picks := {}
# More of mine that are waiting to be asked about, which can have the same.
var waiting := []:
	set(value):
		if waiting != value:
			waiting = value
			same.parts = [{"words": SAME if waiting.size() == 1 else SAME_ALL % waiting.size()}]
			same.visible = not waiting.is_empty()
			if same.button_pressed:
				same.button_pressed = same.visible
				asks_others.emit()
# Stays pressed, and what I choose then goes for those waiting too.
var same := ChunkyButton.new([])
var is_narrow := false:
	set(value):
		if is_narrow != value:
			is_narrow = value
			_lay_out()
# Whether it's been put beside what it's asking about yet, and whether it's only clear of the first of them, for Main.
var is_placed := false
var is_over_some := false

# Whether it opened by itself, about a new one of mine, for Main.
var is_new := false
# What I last put in from here, or "", to tell it from what a friend puts in.
var putting := ""

# {id: the build or plan as it was}, to know a plan by once it's been started, and what it was for by.
var _where := {}
# What I've asked for, or null.
var _asked: Variant = null
var _is_settled := false
var _title := Chunky.label("", Chunky.TITLE)
var _how := Chunky.paragraph("", WIDTH, Brush.WORDS - 1, Chunky.FAINT)
var _grid := GridContainer.new()
var _why := Chunky.paragraph("", WIDTH, Brush.WORDS - 1, StorageMap.STRAY)
var _clear := ChunkyButton.new([{"words": CLEAR}], _choose.bind(""))
# Nothing for now at one end and Close at the other, or one over the other.
var _ends := BoxContainer.new()
var _gap := Control.new()


func _init(of: Array) -> void:
	ids = of.duplicate()
	for one: int in ids:
		_where[one] = _build(one).duplicate()
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 6)
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	same.toggle_mode = true
	same.visible = false
	same.toggled.connect(func(_is_on): asks_others.emit())
	_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ends.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ends.add_theme_constant_override("separation", 8)
	for part: Control in [_clear, _gap, ChunkyButton.new([{"words": "Close"}, {"key": "Esc"}], func(): closed.emit())]:
		_ends.add_child(part)
	super([_title, _how, _grid, _why, same, _ends])
	_lay_out()
	refresh()


func _lay_out() -> void:
	_grid.columns = NARROW_COLUMNS if is_narrow else COLUMNS
	for words: PixelLabel in [_how, _why]:
		words.wraps_at = NARROW if is_narrow else WIDTH
		# Let go of the old width first, as it never wraps to less than it has.
		words.custom_minimum_size = Vector2.ZERO
		words.size = Vector2.ZERO
		words.fit()
	_ends.vertical = is_narrow
	_gap.visible = not is_narrow


# What can be chosen: what's bulky that we've come across.
static func known(state: Dictionary) -> Array:
	return Things.BULKY.filter(func(item): return Discovered.knows(state, item))


# One that's built, so goods can go in it.
func is_up() -> bool:
	return ids.size() == 1 and Session.state.builds.has(id) and Session.state.builds[id].left <= 0


# All that what I choose now is for.
func asking() -> Array:
	return ids + waiting if same.button_pressed else ids


# Where a dragged stack can go while this is open, for SlotDrag.
func drag_targets() -> Array:
	return [{"list": "store", "area": self, "lands": _grid}] if is_up() else []


# One of my own was clicked.
func put_in(slot: int, is_right: bool) -> void:
	var stack: Variant = Session.my_bar()[slot]
	if is_up() and stack != null and not (is_right and Hands.stays_with_me(stack.item)):
		putting = stack.item
		Session.ask("store", {"id": id, "slot": slot, "many": Clicks.of_stack(stack.count, is_right)})


static func _build(of: int) -> Dictionary:
	return Session.state.builds.get(of, Session.state.wanted.get(of, {}))


# A plan that's been started is a build now, with a number of its own.
func _follow(of: int) -> int:
	if not _build(of).is_empty():
		return of
	for other: int in Session.state.builds:
		if Things.is_stockpile(Session.state.builds[other].what) and Homestead.same_place(Session.state.builds[other], _where[of]):
			_where[other] = _where[of]
			return other
	return of


# Whether it can still be asked about. With others there, one that's had something put in it since is left as it is.
func _can_ask(of: int) -> bool:
	var build := _build(of)
	return not build.is_empty() and Things.is_stockpile(build.what) and (ids.size() == 1 or Homestead.why_not_choose(build) == "")


# What they're for now, each kind once.
func _kinds() -> Array:
	var out := []
	for one: int in ids:
		var item := Things.piled_in(_build(one).what)
		if not item in out:
			out.append(item)
	return out


func refresh() -> void:
	var before := ids
	ids = ids.map(_follow)
	ids = ids.filter(_can_ask)
	if ids.is_empty():
		# Whoever's closing it may still ask which it was.
		ids = before
		closed.emit()
		return
	var kinds := _kinds()
	var build := _build(id)
	if ids.size() == 1 and kinds[0] != Things.piled_in(_where[id].what) and not Bag.is_empty(build.get("slots", [])):
		if kinds[0] == putting:
			_ask_for(asking(), putting)
		elif not waiting.is_empty():
			# A friend's put something in it, which says nothing about the rest of mine.
			_go_on()
			return
		_settle()
		return
	if kinds == [_asked]:
		_settle()
		return
	var items := known(Session.state)
	if picks.keys() != items:
		_show_picks(items)
	var why := Homestead.why_not_choose(build)
	for item: String in picks:
		picks[item].is_main = kinds == [item]
		picks[item].disabled = why != "" and kinds != [item]
	_title.text = TITLE if ids.size() == 1 else TITLE_BOTH if ids.size() == 2 else TITLE_ALL % ids.size()
	_how.text = NONE_KNOWN if items.is_empty() else HOW_ALL if ids.size() > 1 else OR_PUT if is_up() else HOW
	# One or the other: they both say when it can be changed.
	_how.visible = why == ""
	_why.text = why
	_why.visible = why != ""
	_clear.visible = kinds != [""]
	_clear.disabled = why != ""


# Asks about the next one that's waiting instead.
func _go_on() -> void:
	ids = [waiting[0]]
	_where[id] = _build(id).duplicate()
	_asked = null
	is_new = true
	waiting = waiting.slice(1)
	refresh()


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
	var is_so := _kinds() == [item]
	_ask_for(asking(), item)
	if is_so:
		_settle()


func _ask_for(which: Array, item: String) -> void:
	for one: int in which:
		if _build(one).get("what", "") != Things.pile_for(item):
			Session.ask("stockpile_for", {"id": one, "item": item})


# Once: on the host, each thing it asks for is answered before the next is asked.
func _settle() -> void:
	if not _is_settled:
		_is_settled = true
		settled.emit()
