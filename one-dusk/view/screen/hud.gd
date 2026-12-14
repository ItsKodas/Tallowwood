class_name Hud
extends Control

# The top corner: how far along the day is, which day, my job, money, and tonight's two dishes.

const CORNER := Vector2(12.0, 6.0)
const GAP := 10.0
const SMALL_GAP := 4.0
# Where on the track dusk starts.
const DUSK_STARTS := (DayLight.DUSK[0] - DayLight.PREP[0]) / (DayLight.DUSK[1] - DayLight.PREP[0])
# In chunky pixels.
const TRACK := Vector2(44.0, 4.0)
const MARK := Vector2(1.0, 8.0)
const DAY := Color("96bcd0")
const DUSK := Color("584b7a")
const GONE := Color("ffd45c")
const MARK_COLOR := Color("ef8a2c")

var _view := {}
var _my_jobs := []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	resized.connect(queue_redraw)
	hide()


func show_view(view: Dictionary, me: String) -> void:
	visible = view.players.has(me)
	_view = view
	_my_jobs = jobs(view, me)
	queue_redraw()


func clear() -> void:
	hide()


# None on my own, when every job's mine.
static func jobs(view: Dictionary, me: String) -> Array:
	var badge: String = view.players.get(me, {}).get("badge", "")
	return [] if badge == CrewJobs.EVERYTHING else Array(badge.split("+", false))


# How much of the day has gone, from 0 to 1. Practice has a clock of its own.
static func day_gone(view: Dictionary) -> float:
	if view.phase == "practice":
		return clampf(view.clock / Tuning.PRACTICE_SECONDS, 0.0, 1.0)
	return clampf((DayLight.hour(view) - DayLight.PREP[0]) / (DayLight.DUSK[1] - DayLight.PREP[0]), 0.0, 1.0)


# Where all of it is, so other things can keep clear.
func covers() -> Rect2:
	return Rect2(CORNER, _line(null)) if visible else Rect2()


func _draw() -> void:
	_line(Brush.new(self))


# Goes along the line, drawing it if there's a brush. Gives its size.
func _line(brush: Brush) -> Vector2:
	var each := Pixels.of(self)
	var high := Icons.small("sun").get_height() * each
	var middle := CORNER.y + high / 2.0
	var track := Rect2(CORNER.x, roundf(middle - TRACK.y * each / 2.0), TRACK.x * each, TRACK.y * each)
	if brush != null:
		_draw_track(brush, track)
	var x := track.end.x + GAP
	# The evening's over once there's no next day.
	if _view.phase == "practice":
		x += _words("Practice", x, middle, brush) + GAP
	elif not _view.over:
		x += _words("Day %d" % _view.day, x, middle, brush) + GAP
	for job in _my_jobs:
		x += _picture(LobbyWords.ICONS[job], x, middle, each, brush) + SMALL_GAP
	x += GAP - SMALL_GAP if not _my_jobs.is_empty() else 0.0
	x += _picture("coin", x, middle, each, brush) + SMALL_GAP
	x += _words(str(_view.money), x, middle, brush) + GAP
	for dish in _view.board:
		x += _picture(dish, x, middle, each, brush) + SMALL_GAP
	return Vector2(x - SMALL_GAP - CORNER.x, high)


# The sun goes along it, over the mark and into the dark part. In the pause it's the moon's turn.
func _draw_track(brush: Brush, track: Rect2) -> void:
	var each := brush.each
	var room := track.grow(-each)
	# It's never dusk in practice.
	var has_dusk: bool = _view.phase != "practice"
	var dusk_at := roundf(room.size.x / each * (DUSK_STARTS if has_dusk else 1.0)) * each
	brush.box(track)
	draw_rect(Rect2(room.position, Vector2(dusk_at, room.size.y)), DAY)
	draw_rect(room.grow_side(SIDE_LEFT, -dusk_at), DUSK)
	var is_night: bool = _view.phase == "pause"
	var gone := 0.0 if is_night else roundf(room.size.x / each * day_gone(_view)) * each
	draw_rect(Rect2(room.position, Vector2(gone, room.size.y)), GONE)
	var mark := Rect2(Vector2(room.position.x + dusk_at, track.get_center().y - MARK.y * each / 2.0), MARK * each)
	if has_dusk:
		draw_rect(mark.grow(each), Brush.DARK)
		draw_rect(mark, MARK_COLOR)
	var picture := Icons.small("moon" if is_night else "sun")
	var size := picture.get_size() * each
	var at := clampf(room.position.x + gone - size.x / 2.0, CORNER.x - each, track.end.x - size.x + each)
	brush.picture(picture, Vector2(at, track.get_center().y - size.y / 2.0).round())


static func _picture(name: String, x: float, middle: float, each: float, brush: Brush) -> float:
	var picture := Icons.small(name)
	if brush != null:
		brush.picture(picture, Vector2(x, middle - picture.get_height() * each / 2.0).round())
	return picture.get_width() * each


static func _words(text: String, x: float, middle: float, brush: Brush) -> float:
	var width := Brush.words_size(text).x
	if brush != null:
		brush.words(text, Vector2(x + width / 2.0, middle))
	return width
