class_name Drafting
extends Node3D

# Drawing buildings with the mouse, and clearing plans. A drag paints one place after another, or lays a straight line or
# an area when it's let go. Hands tells it where the pointer is.

const PAINT := ""
const LINE := "line"
const AREA := "area"
# Near a corner a pointer is close to walls both ways. Painting skips those until it's clearly on one.
const ON_A_WALL := 0.36
const PAINT_STEP := 0.2
# What's painted goes to the host this often, all together. One message each would be more than it listens to.
const SENDS_EVERY := 100
const LIFTED := Vector3(0.0, 0.04, 0.0)

# From the buttons above the hotbar. Shift, or Ctrl and Shift, wins over it.
var shape := PAINT
# What it'd take, for beside the pointer.
var note := ""
# The tiles being cleared, for Hands to mark, or an empty one.
var clears := Rect2i()

# The piece, or "" for clearing plans.
var _what := ""
var _from: Variant = null
var _drag := PAINT
var _last_spot := Vector2.ZERO
var _painted := {}
# Painted, but not sent yet, and when the last lot was.
var _waiting := []
var _sent_at := 0
var _shown := []
var _preview := MultiMeshInstance3D.new()


func _init(paint: Material) -> void:
	_preview.multimesh = MultiMesh.new()
	_preview.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_preview.material_override = paint
	_preview.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_preview)


func stop() -> void:
	_send()
	_from = null
	_painted = {}
	note = ""
	clears = Rect2i()
	_show([])


# What's asked for by what's held down, or else by the buttons.
func wants() -> String:
	if Input.is_key_pressed(KEY_SHIFT):
		return AREA if Input.is_key_pressed(KEY_CTRL) else LINE
	return shape


# Once a frame while drawing. on is the wall under the pointer, if there is one, for putting a door in.
func draw(what: String, spot: Vector2, on: Variant, was_pressed: bool, is_pressed: bool) -> void:
	if what != _what:
		stop()
		_what = what
	var asked := wants() if what != "door" else PAINT
	if was_pressed and _from == null:
		_drag = asked
		_from = _place(spot, on, _drag)
		_last_spot = spot
		_painted = {}
	var drag := _drag if _from != null else asked
	var place := _place(spot, on, drag)
	if drag == PAINT:
		_tell([place] if Pieces.goes_at(what, place) else [])
		if _from != null:
			_paint(spot, on, was_pressed)
			if not is_pressed or Time.get_ticks_msec() - _sent_at >= SENDS_EVERY or _waiting.size() >= Carpentry.MOST_AT_ONCE:
				_send()
	else:
		_tell(Pieces.laid(what, place if _from == null else _from, place, drag == AREA))
		if _from != null and not is_pressed:
			if not _new_ones(_shown).is_empty():
				Session.ask("plan", {"what": what, "from": _from, "to": place, "is_area": drag == AREA})
	if not is_pressed:
		_from = null


# Once a frame while taking things down with Shift held, or the buttons on.
func clear(spot: Vector2, was_pressed: bool, is_pressed: bool) -> void:
	_what = ""
	_show([])
	var cell := Vector2i(spot.floor()).clamp(Vector2i.ZERO, Plot.SIZE - Vector2i.ONE)
	if was_pressed and _from == null:
		_from = cell
	var start: Vector2i = cell if _from == null else _from
	clears = Rect2i(start.min(cell), (start - cell).abs() + Vector2i.ONE)
	var low := clears.position * 2
	var high := clears.end * 2
	var many: int = Session.state.plans.keys().filter(func(at): return at == at.clamp(low, high)).size() + Carpentry.wanted_in(Session.state, low, high).size()
	note = "Clear %d %s" % [many, "plan" if many == 1 else "plans"]
	if _from != null and not is_pressed:
		if many > 0:
			Session.ask("unplan", {"from": low, "to": high})
		_from = null


func is_dragging() -> bool:
	return _from != null


func _place(spot: Vector2, on: Variant, drag: String) -> Vector2i:
	if Things.PIECES[_what].is_floor or drag == AREA:
		return Edges.of_cell(Vector2i(spot.floor()))
	return on if _what == "door" and on != null else Edges.nearest(spot)


# Everywhere the pointer has gone since last time, however fast it went.
func _paint(spot: Vector2, on: Variant, is_first: bool) -> void:
	var steps := maxi(ceili(_last_spot.distance_to(spot) / PAINT_STEP), 1)
	for i in range(1, steps + 1):
		var here := _last_spot.lerp(spot, float(i) / steps)
		var at := _place(here, on, PAINT)
		if _painted.has(at) or not Pieces.goes_at(_what, at) or not is_first and Edges.is_edge(at) and here.distance_to(Edges.middle(at)) > ON_A_WALL:
			continue
		_painted[at] = true
		if not _new_ones([at]).is_empty():
			_waiting.append(at)
		if _what == "door":
			break
	_last_spot = spot


func _send() -> void:
	while not _waiting.is_empty():
		Session.ask("plan_these", {"what": _what, "places": _waiting.slice(0, Carpentry.MOST_AT_ONCE)})
		_waiting = _waiting.slice(Carpentry.MOST_AT_ONCE)
		_sent_at = Time.get_ticks_msec()


# The ones that aren't there or planned already.
func _new_ones(places: Array) -> Array:
	return places.filter(func(at): return Carpentry.piece_at(Session.state, at).get("what", "") != _what and Session.state.plans.get(at, {}).get("what", "") != _what)


func _tell(places: Array) -> void:
	_show(places)
	var many := _new_ones(places).size()
	var kind: Dictionary = Things.PIECES[_what]
	var word: String = kind.name.get_slice(" ", kind.name.get_slice_count(" ") - 1).to_lower()
	var goods: Array = kind.cost.keys().map(func(item): return Things.some(item, kind.cost[item] * many))
	note = "" if places.is_empty() else "Already there" if many == 0 else "%d %s, %s" % [many, word if many == 1 else word + "s", ", ".join(goods)]


func _show(places: Array) -> void:
	if places == _shown and not places.is_empty():
		return
	_shown = places
	_preview.visible = not places.is_empty()
	if places.is_empty():
		return
	_preview.multimesh.mesh = PieceLook.mesh(_what)
	_preview.multimesh.instance_count = places.size()
	for i in places.size():
		_preview.multimesh.set_instance_transform(i, PieceLook.standing(places[i]).translated(LIFTED))
