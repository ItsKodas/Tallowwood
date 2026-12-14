class_name SkyLight
extends Node3D

# The sun (and after dark the moon), the light from the sky, and the hour they show.

const FRONT_ANGLE := -0.6
const BEHIND_ANGLE := 1.3
const SHADOW_DISTANCE := 75.0
const CLEAR := "clear"
const FILL_SHARE := 0.6
# The sun moves in small steps, or the edges of shadows would never be still.
const SUN_STEP_HOURS := 0.025

var light := {}
# Tonight's.
var weather := CLEAR

var _sun := DirectionalLight3D.new()
# A weak light from beside the camera, so the sides facing us are never black.
var _fill := DirectionalLight3D.new()
var _environment := Environment.new()
var _shown := -1.0
var _target := DayLight.FIRST_MORNING


func _init() -> void:
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = SHADOW_DISTANCE
	_sun.shadow_blur = 0.0
	_sun.shadow_bias = 0.06
	_sun.shadow_normal_bias = 1.0
	_environment.background_mode = Environment.BG_COLOR
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var holder := WorldEnvironment.new()
	holder.environment = _environment
	_fill.basis = Basis.looking_at(Vector3(-0.25, -0.45, 1.0))
	_fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(_sun)
	add_child(_fill)
	add_child(holder)


# As if no view had ever come.
func clear() -> void:
	weather = CLEAR
	_shown = -1.0
	_target = DayLight.FIRST_MORNING


# In the pause the forecast is already tomorrow's, so tonight's weather stays until the next prep.
func show_hour(view: Dictionary) -> void:
	_target = DayLight.hour(view)
	if view.phase != "pause":
		weather = view.forecast.get("weather", weather)
	if _shown < 0.0:
		_shown = _target


func step(seconds: float) -> void:
	_shown = _target if _shown < 0.0 else DayLight.toward(_shown, _target, seconds)
	light = DayLight.at(_shown, weather)
	_sun.light_color = light.sun
	_sun.light_energy = light.sun_energy
	_sun.visible = light.sun_energy > 0.01
	_fill.light_color = light.ambient
	_fill.light_energy = light.ambient_energy * FILL_SHARE
	_environment.ambient_light_color = light.ambient
	_environment.ambient_light_energy = light.ambient_energy
	_point_sun(DayLight.at(snappedf(_shown, SUN_STEP_HOURS), weather))
	Blocks.light_lamps(light.lamps)


func _point_sun(by: Dictionary) -> void:
	var around := lerpf(FRONT_ANGLE, BEHIND_ANGLE, by.sun_side)
	var along := -Iso.RIGHT * cos(around) + Iso.UP * sin(around)
	var height := deg_to_rad(by.sun_height)
	_sun.basis = Basis.looking_at(-Vector3(along.x * cos(height), sin(height), along.y * cos(height)))
