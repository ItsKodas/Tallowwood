class_name DayLight
extends RefCounted

# What time it looks like, and the light that goes with it.

# The hour as each phase starts and ends. Dusk can end early, so it's properly dark well before the last minute.
const PREP := [13.0, 16.6]
const DUSK := [16.6, 20.6]
const PRACTICE := 15.0
const FIRST_MORNING := 12.0
const NIGHT := 20.6
# Hours a second while the light catches up, and how much quicker the further behind it is.
const CATCH_UP := 0.25
const CATCH_UP_SHARE := 0.6
const ALREADY_THERE := 23.0

# sun_height is in degrees, and sun_side turns from the left of the screen (0) to behind the road (1).
# After dark the same light is the moon.
const KEYS := [
	{"hour": 5.0, "sun": Color("8fa3e0"), "sun_energy": 0.0, "sun_height": 40.0, "sun_side": 0.1, "ambient": Color("8a8fd0"), "ambient_energy": 0.5, "sky": Color("34407c"), "horizon": Color("b06a80"), "lamps": 1.0, "stars": 0.6},
	{"hour": 7.0, "sun": Color("ffd0a0"), "sun_energy": 0.7, "sun_height": 32.0, "sun_side": 0.1, "ambient": Color("c4b8d8"), "ambient_energy": 0.52, "sky": Color("7fb0d0"), "horizon": Color("f7c48a"), "lamps": 0.0, "stars": 0.0},
	{"hour": 12.0, "sun": Color("fff0d2"), "sun_energy": 0.66, "sun_height": 62.0, "sun_side": 0.1, "ambient": Color("c9cbe0"), "ambient_energy": 0.52, "sky": Color("5f9fd0"), "horizon": Color("cfe3d8"), "lamps": 0.0, "stars": 0.0},
	{"hour": 14.5, "sun": Color("ffeac0"), "sun_energy": 0.66, "sun_height": 48.0, "sun_side": 0.2, "ambient": Color("c9c4da"), "ambient_energy": 0.52, "sky": Color("67a1cd"), "horizon": Color("e6dfc0"), "lamps": 0.0, "stars": 0.0},
	{"hour": 16.6, "sun": Color("ffd79c"), "sun_energy": 0.72, "sun_height": 27.0, "sun_side": 0.35, "ambient": Color("bba9cc"), "ambient_energy": 0.52, "sky": Color("7596c4"), "horizon": Color("fbd08a"), "lamps": 0.0, "stars": 0.0},
	{"hour": 17.7, "sun": Color("ffa860"), "sun_energy": 0.85, "sun_height": 14.0, "sun_side": 0.5, "ambient": Color("a98fc0"), "ambient_energy": 0.5, "sky": Color("6a6aa8"), "horizon": Color("ffab52"), "lamps": 0.25, "stars": 0.0},
	{"hour": 18.4, "sun": Color("ec8c62"), "sun_energy": 0.65, "sun_height": 9.0, "sun_side": 0.6, "ambient": Color("8c74b4"), "ambient_energy": 0.5, "sky": Color("45407c"), "horizon": Color("fb7a44"), "lamps": 1.0, "stars": 0.1},
	{"hour": 18.9, "sun": Color("c05a5a"), "sun_energy": 0.0, "sun_height": 8.0, "sun_side": 0.65, "ambient": Color("7068b4"), "ambient_energy": 0.48, "sky": Color("2e2f66"), "horizon": Color("b8506a"), "lamps": 1.0, "stars": 0.5},
	{"hour": 19.0, "sun": Color("8fa3e0"), "sun_energy": 0.0, "sun_height": 45.0, "sun_side": 0.1, "ambient": Color("6c67b4"), "ambient_energy": 0.48, "sky": Color("2b2c62"), "horizon": Color("a84a6a"), "lamps": 1.0, "stars": 0.6},
	{"hour": 19.6, "sun": Color("8fa3e0"), "sun_energy": 0.3, "sun_height": 45.0, "sun_side": 0.1, "ambient": Color("5a5fb0"), "ambient_energy": 0.46, "sky": Color("1c1f4a"), "horizon": Color("5a3a6a"), "lamps": 1.0, "stars": 1.0},
	{"hour": 22.0, "sun": Color("8fa3e0"), "sun_energy": 0.32, "sun_height": 45.0, "sun_side": 0.1, "ambient": Color("5a5fb0"), "ambient_energy": 0.45, "sky": Color("171a3e"), "horizon": Color("343260"), "lamps": 1.0, "stars": 1.0},
]
const STORM_GREY := Color("6d7d8c")
# Clouds spread the daylight out, so there is less sun and more of everything else.
const STORM_GLOOM_LIFT := 0.3
const HOT_HAZE := Color("ffd27a")


static func hour(view: Dictionary) -> float:
	match view.phase:
		"prep":
			return lerpf(PREP[0], PREP[1], clampf(view.clock / Tuning.PREP_SECONDS, 0.0, 1.0))
		"dusk":
			return lerpf(DUSK[0], DUSK[1], clampf(view.clock / Tuning.DUSK_SECONDS, 0.0, 1.0))
		"practice":
			return PRACTICE
	return FIRST_MORNING if view.last_night.is_empty() else NIGHT


# One frame closer to the hour it should be. Always forward, so a new day comes round through the dawn.
static func toward(shown: float, target: float, seconds: float) -> float:
	var ahead := fposmod(target - shown, 24.0)
	if ahead > ALREADY_THERE:
		return shown
	var step := (CATCH_UP + ahead * CATCH_UP_SHARE) * seconds
	return target if step >= ahead else fposmod(shown + step, 24.0)


# Everything in KEYS for this hour, and rain.
static func at(time: float, weather: String) -> Dictionary:
	var out := _between(time)
	out.rain = weather == "storm"
	if weather == "storm":
		out.sun_energy *= 0.35
		out.ambient = out.ambient.lerp(STORM_GREY, 0.35)
		out.ambient_energy += STORM_GLOOM_LIFT
		out.sky = out.sky.lerp(STORM_GREY.darkened(0.35), 0.6) * Color(out.ambient_energy + 0.4, out.ambient_energy + 0.4, out.ambient_energy + 0.4)
		out.horizon = out.horizon.lerp(STORM_GREY, 0.45)
		out.lamps = maxf(out.lamps, 0.45)
		out.stars = 0.0
	elif weather == "hot":
		out.sun = out.sun.lerp(HOT_HAZE, 0.3)
		out.horizon = out.horizon.lerp(HOT_HAZE, 0.35)
	return out


static func _between(time: float) -> Dictionary:
	var before: Dictionary = KEYS.back()
	var after: Dictionary = KEYS[0]
	for key in KEYS:
		if key.hour <= time:
			before = key
		else:
			after = key
			break
	if time < KEYS[0].hour:
		before = KEYS.back()
	var share := fposmod(time - before.hour, 24.0) / fposmod(after.hour - before.hour, 24.0)
	var out := {}
	for name in before:
		out[name] = lerp(before[name], after[name], share)
	return out
