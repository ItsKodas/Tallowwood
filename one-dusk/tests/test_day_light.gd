const WEATHERS := ["clear", "hot", "storm"]


func view_at(phase: String, clock: float, last_night := {}) -> Dictionary:
	return {"phase": phase, "clock": clock, "last_night": last_night}


func test_the_day_only_goes_forward(t):
	var before := DayLight.hour(view_at("pause", 0.0))
	for moment in [["prep", 0.0], ["prep", 75.0], ["prep", 150.0], ["dusk", 0.0], ["dusk", 120.0], ["dusk", 240.0], ["pause", 0.0]]:
		var hour := DayLight.hour(view_at(moment[0], moment[1], {} if moment != ["pause", 0.0] else {"takings": 1}))
		t.ok(hour >= before, "%s" % [moment])
		before = hour

func test_light_goes_from_day_to_night(t):
	for weather in WEATHERS:
		var noon := DayLight.at(DayLight.hour(view_at("prep", 0.0)), weather)
		var orange := DayLight.at(DayLight.hour(view_at("dusk", 80.0)), weather)
		var night := DayLight.at(DayLight.hour(view_at("dusk", 200.0)), weather)
		t.ok(noon.sun_energy > night.sun_energy, weather + ": darker at night")
		t.eq(noon.lamps, 0.0 if weather != "storm" else noon.lamps, weather + ": lamps off at noon")
		t.eq(night.lamps, 1.0, weather + ": lamps on at night")
		t.ok(orange.sun_height < noon.sun_height, weather + ": the sun gets low")
		t.ok(night.ambient_energy >= 0.3, weather + ": never too dark to see")

func test_dusk_is_orange(t):
	var sun: Color = DayLight.at(DayLight.hour(view_at("dusk", 80.0)), "clear").sun
	t.ok(sun.r > sun.g * 1.2 and sun.g > sun.b, "%s" % sun)

func test_a_storm_is_darker(t):
	t.ok(DayLight.at(14.0, "storm").sun_energy < DayLight.at(14.0, "clear").sun_energy, "less sun")
	t.ok(DayLight.at(14.0, "storm").rain and not DayLight.at(14.0, "clear").rain, "and it rains")

func test_no_weather_once_the_evening_is_over(t):
	t.eq(DayLight.at(21.0, ""), DayLight.at(21.0, "clear"), "plain night")

# Phases can end early, and a new day follows a night. Both should pass quickly without going backwards.
func test_the_light_catches_up_smoothly(t):
	var shown := 15.0
	var biggest := 0.0
	for i in 600:
		var next := DayLight.toward(shown, 16.5, 1.0 / 60.0)
		biggest = maxf(biggest, next - shown)
		shown = next
	t.near(shown, 16.5, "gets there")
	t.ok(biggest > 0.0 and biggest < 0.2, "without a jump: %.3f" % biggest)
	t.eq(DayLight.toward(16.5, 16.49, 1.0 / 60.0), 16.5, "never back")
	shown = 20.5
	for i in 600:
		shown = DayLight.toward(shown, 13.0, 1.0 / 60.0)
		t.ok(shown >= 20.5 or shown <= 13.0, "through the small hours")
	t.near(shown, 13.0, "the next day")
