class_name Hearth
extends Node3D

# One pot and the fire beside it. The sauce pot is a tall pale stockpot on a brick hearth.
# The meat pot is a low black camp oven under a tripod, with its fire in half an oil drum.

const BRICK := Color("a15236")
const BRICK_SHADE := Color("7f3d2d")
const ENAMEL := Color("e9dcc3")
const IRON := Color("5b5666")
const RUST := Color("a1573a")
const ASH := Color("77707a")
const CHARRED := Color("2f2530")
const EMBER := Color("ff7a30")
const LIGHT := {
	"flame": {"color": Color("ffb050"), "energy": 2.4, "range": 6.5, "glow": 4.2},
	"coals": {"color": Color("ff6a30"), "energy": 1.5, "range": 4.5, "glow": 2.8},
	"smoke": {"color": Color("ff9a50"), "energy": 1.0, "range": 4.0, "glow": 2.0},
}
# The fire sinks over its last seconds, so people can see it needs feeding.
const DYING_SECONDS := 15.0
const SMALLEST := 0.4

var _pot: String
var _heat := ""
var _strength := 1.0
var _time := 0.0
var _ashes: MeshInstance3D
var _bed: MeshInstance3D
var _flames := Sparks.flames(0.42)
var _embers := Sparks.embers(0.45)
var _smoke := Sparks.smoke(0.3)
var _steam := Sparks.steam()
var _puff := Sparks.burning()
var _glow := Sparks.glow(Color.BLACK, 1.0)
var _light := OmniLight3D.new()
var _food := MeshInstance3D.new()
var _food_shown := ""
var _lid: MeshInstance3D
var _spoon: MeshInstance3D


func _init(pot: String) -> void:
	_pot = pot
	var corner: Vector2 = Layout.STATIONS[pot + "_fire"].position
	position = Vector3(corner.x, 0.0, corner.y)
	add_child((_sauce_hearth() if pot == "sauce" else _meat_hearth()).node())
	_ashes = _logs(ASH, CHARRED).node()
	_bed = _logs(EMBER, Color("ffc860")).node(Blocks.bright())
	_bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for part in [_ashes, _bed, _flames, _embers, _smoke, _glow, _light]:
		part.position = Vector3(1.0, _fire_height(), 1.0)
		add_child(part)
	_smoke.position.y += 0.3
	_glow.position += Vector3(0.4, 0.5, -0.4)
	_light.position.y += 0.9
	_light.omni_attenuation = 1.3
	_food.position = Vector3(3.0, _rim() - 0.12, 1.0)
	add_child(_food)
	_lid = _make_lid().node()
	add_child(_lid)
	_spoon = _make_spoon().node()
	_spoon.position = Vector3(3.0, _rim(), 1.0)
	add_child(_spoon)
	_steam.position = Vector3(3.0, _rim(), 1.0)
	_steam.amount = 8
	_steam.emission_box_extents = Vector3(0.3, 0.02, 0.3)
	add_child(_steam)
	_puff.position = _steam.position
	add_child(_puff)


func show_pot(pot: Dictionary, crates: Dictionary, now: float) -> void:
	_heat = pot.fire.heat
	_strength = clampf(pot.fire.seconds_left / DYING_SECONDS, SMALLEST, 1.0)
	var is_lit := _heat != ""
	_ashes.visible = not is_lit
	_bed.visible = is_lit
	_flames.emitting = _heat == "flame" or _heat == "smoke"
	_flames.scale = Vector3.ONE * (0.4 if _heat == "smoke" else 1.0) * _strength
	_embers.emitting = is_lit
	_smoke.emitting = _heat == "smoke"
	_light.visible = is_lit
	_glow.visible = is_lit
	if is_lit:
		_light.light_color = LIGHT[_heat].color
		_light.omni_range = LIGHT[_heat].range
		_glow.material_override.albedo_color = LIGHT[_heat].color * 0.5
		(_glow.mesh as QuadMesh).size = Vector2.ONE * LIGHT[_heat].glow
	var crate: Variant = null if pot.crate == null else crates.get(pot.crate)
	_show_food(crate)
	_lid.position = Vector3(3.0, _rim(), 1.0) if pot.lid else Vector3(3.95, 0.0, 1.9)
	_lid.rotation.x = 0.0 if pot.lid else -1.1
	_spoon.visible = crate != null and not pot.lid
	_spoon.rotation.y = now * 5.0 if pot.stirred_until > now else 0.0
	_puff.emitting = pot.says == Lines.CATCHING
	_steam.emitting = crate != null and not pot.lid and Carry.is_hot(crate, now)


func _process(delta: float) -> void:
	if _heat == "":
		return
	_time += delta
	var flicker := 1.0 + 0.1 * sin(_time * 11.0) + 0.07 * sin(_time * 23.7 + 1.0)
	_light.light_energy = LIGHT[_heat].energy * flicker * _strength


func _show_food(crate: Variant) -> void:
	var shown := "" if crate == null else "%s %s %s" % [crate.kind, crate.cooked, crate.cut]
	if shown != _food_shown:
		_food_shown = shown
		_food.mesh = null if crate == null else _food_mesh(crate)


func _rim() -> float:
	return 1.28 if _pot == "sauce" else 0.92


func _fire_height() -> float:
	return 0.22 if _pot == "sauce" else 0.5


func _sauce_hearth() -> Blocks:
	var blocks := Blocks.new()
	blocks.box(Vector3(2.0, 0.07, 1.0), Vector3(3.9, 0.14, 1.9), BRICK_SHADE)
	for course in 3:
		var color := BRICK if course % 2 == 0 else BRICK_SHADE.lightened(0.12)
		blocks.box(Vector3(2.0, 0.2 + course * 0.13, 1.84), Vector3(3.9, 0.12, 0.22), color)
		blocks.box(Vector3(0.12, 0.2 + course * 0.13, 1.0), Vector3(0.22, 0.12, 1.5), color)
		blocks.box(Vector3(3.84, 0.2 + course * 0.13, 1.0), Vector3(0.22, 0.12, 1.5), color)
		blocks.box(Vector3(2.0, 0.2 + course * 0.13, 1.0), Vector3(0.2, 0.12, 1.5), color)
	for i in 5:
		blocks.box(Vector3(2.3 + i * 0.34, 0.52, 1.0), Vector3(0.08, 0.06, 1.7), IRON)
	blocks.tube(Vector3(3.0, 0.55, 1.0), 0.72, 0.66, 0.7, ENAMEL, 14)
	blocks.tube(Vector3(3.0, 0.72, 1.0), 0.14, 0.69, 0.7, Color("c4432b"), 14)
	blocks.tube(Vector3(3.0, 1.24, 1.0), 0.05, 0.74, 0.74, Color("c4432b"), 14)
	blocks.tube(Vector3(3.0, 1.29, 1.0), 0.005, 0.62, 0.62, CHARRED, 14)
	for side in [-1.0, 1.0]:
		blocks.box(Vector3(3.0 + side * 0.78, 1.08, 1.0), Vector3(0.16, 0.1, 0.34), IRON)
	return blocks


func _meat_hearth() -> Blocks:
	var blocks := Blocks.new()
	for x in [0.35, 1.65]:
		for z in [0.5, 1.5]:
			blocks.box(Vector3(x, 0.15, z), Vector3(0.1, 0.3, 0.1), IRON)
	blocks.box(Vector3(1.0, 0.32, 1.0), Vector3(1.8, 0.16, 0.9), RUST.darkened(0.25))
	for side in [-1.0, 1.0]:
		blocks.box(Vector3(1.0, 0.5, 1.0 + side * 0.62), Vector3(1.8, 0.36, 0.1), RUST, Basis(Vector3.RIGHT, side * 0.5))
		blocks.box(Vector3(1.0 + side * 0.88, 0.48, 1.0), Vector3(0.08, 0.36, 1.2), RUST.lightened(0.08))
	for i in 9:
		var angle := i * TAU / 9.0
		blocks.lump(Vector3(3.0 + cos(angle) * 0.82, 0.1, 1.0 + sin(angle) * 0.82), Vector3(0.36, 0.28, 0.36), Color("86705f") if i % 2 == 0 else Color("9a8a80"), 5)
	blocks.tube(Vector3(3.0, 0.3, 1.0), 0.5, 0.6, 0.74, IRON, 14)
	blocks.tube(Vector3(3.0, 0.8, 1.0), 0.1, 0.8, 0.8, IRON.lightened(0.35), 14)
	blocks.tube(Vector3(3.0, 0.905, 1.0), 0.005, 0.68, 0.68, CHARRED, 14)
	for i in 3:
		var angle := i * TAU / 3.0 + 0.5
		var foot := Vector3(3.0 + cos(angle) * 0.92, 0.0, 1.0 + sin(angle) * 0.92)
		var top := Vector3(3.0, 2.15, 1.0)
		var up := (top - foot).normalized()
		blocks.tube(foot, (top - foot).length(), 0.05, 0.05, Color("8a6448"), 5, Basis(Quaternion(Vector3.UP, up)))
	blocks.box(Vector3(3.0, 1.8, 1.0), Vector3(0.05, 0.7, 0.05), IRON)
	return blocks


func _logs(color: Color, under: Color) -> Blocks:
	var blocks := Blocks.new()
	blocks.box(Vector3(0.0, 0.0, 0.0), Vector3(1.3, 0.06, 0.9), under)
	for i in 4:
		var turn := Basis(Vector3.UP, i * 0.8) * Basis(Vector3.RIGHT, PI / 2.0)
		blocks.tube(Vector3(0.0, 0.1 + i * 0.05, 0.0) - turn * Vector3.UP * 0.4, 0.8, 0.09, 0.09, color if i % 2 == 0 else color.darkened(0.2), 6, turn)
	return blocks


func _make_lid() -> Blocks:
	var width := 0.74 if _pot == "sauce" else 0.82
	var color := ENAMEL if _pot == "sauce" else IRON.lightened(0.25)
	return Blocks.new().tube(Vector3.ZERO, 0.1, width, width * 0.92, color, 14).tube(Vector3(0.0, 0.1, 0.0), 0.12, width * 0.92, 0.3, color, 14).box(Vector3(0.0, 0.28, 0.0), Vector3(0.18, 0.14, 0.18), Color("c4432b") if _pot == "sauce" else RUST)


func _make_spoon() -> Blocks:
	return Blocks.new().tube(Vector3(0.25, -0.1, 0.0), 0.95, 0.05, 0.05, Carry.SLATS, 5, Basis(Vector3.BACK, -0.5))


func _food_mesh(crate: Dictionary) -> Mesh:
	var color: Color = Carry.BEEF if crate.kind == "beef" else Carry.TOMATO
	if crate.cooked:
		color = Carry.COOKED_BEEF if crate.kind == "beef" else Carry.SAUCE
	var width := 0.6 if _pot == "sauce" else 0.66
	var blocks := Blocks.new().tube(Vector3.ZERO, 0.14, width, width, color, 14)
	if crate.kind == "beef" or crate.cut != "fine":
		for i in 7:
			var spot := Vector2.from_angle(i * TAU / 6.0) * (0.36 if i < 6 else 0.0)
			blocks.lump(Vector3(spot.x, 0.16, spot.y), Vector3(0.28, 0.16, 0.24), color.lightened(0.18 if i % 2 == 0 else 0.08), 6)
	return blocks.mesh()
