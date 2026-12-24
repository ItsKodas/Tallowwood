class_name TankPanel
extends ChunkyPanel

# The water tank: how full it is and what comes and goes, the next size up once that can be bought, and ringing for a load of water.

signal closed
# To the water carter's page on the phone.
signal rings

const WIDTH := 300.0
const LEVEL := "%d of %d"
const FILLS := "Fill a watering can here."
const BIGGER := "A %s holds %d. It goes where this one stands, and the water's kept."
const PUT_IN := "Put it in"
const RING := "Ring for water"
const COMING := "Water's coming %s."

var id: int
# Gives how many of something I have, on me and nearby.
var _has: Callable
var _name := Chunky.label("", Chunky.TITLE)
var _level := Chunky.label("")
var _bar := Chunky.stack([], 0)
var _about := Chunky.paragraph(" ", WIDTH, Brush.WORDS - 1, Chunky.FAINT)
var _bigger := Chunky.paragraph(" ", WIDTH, Brush.WORDS - 1, Brush.LIGHT)
var _cost := ChunkyLine.new([])
var _why := Chunky.paragraph(" ", WIDTH, Brush.WORDS - 1, PlainLook.RATINGS.poor)
var _put_in := ChunkyButton.new([{"icon": "hammer"}, {"words": PUT_IN}], func(): Session.ask("bigger_tank", {}), true)
var _shown := []


func _init(build_id: int, has: Callable) -> void:
	id = build_id
	_has = has
	_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_put_in.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var ring := ChunkyButton.new([{"icon": "water_truck"}, {"words": RING}], func(): rings.emit())
	var close := ChunkyButton.new([{"words": "Close"}, {"key": "Esc"}], func(): closed.emit())
	super([_name, _level, _bar, _about, _bigger, _cost, _why, _put_in, Chunky.row([ring, close])])
	refresh()


# For the guide to point at, and for trying it out.
func put_in_button() -> ChunkyButton:
	return _put_in


func refresh() -> void:
	var state := Session.state
	if not state.builds.has(id):
		closed.emit()
		return
	var tank: Dictionary = state.builds[id]
	var next := Water.next_size(state)
	var short := why_not(state, next, _has)
	var coming := Pages.water_order(state)
	var now := [Water.size_of(tank), Water.level(state), Hands.tank_lines(state), next, short, _coming(state, coming)]
	if now == _shown:
		return
	_shown = now
	_name.text = Water.tank_name(tank)
	_level.text = LEVEL % [Water.level(state), Water.holds(tank)]
	for part in _bar.get_children():
		_bar.remove_child(part)
		part.queue_free()
	_bar.add_child(TreeApp.Bar.new(Water.level(state), Water.holds(tank), BuildLook.LEVEL_WATER))
	_about.text = " ".join(Hands.tank_lines(state) + [FILLS] + ([_coming(state, coming)] if coming != 0 else []))
	for part in [_bigger, _cost, _put_in]:
		part.visible = not next.is_empty()
	_why.visible = short != ""
	if next.is_empty():
		return
	_bigger.text = BIGGER % [next.name.to_lower(), next.holds]
	var parts := [{"icon": "coin"}, {"words": "$%d" % next.money}]
	for item: String in next.cost:
		parts.append_array([{"icon": item}, {"words": str(next.cost[item])}])
	_cost.parts = parts
	_why.text = short
	_put_in.disabled = short != ""


# Why the next size can't be put in now, or "".
static func why_not(state: Dictionary, next: Dictionary, has: Callable) -> String:
	if next.is_empty():
		return ""
	if next.money > state.money:
		return "Needs $%d more." % (next.money - state.money)
	return Carpentry.still_needs(next.cost, has)


static func _coming(state: Dictionary, order: int) -> String:
	if order == 0:
		return ""
	return COMING % ("now" if state.orders[order].is_out else Pages.when(state, state.orders[order].due))
