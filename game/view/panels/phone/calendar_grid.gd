class_name CalendarGrid
extends Control

# A season's 30 days, six to a row, each a box with its number and what's on it. CalendarApp says what to show. Clicking one picks
# it out, to read about.

signal picked(day: int)

const ACROSS := 6
const DOWN := 5
const WORDS := Brush.WORDS - 1
# In chunky pixels: the room between days and round the lot, and before the number.
const GAP := 2.0
const PAD := 3.0
# One icon goes over the next in a small window, but never over more of it than this.
const MOST_OVER := 0.5
const PAST := Color("1b1725")

# The first day it shows, today, and the one that's picked, all counted as state.day is.
var first := 1
var today := 1
var picked_day := 1
# {day: its icons}, only for days with any.
var icons := {}
var _hover := 0


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_notify_transform(true)
	resized.connect(queue_redraw)
	mouse_exited.connect(_point_at.bind(0))


func _ready() -> void:
	get_window().size_changed.connect(queue_redraw)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		queue_redraw()


func show_days(from: int, now: int, pick: int, with: Dictionary) -> void:
	if [first, today, picked_day, icons] == [from, now, pick, with]:
		return
	first = from
	today = now
	picked_day = pick
	icons = with
	queue_redraw()


# Where a day's box is. They share out the room to the pixel, so the last one ends where the grid does.
func rect_of(day: int) -> Rect2:
	var at := Vector2i((day - first) % ACROSS, (day - first) / ACROSS)
	var gap := GAP * Brush.new(self).each
	var step := (size - Vector2.ONE * gap) / Vector2(ACROSS, DOWN)
	var from := (Vector2.ONE * gap + Vector2(at) * step).round()
	return Rect2(from, ((Vector2.ONE * gap + Vector2(at + Vector2i.ONE) * step).round() - from - Vector2.ONE * gap).max(Vector2.ONE))


# The day under a point, or 0.
func day_at(point: Vector2) -> int:
	for day in range(first, first + Seasons.LONG):
		if rect_of(day).has_point(point):
			return day
	return 0


func _point_at(day: int) -> void:
	if _hover != day:
		_hover = day
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if day != 0 else Control.CURSOR_ARROW
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_point_at(day_at(event.position))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var day := day_at(event.position)
		if day != 0:
			accept_event()
			picked.emit(day)


func _draw() -> void:
	var brush := Brush.new(self)
	for day in range(first, first + Seasons.LONG):
		_draw_day(brush, day)


func _draw_day(brush: Brush, day: int) -> void:
	var rect := rect_of(day)
	var is_past := day < today
	var fill := PAST if is_past else PlainLook.FIELD
	if day == _hover:
		fill = fill.lightened(0.12)
	var edge := PlainLook.HIGHLIGHT if day == today else PlainLook.FAINT.darkened(0.75 if is_past else 0.5)
	brush.box(rect, fill, edge, true)
	if day == today:
		_ring(rect.grow(-brush.each), brush.each, PlainLook.HIGHLIGHT)
	if day == picked_day:
		_ring(rect.grow(brush.each), brush.each, Brush.LIGHT)
	var corner := rect.position + Vector2.ONE * PAD * brush.each
	var number := str(Seasons.day_in(day))
	var ink := PlainLook.FAINT.darkened(0.45) if is_past else PlainLook.HIGHLIGHT if day == today else Brush.LIGHT
	if icons.has(day):
		_draw_icons(brush, rect.grow(-brush.each), icons[day], is_past, Rect2(corner, Vector2(Brush.words_size(number, -1.0, WORDS).x, Brush.capital(WORDS))).grow(brush.each))
	Brush.write(self, number, corner + Vector2(0.0, Brush.capital(WORDS)), ink, WORDS)


# Along the bottom from the right, the first of them in front, and clear of the number. Any there's no room for are a dot each in the top corner.
func _draw_icons(brush: Brush, inside: Rect2, names: Array, is_past: bool, number: Rect2) -> void:
	var each := brush.each
	var wide := (IconPictures.SIZE + 2) * each
	# Beside the number if they can't go under it.
	if inside.end.y - IconPictures.SIZE * each < number.end.y:
		inside = Rect2(number.end.x, inside.position.y, inside.end.x - number.end.x, inside.size.y)
	var fit := mini(1 + maxi(floori((inside.size.x - wide) / (wide * MOST_OVER)), 0), names.size())
	var step := minf(floorf((inside.size.x - wide) / maxi(fit - 1, 1) / each) * each, wide)
	for i in range(fit - 1, -1, -1):
		var picture := Icons.faded(names[i]) if is_past else Icons.texture(names[i])
		var big := picture.get_size() * each
		brush.picture(picture, Vector2(inside.end.x - wide - step * i + (wide - big.x) / 2.0, inside.end.y - (wide + big.y) / 2.0))
	for i in names.size() - fit:
		draw_rect(Rect2(Brush.snapped_on(self, Vector2(inside.end.x - each * (2.0 + i * 2.0), inside.position.y + each)), Vector2.ONE * each), Brush.LIGHT)


func _ring(rect: Rect2, each: float, color: Color) -> void:
	for side in [Rect2(rect.position, Vector2(rect.size.x, each)), Rect2(rect.position.x, rect.end.y - each, rect.size.x, each),
		Rect2(rect.position, Vector2(each, rect.size.y)), Rect2(rect.end.x - each, rect.position.y, each, rect.size.y)]:
		draw_rect(side, color)
