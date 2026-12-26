class_name ParkingMap
extends MapView

# The road and the front of the land from above, as the M map shows it, small enough for the phone. Clicking a
# bay picks it. Dragging along the road marks it No parking, or, starting on a mark, clears it. Nothing is sent until the
# drag ends, and the app sends it.

signal picked(id: int)
signal marked(from: int, to: int, is_on: bool)

# The least of the road it shows at once, in tiles: as much as the land was wide before it grew, so a bay is still big
# enough to click. It shows more if there's room left over at that size. It starts round where I am, and the wheel slides
# it along.
const WIDE := 44.0
# The least of the road, the strip and the front of the land it shows, from the far side of the road back, in tiles.
const TALL := 31.0
const FROM := -11.0
const SLIDES := 4.0
const HOVER := Color("fff3c4")
const KEPT_CLEAR := Color("86dcff")

# Where paths come down to the road, which the app works out. Tinted so it's plain why nobody stops there.
var path_ends := {}
# Where driveway meets the road, and the room to turn either side: kept clear the same.
var driveway_ends := {}
# The bay picked in the app, or 0.
var picked_id := 0
# Where the pointer is on the ground, or INF when it's off the map.
var hover := Vector2.INF
var _drag_from := -1
var _drag_to := -1
var _drag_on := true
# The road, the strip and the front of the land that's shown, in tiles.
var view := Rect2(0, FROM, WIDE, TALL)


func _init() -> void:
	super()
	clip_contents = true
	# It fills the room the app gives it, and never holds the phone bigger than that.
	custom_minimum_size = Vector2(WIDE, TALL) * 2.0
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _ready() -> void:
	super()
	_fit_phone()
	look_along(_my_x())


# Whole window pixels a tile, as big as fits the least it shows in the room it has, still looking along the same bit of road.
# Whatever room's left over shows more road, and more of the land behind.
func _fit_phone() -> void:
	_scale = Brush.screen_scale()
	window = Vector2i((size * _scale).floor())
	if window.x <= 0 or window.y <= 0:
		return
	tile = maxi(floori(minf(window.x / WIDE, window.y / TALL) / PixelScreen.SHRINK), 1) * PixelScreen.SHRINK
	var middle := view.get_center().x
	# Never wider than the road. Up the map, past the back of the land is only dark, keeping the road along the bottom.
	view.size = Vector2(minf(window.x / float(tile), Plot.SIZE.x), window.y / float(tile))
	look_along(middle)


func _process(_delta: float) -> void:
	if not is_equal_approx(Brush.screen_scale(), _scale):
		_fit_phone()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_fit_phone()
	elif what == NOTIFICATION_MOUSE_EXIT and _drag_from < 0:
		hover = Vector2.INF
		queue_redraw()


# Shows the road round x, kept on the land.
func look_along(x: float) -> void:
	view.position.x = clampf(floorf(x - view.size.x / 2.0), 0.0, maxf(Plot.SIZE.x - view.size.x, 0.0))
	# Always whole, as MapView has it.
	_origin = (view.end * tile).round()
	queue_redraw()


func _my_x() -> float:
	var mine: Variant = Session._places.get(Session.me, {}).get("position") if Session.is_in() else null
	return mine.x if mine is Vector2 else Plot.START.x


static func column(x: float) -> int:
	return clampi(floori(x), 0, Plot.SIZE.x - 1)


# The bay drawn here, or 0.
static func bay_at(state: Dictionary, ground: Vector2) -> int:
	for id: int in state.builds:
		var build: Dictionary = state.builds[id]
		if Parking.is_bay(build.what) and build.has("cell") and Parking.drawn_rect(build).has_point(ground):
			return id
	return 0


# The marks as they'd be once this drag is sent: only on my phone until then.
func marks_now() -> Dictionary:
	var marks: Dictionary = Session.state.get("no_parking", {})
	if _drag_from < 0:
		return marks
	marks = marks.duplicate()
	for x in Parking.columns(_drag_from, _drag_to):
		if _drag_on:
			marks[x] = Session.me
		else:
			marks.erase(x)
	return marks


func is_dragging() -> bool:
	return _drag_from >= 0


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		hover = to_ground(event.position * _scale)
		if _drag_from >= 0:
			_drag_to = column(hover.x)
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
		# Drawn as the camera sees it, so x goes up to the left.
		var way := 1.0 if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_LEFT] else -1.0
		var was := view.position.x
		look_along(view.get_center().x + way * SLIDES)
		hover = to_ground(event.position * _scale)
		if _drag_from >= 0:
			_drag_to = column(hover.x)
		# At the end of the road it stays put.
		if view.position.x != was:
			accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var ground := to_ground(event.position * _scale)
		if event.pressed:
			var bay := bay_at(Session.state, ground)
			if bay != 0:
				picked.emit(bay)
			elif ground.y < 0.0:
				_drag_from = column(ground.x)
				_drag_to = _drag_from
				_drag_on = not Session.state.get("no_parking", {}).has(_drag_from)
		elif _drag_from >= 0:
			_drag_to = column(ground.x)
			# Let go off the map, it isn't pointing at anything here any more.
			if not Rect2(Vector2.ZERO, size).has_point(event.position):
				hover = Vector2.INF
			var from := _drag_from
			_drag_from = -1
			marked.emit(from, _drag_to, _drag_on)
		accept_event()
		queue_redraw()


func _draw() -> void:
	if not Session.is_in():
		return
	var state := Session.state
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE / _scale)
	draw_rect(Rect2(Vector2.ZERO, Vector2(window)), BACK)
	var shown := Rect2i(view.position.floor(), view.size.ceil()).grow(1)
	var is_real := _draw_picture()
	if is_real:
		_draw_road_lines()
		_draw_grid()
	else:
		_draw_ground(state, shown)
		_draw_wild(state.wild, shown)
		_draw_road()
		_draw_strip_driveway(state)
	for x: int in path_ends.merged(driveway_ends):
		_fill(Rect2(x, NO_PARKING_FROM, 1.0, GRAVEL_TO - NO_PARKING_FROM), Color(KEPT_CLEAR, 0.45))
	_draw_no_parking(marks_now())
	for id in state.builds:
		if not is_real:
			_draw_build(state.builds[id])
		elif Parking.is_bay(state.builds[id].what):
			_draw_bay(state.builds[id], false)
	if not is_real:
		_draw_pieces(state.walls, state.floors)
	_draw_edge()
	_draw_pointing(state)
	draw_set_transform(Vector2.ZERO)


# The picked bay, and what a click would do under the pointer.
func _draw_pointing(state: Dictionary) -> void:
	if state.builds.has(picked_id):
		_outline(Parking.drawn_rect(state.builds[picked_id]), GHOST, 2.0)
	if not hover.is_finite() or _drag_from >= 0:
		return
	var bay := bay_at(state, hover)
	if bay != 0:
		_outline(Parking.drawn_rect(state.builds[bay]), HOVER, 1.0)
	elif hover.y < 0.0 and hover.y > view.position.y:
		var x := column(hover.x)
		_outline(Rect2(x, NO_PARKING_FROM, 1.0, GRAVEL_TO - NO_PARKING_FROM), HOVER, 1.0)


func _outline(rect: Rect2, color: Color, width: float) -> void:
	var corner := to_window(rect.end).round()
	draw_rect(Rect2(corner, to_window(rect.position).round() - corner), color, false, width)
