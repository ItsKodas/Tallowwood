class_name Gloom
extends RefCounted

# How long in the dark of the mine's tunnels gets to someone, and how quickly a light clears it. The host counts it (see Fading), and state.gloom
# is {name: how bad it is, from 0 to 1} for whoever has any, which is never saved.

# How long it takes to be all the way there with no light at all, and with a flashlight or a lantern in someone's hands, in seconds.
# With one that's about as long as a day at the mine.
const GROWS_IN := 240.0
const GROWS_IN_WITH_LIGHT := 480.0
# And to get over all of it, by a light that stays where it is.
const CLEARS_IN := 8.0
# How bad it is before there's anything to feel, before they stumble, and at the last warning.
const FEELS_FROM := 0.3
const STUMBLES_FROM := 0.5
const WARNS_AT := 0.85
# How bad it still is for someone a friend has woken.
const WAKES_AT := 0.5
# How much of their pace is left at the worst of it. Never so little that they can't get back to a light.
const SLOWEST := 0.65
# How far a light in a friend's hands does them good, in tiles.
const SHARES_LIGHT := 4.0
# How far in from the mouth daylight counts.
const DAYLIGHT := 5.0

# How near a friend has to stand to wake somebody, and for how long. Then how long there is to get there, or with nobody up to come,
# before they're walked out to the yard, all in seconds.
const WAKES_WITHIN := 2.0
const WAKES_AFTER := 2.5
const WAITS := 20.0
const WAITS_ALONE := 5.0

const FIRST_TIME := "The dark's getting to you. Stand by a lit lantern, or hang one."
const LAST_WARNING := "You're about to pass out! Hang a lantern or get back to one"
const TIP := "Too long in the dark. Stand by a lit lantern to clear your head."
const PASSED_OUT := "You passed out in the dark."
const WAIT_FOR_FRIEND := "You passed out in the dark. A friend can wake you by standing next to you."
const FRIEND_IS_OUT := "%s passed out in the dark! Stand next to them to wake them up."
const WOKEN := "%s woke you up. Now find some light, or hang some."
const WOKE_THEM := "You woke %s up. Now find some light, or hang some."
const LIT_UP := "The light woke you up."
const WALKED_OUT := "Glenys from next door walked you out. Hang lanterns as you go and it won't happen."
const THEY_WERE_WALKED_OUT := "Glenys walked %s out to the yard."


static func of(state: Dictionary, name: String) -> float:
	return state.get("gloom", {}).get(name, 0.0)


# How much of it someone feels, from 0 before there's anything to, to 1.
static func felt(level: float) -> float:
	return clampf(inverse_lerp(FEELS_FROM, 1.0, level), 0.0, 1.0)


# How much they stumble, the same way.
static func stumbles(level: float) -> float:
	return clampf(inverse_lerp(STUMBLES_FROM, 1.0, level), 0.0, 1.0)


# How much of their pace they've left.
static func pace(level: float) -> float:
	return lerpf(1.0, SLOWEST, felt(level))


# How bad it is after this many seconds more. has_light is for one in someone's hands.
static func after(level: float, seconds: float, is_in_light: bool, has_light: bool) -> float:
	var goes := -1.0 / CLEARS_IN if is_in_light else 1.0 / (GROWS_IN_WITH_LIGHT if has_light else GROWS_IN)
	return clampf(level + goes * seconds, 0.0, 1.0)


# Whether the dark can't get to someone at a spot in the mine: out in the yard, near enough to the mouth, or by any light that stays where it is.
static func is_lit(state: Dictionary, spot: Vector2) -> bool:
	return not Mine.is_underground(spot) or spot.y > Mine.MOUTH_Y - DAYLIGHT and spot.x >= Mine.MOUTH_FROM and spot.x <= Mine.MOUTH_TO or is_by_lamp(state, spot)


# Whether a lantern or a landing lights it, through no rock, as it's drawn.
static func is_by_lamp(state: Dictionary, spot: Vector2) -> bool:
	return Lanterns.is_near(state, spot) or Landings.is_lit(state, spot)
