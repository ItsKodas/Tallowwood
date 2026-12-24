class_name VehicleLook
extends Node3D

# A semi, a delivery truck, a water truck, an ambulance, a ute, a caravan or an ordinary car, facing along the road, with the middle of its
# length at 0. What's towed is on its own, so it can swing round behind.

const WATER_TANK := Color("5b8fc4")
# From bumper to bumper, where its wheels turn round, and for what tows, where the hitch and the middle of the trailer's
# wheels are. All along x.
const LONG := {"car": 1.9, "ute": 2.0, "caravan": 4.0, "semi": 5.0, "truck": 3.0, "ambulance": 2.5, "tanker": 3.0}
const FRONT_WHEELS := {"car": 0.58, "ute": 0.62, "caravan": 1.62, "semi": 2.14, "truck": 1.02, "ambulance": 0.8, "tanker": 1.02}
const BACK_WHEELS := {"car": -0.58, "ute": -0.62, "caravan": 0.38, "semi": 0.84, "truck": -0.86, "ambulance": -0.74, "tanker": -0.86}
const HITCH := {"caravan": 0.0, "semi": 0.84}
const TRAILER_WHEELS := {"caravan": -1.14, "semi": -1.86}

# For what tows: where the back of the front half is, and where the back of the trailer is from its hitch.
const TOWS_FROM := {"caravan": 0.0, "semi": 0.7}
const TRAILER_BACK := {"caravan": -1.99, "semi": -3.35}

const TYRE := Color("2f2530")
const GLASS := Color("6a92bf")
const SIREN_RED := Color("d8402f")
const CHROME := Color("cbe0dc")
const HEADLIGHT := Color("fff3c4")
const CABS := [Color("c4432b"), Color("48669f"), Color("f2d0a2"), Color("b45f28"), Color("6d7c50"), Color("83929a")]
# What people call them, in the same order.
const CAB_NAMES := ["red", "blue", "cream", "orange", "green", "grey"]
const COLS_CAB := Color("2c6b4d")
const COLS_STRIPE := Color("f4c94f")
const CURTAIN := [Color("ded0bb"), Color("96bcd0"), Color("c06c43")]
const FLASHES: Array[Color] = [Color("ff3b30"), Color("3d6bff")]
const BEAM_LENGTH := 4.5
# The 4WD's, after the owner's own: silver paint, tinted windows, black plastic bull bar, steps and mud flaps, amber and
# white driving lights, and tall red tail lights.
const SILVER := Color("a9b2b9")
const TINT := Color("47536d")
# The windscreen catches more of the sky, so it isn't lost against the black bull bar.
const WINDSCREEN := Color("5d6b88")
const PLASTIC := Color("4a4552")
const AMBER := Color("f5a03a")
const TAIL := Color("d94a3d")
const STEP := Color("8f979b")

var kind: String
# What it's towing, which turns round the hitch, or null.
var trailer: Node3D

var _body: MeshInstance3D
var _beam: MeshInstance3D
var _light := SpotLight3D.new()
var _board: MeshInstance3D
var _time := 0.0
var _flashers: Array[MeshInstance3D] = []
# Every wheel, as [blocks it was drawn with, how far along, radius], and then the turning wheels themselves.
var _wheel_spots := []
var _turning: Array[MeshInstance3D] = []
# How far it's rolled, and where it was, so the wheels turn as it goes.
var _rolled := 0.0
var _was: Variant = null
var _flash: OmniLight3D
# The hub every one of its wheels has, if it's always the same one, as it is for a 4WD.
var _hub := ""


func _init(vehicle: Dictionary) -> void:
	kind = vehicle.kind
	var length: float = LONG[kind]
	var cab: Color = COLS_CAB if vehicle.col else CABS[vehicle.id % CABS.size()]
	var blocks := Blocks.new()
	var towed := Blocks.new()
	match kind:
		"semi":
			_prime_mover(blocks, cab, vehicle.col)
			_semi_trailer(towed, CURTAIN[vehicle.id % CURTAIN.size()])
		"ute":
			_ute(blocks, 0.0, cab, vehicle.id % 2 == 0)
		"caravan":
			_ute(blocks, 1.0, cab, false)
			_caravan(towed, cab)
		"car":
			if is_four_wd(vehicle):
				_four_wd(blocks, four_wd_paint(vehicle.id))
			else:
				_car(blocks, cab)
		"truck":
			_truck(blocks)
		"tanker":
			_tanker(blocks)
		"ambulance":
			_ambulance(blocks)
			_add_flashers()
	_body = blocks.node()
	add_child(_body)
	if HITCH.has(kind):
		trailer = towed.node()
		trailer.position.x = HITCH[kind]
		add_child(trailer)
	for spot in _wheel_spots:
		var wheel := MeshInstance3D.new()
		wheel.mesh = wheel_mesh(spot[2], _hub if _hub != "" else HUBS[(vehicle.id * 7 + _kind_number()) % HUBS.size()])
		wheel.set_meta("from", fposmod(vehicle.id * 2.3 + _turning.size() * 1.7, TAU))
		wheel.position = Vector3(spot[1], spot[2], 0.0)
		wheel.set_meta("radius", spot[2])
		(_body if spot[0] == blocks else trailer).add_child(wheel)
		_turning.append(wheel)
	_board = _loose_board().node()
	_board.position = Vector3(-length / 2.0 + 0.35, 0.62 if kind != "semi" else 0.55, -0.5)
	add_child(_board)
	_beam = _headlight_beam()
	_beam.position.x = length / 2.0
	add_child(_beam)
	_light.position = Vector3(length / 2.0, 0.6, 0.0)
	_light.rotation = Vector3(-0.12, -PI / 2.0, 0.0)
	_light.spot_range = 7.0
	_light.spot_angle = 32.0
	_light.light_color = HEADLIGHT
	add_child(_light)


# Everything solid that it's made of.
func shapes() -> Array:
	return [_body] if trailer == null else [_body, trailer]


func show_loose(is_loose: bool) -> void:
	_board.visible = is_loose


# How bright the headlights are, from 0 to 1. Every beam shares a material, so any that are on are equally bright.
func shine(brightness: float) -> void:
	var is_on := brightness > 0.02
	_light.visible = is_on
	_beam.visible = is_on
	if is_on:
		_light.light_energy = brightness * 5.0
		(_beam.material_override as StandardMaterial3D).albedo_color = Color.WHITE * brightness


func _process(delta: float) -> void:
	_roll()
	if not _flashers.is_empty():
		_time += delta
		# Two quick ones on one side and then two on the other.
		var beat := fposmod(_time * 2.2, 2.0)
		var side := int(beat)
		for i in 2:
			_flashers[i].visible = side == i and fposmod(beat, 0.5) < 0.36
		_flash.light_color = FLASHES[side]
		_flash.visible = _flashers[side].visible
	if _board.visible:
		_time += delta
		_board.rotation.x = -0.35 + sin(_time * 3.0) * 0.12


func _prime_mover(blocks: Blocks, cab: Color, is_col: bool) -> void:
	_wheels(blocks, [FRONT_WHEELS.semi, 1.02, 0.66], 0.21)
	blocks.box(Vector3(1.45, 0.38, 0.0), Vector3(1.96, 0.14, 0.5), TYRE.lightened(0.15))
	# The cab with its sleeper behind, and a long bonnet.
	blocks.box(Vector3(1.5, 0.94, 0.0), Vector3(0.74, 1.06, 0.84), cab)
	blocks.box(Vector3(2.16, 0.68, 0.0), Vector3(0.6, 0.52, 0.62), cab)
	for z in [-0.36, 0.36]:
		blocks.box(Vector3(2.14, 0.5, z), Vector3(0.54, 0.16, 0.16), cab.darkened(0.12))
	blocks.box(Vector3(1.88, 1.16, 0.0), Vector3(0.04, 0.34, 0.72), GLASS)
	blocks.box(Vector3(1.68, 1.16, -0.43), Vector3(0.3, 0.32, 0.03), GLASS)
	blocks.box(Vector3(1.9, 1.38, 0.0), Vector3(0.14, 0.05, 0.8), cab.darkened(0.15))
	blocks.box(Vector3(1.46, 1.52, 0.0), Vector3(0.6, 0.14, 0.78), cab.lightened(0.15))
	for z in [-0.47, 0.47]:
		blocks.box(Vector3(1.6, 0.36, z * 0.86), Vector3(0.4, 0.2, 0.12), CHROME)
	for z in [-0.38, 0.38]:
		blocks.box(Vector3(1.1, 1.14, z), Vector3(0.09, 1.3, 0.09), CHROME)
	_front(blocks, 2.46, 0.62, 0.68)
	if is_col:
		blocks.box(Vector3(1.5, 0.82, -0.43), Vector3(0.74, 0.1, 0.03), COLS_STRIPE)
		blocks.box(Vector3(2.16, 0.82, -0.32), Vector3(0.6, 0.1, 0.03), COLS_STRIPE)
		blocks.box(Vector3(1.5, 1.64, 0.0), Vector3(0.1, 0.14, 0.7), COLS_STRIPE)
		blocks.tube(Vector3(1.4, 1.5, -0.3), 1.0, 0.025, 0.02, Paint.POST, 4)


# Brings whatever was ordered. A pale box with a yellow stripe, so nobody takes it for a customer.
func _truck(blocks: Blocks) -> void:
	_wheels(blocks, [FRONT_WHEELS.truck, BACK_WHEELS.truck], 0.2)
	blocks.box(Vector3(0.0, 0.34, 0.0), Vector3(2.9, 0.12, 0.7), TYRE.lightened(0.15))
	blocks.box(Vector3(1.06, 0.66, 0.0), Vector3(0.82, 0.56, 0.82), COLS_STRIPE)
	blocks.box(Vector3(0.98, 1.06, 0.0), Vector3(0.64, 0.3, 0.76), GLASS)
	for x in [0.68, 1.02]:
		blocks.box(Vector3(x, 1.06, 0.0), Vector3(0.07, 0.31, 0.8), COLS_STRIPE)
	blocks.box(Vector3(0.96, 1.24, 0.0), Vector3(0.68, 0.08, 0.8), COLS_STRIPE.lightened(0.2))
	blocks.box(Vector3(-0.48, 1.02, 0.0), Vector3(2.0, 1.24, 0.9), Paint.POST)
	blocks.box(Vector3(-0.48, 0.8, 0.0), Vector3(2.02, 0.2, 0.93), COLS_STRIPE)
	blocks.box(Vector3(-0.48, 1.66, 0.0), Vector3(1.94, 0.05, 0.84), Paint.POST.darkened(0.08))
	# A brown parcel painted on the side.
	for z in [-0.46, 0.46]:
		blocks.box(Vector3(-0.48, 1.26, z), Vector3(0.42, 0.34, 0.02), Paint.SLATS)
		blocks.box(Vector3(-0.48, 1.26, z * 1.02), Vector3(0.07, 0.34, 0.02), Paint.CHINA)
	blocks.box(Vector3(-1.49, 0.5, 0.0), Vector3(0.03, 0.1, 0.8), Blocks.lamp(TAIL))
	_front(blocks, 1.48, 0.56, 0.68)


# The water carter's: a round blue tank with a drop painted on it, and a coil of hose behind the cab.
func _tanker(blocks: Blocks) -> void:
	_wheels(blocks, [FRONT_WHEELS.tanker, BACK_WHEELS.tanker], 0.2)
	blocks.box(Vector3(0.0, 0.34, 0.0), Vector3(2.9, 0.12, 0.7), TYRE.lightened(0.15))
	blocks.box(Vector3(1.06, 0.66, 0.0), Vector3(0.82, 0.56, 0.82), Paint.CHINA)
	blocks.box(Vector3(0.98, 1.06, 0.0), Vector3(0.64, 0.3, 0.76), GLASS)
	for x in [0.68, 1.02]:
		blocks.box(Vector3(x, 1.06, 0.0), Vector3(0.07, 0.31, 0.8), Paint.CHINA)
	blocks.box(Vector3(0.96, 1.24, 0.0), Vector3(0.68, 0.08, 0.8), Paint.CHINA.darkened(0.08))
	# Lying down, with a band at each end and one round the middle.
	var along := Basis(Vector3.BACK, PI / 2.0)
	blocks.tube(Vector3(0.42, 0.98, 0.0), 1.84, 0.5, 0.5, WATER_TANK, 14, along)
	for x in [0.44, -0.44, -1.32]:
		blocks.tube(Vector3(x, 0.98, 0.0), 0.1, 0.525, 0.525, Paint.CHINA, 14, along)
	for x in [-1.1, 0.1]:
		blocks.box(Vector3(x, 0.46, 0.0), Vector3(0.16, 0.2, 0.74), Paint.IRON)
	# The hatch it's filled by.
	blocks.tube(Vector3(-0.44, 1.46, 0.0), 0.1, 0.17, 0.17, Paint.IRON, 8)
	for z in [-0.505, 0.505]:
		blocks.box(Vector3(-0.06, 0.94, z), Vector3(0.2, 0.2, 0.03), Paint.CHINA)
		blocks.box(Vector3(-0.06, 1.05, z), Vector3(0.1, 0.12, 0.03), Paint.CHINA)
	blocks.tube(Vector3(-1.46, 0.66, 0.0), 0.08, 0.2, 0.2, TYRE, 10, along)
	blocks.box(Vector3(-1.49, 0.42, 0.0), Vector3(0.03, 0.1, 0.8), Blocks.lamp(TAIL))
	_front(blocks, 1.48, 0.56, 0.68)


# A white van with a red stripe, and yellow checks under it.
func _ambulance(blocks: Blocks) -> void:
	_wheels(blocks, [FRONT_WHEELS.ambulance, BACK_WHEELS.ambulance], 0.19)
	blocks.box(Vector3(0.0, 0.32, 0.0), Vector3(2.4, 0.12, 0.7), TYRE.lightened(0.15))
	blocks.box(Vector3(-0.3, 0.9, 0.0), Vector3(1.86, 1.06, 0.88), Paint.CHINA)
	blocks.box(Vector3(0.94, 0.62, 0.0), Vector3(0.6, 0.5, 0.84), Paint.CHINA)
	blocks.box(Vector3(0.76, 1.06, 0.0), Vector3(0.34, 0.42, 0.8), GLASS)
	blocks.box(Vector3(0.72, 1.3, 0.0), Vector3(0.36, 0.09, 0.84), Paint.CHINA)
	for z in [-1.0, 1.0]:
		blocks.box(Vector3(-0.02, 0.84, z * 0.445), Vector3(2.42, 0.12, 0.02), SIREN_RED)
		for i in 12:
			blocks.box(Vector3(-1.12 + i * 0.2, 0.66 + 0.07 * (i % 2), z * 0.445), Vector3(0.2, 0.07, 0.02), COLS_STRIPE)
		blocks.box(Vector3(0.36, 1.12, z * 0.445), Vector3(0.34, 0.26, 0.02), GLASS)
		# A star of three bars, like the ones on real ambulances.
		for turn in 3:
			blocks.box(Vector3(-0.5, 1.16, z * 0.45), Vector3(0.09, 0.34, 0.02), Color("3d6bb0"), Basis(Vector3.BACK, turn * PI / 3.0))
	blocks.box(Vector3(0.5, 1.46, 0.0), Vector3(0.2, 0.06, 0.72), TYRE)
	blocks.box(Vector3(-1.24, 0.5, 0.0), Vector3(0.03, 0.1, 0.8), Blocks.lamp(SIREN_RED))
	_front(blocks, 1.24, 0.54, 0.7)


func _add_flashers() -> void:
	for i in 2:
		var lamp := Blocks.new()
		lamp.box(Vector3(0.5, 1.54, 0.2 if i == 0 else -0.2), Vector3(0.18, 0.13, 0.3), Blocks.lamp(FLASHES[i]))
		_flashers.append(lamp.node())
		add_child(_flashers[i])
	_flash = OmniLight3D.new()
	_flash.position = Vector3(0.5, 1.9, 0.0)
	_flash.omni_range = 5.0
	_flash.light_energy = 2.5
	add_child(_flash)


# Measured from the hitch, like the caravan.
func _semi_trailer(blocks: Blocks, curtain: Color) -> void:
	var middle := TRAILER_WHEELS.semi - HITCH.semi as float
	_wheels(blocks, [middle - 0.37, middle, middle + 0.37], 0.2)
	blocks.box(Vector3(-1.62, 0.48, 0.0), Vector3(3.4, 0.1, 0.84), TYRE.lightened(0.15))
	blocks.box(Vector3(-1.62, 1.1, 0.0), Vector3(3.4, 1.14, 0.86), curtain)
	for i in 11:
		blocks.box(Vector3(-3.22 + i * 0.32, 1.1, 0.0), Vector3(0.04, 1.1, 0.9), curtain.darkened(0.18))
	blocks.box(Vector3(-1.62, 1.69, 0.0), Vector3(3.44, 0.06, 0.9), Paint.POST)
	blocks.box(Vector3(-3.33, 0.62, 0.0), Vector3(0.04, 0.14, 0.8), Blocks.lamp(TAIL))
	for i in 6:
		blocks.box(Vector3(-3.2 + i * 0.6, 0.5, -0.45), Vector3(0.1, 0.07, 0.04), Blocks.lamp(Color("f58f34")))
	# The legs it stands on when nothing's towing it.
	for z in [-0.3, 0.3]:
		blocks.box(Vector3(-0.95, 0.3, z), Vector3(0.08, 0.3, 0.08), CHROME)


func _ute(blocks: Blocks, x: float, color: Color, has_swag: bool) -> void:
	_wheels(blocks, [x + FRONT_WHEELS.ute, x + BACK_WHEELS.ute], 0.18)
	blocks.box(Vector3(x, 0.36, 0.0), Vector3(1.94, 0.24, 0.78), color)
	blocks.box(Vector3(x + 0.72, 0.5, 0.0), Vector3(0.5, 0.06, 0.7), color.lightened(0.08))
	blocks.box(Vector3(x + 0.14, 0.6, 0.0), Vector3(0.74, 0.26, 0.64), GLASS)
	for at in [-0.2, 0.14]:
		blocks.box(Vector3(x + at, 0.6, 0.0), Vector3(0.07, 0.27, 0.68), color)
	blocks.box(Vector3(x + 0.11, 0.76, 0.0), Vector3(0.66, 0.07, 0.68), color.lightened(0.12))
	for z in [-0.37, 0.37]:
		blocks.box(Vector3(x - 0.6, 0.55, z), Vector3(0.74, 0.16, 0.05), CHROME)
	blocks.box(Vector3(x - 0.95, 0.55, 0.0), Vector3(0.05, 0.16, 0.74), CHROME)
	blocks.box(Vector3(x - 0.98, 0.38, 0.0), Vector3(0.03, 0.08, 0.7), Blocks.lamp(TAIL))
	if has_swag:
		blocks.tube(Vector3(x - 0.42, 0.58, -0.28), 0.56, 0.12, 0.12, Color("6d7c50"), 7, Basis(Vector3.RIGHT, PI / 2.0))
		blocks.box(Vector3(x - 0.74, 0.56, 0.1), Vector3(0.26, 0.18, 0.3), Color("48669f"))
	_front(blocks, x + 0.98, 0.38, 0.6)


# Every third car or so is a big boxy 4WD wagon instead of a station wagon. It's the same size on the road.
static func is_four_wd(vehicle: Dictionary) -> bool:
	return vehicle.kind == "car" and not vehicle.get("col", false) and int(vehicle.id / CABS.size()) % 3 == 1


# Half of them are silver, like the owner's. The rest take turns through every other car colour. (A 4WD's id comes in a
# run of six, so the odd ones alone would only ever get every second colour.)
static func four_wd_paint(id: int) -> Color:
	return SILVER if id % 2 == 0 else CABS[int(id / 2) % CABS.size()]


# A tall, square 4WD wagon, drawn after the owner's: a long band of tinted windows, a black plastic bull bar with round
# driving lights, side steps, a roof rack of two black bars, a spare wheel on the back door, tall tail lights and mud
# flaps, on chunky all-terrain tyres. The car's right is +z.
func _four_wd(blocks: Blocks, paint: Color) -> void:
	_hub = "all_terrain"
	var axles := [FRONT_WHEELS.car + 0.02, BACK_WHEELS.car - 0.02]
	_wheels(blocks, axles, 0.21)
	blocks.box(Vector3(0.0, 0.27, 0.0), Vector3(1.66, 0.06, 0.66), TYRE.lightened(0.1))
	# A little shorter than the station wagon's, so the bull bar and the spare don't reach far past its length on the road.
	blocks.box(Vector3(0.0, 0.46, 0.0), Vector3(1.76, 0.3, 0.78), paint)
	# Flared wheel arches, and a black rubbing strip along the doors between them.
	for x in axles:
		blocks.box(Vector3(x, 0.47, 0.0), Vector3(0.52, 0.09, 0.83), paint.darkened(0.18))
	blocks.box(Vector3(0.0, 0.41, 0.0), Vector3(0.66, 0.035, 0.8), PLASTIC)
	# Side steps between the wheels.
	for z in [-0.41, 0.41]:
		blocks.box(Vector3(0.0, 0.3, z), Vector3(0.66, 0.035, 0.07), STEP)
	blocks.box(Vector3(0.66, 0.625, 0.0), Vector3(0.44, 0.03, 0.72), paint.lightened(0.08))
	# The windows, all tinted, with black pillars between them so they read as one long band, and a raked windscreen in
	# a frame of the paint.
	blocks.box(Vector3(-0.29, 0.745, 0.0), Vector3(1.16, 0.27, 0.7), TINT)
	for x in [-0.06, -0.48]:
		blocks.box(Vector3(x, 0.745, 0.0), Vector3(0.05, 0.27, 0.71), PLASTIC)
	for z in [-0.33, 0.33]:
		blocks.box(Vector3(-0.85, 0.745, z), Vector3(0.06, 0.27, 0.06), paint)
	var rake := Basis(Vector3.BACK, 0.42)
	blocks.box(Vector3(0.35, 0.745, 0.0), Vector3(0.12, 0.29, 0.72), paint, rake)
	blocks.box(Vector3(0.355, 0.745, 0.0), Vector3(0.12, 0.25, 0.62), WINDSCREEN, rake)
	blocks.box(Vector3(-0.27, 0.895, 0.0), Vector3(1.22, 0.05, 0.72), paint.lightened(0.12))
	# Big black mirrors.
	for z in [-0.42, 0.42]:
		blocks.box(Vector3(0.42, 0.67, z), Vector3(0.05, 0.09, 0.07), PLASTIC)
	# A roof rack: low rails and two black bars across.
	for z in [-0.32, 0.32]:
		blocks.box(Vector3(-0.3, 0.93, z), Vector3(1.06, 0.025, 0.04), PLASTIC)
	for x in [0.06, -0.62]:
		blocks.box(Vector3(x, 0.955, 0.0), Vector3(0.05, 0.03, 0.76), PLASTIC)
	_four_wd_front(blocks, 0.88)
	_four_wd_back(blocks, paint, -0.88)


# A black grille between big clear headlights, and a black plastic bull bar: a bumper with round amber and white driving
# lights each side, a hoop over the grille, and a small one round each corner.
func _four_wd_front(blocks: Blocks, x: float) -> void:
	blocks.box(Vector3(x + 0.005, 0.52, 0.0), Vector3(0.03, 0.15, 0.34), TYRE)
	blocks.box(Vector3(x + 0.015, 0.52, 0.0), Vector3(0.01, 0.02, 0.32), PLASTIC.lightened(0.15))
	for z in [-1.0, 1.0]:
		blocks.box(Vector3(x + 0.005, 0.535, z * 0.265), Vector3(0.04, 0.1, 0.18), Blocks.lamp(HEADLIGHT))
		blocks.box(Vector3(x + 0.005, 0.47, z * 0.32), Vector3(0.04, 0.035, 0.06), Blocks.lamp(AMBER))
	blocks.box(Vector3(x + 0.05, 0.37, 0.0), Vector3(0.1, 0.14, 0.82), PLASTIC)
	blocks.box(Vector3(x + 0.03, 0.28, 0.0), Vector3(0.08, 0.05, 0.6), PLASTIC.darkened(0.15))
	for z in [-1.0, 1.0]:
		blocks.box(Vector3(x + 0.08, 0.52, z * 0.19), Vector3(0.05, 0.2, 0.05), PLASTIC)
		blocks.box(Vector3(x + 0.06, 0.5, z * 0.39), Vector3(0.05, 0.14, 0.04), PLASTIC)
		for light in [[0.34, AMBER], [0.25, HEADLIGHT]]:
			blocks.tube(Vector3(x + 0.1, 0.375, z * light[0]), 0.01, 0.035, 0.035, Blocks.lamp(light[1]), 6, Basis(Vector3.BACK, -PI / 2.0))
	blocks.box(Vector3(x + 0.08, 0.61, 0.0), Vector3(0.05, 0.04, 0.43), PLASTIC)


# The back door with the spare on it, right of the middle, and a black housing for the plate left of it. Tall red tail
# lights up the corners, a bumper with a tow bar, and black mud flaps behind the back wheels.
func _four_wd_back(blocks: Blocks, paint: Color, x: float) -> void:
	for z in [-1.0, 1.0]:
		blocks.box(Vector3(x - 0.005, 0.53, z * 0.34), Vector3(0.04, 0.16, 0.08), Blocks.lamp(TAIL))
		blocks.box(Vector3(x - 0.005, 0.625, z * 0.34), Vector3(0.04, 0.03, 0.08), Paint.CHINA)
		blocks.box(Vector3(x - 0.065, 0.35, z * 0.3), Vector3(0.02, 0.03, 0.1), Blocks.lamp(TAIL))
		blocks.box(Vector3(BACK_WHEELS.car - 0.26, 0.29, z * 0.37), Vector3(0.02, 0.13, 0.12), PLASTIC)
	blocks.box(Vector3(x - 0.02, 0.34, 0.0), Vector3(0.08, 0.08, 0.8), paint.darkened(0.15))
	blocks.box(Vector3(x - 0.07, 0.3, 0.0), Vector3(0.06, 0.04, 0.05), TYRE)
	blocks.box(Vector3(x - 0.01, 0.48, -0.12), Vector3(0.03, 0.12, 0.17), PLASTIC)
	blocks.box(Vector3(x - 0.025, 0.5, -0.12), Vector3(0.01, 0.045, 0.12), Paint.POST)
	var facing_back := Basis(Vector3.BACK, PI / 2.0)
	blocks.tube(Vector3(x - 0.02, 0.52, 0.12), 0.11, 0.17, 0.17, TYRE, 8, facing_back)
	blocks.tube(Vector3(x - 0.13, 0.52, 0.12), 0.015, 0.1, 0.1, SILVER.lightened(0.1), 6, facing_back)
	blocks.tube(Vector3(x - 0.145, 0.52, 0.12), 0.01, 0.035, 0.035, PLASTIC, 6, facing_back)


# A station wagon with roof racks.
func _car(blocks: Blocks, color: Color) -> void:
	_wheels(blocks, [FRONT_WHEELS.car, BACK_WHEELS.car], 0.17)
	blocks.box(Vector3(0.0, 0.34, 0.0), Vector3(1.86, 0.24, 0.76), color)
	blocks.box(Vector3(0.66, 0.47, 0.0), Vector3(0.48, 0.05, 0.68), color.lightened(0.08))
	blocks.box(Vector3(-0.22, 0.57, 0.0), Vector3(1.24, 0.24, 0.64), GLASS)
	for x in [-0.8, -0.38, 0.06]:
		blocks.box(Vector3(x, 0.57, 0.0), Vector3(0.06, 0.25, 0.68), color)
	blocks.box(Vector3(-0.26, 0.71, 0.0), Vector3(1.14, 0.06, 0.68), color.lightened(0.15))
	for x in [-0.62, -0.02]:
		blocks.box(Vector3(x, 0.77, 0.0), Vector3(0.04, 0.05, 0.72), CHROME)
	blocks.box(Vector3(-0.94, 0.42, 0.0), Vector3(0.04, 0.08, 0.7), Blocks.lamp(TAIL))
	_front(blocks, 0.93, 0.36, 0.6)


func _caravan(blocks: Blocks, color: Color) -> void:
	_wheels(blocks, [TRAILER_WHEELS.caravan - HITCH.caravan], 0.18)
	blocks.box(Vector3(-0.16, 0.26, 0.0), Vector3(0.4, 0.06, 0.08), TYRE)
	blocks.box(Vector3(-1.14, 0.76, 0.0), Vector3(1.64, 0.94, 0.84), Paint.POST)
	blocks.box(Vector3(-1.14, 1.26, 0.0), Vector3(1.48, 0.1, 0.76), Paint.POST.darkened(0.08))
	blocks.box(Vector3(-1.14, 0.52, 0.0), Vector3(1.66, 0.16, 0.86), color)
	blocks.box(Vector3(-1.5, 0.92, -0.43), Vector3(0.44, 0.28, 0.03), Blocks.lamp(Color("ffd98a")))
	blocks.box(Vector3(-0.96, 0.72, -0.43), Vector3(0.24, 0.68, 0.03), Color("86705f"))
	blocks.box(Vector3(-0.58, 0.94, -0.43), Vector3(0.28, 0.24, 0.03), GLASS)
	blocks.box(Vector3(-0.31, 0.95, 0.0), Vector3(0.03, 0.26, 0.5), GLASS)
	blocks.box(Vector3(-1.97, 0.5, 0.0), Vector3(0.03, 0.1, 0.7), Blocks.lamp(TAIL))


func _wheels(blocks: Blocks, along: Array, radius: float) -> void:
	for x in along:
		_wheel_spots.append([blocks, x, radius])


# A pair of wheels on an axle, centred on it. Hubs differ from one vehicle to the next: chrome with a ring of nuts, plain
# white steel ones with holes round them, or dark alloys with spokes. A 4WD always has dark alloys on chunky all-terrain
# tyres, whose tread reaches just to the road. Nothing's painted right across, so they don't all flash the same line as
# they turn.
const HUBS := ["chrome", "steel", "alloy"]
const STEEL := Color("e9e2d2")
const ALLOY := Color("5b5560")


# With side_only it's just the one on that side, -1 or 1, for wheels that steer.
static func wheel_mesh(radius: float, hub: String, side_only := 0) -> Mesh:
	return Blocks.keep("vehicle wheels %.3f %s %s" % [radius, hub, side_only], func():
		var blocks := Blocks.new()
		var across := Basis(Vector3.RIGHT, PI / 2.0)
		var color: Color = {"chrome": CHROME, "steel": STEEL, "alloy": ALLOY, "all_terrain": ALLOY}[hub]
		var marks: Color = {"chrome": CHROME.darkened(0.45), "steel": TYRE.lightened(0.05), "alloy": CHROME.darkened(0.1), "all_terrain": CHROME.darkened(0.2)}[hub]
		var many: int = {"chrome": 5, "steel": 4, "alloy": 5, "all_terrain": 6}[hub]
		var out_at: float = {"chrome": 0.28, "steel": 0.4, "alloy": 0.32, "all_terrain": 0.32}[hub]
		for side in [[-0.43, -0.44], [0.29, 0.43]]:
			if side[0] * side_only < 0.0:
				continue
			blocks.tube(Vector3(0.0, 0.0, side[0]), 0.14, radius, radius, TYRE, 8, across)
			blocks.tube(Vector3(0.0, 0.0, side[1]), 0.02, radius * 0.58, radius * 0.58, color, 8, across)
			var face: float = side[1] - 0.005 if side[1] < 0.0 else side[1] + 0.025
			for i in many:
				var round_it := Vector2.UP.rotated(TAU * i / many) * radius * out_at
				var is_spoked: bool = hub in ["alloy", "all_terrain"]
				var big: float = radius * (0.2 if is_spoked else 0.13)
				blocks.box(Vector3(round_it.x, round_it.y, face), Vector3(big, big if not is_spoked else radius * 0.3, 0.02), marks, Basis(Vector3.BACK, TAU * i / many))
			# Chunky tread: blocks that stand out of the tyre all round, so its edge is knobbly, and show on its wall.
			if hub == "all_terrain":
				var tyre_middle: float = side[0] + 0.07
				var outer: float = side[0] - 0.005 if side[0] < 0.0 else side[0] + 0.145
				for i in 10:
					var turn := Basis(Vector3.BACK, TAU * (i + 0.25) / 10.0)
					blocks.box(turn * Vector3(0.0, radius * 0.91, tyre_middle), Vector3(radius * 0.32, radius * 0.16, 0.15), TYRE.lightened(0.06), turn)
					blocks.box(turn * Vector3(0.0, radius * 0.86, outer), Vector3(radius * 0.24, radius * 0.12, 0.01), TYRE.lightened(0.14), turn)
		return blocks.mesh())


func _kind_number() -> int:
	return LONG.keys().find(kind)


# Turns the wheels by how far it's gone since last time, backwards when it backs up.
func _roll() -> void:
	var place := global_transform if is_inside_tree() else transform
	var at := place.origin
	if _was != null:
		var ahead := place.basis.x
		var size := ahead.length()
		if size > 0.0:
			_rolled += (at - _was).dot(ahead / size) / size
	_was = at
	for wheel in _turning:
		wheel.rotation.z = wheel.get_meta("from") - _rolled / float(wheel.get_meta("radius"))


# Grille, bull bar and headlights.
func _front(blocks: Blocks, x: float, height: float, width: float) -> void:
	blocks.box(Vector3(x - 0.01, height, 0.0), Vector3(0.04, 0.24, width * 0.5), TYRE)
	blocks.box(Vector3(x + 0.02, height - 0.18, 0.0), Vector3(0.06, 0.08, width + 0.08), CHROME)
	for z in [-0.5, 0.5]:
		blocks.box(Vector3(x, height + 0.02, z * width * 0.8), Vector3(0.05, 0.14, 0.15), Blocks.lamp(HEADLIGHT))


# A plank hanging off the tray on the near side.
func _loose_board() -> Blocks:
	var blocks := Blocks.new()
	blocks.box(Vector3(0.0, -0.18, -0.06), Vector3(0.62, 0.46, 0.06), Color("e5ae7c"))
	blocks.box(Vector3(0.0, -0.18, -0.1), Vector3(0.5, 0.06, 0.03), Color("c4432b"), Basis(Vector3.BACK, 0.6))
	blocks.box(Vector3(0.0, -0.18, -0.1), Vector3(0.5, 0.06, 0.03), Color("c4432b"), Basis(Vector3.BACK, -0.6))
	return blocks


# A fan of light on the road, fading out.
func _headlight_beam() -> MeshInstance3D:
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in [-0.28, 0.28]:
		var corners := [Vector3(0.0, 0.08, z - 0.08), Vector3(BEAM_LENGTH, 0.08, z * 2.2 - 0.8), Vector3(BEAM_LENGTH, 0.08, z * 2.2 + 0.8), Vector3(0.0, 0.08, z + 0.08)]
		for i in [0, 1, 2, 0, 2, 3]:
			mesh.surface_set_color(HEADLIGHT * 0.5 if i in [0, 3] else Color.BLACK)
			mesh.surface_add_vertex(corners[i])
	mesh.surface_end()
	var out := MeshInstance3D.new()
	out.mesh = mesh
	out.material_override = Blocks.keep("beam", _beam_material)
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


static func _beam_material() -> StandardMaterial3D:
	var out := StandardMaterial3D.new()
	out.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	out.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	out.cull_mode = BaseMaterial3D.CULL_DISABLED
	out.vertex_color_use_as_albedo = true
	out.vertex_color_is_srgb = true
	return out
