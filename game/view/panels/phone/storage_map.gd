class_name StorageMap
extends MapView

# The land from above on the sideways phone, as the M map shows it with the roofs off, for picking storage. A click picks one, a
# box picks all in it, and Shift-click adds or takes one away. Each storage shows how full it is, a mark if it holds
# something it doesn't take, and everyone about is a dot. On the Zones tab a click picks a zone instead, and with a zone
# picked, a drag paints a rectangle into it and a right drag rubs one out. It sends nothing: the app does. FieldMap is this
# with the Farming app's fields in the zones' place.

signal picked(ids: Array)
signal zone_picked(id: int)
# The corners of a rectangle of tiles on the plot, to paint into the picked zone, or rub out of it.
signal painted(from: Vector2i, to: Vector2i, is_on: bool)

# What it's for, as the app's tabs.
const STORAGE := "storage"
const ZONES := "zones"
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
const WARN := Color("f2c14e")
# Zones' colours, none of them a build's or near the map's own marks. Its tiles are tinted with it, and its edge drawn in
# it. See zone_color. The pink's strong, so it still reads as pink over grass.
const ZONE_COLORS: Array[Color] = [Color("4ec9c0"), Color("ff00dd"), Color("e6e65c"), Color("9b7bff"), Color("86e06a"),
	Color("4fa3ff"), Color("d14d6f"), Color("c9b8ff")]
const TINT := 0.32
# Kept-out tiles, faintly, on the Zones tab.
const KEPT_OUT := Color(PlainLook.DUSK, 0.45)
# Over the stop's picture, so storage and zones are easy to pick out of it.
const DIMMED := Color(PlainLook.DUSK, 0.2)
# How big zones' names are.
const NAMES := Brush.WORDS - 1
# A piece of a zone this many tiles or more has its name, as does every zone's biggest piece. Its plate's edge, round a
# name too wide for its piece.
const NAMED_FROM := 12
const PLATE_PAD := 2.0
# Over back-store storage on the Zones tab.
const HATCH := Color(PlainLook.DUSK, 0.85)
# The tile beside each side of a tile, and that side's ends.
const SIDES := [[Vector2i.UP, Vector2(0, 0), Vector2(1, 0)], [Vector2i.DOWN, Vector2(0, 1), Vector2(1, 1)],
	[Vector2i.LEFT, Vector2(0, 0), Vector2(0, 1)], [Vector2i.RIGHT, Vector2(1, 0), Vector2(1, 1)]]

# STORAGE or ZONES, for the app's tab. Kept-out tiles show only on the Zones tab.
var mode := STORAGE:
	set(value):
		mode = value
		shows_kept_out = value == ZONES
		_box_from = Vector2.INF
		queue_redraw()
# The storage picked in the app, by id.
var picked_ids: Array = []
# The zone picked on the Zones tab, or 0.
var zone_id := 0
# Everyone here and every staff walker, on the ground. The app sets it each frame.
var spots: Array = []
# Whether WASD is mine: Main says, so it never pans while something else has the keys. A box being typed in has them too.
var has_keys := false
var _step := TILES.find(LEAST_TILE)
# Where the pointer is, in window pixels, or INF when it's off the map.
var _pointer := Vector2.INF
# Where a left click went down on the ground, until it's let go. On the Zones tab a right click too, rubbing out.
var _box_from := Vector2.INF
var _adds := false
var _rubs := false
var _is_fitted := false
# Whether the last drawing was on the stop's own picture, not the flat plan.
var _is_real := false
# What the last drawing showed: dots on the ground, and storage marked as holding what it doesn't take.
var _dots := []
var _marked := []
var _warned := []
# Kept-out tiles are shown only on the Zones tab.
var shows_kept_out := false
# What the last drawing showed of zones: {id: [{name, box, has_plate}]}, a name for each piece named, with the box the
# words or plate took up; how many of their tiles were tinted; how many kept-out tiles were shown; and the back-store
# storage hatched.
var _names := {}
var _tinted := 0
var _kept_drawn := 0
var _back_drawn := []
# The tiles a drag would paint and the colour they were drawn in, or nothing.
var _paint_drawn := []
# Each zone's tiles, edges and pieces, worked out again only when _lookup_in is.
var _zones_of: Variant = null
var _zone_shapes := {}


func _init() -> void:
	super()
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
	return whole_dots(maxf(TILES[step] * _scale, TILES[step]))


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
	if has_keys and not get_viewport().gui_get_focus_owner() is LineEdit:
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


# By its place among the zones there are, lowest id first, as ids are never used again: with 8 at most, no two share
# one. A zone that's gone has the first.
static func zone_color(state: Dictionary, id: int) -> Color:
	return _color_among(state.get("zones", {}), id)


static func _color_among(zones: Dictionary, id: int) -> Color:
	var ids := zones.keys()
	ids.sort()
	return ZONE_COLORS[maxi(ids.find(id), 0) % ZONE_COLORS.size()]


# The zones on the map, {id: {name, cells}}, and {cell: id}. FieldMap has fields here instead.
func zones_in(state: Dictionary) -> Dictionary:
	return state.get("zones", {})


func _lookup_in(state: Dictionary) -> Dictionary:
	return Zones.lookup(state)


func color_of(state: Dictionary, id: int) -> Color:
	return _color_among(zones_in(state), id)


# Where a zone's name is drawn on its biggest piece: the middle of the piece's tile nearest the middle of all its tiles,
# or INF for a zone that's gone or has none. Its tiles are as Zones.lookup has them, as they're drawn.
static func zone_spot(state: Dictionary, id: int) -> Vector2:
	var lookup := Zones.lookup(state)
	var pieces := _pieces_of(lookup, lookup.keys().filter(func(cell): return lookup[cell] == id))
	return Vector2.INF if pieces.is_empty() else _spot_of(pieces[0])


# A zone's tiles in pieces that touch along a side, biggest first, then the one with the top-left tile.
static func _pieces_of(lookup: Dictionary, cells: Array) -> Array:
	var out := []
	var seen := {}
	for first: Vector2i in cells:
		if seen.has(first):
			continue
		var id: int = lookup[first]
		var piece := [first]
		seen[first] = true
		var i := 0
		while i < piece.size():
			for side in SIDES:
				var next: Vector2i = piece[i] + side[0]
				if not seen.has(next) and lookup.get(next, 0) == id:
					seen[next] = true
					piece.append(next)
			i += 1
		out.append(piece)
	for piece: Array in out:
		piece.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or a.y == b.y and a.x < b.x)
	out.sort_custom(func(a: Array, b: Array) -> bool:
		return a.size() > b.size() if a.size() != b.size() else a[0].y < b[0].y or a[0].y == b[0].y and a[0].x < b[0].x)
	return out


# A tie goes to the top one, then the left.
static func _spot_of(cells: Array) -> Vector2:
	if cells.is_empty():
		return Vector2.INF
	var sum := Vector2.ZERO
	for cell: Vector2i in cells:
		sum += Vector2(cell)
	var middle := sum / cells.size()
	var best: Vector2i = cells[0]
	var least := INF
	for cell: Vector2i in cells:
		var far := Vector2(cell).distance_squared_to(middle)
		if far < least - 0.0001 or absf(far - least) <= 0.0001 and (cell.y < best.y or cell.y == best.y and cell.x < best.x):
			best = cell
			least = far
	return Vector2(best) + Vector2.ONE * 0.5


# Whether a left click that's down is far enough along to be a box.
func is_boxing() -> bool:
	return _box_from.is_finite() and _pointer.is_finite() and to_window(_box_from).distance_to(_pointer) >= BOX_FROM * _scale


# The tiles on the plot a drag on the Zones tab would paint or rub out if it were let go now: the box's, or the tile it
# went down on if it's only a click. Empty when there's nothing to paint.
func painting() -> Rect2i:
	if mode != ZONES or zone_id == 0 or not _box_from.is_finite():
		return Rect2i()
	var from := Vector2i(_box_from.floor())
	var to := Vector2i(to_ground(_pointer).floor()) if is_boxing() else from
	return Rect2i(from.min(to), (to - from).abs() + Vector2i.ONE).intersection(Rect2i(Vector2i.ZERO, Plot.SIZE))


func paint_drawn() -> Array:
	return _paint_drawn.duplicate()


func dots() -> Array:
	return _dots.duplicate()


func marked() -> Array:
	return _marked.duplicate()


# The storage marked as holding rot or food going off before tomorrow.
func warned() -> Array:
	return _warned.duplicate()


func names_drawn() -> Dictionary:
	return _names.duplicate(true)


func back_store_drawn() -> Array:
	return _back_drawn.duplicate()


func tinted() -> int:
	return _tinted


func kept_out_drawn() -> int:
	return _kept_drawn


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
		# The buttons that pick or paint: the left always, and the right on the Zones tab with a zone picked, to rub out.
		var picks: bool = event.button_index == MOUSE_BUTTON_LEFT or (event.button_index == MOUSE_BUTTON_RIGHT and mode == ZONES and zone_id != 0)
		# A left or right press while a name's being typed only stops the typing, so the keys are the map's again, and
		# nothing's picked or painted by a click meant to leave the box. The wheel and the middle button only look round,
		# and leave a name half typed.
		if event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT] and is_inside_tree() and get_viewport().gui_get_focus_owner() is LineEdit:
			get_viewport().gui_release_focus()
			accept_event()
			queue_redraw()
			return
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			zoom(1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1, _pointer)
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			_is_dragging = event.pressed
		elif picks and event.pressed:
			# One drag at a time: the other button's ignored until it's let go.
			if not _box_from.is_finite():
				_box_from = to_ground(_pointer)
				_adds = event.shift_pressed
				_rubs = event.button_index == MOUSE_BUTTON_RIGHT
		elif not event.pressed and _box_from.is_finite() and event.button_index == (MOUSE_BUTTON_RIGHT if _rubs else MOUSE_BUTTON_LEFT):
			_let_go()
			# Let go off the map, it isn't pointing at anything here any more.
			if not Rect2(Vector2.ZERO, size).has_point(event.position):
				_pointer = Vector2.INF
		accept_event()
		queue_redraw()


# A box picks what's in it, and with Shift adds it to what's picked. A click picks what's under it, or nothing, and with
# Shift adds or takes that one away. On the Zones tab, with no zone picked, a click picks the zone under it. With one
# picked, the box is painted, or rubbed out with the right button, once it's let go, and so is a click's tile, unless
# it's another zone's: a click there picks that zone instead, and a right click does nothing. Taking another zone's tiles
# takes a drag.
func _let_go() -> void:
	var was_box := is_boxing()
	var cells := painting()
	var from := _box_from
	_box_from = Vector2.INF
	var state := Session.state
	if mode == ZONES:
		var zone: int = _lookup_in(state).get(Vector2i(from.floor()), 0)
		if zone_id != 0 and not was_box and zone != 0 and zone != zone_id:
			if not _rubs:
				zone_picked.emit(zone)
		elif zone_id != 0:
			if cells.has_area():
				painted.emit(cells.position, cells.end - Vector2i.ONE, not _rubs)
		elif not was_box and not _rubs and zone != 0:
			zone_picked.emit(zone)
		return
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
	_is_real = _draw_picture()
	if _is_real:
		_draw_road_lines()
		_draw_no_parking(state.get("no_parking", {}))
		_fill(AREA, DIMMED)
		_draw_grid()
		_draw_zones(state, shown)
		_draw_storage(state)
	else:
		_draw_ground(state, shown)
		_draw_zones(state, shown)
		_draw_wild(state.wild, shown)
		_draw_road()
		_draw_strip_driveway(state)
		_draw_no_parking(state.get("no_parking", {}))
		for id in state.builds:
			_draw_build(state.builds[id])
		_draw_pieces(state.walls, state.floors)
	_draw_edge()
	_draw_back_store(state)
	_draw_fill(state)
	_draw_picked(state)
	_draw_marks(state)
	_draw_dots()
	# Over the builds, so they're always read.
	_draw_zone_names(state)
	_draw_box()
	_draw_paint(state)
	draw_set_transform(Vector2.ZERO)


# On the stop's picture, each storage as bright as it is there, framed in the colour the flat plan has it, but paler.
func _draw_storage(state: Dictionary) -> void:
	for build: Dictionary in state.builds.values():
		if not is_storage(build):
			continue
		if not build.has("at"):
			_draw_again(_around(build))
		var corners := _corners(build)
		var around := corners + PackedVector2Array([corners[0]])
		draw_polyline(around, INK, 4.0)
		draw_polyline(around, KINDS.get(Things.BUILDS[build.what].get("tab", ""), KINDS[""]).lightened(0.2), 2.0)


# Each zone's tiles, the ends of the sides along its edge, where its name goes, and how many tiles wide its name can be,
# from _lookup_in, so no zone's tiles are gone through on every drawing. Worked out again when the zones change.
func _shapes(state: Dictionary) -> Dictionary:
	var lookup := _lookup_in(state)
	if is_same(lookup, _zones_of):
		return _zone_shapes
	_zones_of = lookup
	var cells_of := {}
	for cell: Vector2i in lookup:
		cells_of.get_or_add(lookup[cell], []).append(cell)
	_zone_shapes = {}
	for id: int in cells_of:
		var cells: Array = cells_of[id]
		var edges := PackedVector2Array()
		for cell: Vector2i in cells:
			for side in SIDES:
				if lookup.get(cell + side[0], 0) != id:
					edges.append(Vector2(cell) + side[1])
					edges.append(Vector2(cell) + side[2])
		var pieces := []
		for piece: Array in _pieces_of(lookup, cells):
			if pieces.is_empty() or piece.size() >= NAMED_FROM:
				var spot := _spot_of(piece)
				pieces.append({"spot": spot, "across": _across(lookup, id, Vector2i(spot.floor()))})
		_zone_shapes[id] = {"cells": cells, "edges": edges, "pieces": pieces}
	return _zone_shapes


# How wide a name centred on this tile can be, in tiles, without leaving the zone's own tiles along its row.
static func _across(lookup: Dictionary, id: int, at: Vector2i) -> int:
	var left := at.x
	while lookup.get(Vector2i(left - 1, at.y), 0) == id:
		left -= 1
	var right := at.x
	while lookup.get(Vector2i(right + 1, at.y), 0) == id:
		right += 1
	return mini(at.x - left, right - at.x) * 2 + 1


# Zones tinted under the storage, each edged in its colour. The back store isn't. On the Zones tab, tiles kept out are
# shown faintly.
func _draw_zones(state: Dictionary, shown: Rect2i) -> void:
	_tinted = 0
	var shapes := _shapes(state)
	var line := maxf(floorf(tile / 12.0), 1.0)
	for id: int in shapes:
		var color := color_of(state, id)
		var tint := Color(color, TINT)
		for cell: Vector2i in shapes[id].cells:
			if shown.has_point(cell):
				_fill(Rect2(Vector2(cell), Vector2.ONE), tint)
				_tinted += 1
		_draw_edge_of(state, shapes[id], id, line)
	# The zone picked on the Zones tab is edged twice as thick, last, so no zone beside it covers its edge.
	if mode == ZONES and shapes.has(zone_id):
		_draw_edge_of(state, shapes[zone_id], zone_id, line * 2.0)
	_kept_drawn = 0
	if not shows_kept_out:
		return
	for cell: Vector2i in state.get("kept_out", {}):
		if shown.has_point(cell):
			_fill(Rect2(Vector2(cell), Vector2.ONE), KEPT_OUT)
			_kept_drawn += 1


func _draw_edge_of(state: Dictionary, shape: Dictionary, id: int, width: float) -> void:
	var points := PackedVector2Array()
	for end: Vector2 in shape.edges:
		points.append(to_window(end).round())
	if not points.is_empty():
		draw_multiline(points, color_of(state, id), width)


# Each zone's name on each piece of it that's named, on the piece's tile nearest its middle, in pixel letters, whole. A
# name wider than the piece's own tiles along that row is on a plate. Kept wholly on the map, and only for a piece whose
# spot is on it.
func _draw_zone_names(state: Dictionary) -> void:
	_names = {}
	var zones := zones_in(state)
	var shapes := _shapes(state)
	draw_set_transform(Vector2.ZERO)
	var brush := Brush.new(self)
	var room := Rect2(Vector2.ZERO, Vector2(window) / _scale)
	for id: int in shapes:
		if not zones.has(id):
			continue
		var name: String = zones[id].name
		var wide := Brush.words_size(name, -1.0, NAMES)
		var color := color_of(state, id)
		for piece: Dictionary in shapes[id].pieces:
			var at := to_window(piece.spot) / _scale
			if not room.has_point(at):
				continue
			var has_plate: bool = wide.x > piece.across * tile / _scale
			var pad := PLATE_PAD if has_plate else 0.0
			var box := Rect2((at - wide / 2.0 - Vector2.ONE * pad).round(), (wide + Vector2.ONE * pad * 2.0).ceil())
			box.position = box.position.clamp(room.position, (room.end - box.size).max(room.position))
			if has_plate:
				brush.box(box, Brush.DARK, color)
			brush.words(name, box.get_center(), NAMES, color.lightened(0.4))
			_names.get_or_add(id, []).append({"name": name, "box": box, "has_plate": has_plate})
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE / _scale)


# On the Zones tab, storage in no zone, the back store, has a dark hatch over it, so storage that isn't selling never
# looks like storage that is.
func _draw_back_store(state: Dictionary) -> void:
	_back_drawn = []
	if mode != ZONES:
		return
	var step := maxf(roundf(tile * 0.3), 3.0)
	var width := maxf(floorf(tile / 12.0), 1.0)
	_back_drawn = Zones.storage_in(state, 0)
	for id: int in _back_drawn:
		var box := _around(state.builds[id])
		var points := PackedVector2Array()
		var d := step
		while d < box.size.x + box.size.y:
			# Each line from the top or right side down to the left or bottom one.
			points.append(box.position + (Vector2(d, 0.0) if d <= box.size.x else Vector2(box.size.x, d - box.size.x)))
			points.append(box.position + (Vector2(0.0, d) if d <= box.size.y else Vector2(d - box.size.y, box.size.y)))
			d += step
		draw_multiline(points, HATCH, width)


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


# What's picked, and the storage under the pointer. Not on the Zones tab.
func _draw_picked(state: Dictionary) -> void:
	if mode != STORAGE:
		return
	for id in picked_ids:
		if state.builds.has(id):
			# Thicker over the frames storage has on the stop's picture.
			if _is_real:
				_outline(state.builds[id], INK, 8.0)
			_outline(state.builds[id], GHOST, 5.0 if _is_real else 2.0)
	if _pointer.is_finite() and not is_boxing():
		var under := storage_at(state, to_ground(_pointer))
		if under != 0 and not under in picked_ids:
			_outline(state.builds[under], Color(HOVER, 0.5), 3.0 if _is_real else 1.0)


# A mark over the corner of any storage holding what it doesn't take, on top of its outline so it's never hidden.
func _draw_marks(state: Dictionary) -> void:
	_marked = []
	_warned = []
	var mark := maxf(roundf(tile * 0.45), 5.0)
	for id: int in state.builds:
		var build: Dictionary = state.builds[id]
		if not is_storage(build):
			continue
		if _is_warned(build):
			_warned.append(id)
			var top_left := _around(build).position
			var spot := Rect2((top_left - Vector2(mark * 0.4, mark * 0.4)).round(), Vector2.ONE * mark)
			draw_rect(spot, WARN)
			draw_rect(spot, INK, false, 1.0)
		if Storing.strays(build).is_empty():
			continue
		_marked.append(id)
		var around := _around(build)
		var corner := Rect2((Vector2(around.end.x, around.position.y) - Vector2(mark * 0.6, mark * 0.4)).round(), Vector2.ONE * mark)
		draw_rect(corner, STRAY)
		draw_rect(corner, INK, false, 1.0)


# Whether it holds rot, or produce going off before tomorrow. Yesterday's dishes don't count, or it would be on every morning.
static func _is_warned(build: Dictionary) -> bool:
	var slots: Array = build.get("slots", []).filter(func(slot): return slot != null and not Ages.by_nights(slot.item))
	return Ages.goes_off_soon(slots, Ages.place_of(build.what)) + Ages.rotten_in(slots) > 0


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
	if mode != STORAGE or not is_boxing():
		return
	var box := Rect2(to_window(_box_from).round(), Vector2.ZERO).expand(_pointer.round())
	draw_rect(box, Color(GHOST, 0.15))
	draw_rect(box, GHOST, false, 1.0)


# The tiles a drag on the Zones tab would paint, in the zone's colour, or rub out, in STRAY.
func _draw_paint(state: Dictionary) -> void:
	_paint_drawn = []
	var cells := painting()
	if not cells.has_area():
		return
	var color := STRAY if _rubs else color_of(state, zone_id)
	var box := Rect2(to_window(Vector2(cells.position)).round(), Vector2.ZERO).expand(to_window(Vector2(cells.end)).round())
	draw_rect(box, Color(color, 0.2))
	draw_rect(box, color, false, maxf(floorf(tile / 12.0), 1.0) * 2.0)
	_paint_drawn = [cells, color]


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
