class_name Benches
extends RefCounted

# Working at a bench: the same few motions for everything that's made at one, looped for as long as there's something queued. How fast it goes is up to
# whoever's there. Speeds are how many times as fast as the seconds in Things.RECIPES, so at 1 a pair of planks takes 1.5 seconds. The host counts it
# all (see Benchwork), and BenchStrip is where I do it.

# "saw" is dragged left and right, "hammer" is clicked, and "bellows" are dragged up and down. A recipe says which with "motion", or else it's hammered.
const HAMMER := "hammer"
# How many strokes a second count, going flat out. They're all worth the same by then.
const TOP := {"saw": 3.0, "hammer": 4.5, "bellows": 2.5}
const FLAT_OUT := 3.0
# Holding the button still, somebody on staff, and somebody just standing there.
const HELD := 0.75
const STAFF := 1.0
const STANDING := 0.25
# This many seconds' worth of strokes can turn up late, all at once, and still count.
const LATE := 3.0

# How many can work at one. An anvil's small, and one's plenty.
const PLACES := {"anvil": 1}
const MOST_PLACES := 2
# Somebody who hasn't landed a stroke for this long gives up their place. The next one takes it back.
const KEEPS_PLACE := 10.0
# In state.hands_on, where -1 is a tool being sharpened on an anvil.
const PIECE := -2

# What a second takes out of somebody at 1, and how steeply that climbs. Flat out it's about 1, where chopping is Energy.HEAVY.
const TIRES := 0.055
const TIRES_MORE := 2.6

const TAKEN := "%s on it."
const SHARPENING_THERE := "%s's sharpening something on it."
const IN_USE := "%s's working at it."
const NOBODY_ON := "Waiting for somebody"


static func motion_of(item: String) -> String:
	return Things.RECIPES.get(item, {}).get("motion", HAMMER)


# How many seconds of the recipe a stroke does.
static func worth(motion: String) -> float:
	return FLAT_OUT / TOP[motion]


static func is_bench(build: Variant) -> bool:
	return build is Dictionary and Things.BUILDS[build.what].get("makes", false) and build.left <= 0


# As fast as this person can go now. Being worn out or groggy slows it as it does a swing.
static func top_for(state: Dictionary, name: String) -> float:
	return FLAT_OUT * Homestead.SWING_SECONDS / Homestead.swing_seconds(state, name)


# Whether anyone's really getting on with it, and not only standing by.
static func is_worked(state: Dictionary, id: int) -> bool:
	return Making.has_work(state, id) and Making.pace_of(state, id) > Benchwork.WORKED


# How long somebody's swing takes at this speed: there and back for what's dragged, which is two strokes.
static func swing_seconds(motion: String, speed: float) -> float:
	var strokes := maxf(speed, HELD) / worth(motion)
	return clampf((1.0 if motion == HAMMER else 2.0) / strokes, 0.3, 1.6)


# The same for whoever's seen working at one, or 0 for anyone who isn't.
static func seen_swinging(state: Dictionary, name: String) -> float:
	var on: Dictionary = state.get("hands_on", {}).get(name, {})
	var work: Dictionary = state.get("work", {}).get(on.get("id", 0), {})
	if on.get("piece", 0) != PIECE or work.get("jobs", []).is_empty():
		return 0.0
	var who := maxi(working_at(state, on.id).size() + (1 if work.get("staff", "") != "" else 0), 1)
	return swing_seconds(motion_of(work.jobs[0].item), work.get("pace", 0.0) / who)


# Which of Messages.WORK somebody doing this looks to be at.
static func looks_like(motion: String) -> String:
	return "mallet" if motion == HAMMER else motion


# Energy a second, going this fast.
static func tires(speed: float) -> float:
	return TIRES * pow(speed, TIRES_MORE)


static func places(build: Dictionary) -> int:
	return PLACES.get(build.what, MOST_PLACES)


# Which of us are making something at it.
static func working_at(state: Dictionary, id: int) -> Array:
	var on: Dictionary = state.get("hands_on", {})
	return on.keys().filter(func(name): return on[name].id == id and on[name].piece == PIECE)


# {look id: [which of Messages.WORK, how long each swing takes]} for everyone on staff who's working at one, for drawing them.
static func staff_at(state: Dictionary) -> Dictionary:
	var out := {}
	for id in state.get("work", {}):
		var work: Dictionary = state.work[id]
		var one: Dictionary = state.get("staff", {}).get(work.get("staff", ""), {})
		if id is int and not one.is_empty() and not work.jobs.is_empty():
			var motion := motion_of(work.jobs[0].item)
			out[one.look] = [looks_like(motion), swing_seconds(motion, STAFF)]
	return out


# Why somebody can't work at it, or "". It doesn't look at how far off they are.
static func why_not(state: Dictionary, id: int, name: String) -> String:
	if not is_bench(state.builds.get(id)):
		return Homestead.GONE
	if Homestead.carried_by(state, id) != "":
		return Homestead.CARRIED
	var sharpens := Homestead.hands_on_by(state, id)
	if sharpens not in ["", name]:
		return SHARPENING_THERE % sharpens
	var others := working_at(state, id).filter(func(one): return one != name)
	return taken_by(others) if others.size() >= places(state.builds[id]) else ""


static func taken_by(names: Array) -> String:
	return TAKEN % ("%s's" % names[0] if names.size() == 1 else "%s are" % " and ".join(names))


# Who's working at it that isn't them, for picking it up or taking it down, or "".
static func why_not_lift(state: Dictionary, id: int, name: String) -> String:
	var others := working_at(state, id).filter(func(one): return one != name)
	return "" if others.is_empty() else IN_USE % others[0]
