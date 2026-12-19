class_name MenuPanel
extends ChunkyPanel

# A menu board: which dishes we sell at the counter or bell it's in front of, and whether we're open.

signal closed

const WIDTH := 520.0
const ABOUT := "Hungry drivers each want two of these, and stop if either is on an open menu. Staff never change it."
const NO_COUNTER := "Put this within four tiles of a counter's or bell's front."

var id: int
var _rows := {}
var _open := Chunky.label("")
var _switch := ChunkyButton.new([])
var _where := Chunky.paragraph("", WIDTH, Brush.WORDS - 1, Chunky.FAINT)
# For a counter or bell in no zone, as a sign says it, or else what its shop is short of. It's worked out when the panel
# opens and the zone changes, and then every NOTE_EVERY seconds, as working it out takes a few milliseconds.
const NOTE_EVERY := 0.5
var _shop := Chunky.paragraph("", WIDTH, Brush.WORDS - 1, News.COLORS[News.WARNING])
var _key: Variant = null
var _left := 0.0


func _init(build_id: int) -> void:
	id = build_id
	var list := Chunky.stack([], 6)
	for dish in Dishes.OFFERED:
		_rows[dish] = ChunkyButton.new([], _toggle.bind(dish))
		_rows[dish].size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(_rows[dish])
	_switch.pressed.connect(func(): Session.ask("menu", {"id": id, "menu": Session.state.builds[id].get("menu", []), "is_open": not Session.state.builds[id].get("is_open", false)}))
	var close := ChunkyButton.new([{"words": "Done"}, {"key": "Esc"}], func(): closed.emit())
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	var title := Chunky.label("What's on the menu?", Chunky.TITLE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_open.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_shop.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	super([Chunky.row([title, _open, _switch], 10), Chunky.paragraph(ABOUT, WIDTH, Brush.WORDS - 1, Chunky.FAINT), _shop, list, _where, close])
	refresh()


func refresh() -> void:
	if not Session.state.builds.has(id):
		closed.emit()
		return
	var board: Dictionary = Session.state.builds[id]
	var menu: Array = board.get("menu", [])
	for dish in Dishes.OFFERED:
		_rows[dish].parts = [{"icon": dish}, {"words": "%s, $%d (%s)" % [Things.ITEMS[dish].name, Dishes.price(dish), "on the menu" if dish in menu else "not today"]}]
		_rows[dish].is_main = dish in menu
	var is_open: bool = board.get("is_open", false)
	_open.text = "OPEN" if is_open else "CLOSED"
	_switch.parts = [{"words": "Close" if is_open else "Open up"}]
	_where.text = where_words(Session.state, board)
	_say()


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		_say()


# With no counter or bell, it already says to put one near.
func _say() -> void:
	if not Session.state.builds.has(id):
		return
	var state := Session.state
	var spot := Dishes.counter_for(state, state.builds[id])
	var away := SignPanel.not_in_a_shop(state, state.builds[spot]) if spot != 0 else ""
	var zone := Zones.zone_of(state, spot) if spot != 0 else 0
	var key := [away, zone]
	if key != _key or _left <= 0.0:
		_key = key
		_left = NOTE_EVERY
		_shop.text = away if away != "" else Stocking.note(state, zone) if zone != 0 else ""
		_shop.color = SignPanel.ink_for(_shop.text)
	_shop.visible = _shop.text != ""


# Where it sells, when it isn't plain: which of the counters and bells in reach it's for. A board is for one.
static func where_words(state: Dictionary, board: Dictionary) -> String:
	var spot := Dishes.counter_for(state, board)
	if spot == 0:
		return NO_COUNTER
	var others: Array = Dishes.spots_near(state, board).filter(func(id): return id != spot)
	if others.is_empty():
		return ""
	var kind := _short(state.builds[spot].what)
	var kinds := {}
	for id in others:
		kinds[state.builds[id].what] = true
	var other: String = " or ".join(kinds.keys().map(func(what): return ("another " if _short(what) == kind else "the ") + _short(what)))
	return "Sells at the nearest %s only, not %s." % [kind, other]


static func _short(what: String) -> String:
	return Things.BUILDS[what].name.to_lower().trim_prefix("service ")


func _toggle(dish: String) -> void:
	var menu: Array = Session.state.builds[id].get("menu", []).duplicate()
	if dish in menu:
		menu.erase(dish)
	else:
		menu.append(dish)
	Session.ask("menu", {"id": id, "menu": menu, "is_open": Session.state.builds[id].get("is_open", false)})
