class_name BuildMenu
extends ChunkyPanel

# What E opens: every kind of thing to build, with a picture of each, what it costs and how much of that I have.

signal picked(what: String)
signal take_down_pressed
signal closed

const WIDTH := 470.0
const TAB_ICONS := {"Storage": "crate", "Selling": "sign", "Sleeping": "bed", "Ground": "path", "Fences": "fence", "Comforts": "flame"}

# The one I had open last time.
static var category: String = Things.CATEGORIES[0]

# Keeps the pictures, so they're only drawn once.
var _shots: Node
var _has: Callable
var _tabs := Chunky.row([], 4)
var _title := Chunky.label("", Chunky.TITLE)
var _rows := Chunky.stack([], 6)


# has says how many of something I can build with.
func _init(shots: Node, has: Callable) -> void:
	_shots = shots
	_has = has
	var close := ChunkyButton.new([{"words": "Close"}, {"key": "E"}], func(): closed.emit())
	var take_down := ChunkyButton.new([{"icon": "bin"}, {"words": "Take something down"}], func(): take_down_pressed.emit())
	take_down.tooltip_text = "You get everything back"
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	super([_tabs, _title, _rows, Chunky.row([take_down, space, close])], 14.0, 10)
	custom_minimum_size.x = WIDTH
	for name in Things.CATEGORIES:
		var tab := ChunkyButton.new([{"icon": TAB_ICONS[name]}], _open.bind(name))
		tab.tooltip_text = name
		_tabs.add_child(tab)
	_open(category)


# What I have may have changed.
func refresh() -> void:
	for row in _rows.get_children():
		row.refresh()


# How tall it is with the longest list open. It's placed by this, so only the bottom moves between tabs.
func tallest() -> float:
	var longest: int = Things.CATEGORIES.map(func(name): return Things.builds_in(name).size()).max()
	var row := _rows.get_child(0) as Control
	return size.y + (longest - _rows.get_child_count()) * (row.get_combined_minimum_size().y + _rows.get_theme_constant("separation"))


func _open(name: String) -> void:
	category = name
	_title.text = name
	for i in _tabs.get_child_count():
		_tabs.get_child(i).is_main = Things.CATEGORIES[i] == name
	for row in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	for what in Things.builds_in(name):
		_rows.add_child(BuildRow.new(what, BuildShot.of(what, _shots), _has, func(): picked.emit(what)))
	reset_size()
