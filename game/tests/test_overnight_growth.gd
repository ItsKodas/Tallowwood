extends "res://tests/helper.gd"

# New stones, trees and grass only come up overnight, once everyone's asleep, never while anyone's up and about.

# Ticks enough to get through any whole day, however long an hour is.
const ENOUGH_TICKS := int(Day.SECONDS_AN_HOUR * 30.0)


# Only what's put on the land: anything cleared or flattened isn't something coming up.
static func _comes_up(changes: Array) -> Array:
	return changes.filter(func(one): return one.do == "wild" and one.what != "")


# Starts the day if it's waiting at dawn, then ticks it away until this hour, or the morning. Gives back every change.
func _tick_until(until: float) -> Array:
	if land.state.get("awaits_start", false):
		land.state.place_name = "Test Stop"
		land.request(SAM, "start_day", {})
	var day: int = land.state.day
	var out := []
	var ticks := 0
	while land.state.day == day and land.state.hour < until and ticks < ENOUGH_TICKS:
		land.tick(1.0)
		ticks += 1
		out.append_array(land.take_changes())
	return out


func _until_morning() -> Array:
	return _tick_until(INF)


# The hour of the last clock before what first came up, or -1.0 if nothing came up.
static func _hour_it_came_up(changes: Array) -> float:
	var hour := -1.0
	for one in changes:
		if one.do == "clock":
			hour = one.hour
		elif one.do == "wild" and one.what != "":
			return hour
	return -1.0


func test_nothing_comes_up_during_the_day(t):
	start([SAM, JO])
	clear_land()
	land.take_changes()
	var cleared: int = land.state.wild.size()
	t.eq(_comes_up(_tick_until(Day.CAN_SLEEP_FROM + 2.0)), [], "from first thing until late, while everyone's up")
	t.ok(land.state.hour >= Day.CAN_SLEEP_FROM + 2.0, "which went by: it's %.1f" % land.state.hour)
	t.eq([land.state.day, land.state.wild.size()], [1, cleared], "the land's as bare as it was")


func test_it_comes_up_after_a_night_asleep(t):
	start([SAM, JO])
	clear_land()
	land.take_changes()
	_tick_until(Day.CAN_SLEEP_FROM + 0.5)
	t.ok(land.state.hour >= Day.CAN_SLEEP_FROM + 0.5, "it's evening: %.1f" % land.state.hour)
	land.request(SAM, "lie_down", {"bed": 0})
	land.request(JO, "lie_down", {"bed": 0})
	var night := _until_morning()
	t.eq(land.state.day, 2, "it's morning")
	var grown := _comes_up(night)
	t.ok(grown.size() > 10, "things came up overnight: %d" % grown.size())
	var morning: int = night.map(func(one): return one.do).find("morning")
	t.ok(morning >= 0 and _comes_up(night.slice(morning)).is_empty(), "it all goes out with the morning, none after it")
	var hour: float = land.state.hour
	t.eq(_comes_up(_tick_until(Day.STARTS + 6.0)), [], "and nothing more the next day")
	t.ok(land.state.hour >= hour + 5.9, "which went by: it's %.1f" % land.state.hour)


func test_nothing_comes_up_while_anyone_is_still_up(t):
	start([SAM, JO])
	clear_land()
	land.take_changes()
	_tick_until(Day.CAN_SLEEP_FROM + 0.5)
	land.request(SAM, "lie_down", {"bed": 0})
	var late := _tick_until(Day.PASS_OUT - 0.5)
	t.eq([land.state.day, _comes_up(late)], [1, []], "Sam's asleep but Jo's up, so the night goes on with nothing new")
	t.ok(land.state.hour >= Day.PASS_OUT - 0.5, "which went by: it's %.1f" % land.state.hour)
	land.request(JO, "lie_down", {"bed": 0})
	var night := _until_morning()
	t.eq(land.state.day, 2, "once Jo's asleep too, it's morning")
	t.ok(_comes_up(night).size() > 10, "and things came up: %d" % _comes_up(night).size())


# Someone who stays up until they pass out ends the night too, and the morning comes the same way.
func test_passing_out_ends_the_night_too(t):
	start([SAM])
	clear_land()
	land.take_changes()
	var day := _until_morning()
	t.eq(land.state.day, 2, "Sam passed out")
	t.ok(_hour_it_came_up(day) >= Day.PASS_OUT - 0.5, "things only came up as the night ended: %.1f" % _hour_it_came_up(day))


func test_an_early_night_still_grows_only_at_the_end(t):
	start([SAM])
	clear_land()
	land.take_changes()
	land.request(SAM, "lie_down", {"bed": 0})
	var night := _until_morning()
	t.eq(land.state.day, 2, "it's morning")
	t.ok(_hour_it_came_up(night) >= Day.CAN_SLEEP_FROM, "the rest of the day goes by fast with nothing coming up: %.1f" % _hour_it_came_up(night))
