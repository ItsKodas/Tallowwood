class_name StorageMap
extends MapView

# The land from above on the sideways phone, drawn the way the M map draws it, for picking storage. A click picks one, a
# box picks all in it, and Shift-click adds or takes one away. Each storage shows how full it is, a mark if it holds
# something it doesn't take, and everyone about is a dot. It sends nothing: the app does.

signal picked(ids: Array)

# Window pixels a tile at each step of the wheel, in units. It starts where a crate is easy to click, and goes out far
# enough to see most of the land.
const TILES := [6, 9, 12, 18, 24, 36]
const LEAST_TILE := 12
# How far the pointer goes, in units, before a click is a box.
const BOX_FROM := 4.0
const HOVER := Color("fff3c4")
const FILLED := PlainLook.CREAM
const FULL := Color("fbb54a")
const STRAY := Color("ff8a75")

# The storage picked in the app, by id.
var picked_ids: Array = []
# Everyone here and every staff walker, on the ground. The app sets it each frame.
var spots: Array = []
# Whether WASD is mine: Main says, so it never pans while something else has the keys.
var has_keys := false
var _step := TILES.find(LEAST_TILE)
# Where the pointer is, in window pixels, or INF when it's off the map.
var _pointer := Vector2.INF
# Where a left click went down on the ground, until it's let go.
var _box_from := Vector2.INF
var _adds := false
var _is_fitted := false
# What the last drawing showed: dots on the ground, and storage marked as holding what it doesn't take.
var _dots := []
var _marked := []


func _init() -> void:
	super()
	# It's small, and it only draws what's shown.
	draws_under = false
	visible = true
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	clip_contents = true
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _ready() -> void:
	super()
	_fit_phone()


# As big as the room it's given, at the same zoom and looking at the same place. The first time, it's on me.
func _fit_phone() -> void:
	var scale := Brush.screen_scale()
	fit_to(Vector2i((size * scale).round()), middle() if _is_fitted else my_spot(), scale)


# Laid out for this many window pixels, all of it map, at the zoom it's at, with me in the middle as near as it can.
func fit_to(window_size: Vector2i, me: Vector2, scale := -1.0) -> void:
	_scale = scale if scale > 0.0 else Brush.screen_scale()
	window = window_size
	_room = Rect2(Vector2.ZERO, Vector2(window))
	tile = _tile_at(_step)
	_is_fitted = window.x > 0 and window.y > 0
	look_at(me)


func _tile_at(step: int) -> int:
	return maxi(roundi(TILES[step] * _scale), TILES[step])


# Where I am, or where everyone starts.
func my_spot() -> Vector2:
	var mine: Variant = Session._places.get(Session.me, {}).get("position") if Session.is_in() else null
	return mine if mine is Vector2 else Plot.START


# The ground in the middle of the map.
func middle() -> Vector2:
	return to_ground(_room.get_center())


func look_at(spot: Vector2) -> void:
	_look_at(spot)
	queue_redraw()


# Closer in or further out a step, keeping what's under the pointer where it is.
func zoom(by: int, around: Variant = null) -> void:
	var middle_at: Vector2 = _room.get_center() if around == null else around
	var spot := to_ground(middle_at)
	_step = clampi(_step + by, 0, TILES.size() - 1)
	tile = _tile_at(_step)
	_origin = (middle_at + spot * tile).round()
	_keep_in()
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if not is_equal_approx(Brush.screen_scale(), _scale):
		_fit_phone()
	if has_keys:
		var keys := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if keys != Vector2.ZERO:
			pan(-keys * PAN_TILES * tile * delta)
	_until_redraw -= delta
	if _until_redraw <= 0.0:
		_until_redraw = REDRAW_SECONDS
		queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_fit_phone()
	elif what == NOTIFICATION_MOUSE_EXIT and not _box_from.is_finite():
		_pointer = Vector2.INF
		queue_redraw()


# Storage built for keeping things in, finished. Goods on the ground aren't.
static func is_storage(build: Dictionary) -> bool:
	return build.get("left", 0) == 0 and (Storing.can_set(build.what) or Things.is_stockpile(build.what))


# The storage at this spot on the ground, or 0.
static func storage_at(state: Dictionary, ground: Vector2) -> int:
	for id: int in state.builds:
		var build: Dictionary = state.builds[id]
		if is_storage(build) and _is_on(build, ground):
			return id
	return 0


# The storage whose middle is in a box on the ground, in id order.
static func storage_in(state: Dictionary, box: Rect2) -> Array:
	var out := []
	for id: int in state.builds:
		var build: Dictionary = state.builds[id]
		if is_storage(build) and box.has_point(Plot.middle_of(build)):
			out.append(id)
	out.sort()
	return out


# How many of its slots have something in, from 0 to 1.
static func fullness(build: Dictionary) -> float:
	var slots: Array = build.get("slots", [])
	if slots.is_empty():
		return 0.0
	return float(slots.filter(func(slot): return slot != null).size()) / slots.size()


# Whether a left click that's down is far enough along to be a box.
func is_boxing() -> bool:
	return _box_from.is_finite() and _pointer.is_finite() and to_window(_box_from).distance_to(_pointer) >= BOX_FROM * _scale


func dots() -> Array:
	return _dots.duplicate()


func marked() -> Array:
	return _marked.duplicate()


func _gui_input(event: InputEvent) -> void:
	if not Session.is_in():
		return
	if event is InputEventMouseMotion:
		_pointer = event.position * _scale
		if _is_dragging:
			pan(event.relative * _scale)
		queue_redraw()
	elif event is InputEventMouseButton:
		_pointer = event.position * _scale
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			zoom(1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1, _pointer)
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			_is_dragging = event.pressed
		elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_box_from = to_ground(_pointer)
			_adds = event.shift_pressed
		elif event.button_index == MOUSE_BUTTON_LEFT and _box_from.is_finite():
			_let_go()
			# Let go off the map, it isn't pointing at anything here any more.
			if not Rect2(Vector2.ZERO, size).has_point(event.position):
				_pointer = Vector2.INF
		accept_event()
		queue_redraw()


# A box picks what's in it, and with Shift adds it to what's picked. A click picks what's under it, or nothing, and with
# Shift adds or takes that one away.
func _let_go() -> void:
	var was_box := is_boxing()
	var from := _box_from
	_box_from = Vector2.INF
	var state := Session.state
	if was_box:
		var inside := storage_in(state, Rect2(from, Vector2.ZERO).expand(to_ground(_pointer)))
		if _adds:
			inside = picked_ids + inside.filter(func(id): return not id in picked_ids)
		picked.emit(inside)
		return
	var id := storage_at(state, from)
	if not _adds:
		picked.emit([id] if id != 0 else [])
	elif id != 0:
		var ids := picked_ids.duplicate()
		if id in ids:
			ids.erase(id)
		else:
			ids.append(id)
		picked.emit(ids)


func _draw() -> void:
	if not Session.is_in():
		return
	var state := Session.state
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE / _scale)
	draw_rect(Rect2(Vector2.ZERO, Vector2(window)), BACK)
	var one := to_ground(Vector2.ZERO)
	var other := to_ground(Vector2(window))
	var low := one.min(other).floor()
	var shown := Rect2i(Vector2i(low), Vector2i(one.max(other).ceil() - low)).grow(1)
	_draw_ground(state, shown)
	_draw_wild(state.wild, shown)
	_draw_road()
	_draw_strip_driveway(state)
	_draw_no_parking(state.get("no_parking", {}))
	for id in state.builds:
		_draw_build(state.builds[id], false)
	_draw_pieces(state.walls, state.floors, false)
	_draw_edge()
	_draw_fill(state)
	_draw_picked(state)
	_draw_marks(state)
	_draw_dots()
	_draw_box()
	draw_set_transform(Vector2.ZERO)


# How full each storage is, as a bar along its foot.
func _draw_fill(state: Dictionary) -> void:
	var inset := maxf(roundf(tile * 0.12), 1.0)
	var tall := maxf(roundf(tile * 0.2), 2.0)
	for build: Dictionary in state.builds.values():
		if not is_storage(build):
			continue
		var around := _around(build)
		var bar := Rect2(around.position.x + inset, around.end.y - inset - tall, around.size.x - inset * 2.0, tall)
		var full := fullness(build)
		draw_rect(bar, INK)
		if full > 0.0:
			draw_rect(Rect2(bar.position, Vector2(maxf(roundf(bar.size.x * full), 1.0), bar.size.y)), FULL if full >= 1.0 else FILLED)


# What's picked, and the storage under the pointer.
func _draw_picked(state: Dictionary) -> void:
	for id in picked_ids:
		if state.builds.has(id):
			_outline(state.builds[id], GHOST, 2.0)
	if _pointer.is_finite() and not is_boxing():
		var under := storage_at(state, to_ground(_pointer))
		if under != 0 and not under in picked_ids:
			_outline(state.builds[under], Color(HOVER, 0.5), 1.0)


# A mark over the corner of any storage holding what it doesn't take, on top of its outline so it's never hidden.
func _draw_marks(state: Dictionary) -> void:
	_marked = []
	var mark := maxf(roundf(tile * 0.45), 5.0)
	for id: int in state.builds:
		var build: Dictionary = state.builds[id]
		if not is_storage(build) or Storing.strays(build).is_empty():
			continue
		_marked.append(id)
		var around := _around(build)
		var corner := Rect2((Vector2(around.end.x, around.position.y) - Vector2(mark * 0.6, mark * 0.4)).round(), Vector2.ONE * mark)
		draw_rect(corner, STRAY)
		draw_rect(corner, INK, false, 1.0)


# Everyone about, as a dot each.
func _draw_dots() -> void:
	_dots = spots.duplicate()
	var radius := maxf(roundf(tile * 0.25), 2.0)
	for spot: Vector2 in _dots:
		var at := to_window(spot).round()
		draw_circle(at, radius + 1.0, INK, true, -1.0, false)
		draw_circle(at, radius, PlainLook.CREAM, true, -1.0, false)


# A box being dragged.
func _draw_box() -> void:
	if not is_boxing():
		return
	var box := Rect2(to_window(_box_from).round(), Vector2.ZERO).expand(_pointer.round())
	draw_rect(box, Color(GHOST, 0.15))
	draw_rect(box, GHOST, false, 1.0)


func _outline(build: Dictionary, color: Color, width: float) -> void:
	var corners := _corners(build)
	draw_polyline(corners + PackedVector2Array([corners[0]]), color, width)


# The rectangle round it on the map, in window pixels.
func _around(build: Dictionary) -> Rect2:
	var corners := _corners(build)
	var out := Rect2(corners[0], Vector2.ZERO)
	for corner in corners:
		out = out.expand(corner)
	return out
