class_name MoveLooks
extends Node3D

# Every planned move, as everyone sees it: the ghosts of its builds where they're going, dotted like a plan in the colour of
# whoever planned it, an outline of its floors and walls there, and a thin line back from where it all is now. See Shifts.
# A move is drawn again, at most once a frame, only when something in it changes, so twenty moves of 400 things each cost
# nothing while they wait.

# A hair off the ground, as a planned build is drawn.
const LIFT := 0.03
# The outline round its floors: a strip just inside the tiles at the edge, just over a floor already there.
const EDGE_THICK := 0.1
const EDGE_HIGH := 0.08
# A low wall where each wall will stand.
const WALL_THICK := 0.12
const WALL_HIGH := 0.3
# The line back to where it is now.
const LINE_THICK := 0.06
const LINE_HIGH := 0.12
# How much of the planner's colour a ghost takes. A planned build is 0.62 of the pale blue.
const GHOST_AMOUNT := 0.75

# {move id: Node3D}
var _drawn := {}
# What was drawn of each move: {move id: {by, colour, ghosts, turns, floors, walls, bounds, line, ids, ats, plan}}.
var _shown := {}
# What's in the moves drawn, so a change to any of it draws its move again: {build id: move id}, {piece place: move id}.
var _of_build := {}
var _of_at := {}
# Where each build in a move stood when it was drawn, so a build change that doesn't move it draws nothing again.
var _stood := {}
# The moves to draw again at the next redraw: {move id: true}, or all of them.
var _old := {}
var _all_old := false


# Everything again, as I join.
func show_all(state: Dictionary) -> void:
	clear()
	_all_old = true
	redraw(state)


func clear() -> void:
	for id in _drawn.keys():
		_forget(id)
	_old.clear()
	_all_old = false


# What changes a planned move's look. Nothing is drawn until redraw().
func heard(change: Dictionary, state: Dictionary) -> void:
	match change.do:
		# Every swing at a move sends it again: only what's in it or where it's going changes its look.
		"move_plan":
			if change.move == null or not _shown.has(change.id) or _plan_of(change.move) != _shown[change.id].plan:
				_old[change.id] = true
		# What was in it is where it went. Its own move_plan takes its look away, but anything of it that another move was
		# drawn with draws that again.
		"moved":
			for one in change.ids:
				if _of_build.has(one):
					_old[_of_build[one]] = true
			for at in change.ats:
				if _of_at.has(at):
					_old[_of_at[at]] = true
		# As a move's made, the host sends its builds and pieces a chunk at a time before the news it's made: drawn then, it
		# would flash twice as far off.
		"build":
			if not change.get("moved", false) and _of_build.has(change.id) and (change.build == null or _stance(change.build) != _stood.get(change.id)):
				_old[_of_build[change.id]] = true
		"piece":
			if not change.get("moved", false) and _of_at.has(change.at):
				_old[_of_at[change.at]] = true
		# A new colour for whoever planned it.
		"person":
			for id in _shown:
				if _shown[id].by == change.name and _colour_of(state, change.name) != _shown[id].colour:
					_old[id] = true


# Draws again the moves something's changed in since last time. Once a frame, from main.
func redraw(state: Dictionary) -> void:
	if _old.is_empty() and not _all_old:
		return
	var moves: Dictionary = state.get("moves", {})
	var ids := _old.duplicate()
	if _all_old:
		for id in _drawn:
			ids[id] = true
		for id in moves:
			ids[id] = true
	_old.clear()
	_all_old = false
	# What rides on what's moving, looked up once, for only the moves drawn again.
	var index := Shifting.riding(state) if not moves.is_empty() else {}
	for id in ids:
		_draw(state, id, _riders_of(state, moves[id], index) if moves.has(id) else [])


func has(id: int) -> bool:
	return _drawn.has(id)


# What's drawn of a move, for tests: {colour, ghosts: [middle], turns: [turn], floors, walls, bounds, line: [from, to]}.
func shown(id: int) -> Dictionary:
	return _shown[id]


# What rides on a move's builds and walls that isn't in it itself, once each.
static func _riders_of(state: Dictionary, move: Dictionary, index: Dictionary) -> Array:
	var seen := {}
	for one in move.ids:
		seen[one] = true
	var out := []
	for one in Shifting.rider_ids(state, move, index):
		if not seen.has(one):
			seen[one] = true
			out.append(one)
	return out


func _forget(id: int) -> void:
	if _drawn.has(id):
		_drawn[id].queue_free()
		remove_child(_drawn[id])
		_drawn.erase(id)
	if _shown.has(id):
		for one in _shown[id].ids:
			_of_build.erase(one)
			_stood.erase(one)
		for at in _shown[id].ats:
			_of_at.erase(at)
		_shown.erase(id)


func _draw(state: Dictionary, id: int, rider_ids: Array) -> void:
	_forget(id)
	var move: Dictionary = state.get("moves", {}).get(id, {})
	if move.is_empty():
		return
	var ends := Shifts.ends_of(state, move)
	# Nothing in it is there any more: the host calls it off.
	if ends.is_empty():
		return
	var colour := _colour_of(state, move.by)
	var node := Node3D.new()
	var ats: Array = move.get("ats", [])
	var shown := {"by": move.by, "colour": colour, "ghosts": [], "turns": [], "floors": 0, "walls": 0, "line": [], "bounds": Rect2(), "ids": [], "ats": ats.duplicate(), "plan": _plan_of(move)}
	_ghosts(state, id, rider_ids, colour, node, shown)
	if Shifting.is_group(move):
		_outline(move, colour, node, shown)
	var from := Plot.middle(ends[0])
	var to := Plot.middle(ends[1])
	shown.line = [from, to]
	if from.distance_to(to) > 0.01:
		var line := Blocks.new()
		var along := to - from
		line.box(Vector3((from.x + to.x) / 2.0, LINE_HIGH, (from.y + to.y) / 2.0), Vector3(along.length(), 0.02, LINE_THICK), Color.WHITE, Basis(Vector3.UP, atan2(-along.y, along.x)))
		node.add_child(_part(line.mesh(null), line_paint(colour)))
	for at in ats:
		_of_at[at] = id
	add_child(node)
	_drawn[id] = node
	_shown[id] = shown


# A ghost of each build where it's going, the same kinds together, so a move of 400 crates is a single draw.
func _ghosts(state: Dictionary, id: int, rider_ids: Array, colour: Color, node: Node3D, shown: Dictionary) -> void:
	var move: Dictionary = state.moves[id]
	var kinds := {}
	for one in move.ids + rider_ids:
		if not state.builds.has(one):
			continue
		var build: Dictionary = state.builds[one]
		var landed := _landed(state, move, one)
		# Moved together, what something stands on goes with it, so it stands as high there as here.
		var high := Tops.high_of(state, build) if Shifting.is_group(move) else Tops.high_of(state, landed)
		kinds.get_or_add(landed.what, []).append(BuildLook.standing_at(landed, high).translated(Vector3.UP * LIFT))
		shown.ghosts.append(Plot.middle_of(landed))
		shown.turns.append(landed.get("turn", 0))
		shown.ids.append(one)
		_of_build[one] = id
		_stood[one] = _stance(build)
	for what: String in kinds:
		var spots: Array = kinds[what]
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = BuildLook.mesh(what, Water.size_of(Session.state.builds[Water.tank_in(Session.state)]) if what == Water.TANK else 0)
		many.instance_count = spots.size()
		for i in spots.size():
			many.set_instance_transform(i, spots[i])
		var ghosts := MultiMeshInstance3D.new()
		ghosts.multimesh = many
		ghosts.material_override = ghost_paint(colour)
		ghosts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(ghosts)


# Where a build in a move goes, as the host will put it.
static func _landed(state: Dictionary, move: Dictionary, id: int) -> Dictionary:
	var build: Dictionary = state.builds[id]
	if Shifting.is_group(move):
		return Shifting.shifted(build, move.off)
	if id == move.ids[0]:
		return Shifting.placed(build, move.to)
	# Riding on the one build that's moving, turned with it.
	var under: Dictionary = state.builds[move.ids[0]]
	return build.merged(Tops.carried(build, under, Shifting.placed(under, move.to)), true)


# Round the outside of the floors where they're going, and a low wall where each wall goes.
func _outline(move: Dictionary, colour: Color, node: Node3D, shown: Dictionary) -> void:
	var off: Vector2i = move.off
	var blocks := Blocks.new()
	var floors := {}
	for at: Vector2i in move.ats:
		if Edges.is_cell(at):
			floors[Edges.cell_of(at) + off] = true
	for cell: Vector2i in floors:
		for side in Plot.SIDES:
			if floors.has(cell + side):
				continue
			var middle := Vector2(cell) + Vector2.ONE * 0.5 + Vector2(side) * (0.5 - EDGE_THICK / 2.0)
			var size := Vector3(1.0, 0.02, EDGE_THICK) if side.y != 0 else Vector3(EDGE_THICK, 0.02, 1.0)
			blocks.box(Vector3(middle.x, EDGE_HIGH, middle.y), size, Color.WHITE)
	var walls := 0
	for at: Vector2i in move.ats:
		if Edges.is_cell(at):
			continue
		var to: Vector2i = at + off * 2
		var middle := Edges.middle(to)
		# An edge with an even x runs along z, between two tiles side by side.
		var size := Vector3(WALL_THICK, WALL_HIGH, 1.0) if to.x & 1 == 0 else Vector3(1.0, WALL_HIGH, WALL_THICK)
		blocks.box(Vector3(middle.x, WALL_HIGH / 2.0, middle.y), size, Color.WHITE)
		walls += 1
	shown.floors = floors.size()
	shown.walls = walls
	if floors.size() + walls > 0:
		var mesh := blocks.mesh(null)
		var box := mesh.get_aabb()
		shown.bounds = Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
		node.add_child(_part(mesh, outline_paint(colour)))


static func _part(mesh: Mesh, paint: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = paint
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return part


# What a move's look is drawn from, of the move itself.
static func _plan_of(move: Dictionary) -> Array:
	return [move.by, move.ids, move.get("ats", []), move.get("off"), move.get("to")]


static func _colour_of(state: Dictionary, name: String) -> Color:
	return Folks.colour_of(state.get("people", {}).get(name, {}))


# Enough to tell whether a build's been moved or turned, or is something else now.
static func _stance(build: Dictionary) -> Array:
	return ["what", "cell", "turn", "at", "angle", "on", "ledge"].map(func(field): return build.get(field))


# A planned build's paint, in someone's colour.
static func ghost_paint(colour: Color) -> ShaderMaterial:
	return Blocks.keep("move ghost %s" % colour.to_html(), func():
		var out := ShaderMaterial.new()
		out.shader = preload("res://view/plan.gdshader")
		out.set_shader_parameter("tint", colour)
		out.set_shader_parameter("amount", GHOST_AMOUNT)
		return out)


# Dotted like a plan, all in someone's colour.
static func outline_paint(colour: Color) -> ShaderMaterial:
	return Blocks.keep("move outline %s" % colour.to_html(), func():
		var out := ShaderMaterial.new()
		out.shader = preload("res://view/plan.gdshader")
		out.set_shader_parameter("tint", colour)
		out.set_shader_parameter("amount", 1.0)
		return out)


# Every move ghost's and outline's paint made so far, for the cut-away indoors. See Blocks.cut_away.
static func paints() -> Array:
	var out := []
	for name: String in Blocks.kept:
		if name.begins_with("move ghost ") or name.begins_with("move outline "):
			out.append(Blocks.kept[name])
	return out


static func line_paint(colour: Color) -> StandardMaterial3D:
	return Blocks.keep("move line %s" % colour.to_html(), func():
		var out := StandardMaterial3D.new()
		out.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		out.albedo_color = colour
		return out)
