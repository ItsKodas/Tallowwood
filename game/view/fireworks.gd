class_name Fireworks
extends Node3D

# New Year's Eve's fireworks, or a late Christmas's: rockets going up from over by the town and bursting, in chunky sparks. They're far off, so they
# stay put on the screen while the land scrolls by under them, and never cover what's in the middle of it. Each PC makes its own.

signal went_up
signal burst(big: float)

# Seconds between rockets, and near the end, when there's more in the air at once.
const EVERY := 0.8
const EVERY_AT_LAST := 0.34
const LAST_FROM := 0.82
const FLIES := 0.9
const LASTS := 2.1
const SPARKS := 76
# Each spark is drawn this many times, the later ones where it's just been.
const TAIL := 3
const MOST := 9
# How much of the way up the screen, and across it from the middle, they burst.
const HIGH := Vector2(0.42, 0.82)
const ACROSS := 0.85
# Left of this at the top of the screen is where the clock and the guide are.
const CLEAR_OF := -0.4
# From the camera's side of anything on the land.
const TOWARDS_ME := 25.0
const SPARK := 0.2
const COLORS := [[Color("ffd36b"), Color("fff3c4")], [Color("ff6a5a"), Color("ffc0a0")], [Color("6fc3ff"), Color("e0f4ff")],
	[Color("7ee08a"), Color("f4ffd0")], [Color("d79aff"), Color("ffe0ff")], [Color("ffa347"), Color("fff0b0")]]
# How the light of one falls on the land: how strong at first, and how far it reaches.
const LIGHT := 2.6
const REACH := 11.0
# In first person, how far off they are, how high, and how much bigger.
const FAR_OFF := 95.0
const UP := Vector2(26.0, 50.0)
const BIGGER := 6.0

# {at: Vector2 in halves of the screen, age, size, colors, ways, is_gold}
var _shells: Array[Dictionary] = []
var _next := 0.0
var _luck := RandomNumberGenerator.new()
var _sparks := MultiMeshInstance3D.new()
var _half := Vector2.ONE
var _middle := Vector2.ZERO


func _init() -> void:
	_luck.randomize()
	_sparks.multimesh = MultiMesh.new()
	_sparks.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_sparks.multimesh.use_colors = true
	_sparks.multimesh.mesh = Sparks._cube(1.0)
	_sparks.multimesh.instance_count = MOST * SPARKS * TAIL
	_sparks.multimesh.visible_instance_count = 0
	_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sparks.custom_aabb = AABB(Vector3.ONE * -300.0, Vector3.ONE * 600.0)
	add_child(_sparks)


func clear() -> void:
	_shells.clear()
	_next = 0.0
	_sparks.multimesh.visible_instance_count = 0


# Once a frame. gone is how far through they are, from Christmas.fireworks, or -1 once there are no more to go up. middle is the spot in the
# middle of the screen, facing which way the camera looks, and half how much of the land it sees each way.
func step(seconds: float, gone: float, middle: Vector2, facing: Basis, half: Vector2) -> void:
	_half = half
	_middle = middle
	if gone >= 0.0:
		_next -= seconds
		if _next <= 0.0 and _shells.size() < MOST:
			_next = (EVERY_AT_LAST if gone >= LAST_FROM else EVERY) * _luck.randf_range(0.6, 1.4)
			_send_up()
	for one in _shells.duplicate():
		var was: float = one.age
		one.age += seconds
		if was < FLIES and one.age >= FLIES:
			burst.emit(one.size)
		if one.age >= FLIES + LASTS:
			_shells.erase(one)
	if Iso.eyes == null:
		transform = Transform3D(facing, Vector3(middle.x, 0.0, middle.y) + facing.z * TOWARDS_ME)
	else:
		transform = Transform3D(Basis.IDENTITY, Vector3(middle.x, 0.0, middle.y))
	_draw_sparks()


func _send_up() -> void:
	var ways := PackedVector3Array()
	var is_ring := _luck.randf() < 0.22
	for i in SPARKS:
		if is_ring:
			ways.append(Vector3(cos(TAU * i / SPARKS), sin(TAU * i / SPARKS), 0.0))
		else:
			# Evenly over a ball, each a little off.
			var up := 1.0 - 2.0 * (i + 0.5) / SPARKS
			var round_it := i * 2.39996 + _luck.randf() * 0.3
			ways.append(Vector3(cos(round_it) * sqrt(1.0 - up * up), up, sin(round_it) * sqrt(1.0 - up * up)) * _luck.randf_range(0.82, 1.0))
	_shells.append({"at": Vector2(_luck.randf_range(CLEAR_OF, ACROSS), _luck.randf_range(HIGH.x, HIGH.y)), "age": 0.0,
		"size": _luck.randf_range(0.75, 1.2), "colors": COLORS[_luck.randi() % COLORS.size()], "ways": ways, "is_gold": _luck.randf() < 0.25})
	went_up.emit()


# Where one of them is from this node's place, and how big everything about it is.
func _place(one: Dictionary) -> Transform3D:
	if Iso.eyes == null:
		return Transform3D(Basis.IDENTITY, Vector3(one.at.x * _half.x, one.at.y * _half.y, 0.0))
	return Transform3D(Basis.from_scale(Vector3.ONE * BIGGER), Vector3(one.at.x * FAR_OFF * 0.6, lerpf(UP.x, UP.y, inverse_lerp(HIGH.x, HIGH.y, one.at.y)), -FAR_OFF))


func _draw_sparks() -> void:
	var many := _sparks.multimesh
	var n := 0
	for one in _shells:
		var place := _place(one)
		if one.age < FLIES:
			# One spark on its way up, slowing, with a tail under it.
			for back: int in TAIL * 2:
				var part := clampf((one.age - back * 0.035) / FLIES, 0.0, 1.0)
				var under: float = (1.0 - part) * (1.0 - part) * 5.0
				var color := Color("ffe6a0").lerp(Color("c4632b"), back / float(TAIL * 2))
				n = _put(many, n, place * Vector3(sin(part * 9.0) * 0.06, -under, 0.0), SPARK * place.basis.x.x * (1.0 - back * 0.12), color)
			continue
		var age: float = one.age - FLIES
		for way: Vector3 in one.ways:
			for back in TAIL:
				var t := maxf(age - back * 0.055, 0.0)
				# Out fast and then hanging, falling a little more all the time.
				var at: Vector3 = way * (3.2 * one.size * (1.0 - exp(-3.2 * t))) + Vector3.DOWN * (0.5 * t * t * (0.75 if one.is_gold else 0.4))
				var left := clampf(1.0 - t / LASTS, 0.0, 1.0)
				var color: Color = (one.colors[1] as Color).lerp(one.colors[0], clampf(t * 2.5, 0.0, 1.0)).lerp(Color("7a3a2a"), smoothstep(0.55, 1.0, t / LASTS))
				# They wink out one after another, rather than all fading.
				if left <= 0.0 or left < 0.45 and fposmod(way.x * 17.0 + way.y * 31.0, 1.0) > left / 0.45:
					continue
				n = _put(many, n, place * at, SPARK * place.basis.x.x * lerpf(0.55, 1.0, left) * (1.0 - back * 0.25), Color(color, 1.0 - back * 0.3))
	many.visible_instance_count = n


static func _put(many: MultiMesh, n: int, at: Vector3, size: float, color: Color) -> int:
	if n >= many.instance_count:
		return n
	many.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * size), at))
	many.set_instance_color(n, color)
	return n + 1


# The light each burst throws over the land in front of it, as LampList has lights.
func lights() -> Array:
	var out := []
	if not is_visible_in_tree():
		return out
	for one in _shells:
		var left: float = 1.0 - (one.age - FLIES) / 0.9
		if one.age < FLIES or left <= 0.0:
			continue
		var ahead: Vector2 = Iso.right() * (one.at.x * _half.x) + Iso.up() * (one.at.y * _half.y * 0.6)
		out.append({"at": Vector3(_middle.x + ahead.x, 1.2, _middle.y + ahead.y), "reach": REACH, "color": (one.colors[0] as Color) * (LIGHT * one.size * left)})
	return out
