class_name StationWords
extends RefCounted

# What to show beside the station someone is at. Anything that can be used starts a line with "E: ".

const PLAIN := {
	"chopping_board": "E: chop tomatoes",
	"rack": "E: pick a laid fire",
	"shelves": "E: use the shelves",
	"pass": "E: use the pass",
	"wood": "E: lay a fire",
	Stations.BUILD_AREA: "E: build something",
}
# From the least ripe to the most. The fruit's color says the same.
const RIPENESS := ["Still green.", "Barely ripe.", "Ripe.", "Very ripe.", "As ripe as they get."]

const WORKING := {"chop": "Chopping.", "plate": "Plating up.", "build": "Building.", "patch": "Fixing it."}


# While timed work is going on.
static func working(word: String) -> String:
	return WORKING[word] + "\nWalk off or press Esc to stop"


# me is whose hands to look in, if anyone's.
static func prompt(station: String, view: Dictionary, me := "") -> String:
	if station.begins_with(Stations.VEHICLE):
		return _vehicle(_find(view.yard.vehicles, Stations.number_in(station)), view, me)
	if station.begins_with(Stations.CRATE):
		var crate: Variant = view.crates.get(Stations.number_in(station))
		return "" if crate == null else "E: pick up the %s" % crate.kind
	var is_carrying_a_crate := FoodWords.held_crate(view, me) != null
	match station:
		"hill", "creek":
			return _bed(station, view.beds[station])
		"shelves":
			return "E: put it on the shelves" if is_carrying_a_crate else PLAIN.shelves
		"sauce_pot", "meat_pot":
			return _pot(station.trim_suffix("_pot"), view, is_carrying_a_crate)
		"sauce_fire", "meat_fire":
			var pot := station.trim_suffix("_fire")
			var heat: String = view.pots[pot].fire.heat
			return "E: light the %s fire" % pot if heat == "" else "%s\nE: feed the %s fire" % [FireWords.HEATS[heat], pot]
		"radio":
			return _radio(view)
		"sign":
			return _sign(view)
		"drop":
			return "E: pick up a delivery" if _has_deliveries(view) else "E: buy planks"
	return PLAIN.get(station, "")


static func _bed(name: String, bed: Dictionary) -> String:
	if bed.crates <= 0:
		return "All picked"
	return "%s\nE: pick %s tomatoes" % [RIPENESS[bed.ripeness - Tuning.RIPENESS_MIN], name]


static func _pot(name: String, view: Dictionary, is_carrying_a_crate: bool) -> String:
	var pot: Dictionary = view.pots[name]
	if pot.crate != null and pot.says == Lines.CATCHING:
		return pot.says + "\nE: stir it"
	if pot.crate == null and is_carrying_a_crate:
		return "E: put it in the %s pot" % name
	return (pot.says + "\nE: use the %s pot" % name).strip_edges()


static func _radio(view: Dictionary) -> String:
	if view.forecast.heard_by != "":
		return "%s caught the news" % view.forecast.heard_by
	return "E: answer the radio" if view.phase == "prep" else "Just static"


static func _sign(view: Dictionary) -> String:
	if view.phase == "pause":
		return "E: change the Sign"
	return "Nothing on the Sign tonight" if view.yard.sign.line == "" else "The Sign says %s" % view.yard.sign.line


static func _has_deliveries(view: Dictionary) -> bool:
	return view.crates.values().any(func(crate): return crate.where == "road")


static func _vehicle(vehicle: Variant, view: Dictionary, me: String) -> String:
	if vehicle == null:
		return ""
	if vehicle.square == 0:
		return "E: park %s" % ("Col's semi" if vehicle.col else "the " + vehicle.kind)
	var waiting: Array = view.yard.diners.filter(func(d): return d.vehicle == vehicle.id and is_waiting(d))
	var has_ordered: bool = waiting.any(func(d): return is_in(d, view))
	if has_ordered and is_carrying_a_plate(view, me):
		return "E: serve them"
	if waiting.any(func(d): return not is_in(d, view)):
		return "E: take an order"
	if vehicle.loose:
		return "E: fix their tray board"
	return "E: serve them" if has_ordered else "They're all done"


static func is_waiting(diner: Dictionary) -> bool:
	return not diner.served and diner.patience > 0.0


# Their order has been taken, whether or not the bell is holding it.
static func is_in(diner: Dictionary, view: Dictionary) -> bool:
	return view.yard.orders.has(diner.id) or view.yard.bell.held.has(diner.id)


static func is_carrying_a_plate(view: Dictionary, me: String) -> bool:
	var holding: Variant = view.players.get(me, {}).get("holding")
	return holding != null and holding.what == "plate"


static func _find(things: Array, id: int) -> Variant:
	var found := things.filter(func(thing): return thing.id == id)
	return null if found.is_empty() else found[0]
