class_name BuildMenu
extends ChunkyPanel

# What E opens: every kind of thing to build, with a picture of each, what it costs and how much of that I have.

signal picked(what: String)
signal piece_picked(what: String)
signal take_down_pressed
signal closed

const WIDTH := 470.0
const ROOM := 14.0
const GAP := 10
const ROW_GAP := 6
const TAB_ICONS := {"Storage": "crate", "Selling": "sign", "Sleeping": "bed", "Making": "hammer", "Building": "house", "Ground": "path", "Fences": "fence", "Comforts": "flame"}

# Real buildings, which are drawn first and built later. They aren't a category of Things.BUILDS.
const BUILDING := "Building"
const TABS := ["Storage", "Selling", "Sleeping", "Making", BUILDING, "Ground", "Fences", "Comforts"]
const ABOUT := "Draw it first, for free. Then anyone can build it."
const NO_HAMMER := "Make a hammer at a workbench first."

# The one I had open last time.
static var category: String = TABS[0]
static var is_stone := false

# Keeps the pictures, so they're only drawn once.
var _shots: Node
var _has: Callable
var _tabs := Chunky.row([], 4)
var _title := Chunky.label("", Chunky.TITLE)
var _rows := Chunky.stack([], ROW_GAP)


# has says how many of something I can build with.
func _init(shots: Node, has: Callable) -> void:
	_shots = shots
	_has = has
	var close := ChunkyButton.new([{"words": "Close"}, {"key": "E"}], func(): closed.emit())
	var take_down := ChunkyButton.new([{"icon": "bin"}, {"words": "Take something down"}], func(): take_down_pressed.emit())
	take_down.tooltip_text = "You get everything back"
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	super([_tabs, _title, _rows, Chunky.row([take_down, space, close])], ROOM, GAP)
	custom_minimum_size.x = WIDTH
	for name in TABS:
		var tab := ChunkyButton.new([{"icon": TAB_ICONS[name]}], _open.bind(name))
		tab.tooltip_text = name
		_tabs.add_child(tab)
	_open(category)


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
	category = name
	_title.text = name
	for i in _tabs.get_child_count():
		_tabs.get_child(i).is_main = TABS[i] == name
	for row in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	if name == BUILDING:
		_show_pieces()
	for what in Things.builds_in(name):
		_rows.add_child(BuildRow.new(what, BuildShot.of(what, _shots), _has, func(): picked.emit(what)))
	reset_size()


# Shorter than the longest tab, so the panel never has to grow for it.
func _show_pieces() -> void:
	var has_hammer: bool = _has.call(Things.HAMMER) > 0
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var kinds := [false, true].map(func(stone):
		return ChunkyButton.new([{"icon": "bricks" if stone else "planks"}, {"words": "Stone" if stone else "Timber"}], func():
			is_stone = stone
			_open(BUILDING), is_stone == stone))
	_rows.add_child(Chunky.row([Chunky.label(ABOUT if has_hammer else NO_HAMMER, Brush.WORDS - 1, Chunky.FAINT if has_hammer else BuildRow.SHORT), space] + kinds, 4))
	for what in ["stone_floor", "stone_wall", "door"] if is_stone else ["timber_floor", "timber_wall", "door"]:
		_rows.add_child(BuildRow.new(what, BuildShot.of(what, _shots), _has, func(): piece_picked.emit(what)))
