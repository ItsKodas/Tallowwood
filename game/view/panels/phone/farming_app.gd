class_name FarmingApp
extends VBoxContainer

# Fields for staff to look after: the Storage app's map, with a field dragged out on it instead of a zone, and what the one
# picked grows beside it. Whether staff may order seeds is along the top, always in view. The phone turns sideways for it.

const ORDERS := "Order seeds when we run low"
const ORDERS_HOW := "About a week's worth from Dot's. Never tonight's wages, or more than half of what's left."
const ORDERS_WAIT := "They won't order more till the seeds on their last pallet are cleared off it."
const BOX := ["wwwwwwwww", "w.......w", "w.......w", "w.......w", "w.......w", "w.......w", "w.......w", "w.......w", "wwwwwwwww"]
const TICKED := ["wwwwwwwww", "w......gw", "w.....ggw", "w....gg.w", "wg..gg..w", "wgggg...w", "w.gg....w", "w.......w", "wwwwwwwww"]

var map := FieldMap.new()
var side: FieldsSide
var orders_button := ChunkyButton.new([], _flip_orders)
var _how := Chunky.paragraph(ORDERS_HOW, 1.0, StorageApp.WORDS, Chunky.FAINT)
# Everyone here and every staff walker, on the ground. Main says how to find them, as it does for the Storage app.
var spots_from := func() -> Array: return []
# How it asks the host.
var ask := func(action: String, args: Dictionary) -> void: Session.ask(action, args)
# Whether the box was last drawn ticked.
var _is_ticked: Variant = null


func _init() -> void:
	add_theme_constant_override("separation", int(StorageApp.GAP))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	orders_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_how.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_how.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(Chunky.row([orders_button, _how], 10))
	map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side = FieldsSide.new(map)
	side.ask = func(action: String, args: Dictionary) -> void: ask.call(action, args)
	map.zone_picked.connect(side.pick)
	var body := Chunky.row([map, side], 10)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(body)
	_show_orders()


# The field that's picked, for the phone to come back to.
func where() -> Variant:
	return {"field": side.zone_id}


func go_to(page: Variant) -> void:
	if page is Dictionary and page.get("field") is int:
		side.pick(page.field)


# Each frame the phone's open.
func refresh() -> void:
	map.spots = spots_from.call()
	_show_orders()
	side.refresh()


func _orders_seeds() -> bool:
	return Session.is_in() and Session.state.get("orders_seeds", false)


func _show_orders() -> void:
	var is_waiting: bool = _orders_seeds() and Session.state.builds.values().any(Deliveries.is_staffs)
	var how := ORDERS_WAIT if is_waiting else ORDERS_HOW
	if _how.text != how:
		_how.text = how
	if _is_ticked == _orders_seeds():
		return
	_is_ticked = _orders_seeds()
	orders_button.parts = [{"picture": Icons.make(PackedStringArray(TICKED if _is_ticked else BOX))}, {"words": ORDERS, "size": StorageApp.WORDS}]


func _flip_orders() -> void:
	ask.call("seed_orders", {"is_on": not _orders_seeds()})
