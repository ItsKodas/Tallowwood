class_name PickGrid
extends GridContainer

# Things to pick one of on Y's cards: what the road sign could promote, or a menu board show. Each has its icon, name and price, as
# in ShopPicker, and what's picked already is lit.

const COLUMNS := 2
const GAP := 3
# How often it looks for something new to show.
const LOOK_SECONDS := 1.0

# {item: ShopPicker.Pick}
var picks := {}
# Gives what there is to pick from now. What's new goes on the end, and nothing's taken away from under the pointer.
var looks := Callable()

var _on_pick: Callable
# The list this is in: only what's in sight of it is drawn.
var _shows_in: Control
var _until_look := LOOK_SECONDS


# on_pick is called with the item.
func _init(items: Array, lit: Array, on_pick: Callable) -> void:
	_on_pick = on_pick
	# As wide as what it's in: a card's a little narrower inside than the Sign tab.
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Pastries' names only fit on a line of their own, and their icons look alike. Only as it opens: one turning up later leaves
	# it as it is, as going from two columns to one would move every pick under the pointer.
	columns = 1 if items.any(Pastries.is_pastry) else COLUMNS
	add_theme_constant_override("h_separation", GAP)
	add_theme_constant_override("v_separation", GAP)
	for item: String in items:
		_add(item)
	_pad()
	light(lit)


func light(lit: Array) -> void:
	for item: String in picks:
		picks[item].is_main = item in lit


func add_new(items: Array) -> void:
	for item: String in items:
		if not picks.has(item):
			_add(item)
	_pad()


func _add(item: String) -> void:
	var pick := ShopPicker.Pick.new(item, _on_pick.bind(item))
	pick.shows_in = _shows_in
	pick.wraps = true
	pick.tooltip_text = TillCard.SELLS_FOR % [Things.ITEMS[item].name, Things.ITEMS[item].get("price", 0)]
	picks[item] = pick
	add_child(pick)


# Keeps both columns there with only one thing showing, so it doesn't shrink as another turns up.
func _pad() -> void:
	for part in get_children():
		if not part is ShopPicker.Pick:
			remove_child(part)
			part.queue_free()
	for i in columns - picks.size():
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(gap)


func _enter_tree() -> void:
	var around := get_parent()
	while around != null and not around is ScrollContainer:
		around = around.get_parent()
	_shows_in = around
	for pick: ShopPicker.Pick in picks.values():
		pick.shows_in = around


# Moves the list it's in so it shows, once it's been laid out.
func scroll_to() -> void:
	for frame in 2:
		await get_tree().process_frame
	if not is_inside_tree() or not _shows_in is ScrollContainer or picks.is_empty():
		return
	(_shows_in as ScrollContainer).ensure_control_visible(self)
	# From its top, if it's too long to show whole.
	(_shows_in as ScrollContainer).ensure_control_visible(picks.values()[0])


func _process(delta: float) -> void:
	_until_look -= delta
	if _until_look <= 0.0 and looks.is_valid() and Session.is_in():
		_until_look = LOOK_SECONDS
		add_new(looks.call())
