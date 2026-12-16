class_name TitleRoad
extends SubViewport

# The highway along the bottom of the title screen, with everyone driving home, and the railway behind it. Traffic keeps left, so the near lane
# goes left across the screen. The world slides past the camera, as if we're driving along beside it. There's no
# perspective, so everything on the ground moves by the same whole number of small pixels and the grass doesn't flicker.

const LANES := [0.95, 2.65]
const NEAR_LANE := 0
# How fast the ground goes by, and how fast each lane does on top of or against that.
const OUR_SPEED := 1.3
const SPEEDS := [4.6, 2.9]
const TILT := 0.38
const AWAY := 13.0
# How many units of the map the picture is from top to bottom.
const HIGH := 5.81
const LOOKS_AT := Vector3(0.0, 1.05, 0.5)
const GROUND := Rect2(-60.0, -5.0, 120.0, 11.0)
# The roadside starts again after this far.
const STRETCH := 24.0
# So the paint on the road never jumps. A whole number of stretches and dashes.
const ROUND_AGAIN := 2400.0
const WIRE := 1.98
const MAST := Color("5b5666")
# As they look in this light, because blades this thin only ever catch it by accident.
const TUFTS := [Color("4b6147"), Color("2c6b4d"), Color("6d7c50"), Color("32483f")]

var traffic := TitleTraffic.new(SPEEDS)
var trains := TitleTrains.new()
var gone := 0.0

var _ground := ShaderMaterial.new()
var _roadside := Node3D.new()
var _camera := Camera3D.new()
var _vehicles := {}
var _lamps := 0.0


func _init(light: Dictionary) -> void:
	own_world_3d = true
	transparent_bg = true
	positional_shadow_atlas_size = 0
	render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_lamps = light.lamps
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = HIGH
	_camera.far = 60.0
	_camera.basis = Basis.looking_at(Vector3(0.0, -sin(TILT), cos(TILT)))
	_camera.position = LOOKS_AT + _camera.basis.z * AWAY
	add_child(_camera)
	TitleLight.add_to(self, light, Vector3(-0.75, 0.42, 0.5), Vector3(0.3, -0.5, 1.0), 2.1)
	_add_ground()
	_add_roadside()
	_add_wires()
	add_child(trains)


func show_size(cells: Vector2i) -> void:
	size = cells
	if traffic.lanes[NEAR_LANE].is_empty():
		traffic.fill(width())
	step(0.0)


func parts() -> Array:
	return get_children().filter(func(part): return part is VisualInstance3D or part is VehicleLook or part in [_roadside, trains])


# How much of the road is showing.
func width() -> float:
	return HIGH * size.x / size.y


# How many small pixels a unit of the map is.
func each_unit() -> float:
	return size.y / HIGH


func step(seconds: float) -> void:
	gone = fposmod(gone + OUR_SPEED * seconds, ROUND_AGAIN)
	var snapped_gone := snappedf(gone, 1.0 / each_unit())
	_ground.set_shader_parameter("gone", snapped_gone)
	_roadside.position.x = fposmod(snapped_gone, STRETCH)
	trains.step(seconds, width(), each_unit())
	traffic.step(seconds, width())
	var seen := {}
	for lane in traffic.lanes.size():
		for vehicle in traffic.lanes[lane]:
			seen[vehicle.number] = true
			if not _vehicles.has(vehicle.number):
				_vehicles[vehicle.number] = _make(vehicle, lane)
			var across := snappedf(vehicle.at - width() / 2.0, 1.0 / each_unit())
			_vehicles[vehicle.number].position.x = across if lane == NEAR_LANE else -across
	for number in _vehicles.keys():
		if not seen.has(number):
			_vehicles[number].queue_free()
			_vehicles.erase(number)


# Everyone shows the side with the windows on it. The far lane is the same thing in a mirror.
func _make(vehicle: Dictionary, lane: int) -> VehicleLook:
	var out := VehicleLook.new({"id": vehicle.id, "kind": vehicle.kind, "col": false, "loose": false})
	out.show_loose(false)
	out.shine(_lamps)
	out.position.z = LANES[lane]
	out.scale.x = 1.0 if lane == NEAR_LANE else -1.0
	add_child(out)
	return out


# What the commuter trains run on.
func _add_wires() -> void:
	var wires := Blocks.new()
	for high in [WIRE, WIRE + 0.2]:
		wires.box(Vector3(0.0, high, TitleTrains.TRACK), Vector3(GROUND.size.x, 0.035, 0.035), MAST)
	var node := wires.node(Blocks.fine())
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _add_ground() -> void:
	_ground.shader = preload("res://view/title/title_road.gdshader")
	var colors := {"tar": "55505c", "paint": "fbf3e2", "gravel": "8c7d68", "grass": "3f8050", "dry_grass": "7fa05a", "sleeper": "5a4440", "rail": "c0b3b4"}
	_ground.set_shader_parameter("track", TitleTrains.TRACK)
	for part in colors:
		_ground.set_shader_parameter(part, Color(colors[part]))
	var plane := PlaneMesh.new()
	plane.size = GROUND.size
	plane.material = _ground
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = Vector3(GROUND.get_center().x, 0.0, GROUND.get_center().y)
	add_child(node)


# Grass along both verges and guide posts with reflectors, in a stretch that's repeated.
func _add_roadside() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = 1
	var grass := Blocks.new()
	for i in 190:
		_tuft(grass, Vector3(STRETCH * i / 190.0, 0.0, GROUND.end.y - luck.randf_range(0.0, 0.5)), luck, 1.0)
	for i in 70:
		_tuft(grass, Vector3(luck.randf() * STRETCH, 0.0, luck.randf_range(3.85, 4.25)), luck, 0.8)
	# Thick in front of the railway, so only the tops of the wheels show.
	for i in 420:
		_tuft(grass, Vector3(STRETCH * i / 420.0, 0.0, luck.randf_range(4.15, 4.5)), luck, 1.05)
	for i in 60:
		_tuft(grass, Vector3(luck.randf() * STRETCH, 0.0, luck.randf_range(-3.2, -0.7)), luck, 0.7)
	var posts := Blocks.new()
	for i in 4:
		for z in [-0.45, 4.1]:
			var foot := Vector3(STRETCH * (i + 0.5) / 4.0, 0.0, z)
			posts.box(foot + Vector3.UP * 0.32, Vector3(0.1, 0.64, 0.1), Paint.POST)
			# They face the drivers, so from here there's only the edge of each.
			# Red on their left and white on their right, whichever way they're going.
			for x in [-0.06, 0.06]:
				posts.box(foot + Vector3(x, 0.52, 0.0), Vector3(0.04, 0.13, 0.09), Blocks.lamp(Color("d94a3d") if (x < 0.0) == (z < 0.0) else Color("fbf3e2")))
	for i in 3:
		var foot := Vector3(STRETCH * (i + 0.2) / 3.0, 0.0, TitleTrains.TRACK + 0.62)
		posts.box(foot + Vector3.UP * 1.1, Vector3(0.1, 2.2, 0.1), MAST)
		for high in [WIRE + 0.04, WIRE + 0.24]:
			posts.box(foot + Vector3(0.0, high, -0.34), Vector3(0.06, 0.05, 0.66), MAST)
	var meshes := [grass.mesh(Blocks.bright()), posts.mesh()]
	for i in range(-3, 3):
		for mesh in meshes:
			var node := MeshInstance3D.new()
			node.mesh = mesh
			node.position.x = i * STRETCH
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_roadside.add_child(node)
	add_child(_roadside)


static func _tuft(blocks: Blocks, spot: Vector3, luck: RandomNumberGenerator, size: float) -> void:
	var color: Color = TUFTS[luck.randi() % TUFTS.size()]
	for i in 3:
		var lean := Basis(Vector3(luck.randf() - 0.5, 0.0, luck.randf() - 0.5).normalized(), 0.45)
		blocks.tube(spot + Vector3(luck.randf() * 0.2, 0.0, luck.randf() * 0.2), luck.randf_range(0.2, 0.5) * size, 0.09, 0.01, color, 3, lean)
