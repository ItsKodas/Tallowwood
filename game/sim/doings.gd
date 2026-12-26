class_name Doings
extends RefCounted

# What everyone's up to, in a few words, for the list of who's here (PeopleList). The host says it for the staff, as only it
# knows; every PC works it out for the players from what it's heard.

# What a staff member can be said to be doing. make has the dish after it, as "make garden_salad".
const WORDS := {
	"coming": "On the way in", "stuck": "Nowhere to park", "leaving": "Heading home", "serving": "Serving", "till": "At the counter", "heading": "Heading over", "aside": "Standing aside",
	"bringing": "Bringing an order", "telling": "Seeing to an order", "restocking": "Restocking", "tidying": "Tidying up", "binning": "Binning old food",
	"watering": "Watering", "filling": "Filling their can", "picking": "Picking crops", "storing": "Storing crops",
	"planting": "Planting", "digging": "Digging", "seeds": "Fetching seeds",
	"table": "At the prep table", "bench": "Working at a bench", "nothing": "Nothing to do",
}
# Each of Messages.WORK a player can be at.
const WORK := {
	"axe": "Chopping wood", "pickaxe": "Breaking rock", "scythe": "Cutting grass", "hammer": "Building", "hoe": "Digging", "knife": "Making food",
	"mill": "Milling", "mill_back": "Milling", "spanner": "Taking scrap apart", "bellows": "At the furnace", "mallet": "At the anvil", "saw": "Sawing", Messages.THINKS: "Thinking",
}
const MAKING := "Making %s"
const WALKING := "Walking"
const IDLE := "Resting"
# Between jobs they're still said to be at the last one for this long, so it never flickers.
const LINGERS := 3.0


# On the host: {name: what they're doing} for everyone who's on now, and whoever hasn't left yet.
static func of_staff(home: Homestead) -> Dictionary:
	var out := {}
	var state := home.state
	for name: String in state.get("staff", {}):
		var one: Dictionary = state.staff[name]
		var walker := home.staff.walker_of(name)
		if not walker.is_empty():
			out[name] = _of_walker(state, one, walker)
		elif Staff.is_on(one, state.hour):
			out[name] = "stuck" if one.get("no_park", false) else "coming"
	return out


static func _of_walker(state: Dictionary, one: Dictionary, walker: Dictionary) -> String:
	var now := _busy_with(state, one, walker)
	if now != "":
		walker.said = now
	elif walker.get("idle", 0.0) >= LINGERS or not walker.has("said"):
		walker.said = "nothing"
	return walker.said


# "" for nothing in particular, or on the way from one thing to the next.
static func _busy_with(state: Dictionary, one: Dictionary, walker: Dictionary) -> String:
	if walker.doing in ["home", "gone"]:
		return "leaving"
	var prepping: Dictionary = state.get("prepping", {}).get(walker.name, {})
	if not prepping.is_empty():
		return "make %s" % prepping.get("dish", "")
	if walker.has("trip"):
		return _trip(walker.trip)
	if walker.get("order", 0) != 0:
		return "telling" if walker.get("telling", false) else "bringing"
	# Called to a till, they're serving from when they set off, not still at whatever they were doing.
	if walker.get("till", 0) != 0:
		return "serving"
	if walker.carries != "" or walker.doing == "fetching":
		return "serving"
	if BenchHands.is_at_one(walker):
		return "bench" if walker.doing == "at_post" else "heading"
	if one.job != "needed" and walker.doing in ["to_post", "aside"]:
		return "heading" if walker.doing == "to_post" else "aside"
	if walker.has("farm") and walker.doing == "farming":
		return _farming(state, walker)
	if walker.doing == "at_post":
		var build: Dictionary = state.builds.get(Dishes.spot_for(state, one.post), {}) if one.job == "counter" else {}
		if build.get("ticket") != null or build.get("waiting", 0) > 0:
			return "serving"
		return "till" if one.job == "counter" else "table" if one.job == "prep" else ""
	return "heading" if walker.doing == "to_post" else ""


static func _trip(trip: Dictionary) -> String:
	var kinds: Array = trip.get("drops", []).map(func(drop): return drop.get("kind", ""))
	return "binning" if "bin" in kinds else "tidying" if "tidy" in kinds else "restocking"


static func _farming(state: Dictionary, walker: Dictionary) -> String:
	var farm: Dictionary = walker.farm
	if farm.has("cell"):
		var soil: Dictionary = state.soil.get(farm.cell, {})
		if Garden.is_ripe(soil, state.day):
			return "picking"
		return "watering" if Garden.is_growing(soil, state.day) else "digging" if Garden.is_dead(soil) or not Garden.can_plant(soil) else "planting"
	if farm.has("fetch"):
		return "seeds"
	var what: String = state.builds.get(farm.get("id", 0), {}).get("what", "")
	if what in [Water.TANK, "pond"] + Pipes.TAPS:
		return "filling"
	# Done from where they stood, with nowhere to walk to: Farmhands says what it was.
	return "storing" if what != "" else farm.get("did", "")


# On any PC: what a staff member was last said to be doing, in words. Nothing from the host is shown as it came.
static func staff_words(said: Variant) -> String:
	if not said is String:
		return ""
	if said.begins_with("make "):
		return _making(said.trim_prefix("make "))
	return WORDS.get(said, "")


static func _making(dish: String) -> String:
	var item: Dictionary = Things.ITEMS.get(dish, {})
	return MAKING % item.get("many", item.name.to_lower()) if item.has("name") else "Making something"


# Whether a player in the middle of this goes on being said to be for a moment after: a swing, not a sit down.
static func lingers(words: String) -> bool:
	return words in WORK.values()


# What a player's doing. heard is what's known of them now, {work, held, position}, and has_moved whether they've gone anywhere since the last look.
static func player_words(state: Dictionary, name: String, heard: Dictionary, has_moved: bool) -> String:
	var person: Dictionary = state.people[name]
	if Rescue.is_out(person):
		return "Passed out" if Rescue.is_late(person) or Rescue.is_from_dark(person) else "Knocked out"
	match Homestead.where_of(state, name):
		Town.IN_TOWN:
			return "In town"
		Town.RIDING:
			return "In the cab"
		Mine.IN_MINE:
			if state.get("mine", MineState.none()).on.has(name):
				return "Splitting a rock"
			var at: Variant = heard.get("position")
			return "In the mine" if at is Vector2 and Mine.is_underground(Mine.to_local(at)) else "At the mine"
	if person.get("asleep", false):
		return "Asleep"
	var holder := Larks.held_by(person)
	if holder != "":
		return "Being carried"
	if Larks.is_flat(person):
		return "Flat on their back"
	var friend := Larks.holds(state, name)
	if friend != "":
		return "Carrying %s" % friend
	var prepping: Dictionary = state.get("prepping", {}).get(name, {})
	if not prepping.is_empty():
		return _making(prepping.get("dish", ""))
	var bench: Dictionary = state.get("work", {}).get(state.get("hands_on", {}).get(name, {}).get("id", 0), {})
	if not bench.get("jobs", []).is_empty() and state.hands_on[name].piece == Benches.PIECE:
		return _making(bench.jobs[0].item)
	var work: String = heard.get("work", "")
	if WORK.has(work) and work != Messages.THINKS:
		return WORK[work]
	if state.get("carrying", {}).has(name):
		return "Moving things"
	if not person.get("plates", []).is_empty():
		return "Carrying food"
	if not person.get("seat", {}).is_empty():
		return "Sitting down"
	var jobs: Array = state.get("work", {}).get(name, {}).get("jobs", [])
	if not jobs.is_empty():
		return _making(jobs[0].item)
	if work == Messages.THINKS:
		return WORK[work]
	return WALKING if has_moved else IDLE
