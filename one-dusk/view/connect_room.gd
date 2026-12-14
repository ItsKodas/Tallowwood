class_name ConnectRoom
extends Node3D

# A plain floor, seen at an angle, with a colored box for everyone in Session.looks.

const FLOOR := Vector2(Tuning.GRID_WIDTH, Tuning.GRID_HEIGHT)
const EDGE := 0.6
const WALK_SPEED := 5.0
const TURN_SPEED := 12.0
# If the window freezes with a key held, carry on from there instead of leaping across the floor.
const LONGEST_STEP := 0.1
const FACING_CAMERA := PI / 2.0
const FLOOR_COLORS := [Color("574a66"), Color("61536f")]
const ELBOW_ROOM := 1.5
# How long to wait to hear where the others are before picking a spot.
const LOOK_AROUND_SECONDS := 1.0
const WARM_UP_FRAMES := 4
const START_SPOTS := [
	Vector2(12.0, 8.0), Vector2(9.0, 8.0), Vector2(15.0, 8.0), Vector2(12.0, 5.0), Vector2(12.0, 11.0), Vector2(9.0, 11.0),
]

var _boxes := {}
var _walks := {}
var _spot := Vector2.ZERO
var _facing := 0.0
var _looking_around := 0.0


func _init() -> void:
	add_child(_floor())
	add_child(_sun())
	add_child(_daylight())
	add_child(_camera())


# Some graphics drivers take seconds to draw the room for the first time. Doing it early, with something over
# the top, means nobody freezes while joining.
func warm_up() -> void:
	var someone := PersonBox.new("Someone")
	someone.stand_at(FLOOR / 2.0, FACING_CAMERA)
	add_child(someone)
	show()
	for i in WARM_UP_FRAMES:
		await get_tree().process_frame
	# Hidden, not removed, because Godot throws the work away once nothing uses it.
	someone.hide()
	hide()


# My box goes where Session says, which is the old place for someone coming back.
func enter(spot: Vector2, facing: float) -> void:
	for player in _boxes.keys():
		_remove(player)
	_spot = spot
	_facing = facing
	_looking_around = LOOK_AROUND_SECONDS if spot == Session.START_PLACE.position else 0.0


func show_people(looks: Dictionary) -> void:
	for player in _boxes.keys():
		if not looks.has(player):
			_remove(player)
	for player in looks:
		if not _boxes.has(player):
			_boxes[player] = PersonBox.new(player)
			_walks[player] = SmoothWalk.new()
			add_child(_boxes[player])
		_boxes[player].wear(looks[player].color)


# The first spot with nobody on it.
static func free_spot(others: Array) -> Vector2:
	for spot in START_SPOTS:
		if others.all(func(other): return spot.distance_to(other) >= ELBOW_ROOM):
			return spot
	return START_SPOTS[0]


# Session can mention me, or someone whose look hasn't arrived, if a message was lost while joining.
func hear(player: String, spot: Vector2, facing: float, _busy := "", _ticket := 0) -> void:
	if player != Session.me and _walks.has(player):
		_walks[player].hear(_now(), spot, facing)


func _process(delta: float) -> void:
	if not _boxes.has(Session.me):
		return
	for player in _walks:
		if _walks[player].is_known():
			var drawn: Dictionary = _walks[player].step(_now(), delta)
			_boxes[player].stand_at(drawn.position, drawn.facing)
	if _looking_around > 0.0:
		_look_around(delta)
		return
	_walk(minf(delta, LONGEST_STEP))
	Session.move(_spot, _facing)
	_boxes[Session.me].stand_at(_spot, _facing)


func _look_around(delta: float) -> void:
	var others := _boxes.keys().filter(func(player): return player != Session.me)
	_looking_around -= delta
	if others.all(func(player): return _walks[player].is_known()):
		_looking_around = 0.0
	if _looking_around <= 0.0:
		_spot = free_spot(others.map(func(player): return Vector2(_boxes[player].position.x, _boxes[player].position.z)))
		_facing = FACING_CAMERA


func _walk(delta: float) -> void:
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if direction == Vector2.ZERO:
		return
	_spot = (_spot + direction * WALK_SPEED * delta).clamp(Vector2.ONE * EDGE, FLOOR - Vector2.ONE * EDGE)
	_facing = lerp_angle(_facing, direction.angle(), 1.0 - exp(-TURN_SPEED * delta))


func _remove(player: String) -> void:
	_boxes[player].queue_free()
	_boxes.erase(player)
	_walks.erase(player)


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


# Squares, so you can see how far people move.
func _floor() -> MeshInstance3D:
	var squares := Image.create_empty(int(FLOOR.x), int(FLOOR.y), false, Image.FORMAT_RGB8)
	for x in squares.get_width():
		for y in squares.get_height():
			squares.set_pixel(x, y, FLOOR_COLORS[(x + y) % 2])
	var material := StandardMaterial3D.new()
	material.albedo_texture = ImageTexture.create_from_image(squares)
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var mesh := PlaneMesh.new()
	mesh.size = FLOOR
	mesh.material = material
	var out := MeshInstance3D.new()
	out.mesh = mesh
	out.position = Vector3(FLOOR.x / 2.0, 0.0, FLOOR.y / 2.0)
	return out


func _sun() -> DirectionalLight3D:
	var out := DirectionalLight3D.new()
	out.rotation_degrees = Vector3(-55.0, 35.0, 0.0)
	out.light_color = Color("ffe2bd")
	out.light_energy = 0.75
	out.shadow_enabled = true
	return out


func _daylight() -> WorldEnvironment:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = PlainLook.DUSK
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("cfc4e8")
	environment.ambient_light_energy = 0.45
	var out := WorldEnvironment.new()
	out.environment = environment
	return out


# Looks straight at the floor, with the picture shifted left to keep it clear of the panel.
func _camera() -> Camera3D:
	var out := Camera3D.new()
	out.set_frustum(0.72, Vector2(0.17, 0.0), 1.0, 100.0)
	out.position = Vector3(FLOOR.x / 2.0, 24.0, 31.0)
	out.rotation_degrees = Vector3(-46.0, 0.0, 0.0)
	return out
