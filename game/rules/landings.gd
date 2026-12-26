class_name Landings
extends RefCounted

# Landings, which people build in the tunnels they've dug so nobody has to walk the whole way in: a deck of planks with a lamp and a bench, where the
# ore cart stops. It takes anyone from the mouth to any of them and back, for nothing. The old winding house (see Winding) is one too, once it's working.
#
# state.mine.landings is {its first tile: which way it lies}, in the order they were built, which is what they're numbered by. state.mine.ride is {where a
# cart's being got into: {"to", "by": [names], "goes"}}, for the few seconds before it's off, and it's never saved. Where a cart stops is a landing's
# first tile, or MOUTH.

const PLANKS := 10
const BARS := 4
const PLANK := "planks"
# Any of these does. Iron goes first, as there's the least else to do with it.
const METALS: Array[String] = ["iron_bars", "copper_bars"]
# How it lies: along the hill, back into it, or the winding house's, by what's here.
const SIZES: Array[Vector2i] = [Vector2i(4, 3), Vector2i(3, 4), Vector2i(9, 7)]
const WINDING := 2
# This many steps from any other, and from the mouth, at the least.
const APART := 25
const MOST := 40
# The one at the mouth, and where its cart is, in the yard between the timbers and the old one on its side.
const MOUTH := Vector2i(45, 51)
const MOUTH_CART := Rect2i(45, 51, 2, 1)
# How near the cart someone has to be to get in, and how near a friend is to be waited for.
const GETS_IN := 2.0
const WAITS_FOR := 6.0
# How long it waits for them, and then how long the dark takes to come down, in seconds.
const WAITS := 5.0
const DARKENS := 1.1
# How far its lamp gets.
const LAMP_REACH := 5.5

const NO_LANDINGS := "The ore cart goes to any landing. Clear a space 4 by 3 a good way in, then hold planks to build one: %d planks and %d bars of any metal." % [PLANKS, BARS]
const TAKES := "A landing takes %d planks and %d bars of any metal." % [PLANKS, BARS]
const NEEDS_SPACE := "A landing needs a clear space 4 by 3."
const TOO_NEAR := "Too close to %s. Go at least %d m on."
const LIT_ALREADY := "There's a lamp here already."
const IN_WINDING := "The cart will stop here once the wheel's turned. No need for a landing."
const ENOUGH := "The mine's got all %d landings it can hold." % MOST
const BUILD := "Click to build a landing here"
const BUILT := "%s built a landing, %d m in. The ore cart stops there now."
const THE_MOUTH := "the mouth"
const RIDES := "Ride the ore cart to %s"
const RIDE_TO := "Ride the ore cart"
const LOOKS := "Look at the ore cart"
const HOP_IN := "Hop in with %s, to %s"
const WAITING := "Waiting for the others. Walk off to stay here"
const NEXT_STOP := "The ore cart. Next stop: %s."


static func all(state: Dictionary) -> Dictionary:
	return state.get("mine", {}).get("landings", {})


static func rect_of(first: Vector2i, way: int) -> Rect2i:
	return Rect2i(first, SIZES[way])


# Everywhere the cart stops: the mouth, then each landing as they were built.
static func stops(state: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = [MOUTH]
	out.append_array(all(state).keys())
	return out


# Where the cart is at one of those, in the mine's own cells.
static func cart_at(state: Dictionary, stop: Vector2i) -> Vector2:
	return Rect2(MOUTH_CART).get_center() if stop == MOUTH else cart_on(stop, all(state).get(stop, 0))


static func cart_on(first: Vector2i, way: int) -> Vector2:
	if way == WINDING:
		return Vector2(first) + Vector2(1.6, 5.6)
	return Vector2(first) + (Vector2(1.0, 1.9) if way == 0 else Vector2(1.9, 3.0))


# Where the lamp is at a landing. The winding house has its own.
static func lamp_on(first: Vector2i, way: int) -> Vector2:
	return Vector2(first) + (Vector2(3.7, 0.3) if way == 0 else Vector2(0.3, 0.3))


# Its bench, along the back.
static func bench_on(first: Vector2i, way: int) -> Rect2:
	return Rect2(Vector2(first) + (Vector2(1.15, 0.16) if way == 0 else Vector2(0.16, 1.15)), Vector2(1.5, 0.4) if way == 0 else Vector2(0.4, 1.5))


# There's a bench out by the mouth too, against the hill, which has always been there.
const MOUTH_BENCH := Rect2(39.2, 50.18, 1.5, 0.4)
const MOUTH_BENCH_ON := Rect2i(39, 50, 2, 1)
# How far along it each seat is from its middle, and how near someone has to be to sit down.
const SEATS: Array[float] = [-0.38, 0.38]
const SITS_WITHIN := 1.6
const SEAT_HIGH := 0.33
const SIT_DOWN := "Sit down"


# The bench at one of the stops that has one, or an empty rect. The winding house has none.
static func bench_at(state: Dictionary, stop: Vector2i) -> Rect2:
	if stop == MOUTH:
		return MOUTH_BENCH
	var way: int = all(state).get(stop, WINDING)
	return bench_on(stop, way) if way != WINDING else Rect2()


# Where a seat on it is and which way it faces, out from the wall, as Plot.seat has one at the stop: {"at", "facing"}, or {}.
static func seat(state: Dictionary, stop: Vector2i, place: int) -> Dictionary:
	var bench := bench_at(state, stop)
	if not bench.has_area() or place < 0 or place >= SEATS.size():
		return {}
	var is_across := bench.size.x > bench.size.y
	return {"at": bench.get_center() + (Vector2(SEATS[place], 0.0) if is_across else Vector2(0.0, SEATS[place])), "facing": PI / 2.0 if is_across else 0.0}


# The stop whose bench someone's near enough to sit on, or Mine.NOWHERE.
static func bench_by(state: Dictionary, spot: Vector2, within := SITS_WITHIN) -> Vector2i:
	for stop in stops(state):
		var bench := bench_at(state, stop)
		if bench.has_area() and spot.distance_to(spot.clamp(bench.position, bench.end)) <= within:
			return stop
	return Mine.NOWHERE


# The nearest one someone's close enough to get into, or Mine.NOWHERE.
static func at(state: Dictionary, spot: Vector2, within := GETS_IN) -> Vector2i:
	var best := Mine.NOWHERE
	var least := within
	for stop in stops(state):
		var far := cart_at(state, stop).distance_to(spot)
		if far <= least:
			least = far
			best = stop
	return best


# The landing with a tile in it, or Mine.NOWHERE.
static func over(state: Dictionary, cell: Vector2i, grown := 0) -> Vector2i:
	var landings := all(state)
	for first: Vector2i in landings:
		if rect_of(first, landings[first]).grow(grown).has_point(cell):
			return first
	return Mine.NOWHERE


# What a stop's called: what it is, and for a landing, which one.
static func called(state: Dictionary, stop: Vector2i) -> String:
	var landings := all(state)
	if stop == MOUTH or not landings.has(stop):
		return THE_MOUTH
	if landings[stop] == WINDING:
		return "the winding house"
	return "landing %d" % (landings.keys().filter(func(one: Vector2i) -> bool: return landings[one] != WINDING).find(stop) + 1)


# How many steps in one is.
static func steps_in(state: Dictionary, stop: Vector2i) -> int:
	return 0 if stop == MOUTH else Mine.steps_out(Vector2i(cart_at(state, stop).floor()))


# Whether any lamp of theirs lights where someone's standing, with no rock between. The winding house has its own.
static func is_lit(state: Dictionary, spot: Vector2) -> bool:
	if Winding.is_lit(Winding.of(state), spot):
		return true
	var landings := all(state)
	return landings.keys().any(func(first: Vector2i) -> bool:
		if landings[first] == WINDING:
			return false
		var lamp := lamp_on(first, landings[first])
		return lamp.distance_to(spot) <= LAMP_REACH and Mine.clear_line(lamp, spot))


# Where one would go for someone pointing at a spot: {"first", "way"} of the clear space over that tile with its middle nearest to it, or {}.
static func fit(state: Dictionary, spot: Vector2) -> Dictionary:
	var on := Vector2i(spot.floor())
	var best := {}
	var least := INF
	for way in WINDING:
		var size := SIZES[way]
		for off in Plot.cells(Rect2i(Vector2i.ZERO, size)):
			var first := on - off
			var far := (Vector2(first) + Vector2(size) / 2.0).distance_to(spot)
			if far < least and is_clear(state, Rect2i(first, size)):
				least = far
				best = {"first": first, "way": way}
	return best


static func is_clear(state: Dictionary, rect: Rect2i) -> bool:
	var lanterns := Lanterns.all(state)
	return rect.end.y <= int(Mine.MOUTH_Y) and Plot.cells(rect).all(func(cell: Vector2i) -> bool:
		return Mine.is_floor(cell) and not Mine.is_in_shaft(cell) and lanterns.get(cell, Lanterns.STANDS + 1) != Lanterns.STANDS)


# Why one can't go there, or "". count gives how many someone has of an item.
static func why_not(state: Dictionary, first: Vector2i, way: int, count: Callable) -> String:
	# Before anything else, so nobody clears the space and then goes home for the bars.
	if not can_pay(count):
		return TAKES
	if way < 0 or way >= WINDING or not is_clear(state, rect_of(first, way)):
		return NEEDS_SPACE
	var winding := Winding.of(state)
	if winding.has("at") and rect_of(first, way).intersects(Rect2i(winding.at, Winding.SIZE)):
		return IN_WINDING
	if _built(all(state)) >= MOST:
		return ENOUGH
	var here := Vector2i(Rect2(rect_of(first, way)).get_center().floor())
	if Mine.steps_to_stop(here) < APART:
		return TOO_NEAR % ["the mouth" if Mine.steps_to_stop(here) >= Mine.steps_out(here) else "another landing", APART]
	return ""


# How many of them people have built, which the winding house isn't.
static func _built(landings: Dictionary) -> int:
	return landings.values().filter(func(way: int) -> bool: return way != WINDING).size()


static func can_pay(count: Callable) -> bool:
	return count.call(PLANK) >= PLANKS and METALS.reduce(func(sum: int, item: String) -> int: return sum + count.call(item), 0) >= BARS


# What's taken for one: {item: how many}.
static func cost(count: Callable) -> Dictionary:
	var out := {PLANK: PLANKS}
	var left := BARS
	for item in METALS:
		var many := mini(count.call(item), left)
		if many > 0:
			out[item] = many
			left -= many
	return out


# The tiles the way to a landing ends at, for the arrow (see Mine.stops_at).
static func tiles_of(landings: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for first: Vector2i in landings:
		out.append(Vector2i(cart_on(first, landings[first]).floor()))
	return out


# Spots to step out at, each a person's width from the next: round the cart, and clear of the bench.
static func steps_out_at(state: Dictionary, stop: Vector2i, i: int) -> Vector2:
	if stop == MOUTH:
		return Vector2(44.2 + (i % 4) * 0.8, 52.7 + (i / 4) * 0.8)
	var way: int = all(state).get(stop, 0)
	var rect := rect_of(stop, way)
	var bench := Rect2() if way == WINDING else bench_on(stop, way).grow(0.1)
	var cart := cart_at(state, stop)
	var spots: Array[Vector2] = []
	for y in rect.size.y * 5 / 4:
		for x in rect.size.x * 5 / 4:
			var spot := Vector2(rect.position) + Vector2(0.4 + x * 0.8, 0.4 + y * 0.8)
			if not Mine.is_in_shaft(Vector2i(spot.floor())) and absf(spot.x - cart.x) + absf(spot.y - cart.y) > 0.9 and not bench.has_point(spot):
				spots.append(spot)
	spots.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(cart) < b.distance_to(cart))
	return spots[i % spots.size()]


# On opening a save, only the ones that are still all floor.
static func good(saved: Variant, hill: Dictionary) -> Dictionary:
	var out := {}
	for first: Variant in saved if saved is Dictionary else {}:
		if first is Vector2i and saved[first] is int and saved[first] >= 0 and saved[first] < SIZES.size() and (saved[first] == WINDING or _built(out) < MOST) \
				and Plot.cells(rect_of(first, saved[first])).all(func(cell: Vector2i) -> bool: return Hill.has(cell) and Hill.kind_at(hill, cell) == Hill.FLOOR):
			out[first] = saved[first]
	return out
