class_name SkyLight
extends Node3D

# The sun (and after dark the moon), the light from the sky, and the hour they show.

const FRONT_ANGLE := -0.6
const BEHIND_ANGLE := 1.3
const SHADOW_DISTANCE := 75.0
const FILL_SHARE := 0.6
# Where the light from beside the camera comes from, at turn 0.
const FILL_FROM := Vector3(-0.25, -0.45, 1.0)
# Under so many trees it needs more light from the sky than the open country on the title screen, most of all at night.
const SKY_BY_DAY := 1.75
const SKY_BY_NIGHT := 3.4
# The least light people and their work get at full night, so they can still be told apart.
const NIGHT_FLOOR := 0.12
# Between the sun going and the moon coming, when neither shines.
const BETWEEN_LIGHTS := 1.4
const PALER := 0.42
const SUN_BOOST := 1.35
# Any lower and every tree's shadow would cover the whole land.
const LOWEST_SUN := 26.0
# The day starts with the sun already up.
const EARLY := {0.0: 0.0, 5.0: 6.2, 6.0: 7.2, 9.0: 9.0}
# The sun moves in small steps, or the edges of shadows would never be still.
const SUN_STEP_HOURS := 0.025
# What rain and cloud take away, and the grey they turn things.
const WET_SUN := 0.75
const WET_SKY := 0.35
const WET_GREY := Color("8a9098")
const WET_GREYS := 0.5
# How far the lamps come on in a storm, even at noon.
const STORM_LAMPS := 0.6
# The even light down the mine with Brighter underground on: how much, and its colour. Enough to tell the floor from the rock.
const BRIGHTER := 1.1
const BRIGHTER_COLOR := Color("b9a8d6")
# What haze and a crisp day do to the light. They come on after the early morning and are gone before the light turns gold, so dawn, dusk
# and night are the same all year.
const DAY_COMES := Vector2(7.5, 9.5)
const DAY_GOES := Vector2(14.5, 16.6)
# Later than that for how far rain's lifted, as a storm comes in the afternoon and can last till 5.
const LIFT_GOES := Vector2(16.5, 18.0)
const HAZE := Color("fff3da")
const HAZY_SKY := 0.45
const HAZY_SUN := 1.0
const HAZY_LIGHT := 1.08
# How much of the picture's lost in it at its thickest, and its colour there.
const WASHES := 0.24
const WASH := Color("f0d9ae")
const CRISP_SUN := 1.12
const CRISP_LIGHT := 0.92
const CRISP_COLOR := Color("bcd0f0")
const CRISP_SKY := Color("3f8fd8")
# How much less the rain dims a day in the wet.
const RAIN_LIFTS := 0.5
# How much of the sky's light is left at full dark, with Night brightness at its lowest and its highest.
const DARKEST_LEFT := 0.15
const LIGHTEST_LEFT := 0.45

var light := {}
# From WeatherView, each frame: how wet and grey it is, and how stormy.
var wet := 0.0
var storm := 0.0
# The Night brightness setting, 0 to 1.
var night_brightness := 0.5
# How hazy the day is, from FireDanger, and how crisp, in winter, from SeasonLook.
var haze := 0.0
var crisp := 0.0
# From there too: how far rain's kept from turning the day dark, in the wet.
var rain_lifts := 0.0
# From MineLook, how dark the mine is where I am: at 1 none of the sky's light gets there. And the Brighter underground setting.
var underground := 0.0
var is_brighter := false
# On the map, which way up that is, so the light doesn't change with how I've turned the camera I play with. -1 off it.
var map_turn := -1

var _sun := DirectionalLight3D.new()
# A weak light from beside the camera, so the sides facing us are never black. It turns with the camera, though the sun
# doesn't.
var _fill := DirectionalLight3D.new()
var _environment := Environment.new()
# What there is to see up there, for first person. Null until it's first wanted. From the camera I play with none of it can be seen.
var _dome: SkyDome = null
var _shown := -1.0
var _target := Day.STARTS
var _taken := Color.BLACK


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
	_fill.basis = Basis.looking_at(FILL_FROM)
	_fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(_sun)
	add_child(_fill)
	add_child(holder)


# The light that comes in at a window: {towards, color, sky, is_moon}. color and sky say how bright they are, too.
func daylight() -> Dictionary:
	if light.is_empty():
		return {}
	return {"towards": _sun.basis.z, "color": light.sun * light.sun_energy, "sky": light.ambient * light.ambient_energy * (1.0 - light.lamps), "is_moon": light.sun.b > light.sun.r}


# In first person there's a sky to see. Nothing's ever lit by it, so the land looks the same either way.
func show_dome(is_shown: bool) -> void:
	if is_shown and _dome == null:
		_dome = SkyDome.new()
		_environment.sky = _dome.sky
		_environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var wants := Environment.BG_SKY if is_shown else Environment.BG_COLOR
	if _environment.background_mode != wants:
		_environment.background_mode = wants
	if is_shown and not light.is_empty():
		var by := _in_season(_light_at(_shown), _shown)
		_dome.show_light(by, _towards_sun(by, 0.0), wet)


# As if there had never been an hour.
func clear() -> void:
	_shown = -1.0


func show_hour(hour: float) -> void:
	_target = fposmod(hour, 24.0)
	if _shown < 0.0:
		_shown = _target


func step(seconds: float) -> void:
	_shown = _target if _shown < 0.0 else DayLight.toward(_shown, _target, seconds)
	var dulled := wet * rain_dims()
	light = dim(_in_season(_light_at(_shown), _shown), dulled)
	_sun.light_color = light.sun
	_sun.light_energy = light.sun_energy * SUN_BOOST
	if underground > 0.0:
		# Never hidden for the dark, as with one light fewer every shader's made again, which stops the game a moment.
		_sun.light_energy *= 1.0 - underground
	_sun.visible = light.sun_energy > 0.01
	# It glides round with the camera.
	var turns := Iso.camera_turns if map_turn < 0 else float(map_turn)
	_fill.basis = Basis.looking_at(Basis(Vector3.UP, -turns * TAU / Iso.TURNS) * FILL_FROM)
	_fill.light_color = light.ambient
	_fill.light_energy = fill_for(light, night_brightness)
	_environment.ambient_light_color = light.ambient.lerp(Color.WHITE, PALER)
	_environment.ambient_light_energy = ambient_for(light, night_brightness)
	if underground > 0.0:
		_fill.light_energy *= 1.0 - underground
		_environment.ambient_light_energy *= 1.0 - underground
		if is_brighter:
			_environment.ambient_light_color = _environment.ambient_light_color.lerp(BRIGHTER_COLOR, underground)
			_environment.ambient_light_energy += BRIGHTER * underground
	# The light as it was before nights got dark, rain and all, which is what a room had then.
	var undarkened := _in_season(_light_at(_shown), _shown)
	undarkened.dark = 0.0
	var by_day := dim(undarkened, dulled)
	var was := _sky_light(ambient_for(by_day), fill_for(by_day))
	var now := _sky_light(_environment.ambient_light_energy, _fill.light_energy)
	_taken = Color(was.r - now.r, was.g - now.g, was.b - now.b, 1.0)
	_point_sun(_light_at(snappedf(_shown, SUN_STEP_HOURS)))
	Blocks.light_lamps(lamps())


# How much of what rain takes from the light it takes now, and of how dark it makes the ground: all of it, but for a day in the wet.
func rain_dims() -> float:
	return 1.0 - RAIN_LIFTS * rain_lifts * smoothstep(DAY_COMES.x, DAY_COMES.y, _shown) * (1.0 - smoothstep(LIFT_GOES.x, LIFT_GOES.y, _shown))


# From 0, early and from late in the afternoon on, to 1 in the middle of the day.
# How low and red the sun is, from 0 to 1.
static func low_sun(hour: float) -> float:
	return 1.0 - _by_day(fposmod(hour, 24.0))


static func _by_day(hour: float) -> float:
	return smoothstep(DAY_COMES.x, DAY_COMES.y, hour) * (1.0 - smoothstep(DAY_GOES.x, DAY_GOES.y, hour))


# What the haze lays over the whole picture, for PixelScreen.wash.
func wash() -> Color:
	return Color(WASH, WASHES * haze * _by_day(_shown) * (1.0 - underground) * (1.0 - wet))


# The same light on a hazy day, pale with soft shadows, or a crisp one, clear with a deep blue sky.
func _in_season(by: Dictionary, hour: float) -> Dictionary:
	var by_day := _by_day(hour)
	if by_day <= 0.0 or haze <= 0.0 and crisp <= 0.0:
		return by
	var hazy := haze * by_day
	var clear_by := crisp * by_day
	var out := by.duplicate()
	out.sun = (by.sun as Color).lerp(HAZE, hazy * 0.5)
	out.sun_energy = by.sun_energy * lerpf(1.0, HAZY_SUN, hazy) * lerpf(1.0, CRISP_SUN, clear_by)
	out.ambient = (by.ambient as Color).lerp(HAZE, hazy * 0.5).lerp(CRISP_COLOR, clear_by * 0.35)
	out.ambient_energy = by.ambient_energy * lerpf(1.0, HAZY_LIGHT, hazy) * lerpf(1.0, CRISP_LIGHT, clear_by)
	out.sky = (by.sky as Color).lerp(HAZE, hazy * HAZY_SKY).lerp(CRISP_SKY, clear_by * 0.6)
	out.horizon = (by.horizon as Color).lerp(HAZE, hazy * HAZY_SKY)
	return out


# A clear midday for this drawing, for a picture turned this way. Gives what to hand put_back() after.
func look_midday(turn: int) -> Array:
	var was := [_shown, _target, wet, storm, underground, map_turn, haze, crisp]
	clear()
	wet = 0.0
	storm = 0.0
	underground = 0.0
	haze = 0.0
	crisp = 0.0
	map_turn = turn
	show_hour(BigMap.MIDDAY)
	step(0.0)
	# Which way they shine would only be passed on at the end of the frame, after the picture's taken.
	_sun.force_update_transform()
	_fill.force_update_transform()
	return was


# Just as it was, part way through a change and all.
func put_back(was: Array) -> void:
	_shown = was[0]
	_target = was[1]
	wet = was[2]
	storm = was[3]
	underground = was[4]
	map_turn = was[5]
	haze = was[6]
	crisp = was[7]
	step(0.0)


# How much of the sky's light is left at full dark, for this Night brightness.
static func night_left(brightness: float) -> float:
	return lerpf(DARKEST_LEFT, LIGHTEST_LEFT, brightness)


# How bright the light from the sky is, all round. Once it's dark, only some of it is left, and the moon's dimming by cloud
# makes no difference to it.
static func ambient_for(by: Dictionary, brightness := 0.5) -> float:
	var left := lerpf(1.0, night_left(brightness), by.dark)
	return by.ambient_energy * lerpf(SKY_BY_DAY, SKY_BY_NIGHT, by.lamps) * lerpf(lerpf(BETWEEN_LIGHTS, 1.0, clampf(by.sun_energy / 0.3, 0.0, 1.0)), 1.0, by.dark) * left


# How bright the light from beside the camera is, with the same share left at night.
static func fill_for(by: Dictionary, brightness := 0.5) -> float:
	var left := lerpf(1.0, night_left(brightness), by.dark)
	return by.ambient_energy * FILL_SHARE * left


# The same light under rain and cloud: a weaker sun, a duller sky, and both greyer. The lamps go by the hour. Once it's dark
# the moon and the sky are no duller for rain, or a wet night would be darker than a dry one.
static func dim(by: Dictionary, wet_by: float) -> Dictionary:
	var out := by.duplicate()
	out.sun_energy = by.sun_energy * (1.0 - WET_SUN * wet_by * (1.0 - by.dark))
	out.ambient_energy = by.ambient_energy * (1.0 - WET_SKY * wet_by * (1.0 - by.dark))
	out.sun = (by.sun as Color).lerp(WET_GREY, WET_GREYS * wet_by)
	out.ambient = (by.ambient as Color).lerp(WET_GREY, WET_GREYS * wet_by)
	return out


# The sky and fill light the night took away this frame, as colour times energy, for giving back under roofs.
func taken() -> Color:
	return _taken


# How dark it is this frame, 0 by day to 1 late at night.
func dark() -> float:
	return light.get("dark", 0.0)


# The sky's light and the fill, added up as colour times energy. The colours are made linear first, as the renderer does, or
# what's given back under a roof would be brighter than what was taken.
func _sky_light(sky_energy: float, fill_energy: float) -> Color:
	var sky: Color = (light.ambient as Color).lerp(Color.WHITE, PALER).srgb_to_linear() * sky_energy
	var fill: Color = (light.ambient as Color).srgb_to_linear() * fill_energy
	return Color(sky.r + fill.r, sky.g + fill.g, sky.b + fill.b, 1.0)


# How far the lamps are on: by the hour, or for a storm.
func lamps() -> float:
	return maxf(light.get("lamps", 0.0), STORM_LAMPS * storm)


static func _light_at(hour: float) -> Dictionary:
	var before := 0.0
	for at: float in EARLY:
		if hour < at:
			return DayLight.at(remap(hour, before, at, EARLY[before], EARLY[at]))
		before = at
	return DayLight.at(hour)


# The sun stays put in the world whichever way the camera's turned, so it goes by turn 0.
func _point_sun(by: Dictionary) -> void:
	_sun.basis = Basis.looking_at(-_towards_sun(by, LOWEST_SUN))


# lowest is as low as it goes, in degrees.
static func _towards_sun(by: Dictionary, lowest: float) -> Vector3:
	var around := lerpf(FRONT_ANGLE, BEHIND_ANGLE, by.sun_side)
	var along := -Iso.RIGHT * cos(around) + Iso.UP * sin(around)
	var height := deg_to_rad(maxf(by.sun_height, lowest))
	return Vector3(along.x * cos(height), sin(height), along.y * cos(height))
