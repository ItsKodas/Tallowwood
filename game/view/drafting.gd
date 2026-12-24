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
# Just over a floor.
const FAN_OVER := Vector3(0.0, 0.09, 0.0)
const FAN_PARTS := 10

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
# One MultiMeshInstance3D for each shape in what I'm drawing, by its mesh.
var _preview := {}
var _preview_paint: Material
# Which way a door opens, from 0 to 3, with how it'd look open and the ground it swings over.
var way := 0
# In Build, what I draw goes on my character's jobs: called with the places about to be planned and the jobs for plans
# already there, before anything's asked. Unset, nothing's added.
var adds_jobs := Callable()
# In Build, a take-down drag's let go: called with the tiles it covered, in place of clearing my own plans.
var takes_down := Callable()
# Plans already there that a paint drag has gone over, as jobs, waiting to be added with the next places sent.
var _held: Array = []
var _leaf := MeshInstance3D.new()
var _swing := MeshInstance3D.new()
var _shown_way := 0


func _init(paint: Material) -> void:
	_preview_paint = paint
	_leaf.material_override = paint
	_swing.material_override = SideMarks.make_paint(false)
	for part in [_leaf, _swing]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.visible = false
		add_child(part)


func stop() -> void:
	_send()
	_held = []
	_from = null
	_painted = {}
	note = ""
	clears = Rect2i()
	_show([])


# Draw another kind of the same shape from here on, keeping the drag I'm part-way through. What's waiting to be sent goes as
# the old kind, and the preview is built again for the new one.
func swap(kind: String) -> void:
	if kind == _what:
		return
	_send()
	_what = kind
	_shown = []


# What's asked for by what's held down, or else by the buttons.
func wants() -> String:
	var held := held_shape()
	return held if held != PAINT else shape


# What the keys held down ask for: Shift a line, Ctrl+Shift a rectangle.
static func held_shape() -> String:
	if Input.is_key_pressed(KEY_SHIFT):
		return AREA if Input.is_key_pressed(KEY_CTRL) else LINE
	return PAINT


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
			var new := _new_ones(_shown)
			if adds_jobs.is_valid():
				adds_jobs.call(new, _plans_in(_from, place, drag == AREA))
			if not new.is_empty():
				Session.ask("plan", {"what": what, "from": _from, "to": place, "is_area": drag == AREA})
	if not is_pressed:
		_from = null


# The plans already in a line or an area, whoever drew them, as jobs: a line's own places, or everything inside an area,
# with any planned build inside it too.
func _plans_in(from: Vector2i, to: Vector2i, is_area: bool) -> Array:
	var state := Session.state
	var out := []
	if not is_area:
		for at in Pieces.laid(_what, from, to, false):
			if state.plans.has(at):
				out.append({"kind": Jobs.PIECE, "place": {"at": at}})
		return out
	var low := Edges.cell_of(from.min(to)) * 2
	var high := (Edges.cell_of(from.max(to)) + Vector2i.ONE) * 2
	for at in state.plans:
		if at == at.clamp(low, high):
			out.append({"kind": Jobs.PIECE, "place": {"at": at}})
	for id in Carpentry.wanted_in(state, low, high):
		out.append({"kind": Jobs.WANT, "place": Jobs.place_of(state.wanted[id])})
	return out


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
	# Only my own: other people's plans are theirs to clear.
	var mine := func(one: Dictionary) -> bool: return one.by == Session.me
	var many: int = Session.state.plans.keys().filter(func(at): return at == at.clamp(low, high) and mine.call(Session.state.plans[at])).size() \
		+ Carpentry.wanted_in(Session.state, low, high).filter(func(id): return mine.call(Session.state.wanted[id])).size()
	note = "Clear %d %s" % [many, "plan" if many == 1 else "plans"]
	if _from != null and not is_pressed:
		if takes_down.is_valid():
			takes_down.call(clears)
		elif many > 0:
			Session.ask("unplan", {"from": low, "to": high, "mine_only": true, "wants": true})
		_from = null


func is_dragging() -> bool:
	return _from != null


# Where the pieces I'm drawing would go now, for the map to draw them too.
func shown() -> Array:
	return _shown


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
		elif adds_jobs.is_valid() and Session.state.plans.has(at):
			_held.append({"kind": Jobs.PIECE, "place": {"at": at}})
		if _what == "door":
			break
	_last_spot = spot


func _send() -> void:
	if adds_jobs.is_valid() and not (_waiting.is_empty() and _held.is_empty()):
		adds_jobs.call(_waiting.duplicate(), _held)
	_held = []
	while not _waiting.is_empty():
		Session.ask("plan_these", {"what": _what, "places": _waiting.slice(0, Carpentry.MOST_AT_ONCE), "way": way if _what == "door" else 0})
		_waiting = _waiting.slice(Carpentry.MOST_AT_ONCE)
		_sent_at = Time.get_ticks_msec()


# The ones that aren't there or planned already.
func _new_ones(places: Array) -> Array:
	return places.filter(func(at): return Carpentry.is_new(Session.state, _what, at, way))


func _tell(places: Array) -> void:
	_show(places)
	var many := _new_ones(places).size()
	var kind: Dictionary = Things.PIECES[_what]
	var word: String = kind.name.get_slice(" ", kind.name.get_slice_count(" ") - 1).to_lower()
	var goods: Array = kind.cost.keys().map(func(item): return Things.some(item, kind.cost[item] * many))
	note = "" if places.is_empty() else "Already there" if many == 0 else "%d %s, %s" % [many, word if many == 1 else word + "s", ", ".join(goods)]


func _show(places: Array) -> void:
	if places == _shown and way == _shown_way and not places.is_empty():
		return
	_shown = places
	_shown_way = way
	_show_swing()
	var stands := {}
	if not places.is_empty():
		var is_shown := {}
		for at in places:
			is_shown[at] = true
		var state := Session.state
		var piece_at := func(at: Vector2i) -> Dictionary:
			return {"what": _what} if is_shown.has(at) else state.plans.get(at, state.floors.get(Edges.cell_of(at), {}) if Edges.is_cell(at) else state.walls.get(at, {}))
		var closed := Roofs.closed(state)
		var shape := func(at: Vector2i) -> int: return PieceLook.shape_of(at, func(other): return piece_at.call(other).get("what", ""), closed)
		for at in places:
			stands.get_or_add(PieceLook.mesh(_what, shape.call(at)), []).append(PieceLook.standing(at).translated(LIFTED))
		if Edges.is_edge(places[0]):
			var ends := {}
			for edge in places:
				for end in PieceLook.ends_of(edge):
					ends[end] = true
			for post in PieceLook.posts(PieceLook.with_neighbours(places, piece_at), shape, ends):
				stands.get_or_add(PieceLook.mesh(post.what, post.shape), []).append(PieceLook.post_standing(post).translated(LIFTED))
	for mesh in _preview.keys() + stands.keys():
		if not _preview.has(mesh):
			_preview[mesh] = Houses.many(mesh, self)
			_preview[mesh].material_override = _preview_paint
			_preview[mesh].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Houses.stand(_preview[mesh], stands.get(mesh, []))


# Whether the door I'm placing would be half of a double one. See PieceLook.door_joins().
func _door_joins() -> int:
	if _shown.is_empty():
		return 0
	var state := Session.state
	return PieceLook.door_joins(_shown[0], func(edge): return "door" if edge == _shown[0] else state.plans.get(edge, state.walls.get(edge, {})).get("what", ""))


# Half of a double door can only open one way or the other.
func turn_door() -> void:
	way = (way + 1) % Carpentry.WAYS if _door_joins() == 0 else way ^ 1


func _show_swing() -> void:
	var is_door := _what == "door" and not _shown.is_empty()
	_leaf.visible = is_door
	_swing.visible = is_door
	if not is_door:
		return
	var joins := _door_joins()
	var hang := PieceLook.hang(_shown[0], way, joins)
	var beside := PieceLook.beside_hinge(hang)
	hang.opens = PieceLook.opens_beside(hang, Session.state.plans.get(beside, Session.state.walls.get(beside, {})).get("what", ""))
	_leaf.mesh = PieceLook.leaf(joins != 0)
	_leaf.transform = Transform3D(Basis(Vector3.UP, hang.turn + hang.opens), hang.at + LIFTED)
	_swing.mesh = _fan(hang.opens)
	_swing.transform = Transform3D(Basis(Vector3.UP, hang.turn), hang.at + FAN_OVER)


# The part of a circle the end of the door goes round, with a line along the edge of it.
static func _fan(opens: float) -> Mesh:
	return Blocks.keep("door fan %s" % opens, func():
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in FAN_PARTS:
			var ends := [i, i + 1].map(func(part): return Vector3.RIGHT.rotated(Vector3.UP, opens * part / FAN_PARTS) * PieceLook.DOOR_WIDE)
			for spot in [Vector3.ZERO, ends[0], ends[1]]:
				tool.set_color(Color(SideMarks.EDGE, 0.45))
				tool.add_vertex(spot)
			for spot in [ends[0] * 0.92, ends[0], ends[1], ends[0] * 0.92, ends[1], ends[1] * 0.92]:
				tool.set_color(SideMarks.EDGE)
				tool.add_vertex(spot + Vector3.UP * 0.005)
		return tool.commit())
