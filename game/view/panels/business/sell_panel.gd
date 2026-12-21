class_name SellPanel
extends ChunkyPanel

# Asks what a counter, bell or honesty box I've just put up will sell, as a new one sells nothing. It's the till's card from Y
# with everything it can sell laid out. More of the same kind finished while it's open join in, and sell what the first does.

signal closed

const ONE := "What will it sell?"
const MANY := "What will these %d sell?"
const LATER := "Pick as many as you like. Change it any time in Business (%s)."
const LEAST_LIST := 60.0

# The first is the one on the card.
var ids: Array[int] = []
# How much of the window it can take up. Main says.
var room := Vector2.INF
var card: TillCard

var _title := Chunky.label(ONE, Chunky.TITLE)
var _scroll: ChunkyScroll
# The first one's list when the rest were last matched to it.
var _matched := {}
var _is_touched := false


func _init(till: int) -> void:
	ids = [till]
	card = TillCard.new(till, {"is_adding": true})
	card.touched.connect(func(_till: int): _is_touched = true)
	_matched = Tills.list_of(Session.state, till).duplicate(true)
	_scroll = ChunkyScroll.new(card)
	_scroll.at_most = LEAST_LIST
	var done := ChunkyButton.new([{"words": "Done"}, {"key": "Esc"}], func(): closed.emit())
	done.size_flags_horizontal = Control.SIZE_SHRINK_END
	super([_title, Chunky.paragraph(LATER % Keys.cap("business"), TillCard.WIDTH, Brush.WORDS - 1, Chunky.FAINT), _scroll, done])


# Whether another that's just gone up can join these.
func takes(till: int) -> bool:
	var builds: Dictionary = Session.state.builds
	return not till in ids and builds.has(till) and builds.has(ids[0]) and builds[till].what == builds[ids[0]].what \
		and Zones.zone_of(Session.state, till) == Zones.zone_of(Session.state, ids[0])


func add(till: int) -> void:
	ids.append(till)
	_title.text = MANY % ids.size()
	_match(till)


func refresh() -> void:
	var state := Session.state
	if not state.builds.has(ids[0]):
		closed.emit()
		return
	if card.is_old():
		card.redraw()
	else:
		card.show_waiting()
	card.show_keep()
	var list := Tills.list_of(state, ids[0])
	if list != _matched:
		_matched = list.duplicate(true)
		for till in ids.slice(1):
			_match(till)


# Asks for this one to sell just what the first does.
func _match(till: int) -> void:
	var state := Session.state
	if not state.builds.has(till):
		return
	var want := Tills.list_of(state, ids[0])
	var has := Tills.list_of(state, till)
	var wanted := TillCard.listed_of(want)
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
	var most := maxf(floorf(within.y - others), LEAST_LIST)
	if not is_equal_approx(_scroll.at_most, most):
		_scroll.at_most = most
		reset_size()


# However it closes, everyone else hears once what I changed, as from Y.
func _exit_tree() -> void:
	if _is_touched:
		_is_touched = false
		Session.ask("till_news", {"ids": ids})
