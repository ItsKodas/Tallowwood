class_name Day
extends RefCounted

# The clock. Hours go past 24 until someone sleeps, so 27 is three in the morning.

const STARTS := 6.0
const SECONDS_AN_HOUR := 60.0
const CAN_SLEEP_FROM := 20.0
const PASS_OUT := 27.0
# Going to bed by day, the soonest anyone can ask to be woken, in hours.
const SHORTEST_NAP := 0.25
# And what they pick the time in.
const WAKE_STEP := 0.25
const SORE_AFTER_SWAG := 8.0
const SORE_AFTER_GROUND := 12.0
const SORE_ALL_DAY := PASS_OUT
# How many vehicles an hour go each way. The highest is dusk.
const TRAFFIC := {
	5.0: 3.0, 6.0: 5.0, 8.0: 8.0, 10.0: 5.0, 12.0: 6.0, 14.0: 5.0, 16.0: 8.0, 17.0: 13.0, 18.5: 16.0, 19.5: 13.0, 20.5: 6.0, 22.0: 3.0,
	24.0: 1.5, 26.0: 1.0,
}


static func traffic(hour: float) -> float:
	var before: float = TRAFFIC.keys()[0]
	for at: float in TRAFFIC:
		if at > hour:
			return lerpf(TRAFFIC[before], TRAFFIC[at], clampf((hour - before) / maxf(at - before, 0.01), 0.0, 1.0))
		before = at
	return TRAFFIC[before]


# The soonest today that someone going to bed now could ask to be woken. It's past CAN_SLEEP_FROM once there's no time for a nap.
static func soonest_wake(hour: float) -> float:
	return ceilf((hour + SHORTEST_NAP) / WAKE_STEP) * WAKE_STEP


# "6:15 am", in quarters of an hour so it's calm to look at.
static func words(hour: float) -> String:
	var minutes := floori(hour * 4.0 + 0.0001) * 15
	var of_day := (minutes / 60) % 24
	var shown := 12 if of_day % 12 == 0 else of_day % 12
	return "%d:%02d %s" % [shown, minutes % 60, "am" if of_day < 12 else "pm"]


# "3 hours 15 minutes".
static func how_long(hours: float) -> String:
	var minutes := roundi(hours * 60.0)
	var out := []
	for part in [[minutes / 60, "hour"], [minutes % 60, "minute"]]:
		if part[0] > 0:
			out.append("%d %s" % [part[0], part[1] if part[0] == 1 else part[1] + "s"])
	return " ".join(out)
