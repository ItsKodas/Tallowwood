class_name Guide
extends Control

# Everything on the screen that's only for me: the E key at the station I'm at, the arrow to the next thing worth doing,
# what to click while I choose a spot, how to stop what I'm busy at, and what I've just tasted, heard or been refused.
# It draws after Overlay and keeps off the signs, names and words that are already there.

const ARROW := ["...yyyyy...", "...ywyyy...", "...ywyyy...", "yyyywyyyyyy", ".yyyyyyyyy.", "..yyyyyyy..", "...yyyyy...", "....yyy....", ".....y....."]
const DIAGONAL := [".yy......", "ywyy....y", "yywyy..yy", ".yywyyyyy", "..yywyyyy", "...yyyyyy", "...yyyyyy", "..yyyyyyy", ".yyyyyyyy"]
const BOB_SECONDS := 1.2
const WIDEST_WORDS := 260.0
const GAP := 4.0
# Above my head. The bar that's there while I work fits under it.
const LIFT := 12.0
const WORK_LIFT := 24.0
# How wide I am on the screen, about.
const MY_WIDTH := 40.0
# Once I've gone this far, I know how to walk.
const WALKED := 1.5

var _main: Main
var _overlay: Overlay
var _goal := {}
# What the goal was worked out from, besides the view. See Hands.mine().
var _mine := {}
var _goal_words := GoalWords.new()
var _memory := GoalMemory.new()
var _arrows := {}
var _time := 0.0
# Where I was first, or null before I'm anywhere.
var _started_at: Variant = null
var _has_walked := false
# Where things are, as it's drawn.
var _taken: Array = []


func _init(main: Main, overlay: Overlay) -> void:
	_main = main
	_overlay = overlay
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func show_view(view: Dictionary) -> void:
	_mine = _main.hands.mine()
	_goal = _memory.goal(view, Session.me, _mine)
	if not _goal.is_empty():
		_goal_words.hear(_goal.text)


func clear() -> void:
	_goal = {}
	_goal_words.forget()
	_memory.forget()
	_started_at = null


# The station the arrow points at, or "" while there's no arrow: nowhere to go, I'm already there, or I'm busy.
func arrow_station() -> String:
	if _goal.is_empty() or _is_busy():
		return ""
	return "" if _goal.station == _main.station or _above_goal() == null else _goal.station


# Where it points on the screen. null while there's no arrow. Saying ready is done in the corner.
func arrow_at() -> Variant:
	if _is_about_ready():
		var button := _main.ready_note.covers()
		return Vector2(button.get_center().x, button.position.y)
	return null if arrow_station() == "" else _main.screen.on_screen(_above_goal())


# What's beside the station I'm at. Nothing while its choices are open.
func here() -> Dictionary:
	if _is_busy() or not _main.keys.are_free():
		return Here.NOTHING
	return Here.at(_main.station, _main.hands.deed_at(_main.station), _main.place.view, Session.me, _main.hands.mine())


# The goal's words, if they're showing.
func goal_words() -> String:
	return _goal_words.showing() if arrow_at() != null or _has_nowhere_to_go() else ""


# The open strip goes over its station, and off me. Once a frame, when the camera has stopped.
func seat_strip() -> void:
	var strip := _main.hands.panel
	if strip == null:
		return
	var top: Variant = _above(_main.station)
	strip.sit(_head() if top == null else _main.screen.on_screen(top), _main.edges() + [_my_body()], size)


func shows_how_to_walk() -> bool:
	return not _has_walked and not _is_busy() and _main.keys.are_free()


func _process(delta: float) -> void:
	_time += delta
	if not _goal.is_empty() and _started_at == null:
		_started_at = _main.crew.spot
	_has_walked = _has_walked or (_started_at != null and _main.crew.spot.distance_to(_started_at) >= WALKED)
	if not _goal.is_empty() and _main.hands.mine() != _mine:
		show_view(_main.place.view)
	if goal_words() != "":
		_goal_words.step(delta)
	queue_redraw()


func _draw() -> void:
	if not _main.place.view.get("players", {}).has(Session.me):
		return
	var brush := Brush.new(self)
	var head := _head()
	_taken = _overlay.taken.duplicate()
	_taken.append_array(_main.keep_clear())
	var me := _my_body()
	_draw_here(brush, me)
	_draw_arrow(brush, me)
	if _main.placing.is_open():
		_draw_placing(head, brush)
	if shows_how_to_walk():
		_put([{"key": "WASD"}, {"words": "Walk"}], head - Vector2(0.0, LIFT), brush)
	if _main.hands.work.word != "":
		_put([{"key": "Esc"}, {"words": "Stop"}], head - Vector2(0.0, WORK_LIFT), brush)
	_draw_said(brush, head, me)


func _draw_here(brush: Brush, me: Rect2) -> void:
	var now := here()
	var top: Variant = _above(_main.station)
	if top == null:
		return
	var at: Vector2 = _main.screen.on_screen(top)
	_taken.append(me)
	var words := [] if now.words == "" else ([{"icon": "warning"}] if now.is_warning else []) + [{"words": now.words}]
	if not words.is_empty():
		at.y = _put(words, at, brush).position.y
	if now.icon != "":
		_put([{"key": "E"}, {"icon": now.icon}], at, brush)
	_taken.erase(me)


# Puts a line of icons and words over a spot, or as near as there's room.
func _put(parts: Array, over: Vector2, brush: Brush) -> Rect2:
	var box := brush.line_size(parts)
	var rect := SignPlaces.nearest_free(Rect2(over - Vector2(box.x / 2.0, box.y + GAP), box), _taken, size)
	brush.line(parts, rect.position)
	_taken.append(rect)
	return rect


# Over me rather than by the mouse, which could be off the window.
func _draw_placing(head: Vector2, brush: Brush) -> void:
	var over := head - Vector2(0.0, LIFT)
	over.y = _put([{"key": "Esc"}, {"words": "Leave it"}], over, brush).position.y
	_put([{"words": _main.placing.hint}], over, brush)


func _draw_arrow(brush: Brush, me: Rect2) -> void:
	var at: Variant = arrow_at()
	var text := goal_words()
	if at == null:
		if text != "":
			_put([{"words": text}], Vector2(0.0, _main.edges()[0].end.y + brush.line_size([{"words": text}]).y + GAP * 2.0), brush)
		return
	var place := ArrowPlace.point(at, _my_feet(), size)
	var bob: Vector2 = place.toward * roundf(sin(_time * TAU / BOB_SECONDS)) * brush.each
	var parts := ArrowPlace.parts(place.tip, place.toward, brush.each)
	var both: Rect2 = parts.arrow.merge(parts.icon)
	# It moves up past a sign and never covers one.
	var free := SignPlaces.find_room(both.grow(brush.each), _taken, size)
	var moved := free.position - both.grow(brush.each).position
	brush.picture(_arrow(place.toward), (parts.arrow.position + moved + bob).round())
	brush.picture(Icons.texture(Icons.for_goal(_goal, _main.place.view)), (parts.icon.position + moved).round())
	_taken.append(free)
	if text != "":
		_taken.append(me)
		_put([{"words": text}], Vector2(free.get_center().x, free.position.y), brush)
		_taken.erase(me)


# What I've tasted or heard is a speech bubble of mine. What I've been refused is a dark note with a cross.
func _draw_said(brush: Brush, head: Vector2, me: Rect2) -> void:
	_taken.append(me)
	for words in _main.hands.told.showing():
		var rect := _room_over(head, Brush.note_size(words, WIDEST_WORDS))
		if rect.end.y <= head.y:
			brush.speech(words, rect, head.x)
		else:
			brush.note(words, rect, Brush.SPOKEN, Brush.DARK, Brush.DARK)
	var refused := "\n".join(_main.hands.refusals.showing())
	if refused != "":
		var cross := Icons.texture("cross").get_size() * brush.each
		var words := Brush.note_size(refused, WIDEST_WORDS)
		var rect := _room_over(head, Vector2(words.x + cross.x, maxf(words.y, cross.y + Brush.PAD.y)))
		brush.box(rect)
		brush.picture(Icons.texture("cross"), Vector2(rect.position.x + Brush.PAD.x / 2.0, rect.get_center().y - cross.y / 2.0).round())
		brush.note_words(refused, Rect2(Vector2(rect.position.x + cross.x, rect.get_center().y - words.y / 2.0), words))


func _room_over(head: Vector2, box: Vector2) -> Rect2:
	var rect := SignPlaces.nearest_free(Rect2((head - Vector2(box.x / 2.0, box.y + LIFT)).round(), box), _taken, size)
	_taken.append(rect)
	return rect


func _has_nowhere_to_go() -> bool:
	return not _goal.is_empty() and not _is_busy() and _goal.station == ""


func _is_about_ready() -> bool:
	return _goal.get("ask", "") == "ready" and not _is_busy() and _main.ready_note.visible

# Working at something, or choosing.
func _is_busy() -> bool:
	return _main.hands.work.word != "" or _main.hands.panel != null or _main.placing.is_open()


func _above(station: String) -> Variant:
	return null if station == "" else StationTops.above(station, _main.place.view, _main.place.yard.seated(), _main.crew.spot)


func _above_goal() -> Variant:
	return StationTops.above_goal(_goal, _main.place.view, _main.place.yard.seated(), _main.crew.spot)


func _head() -> Vector2:
	return _main.screen.on_screen(_main.crew.above_me())


# Where I'm drawn, which is a moment behind where I am if something has just moved me.
func _my_body() -> Rect2:
	var above := _main.crew.above_me()
	var head := _main.screen.on_screen(above)
	return Rect2(head.x - MY_WIDTH / 2.0, head.y, MY_WIDTH, _main.screen.on_screen(Vector3(above.x, 0.0, above.z)).y - head.y)


func _my_feet() -> Vector2:
	return _main.screen.on_screen(Vector3(_main.crew.spot.x, 0.0, _main.crew.spot.y))


# Both are drawn pointing down, or down and to the right, and turned from there.
func _arrow(toward: Vector2) -> ImageTexture:
	if not _arrows.has(toward):
		var rows := PackedStringArray(ARROW if toward.x == 0.0 or toward.y == 0.0 else DIAGONAL)
		if toward.y == 0.0:
			rows = PackedStringArray(range(rows[0].length()).map(func(i): return "".join(Array(rows).map(func(row): return row[i]))))
		if toward.x < 0.0:
			rows = PackedStringArray(Array(rows).map(func(row): return row.reverse()))
		if toward.y < 0.0:
			rows.reverse()
		_arrows[toward] = Icons.make(rows)
	return _arrows[toward]
