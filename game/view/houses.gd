class_name Houses
extends Node3D

# Draws floors, walls and doors, and the plans for them. There can be thousands, so each look is drawn all in one go, and
# only doors are separate. Walls between me and the room I'm in come down to my knees.

signal door_moved(at: Vector2, is_opening: bool)

const OPENS_WITHIN := 0.95
const SWING_SPEED := 9.0
# Closed by hand, a door stays shut until everyone's moved off, or someone's this close to the middle of it.
const GOES_THROUGH := 0.5
const SHUT_AT := 0.06

var _state := {}
# {what: MultiMeshInstance3D}, where a look is a piece, low or tall, planned or not.
var _drawn := {}
# {edge: {hinge, at, turn, opens, open, way, is_held, stays_shut}}
var _doors := {}
var _is_old := false
# The floor I'm standing on, and the building it's part of.
var _my_cell := Vector2i(-99, -99)
var _my_building := {}
var _has_new_walls := false
# Where plants aren't drawn.
var _indoors := Image.create_empty(Plot.SIZE.x, Plot.SIZE.y, false, Image.FORMAT_R8)
var _indoors_picture := ImageTexture.create_from_image(_indoors)


func show_all(state: Dictionary) -> void:
	_state = state
	_my_cell = Vector2i(-99, -99)
	_my_building = {}
	change()


func change() -> void:
	_is_old = true
	_has_new_walls = true


# Once a frame. people is where everyone is who could open a door.
func step(seconds: float, me: Vector2, people: Array) -> void:
	if _has_new_walls:
		_has_new_walls = false
		_show_indoors()
	var cell := Vector2i(me.floor())
	if _is_old or cell != _my_cell:
		_my_cell = cell
		if _is_old or not _my_building.has(cell):
			var was := _my_building
			_my_building = building_of(_state, cell)
			_is_old = _is_old or was != _my_building
	if _is_old:
		_is_old = false
		_fill()
	for edge in _doors:
		var door: Dictionary = _doors[edge]
		var middle := Edges.middle(edge)
		var near: float = people.reduce(func(least, spot): return minf(least, spot.distance_to(middle)), INF)
		var is_held: bool = _state.walls.get(edge, {}).get("is_open", false)
		door.stays_shut = (door.stays_shut or door.is_held and not is_held) and not is_held and near < OPENS_WITHIN and near > GOES_THROUGH
		door.is_held = is_held
		var wants := 1.0 if is_held or near < OPENS_WITHIN and not door.stays_shut else 0.0
		var was: float = door.open
		door.open = lerpf(door.open, wants, 1.0 - exp(-SWING_SPEED * seconds))
		# It's heard as it starts to open, and as it meets the frame again.
		if wants == 1.0 and was <= SHUT_AT and door.open > SHUT_AT or wants == 0.0 and was > SHUT_AT and door.open <= SHUT_AT:
			door_moved.emit(middle, wants == 1.0)
		door.hinge.rotation.y = door.turn + door.opens * door.open


func _show_indoors() -> void:
	_indoors.fill(Color.BLACK)
	for cell in indoors(_state):
		_indoors.set_pixelv(cell, Color.WHITE)
	_indoors_picture.update(_indoors)
	Blocks.keep_plants_out(_indoors_picture)


# Every floor of a building that has a wall anywhere, as {cell: true}. Plants can hang over a bare floor.
static func indoors(state: Dictionary) -> Dictionary:
	var out := {}
	for edge in state.walls:
		for cell in Edges.sides(edge):
			if not out.has(cell):
				out.merge(building_of(state, cell))
	return out


# Every floor that joins up with this one, as {cell: true}, or {} if there isn't one here.
static func building_of(state: Dictionary, cell: Vector2i) -> Dictionary:
	var floors: Dictionary = state.get("floors", {})
	if not floors.has(cell):
		return {}
	var out := {cell: true}
	var next := [cell]
	while not next.is_empty():
		var one: Vector2i = next.pop_back()
		for side in Plot.SIDES:
			if floors.has(one + side) and not out.has(one + side):
				out[one + side] = true
				next.append(one + side)
	return out


# Whether a wall has part of this building behind it, as the camera sees it. It looks from high x and low y.
static func hides(edge: Vector2i, building: Dictionary) -> bool:
	var both := Edges.sides(edge)
	return building.has(both[0] if edge.x & 1 == 0 else both[1])


func is_low(at: Vector2i) -> bool:
	return Edges.is_edge(at) and hides(at, _my_building)


# What could cover someone here, for Hiding.
func before(spot: Vector2) -> Array:
	var out := []
	for cell in Hiding.cells_before(spot):
		# The other two sides belong to the next tiles along.
		for side in [Vector2i.UP, Vector2i.LEFT]:
			var edge: Vector2i = Edges.of_cell(cell) + side
			if _state.walls.has(edge):
				out.append([PieceLook.mesh(_state.walls[edge].what, is_low(edge)), PieceLook.standing(edge)])
				if _state.walls[edge].what == "door" and _doors.has(edge):
					out.append([_doors[edge].hinge.mesh, _doors[edge].hinge.transform])
	return out


func _fill() -> void:
	var stands := {}
	for cell in _state.floors:
		stands.get_or_add([_state.floors[cell].what, false, false], []).append(PieceLook.standing(Edges.of_cell(cell)))
	for edge in _state.walls:
		stands.get_or_add([_state.walls[edge].what, hides(edge, _my_building), false], []).append(PieceLook.standing(edge))
	for at in _state.plans:
		stands.get_or_add([_state.plans[at].what, is_low(at), true], []).append(PieceLook.standing(at).translated(Vector3.UP * 0.02))
	for look in _drawn.keys() + stands.keys():
		_put(look, stands.get(look, []))
	_hang_doors()


func _put(look: Array, stands: Array) -> void:
	if not _drawn.has(look):
		var out := MultiMeshInstance3D.new()
		out.multimesh = MultiMesh.new()
		out.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		out.multimesh.mesh = PieceLook.mesh(look[0], look[1])
		if look[2]:
			out.material_override = plan_paint()
			out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(out)
		_drawn[look] = out
	var many: MultiMesh = _drawn[look].multimesh
	many.instance_count = stands.size()
	for i in stands.size():
		many.set_instance_transform(i, stands[i])


static func plan_paint() -> ShaderMaterial:
	return Blocks.keep("plan", func():
		var out := ShaderMaterial.new()
		out.shader = preload("res://view/plan.gdshader")
		return out)


func _hang_doors() -> void:
	for edge in _doors.keys():
		if _state.walls.get(edge, {}).get("what", "") != "door":
			_doors[edge].hinge.queue_free()
			_doors.erase(edge)
	for edge in _state.walls:
		if _state.walls[edge].what != "door":
			continue
		if not _doors.has(edge):
			_doors[edge] = {"hinge": MeshInstance3D.new(), "open": 0.0, "is_held": false, "stays_shut": false}
			add_child(_doors[edge].hinge)
		_doors[edge].merge(PieceLook.hang(edge, _state.walls[edge].get("way", 0)), true)
		_doors[edge].hinge.position = _doors[edge].at
		_doors[edge].hinge.mesh = PieceLook.leaf(hides(edge, _my_building))
