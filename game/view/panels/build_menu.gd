class_name BuildMenu
extends ChunkyPanel

# What E opens: every kind of thing to build, with a picture of each, what it costs and how much of that I have.
# There are two. With my hammer out it's the parts of a building, and without it's everything else.

signal picked(what: String)
signal piece_picked(what: String)
signal take_down_pressed
signal swap_pressed
signal closed

const WIDTH := 470.0
const ROOM := 14.0
const GAP := 10
const ROW_GAP := 6
const TAB_ICONS := {"Storage": "crate", "Selling": "sign", "Sleeping": "bed", "Making": "hammer", "Ground": "path", "Fences": "fence", "Comforts": "flame"}

# The parts of a building, which are drawn first and built later. They aren't in Things.BUILDS.
const PIECES := {"Timber": ["timber_floor", "timber_wall", "door"], "Stone": ["stone_floor", "stone_wall", "door"]}
const PIECE_ICONS := {"Timber": "planks", "Stone": "bricks"}
const ABOUT := "Draw it first, for free. Then anyone can build it."

# The ones I had open last time.
static var category: String = Things.CATEGORIES[0]
static var kind := "Timber"

# Keeps the pictures, so they're only drawn once.
var _shots: Node
var _has: Callable
var with_hammer: bool
var _tabs := Chunky.row([], 4)
var _title := Chunky.label("", Chunky.TITLE)
var _rows := Chunky.stack([], ROW_GAP)


# has says how many of something I can build with.
func _init(shots: Node, is_for_hammer: bool, has: Callable) -> void:
	_shots = shots
	with_hammer = is_for_hammer
	_has = has
	var close := ChunkyButton.new([{"words": "Close"}, {"key": "E"}], func(): closed.emit())
	var take_down := ChunkyButton.new([{"icon": "bin"}, {"words": "Take down"}], func(): take_down_pressed.emit())
	take_down.tooltip_text = "You get everything back"
	var swap := ChunkyButton.new([{"icon": "crate"}, {"words": "Other things"}] if with_hammer else [{"icon": "hammer"}, {"words": "Buildings"}], func(): swap_pressed.emit())
	swap.tooltip_text = "Crates, signs, benches and the rest" if with_hammer else "Floors, walls and doors"
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	super([_tabs, _title, _rows, Chunky.row([swap, take_down, space, close])], ROOM, GAP)
	custom_minimum_size.x = WIDTH
	for name in _names():
		var tab := ChunkyButton.new([{"icon": PIECE_ICONS[name]}, {"words": name}] if with_hammer else [{"icon": TAB_ICONS[name]}], _open.bind(name))
		tab.tooltip_text = name
		_tabs.add_child(tab)
	_open(kind if with_hammer else category)


func _names() -> Array:
	return PIECES.keys() if with_hammer else Things.CATEGORIES


# What I have may have changed.
func refresh() -> void:
	for row in _rows.get_children():
		if row is BuildRow:
			row.refresh()


# How tall it is with the longest list open. It's placed by this, so only the bottom moves between tabs. Nothing here may
# depend on which tab is open, or it would still shift by a pixel.
func tallest() -> float:
	var stack := _rows.get_parent() as Control
	var longest: int = Things.CATEGORIES.map(func(name): return Things.builds_in(name).size()).max()
	var row: float = _rows.get_children().filter(func(one): return one is BuildRow)[0].get_combined_minimum_size().y
	var out := ROOM * 2.0 + (stack.get_child_count() - 1) * GAP + longest * row + (longest - 1) * ROW_GAP
	for part in stack.get_children():
		if part != _rows:
			out += part.get_combined_minimum_size().y
	return out


func _open(name: String) -> void:
	if with_hammer:
		kind = name
	else:
		category = name
	_title.text = "%s buildings" % name if with_hammer else name
	for i in _tabs.get_child_count():
		_tabs.get_child(i).is_main = _names()[i] == name
	for row in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	if with_hammer:
		_rows.add_child(Chunky.label(ABOUT, Brush.WORDS - 1, Chunky.FAINT))
	for what in PIECES[name] if with_hammer else Things.builds_in(name):
		_rows.add_child(BuildRow.new(what, BuildShot.of(what, _shots), _has, func(): (piece_picked if with_hammer else picked).emit(what)))
	reset_size()
