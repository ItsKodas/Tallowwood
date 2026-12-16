extends RefCounted


func test_dusk_is_not_dark(t):
	t.eq(DayLight.at(18.4).dark, 0.0, "still dusk at 18.4")
	t.eq(DayLight.at(18.9).dark, 0.0, "still dusk at 18.9")


func test_late_night_is_dark(t):
	t.eq(DayLight.at(21.0).dark, 1.0, "dark at 21")
	t.eq(DayLight.at(23.5).dark, 1.0, "dark at 23.5")
	t.eq(DayLight.at(2.0).dark, 1.0, "dark at 2, after the clock passes 24")


func test_day_is_not_dark(t):
	t.eq(DayLight.at(7.0).dark, 0.0, "light at 7")
	t.eq(DayLight.at(12.0).dark, 0.0, "light at noon")


func test_it_gets_dark_gradually(t):
	var dark: float = DayLight.at(19.3).dark
	t.ok(dark > 0.0 and dark < 1.0, "part dark at 19.3: %f" % dark)


func test_night_brightness_keeps_it_night(t):
	var low := SkyLight.night_left(0.0)
	var mid := SkyLight.night_left(0.5)
	var high := SkyLight.night_left(1.0)
	t.ok(low > 0.0, "the darkest night still has some light")
	t.ok(high < 1.0, "the lightest night is still a night")
	t.ok(low < mid and mid < high, "brighter setting, more light left")


func test_storms_light_lamps_but_dont_darken(t):
	var sky := SkyLight.new()
	sky.storm = 1.0
	sky.show_hour(12.0)
	sky.step(0.0)
	t.ok(sky.lamps() >= SkyLight.STORM_LAMPS, "lamps come on in a storm")
	t.eq(sky.dark(), 0.0, "but it isn't dark")
	sky.free()


func test_what_night_takes_is_given_back(t):
	var sky := SkyLight.new()
	sky.show_hour(23.5)
	sky.step(0.0)
	var taken := sky.taken()
	t.ok(taken.r + taken.g + taken.b > 0.0, "the night takes some light: %s" % taken)
	sky.clear()
	sky.show_hour(12.0)
	sky.step(0.0)
	t.eq(sky.taken(), Color.BLACK, "the day takes none")
	sky.free()


func test_rain_doesnt_darken_the_night_further(t):
	var night := DayLight.at(23.5)
	var wet := SkyLight.ambient_for(SkyLight.dim(night, 1.0))
	var dry := SkyLight.ambient_for(SkyLight.dim(night, 0.0))
	t.ok(absf(wet - dry) < 0.01, "rainy night %f, clear night %f" % [wet, dry])
	var day := DayLight.at(12.0)
	t.ok(SkyLight.ambient_for(SkyLight.dim(day, 1.0)) < SkyLight.ambient_for(SkyLight.dim(day, 0.0)), "by day rain still dims")


func test_night_brightness_is_kept(t):
	var path := "user://test_night.json"
	var saved := NightBrightness.new()
	saved.settings_path = path
	saved.set_volume(0.8)
	saved.save_settings()
	var loaded := NightBrightness.new()
	loaded.settings_path = path
	loaded.load_settings()
	t.eq(loaded.volume, 0.8, "the brightness comes back")
	t.eq(NightBrightness.new().settings_path, "user://night.json", "it has a file of its own")
	DirAccess.remove_absolute(path)
	saved.free()
	loaded.free()


func test_a_broken_night_file_means_the_default(t):
	var path := "user://test_night_broken.json"
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("nonsense")
	file.close()
	var loaded := NightBrightness.new()
	loaded.settings_path = path
	loaded.volume = 0.9
	loaded.load_settings()
	t.eq(loaded.volume, 0.5, "the default")
	DirAccess.remove_absolute(path)
	loaded.free()
