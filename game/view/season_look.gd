class_name SeasonLook
extends RefCounted

# What the land looks like on a day: its grass, what's in flower, the morning mist, and how the daylight changes. It's all worked out from
# the day, so every PC has the same and nothing's sent. show() hands the colours to every shader at once: see season.gdshaderinc. Main does
# that when the day turns, which is behind the morning card, and nothing's looked at again till the next one.

# How many mornings a season takes to come on.
const COMES_ON := 5
# grass is the ground's four greens, darkest first, and dry the patches that are drying out. blades is what the green of long grass and
# weeds goes to, and turns how far, with bushes turning less (see Blocks.bush).
# flowers is how many wildflowers are out. wattle goes from -1, with every one green, to 0, with every one covered in gold. jacarandas is how far
# they've gone from green to purple, and mist how thick it is first thing.
# crisp and rain_lifts are by day only, so dusk's the same all year: see SkyLight. rain_lifts is how much less rain darkens the day,
# as grass this deep a green would go black. cicadas is how loud they are in the heat.
# Every colour's picked for what it comes out as once it's lit and made one of the game's few colours: a little redder and a dry patch is
# the orange that's kept for what's ripe.
const TODAY := {"grass": [Color(0.33, 0.48, 0.27), Color(0.43, 0.57, 0.30), Color(0.49, 0.62, 0.31), Color(0.60, 0.68, 0.36)],
	"dry": Color(0.70, 0.66, 0.42), "blades": Color(0.60, 0.68, 0.36), "turns": 0.0, "flowers": 0.0, "wattle": -1.0, "jacarandas": 0.0,
	"mist": 0.0, "crisp": 0.0, "rain_lifts": 0.0, "cicadas": 1.0}
const AUTUMN := {"grass": [Color(0.33, 0.48, 0.27), Color(0.43, 0.57, 0.30), Color(0.50, 0.62, 0.31), Color(0.61, 0.68, 0.42)],
	"dry": Color(0.68, 0.67, 0.53), "cicadas": 0.5}
# The end of it, with the gold coming in from the edges of every patch.
const LATE_AUTUMN := {"grass": [Color(0.34, 0.47, 0.26), Color(0.47, 0.56, 0.29), Color(0.55, 0.62, 0.32), Color(0.76, 0.72, 0.57)],
	"dry": Color(0.76, 0.72, 0.57), "blades": Color(0.76, 0.72, 0.55), "turns": 0.35, "wattle": -0.45, "cicadas": 0.2}
const WINTER := {"grass": [Color(0.52, 0.53, 0.40), Color(0.62, 0.62, 0.47), Color(0.69, 0.68, 0.52), Color(0.76, 0.74, 0.58)],
	"dry": Color(0.78, 0.76, 0.62), "blades": Color(0.84, 0.80, 0.60), "turns": 0.85, "wattle": 0.0, "mist": 1.0, "crisp": 1.0, "cicadas": 0.0}
const SPRING := {"grass": [Color(0.33, 0.50, 0.27), Color(0.44, 0.60, 0.30), Color(0.52, 0.66, 0.32), Color(0.62, 0.70, 0.46)],
	"dry": Color(0.65, 0.68, 0.51), "flowers": 1.0, "wattle": -0.8, "jacarandas": 1.0, "cicadas": 0.5}
const SUMMER := {"grass": [Color(0.54, 0.62, 0.36), Color(0.61, 0.68, 0.42), Color(0.68, 0.67, 0.51), Color(0.72, 0.71, 0.59)],
	"dry": Color(0.77, 0.75, 0.60), "blades": Color(0.80, 0.80, 0.57), "turns": 0.6, "wattle": -1.0, "cicadas": 1.25}
const THE_WET := {"grass": [Color(0.33, 0.48, 0.28), Color(0.37, 0.52, 0.29), Color(0.42, 0.60, 0.30), Color(0.53, 0.65, 0.33)],
	"dry": Color(0.52, 0.60, 0.33), "blades": Color(0.36, 0.62, 0.30), "turns": 0.75, "wattle": -1.0, "rain_lifts": 1.0}
# The days of the year it's just so, and it goes evenly from each to the next.
const YEAR := {5: AUTUMN, 18: AUTUMN, 30: LATE_AUTUMN, 35: WINTER, 60: WINTER, 65: SPRING, 90: SPRING, 95: SUMMER, 100: SUMMER,
	105: THE_WET, 120: THE_WET}
# The ground turns a patch at a time, by its slow noise: how high that is over a fifth more of the land each time. See grass_today in
# season.gdshaderinc.
const FIFTHS := [0.0, 0.34, 0.455, 0.565, 0.68, 1.0]


# How far out wattles and jacarandas are, as the shaders have it.
static var _blooms := Vector2(-1.0, 0.0)


# Everything in TODAY for that day, and was, next and share: the two looks it's between, and how much of the ground has turned. began is
# from Seasons.began: before it the land's as it always was, and it takes as long as a season does to come on from there.
static func of(day: int, began := 1) -> Dictionary:
	if day < began:
		return TODAY
	var settles := began + COMES_ON - 1
	if day < settles:
		return _between(TODAY, _in_year(settles), float(day - began + 1) / COMES_ON)
	return _in_year(day)


# Every shader on the land, in town and in the mine's yard.
static func show(look: Dictionary) -> void:
	var grass := Projection()
	for i in 4:
		grass[i] = _of(look.grass[i], 0.0)
	RenderingServer.global_shader_parameter_set("season_grass", grass)
	var share: float = look.get("share", 1.0)
	var next: Dictionary = look.get("next", look)
	var was: Dictionary = look.was if share < 1.0 else next
	var is_greener: bool = next.grass[2].r < was.grass[2].r
	var edge := _height_of(share if is_greener else 1.0 - share)
	RenderingServer.global_shader_parameter_set("season_was", _ground(was, edge))
	RenderingServer.global_shader_parameter_set("season_next", _ground(next, -1.0 if is_greener else 1.0))
	RenderingServer.global_shader_parameter_set("season_dry", _of(look.dry, look.flowers))
	RenderingServer.global_shader_parameter_set("season_blades", _of(look.blades, look.turns))
	_blooms = Vector2(look.wattle, look.jacarandas)
	RenderingServer.global_shader_parameter_set("season_blooms", _blooms)


# How much blossom there is on the one standing here now, from 0 to 1, for what blows off it.
static func blossom_on(what: String, foot: Vector2) -> float:
	return float(is_out(foot)) if what == "wattle" else _blooms.y if what == "jacaranda" else 0.0


# Whether the wattle standing here is in flower. The same sum as is_out_at in tree.gdshader, so change both together.
static func is_out(foot: Vector2) -> bool:
	const WHOLE := 0xffffffff
	var tile := Vector2i(foot.floor())
	var luck := ((tile.x * 374761393) & WHOLE) + ((tile.y * 668265263) & WHOLE) & WHOLE
	luck = ((luck ^ (luck >> 13)) * 1274126177) & WHOLE
	luck = (luck ^ (luck >> 16)) & 1023
	return luck < (_blooms.x + 1.0) * 1024.0


static func _in_year(day: int) -> Dictionary:
	var at := posmod(day - 1, Seasons.YEAR) + 1
	var days := YEAR.keys()
	# The year goes round, so the first of autumn's still partly the wet.
	var before: int = days.back() - Seasons.YEAR
	for after: int in days:
		if at <= after:
			return _between(YEAR[posmod(before - 1, Seasons.YEAR) + 1], YEAR[after], float(at - before) / (after - before))
		before = after
	return TODAY.merged(YEAR[days.back()], true)


# Whatever a season doesn't say is as it is in TODAY.
static func _between(a: Dictionary, b: Dictionary, share: float) -> Dictionary:
	var out := {}
	for key: String in TODAY:
		var from: Variant = a.get(key, TODAY[key])
		var to: Variant = b.get(key, TODAY[key])
		out[key] = range(from.size()).map(func(i: int) -> Color: return from[i].lerp(to[i], share)) if from is Array else lerp(from, to, share)
	return out.merged({"was": TODAY.merged(a, true), "next": TODAY.merged(b, true), "share": share})


# As season_was and season_next are.
static func _ground(look: Dictionary, last: float) -> Projection:
	var out := Projection()
	for i in 4:
		out[i] = _of(look.grass[i], [look.dry.r, look.dry.g, look.dry.b, last][i])
	return out


# How high the noise is over the first share of the land.
static func _height_of(share: float) -> float:
	var fifth := mini(int(share * 5.0), 4)
	return lerpf(FIFTHS[fifth], FIFTHS[fifth + 1], share * 5.0 - fifth)


static func _of(color: Color, last: float) -> Vector4:
	return Vector4(color.r, color.g, color.b, last)
