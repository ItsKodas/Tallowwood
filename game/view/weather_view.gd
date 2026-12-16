class_name WeatherView
extends RefCounted

# How wet it looks and sounds on this PC. It chases the day's weather in real seconds, so rain never jumps in when sleep races
# the clock, and it's worked out fresh each morning. Lightning is each PC's own.

signal thunder(loud: float)

# Nothing chased moves more than all the way in this many real seconds.
const CHANGE_SECONDS := 4.0
# How long soaked ground takes to dry. It starts as the rain eases off, which takes half a minute, so it's still two
# thirds soaked when the rain's gone, and dries in the game hour after.
const DRY_SECONDS := 90.0
const FLASH_SECONDS := 0.25
# Seconds from a flash to its thunder.
const THUNDER_AFTER := Vector2(0.8, 3.0)
const FLASHES_A_MINUTE := 3.0

# All from 0 to 1. wet is the rain, heavy how heavy it is, storm the wind and the lamps, cloud the grey sky, and ground how
# soaked the ground is.
var wet := 0.0
var heavy := 0.0
var storm := 0.0
var cloud := 0.0
var ground := 0.0
var flash := 0.0

var _snaps := true
# Thunder on its way: [{after, loud}].
var _rumbles: Array = []


# The next step goes straight to how it is, as if there had never been any other weather.
func clear() -> void:
	_snaps = true
	flash = 0.0
	_rumbles.clear()


func step(state: Dictionary, seconds: float, luck: RandomNumberGenerator) -> void:
	var sky := Weather.now(state, state.hour)
	var is_storm: bool = sky.what == "storm"
	var to_wet: float = sky.strength
	var to_heavy := 1.0 if sky.what in ["heavy", "storm"] else 0.0
	var to_storm: float = sky.strength if is_storm else 0.0
	var to_cloud: float = sky.cloud
	if _snaps:
		_snaps = false
		wet = to_wet
		heavy = to_heavy
		storm = to_storm
		cloud = to_cloud
		ground = soaked(state)
	else:
		var most := seconds / CHANGE_SECONDS
		wet = move_toward(wet, to_wet, most)
		heavy = move_toward(heavy, to_heavy, most)
		storm = move_toward(storm, to_storm, most)
		cloud = move_toward(cloud, to_cloud, most)
		ground = maxf(wet, maxf(ground - seconds / DRY_SECONDS, 0.0))
	flash = maxf(flash - seconds / FLASH_SECONDS, 0.0)
	for one in _rumbles.duplicate():
		one.after -= seconds
		if one.after <= 0.0:
			_rumbles.erase(one)
			thunder.emit(one.loud)
	if is_storm and not Homestead.is_fast_forward(state) and luck.randf() < seconds * FLASHES_A_MINUTE / 60.0:
		flash = 1.0
		_rumbles.append({"after": luck.randf_range(THUNDER_AFTER.x, THUNDER_AFTER.y), "loud": storm * luck.randf_range(0.6, 1.0)})


# How soaked the ground would be by now on a PC that had watched the rain, for one that's only just joined or loaded: the
# wettest it got over the time it takes to dry, less what's dried since.
static func soaked(state: Dictionary) -> float:
	var most := 0.0
	var back := 0.0
	while back <= DRY_SECONDS:
		var sky := Weather.now(state, state.hour - back / Day.SECONDS_AN_HOUR)
		most = maxf(most, sky.strength - back / DRY_SECONDS)
		back += 1.0
	return most


# How bright the rain on the screen is. Light rain is as bright, with fewer streaks: see rain_density. From indoors it still
# falls outside, and only the room I'm in is kept dry: see PixelScreen.keep_rain_out().
static func rain_shown(wet_by: float, _heavy_by: float) -> float:
	return wet_by


# How many streaks fall, from 0 to 1.
static func rain_density(heavy_by: float) -> float:
	return lerpf(0.35, 1.0, heavy_by)


# How bright a flash looks: brighter as the storm builds, and softer through a window.
static func flash_shown(flash_by: float, storm_by: float, shut: float) -> float:
	return flash_by * storm_by * lerpf(1.0, LandSounds.UNDER_A_ROOF, shut)


# How loud thunder is from where I am. Indoors it's through the roof, like the rain.
static func thunder_heard(loud: float, shut: float) -> float:
	return loud * lerpf(1.0, LandSounds.UNDER_A_ROOF, shut)
