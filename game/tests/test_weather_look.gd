extends "res://tests/helper.gd"

# How the weather looks and sounds on this PC: chased in real time, so nothing jumps.

# Save 1: day 14 storms from 14.22 to 16.27, day 11 is wet (light to 9.29, then heavy to 12.72), day 1 is clear.
const STORM_DAY := 14
const WET_DAY := 11
const CLEAR_DAY := 1


func state(day: int, hour: float, is_asleep := false) -> Dictionary:
	return {"number": 1, "day": day, "hour": hour, "people": {SAM: {"here": true, "asleep": is_asleep}}}


func luck(seed_with := 1) -> RandomNumberGenerator:
	var out := RandomNumberGenerator.new()
	out.seed = seed_with
	return out


func chased(view: WeatherView) -> Array:
	return [view.wet, view.heavy, view.storm, view.cloud]


func test_fast_forward_never_flashes(t):
	var view := WeatherView.new()
	var dice := luck()
	var now := state(STORM_DAY, 13.0, true)
	t.ok(Homestead.is_fast_forward(now), "everyone's asleep")
	view.step(now, 0.05, dice)
	var flashed := false
	var most := 0.0
	var stormiest := 0.0
	while now.hour < 17.0:
		now.hour += 0.02
		var before := chased(view)
		view.step(now, 0.05, dice)
		flashed = flashed or view.flash != 0.0
		stormiest = maxf(stormiest, view.storm)
		for i in before.size():
			most = maxf(most, absf(chased(view)[i] - before[i]))
	t.ok(not flashed, "no lightning while sleep races the clock")
	t.ok(most <= 0.05 / WeatherView.CHANGE_SECONDS + 0.000001, "most in a step was %f" % most)
	t.ok(stormiest > 0.5, "it went through the storm: %f" % stormiest)


func test_rain_fades_in_real_time(t):
	var view := WeatherView.new()
	var dice := luck()
	view.step(state(WET_DAY, 5.5), 0.5, dice)
	t.eq(view.wet, 0.0, "dry before the day's rain")
	var seconds := 0.0
	while seconds < 3.5:
		view.step(state(WET_DAY, 8.0), 0.5, dice)
		seconds += 0.5
	t.ok(view.wet < 1.0, "not there yet at 3.5 s: %f" % view.wet)
	view.step(state(WET_DAY, 8.0), 0.5, dice)
	t.eq(view.wet, 1.0, "there at 4 s")
	t.eq(view.ground, 1.0, "the ground's soaked")
	seconds = 0.0
	while seconds < 20.0:
		view.step(state(WET_DAY, 22.0), 0.5, dice)
		seconds += 0.5
	t.eq(view.wet, 0.0, "the rain's gone")
	t.ok(view.ground > 0.3, "still wet underfoot after 20 s: %f" % view.ground)
	while seconds < WeatherView.DRY_SECONDS + 1.0:
		view.step(state(WET_DAY, 22.0), 0.5, dice)
		seconds += 0.5
	t.eq(view.ground, 0.0, "dry by %d s" % (WeatherView.DRY_SECONDS + 1.0))


# The rain tails off over half an hour, which is half a minute, and the ground is still wet when it's gone, drying in
# the clearing after.
func test_the_ground_is_wet_after_a_storm(t):
	var view := WeatherView.new()
	var dice := luck()
	var now := state(STORM_DAY, 15.0)
	view.step(now, 0.05, dice)
	while now.hour < 16.27:
		now.hour += 0.05 / Day.SECONDS_AN_HOUR
		view.step(now, 0.05, dice)
	t.eq(view.wet, 0.0, "the rain's gone at %.2f" % now.hour)
	t.ok(view.ground > 0.5, "the ground's still wet: %f" % view.ground)
	while now.hour < 16.27 + 0.5:
		now.hour += 0.05 / Day.SECONDS_AN_HOUR
		view.step(now, 0.05, dice)
	t.ok(view.ground > 0.0 and view.ground < 0.5, "and drying half an hour later: %f" % view.ground)


func test_a_new_game_snaps(t):
	var view := WeatherView.new()
	view.clear()
	view.step(state(STORM_DAY, 15.0), 0.016, luck())
	t.eq([view.wet, view.heavy, view.storm], [1.0, 1.0, 1.0], "")
	t.eq(view.ground, 1.0, "")
	view.clear()
	view.step(state(CLEAR_DAY, 15.0), 0.016, luck())
	t.eq([view.wet, view.heavy, view.storm, view.cloud, view.ground], [0.0, 0.0, 0.0, 0.0, 0.0], "and back")


# Joining or loading just after rain, the ground is as wet as on a PC that watched it, and dry once it's had time.
func test_joining_after_rain_finds_the_ground_wet(t):
	var end: float = Weather.day_of(1, STORM_DAY).spells[0].to
	var watched := WeatherView.new()
	var dice := luck()
	var now := state(STORM_DAY, 15.0)
	watched.step(now, 0.05, dice)
	while now.hour < end + 5.0 / Day.SECONDS_AN_HOUR:
		now.hour += 0.05 / Day.SECONDS_AN_HOUR
		watched.step(now, 0.05, dice)
	var joined := WeatherView.new()
	joined.clear()
	joined.step(now, 0.016, luck())
	t.eq(joined.wet, 0.0, "the rain's gone")
	t.ok(joined.ground > 0.5, "the ground's still wet 5 s after: %f" % joined.ground)
	t.ok(absf(joined.ground - watched.ground) < 0.1, "as wet as where it was watched: %f and %f" % [joined.ground, watched.ground])
	joined.clear()
	joined.step(state(STORM_DAY, end + 0.5), 0.016, luck())
	t.ok(joined.ground > 0.0 and joined.ground < 0.5, "drying half an hour after: %f" % joined.ground)
	joined.clear()
	joined.step(state(STORM_DAY, end + WeatherView.DRY_SECONDS / Day.SECONDS_AN_HOUR + 0.1), 0.016, luck())
	t.eq(joined.ground, 0.0, "dry a long time after")
	joined.clear()
	joined.step(state(STORM_DAY, 20.0), 0.016, luck())
	t.eq(joined.ground, 0.0, "and that evening")


func test_heavy_rain_is_heavier(t):
	var view := WeatherView.new()
	view.clear()
	view.step(state(WET_DAY, 8.0), 0.016, luck())
	t.eq([view.wet, view.heavy, view.storm], [1.0, 0.0, 0.0], "light")
	view.clear()
	view.step(state(WET_DAY, 11.0), 0.016, luck())
	t.eq([view.wet, view.heavy, view.storm], [1.0, 1.0, 0.0], "a wet day's heavy stretch")
	view.clear()
	view.step(state(STORM_DAY, 15.0), 0.016, luck())
	t.eq([view.heavy, view.storm], [1.0, 1.0], "storm")


func test_lightning_comes_with_thunder(t):
	var view := WeatherView.new()
	var flashes := []
	var thunders := []
	var now := [0.0]
	view.thunder.connect(func(loud): thunders.append([now[0], loud]))
	var dice := luck(3)
	view.clear()
	var step := 1.0 / 60.0
	var was := 0.0
	while now[0] < 63.0:
		now[0] += step
		view.step(state(STORM_DAY, 15.0), step, dice)
		if view.flash > was:
			flashes.append(now[0])
		was = view.flash
	t.ok(not flashes.is_empty(), "it flashed")
	t.ok(thunders.size() <= flashes.size(), "no thunder without lightning")
	for at: float in flashes:
		if at >= 60.0:
			continue
		var after := thunders.filter(func(one): return one[0] >= at + WeatherView.THUNDER_AFTER.x - 0.0001 and one[0] <= at + WeatherView.THUNDER_AFTER.y + step + 0.0001)
		t.ok(after.size() >= 1, "thunder after the flash at %.2f s" % at)
	t.ok(thunders.size() >= flashes.filter(func(at): return at < 60.0).size(), "one each: %d flashes, %d thunders" % [flashes.size(), thunders.size()])
	for one in thunders:
		t.ok(one[1] > 0.0 and one[1] <= 1.0, "loud %f" % one[1])


func test_storms_are_darker(t):
	var hour := 0.0
	var lit := 0
	while hour <= 27.0:
		# As the sky shows it: the hour goes round at midnight.
		var clear := SkyLight._light_at(fposmod(hour, 24.0))
		var dim := SkyLight.dim(clear, 1.0)
		if SkyLight.ambient_for(clear) > 0.0:
			lit += 1
			# Rain dims the sky by day; once it's fully dark the night is as dark as it gets, rain or not.
			if clear.dark < 1.0:
				t.ok(SkyLight.ambient_for(dim) < SkyLight.ambient_for(clear), "at %.2f: %f < %f" % [hour, SkyLight.ambient_for(dim), SkyLight.ambient_for(clear)])
			else:
				t.ok(absf(SkyLight.ambient_for(dim) - SkyLight.ambient_for(clear)) < 0.01, "a rainy night is as dark as a clear one at %.2f" % hour)
		t.eq(dim.lamps, clear.lamps, "the hour's own lamps at %.2f" % hour)
		t.eq(SkyLight.dim(clear, 0.0), clear, "dry is unchanged at %.2f" % hour)
		hour += 0.25
	t.ok(lit > 80, "lit at %d hours" % lit)
	var light := DayLight.at(12.0)
	t.ok(SkyLight.dim(light, 1.0).sun_energy < light.sun_energy, "the sun's behind cloud")
	var sky := SkyLight.new()
	sky.wet = 1.0
	sky.storm = 1.0
	sky.show_hour(12.0)
	sky.step(0.016)
	t.ok(sky.lamps() >= 0.6, "lamps on in a storm: %f" % sky.lamps())
	t.eq(sky.light.lamps, light.lamps, "")
	sky.storm = 0.0
	sky.step(0.016)
	t.eq(sky.lamps(), light.lamps, "and off again")
	sky.free()


func test_rain_sounds_follow_the_rain(t):
	t.eq(LandSounds.weather_at(0.0, 0.0, 0.0, 0.0), {"rain_light": 0.0, "rain_heavy": 0.0, "wind": 0.0}, "dry")
	var light := LandSounds.weather_at(1.0, 0.0, 0.0, 0.0)
	t.ok(light.rain_light > 0.0 and light.rain_heavy == 0.0 and light.wind == 0.0, str(light))
	var storm := LandSounds.weather_at(1.0, 1.0, 1.0, 0.0)
	t.ok(storm.rain_light == 0.0 and storm.rain_heavy > 0.0 and storm.wind > 0.0, str(storm))
	var inside := LandSounds.weather_at(1.0, 1.0, 1.0, 1.0)
	t.ok(inside.rain_heavy < storm.rain_heavy and inside.wind < storm.wind, str(inside))
	t.near(inside.rain_heavy, storm.rain_heavy * 0.4)
	t.eq(LandSounds.bush_at(14.0, 1.0).cicadas, 0.0, "no cicadas in the rain")
	t.eq(LandSounds.bush_at(14.0).cicadas, 2.0, "")
	for name in ["rain_light", "rain_heavy", "wind"]:
		t.ok(name in Sounds.LOOPS, name)
	t.eq(Sounds.TAKES.get("thunder"), 3, "")


func test_rain_shown(t):
	t.eq(WeatherView.rain_shown(1.0), 1.0, "")
	t.eq(WeatherView.rain_shown(0.5), 0.5, "")
	t.near(WeatherView.rain_density(0.0), 0.35, "light rain has fewer streaks")
	t.eq(WeatherView.rain_density(1.0), 1.0, "")


func test_lightning_is_softer_indoors(t):
	t.eq(WeatherView.flash_shown(1.0, 0.0, 0.0), 0.0, "no storm, no flash")
	t.eq(WeatherView.flash_shown(1.0, 1.0, 0.0), 1.0, "")
	t.near(WeatherView.flash_shown(1.0, 1.0, 1.0), LandSounds.UNDER_A_ROOF, "indoors")
	t.ok(WeatherView.flash_shown(1.0, 0.5, 0.0) < 1.0, "a storm building up flashes less")
	t.eq(WeatherView.thunder_heard(1.0, 0.0), 1.0, "")
	t.near(WeatherView.thunder_heard(1.0, 1.0), LandSounds.UNDER_A_ROOF, "thunder through a roof")


# Indoors the rain still falls outside: the screen is told which room to keep it off. It only draws while it's raining.
func test_rain_kept_off_the_room(t):
	var screen := PixelScreen.new()
	var room := ImageTexture.create_from_image(Image.create_empty(4, 4, false, Image.FORMAT_R8))
	screen.keep_rain_out(room, 0.6)
	var paint: ShaderMaterial = screen._rain.material_override
	t.eq([paint.get_shader_parameter("room"), paint.get_shader_parameter("shut")], [room, 0.6], "")
	t.eq(paint.shader, preload("res://view/rainfall.gdshader"), "")
	t.ok(screen._rain.get_parent() == screen._camera and paint.render_priority == Material.RENDER_PRIORITY_MAX, "over everything in the world, so it can see what's under it")
	t.ok(screen._flash.get_index() < screen._finish.get_index() and screen._flash.get_parent() == screen._finish.get_parent(), "lightning's under the finish")
	t.ok(not screen._rain.visible, "dry")
	screen.rain(0.4, 1.0)
	t.ok(screen._rain.visible and paint.get_shader_parameter("strength") == 0.4, "raining")
	screen.lightning(0.5)
	t.ok(screen._flash.visible, "a flash")
	screen.rain(0.0, 1.0)
	screen.lightning(0.0)
	t.ok(not screen._rain.visible and not screen._flash.visible, "and dry again")
	screen.free()
