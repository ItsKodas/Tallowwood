class_name Houses
extends Node3D

# Draws floors, walls and doors, and the plans for them. There can be thousands, so each look is drawn all in one go, and
# only doors are separate. Walls and windows between me and the room I'm in drop low, and serving windows there go see-through.

signal door_moved(at: Vector2, is_opening: bool)

const OPENS_WITHIN := 0.95
# This close to the edge of a tile still counts as either side of it.
const DOORWAY := 0.15
const CORNERS: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
# How many seconds it takes for the roof and the walls in front to go as I come in, and to come back.
const DARKENS_IN := 0.55
# Where I'm taken to be looking straight down, or choosing a roof in build mode: nowhere, so no room closes round me.
const NOWHERE := Vector2(-99.0, -99.0)
const LIGHTENS_IN := 0.7
# How much of the sun and of the sky comes in at each window, and as bright as it ever makes a room.
const SUN_IN := 0.75
const SKY_IN := 0.5
const BRIGHTEST := 0.55
const SWING_SPEED := 9.0
# How much glow the sun leaves round where it lands.
const GLOWS := 0.7
const GLOWS_BY_MOON := 0.5
const SUNNY_IN := 0.8
# As many as sunglow.gdshaderinc has.
const MOST_BEAMS := 12
const WINDOW_MIDDLE := 1.2
const DOOR_MIDDLE := 0.9
const TREE_TOPS := 4.0
const LOOKS_FOR_TALL_EVERY := 0.5
# How much dimmer each beam gets with more of them, so a row of windows doesn't burn out.
const CROWDS := 0.35
# Past the most there can be, the furthest fade out over this far.
const FADES_OVER := 2.0
# How many tiles out something can be and still be in front of a wall.
const IN_FRONT := 5
# Closed by hand, a door stays shut until everyone's moved off, or someone's this close to the middle of it.
const GOES_THROUGH := 0.5
const SHUT_AT := 0.06
# As many as a dot of the picture can say.
const MOST_ROOMS := 255
# How far short of a wall a light that can't go past it stops.
const SHORT_OF_WALL := 0.2

var _state := {}
# {look: MultiMeshInstance3D}, where a look is [piece, whether it's planned, shape, fades], and true after them for a low wall. A
# shape is as PieceLook has it.
var _drawn := {}
# The same for the posts where walls meet, and the beams where the shack's floor's gone.
var _posts := {}
# What only changes with what's built, not with where I am or which way the camera faces: where each floor stands, as _put() wants
# them, the shape of each wall and plan, and the posts, as PieceLook.posts() has them.
var _floors := {}
var _shapes := {}
var _plan_shapes := {}
var _walls_posts := []
var _plans_posts := []
# {MultiMeshInstance3D: [Transform3D]}, so only what's different is stood up again.
var _stood := {}
# Roofs.closed() as it is now.
var _closed := {}
# {edge: {hinge, at, turn, opens, open, way, is_held, stays_shut}}
var _doors := {}
# A plan on my jobs is planned this way, not true, so it's drawn in its own blue.
const ON_MY_JOBS := "mine"
const MINE_TINT := Color(0.12, 0.42, 1.0)
const MINE_AMOUNT := 0.9
# {at: true} for the plans on my jobs.
var _on_jobs := {}
var _is_old := false
# The floor I'm standing on, and the building it's part of.
var _my_cell := Vector2i(-99, -99)
var _my_building := {}
var _has_new_walls := false
# The roofed building I'm in, or {} outdoors. Its roof goes as I come in, and shut is how far that's got, from 0 to 1.
var inside := {}
var shut := 0.0
# In build mode every building is open: the roofs are hidden, though they still keep the sun off, and every floor and wall
# can be pointed at. The room I'm in looks as it does the rest of the time.
var open_all := false:
	set(value):
		if open_all != value:
			open_all = value
			_show_roofs()
# While they're open like that, the walls in front of every roofed room are low too, as in the one I'm in.
var _opens_all := false
var inside_picture := ImageTexture.create_from_image(Image.create_empty(Plot.SIZE.x, Plot.SIZE.y, false, Image.FORMAT_R8))
# The room I'm in in first person. See is_under_roof.
var _dry := {}
var _goes_to := {}
var _has_come := false
# The roof someone's choosing: {cells, what, of, turn}, or {}.
var preview := {}:
	set(value):
		if preview != value:
			preview = value
			_is_old = true
# [{cells, what, of, turn, ages, node, sheet}]
var _roofs := []
# What's being moved or carried, by id, which has no chimney meanwhile. Main sets it.
var aloft := []:
	set(value):
		if aloft != value:
			aloft = value
			_has_new_chimneys = true
# As Chimneys.where() has them, and which of _chimneys each id goes with.
var _chimneys := []
var _chimney_of := {}
var _has_new_chimneys := false
# The day they were last drawn for, as copper changes colour with its age.
var _roofs_day := 0
# Pipes.version when the gutters were last looked at, or NOT_YET once a roof or a wall has changed, and where the downpipes and spouts
# with rain in them are.
const NOT_YET := -1
var _piped := NOT_YET
var downpipes: Array[Vector2] = []
# How hard it's raining and how heavy it is, both from 0 to 1. Main sets it.
var rain := Vector2.ZERO:
	set(value):
		if rain != value:
			rain = value
			Blocks.rain_on_roofs(rain.x, rain.y)
			_show_run_off()
# Where plants aren't drawn.
var _sunbeams := Sunbeams.new()
# What Blocks.cut_away was last told.
var _cut := [inside_picture, 0.0]
# The serving windows that have gone so I can see in, for PixelScreen to draw faintly, and how far they've gone, from 0 to 1.
var seen_through := Node3D.new()
var gone := 0.0
var _seen_through := {}
# Whatever's in front of those, so they aren't drawn over it. covers gives [[mesh, transform]] for a lot of tiles, and Main sets it.
var covers := Callable()
var _covered := []
var _has_new_covers := false
var _turn := Iso.turn
var _ghosts := []
# The same as _opened and shut, for a building with no roof.
var _yard := {}
var _yard_gone := 0.0
# How high whatever stands on each tile of the room is.
var _tall := {}
var _until_tall := 0.0
var _dimmed := 1.0
# The room I'm in, or have just left, until its roof is all back. The walls in front of it go and come back with its roof.
var _opened := {}
# [{edge, out}]
var _openings := []
var _indoors := Image.create_empty(Plot.SIZE.x, Plot.SIZE.y, false, Image.FORMAT_R8)
var _indoors_picture := ImageTexture.create_from_image(_indoors)
# One dot per tile, 1 in red under a roof, in green which room it's in (rooms()), and in blue how lit that room is by its lamps. Shaders
# read it as the global roofed.
var _roofed := Image.create_empty(Plot.SIZE.x, Plot.SIZE.y, false, Image.FORMAT_RGB8)
# rooms() as it is now, and {room: how lit, to 1}.
var _room_of := {}
var _lit := {}
var _window_glow := WindowGlow.new()
var _foot := WallFoot.new()
var _has_new_ground := false
# Whether nothing's built on a tile. Main sets it.
var is_clear_ground := func(_cell: Vector2i) -> bool: return true
# A lamp this bright lights a room in full, in this many steps, so the picture's hardly ever made again.
const LIT_BY := 1.1
const LIT_STEPS := 8.0
var _roofed_picture := ImageTexture.create_from_image(_roofed)


# What keeps the sun out of a serving window: its awning would, in a real one. Only its shadow is there.
var _shades: MultiMeshInstance3D


func _init() -> void:
	add_child(_sunbeams)
	add_child(_foot)
	_shades = many(PieceLook.hatch_shade(), self)
	_shades.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


func show_all(state: Dictionary) -> void:
	_state = state
	_has_come = false
	preview = {}
	_my_cell = Vector2i(-99, -99)
	_my_building = {}
	change()
	_show_roofed()


func change() -> void:
	_is_old = true
	_piped = NOT_YET
	_has_new_walls = true
	_has_new_ground = true


# Soil's been dug, so what's at the foot of a wall may have to go or come back.
func ground_changed() -> void:
	_has_new_ground = true


# Something's been built, finished, moved or taken away, which may have a chimney too.
func stands_changed() -> void:
	_has_new_ground = true
	_has_new_chimneys = true


func _show_roofed() -> void:
	_roofed.fill(Color.BLACK)
	_room_of = rooms(_state)
	_window_glow.change(_state, _room_of)
	for cell in _room_of:
		_roofed.set_pixelv(cell, Color8(255, _room_of[cell], roundi(_lit.get(_room_of[cell], 0.0) * 255.0)))
	_roofed_picture.update(_roofed)
	RenderingServer.global_shader_parameter_set("roofed", _roofed_picture)


# Which rooms the lamps are on in, so their windows glow, and the light that falls outside those. lamps is every one that's lit, as
# LampList has them, and spare is how many more lights there can be.
func light_windows(lamps: Array, spare: int, middle: Vector3, seconds: float) -> Array:
	var lit := {}
	for lamp in lamps:
		var room: int = _room_of.get(Vector2i(floori(lamp.at.x), floori(lamp.at.z)), 0)
		if room > 0 and lamp.at.y < PieceLook.HIGH:
			var much := clampf(maxf(lamp.color.r, lamp.color.g) / LIT_BY, 0.0, 1.0)
			lit[room] = maxf(lit.get(room, 0.0), ceilf(much * LIT_STEPS) / LIT_STEPS)
	if lit != _lit:
		_lit = lit
		_show_roofed()
	return _window_glow.lights(lit, spare, middle, seconds)


# Every tile with a roof over it, as {cell: true}. Old saves have no roofs.
static func roofed(state: Dictionary) -> Dictionary:
	var out := {}
	for cell in state.get("roofs", {}):
		out[cell] = true
	return out


# Which room every tile under a roof is in, as {cell: 1 to MOST_ROOMS}, for lamplight to stop at the walls. Anything on an edge
# ends a room, doors and windows too. Past the most, numbers are used again, for rooms well away from each other.
static func rooms(state: Dictionary) -> Dictionary:
	var roofs: Dictionary = state.get("roofs", {})
	var walls: Dictionary = state.get("walls", {})
	var out := {}
	var room := 0
	for first: Vector2i in roofs:
		if out.has(first):
			continue
		room = room % MOST_ROOMS + 1
		out[first] = room
		var next: Array[Vector2i] = [first]
		while not next.is_empty():
			var cell: Vector2i = next.pop_back()
			for side: Vector2i in Plot.SIDES:
				var beside := cell + side
				if roofs.has(beside) and not out.has(beside) and not walls.has(Edges.between(cell, beside)):
					out[beside] = room
					next.append(beside)
	return out


# Where a light at from ends up on its way to another spot: there, or just short of the first thing that ends the room it's
# in, as rooms() has them. Past that it would light the next room and not this one.
static func short_of_wall(state: Dictionary, from: Vector2, to: Vector2) -> Vector2:
	var roofs: Dictionary = state.get("roofs", {})
	var length := from.distance_to(to)
	if roofs.is_empty() or length == 0.0:
		return to
	var walls: Dictionary = state.get("walls", {})
	var way := (to - from) / length
	var cell := Vector2i(from.floor())
	while true:
		# How far along the next tile starts, and which side that's on.
		var far := INF
		var side := Vector2i.ZERO
		for axis in 2:
			if way[axis] == 0.0:
				continue
			var line := cell[axis] + (1 if way[axis] > 0.0 else 0)
			var this_far := (line - from[axis]) / way[axis]
			if this_far < far:
				far = this_far
				side = Vector2i.ZERO
				side[axis] = 1 if way[axis] > 0.0 else -1
		if far >= length + SHORT_OF_WALL:
			return to
		var beside := cell + side
		var is_in := roofs.has(cell)
		if is_in != roofs.has(beside) or is_in and walls.has(Edges.between(cell, beside)):
			return from + way * clampf(far - SHORT_OF_WALL, 0.0, length)
		cell = beside
	return to


# Once a frame. people is where everyone is who opens any door they come to. through is {door: [where]} for those who only open the
# one they're going through.
func step(seconds: float, me: Vector2, people: Array, daylight := {}, through := {}) -> void:
	# Which walls are in front changes when the camera turns.
	if _turn != Iso.turn:
		_turn = Iso.turn
		_is_old = true
		_has_new_covers = true
	if _has_new_walls:
		_has_new_walls = false
		_closed = Roofs.closed(_state)
		_learn_shapes()
		_dry = {}
		_show_roofed()
		_show_indoors()
		_goes_to = Roofs.under(_state, Vector2i(me.floor()))
	# Looking down there's nothing in front to see through, so nothing's cut away either. Nor is it from under a roof I'm
	# choosing in build mode, or there'd be no roof to look at.
	# In first person I'm in the room, so all of it's there round me.
	var is_whole := Iso.eyes != null or Iso.slope > (Iso.SLOPE + Iso.TOP_DOWN) / 2.0 or open_all and not preview.is_empty()
	if is_whole:
		me = NOWHERE
	if _opens_all != (open_all and not is_whole):
		_opens_all = not _opens_all
		_is_old = true
	_go_inside(seconds, me)
	var cell := Vector2i(me.floor())
	if _is_old or cell != _my_cell:
		_my_cell = cell
		if _is_old or not _my_building.has(cell):
			var was := _my_building
			var now := building_around(cell)
			# Kept as it was if it's the same tiles, so _open_yard needn't compare two alike each frame.
			if was != now:
				_my_building = now
				_is_old = true
	_open_yard(seconds)
	if _is_old:
		_is_old = false
		_fill()
	elif _roofs_day != _state.get("day", 0):
		_age_roofs()
	if _has_new_ground:
		_has_new_ground = false
		_foot.change(_state, is_clear_ground)
	if _has_new_chimneys and Chimneys.where(_state, aloft) != _chimneys:
		_put_chimneys()
		_show_roofs()
	_has_new_chimneys = false
	if _piped != Pipes.version:
		_put_gutters()
	_line_roofs()
	for edge in _doors:
		var door: Dictionary = _doors[edge]
		var middle := Edges.middle(edge)
		var comers: Array = people
		if not through.is_empty():
			comers = people + through.get(edge, []) + (through.get(door.other, []) if door.other != null else [])
		var near: float = comers.reduce(func(least, spot): return minf(least, spot.distance_to(middle)), INF)
		var is_held: bool = _state.walls.get(edge, {}).get("is_open", false)
		# Both halves of a double door open for anyone coming to either.
		if door.other != null:
			near = comers.reduce(func(least, spot): return minf(least, spot.distance_to(Edges.middle(door.other))), near)
		door.stays_shut = (door.stays_shut or door.is_held and not is_held) and not is_held and near < OPENS_WITHIN and near > GOES_THROUGH
		door.is_held = is_held
		var wants := 1.0 if is_held or near < OPENS_WITHIN and not door.stays_shut else 0.0
		var was: float = door.open
		door.open = lerpf(door.open, wants, 1.0 - exp(-SWING_SPEED * seconds))
		# It's heard as it starts to open, and as it meets the frame again.
		if door.is_heard and (wants == 1.0 and was <= SHUT_AT and door.open > SHUT_AT or wants == 0.0 and was > SHUT_AT and door.open <= SHUT_AT):
			door_moved.emit(middle, wants == 1.0)
		door.hinge.rotation.y = door.turn + door.opens * door.open
	var share := smoothstep(0.0, 1.0, shut)
	_cut = [inside_picture, share, _bounce(daylight) if share > 0.0 else Color.BLACK, _beams(daylight, seconds, me) if share > 0.0 else {}]
	Blocks.cut_away.callv(_cut)
	_sunbeams.visible = share > 0.0
	gone = maxf(share, smoothstep(0.0, 1.0, _yard_gone))
	for paint in [Blocks.falling(true), Blocks.rising(true), Blocks.glass(true, true)]:
		paint.set_shader_parameter("shut", smoothstep(0.0, 1.0, _yard_gone))
	if gone > 0.0 and not daylight.is_empty():
		var sun: Color = daylight.color
		for part: Array in [["towards_sun", daylight.towards], ["sun", Vector3(sun.r, sun.g, sun.b)], ["sky", Vector3(daylight.sky.r, daylight.sky.g, daylight.sky.b)]]:
			Blocks.seen_through().set_shader_parameter(part[0], part[1])
	if not daylight.is_empty():
		_sunbeams.show_sun(share * _dimmed, daylight.towards, daylight.is_moon)


# For a picture from above: every roof off, and no room lit as the one I'm in. They're all the way off, not still keeping the sun out as
# on the M map, so what's in a room is plain to see. close_after_picture() has it just as step() left it.
func open_for_picture() -> void:
	for roof in _roofs:
		roof.node.visible = false
	_sunbeams.visible = false
	Blocks.cut_away(inside_picture, 0.0)


func close_after_picture() -> void:
	for roof in _roofs:
		roof.node.visible = true
	_sunbeams.visible = _cut[1] > 0.0
	Blocks.cut_away.callv(_cut)


# In first person nothing's cut away, so shut says nothing about whether I'm indoors. This does, and has inside_picture be the room I'm in, for
# where the rain doesn't fall.
func is_under_roof(me: Vector2) -> bool:
	var cell := Vector2i(me.floor())
	if not _state.get("roofs", {}).has(cell):
		_dry = {}
		return false
	if not _dry.has(cell):
		_dry = Roofs.under(_state, cell)
		_picture_room(_dry)
	return true


# Their ends from in the room, made the first time they're needed. It never casts a shadow: the ends themselves do.
func _line_roofs() -> void:
	for roof in _roofs:
		if roof.has("lining"):
			roof.lining.visible = Iso.eyes != null
		elif Iso.eyes != null and not roof.is_preview:
			roof.lining = MeshInstance3D.new()
			roof.lining.mesh = RoofLook.lining(roof.cells, roof, _state.walls)
			roof.lining.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(roof.lining)


# How high the roof over a spot is there, or 0 with none.
func roof_over(spot: Vector2) -> float:
	for roof in _roofs:
		if not roof.is_preview and roof.cells.has(Vector2i(spot.floor())):
			if not roof.has("height"):
				roof.height = RoofLook.height(roof.cells, roof)
			return roof.height.call(spot)
	return 0.0


# Something's come, gone or moved outside.
func look_in_front() -> void:
	_has_new_covers = true


func _cover() -> void:
	for one in _covered:
		one.queue_free()
	_covered = []
	if not covers.is_valid():
		return
	var cells := {}
	for edge in _ghosts:
		for cell in Edges.sides(edge):
			if not _opened.has(cell) and not _yard.has(cell):
				for i in IN_FRONT:
					for off in _widening():
						cells[cell + Iso.nearer() * i + off] = true
	for part: Array in covers.call(cells):
		var one := MeshInstance3D.new()
		one.mesh = part[0]
		one.transform = part[1]
		one.material_override = Blocks.hole(Blocks.tall_of(part[0].surface_get_material(0)))
		seen_through.add_child(one)
		_covered.append(one)


func _open_yard(seconds: float) -> void:
	if not _my_building.is_empty() and _yard != _my_building:
		_yard = _my_building
		_is_old = true
	if _has_new_covers and gone > 0.0:
		_has_new_covers = false
		_cover()
	_yard_gone = move_toward(_yard_gone, 0.0 if _my_building.is_empty() else 1.0, seconds / DARKENS_IN)
	if _yard_gone == 0.0 and not _yard.is_empty():
		_yard = {}
		_is_old = true


# How bright the room I'm in is from its windows and open doors. The ones that face the sun count for the most, and a big room
# takes more of them.
func _bounce(daylight: Dictionary) -> Color:
	if daylight.is_empty():
		return Color.BLACK
	var out := Color.BLACK
	for one in _openings:
		var open: float = _doors[one.edge].open if _doors.has(one.edge) else 1.0
		# A serving window's shaded, so only its sky counts.
		var sun_in := 0.0 if _state.walls.get(one.edge, {}).get("what", "") == "serving_window" else SUN_IN
		out += (daylight.color * maxf(daylight.towards.dot(one.out), 0.0) * sun_in + daylight.sky * SKY_IN) * open
	out *= 1.0 / sqrt(_opened.size() + 1.0)
	return out * minf(1.0, BRIGHTEST / maxf(maxf(out.r, maxf(out.g, out.b)), 0.001))


# Where the sun that comes in at each window and open door goes, from the middle of it to the floor or wall it lands on.
func _beams(daylight: Dictionary, seconds: float, me: Vector2) -> Dictionary:
	var out := {"from": PackedVector4Array(), "to": PackedVector3Array(), "color": Color.BLACK}
	if daylight.is_empty():
		return {}
	_until_tall -= seconds
	if _until_tall <= 0.0:
		_until_tall = LOOKS_FOR_TALL_EVERY
		_find_tall()
	out.color = daylight.color * (GLOWS_BY_MOON if daylight.is_moon else GLOWS)
	var found := []
	var crowd := 0.0
	for one in _openings:
		# Shaded, so only the sky comes in.
		if _state.walls.get(one.edge, {}).get("what", "") == "serving_window":
			continue
		var facing: float = daylight.towards.dot(one.out)
		var is_door := _doors.has(one.edge)
		var middle := Edges.middle(one.edge)
		var from := Vector3(middle.x, DOOR_MIDDLE if is_door else WINDOW_MIDDLE, middle.y)
		# It comes and goes gently as the shadow of a tree passes.
		one.sunny = move_toward(one.get("sunny", 0.0), 1.0 if facing > 0.0 and _is_sunny(from, daylight.towards) else 0.0, seconds / SUNNY_IN)
		var much: float = one.sunny * smoothstep(0.0, 0.35, facing) * (_doors[one.edge].open if is_door else 1.0)
		crowd += much
		if much > 0.01:
			found.append({"one": one, "from": from, "much": much, "far": middle.distance_to(me)})
	_dimmed = 1.0 / sqrt(1.0 + maxf(crowd - 1.0, 0.0) * CROWDS)
	var furthest := INF
	if found.size() > MOST_BEAMS:
		found.sort_custom(func(a, b): return a.far < b.far)
		furthest = found[MOST_BEAMS].far
	for beam in found.slice(0, MOST_BEAMS):
		var from: Vector3 = beam.from
		var one: Dictionary = beam.one
		var to: Vector3 = from - one.out * 0.2
		for i in 120:
			var next: Vector3 = to - daylight.towards * 0.08
			var cell := Vector2i(floori(next.x), floori(next.z))
			if next.y < maxf(_tall.get(cell, 0.0), 0.06) or not _opened.has(cell) or _is_walled(Vector2i(floori(to.x), floori(to.z)), cell):
				break
			to = next
		out.from.append(Vector4(from.x, from.y, from.z, beam.much * _dimmed * smoothstep(0.0, FADES_OVER, furthest - beam.far)))
		out.to.append(to)
	return out


func _is_walled(from: Vector2i, to: Vector2i) -> bool:
	if from == to or not _opened.has(from):
		return false
	# Across a corner, by either way round it.
	if from.x != to.x and from.y != to.y:
		return [Vector2i(to.x, from.y), Vector2i(from.x, to.y)].any(func(by): return _is_walled(from, by) or _is_walled(by, to))
	var edge := Edges.between(from, to)
	var what: String = _state.walls.get(edge, {}).get("what", "")
	return what != "" and not what.ends_with("_window") and (not _doors.has(edge) or _doors[edge].open < 0.5)


func _find_tall() -> void:
	_tall = {}
	for build in _state.get("builds", {}).values():
		if build.left <= 0 and _opened.has(build.cell) and not Hung.is_hung(build.what):
			var high: float = BuildLook.mesh_of(build).get_aabb().end.y
			for cell in Plot.cells_of(build):
				_tall[cell] = maxf(_tall.get(cell, 0.0), high)


# Whether there's no tree or roof between here and the sun. It's only roughly right, because the beams themselves go by its shadows.
func _is_sunny(from: Vector3, towards: Vector3) -> bool:
	for i in range(2, 40):
		var at := from + towards * 0.3 * i
		if at.y > TREE_TOPS:
			return true
		var cell := Vector2i(floori(at.x), floori(at.z))
		if _state.get("wild", {}).get(cell, "") in ["gum", "wattle"] or at.y < PieceLook.HIGH and _state.get("roofs", {}).has(cell):
			return false
	return true


# The windows and doors in the outside walls of the room I'm in.
func _find_openings() -> void:
	_openings = []
	for edge in _state.walls:
		var what: String = _state.walls[edge].what
		var both := Edges.sides(edge)
		if (what == "door" or what.ends_with("_window")) and _opened.has(both[0]) != _opened.has(both[1]):
			var off: Vector2 = both[1] - both[0] if _opened.has(both[0]) else both[0] - both[1]
			_openings.append({"edge": edge, "out": Vector3(off.x, 0.0, off.y)})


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
# The part of a building whose walls come down so I can see in: all of it, unless there's a roof on. In build mode, that and
# everything with a roof.
func building_around(cell: Vector2i) -> Dictionary:
	if _opens_all:
		var all := roofed(_state)
		all.merge(building_of(_state, cell))
		return all
	if not inside.is_empty():
		return inside
	var out := building_of(_state, cell)
	for roofed in _state.get("roofs", {}):
		out.erase(roofed)
	return out


# In the doorway it stays as it was, or it'd go back and forth.
func _go_inside(seconds: float, me: Vector2) -> void:
	var cell := Vector2i(me.floor())
	var roofs: Dictionary = _state.get("roofs", {})
	var is_roofed := roofs.has(cell)
	# Only an edge with a roof on one side of it, or they'd never be in after walking along the middle of a double door.
	if not _has_come or CORNERS.all(func(way): return roofs.has(Vector2i((me + way * DOORWAY).floor())) == is_roofed):
		if is_roofed and not _goes_to.has(cell) or not is_roofed and not _goes_to.is_empty():
			_goes_to = Roofs.under(_state, cell)
	# Not by their hashes, which go by the order they were found in.
	if not _has_come or _goes_to != inside:
		_change_sides()
	var was := shut
	if not _has_come:
		_has_come = true
		shut = 0.0 if inside.is_empty() else 1.0
	else:
		shut = move_toward(shut, 0.0 if inside.is_empty() else 1.0, seconds / (LIGHTENS_IN if inside.is_empty() else DARKENS_IN))
	if shut == 0.0 and not _opened.is_empty() and inside.is_empty():
		_opened = {}
		_is_old = true
	if was != shut and (was == 1.0 or shut == 1.0):
		_show_roofs()


func _change_sides() -> void:
	inside = _goes_to
	_is_old = true
	_my_cell = Vector2i(-99, -99)
	_my_building = {}
	# On the way out it stays as it was, until the roof is all back.
	if inside.is_empty():
		return
	_opened = inside
	_sunbeams.fill(inside, inside_picture)
	_picture_room(inside)


func _picture_room(cells: Dictionary) -> void:
	var picture := Image.create_empty(Plot.SIZE.x, Plot.SIZE.y, false, Image.FORMAT_R8)
	for cell in cells:
		picture.set_pixelv(cell, Color.WHITE)
	inside_picture.update(picture)


# Whether I could point at what's on this tile: not under a roof that's on. From indoors everything outside can still be seen.
func can_point_at(cell: Vector2i) -> bool:
	return open_all or Iso.eyes != null or inside.has(cell) or not _state.get("roofs", {}).has(cell)


# With a roof on, only the walls that face the camera can be pointed at.
func can_point_at_wall(edge: Vector2i) -> bool:
	if open_all:
		return true
	var both := Edges.sides(edge)
	if not inside.is_empty():
		return both.any(func(cell): return inside.has(cell))
	var roofs: Dictionary = _state.get("roofs", {})
	var is_roofed := both.map(func(cell): return roofs.has(cell))
	return is_roofed == [false, false] or is_roofed != [true, true] and hides(edge, roofs)


# As it stands: short where it's dropped out of the way.
func mesh_at(at: Vector2i) -> Mesh:
	var is_plan: bool = _state.plans.has(at)
	var one: Dictionary = _state.plans[at] if is_plan else _state.walls[at]
	var is_low := is_low_plan(at) if is_plan else is_clear(at) and PieceLook.drops(one.what)
	return PieceLook.mesh(one.what, _shape(at, is_plan), PieceLook.STAYS, is_low)


# A finished piece goes by the finished ones beside it, and a planned one by the plans too.
func _shape(at: Vector2i, is_plan := false) -> int:
	return PieceLook.shape_of(at, func(other): return _piece_at(other, is_plan).get("what", ""), _closed)


func _piece_at(at: Vector2i, is_plan := false) -> Dictionary:
	if is_plan and _state.plans.has(at):
		return _state.plans[at]
	return _state.floors.get(Edges.cell_of(at), {}) if Edges.is_cell(at) else _state.walls.get(at, {})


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


# Whether this goes, so I can see in past it: a wall or a window drops low, and a serving window goes see-through. Doors don't, so there's always
# a way out to be seen.
static func clears(edge: Vector2i, what: String, building: Dictionary) -> bool:
	return what != "door" and hides(edge, building)


# Whether a wall has part of this building behind it, as the camera sees it: on its side away from the camera. Straight
# on, a wall running away from the camera has neither side behind it, so it stays up.
static func hides(edge: Vector2i, building: Dictionary) -> bool:
	var both := Edges.sides(edge)
	var ahead := Vector2(both[0] - both[1]).dot(Iso.up())
	if absf(ahead) < 0.01:
		return false
	return building.has(both[0] if ahead > 0.0 else both[1])


# The cells beside each one in a line towards the camera, so the line's wide enough to see past: from a corner the two
# that make it a staircase, and straight on one each side.
static func _widening() -> Array[Vector2i]:
	if Iso.turn % 2 == 0:
		return [Vector2i.ZERO, Iso.way(Vector2i.RIGHT), Iso.way(Vector2i.UP)]
	var nearer := Iso.nearer()
	return [Vector2i.ZERO, Vector2i(-nearer.y, nearer.x), Vector2i(nearer.y, -nearer.x)]


# How far down whatever's on this window's ledge goes while the window's dropped, so it sits on the low one.
func ledge_drop(edge: Vector2i) -> float:
	var what: String = _state.get("walls", {}).get(edge, {}).get("what", "")
	if what == "" or not PieceLook.drops(what):
		return 0.0
	var much := smoothstep(0.0, 1.0, shut) if clears(edge, what, _opened) else smoothstep(0.0, 1.0, _yard_gone) if clears(edge, what, _yard) else 0.0
	return (PieceLook.LEDGE - PieceLook.LOW) * much


# A plan for a wall or a window in front of the room is drawn low too, or it'd be in the way.
func is_low_plan(at: Vector2i) -> bool:
	var what: String = _state.get("plans", {}).get(at, {}).get("what", "")
	return what != "" and Edges.is_edge(at) and PieceLook.drops(what) and (clears(at, what, _opened) or clears(at, what, _yard))


func is_clear(at: Vector2i) -> bool:
	return _state.walls.has(at) and clears(at, _state.walls[at].what, _my_building)


# What could cover someone here, for Hiding.
func before(spot: Vector2) -> Array:
	var out := []
	for cell in Hiding.cells_before(spot):
		# The other two sides belong to the next tiles along. They turn with the camera, so it finds the same walls every way round.
		for side in [Iso.way(Vector2i.UP), Iso.way(Vector2i.LEFT)]:
			var edge: Vector2i = Edges.of_cell(cell) + side
			if _state.walls.has(edge) and not is_clear(edge):
				out.append([PieceLook.mesh(_state.walls[edge].what, _shape(edge)), PieceLook.standing(edge), _state.walls[edge].what == "door"])
				if _state.walls[edge].what == "door" and _doors.has(edge):
					out.append([_doors[edge].hinge.mesh, _doors[edge].hinge.transform, true])
	# The one over the room I'm in has gone, but any other can still be in the way.
	for roof in _roofs if not open_all else []:
		if roof.cells.keys().any(func(cell): return inside.has(cell)):
			continue
		if roof.cells.keys().any(func(cell): return Hiding.could_cover(Vector2(cell) + Vector2.ONE * 0.5, spot)):
			out.append([roof.sheet, Transform3D.IDENTITY])
	return out


func _learn_shapes() -> void:
	_floors = {}
	for cell in _state.floors:
		var at := Edges.of_cell(cell)
		_floors.get_or_add([PieceLook.look_of(_state.floors[cell]), false, PieceLook.version_of(at) * PieceLook.VERSION, PieceLook.STAYS], []).append(PieceLook.standing(at))
	_shapes = {}
	for edge in _state.walls:
		_shapes[edge] = _shape(edge)
	_walls_posts = PieceLook.posts(_state.walls, func(edge): return _shapes[edge])
	_plan_shapes = {}
	var ends := {}
	for at in _state.plans:
		_plan_shapes[at] = _shape(at, true)
		if Edges.is_edge(at):
			for end in PieceLook.ends_of(at):
				ends[end] = true
	_plans_posts = []
	if not ends.is_empty():
		_plans_posts = PieceLook.posts(PieceLook.with_neighbours(_state.plans.keys().filter(Edges.is_edge), _piece_at.bind(true)), _shape.bind(true), ends)


func _fill() -> void:
	_find_openings()
	var stands := _floors.duplicate()
	var ghosts := {}
	_ghosts = []
	_has_new_covers = true
	var fade := {}
	for edge in _state.walls:
		var what: String = _state.walls[edge].what
		# One the host has only just built may not have been heard of yet.
		var shape: int = _shapes[edge] if _shapes.has(edge) else _shape(edge)
		# Some of the old shack's boards are off until there's a roof over them.
		if _state.walls[edge].get("old", false) and not Edges.sides(edge).any(func(cell): return _state.get("roofs", {}).has(cell)):
			shape |= PieceLook.BROKEN
		var fades := PieceLook.BY_ROOM if clears(edge, what, _opened) else PieceLook.BY_YARD if clears(edge, what, _yard) else PieceLook.STAYS
		fade[edge] = fades
		var look := PieceLook.look_of(_state.walls[edge])
		stands.get_or_add([look, false, shape, fades], []).append(PieceLook.standing(edge))
		if fades == PieceLook.STAYS:
			continue
		# A wall or a window drops to a low one as I come in. A serving window stays faintly there, so I can still see where it is.
		if PieceLook.drops(what):
			stands.get_or_add([look, false, shape, fades, true], []).append(PieceLook.standing(edge))
		else:
			ghosts.get_or_add([look, shape], []).append(PieceLook.standing(edge))
			_ghosts.append(edge)
	stand(_shades, _state.walls.keys().filter(func(edge): return _state.walls[edge].what == "serving_window").map(PieceLook.standing))
	for at in _state.plans:
		var what: String = _state.plans[at].what
		var look := [what, ON_MY_JOBS if _on_jobs.has(at) else true, _plan_shapes[at] if _plan_shapes.has(at) else _shape(at, true), PieceLook.STAYS]
		if is_low_plan(at):
			look.append(true)
		stands.get_or_add(look, []).append(PieceLook.standing(at).translated(Vector3.UP * 0.02))
	for look in _drawn.keys() + stands.keys():
		_put(_drawn, look, stands.get(look, []))
	_put_posts(fade)
	for look in _seen_through.keys() + ghosts.keys():
		if not _seen_through.has(look):
			_seen_through[look] = many(PieceLook.seen_through(look[0], look[1]), seen_through)
		stand(_seen_through[look], ghosts.get(look, []))
	_hang_doors()
	_put_roofs()


# A post goes, and drops low, once every wall it holds does.
func _put_posts(fade: Dictionary) -> void:
	var stands := {}
	var there := {}
	for post in _walls_posts:
		there[post.at] = post.what
		var fades: int = post.edges.reduce(func(least, edge): return mini(least, fade.get(edge, PieceLook.STAYS)), PieceLook.BY_YARD)
		stands.get_or_add([post.what, false, post.shape, fades], []).append(PieceLook.post_standing(post))
		if fades != PieceLook.STAYS:
			stands.get_or_add([post.what, false, post.shape, fades, true], []).append(PieceLook.post_standing(post))
	for post in _plans_posts:
		if there.get(post.at, "") == post.what:
			continue
		var plans: Array = post.edges.filter(func(edge): return _state.plans.has(edge))
		var look := [post.what, ON_MY_JOBS if plans.any(func(edge): return _on_jobs.has(edge)) else true, post.shape, PieceLook.STAYS]
		if plans.all(is_low_plan):
			look.append(true)
		stands.get_or_add(look, []).append(PieceLook.post_standing(post).translated(Vector3.UP * 0.02))
	for at in Shack.floor_gaps(_state):
		stands.get_or_add([PieceLook.BEAMS + PieceLook.OLD, false, 0, PieceLook.STAYS], []).append(PieceLook.standing(at))
	for look in _posts.keys() + stands.keys():
		_put(_posts, look, stands.get(look, []))


# A new day, so any copper that looks older now is drawn again. Any other roof stays as it is.
func _age_roofs() -> void:
	_roofs_day = _state.get("day", 0)
	if _roofs.any(func(one): return one.ages != _ages_of(one)):
		_put_roofs()


func _ages_of(one: Dictionary) -> Dictionary:
	return Roofs.ages(_state, one.cells) if one.of == Roofs.COPPER else {}


# One for each stretch that's all the same. They're only made again when they've changed. Copper of different ages is still one
# stretch, so it's one shape with one ridge: only the colour of each tile goes by its age.
func _put_roofs() -> void:
	_roofs_day = _state.get("day", 0)
	var roofs: Dictionary = _state.get("roofs", {})
	var wanted := []
	var done := {}
	for cell in roofs:
		if done.has(cell):
			continue
		var look := {"what": roofs[cell].what, "of": roofs[cell].of, "turn": roofs[cell].turn}
		var cells := Roofs.spread(cell, func(_from, to): return roofs.has(to) and look.keys().all(func(field): return roofs[to][field] == look[field]))
		done.merge(cells)
		wanted.append(look.merged({"cells": cells, "is_preview": false}))
	if not preview.is_empty():
		wanted.append(preview.merged({"is_preview": true}))
	var old := _roofs
	_roofs = []
	for one in wanted:
		one.walls = RoofLook.stones(one.cells, _state.walls)
		one.ages = _ages_of(one)
		var same := old.filter(func(was): return one.keys().all(func(field): return was[field] == one[field]))
		if same.is_empty():
			_roofs.append(one.merged(_make_roof(one)))
			_piped = NOT_YET
		else:
			_roofs.append(same[0])
			old.erase(same[0])
		# From inside, one that's being chosen only shows as a plan, or it'd be in the way.
		var last: Dictionary = _roofs.back()
		for part in last.node.get_children():
			part.material_override = plan_paint() if last.is_preview and last.cells.has(_my_cell) else null
	for one in old:
		one.node.queue_free()
		if one.has("lining"):
			one.lining.queue_free()
		if one.has("run_off"):
			one.run_off.queue_free()
	_put_chimneys()
	_show_roofs()


# The gutters and the downpipe of each roof that's joined to the tank, the spout of a flat one, and the rain that comes off them. All
# the roofs side by side catch as one, whatever they're made of, so there's one downpipe between them.
func _put_gutters() -> void:
	_piped = Pipes.version
	downpipes = []
	var roofs: Dictionary = _state.get("roofs", {})
	# Which tiles have a roof at all, for where one comes up against another.
	var tiles := roofs.keys().hash()
	var net := Pipes.net(_state)
	var joined: Dictionary = net.cells
	for catch: Dictionary in net.roofs:
		var cells := {}
		for cell in catch.cells:
			cells[cell] = true
		var parts := _roofs.filter(func(roof): return not roof.is_preview and cells.has(roof.cells.keys()[0]))
		for roof in parts:
			if not roof.has("edges") or roof.beside != tiles:
				roof.edges = RoofLook.low_edges(roof.cells, roof, roofs)
				roof.beside = tiles
		var down := {}
		if catch.is_joined:
			var near := {}
			for cell in Pipes.touching(catch.cells):
				if joined.has(cell):
					near[cell] = true
			down = Gutters.downpipe(parts, near, _state.walls)
		for i in parts.size():
			var roof: Dictionary = parts[i]
			var its: Dictionary = down if down.get("roof", -1) == i else Gutters.spout(roof, parts, _state.walls) if roof.what == "flat" and not catch.is_joined else {}
			if not its.is_empty():
				downpipes.append(its.at)
			_put_gutter(roof, [catch.is_joined, its, roof.edges, down.get("at", Vector2.ZERO)])
	_show_run_off()


# of is everything they're made from, so they're only made again when that's changed.
func _put_gutter(roof: Dictionary, of: Array) -> void:
	if roof.get("gutter_of", []) == of:
		return
	roof.gutter_of = of
	if not roof.has("gutter"):
		roof.gutter = MeshInstance3D.new()
		roof.gutter.cast_shadow = roof.node.get_child(0).cast_shadow
		roof.node.add_child(roof.gutter)
		# By itself, as it never keeps the sun off anything.
		roof.run_off = MeshInstance3D.new()
		roof.run_off.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		roof.run_off.layers = 1 << (StopPicture.NOT_AT_MIDDAY - 1)
		add_child(roof.run_off)
	var made := Gutters.make(roof, of[0], of[1], of[3])
	roof.gutter.mesh = made.metal
	roof.run_off.mesh = made.water


# The water's only there in the rain, and never without the roof it's come off.
func _show_run_off() -> void:
	for roof in _roofs:
		if roof.has("run_off"):
			roof.run_off.visible = rain.x > 0.0 and not roof.get("is_hidden", false)


# Each on the roof it comes out of, so it goes when that does.
func _put_chimneys() -> void:
	for roof in _roofs:
		if roof.has("chimneys"):
			for one in roof.chimneys:
				roof.node.remove_child(one)
				one.queue_free()
		roof.chimneys = []
	_chimneys = Chimneys.where(_state, aloft)
	_chimney_of = {}
	for one in _chimneys:
		for roof in _roofs:
			if roof.is_preview or not roof.cells.has(Vector2i(one.at.floor())):
				continue
			var stack := MeshInstance3D.new()
			stack.mesh = Chimneys.mesh()
			stack.position = Vector3(one.at.x, roof_over(one.at), one.at.y)
			roof.node.add_child(stack)
			roof.chimneys.append(stack)
			for id in one.ids:
				_chimney_of[id] = {"mouth": stack.position + Vector3.UP * Chimneys.MOUTH, "roof": roof}


# Where this one's smoke comes out over the roof, or null while its chimney isn't there to be seen.
func smokes_from(id: int) -> Variant:
	if open_all or not _chimney_of.has(id) or _chimney_of[id].roof.get("is_swapped", false):
		return null
	var at: Vector3 = _chimney_of[id].mouth
	var cell := Vector2i(floori(at.x), floori(at.z))
	# In first person nothing's cut away, so inside is empty and _dry is the room I'm in.
	return null if inside.has(cell) or Iso.eyes != null and _dry.has(cell) else at


# The one over my head is only there to keep the sun out, once there's nothing left of it to see.
func _show_roofs() -> void:
	for roof in _roofs:
		var is_gone: bool = not roof.is_preview and (open_all or shut >= 1.0 and roof.cells.keys().any(func(cell): return inside.has(cell)))
		# One that's being swapped for another still keeps the sun off what's under it.
		var is_swapped: bool = not roof.is_preview and not preview.is_empty() and roof.cells.keys().any(func(cell): return preview.cells.has(cell))
		roof.is_swapped = is_swapped
		roof.is_hidden = is_gone or is_swapped
		# A plan has holes in it, so it'd let the sun in.
		var is_plan: bool = roof.is_preview and roof.cells.has(_my_cell)
		for part in roof.node.get_children():
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if is_plan else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if is_gone or is_swapped else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_show_run_off()


func _make_roof(one: Dictionary) -> Dictionary:
	var made := RoofLook.make(one.cells, one, _state.walls)
	var node := Node3D.new()
	for mesh in [made.sheet, made.top, made.under]:
		var part := MeshInstance3D.new()
		part.mesh = mesh
		node.add_child(part)
	add_child(node)
	return {"node": node, "sheet": made.sheet}


# look is [what, whether it's planned, shape, fades], and true at the end for the low one that comes instead of it.
func _put(drawn: Dictionary, look: Array, stands: Array) -> void:
	if not drawn.has(look):
		var is_low := look.size() > 4
		var out := many(PieceLook.mesh(look[0], look[2], look[3], is_low), self)
		# The whole one still keeps the sun out when it can't be seen.
		if is_low:
			out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if look[1]:
			out.material_override = plan_paint(look[1] is String)
			out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drawn[look] = out
	if _stood.get(drawn[look]) != stands:
		_stood[drawn[look]] = stands
		stand(drawn[look], stands)


static func many(mesh: Mesh, on: Node3D) -> MultiMeshInstance3D:
	var out := MultiMeshInstance3D.new()
	out.multimesh = MultiMesh.new()
	out.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	out.multimesh.mesh = mesh
	on.add_child(out)
	return out


static func stand(on: MultiMeshInstance3D, stands: Array) -> void:
	on.multimesh.instance_count = stands.size()
	for i in stands.size():
		on.multimesh.set_instance_transform(i, stands[i])


# Pale for a plan, and a deeper blue for one on my jobs, that my character's getting built.
static func plan_paint(is_mine := false) -> ShaderMaterial:
	return Blocks.keep("plan_mine" if is_mine else "plan", func():
		var out := ShaderMaterial.new()
		out.shader = preload("res://view/plan.gdshader")
		if is_mine:
			out.set_shader_parameter("tint", MINE_TINT)
			out.set_shader_parameter("amount", MINE_AMOUNT)
		return out)


# The plans on my jobs, by where they are on the ground, as the job marks are, so they're drawn in the deeper blue.
func mark_jobs(spots: Array) -> void:
	# Looked up by spot, as a big layout has thousands of both.
	var is_spot := {}
	for spot in spots:
		is_spot[spot] = true
	var mine := {}
	for at in _state.plans:
		if is_spot.has(Edges.middle(at)):
			mine[at] = true
	if mine != _on_jobs:
		_on_jobs = mine
		_is_old = true


# The paints that plans of this kind are drawn with just now, for tests.
func paints_of(at: Vector2i) -> Array:
	var what: String = _state.plans[at].what
	return _drawn.keys().filter(func(look): return look[0] == what and not (look[1] is bool and not look[1]) and _drawn[look].multimesh.instance_count > 0).map(
		func(look): return _drawn[look].material_override)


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
		var joins := PieceLook.door_joins(edge, func(at): return _piece_at(at).get("what", ""))
		var other: Variant = Carpentry.other_door(_state, edge)
		var hung := PieceLook.hang(edge, _state.walls[edge].get("way", 0), joins)
		hung.opens = PieceLook.opens_beside(hung, _state.walls.get(PieceLook.beside_hinge(hung), {}).get("what", ""))
		_doors[edge].merge(hung, true)
		_doors[edge].merge({"other": other, "is_heard": other == null or edge < other}, true)
		_doors[edge].hinge.position = _doors[edge].at
		_doors[edge].hinge.mesh = PieceLook.leaf(joins != 0)
