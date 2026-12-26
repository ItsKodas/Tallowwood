class_name FarmingApp
extends VBoxContainer

# Fields for staff to look after: the Storage app's map, with a field dragged out on it instead of a zone, and what the one
# picked grows beside it. The button along the top is for the seeds that are running low (SeedList), which it opens on when there
# are any. The phone turns sideways for it.

signal back

const SEEDS := "Seeds"
const FIELDS := "Fields"
const ALL_GOOD := "Your phone buzzes when seeds run low, for staff's planting and any field with its crops picked."
const STAFF_DO := "Staff order seeds from Dot's when they run low."
const LOW := "Running low: %s."
const PICKED := "About a week's worth of each is picked. Change what you like."
const COMING := "Seeds are on their way: %s."
# As many as are named along the top.
const MOST_NAMED := 3

var map := FieldMap.new()
var side: FieldsSide
var seeds := SeedList.new()
var is_on_seeds := false
var seeds_button := ChunkyButton.new([], _swap)
var _body: Control
var _how := Chunky.paragraph(" ", 1.0, StorageApp.WORDS, Chunky.FAINT)
# Everyone here and every staff walker, on the ground. Main says how to find them, as it does for the Storage app.
var spots_from := func() -> Array: return []
# How it asks the host.
var ask := func(action: String, args: Dictionary) -> void: Session.ask(action, args)


func _init() -> void:
	add_theme_constant_override("separation", int(StorageApp.GAP))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	seeds_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_how.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_how.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(Chunky.row([seeds_button, _how], 10))
	map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side = FieldsSide.new(map)
	side.ask = func(action: String, args: Dictionary) -> void: ask.call(action, args)
	map.zone_picked.connect(side.pick)
	_body = Chunky.row([map, side], 10)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_body)
	seeds.ask = func(action: String, args: Dictionary) -> void: ask.call(action, args)
	seeds.done.connect(show_seeds.bind(false))
	add_child(seeds)
	show_seeds(not _low().is_empty())


# The seeds, or the fields.
func show_seeds(is_on: bool) -> void:
	is_on_seeds = is_on
	seeds.visible = is_on
	_body.visible = not is_on
	refresh()


func go_back() -> void:
	if is_on_seeds:
		show_seeds(false)
	else:
		back.emit()


func _swap() -> void:
	show_seeds(not is_on_seeds)


# What I'm to be told is low.
func _low() -> Dictionary:
	return {} if not Session.is_in() else PhonePanel.alerts.seeds_low(Session.state) if PhonePanel.alerts != null else SeedList.low()


# The field that's picked, for the phone to come back to.
func where() -> Variant:
	return {"field": side.zone_id}


func go_to(page: Variant) -> void:
	if page is Dictionary and page.get("field") is int:
		side.pick(page.field)


# Each frame the phone's open.
func refresh() -> void:
	if not Session.is_in():
		return
	_show_top()
	if is_on_seeds:
		seeds.refresh()
	else:
		map.spots = spots_from.call()
		side.refresh()


func _show_top() -> void:
	var many := _low().size()
	var parts := [{"icon": "lettuces"}, {"words": FIELDS, "size": StorageApp.WORDS}] if is_on_seeds else [{"icon": "tomato_seeds"}, {"words": SEEDS, "size": StorageApp.WORDS}]
	if seeds_button.parts != parts:
		seeds_button.parts = parts
	seeds_button.number = many if not is_on_seeds else 0
	var how := _words(Session.state)
	if _how.text != how:
		_how.text = how


# How the seeds are, in a line.
func _words(state: Dictionary) -> String:
	var low := _low().keys().map(func(seed: String) -> String: return Things.ITEMS[seed].name.to_lower())
	if is_on_seeds and not SeedList.low().is_empty():
		return PICKED
	if not low.is_empty():
		return LOW % FieldNotes.listed(low if low.size() <= MOST_NAMED else low.slice(0, MOST_NAMED - 1) + ["%d more" % (low.size() - MOST_NAMED + 1)])
	var coming: Array = state.orders.values().filter(func(order: Dictionary) -> bool: return order.from == "seeds")
	if not coming.is_empty():
		return COMING % Pages.when(state, coming.map(func(order: Dictionary) -> float: return order.due).min())
	return STAFF_DO if state.get("orders_seeds", false) and not SeedOrders._hands(state).is_empty() else ALL_GOOD
