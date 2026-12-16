class_name BuildMenu
extends ChunkyPanel

# What B opens: everything that can be built, with a picture of each, what it costs and how much of that I have.

signal picked(what: String)
signal piece_picked(what: String)
signal take_down_pressed
signal closed

const WIDTH := 470.0
const ROOM := 14.0
const GAP := 10
const ROW_GAP := 6
# Where chunky pixels are this big and there's no more than this from top to bottom, there's only room for small pictures.
const BIG_PIXELS := 2.8
const SHORT := 700.0
const BUILDINGS := "Buildings"
const TAB_ICONS := {"Buildings": "house", "Storage": "crate", "Selling": "sign", "Kitchen": "fruit_cup", "Sleeping": "bed", "Making": "hammer", "Garden": "watering_can", "Ground": "path", "Fences": "fence", "Comforts": "flame", "Parking": "parking"}

# The parts of a building are drawn first and built later. They aren't in Things.BUILDS.
const DRAWN := "Draw it first, for free. Then anyone can build it."
const PUT_DOWN := "Choose where it goes, then hold the mouse on it to build it."
const PLAN_IT := "Click to plan it. Plans from the map can be anywhere."

# The one I had open last time.
static var category: String = Things.CATEGORIES[0]

# Keeps the pictures, so they're only drawn once.
var _shots: Node
var _has: Callable
# On the map, things are only planned.
var _is_planning := false
var _tabs := Chunky.row([], 4)
var _title := Chunky.label("", Chunky.TITLE)
var _about := Chunky.label("", Brush.WORDS - 1, Chunky.FAINT)
var _rows := Chunky.stack([], ROW_GAP)
var _list := ChunkyScroll.new(_rows)


# has says how many of something I can build with.
func _init(shots: Node, has: Callable, is_planning := false) -> void:
	_shots = shots
	_is_planning = is_planning
	_has = has
	var close := ChunkyButton.new([{"words": "Close"}, {"key": "B"}], func(): closed.emit())
	var take_down := ChunkyButton.new([{"icon": "bin"}, {"words": "Take down"}, {"key": "X"}], func(): take_down_pressed.emit())
	take_down.tooltip_text = "You get everything back"
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	super([_tabs, _title, _about, _list, Chunky.row([take_down, space, close])], ROOM, GAP)
	custom_minimum_size.x = WIDTH
	for name in _names():
		var tab := ChunkyButton.new([{"icon": TAB_ICONS[name]}], _open.bind(name))
		tab.tooltip_text = name
		_tabs.add_child(tab)
	_open(category)


static func _names() -> Array:
	return [BUILDINGS] + Things.CATEGORIES


static func _whats(name: String) -> Array:
	return Things.PIECES.keys() if name == BUILDINGS else Things.builds_in(name)


func _ready() -> void:
	get_window().size_changed.connect(_fit_rows)
	_fit_rows()


func _fit_rows() -> void:
	if is_inside_tree():
		BuildRow.is_small = get_viewport_rect().size.y < SHORT and Pixels.of(self) > BIG_PIXELS
		_open(category)


# What I have may have changed.
func refresh() -> void:
	for row in _rows.get_children():
		if row is BuildRow:
			row.refresh()


# How tall it is with the longest list open. It's placed by this, so only the bottom moves between tabs. Nothing here may
# depend on which tab is open, or it would still shift by a pixel.
func tallest() -> float:
	var longest: int = _names().map(func(name): return _whats(name).size()).max()
	var row: float = _rows.get_children().filter(func(one): return one is BuildRow)[0].get_combined_minimum_size().y
	return minf(_around() + longest * row + (longest - 1) * ROW_GAP, _room())


# Everything but the list, from top to bottom.
func _around() -> float:
	var stack := _list.get_parent() as Control
	var out := ROOM * 2.0 + (stack.get_child_count() - 1) * GAP
	for part in stack.get_children():
		if part != _list:
			out += part.get_combined_minimum_size().y
	return out


func _room() -> float:
	return get_viewport_rect().size.y - Hud.MARGIN * 2.0


func _open(name: String) -> void:
	if name != category:
		_list.scroll_vertical = 0
	category = name
	_title.text = name
	_about.text = DRAWN if name == BUILDINGS else PLAN_IT if _is_planning else PUT_DOWN
	for i in _tabs.get_child_count():
		_tabs.get_child(i).is_main = _names()[i] == name
	for row in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	for what in _whats(name):
		_rows.add_child(BuildRow.new(what, BuildShot.of(what, _shots), _has, func(): (piece_picked if name == BUILDINGS else picked).emit(what)))
	if is_inside_tree():
		_list.at_most = maxf(_room() - _around(), 60.0)
	reset_size()
