class_name SelectionCard
extends Control

# A small card in the holding card's corner that says what's selected, and has the one button for it: take it down, mark it
# to come down, clear its marks or call off a move. Greyed, with the reason as its tooltip, when the button would do nothing.

signal pressed
# The other button, with any stockpile that's planned, half built or empty: choose what goes in them all.
signal choose_pressed

const ROOM := 8.0
const GAP := 8.0
const CHOOSE := "Choose what goes in it"
const CHOOSE_ALL := "Choose for the %d empty stockpiles"
const CHOOSE_ONE := "Choose for the empty stockpile"
# What the pictures that aren't builds are drawn from, in the same chunky pixels as the other icons.
const ICONS := {
	"roof": """
....rrr....
..rrrrrrr..
.rrrrrrrrr.
rrrrRRRRrrr
rrRRRRRRRRr
RRRRRRRRRRR
...........
...........
...........
...........
...........""",
	"soil": """
...........
...........
...........
...........
..B.BB..B..
.BBBBBBBBB.
BBbBBbBBbBB
bbbbbbbbbbb
BbbBbbbBbbB
bbbbbbbbbbb
...........""",
	"move": """
.....w.....
....www....
...wwwww...
.....w.....
.w...w...w.
wwwwwwwwwww
.w...w...w.
.....w.....
...wwwww...
....www....
.....w.....""",
}

var _name := ""
# A second line under the name, or "".
var _line := ""
var _words := ""
var _icon := ""
var _shot: Texture2D
var _button := ChunkyButton.new([])
var _choose := ChunkyButton.new([{"words": CHOOSE}])


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_button.pressed.connect(func(): pressed.emit())
	add_child(_button)
	_choose.visible = false
	_choose.pressed.connect(func(): choose_pressed.emit())
	add_child(_choose)


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit()


# card is what Selection.card gives: name, line, what (a build or piece), icon, button, greyed, piles. {} hides it.
func show_for(card: Dictionary) -> void:
	_name = card.get("name", "")
	_line = card.get("line", "")
	visible = _name != ""
	_words = card.get("button", "")
	_icon = card.get("icon", "")
	_shot = null
	var what: String = card.get("what", "")
	if visible and what != "" and _icon == "":
		_shot = BuildShot.of(what, self)
	_button.parts = [{"words": _words}, Keys.part("delete_picked")]
	var why: String = card.get("greyed", "")
	_button.disabled = why != ""
	_button.tooltip_text = why
	var piles: Array = card.get("piles", [])
	_choose.visible = not piles.is_empty()
	_choose.parts = [{"words": CHOOSE_ALL % piles.size() if piles.size() > 1 else CHOOSE if what != "" else CHOOSE_ONE}]
	_fit()


func name_text() -> String:
	return _name


func line_text() -> String:
	return _line


func button_text() -> String:
	return _words


func is_greyed() -> bool:
	return _button.disabled


# Where the button for choosing what goes in a stockpile is, or nowhere.
func choose_rect() -> Rect2:
	return Rect2(_choose.position, _choose.size) if _choose.visible else Rect2()


func why_greyed() -> String:
	return _button.tooltip_text


# Pressing the button, for tests (a greyed one does nothing, as with the mouse).
func press() -> void:
	if not _button.disabled:
		_button.pressed.emit()


func button_rect() -> Rect2:
	return Rect2(_button.position, _button.size)


# Why the button's greyed, for the note by the pointer while it's on the button, or "".
func note_at(pointer: Vector2) -> String:
	if not is_visible_in_tree() or not _button.disabled or not _button.get_global_rect().has_point(pointer):
		return ""
	return _button.tooltip_text


func _each() -> float:
	return BuildTray.Tile.each_of(self)


# How big the picture is: none for many things, so the name starts at the left.
func _picture() -> Vector2:
	return Vector2(BuildShot.CELLS) * _each() if _icon != "" or _shot != null else Vector2.ZERO


func _text() -> String:
	return _name if _line == "" else _name + "\n" + _line


func _words_size() -> Vector2:
	return Brush.words_size(_text())


# Where the words stand: past the picture, if there is one, and level with its middle.
func words_at() -> Vector2:
	var picture := _picture()
	var top := ROOM + maxf(picture.y - _words_size().y, 0.0) / 2.0
	return Vector2(ROOM + (picture.x + GAP if picture.x > 0.0 else 0.0), top + Brush.line_up(Brush.WORDS))


func _get_minimum_size() -> Vector2:
	if _name == "":
		return Vector2.ZERO
	var picture := _picture()
	var words := _words_size()
	var top := Vector2((picture.x + GAP if picture.x > 0.0 else 0.0) + words.x, maxf(picture.y, words.y))
	var button := _button.get_combined_minimum_size()
	if _choose.visible:
		var other := _choose.get_combined_minimum_size()
		button = Vector2(maxf(button.x, other.x), button.y + GAP / 2.0 + other.y)
	return (Vector2(maxf(top.x, button.x), top.y + GAP / 2.0 + button.y) + Vector2(ROOM, ROOM) * 2.0).ceil()


func _fit() -> void:
	if not is_inside_tree():
		return
	update_minimum_size()
	size = get_combined_minimum_size()
	_button.size = _button.get_combined_minimum_size()
	_button.position = Vector2(ROOM, size.y - ROOM - _button.size.y).round()
	_choose.size = _choose.get_combined_minimum_size()
	_choose.position = Vector2(ROOM, _button.position.y - GAP / 2.0 - _choose.size.y).round()
	queue_redraw()


func _draw() -> void:
	if _name == "":
		return
	var brush := Brush.new(self)
	brush.box(Rect2(Vector2.ZERO, size), Brush.DARK, Brush.LIGHT)
	var picture := _picture()
	var corner := Vector2(ROOM, ROOM)
	if _icon != "":
		var icon := _icon_texture()
		var big := icon.get_size() * maxf(floorf(picture.y / icon.get_size().y), 1.0)
		draw_texture_rect(icon, Rect2(Brush.snapped_on(self, corner + ((picture - big) / 2.0).round()), big), false)
	elif _shot != null:
		draw_texture_rect(_shot, Rect2(Brush.snapped_on(self, corner), picture), false)
	Brush.write(self, _text(), words_at(), Brush.LIGHT)


func _icon_texture() -> Texture2D:
	if not ICONS.has(_icon):
		return Icons.texture(_icon)
	var key := "selection " + _icon
	# Made once and kept, not on every draw.
	if not Icons.kept.has(key):
		Icons.kept[key] = Icons.make(ICONS[_icon].strip_edges().split("\n"))
	return Icons.kept[key]
