class_name JobCard
extends ChunkyButton

# One card in the lobby: an icon, a name and a line for each job on it, and the faces of who has it. Click it to take
# it, or click mine again to give it up.

const ROOM := 9.0
const BETWEEN := 6.0
const FACE_GAP := 4.0

var badge := ""
var _who: Array = []
var _width := 0.0


func _init(shows: String, width: float) -> void:
	badge = shows
	_width = width
	super([], _pick)


# who has it, and whether I can.
func show_who(who: Array, is_free: bool) -> void:
	_who = who
	is_main = who.has(Session.me)
	disabled = not is_free and not is_main
	tooltip_text = "" if who.is_empty() else PlainList.of(who)
	queue_redraw()


func _pick() -> void:
	Session.pick_job("" if is_main else badge)


func _jobs() -> Array:
	return Array(badge.split("+"))


# Alone, all five go side by side.
func _is_wide() -> bool:
	return badge == CrewJobs.EVERYTHING


func _job_width() -> float:
	var room := _width - ROOM * 2.0
	return (room - BETWEEN * (_jobs().size() - 1)) / _jobs().size() if _is_wide() else room


func _job_size(job: String, brush: Brush) -> Vector2:
	var icon := Icons.texture(LobbyWords.ICONS[job]).get_size() * brush.each
	var words := Brush.words_size(LobbyWords.FOR[job], _job_width() - icon.x - BETWEEN, Brush.WORDS - 1)
	return Vector2(_job_width(), maxf(icon.y, Brush.words_size("A").y + words.y))


func _face_high(brush: Brush) -> float:
	return (IconPictures.SIZE + 2) * brush.each


func _fit() -> void:
	if not is_inside_tree():
		return
	var brush := Brush.new(self)
	var highs := _jobs().map(func(job): return _job_size(job, brush).y)
	var high: float = highs.max() if _is_wide() else highs.reduce(func(sum, one): return sum + one, 0.0) + BETWEEN * (highs.size() - 1)
	custom_minimum_size = Vector2(_width, ceilf(high + ROOM * 2.0 + BETWEEN + _face_high(brush)))
	queue_redraw()


func _draw() -> void:
	var brush := Brush.new(self)
	var fill := Strip.HIGHLIGHT if is_main else LIT if is_hovered() and not disabled else Brush.DARK
	brush.box(Rect2(Vector2.ZERO, size), fill)
	var at := Vector2.ONE * ROOM
	for job in _jobs():
		_draw_job(job, at, brush)
		at += Vector2(_job_width() + BETWEEN, 0.0) if _is_wide() else Vector2(0.0, _job_size(job, brush).y + BETWEEN)
	var each := (size.x - ROOM * 2.0) / maxi(_who.size(), 1)
	for i in _who.size():
		_draw_person(_who[i], Vector2(ROOM + i * each, size.y - ROOM - _face_high(brush)), each - FACE_GAP, brush)


# A name that's too long for its share ends in dots. Resting the mouse on the card shows all of it.
func _draw_person(player: String, at: Vector2, width: float, brush: Brush) -> void:
	if not Session.looks.has(player):
		# The host has just gone, and this card is about to.
		return
	brush.picture(Faces.of(Session.looks[player]), at)
	var high := _face_high(brush)
	var line := TextLine.new()
	line.add_string("You" if player == Session.me else player, Brush.font(), Brush.WORDS)
	line.width = width - high - FACE_GAP
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS_FORCE
	var corner := at + Vector2(high + FACE_GAP, (high - line.get_size().y) / 2.0).round()
	line.draw_outline(get_canvas_item(), corner, Brush.EDGE, Brush.DARK)
	line.draw(get_canvas_item(), corner, Brush.LIGHT)


func _draw_job(job: String, at: Vector2, brush: Brush) -> void:
	var icon := Icons.texture(LobbyWords.ICONS[job])
	brush.picture(icon, at)
	var x := at.x + icon.get_width() * brush.each + BETWEEN
	var up := Brush.font().get_ascent(Brush.WORDS)
	var width := _job_width() - (x - at.x)
	draw_string(Brush.font(), Vector2(x, at.y + up), Goals.JOBS[job], HORIZONTAL_ALIGNMENT_LEFT, width, Brush.WORDS + 1, Brush.LIGHT)
	draw_multiline_string(Brush.font(), Vector2(x, at.y + up + Brush.words_size("A").y), LobbyWords.FOR[job], HORIZONTAL_ALIGNMENT_LEFT, width, Brush.WORDS - 1, -1, Brush.LIGHT if is_main else Chunky.FAINT)
