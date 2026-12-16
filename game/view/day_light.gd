class_name DayLight
extends RefCounted

# What time it looks like, and the light that goes with it.

# Hours a second while the light catches up, and how much quicker the further behind it is.
const CATCH_UP := 0.25
const CATCH_UP_SHARE := 0.6
const ALREADY_THERE := 23.0

# sun_height is in degrees, and sun_side turns from the left of the screen (0) to behind the road (1).
# After dark the same light is the moon. dark is how far the night has closed in: 0 at dusk, 1 once it's late.
# The 2.0 key is only there to hold dark at 1 through the small hours; the rest of it is the line from 22.0 to 5.0. In the
# same way the 21.0 key only says the night is fully dark by 9 pm; the rest of it is the line from 19.6 to 22.0.
const KEYS := [
	{"hour": 2.0, "sun": Color(0.4448, 0.5434, 0.8919), "sun_energy": 0.2357, "sun_height": 42.14, "sun_side": 0.1, "ambient": Color(0.4605, 0.4801, 0.7619), "ambient_energy": 0.4786, "sky": Color(0.1552, 0.1871, 0.3821), "horizon": Color(0.4818, 0.3216, 0.4482), "lamps": 1.0, "dark": 1.0, "stars": 0.7714},
	{"hour": 5.0, "sun": Color("8fa3e0"), "sun_energy": 0.0, "sun_height": 40.0, "sun_side": 0.1, "ambient": Color("8a8fd0"), "ambient_energy": 0.5, "sky": Color("34407c"), "horizon": Color("b06a80"), "lamps": 1.0, "dark": 0.6, "stars": 0.6},
	{"hour": 7.0, "sun": Color("ffd0a0"), "sun_energy": 0.7, "sun_height": 32.0, "sun_side": 0.1, "ambient": Color("c4b8d8"), "ambient_energy": 0.52, "sky": Color("7fb0d0"), "horizon": Color("f7c48a"), "lamps": 0.0, "dark": 0.0, "stars": 0.0},
	{"hour": 12.0, "sun": Color("fff0d2"), "sun_energy": 0.66, "sun_height": 62.0, "sun_side": 0.1, "ambient": Color("c9cbe0"), "ambient_energy": 0.52, "sky": Color("5f9fd0"), "horizon": Color("cfe3d8"), "lamps": 0.0, "dark": 0.0, "stars": 0.0},
	{"hour": 14.5, "sun": Color("ffeac0"), "sun_energy": 0.66, "sun_height": 48.0, "sun_side": 0.2, "ambient": Color("c9c4da"), "ambient_energy": 0.52, "sky": Color("67a1cd"), "horizon": Color("e6dfc0"), "lamps": 0.0, "dark": 0.0, "stars": 0.0},
	{"hour": 16.6, "sun": Color("ffd79c"), "sun_energy": 0.72, "sun_height": 27.0, "sun_side": 0.35, "ambient": Color("bba9cc"), "ambient_energy": 0.52, "sky": Color("7596c4"), "horizon": Color("fbd08a"), "lamps": 0.0, "dark": 0.0, "stars": 0.0},
	{"hour": 17.7, "sun": Color("ffa860"), "sun_energy": 0.85, "sun_height": 14.0, "sun_side": 0.5, "ambient": Color("a98fc0"), "ambient_energy": 0.5, "sky": Color("6a6aa8"), "horizon": Color("ffab52"), "lamps": 0.25, "dark": 0.0, "stars": 0.0},
	{"hour": 18.4, "sun": Color("ec8c62"), "sun_energy": 0.65, "sun_height": 9.0, "sun_side": 0.6, "ambient": Color("8c74b4"), "ambient_energy": 0.5, "sky": Color("45407c"), "horizon": Color("fb7a44"), "lamps": 1.0, "dark": 0.0, "stars": 0.1},
	{"hour": 18.9, "sun": Color("c05a5a"), "sun_energy": 0.0, "sun_height": 8.0, "sun_side": 0.65, "ambient": Color("7068b4"), "ambient_energy": 0.48, "sky": Color("2e2f66"), "horizon": Color("b8506a"), "lamps": 1.0, "dark": 0.0, "stars": 0.5},
	{"hour": 19.0, "sun": Color("8fa3e0"), "sun_energy": 0.0, "sun_height": 45.0, "sun_side": 0.1, "ambient": Color("6c67b4"), "ambient_energy": 0.48, "sky": Color("2b2c62"), "horizon": Color("a84a6a"), "lamps": 1.0, "dark": 0.0, "stars": 0.6},
	{"hour": 19.6, "sun": Color("4a6ae8"), "sun_energy": 0.3, "sun_height": 45.0, "sun_side": 0.1, "ambient": Color("5a5fb0"), "ambient_energy": 0.46, "sky": Color("1c1f4a"), "horizon": Color("5a3a6a"), "lamps": 1.0, "dark": 0.5, "stars": 1.0},
	{"hour": 21.0, "sun": Color("4a6ae8"), "sun_energy": 0.4458, "sun_height": 45.0, "sun_side": 0.1, "ambient": Color("5a5fb0"), "ambient_energy": 0.4542, "sky": Color(0.0984, 0.1101, 0.2627), "horizon": Color(0.266, 0.2092, 0.3928), "lamps": 1.0, "dark": 1.0, "stars": 1.0},
	{"hour": 22.0, "sun": Color("4a6ae8"), "sun_energy": 0.55, "sun_height": 45.0, "sun_side": 0.1, "ambient": Color("5a5fb0"), "ambient_energy": 0.45, "sky": Color("171a3e"), "horizon": Color("343260"), "lamps": 1.0, "dark": 1.0, "stars": 1.0},
]


# One frame closer to the hour it should be. Always forward, so a new day comes round through the dawn.
static func toward(shown: float, target: float, seconds: float) -> float:
	var ahead := fposmod(target - shown, 24.0)
	if ahead > ALREADY_THERE:
		return shown
	var step := (CATCH_UP + ahead * CATCH_UP_SHARE) * seconds
	return target if step >= ahead else fposmod(shown + step, 24.0)


# Everything in KEYS for this hour.
static func at(time: float) -> Dictionary:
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
