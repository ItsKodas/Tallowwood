class_name Scrap
extends RefCounted

# What drivers leave at a scrap bay, and taking it apart by hand for bits of copper and tin, and iron once the stop's brought any home. Nothing here ticks or writes: see
# Scrapping for the host's side and ScrapStrip for the work itself.
#
# A scrap bay carries scrap, the pieces lying on it, oldest first: {"n", "kind", "bits", "from"}. n is the piece's number, which
# that bay never uses again, kind one of KINDS, bits how many of what it's made of are in it (of()), and from whose or what it came
# off, in words. scrap_n is the last number it used. state.scrap_came is how many bits of copper and how many of tin have come on
# which day, {"day", "bits", "tin", "iron"}, so every PC can tell whether there's more to come. Each has a count of its own, so one never
# takes the other's place.

const BAY := "scrap_bay"
const BITS := "copper_bits"
# {kind: how it's put together}. bits is the fewest and most in one, bolts how many hold it on its frame, and rust how many bits
# of that are mixed in. Wiring has no bolts: its cover's stripped off first instead. of is what it's made of, if it isn't copper.
const KINDS := {
	"radiator": {"name": "Radiator", "some": "a radiator", "bits": Vector2i(2, 3), "bolts": 4, "rust": 3},
	"pipe": {"name": "Copper pipe", "some": "a copper pipe", "bits": Vector2i(1, 2), "bolts": 2, "rust": 2},
	"wiring": {"name": "Old wiring", "some": "some old wiring", "bits": Vector2i(1, 1), "bolts": 0, "rust": 2},
	"mug": {"name": "Pewter mug", "some": "an old pewter mug", "bits": Vector2i(1, 1), "bolts": 2, "rust": 2, "of": Bronze.TIN},
	"plate": {"name": "Pewter plate", "some": "an old pewter plate", "bits": Vector2i(1, 1), "bolts": 2, "rust": 2, "of": Bronze.TIN},
	"brake_drum": {"name": "Brake drum", "some": "an old brake drum", "bits": Vector2i(2, 3), "bolts": 4, "rust": 3, "of": Metals.BITS},
	"camp_oven": {"name": "Camp oven", "some": "a cracked camp oven", "bits": Vector2i(1, 2), "bolts": 2, "rust": 2, "of": Metals.BITS},
}
# What each one's count is called in scrap_came.
const COUNTS := {BITS: "bits", Bronze.TIN: "tin", Metals.BITS: "iron"}
# How likely a driver who stopped is to leave a piece of copper, going back to their car, and then one of tin.
const LEAVES := 0.4
# How many days' worth all the bays hold between them before drivers stop leaving any.
const DAYS_HELD := 2
# How many pieces are drawn on one bay.
const SHOWS := 6
# The host gives nothing for a piece taken apart sooner than this after it's started on. It takes 10 to 20 seconds by hand.
const LEAST := 4.0

# {vehicle: what comes off one}. There's no radiator in a caravan, and no pipe worth having in a car. Anything comes off or out
# of the back of a ute, and a truck's air lines are copper pipe. Anyone can have old pewter in the boot.
const COMES_OFF := {"car": ["radiator", "wiring"], "caravan": ["pipe", "wiring"]}
const VEHICLES := {"semi": "truck"}
const LEFT := "Someone left %s at the scrap bay, off %s"
const NOTHING := "No scrap here yet. Drivers leave some as they go."
const NO_MORE := "That's all the scrap for today."
const ON_IT := "%s is taking that apart"
const CLICK := "Click to take the scrap apart"
const FIRST := "Take the scrap apart first."


# How many bits a day come of copper, or of tin, however many bays there are. Bronze takes one of tin to three of copper, so there's
# far less of it.
static func a_day(crew: int, what := BITS) -> int:
	if what == Metals.BITS:
		return clampi(1 + crew, 2, 5)
	if what == Bronze.TIN:
		return 1 if crew <= 1 else 2 if crew <= 5 else 3 if crew <= 7 else 4
	return clampi(2 + crew, 3, 6)


# What drivers have to leave: iron's only worth their while once they've seen there's a use for it.
static func whats(state: Dictionary) -> Array:
	return [BITS, Bronze.TIN] + ([Metals.BITS] if Metals.is_home(state) else [])


# What a piece of this kind comes apart into.
static func of(kind: String) -> String:
	return KINDS[kind].get("of", BITS)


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


static func bits_on(build: Dictionary, what := BITS) -> int:
	return on(build).reduce(func(sum, one): return sum + (one.bits if of(one.kind) == what else 0), 0)


# How many bits of one of them have come today.
static func came(state: Dictionary, what := BITS) -> int:
	var on_day: Dictionary = state.get("scrap_came", {})
	return on_day.get(COUNTS[what], 0) if on_day.get("day") == state.day else 0


# Whether the whole day's share has been left. A friend turning up can make it bigger.
static func is_all_left(state: Dictionary) -> bool:
	var crew := Unlocks.crew(state)
	return whats(state).all(func(what): return came(state, what) >= a_day(crew, what))


# How many more bits of one of them can come today: what's left of the day's, and never past what the bays hold.
static func room(state: Dictionary, what := BITS) -> int:
	var day := a_day(Unlocks.crew(state), what)
	var held := 0
	for build: Dictionary in state.builds.values():
		if is_bay(build):
			held += bits_on(build, what)
	return maxi(mini(day - came(state, what), day * DAYS_HELD - held), 0)


# A piece of copper or tin that this vehicle would have and that fits in what's left, or {} with no room: {"kind", "bits"}.
static func draw(left: int, vehicle_kind: String, luck: RandomNumberGenerator, what := BITS) -> Dictionary:
	var comes: Array = COMES_OFF.get(vehicle_kind, KINDS.keys()) if what == BITS else KINDS.keys()
	var kinds: Array = comes.filter(func(kind): return of(kind) == what and KINDS[kind].bits.x <= left)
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
	if not on_day is Dictionary or not on_day.get("day") is int or not on_day.get("bits") is int or not on_day.get("tin", 0) is int or not on_day.get("iron", 0) is int:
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
