class_name DigLook
extends Node3D

# Digging, seen and heard in the mine's own cells: the corners round the tile I mean, which close up to a square the nearer it is to
# giving way, chips and dust off a swing, rock coming down as a tile goes, and breaking into somewhere old. HillLook has the rock
# itself, and how cracked it is.

const CHIPS := {Hill.ROCK: Color("a08a86"), Hill.CRUMBLY: Color("c79a68"), Hill.HARD: Color("6a6a7c"), Hill.FALLEN: Color("a89180")}
const DUST := {Hill.ROCK: Color("8d7f7d"), Hill.CRUMBLY: Color("b08c66"), Hill.HARD: Color("6a6a7c"), Hill.FALLEN: Color("a08d7c")}
# Off a rock that a pickaxe only bounced off.
const SPARK := Color("ffd27a")
# Out of somewhere shut up for years, paler than any off the rock.
const HOLLOW_DUST := Color("cfc4b4")
# As high as a pickaxe lands.
const LANDS_AT := 0.85
const MARK := Hands.MARK
# How far off the wall what's marked on it stands.
const MARK_OFF := 0.2
# How long each arm of a corner is on a tile nobody's hit, and on one that's about to go, when they all but meet.
const ARMS := Vector2(0.2, 0.46)
# How much nearer the camera the corners are drawn, in tiles, so I'm never in front of them, digging straight up the screen.
const MARK_OVER := 3.0
# Off rock with somewhere hollow behind it, grit keeps running down the wall after a swing. It's from this high at most, for this long in
# seconds, from as far off as it's heard to right beside it, and in up to this many streams.
const RUNS_FOR := Vector2(0.9, 3.2)
const RUNS_FROM := 1.25
const STREAMS := 3

var _hill: HillLook
var _mark := MeshInstance3D.new()
# {how far through a tile is: the corners for it}
var _corners := {}
# {tile: its streams of grit}
var _running := {}


func _init(hill: HillLook) -> void:
	_hill = hill
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://view/mine/mark.gdshader")
	paint.set_shader_parameter("over", MARK_OVER)
	_mark.material_override = paint
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mark.visible = false
	add_child(_mark)


# The corners for a tile this far through, from 0 to 1.
func _corners_at(through: float) -> Mesh:
	if not _corners.has(through):
		var blocks := Blocks.new()
		var arm := lerpf(ARMS.x, ARMS.y, through)
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				blocks.box(Vector3(x * (0.5 - arm / 2.0), 0.0, z * 0.48), Vector3(arm, 0.03, 0.05), Color.WHITE)
				blocks.box(Vector3(x * 0.48, 0.0, z * (0.5 - arm / 2.0)), Vector3(0.05, 0.03, arm), Color.WHITE)
		_corners[through] = blocks.mesh()
	return _corners[through]


# Marks the tile I mean, on the side I'd hit it from, or on the floor for a lantern to stand on, or nothing. what is as DigHands.meant.
func show_mark(what: Dictionary, is_off := false) -> void:
	_mark.visible = not what.is_empty()
	_hill.mean(what.get("cell", Mine.NOWHERE))
	if what.is_empty():
		return
	(_mark.material_override as ShaderMaterial).set_shader_parameter("paint", Hands.MARK_OFF if is_off else MARK)
	var hits: int = Session.state.mine.hits.get(what.cell, 0)
	_mark.mesh = _corners_at(float(hits) / Hill.SWINGS.get(Mine.kind(what.cell), 1))
	var middle := Vector2(what.cell) + Vector2.ONE * 0.5
	var high := _hill.high_at(what.cell) if Mine.is_rock(what.cell) else 0.0
	if high < LANDS_AT:
		_mark.transform = Transform3D(Basis.IDENTITY, Vector3(middle.x, high + 0.03, middle.y))
		return
	# On the wall itself, standing up.
	var out := Vector2(what.side)
	var at := middle + out * (0.5 + MARK_OFF + _spills(what.cell))
	var up := Vector3(out.x, 0.0, out.y)
	_mark.transform = Transform3D(Basis(Vector3.UP.cross(up), up, Vector3.UP), Vector3(at.x, LANDS_AT, at.y))


# A swing's landed on a tile from this side.
func hit(cell: Vector2i, side: Vector2i, kind: int, hits: int) -> void:
	if not is_visible_in_tree():
		return
	_hill.jolt(cell)
	var at := _face(cell, side)
	_burst(Sparks.chips(CHIPS.get(kind, CHIPS[Hill.ROCK])), at)
	_burst(Sparks.dust(DUST.get(kind, DUST[Hill.ROCK]), 5, 0.18), at)
	var spot := Vector2(at.x, at.z)
	# It rings lower as it goes, and duller in crumbly rock. A friend's swing can be heard the moment after the tile's gone, when there's no saying how
	# many it took.
	Sounds.hear_at("pick", spot, 0.85, (0.88 if kind == Hill.CRUMBLY else 1.04) - 0.15 * minf(float(hits) / Hill.SWINGS.get(kind, 5), 1.0))
	if kind == Hill.CRUMBLY:
		Sounds.hear_at("crumble", spot, 0.22, 1.5)
	# Near somewhere hollow it sounds it, and grit runs down out of the cracks, more and for longer the nearer it is.
	var near := Mine.hollow_near(cell)
	if near > 0.0:
		Sounds.hear_at("hollow", spot, lerpf(0.3, 0.95, near), lerpf(0.95, 0.7, near))
		_run(cell, side, near)


# Grit running down a tile's side. Hit again, what's running stops as the next lot starts.
func _run(cell: Vector2i, side: Vector2i, near: float) -> void:
	_stop_running(cell)
	var out := Vector2(side)
	var along := Vector2(-out.y, out.x)
	var many := maxi(roundi(STREAMS * near), 1)
	var streams := []
	for i in many:
		# To either side of whoever's in front of it.
		var over: float = [0.34, -0.34, 0.12][i]
		var at := Vector2(cell) + Vector2.ONE * 0.5 + out * 0.72 + along * over
		var stream := Sparks.trickle(HOLLOW_DUST)
		stream.position = Vector3(at.x, minf(RUNS_FROM, _hill.high_at(cell)), at.y)
		add_child(stream)
		stream.emitting = true
		streams.append(stream)
	_running[cell] = streams
	var stops := create_tween()
	stops.tween_interval(lerpf(RUNS_FOR.x, RUNS_FOR.y, near))
	stops.tween_callback(func() -> void:
		if _running.get(cell) == streams:
			_stop_running(cell))


# What's falling already still lands.
func _stop_running(cell: Vector2i) -> void:
	for stream: CPUParticles3D in _running.get(cell, []):
		stream.emitting = false
		var lands := stream.create_tween()
		lands.tween_interval(stream.lifetime)
		lands.tween_callback(stream.queue_free)
	_running.erase(cell)


# Nothing came off it but a spark or two: rock that's too hard.
func clang(cell: Vector2i, side: Vector2i) -> void:
	var at := _face(cell, side)
	_burst(Sparks.chips(SPARK), at)
	_burst(Sparks.dust(DUST[Hill.HARD], 3, 0.1), at)
	Sounds.hear_at("wedge", Vector2(at.x, at.z), 0.5, 0.7)


# A tile's given way.
func dug(cell: Vector2i, kind: int, breaks_in: int) -> void:
	if not is_visible_in_tree():
		return
	_stop_running(cell)
	var middle := Vector3(cell.x + 0.5, 0.0, cell.y + 0.5)
	var spot := Vector2(middle.x, middle.z)
	_burst(Sparks.rubble(CHIPS.get(kind, CHIPS[Hill.ROCK]), 40 if kind == Hill.FALLEN else 16), middle + Vector3.UP * 0.8)
	if kind == Hill.FALLEN:
		_burst(Sparks.dust(DUST[kind], 26, 0.7), middle + Vector3.UP * 0.6)
		Sounds.hear_at("split", spot, 1.0, 0.7)
		Sounds.hear_at("crumble", spot, 1.2, 0.6)
	_burst(Sparks.dust(DUST.get(kind, DUST[Hill.ROCK]), 14, 0.42), middle + Vector3.UP * 0.25)
	Sounds.hear_at("crumble", spot, 1.0, 1.15 if kind == Hill.CRUMBLY else 0.95)
	if breaks_in > 0:
		broke_into(spot)


# There was somewhere hollow past what's just gone.
func broke_into(spot: Vector2) -> void:
	var middle := Vector3(spot.x, 0.0, spot.y)
	# The rest of the wall goes with a groan, and the air in there comes out with it.
	Sounds.hear_at("groan", spot, 1.0, 0.7)
	Sounds.hear_at("crumble", spot, 1.2, 0.6)
	for way: Vector2i in Plot.SIDES:
		var beside := Vector3(way.x, 0.0, way.y) * 0.7
		_burst(Sparks.rubble(CHIPS[Hill.ROCK], 10), middle + beside + Vector3.UP * 1.1)
		_burst(Sparks.dust(DUST[Hill.ROCK], 12, 0.6), middle + beside + Vector3.UP * 0.3)


# How much further out than the edge of its tile the front of one is.
static func _spills(cell: Vector2i) -> float:
	return FallenLook.OUT if Mine.is_fallen(cell) else 0.0


# Where a swing lands on a tile: on its side, or on the top of one that's cut low.
func _face(cell: Vector2i, side: Vector2i) -> Vector3:
	var middle := Vector2(cell) + Vector2.ONE * 0.5 + Vector2(side) * (0.55 + _spills(cell))
	return Vector3(middle.x, minf(LANDS_AT, _hill.high_at(cell) + 0.1), middle.y)


# Which side of a tile somebody's at, of the ones that are open.
static func side_from(cell: Vector2i, spot: Vector2) -> Vector2i:
	var best := Vector2i.DOWN
	var least := INF
	for way: Vector2i in Plot.SIDES:
		var far := (Vector2(cell + way) + Vector2.ONE * 0.5).distance_to(spot)
		if Mine.is_floor(cell + way) and far < least:
			least = far
			best = way
	return best


func _burst(out: CPUParticles3D, at: Vector3) -> void:
	out.position = at
	add_child(out)
	out.finished.connect(out.queue_free)
	out.emitting = true
