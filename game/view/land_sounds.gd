class_name LandSounds
extends RefCounted

# What can be heard on the land: work landing, boots, doors, benches, the highway, and whatever lives in the bush. It goes by
# what's drawn and what's in the news, so everyone hears the same things from where they stand.

const FELLED := ["gum", "wattle"]
const STONES := ["stone", "gravel", "bricks", "copper_bits", "copper_bars", "tin_bits", "iron_ore", "iron_bits", "iron_bars", "coal", "asphalt"] + Things.MOULDS + Things.ROUGH
const LEAFY := ["grass", "flowers", "sticks", "lettuces", "pineapples"] + Things.SEEDS
const BRUSHES := ["bush", "sapling"]
const MOWN := ["grass", "weeds", "flowers"]
const BROKEN := ["rock", "boulder"]
# What's heard while each of these is made, and how many seconds apart.
const MAKING := {"planks": ["saw", 0.62], "bricks": ["chisel", 0.48], "wood": ["saw", 0.62], "hoe": ["mallet", 0.55], "watering_can": ["mallet", 0.55], "flashlight": ["mallet", 0.55], "water_bottle": ["mallet", 0.55], "sticks": ["break_stick", 0.8], "gravel": ["crush", 0.62], "copper_sheets": ["mallet", 0.55], "copper_can": ["mallet", 0.55], "mine_lantern": ["mallet", 0.55], "charcoal": ["cloth", 1.1]}
# After this many of those in a row they're quieter, and further apart.
const LOUD_STROKES := 5
const QUIET_STROKE := 0.4
# Someone else chopping at a prep table: how often, and how loud.
const KNIFE_EVERY := 0.5
const KNIFE_LOUD := 0.3
const QUIET_EVERY := 1.7
const ON_PATHS := {"gravel_path": "step_gravel", "stone_path": "step_stone", "deck": "step_boards", "timber_floor": "step_boards", "stone_floor": "step_stone"}
# The sum of these is how much quieter other people's boots are, so a crowd isn't a stampede.
const MY_BOOTS := 0.75
const THEIR_BOOTS := 0.5
# What hanging a string of lights sounds like.
const HUNG := "moved"
# How many vehicles can be heard at once, nearest first, and how far.
const MOST_VEHICLES := 4
const ROAD_HALF_AT := 10.0
const ROAD_GONE_AT := 46.0
# How much an engine going flat out past me bends up and down, as a share.
const BENDS := 0.085
# How far off someone on the road gets tooted at, and how long before the same car does it again.
const TOOTS_FROM := 15.0
const TOOTS_AGAIN := 5.0
const BIG := ["semi", "truck", "tanker"]
# What calls out, when, and how many seconds between.
const CALLS := [
	{"name": "marsh_frog", "from": 18.5, "to": 4.5, "every": Vector2(5.0, 16.0)},
	{"name": "banjo_frog", "from": 19.0, "to": 4.0, "every": Vector2(9.0, 30.0)},
	{"name": "boobook", "from": 20.0, "to": 4.5, "every": Vector2(45.0, 120.0)},
	{"name": "whipbird", "from": 5.5, "to": 17.5, "every": Vector2(40.0, 130.0)},
]
const CALLS_FROM := Vector2(9.0, 18.0)
# How loud rain and wind are, and how much of it comes through a roof.
const WEATHER_LOUD := 0.5
# The leaves on a still day, and how far the wind in a storm goes up and down with the gusts.
const LEAVES_LEAST := 0.4
const STORM_GUSTS := 0.35
const UNDER_A_ROOF := 0.4
# Down the mine, how many seconds between drips, how far off they are, and how loud.
const DRIPS_EVERY := Vector2(3.5, 12.0)
const DRIPS_FROM := Vector2(2.0, 9.0)
const DRIPS_LOUD := 0.8
const CREAKS_EVERY := Vector2(14.0, 38.0)
const CREAKS_LOUD := 0.7
# Water out of a can, or into one: a moment of the light rain, higher, as there's no sound of its own. A row goes on a little
# longer for each tile.
const SPLASH := "rain_light"
const SPLASH_SECONDS := 0.5
const SPLASH_EACH := 0.08
const LOAD_SECONDS := 2.0
const SPLASH_LOUD := 0.9
const SPLASH_HIGH := 1.5
# The rain in a downpipe: the same sound again, low and hollow.
const GURGLE_LOUD := 0.45
const GURGLE_HIGH := 0.55
# The fryer's oil, by its cue (see Frying.cue): how loud and how high. Busy while it's raw; thick and low when chips want a
# shake; quiet and slow once it's cooked; and spitting as it smokes.
const FRY_CUES := {"busy": Vector2(1.0, 1.0), "thick": Vector2(0.45, 0.8), "calm": Vector2(0.35, 1.15), "smoking": Vector2(0.55, 0.9)}
# How many fryers' oil can be heard at once, nearest first. Smoke alarms are never cut.
const MOST_FRYERS := 3
# A fryer's news, and what it sounds like.
const FRYER_NEWS := {"put_in": "put_leafy", "lower": "plunge", "shake": "basket", "lift": "lifted"}
const FURNACE_NEWS := {"load": "put_stone", "pour": "plunge", "take": "lifted", "break": "crumble"}
# How loud a furnace's fire is, next to a campfire.
const FURNACE_LOUD := 0.6
# The smoke alarm is full anywhere in its zone, and fades to nothing this many tiles past the zone's edge. One outside every
# zone fades over as far from the fryer.
const ALARM_FADES := 4.0

var _sounds: Sounds
var _folks: Folks
var _highway: Highway
var _houses: Houses
var _builds: Builds
var _luck := RandomNumberGenerator.new()
var _steps := {}
var _until_stroke := {}
var _until_chop := {}
var _until_clang := {}
var _strokes := {}
var _until_call := {}
var _doing := {}
var _asleep := {}
var _tooted := {}
var _now := 0.0
var _until_drip := 4.0
var _until_creak := 12.0
# The water being heard now: {at, until}, or {}.
var _splash := {}
# Where every downpipe and spout is, from Houses. Main sets it.
var downpipes: Array[Vector2] = []
# How loud the cicadas are at this time of year. Main sets it, from SeasonLook.
var cicadas := 1.0
# How hard the wind's blowing where I am and how much of a gust there is, both from 0 to 1. Main sets them, from Breeze.
var breeze := 0.0
var gust := 0.0
# The cook clock as the fryers were last heard at. See FryerLook.steady().
var _cooked := 0.0


func _init(sounds: Sounds, folks: Folks, highway: Highway, houses: Houses, builds: Builds) -> void:
	_sounds = sounds
	_folks = folks
	_highway = highway
	_houses = houses
	_builds = builds
	_luck.randomize()
	houses.door_moved.connect(func(at, is_opening): _sounds.play_at("door_open" if is_opening else "door_close", at))
	builds.goods_moved.connect(func(at, item): _sounds.play_at(put(item), at, 0.55))
	for call in CALLS:
		_until_call[call.name] = _luck.randf_range(call.every.x, call.every.y)


func clear() -> void:
	for list in [_steps, _until_stroke, _strokes, _doing, _asleep, _tooted, _splash]:
		list.clear()
	_cooked = 0.0


# Whether a sale's heard: only when something was paid.
static func rings_up(news: Dictionary) -> bool:
	return news.get("paid", 0) > 0


# What putting some of this down sounds like.
static func put(item: String) -> String:
	return "put_stone" if item in STONES else "put_leafy" if item in LEAFY else "put_wood"


# What a tool going into this sounds like, the last time or any other.
static func hit(what: String, is_last: bool) -> String:
	if what in BROKEN:
		return "crumble" if is_last else "pick"
	return "brush" if what in BRUSHES else "scythe" if what in MOWN else "chop"


# A string of lights hung: where it's heard from, its middle. null if it's gone again.
static func hung_at(state: Dictionary, news: Dictionary) -> Variant:
	var string: Variant = state.get("strings", {}).get(news.get("id"))
	if not string is Dictionary or not Strings.is_hook(state, string.from) or not Strings.is_hook(state, string.to):
		return null
	return Strings.middle(state, string)

# Where a planned move's heard once it's made: the middle of what moved, where it is now. null if none of it's there.
static func moved_at(state: Dictionary, news: Dictionary) -> Variant:
	var half: Vector2i = news.off * 2 if news.get("off") is Vector2i else Vector2i.ZERO
	var sum := Vector2.ZERO
	var many := 0
	for id in news.get("ids", []):
		if state.builds.has(id):
			sum += Plot.middle_of(state.builds[id])
			many += 1
	for at: Vector2i in news.get("ats", []):
		sum += Edges.middle(at + half)
		many += 1
	return sum / many if many > 0 else null


# Where water's heard for this news, and for how long: {at, seconds}, or {} if it's not about water.
static func splash_of(state: Dictionary, news: Dictionary) -> Dictionary:
	match news.do:
		"tended":
			if news.does == "water":
				return {"at": _middle(news.cell), "seconds": SPLASH_SECONDS}
		"watered":
			var cells: Array = news.cells
			if not cells.is_empty():
				var middle := Vector2.ZERO
				for cell: Vector2i in cells:
					middle += _middle(cell)
				return {"at": middle / cells.size(), "seconds": SPLASH_SECONDS + SPLASH_EACH * cells.size()}
		"poured", "drank":
			if state.builds.has(news.id):
				return {"at": Plot.middle_of(state.builds[news.id]), "seconds": SPLASH_SECONDS}
		# A whole load of water going in.
		"water_came":
			if news.many > 0 and state.builds.has(news.id):
				return {"at": Plot.middle_of(state.builds[news.id]), "seconds": LOAD_SECONDS}
	return {}


func hear(news: Dictionary) -> void:
	var state := Session.state
	# A planned move is a lot of changes at once, heard as one.
	if news.get("moved", false) and news.do != "moved":
		return
	var splash := splash_of(state, news)
	if not splash.is_empty():
		var at: Vector2 = splash.at
		var seconds: float = splash.seconds
		_splash = {"at": at, "until": _now + seconds}
		return
	match news.do:
		"hit":
			if news.is_first:
				var at := _middle(news.cell)
				_sounds.play_at(hit(news.what, news.is_last), at)
				if news.is_last and news.what in FELLED:
					_sounds.play_at("timber", at, 1.0, 1.0 if news.what == "gum" else 1.25)
		"tended":
			var at := _middle(news.cell)
			if news.does in Farming.DIGS + ["clear"]:
				_sounds.play_at("step_gravel", at, 1.5, 0.62)
			else:
				_sounds.play_at("put_leafy", at, 1.0, 1.0 if news.does == "plant" else 1.2)
		"lark":
			_sounds.play_at("cloth", news.at)
			if news.what == "thrown":
				(Engine.get_main_loop() as SceneTree).create_timer(Larks.FLIES).timeout.connect(func(): _sounds.play_at("thud", news.at))
		"knocked":
			_sounds.play_at("thud", news.at)
		"delivered":
			if state.builds.has(news.id):
				_sounds.play_at("stacked", _build_at(news.id), 1.0, 1.0, 0.3)
		"ordered":
			_sounds.play("pencil")
		"bigger_tank":
			if state.builds.has(news.id):
				_sounds.play_at("finished", _build_at(news.id))
		"moved":
			var at: Variant = moved_at(state, news)
			if at != null:
				_sounds.play_at("finished", at)
		"move_tap":
			_sounds.play_at("hammer", news.at)
		"tap":
			if state.builds.has(news.id):
				_sounds.play_at("finished" if news.is_last else "hammer", _build_at(news.id))
		"placed":
			if state.builds.has(news.id):
				var build: Dictionary = state.builds[news.id]
				_sounds.play_at(put(build.slots[0].item) if Things.is_pile(build.what) and build.slots[0] != null else "moved", _build_at(news.id))
		"removed":
			_sounds.play_at("pulled_down", Plot.middle_of(news))
		"hung":
			var at: Variant = hung_at(state, news)
			if at != null:
				_sounds.play_at(HUNG, at)
		"piece":
			if news.piece != null:
				_sounds.play_at("piece_stone" if "stone" in news.piece.what else "piece_timber", Edges.middle(news.at))
		"roof":
			_sounds.play_at("finished", Vector2(news.at) + Vector2.ONE * 0.5)
		"unroof":
			_sounds.play_at("pulled_down", Vector2(news.at) + Vector2.ONE * 0.5)
		"piece_removed":
			_sounds.play_at("pulled_down", Edges.middle(news.at))
		"plans":
			if not news.list.is_empty():
				_sounds.play_at("rub_out" if news.what == "" else "pencil", Edges.middle(news.list[0]))
		"wanted":
			if news.want != null:
				_sounds.play_at("pencil", Plot.middle_of(news.want))
		"made":
			if news.is_last:
				var at: Variant = _work_at(news.who)
				if at != null:
					_sounds.play_at("stacked" if news.who is int else put(news.item), at)
		"sale":
			# The money's everyone's, so everyone hears it, wherever they are. Nothing paid, no ca-ching.
			if rings_up(news):
				_sounds.play_at("ca_ching", news.at, 1.0, 1.0, 0.4)
		"bell":
			_sounds.play_at("bell", news.at, 1.0, 1.0, 0.5)
		"toot":
			_sounds.play_at("toot", news.at, 1.2, 0.72 if news.get("kind", "car") in BIG else 1.0)
		"made_dish":
			_sounds.play_at("stacked", news.get("at", Vector2.ZERO))
		"fryer":
			if FRYER_NEWS.has(news.did):
				_sounds.play_at(FRYER_NEWS[news.did], news.at, 0.7 if news.did == "put_in" else 1.0)
		"oven":
			_sounds.play_at("put_stone" if news.did == "put_in" else "lifted", news.at, 0.8)
		# Whoever's milling hears their own stones from the mill's strip.
		"milled":
			if news.by != Session.me:
				_sounds.play_at("crush", news.at, 0.6)
		"scrap_left":
			_sounds.play_at("put_stone", news.at, 0.8)
		"scrapped":
			if news.by != Session.me:
				_sounds.play_at("put_stone", news.at, 0.7)
		# Mine are the furnace strip's.
		"furnace":
			if news.by != Session.me and FURNACE_NEWS.has(news.did):
				_sounds.play_at(FURNACE_NEWS[news.did], news.at, 0.7)
		"heated":
			if news.by != Session.me:
				_sounds.play_at("cloth", news.at, 0.6)
		"sharpened":
			if news.by != Session.me:
				_sounds.play_at("finished", news.at, 0.6)
		# A lifted batch tipping into a hotbox.
		"fried":
			if news.get("to_hotbox", 0) > 0:
				_sounds.play_at("put_leafy", news.at, 1.0, 0.85)
		"emptied":
			if news.money > 0:
				_sounds.play("ca_ching")
		"shop":
			_sounds.play("sign")
		"came":
			if news.name != Session.me:
				_sounds.play("knock")
		"went":
			_sounds.play("car_door", 0.5)
		# What's kept under the old name starts again under the new one.
		"renamed":
			for list in [_steps, _until_stroke, _until_chop, _until_clang, _strokes, _asleep]:
				list.erase(news.from)
		"person":
			var is_asleep: bool = state.people[news.name].asleep
			if _asleep.get(news.name, is_asleep) != is_asleep and _folks.places().has(news.name):
				_sounds.play_at("cloth", _folks.places()[news.name])
			_asleep[news.name] = is_asleep
		"morning":
			_sounds.play("cloth")
			_sounds.play("whipbird")


# Once a frame, while nothing's paused. shut is how far indoors I am, from 0 to 1.
func step(seconds: float, hour: float, weather: WeatherView, shut: float) -> void:
	_now += seconds
	_hear_boots(_highway.steps(), func(at: Vector2) -> String: return underfoot(Session.state, at))
	_hear_work(seconds)
	_hear_prep(seconds)
	_hear_road()
	_hear_bush(seconds, fposmod(hour, 24.0), weather.wet)
	var heard := weather_at(weather.wet, weather.heavy, weather.storm, shut, gust)
	for name in heard:
		_sounds.keep(name, name, heard[name])
	var fire: Variant = null
	if hour >= Builds.FIRE_FROM or hour < Builds.FIRE_TO:
		for build in Session.state.builds.values():
			if build.what == "campfire" and build.left <= 0:
				var at := Plot.middle_of(build)
				if fire == null or at.distance_squared_to(_sounds.ears) < fire.distance_squared_to(_sounds.ears):
					fire = at
	if fire != null:
		_sounds.keep("fire", "fire", _sounds.loudness(fire), 1.0, fire)
	_hear_water(seconds, hour, weather.wet)
	_hear_downpipes(weather.wet, shut)
	if not _splash.is_empty():
		var at: Vector2 = _splash.at
		if _now < _splash.until:
			_sounds.keep("splash", SPLASH, _sounds.loudness(at) * SPLASH_LOUD, SPLASH_HIGH, at)
		else:
			_splash = {}
	var grill: Variant = null
	for id in Builds.cooked_on(Session.state, _highway.grilling()):
		var at := Plot.middle_of(Session.state.builds[id])
		if grill == null or at.distance_squared_to(_sounds.ears) < grill.distance_squared_to(_sounds.ears):
			grill = at
	if grill != null:
		_sounds.keep("sizzle", "sizzle", _sounds.loudness(grill) * 0.7, 1.0, grill)
	_hear_fryers()
	_hear_metal(seconds)


# The fire in the nearest furnace with something in its pot, and friends at their spanners, bellows and mallets.
func _hear_metal(seconds: float) -> void:
	var fire: Variant = null
	for id in _builds.furnaces:
		var build: Variant = Session.state.builds.get(id)
		if Smelting.is_furnace(build) and not Smelting.pot(build).is_empty():
			var at := Plot.middle_of(build)
			if fire == null or at.distance_squared_to(_sounds.ears) < fire.distance_squared_to(_sounds.ears):
				fire = at
	if fire != null:
		_sounds.keep("furnace", "fire", _sounds.loudness(fire) * FURNACE_LOUD, 1.0, fire)
	var working := _folks.at_metal()
	for who in _until_clang.keys():
		if not working.has(who):
			_until_clang.erase(who)
	for who in working:
		# What's being made at a bench is heard from the bench.
		if Session.state.get("hands_on", {}).get(who, {}).get("piece", 0) == Benches.PIECE:
			continue
		_until_clang[who] = _until_clang.get(who, 0.0) - seconds
		if _until_clang[who] <= 0.0:
			_until_clang[who] = _luck.randf_range(0.7, 1.1)
			_sounds.play_at({"spanner": "chisel", "mallet": "mallet"}.get(working[who][1], "cloth"), working[who][0], 0.35)


# The nearest MOST_FRYERS fryers' oil by its cue, and one smoke alarm for each zone with food about to burn in it. An alarm
# is kept by its zone, so it goes on when the fryer it's heard from changes; outside every zone, by its fryer.
func _hear_fryers() -> void:
	var state := Session.state
	_cooked = FryerLook.steady(Ages.cook_now, _cooked)
	var frying := []
	for id in _builds.fryers:
		var build: Variant = state.builds.get(id)
		if not build is Dictionary or build.left > 0:
			continue
		var cue := Frying.cue(build.get("basket", {}), _cooked)
		if cue != "":
			frying.append({"id": id, "cue": cue, "at": Plot.middle_of(build)})
	frying.sort_custom(func(a, b): return a.at.distance_squared_to(_sounds.ears) < b.at.distance_squared_to(_sounds.ears))
	for one in frying.slice(0, MOST_FRYERS):
		var how: Vector2 = FRY_CUES[one.cue]
		_sounds.keep("fry %d" % one.id, "fry", _sounds.loudness(one.at) * how.x, how.y, one.at)
	for alarm in Frying.alarms(state, _builds.fryers, _cooked):
		var key := "alarm zone %d" % alarm.zone if alarm.zone != 0 else "alarm %d" % alarm.id
		_sounds.keep(key, "smoke_alarm", alarm_loudness(state, alarm, _sounds.ears), 1.0, alarm.at)


# How loud a smoke alarm is from here: full in its zone, and nothing ALARM_FADES past its edge. Outside every zone, by how
# far from the fryer.
static func alarm_loudness(state: Dictionary, alarm: Dictionary, ears: Vector2) -> float:
	var far: float = ears.distance_to(alarm.at)
	if alarm.zone != 0:
		far = _from_zone(state, alarm.zone, ears)
	return clampf(1.0 - far / ALARM_FADES, 0.0, 1.0)


# How far from the nearest edge of a zone's tiles, 0 inside it.
static func _from_zone(state: Dictionary, zone: int, at: Vector2) -> float:
	if Zones.zone_at(state, Vector2i(at.floor())) == zone:
		return 0.0
	var least := INF
	for cell: Vector2i in state.get("zones", {}).get(zone, {}).get("cells", {}):
		var off := Vector2(maxf(maxf(cell.x - at.x, at.x - cell.x - 1.0), 0.0), maxf(maxf(cell.y - at.y, at.y - cell.y - 1.0), 0.0))
		least = minf(least, off.length())
	return least


# The rain in the nearest downpipe, or pouring from a flat roof's spout.
func _hear_downpipes(wet: float, shut: float) -> void:
	if wet <= 0.0 or downpipes.is_empty():
		return
	var near: Vector2 = downpipes.reduce(func(best, at): return at if at.distance_squared_to(_sounds.ears) < best.distance_squared_to(_sounds.ears) else best)
	_sounds.keep("gurgle", SPLASH, _sounds.loudness(near) * wet * GURGLE_LOUD * lerpf(1.0, UNDER_A_ROOF, shut), GURGLE_HIGH, near)


var _until_water := 3.0


# Frogs in a pond at night, and birds chattering at a birdbath in the morning, from the nearest one. The birds are only
# a soft chatter in the background, and keep out of the rain.
const CHATTER := 0.25
const CHATTER_EVERY := Vector2(7.0, 18.0)
const DRY_BELOW := 0.2


func _hear_water(seconds: float, hour: float, wet: float) -> void:
	_until_water -= seconds
	if _until_water > 0.0:
		return
	_until_water = _luck.randf_range(3.0, 9.0)
	var is_night := hour >= Builds.FROGS_FROM or hour < Builds.FROGS_TO
	var is_morning := hour >= Builds.BIRDS_FROM and hour < Builds.BIRDS_TO
	var what := "pond" if is_night else "birdbath" if is_morning and wet < DRY_BELOW else ""
	if what == "birdbath":
		_until_water = _luck.randf_range(CHATTER_EVERY.x, CHATTER_EVERY.y)
	var near: Variant = null
	for build in Session.state.builds.values():
		if build.what == what and build.left <= 0:
			var at := Plot.middle_of(build)
			if near == null or at.distance_squared_to(_sounds.ears) < near.distance_squared_to(_sounds.ears):
				near = at
	if near != null:
		_sounds.play_at("marsh_frog" if what == "pond" else "chirp", near, 1.0 if what == "pond" else CHATTER)


# In town: boots, mine and friends', on the town's ground, and the weather. Nothing at the stop is heard from there.
func step_in_town(seconds: float, weather: WeatherView, shut: float) -> void:
	_now += seconds
	_hear_boots({}, town_underfoot)
	var heard := weather_at(weather.wet, weather.heavy, weather.storm, shut, gust)
	for name in heard:
		_sounds.keep(name, name, heard[name])


# In the mine: boots, and the yard's weather and bush, which fade as I go in. underground is how dark it is, from 0 to 1. In there it's
# only boots on stone, and a drip now and then from somewhere in the tunnels, and in The Rust a creak.
func step_in_mine(seconds: float, hour: float, weather: WeatherView, underground: float) -> void:
	_now += seconds
	_hear_boots({}, mine_underfoot)
	var open := 1.0 - underground
	var heard := weather_at(weather.wet, weather.heavy, weather.storm, 0.0, gust)
	for name in heard:
		_sounds.keep(name, name, heard[name] * open)
	if underground < 0.5:
		_hear_bush(seconds, fposmod(hour, 24.0), weather.wet)
	_until_drip -= seconds * underground
	if _until_drip <= 0.0:
		_until_drip = _luck.randf_range(DRIPS_EVERY.x, DRIPS_EVERY.y)
		_sounds.play_at("drip", _sounds.ears + Vector2.from_angle(_luck.randf() * TAU) * _luck.randf_range(DRIPS_FROM.x, DRIPS_FROM.y), DRIPS_LOUD)
	# Further in, old timber somewhere takes the weight now and then.
	if underground > 0.0 and Mine.layer(Vector2i(_sounds.ears.floor())) >= Layers.RUST:
		_until_creak -= seconds
		if _until_creak <= 0.0:
			_until_creak = _luck.randf_range(CREAKS_EVERY.x, CREAKS_EVERY.y)
			_sounds.play_at("wheel", _sounds.ears + Vector2.from_angle(_luck.randf() * TAU) * _luck.randf_range(DRIPS_FROM.x, DRIPS_FROM.y), CREAKS_LOUD, _luck.randf_range(0.5, 0.68))


# What boots sound like in the mine: gravel in the yard, and stone past the mouth.
static func mine_underfoot(at: Vector2) -> String:
	return "step_stone" if Mine.is_underground(at) else "step_gravel"


# What boots sound like in town: boards in the shops, the footpaths and the road like stone, gravel out the back and grass
# everywhere else.
static func town_underfoot(at: Vector2) -> String:
	var cell := Vector2i(at.floor())
	var layout := Town.layout()
	if layout.floors.has(cell):
		return ON_PATHS.get(layout.floors[cell].what, "step_boards")
	if Rect2(Town.BITUMEN).has_point(at) or Town.FOOTPATHS.any(func(path): return Rect2(path).has_point(at)):
		return "step_stone"
	return "step_gravel" if at.y < Town.FOOTPATHS[0].position.y else "step_grass"


# Everyone drawn here, and others (the road's people at the stop), each step they take, by what's underfoot.
func _hear_boots(others: Dictionary, ground: Callable) -> void:
	var walkers := _folks.steps()
	walkers.merge(others)
	for who in _steps.keys():
		if not walkers.has(who):
			_steps.erase(who)
	for who in walkers:
		var one: Dictionary = walkers[who]
		if _steps.get(who, one.steps) != one.steps:
			_sounds.play_at(ground.call(one.at), one.at, MY_BOOTS if who is String and who == Session.me else THEIR_BOOTS)
		_steps[who] = one.steps


# What boots sound like here.
static func underfoot(state: Dictionary, at: Vector2) -> String:
	var cell := Vector2i(at.floor())
	if state.floors.has(cell):
		return ON_PATHS.get(state.floors[cell].what, "step_boards")
	for build in state.builds.values():
		if ON_PATHS.has(build.what) and build.cell == cell:
			return ON_PATHS[build.what]
	return "step_gravel" if at.y < 0.0 else "step_grass"


# Sawing and chipping away at every bench that's going, as fast as it is, and by hand. The one I'm working at makes its own sounds.
func _hear_work(seconds: float) -> void:
	var state := Session.state
	for who in _until_stroke.keys():
		if not state.work.has(who):
			_until_stroke.erase(who)
			_strokes.erase(who)
	for who in state.work:
		if not Making.is_going(state, who) or who is int and Session.me in Benches.working_at(state, who):
			continue
		_until_stroke[who] = _until_stroke.get(who, 0.0) - seconds
		var at: Variant = _work_at(who)
		if _until_stroke[who] > 0.0 or at == null:
			continue
		var how: Array = MAKING.get(state.work[who].jobs[0].item, ["mallet", 0.6])
		var quick := 1.0 if who is String else clampf(Making.pace_of(state, who), 0.2, 2.5)
		_until_stroke[who] = how[1] / quick * _luck.randf_range(0.85, 1.2)
		# Once everyone's heard it start, it's only there if you listen for it.
		_strokes[who] = _strokes.get(who, 0) + 1
		var is_settled: bool = _strokes[who] > LOUD_STROKES
		if is_settled and (who is String or quick < Benches.STAFF):
			_until_stroke[who] *= QUIET_EVERY
		_sounds.play_at(how[0], at, 0.9 * (QUIET_STROKE if is_settled else 1.0))


# A quiet knife on the board from anyone else making food by hand. My own board makes its own sounds.
func _hear_prep(seconds: float) -> void:
	var prepping: Dictionary = Session.state.get("prepping", {})
	for who in _until_chop.keys():
		if not prepping.has(who):
			_until_chop.erase(who)
	for who in prepping:
		if who == Session.me or not prepping[who].get("by_hand", false):
			continue
		_until_chop[who] = _until_chop.get(who, 0.0) - seconds
		var at: Variant = _work_at(who)
		if _until_chop[who] > 0.0 or at == null:
			continue
		_until_chop[who] = KNIFE_EVERY * _luck.randf_range(0.8, 1.3)
		_sounds.play_at("chop", at, KNIFE_LOUD)


func _work_at(who: Variant) -> Variant:
	return _folks.places().get(who) if who is String else _build_at(who) if Session.state.builds.has(who) else null


# Engines and tyres, higher as they come and lower as they go.
func _hear_road() -> void:
	var near := _highway.heard()
	near.sort_custom(func(a, b): return a.at.distance_squared_to(_sounds.ears) < b.at.distance_squared_to(_sounds.ears))
	var here := {}
	for one in near:
		here[one.id] = true
		_hear_doors(one)
	for id in _doing.keys():
		if not here.has(id):
			_doing.erase(id)
	for one in near.slice(0, MOST_VEHICLES):
		var away: Vector2 = one.at - _sounds.ears
		var far := away.length()
		var loud := 1.0 / (1.0 + pow(far / ROAD_HALF_AT, 2.0)) * (1.0 - smoothstep(ROAD_GONE_AT * 0.6, ROAD_GONE_AT, far))
		# Backing out is sent as going backwards: it's how fast that counts here.
		var pace: float = absf(one.speed) / Traffic.CRUISE
		var bend: float = 1.0 - BENDS * pace * one.way * away.x / maxf(far, 1.0)
		var is_big: bool = one.kind in BIG
		# Big ones sit there ticking over. Everyone else turns theirs off, by the road or in a car space.
		if is_big or not one.doing in [Traffic.PARKED, Traffic.IN_SPACE]:
			var pull := 0.45 + 0.55 * pace if one.doing != Traffic.LEAVING else 1.0
			_sounds.keep("engine %d" % one.id, "engine_truck" if is_big else "engine_ute", loud * pull * (0.85 if is_big else 0.7), (0.62 + 0.45 * pace) * one.own * bend, one.at)
		# It's switched off once it's there.
		if one.kind == "ambulance" and one.doing == Traffic.PULLING_IN:
			_sounds.keep("siren %d" % one.id, "siren", loud, bend, one.at)
		_toot(one)
		_sounds.keep("tyres %d" % one.id, "tyres", loud * pace * 0.6, (0.7 + 0.3 * pace) * bend, one.at)


# Nobody stops for someone on the road, but they let them know: someone in their lane, near enough to be hit, and not someone
# standing on the line between the lanes.
const TOOT_ACROSS := Traffic.HALF_WIDE + Walking.ELBOW + 0.3


func _toot(one: Dictionary) -> void:
	if absf(one.speed) < Rescue.HURTS_FROM or one.kind == "ambulance" or _now - _tooted.get(one.id, -TOOTS_AGAIN) < TOOTS_AGAIN:
		return
	for at: Vector2 in _folks.places().values():
		var ahead: float = (at.x - one.at.x) * one.way
		if at.y < Plot.ROAD_EDGE and absf(at.y - one.at.y) < TOOT_ACROSS and ahead > 2.0 and ahead < TOOTS_FROM:
			_tooted[one.id] = _now
			_sounds.play_at("toot", one.at, 1.2, 0.72 if one.kind in BIG else one.own)
			return


# Duchess's gears are heard all over the stop, however far off.
const GRIND_LEAST := 0.25


func _hear_doors(one: Dictionary) -> void:
	var was: int = _doing.get(one.id, one.doing)
	_doing[one.id] = one.doing
	if was == one.doing:
		return
	if one.id == Nadine.ID and one.doing == Traffic.PULLING_IN and Nadine.is_grinding(Session.state):
		_sounds.play_at("grind", one.at, 1.2, 1.0, GRIND_LEAST)
	if one.doing in [Traffic.PARKED, Traffic.IN_SPACE]:
		if one.kind in BIG:
			_sounds.play_at("air_brake", one.at)
		_sounds.play_at("car_door", one.at, 0.8)
	elif one.doing in [Traffic.LEAVING, Traffic.BACKING_OUT]:
		_sounds.play_at("car_door", one.at)


# Wind in the gums all day, cicadas in the heat and crickets after dark. Frogs and birds now and then, off in the trees.
func _hear_bush(seconds: float, hour: float, wet: float) -> void:
	var bush := bush_at(hour, wet, cicadas)
	bush.leaves = leaves_at(breeze, gust)
	for name in bush:
		_sounds.keep(name, name, bush[name])
	for call in CALLS:
		_until_call[call.name] -= seconds
		if _until_call[call.name] > 0.0:
			continue
		_until_call[call.name] = _luck.randf_range(call.every.x, call.every.y)
		if is_between(hour, call.from, call.to):
			_sounds.play_at(call.name, _sounds.ears + Vector2.from_angle(_luck.randf() * TAU) * _luck.randf_range(CALLS_FROM.x, CALLS_FROM.y), 2.0)


# The leaves are hardly there on a still day, and louder as a gust goes over.
static func leaves_at(hard: float, gusting: float) -> float:
	return LEAVES_LEAST + hard * 0.5 + gusting * 1.4


# Cicadas go quiet in the rain. many is how loud they are for the time of year.
static func bush_at(hour: float, wet := 0.0, many := 1.0) -> Dictionary:
	var evening := smoothstep(17.5, 19.5, hour) if hour > 12.0 else 1.0 - smoothstep(4.5, 6.0, hour)
	return {"leaves": 1.0, "crickets": evening * 2.0, "cicadas": smoothstep(8.5, 11.5, hour) * (1.0 - smoothstep(18.0, 19.3, hour)) * 2.0 * (1.0 - wet) * many}


# Rain, light or heavy, and wind in a storm, which comes and goes with the gusts. Indoors it's on the roof, so quieter.
static func weather_at(wet: float, heavy: float, storm: float, shut: float, gusting := 0.5) -> Dictionary:
	var loud := WEATHER_LOUD * lerpf(1.0, UNDER_A_ROOF, shut)
	return {"rain_light": wet * (1.0 - heavy) * loud, "rain_heavy": wet * heavy * loud, "wind": storm * loud * lerpf(1.0 - STORM_GUSTS, 1.0 + STORM_GUSTS, gusting)}


# Also from before midnight to after it.
static func is_between(hour: float, from: float, to: float) -> bool:
	return hour >= from and hour < to if from < to else hour >= from or hour < to


func _build_at(id: int) -> Vector2:
	return Plot.middle_of(Session.state.builds[id])


static func _middle(cell: Vector2i) -> Vector2:
	return Vector2(cell) + Vector2.ONE * 0.5
