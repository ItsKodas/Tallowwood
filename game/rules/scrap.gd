class_name Scrap
extends RefCounted

# What drivers leave at a scrap bay, and taking it apart by hand for copper bits. Nothing here ticks or writes: see Scrapping
# for the host's side and ScrapStrip for the work itself.
#
# A scrap bay carries scrap, the pieces lying on it, oldest first: {"n", "kind", "bits", "from"}. n is the piece's number, which
# that bay never uses again, kind one of KINDS, bits the copper in it, and from whose or what it came off, in words. scrap_n is
# the last number it used. state.scrap_came is how many bits have come on which day, {"day", "bits"}, so every PC can tell whether
# there's more to come.

const BAY := "scrap_bay"
const BITS := "copper_bits"
# {kind: how it's put together}. bits is the fewest and most in one, bolts how many hold it on its frame, and rust how many bits
# of that are mixed in with the copper. Wiring has no bolts: its cover's stripped off first instead.
const KINDS := {
	"radiator": {"name": "Radiator", "some": "a radiator", "bits": Vector2i(2, 3), "bolts": 4, "rust": 3},
	"pipe": {"name": "Copper pipe", "some": "a copper pipe", "bits": Vector2i(1, 2), "bolts": 2, "rust": 2},
	"wiring": {"name": "Old wiring", "some": "some old wiring", "bits": Vector2i(1, 1), "bolts": 0, "rust": 2},
}
# How likely a driver who stopped is to leave a piece, going back to their car.
const LEAVES := 0.4
# How many days' worth all the bays hold between them before drivers stop leaving any.
const DAYS_HELD := 2
# How many pieces are drawn on one bay.
const SHOWS := 6
# The host gives nothing for a piece taken apart sooner than this after it's started on. It takes 10 to 20 seconds by hand.
const LEAST := 4.0

# {vehicle: what comes off one}. There's no radiator in a caravan, and no pipe worth having in a car. Anything comes off or out
# of the back of a ute, and a truck's air lines are copper pipe.
const COMES_OFF := {"car": ["radiator", "wiring"], "caravan": ["pipe", "wiring"]}
const VEHICLES := {"semi": "truck"}
const LEFT := "Someone left %s at the scrap bay, off %s"
const NOTHING := "No scrap here yet. Drivers leave some as they go."
const NO_MORE := "That's all the scrap for today."
const ON_IT := "%s is taking that apart"
const CLICK := "Click to take the scrap apart"
const FIRST := "Take the scrap apart first."


# How many bits a day come, however many bays there are.
static func a_day(crew: int) -> int:
	return clampi(2 + crew, 3, 6)


static func is_bay(build: Variant) -> bool:
	return build is Dictionary and build.what == BAY and build.get("left", 0) <= 0


static func on(build: Dictionary) -> Array:
	return build.get("scrap", [])


# The piece with this number, or {}.
static func piece(build: Dictionary, n: int) -> Dictionary:
	for one: Dictionary in on(build):
		if one.n == n:
			return one
	return {}


# Why someone can't take anything apart here just now, or "".
static func why_not(state: Dictionary, id: int, name: String) -> String:
	var pieces := on(state.builds[id])
	if pieces.is_empty():
		return NO_MORE if is_all_left(state) else NOTHING
	var by := ""
	for one: Dictionary in pieces:
		by = Homestead.hands_on_by(state, id, one.n)
		if by in ["", name]:
			return ""
	return ON_IT % by


static func bits_on(build: Dictionary) -> int:
	return on(build).reduce(func(sum, one): return sum + one.bits, 0)


# How many bits have come today.
static func came(state: Dictionary) -> int:
	var on_day: Dictionary = state.get("scrap_came", {})
	return on_day.bits if on_day.get("day") == state.day else 0


# Whether the whole day's share has been left. A friend turning up can make it bigger.
static func is_all_left(state: Dictionary) -> bool:
	return came(state) >= a_day(Unlocks.crew(state))


# How many more bits can come today: what's left of the day's, and never past what the bays hold.
static func room(state: Dictionary) -> int:
	var day := a_day(Unlocks.crew(state))
	var held := 0
	for build: Dictionary in state.builds.values():
		if is_bay(build):
			held += bits_on(build)
	return maxi(mini(day - came(state), day * DAYS_HELD - held), 0)


# A piece that this vehicle would have and that fits in what's left, or {} with no room: {"kind", "bits"}.
static func draw(left: int, vehicle_kind: String, luck: RandomNumberGenerator) -> Dictionary:
	var kinds: Array = COMES_OFF.get(vehicle_kind, KINDS.keys()).filter(func(kind): return KINDS[kind].bits.x <= left)
	if kinds.is_empty():
		return {}
	var kind: String = kinds[luck.randi() % kinds.size()]
	return {"kind": kind, "bits": mini(luck.randi_range(KINDS[kind].bits.x, KINDS[kind].bits.y), left)}


# Whose or what it came off: "Baz's old ute" for someone we've met, or "a caravan".
static func off(state: Dictionary, id: int, vehicle_kind: String) -> String:
	var drives: String = VEHICLES.get(vehicle_kind, vehicle_kind)
	return "%s's old %s" % [Names.first_of(RestTalk.name_of(state, id)), drives] if state.get("known", {}).has(id) else "a %s" % drives


# As a save opens: whatever isn't a proper piece goes, and so does scrap on anything that isn't a bay.
static func drop_bad(state: Dictionary) -> void:
	var on_day: Variant = state.get("scrap_came")
	if not on_day is Dictionary or not on_day.get("day") is int or not on_day.get("bits") is int:
		state.erase("scrap_came")
	for build: Dictionary in state.builds.values():
		if not build.has("scrap"):
			continue
		if build.what != BAY or not build.scrap is Array:
			build.erase("scrap")
			continue
		var seen := {}
		build.scrap = build.scrap.filter(func(one):
			var is_good: bool = one is Dictionary and one.get("n") is int and not seen.has(one.n) and KINDS.has(one.get("kind")) \
				and one.get("bits") is int and one.bits > 0 and one.get("from") is String
			if is_good:
				seen[one.n] = true
			return is_good)
		var last: int = build.scrap_n if build.get("scrap_n") is int else 0
		build.scrap_n = seen.keys().reduce(func(most, n): return maxi(most, n), last)
