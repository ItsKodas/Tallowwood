class_name SellPanel
extends ChunkyPanel

# What a counter, bell or honesty box sells, picked from what we've come across (ShopPicker). It asks by itself about one I've
# just put up, as a new one sells nothing, and Edit in Y opens it for any other. More of the same kind finished while it's
# asking join in, and sell what the first does, till someone changes one of them on its own.

signal closed

const ONE := "What will it sell?"
const MANY := "What will these %d sell?"
const EDITING := "What %s sells"
const HOW := "Click what it sells, and click again to take it off."
const LATER := HOW + " Change it, or keep some back for yourselves, in Business (%s)."
const LEAST_LIST := 60.0

# The first is the one on the card.
var ids: Array[int] = []
# How much of the window it can take up. Main says.
var room := Vector2.INF
var picker: ShopPicker
# Opened from Y's Edit, and Y comes back after.
var is_edit := false
# The shop it was in when this opened, for going back to Y once it's gone.
var zone := 0

var _title := Chunky.label(ONE, Chunky.TITLE)
var _scroll: ChunkyScroll
# What the first one's list was when the rest were last matched to it, as _shape gives it.
var _matched := []
# The rest that have got there: {till: true}. One that's changed since then was changed by someone else, so it's left alone.
var _settled := {}
var _is_touched := false


func _init(till: int, from_y := false) -> void:
	ids = [till]
	is_edit = from_y
	zone = Zones.zone_of(Session.state, till)
	picker = ShopPicker.new(till)
	picker.touched.connect(func(): _is_touched = true)
	_matched = _shape(till)
	_scroll = picker.scroll
	_scroll.at_most = LEAST_LIST
	var done := ChunkyButton.new([{"words": "Done"}, {"key": "Esc"}], func(): closed.emit())
	done.size_flags_horizontal = Control.SIZE_SHRINK_END
	_say_title()
	super([_title, Chunky.paragraph(HOW if is_edit else LATER % Keys.cap("business"), ShopPicker.WIDTH, Brush.WORDS - 1, Chunky.FAINT), picker, done])


# Whether another that's just gone up can join these.
func takes(till: int) -> bool:
	var builds: Dictionary = Session.state.builds
	return not is_edit and not till in ids and builds.has(till) and builds.has(ids[0]) and builds[till].what == builds[ids[0]].what \
		and Zones.zone_of(Session.state, till) == Zones.zone_of(Session.state, ids[0])


func add(till: int) -> void:
	ids.append(till)
	_say_title()
	if _shape(till) == _matched:
		_settled[till] = true
	else:
		_match(till)


func refresh() -> void:
	var state := Session.state
	if not state.builds.has(ids[0]):
		closed.emit()
		return
	picker.refresh()
	for till in ids.slice(1):
		if not state.builds.has(till) or _settled.has(till) and _shape(till) != _matched:
			ids.erase(till)
		elif _shape(till) == _matched:
			_settled[till] = true
	_say_title()
	var shape := _shape(ids[0])
	if shape != _matched:
		_matched = shape
		_settled.clear()
		for till in ids.slice(1):
			_match(till)


func _say_title() -> void:
	_title.text = EDITING % Tills.name_of(Session.state, ids[0]) if is_edit else ONE if ids.size() == 1 else MANY % ids.size()


# Everything about a till's list that's matched, in the same order however it was picked.
static func _shape(till: int) -> Array:
	var list := Tills.list_of(Session.state, till)
	var listed := TillCard.listed_of(list)
	listed.sort()
	return [listed, list.get("takes_orders", false), list.is_open]


# Asks for this one to sell just what the first does.
func _match(till: int) -> void:
	var state := Session.state
	if not state.builds.has(till):
		return
	var want := Tills.list_of(state, ids[0])
	var has := Tills.list_of(state, till)
	var wanted := TillCard.listed_of(want)
	# Everything here takes Pastries off, so it's asked for first.
	if Tills.EVERYTHING in wanted:
		wanted.erase(Tills.EVERYTHING)
		wanted.push_front(Tills.EVERYTHING)
	var listed := TillCard.listed_of(has)
	for thing in listed:
		if not thing in wanted:
			Session.ask("till_sells", {"id": till, "what": thing, "is_on": false})
	for thing in wanted:
		if not thing in listed:
			Session.ask("till_sells", {"id": till, "what": thing, "is_on": true})
	if want.get("takes_orders", false) != has.get("takes_orders", false):
		Session.ask("till_orders", {"id": till, "takes_orders": want.get("takes_orders", false)})
	if want.is_open != has.is_open:
		Session.ask("till_open", {"id": till, "is_open": want.is_open})


func _process(_delta: float) -> void:
	var within := room if room.is_finite() else get_viewport_rect().size - Vector2.ONE * Hud.MARGIN * 2.0
	var others := get_combined_minimum_size().y - _scroll.get_combined_minimum_size().y
	# Rounded down, as a size is rounded up and a part of a pixel would overflow the room.
	var most := clampf(floorf(within.y - others), LEAST_LIST, picker.tall())
	if not is_equal_approx(_scroll.at_most, most):
		_scroll.at_most = most
		reset_size()


# However it closes, everyone else hears once what I changed, as from Y.
func _exit_tree() -> void:
	if _is_touched:
		_is_touched = false
		Session.ask("till_news", {"ids": ids})
