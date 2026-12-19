class_name HoldingCard
extends Control

# A small card above the tray's left corner that says what I'm holding: its picture and name, how many I could build with
# what I have, the kinds of its shape, and the keys that work on it. Taking down shows the bin and no count.

const ROOM := 8.0
# Between the picture and the words beside it, and between one row and the next.
const GAP := 8.0
const CHIP_GAP := 3.0
const TAKE_DOWN := "Take down"
const BIN := "bin"

# How many times it has been made again, for tests.
var refreshes := 0
var _what := ""
var _name := ""
var _make := ""
var _is_short := false
var _kinds: Array = []
var _cost := {}
var _shot: Texture2D
var _keys := ChunkyButton.new([])


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_keys)


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit()


# what is a piece, a build, BuildMode.TAKE_DOWN, or "" to hide the card. has says how many of something I have, and is_counted is false to leave the count off.
func show_holding(what: String, keys: Array, has: Callable, is_counted := true) -> void:
	refreshes += 1
	_what = what
	visible = what != ""
	_keys.parts = keys
	_keys.visible = not keys.is_empty()
	_make = ""
	_is_short = false
	_kinds = []
	_cost = {}
	_shot = null
	if what == BuildMode.TAKE_DOWN:
		_name = TAKE_DOWN
	elif what != "":
		var kind: Dictionary = Things.PIECES[what] if Things.PIECES.has(what) else Things.BUILDS[what]
		_name = kind.name
		_cost = kind.get("cost", {})
		var most := BuildTray.Tile.can_make(_cost, has)
		if most >= 0 and is_counted:
			_make = BuildTray.Tile.CAN_MAKE % most
			_is_short = most == 0
		if Things.PIECES.has(what):
			var kinds := PieceKinds.kinds_of(what)
			_kinds = kinds if kinds.size() > 1 else []
		# Made once and kept, and the tray has asked for it already, so this is usually only looking it up.
		_shot = BuildShot.of(what, self)
	_fit()


# Which chip is lit, or -1 with none showing.
func lit_chip() -> int:
	return _kinds.find(_what)


# What one takes, for tests.
func cost_items() -> Array:
	return _cost.keys()


func name_text() -> String:
	return _name


func make_text() -> String:
	return _make


func _each() -> float:
	return BuildTray.Tile.each_of(self)


func _picture() -> Vector2:
	return Vector2(BuildShot.CELLS) * _each()


func _chip_side() -> float:
	return BuildTray.Tile.chip_side()


func _chips_width() -> float:
	return _chip_side() * _kinds.size() + CHIP_GAP * (_kinds.size() - 1) if not _kinds.is_empty() else 0.0


# The row under the picture: the chips, then the keys.
func _row_size() -> Vector2:
	var keys := _keys.get_combined_minimum_size() if _keys.visible else Vector2.ZERO
	var chips := _chips_width()
	return Vector2(chips + (GAP if chips > 0.0 and keys.x > 0.0 else 0.0) + keys.x, maxf(keys.y, _chip_side() if chips > 0.0 else 0.0))


func _words_size() -> Vector2:
	var name := Brush.words_size(_name)
	var make := Brush.words_size(_make) if _make != "" else Vector2.ZERO
	return Vector2(maxf(name.x, make.x), name.y + (make.y if _make != "" else 0.0))


func _get_minimum_size() -> Vector2:
	if _what == "":
		return Vector2.ZERO
	var picture := _picture()
	var row := _row_size()
	var top := Vector2(picture.x + GAP + _words_size().x, maxf(picture.y, _words_size().y))
	var wide := maxf(top.x, row.x)
	var high := top.y + (GAP / 2.0 + row.y if row.y > 0.0 else 0.0)
	return (Vector2(wide, high) + Vector2(ROOM, ROOM) * 2.0).ceil()


func _fit() -> void:
	if not is_inside_tree():
		return
	update_minimum_size()
	size = get_combined_minimum_size()
	var row := _row_size()
	if _keys.visible:
		_keys.size = _keys.get_combined_minimum_size()
		var chips := _chips_width()
		_keys.position = Vector2(ROOM + chips + (GAP if chips > 0.0 else 0.0), size.y - ROOM - row.y + (row.y - _keys.size.y) / 2.0).round()
	queue_redraw()


func _draw() -> void:
	if _what == "":
		return
	var brush := Brush.new(self)
	brush.box(Rect2(Vector2.ZERO, size), Brush.DARK, Brush.LIGHT)
	var picture := _picture()
	var corner := Vector2(ROOM, ROOM)
	if _what == BuildMode.TAKE_DOWN:
		var bin := Icons.texture(BIN)
		var big := bin.get_size() * maxf(roundf(picture.y / bin.get_size().y), 1.0)
		draw_texture_rect(bin, Rect2(Brush.snapped_on(self, corner + ((picture - big) / 2.0).round()), big), false)
	elif _shot != null:
		draw_texture_rect(_shot, Rect2(Brush.snapped_on(self, corner), picture), false)
	var words := _words_size()
	var left := ROOM + picture.x + GAP
	var line := Brush.words_size("Ag").y
	var top := ROOM + maxf(picture.y - words.y, 0.0) / 2.0
	Brush.write(self, _name, Vector2(left, top + Brush.line_up(Brush.WORDS)), Brush.LIGHT)
	if _make != "":
		Brush.write(self, _make, Vector2(left, top + line + Brush.line_up(Brush.WORDS)), BuildTray.Tile.SHORT if _is_short else Brush.LIGHT)
	var row := _row_size()
	var y := size.y - ROOM - row.y
	for i in _kinds.size():
		var side := _chip_side()
		BuildTray.Tile.draw_chip(self, Rect2(Vector2(ROOM + (side + CHIP_GAP) * i, y + (row.y - side) / 2.0), Vector2(side, side)), _kinds[i], _kinds[i] == _what, false)
