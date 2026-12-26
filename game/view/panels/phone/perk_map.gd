class_name PerkMap
extends Control

# A trade's perks (Perks), drawn as Research draws the stop's tree: a branch down each column, with a link from the first to the second.
# TradesApp says what to show of each. Clicking one picks it out, to read about.

signal picked(perk: String)

const HAS := "has"
const NEXT := "next"
const LATER := "later"
# The stop hasn't opened what it's about yet: blacked out, with no name.
const HIDDEN := "hidden"
const COLORS := [Color("ff8a75"), Color("f2c14e"), Color("8fb4d9")]
const WORDS := Brush.WORDS - 1
# In chunky pixels: a box, the room under its name, and over the first.
const BOX := Vector2(42.0, 27.0)
const GAP := 14.0
const TOP := 3.0
const PICTURE := 2.0

# {perk: {at, name, icon, tip}}.
var perks := {}:
	set(value):
		if perks != value:
			perks = value
			queue_redraw()
var trade := "":
	set(value):
		if trade != value:
			trade = value
			_lay_out()
			queue_redraw()
var picked_perk := "":
	set(value):
		if picked_perk != value:
			picked_perk = value
			queue_redraw()
var _hover := ""
var _each := 2.0
var _rects := {}


func _init(for_trade: String) -> void:
	trade = for_trade
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_notify_transform(true)
	resized.connect(_lay_out)
	mouse_exited.connect(_point_at.bind(""))


func _ready() -> void:
	get_window().size_changed.connect(_lay_out)
	_lay_out()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		queue_redraw()


func rect_of(perk: String) -> Rect2:
	return _rects.get(perk, Rect2())


static func _line() -> float:
	return Brush.words_size("Ag", -1.0, WORDS).y


func _lay_out() -> void:
	if not is_inside_tree():
		return
	_each = Brush.new(self).each
	_rects = {}
	var column := size.x / Perks.BRANCHES
	var box := Vector2(minf(BOX.x * _each, column - _each * 6.0), BOX.y * _each)
	var row := box.y + _line() + GAP * _each
	for perk: String in Perks.OF[trade]:
		var about: Dictionary = Perks.OF[trade][perk]
		var middle: float = column * (about.branch + 0.5)
		_rects[perk] = Rect2(Vector2(middle - box.x / 2.0, TOP * _each + (row if about.has("after") else 0.0)).round(), box.round())
	custom_minimum_size.y = TOP * _each + row * 2.0 - GAP * _each
	queue_redraw()


func perk_at(point: Vector2) -> String:
	for perk: String in _rects:
		if _rects[perk].grow_individual(_each, _each, _each, _line()).has_point(point):
			return perk
	return ""


func _point_at(perk: String) -> void:
	if _hover != perk:
		_hover = perk
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if perk != "" else Control.CURSOR_ARROW
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_point_at(perk_at(event.position))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var perk := perk_at(event.position)
		if perk != "":
			accept_event()
			picked.emit(perk)


func _get_tooltip(at_position: Vector2) -> String:
	return perks.get(perk_at(at_position), {}).get("tip", "")


func _make_custom_tooltip(for_text: String) -> Object:
	return Brush.tip(for_text)


func _draw() -> void:
	if perks.is_empty():
		return
	var brush := Brush.new(self)
	for perk: String in _rects:
		var after: String = Perks.OF[trade][perk].get("after", "")
		if after != "":
			var color: Color = COLORS[Perks.OF[trade][perk].branch]
			var from: Rect2 = _rects[after]
			var top := from.end.y + _line() + _each
			draw_rect(Rect2(Brush.snapped_on(self, Vector2(from.get_center().x - _each / 2.0, top)), Vector2(_each, _rects[perk].position.y - top)),
				color if perks[after].at == HAS else color.darkened(0.75 if perks[perk].at == HIDDEN else 0.4))
	for perk: String in _rects:
		_draw_perk(brush, perk)


func _draw_perk(brush: Brush, perk: String) -> void:
	var it: Dictionary = perks[perk]
	var rect: Rect2 = _rects[perk]
	var color: Color = COLORS[Perks.OF[trade][perk].branch]
	var fill := color.darkened(0.6) if it.at == HAS else TreeMap.FAR if it.at == HIDDEN else PlainLook.FIELD
	var edge := color if it.at == HAS else PlainLook.HIGHLIGHT if it.at == NEXT else TreeMap.FAR_EDGE if it.at == HIDDEN else PlainLook.FAINT.darkened(0.5)
	brush.box(rect, fill.lightened(0.12) if perk == _hover else fill, Brush.LIGHT if perk == _hover else edge, true)
	if perk == picked_perk:
		var out := rect.grow(_each * 2.0)
		for side in [Rect2(out.position, Vector2(out.size.x, _each)), Rect2(out.position.x, out.end.y - _each, out.size.x, _each),
			Rect2(out.position, Vector2(_each, out.size.y)), Rect2(out.end.x - _each, out.position.y, _each, out.size.y)]:
			draw_rect(side, Brush.LIGHT)
	if it.at == HIDDEN:
		return
	var icon := Icons.texture(it.icon)
	var big := icon.get_size() * _each * PICTURE
	draw_texture_rect(icon, Rect2(Brush.snapped_on(self, rect.get_center() - big / 2.0), big), false, Color.WHITE if it.at == HAS else TreeMap.NOT_YET if it.at == LATER else Color(0.85, 0.85, 0.88))
	if it.at == HAS:
		_draw_tick(rect.end - Vector2(TreeMap.TICK[0].length(), TreeMap.TICK.size()) * _each - Vector2.ONE * _each * 2.0)
	var column := size.x / Perks.BRANCHES
	var name := Brush.trimmed(it.name, column - _each * 2.0, WORDS)
	var wide := Brush.words_size(name, -1.0, WORDS).x
	Brush.write(self, name, Vector2(rect.get_center().x - wide / 2.0, rect.end.y + _each * 2.0 + Brush.line_up(WORDS)), color if it.at == HAS else Brush.LIGHT if it.at == NEXT else Chunky.FAINT, WORDS)


func _draw_tick(corner: Vector2) -> void:
	var at := Brush.snapped_on(self, corner)
	for is_edge in [true, false]:
		for y in TreeMap.TICK.size():
			for x in TreeMap.TICK[y].length():
				if TreeMap.TICK[y][x] == "#":
					var dot := Rect2(at + Vector2(x, y) * _each, Vector2.ONE * _each)
					draw_rect(dot.grow(_each) if is_edge else dot, Brush.DARK if is_edge else PlainLook.RATINGS.good)
