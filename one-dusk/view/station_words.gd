class_name StationWords
extends RefCounted

# What to show beside the station someone is at. A line starts with "E: " only if E would really do something.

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

const HANDS_FULL := "Your hands are full"
const WORKING := {"chop": "Chopping.", "plate": "Plating up.", "build": "Building.", "patch": "Fixing it."}


# While timed work is going on.
static func working(word: String) -> String:
	return WORKING[word] + "\nWalk off or press Esc to stop"


# me is whose hands to look in, if anyone's. mine is what only this PC knows. See Hands.mine().
static func prompt(station: String, view: Dictionary, me := "", mine := {}) -> String:
	if view.over:
		return ""
	if station.begins_with(Stations.VEHICLE):
		return YardUse.at(Stations.number_in(station), view, me, mine).words
	match station:
		"hill", "creek":
			return _bed(station, view, me)
		"radio":
			return _radio(view, me)
		"sign":
			return _sign(view)
		"shelves":
			return _shelves(view, me)
		"pass":
			return "E: change tonight's board" if Allowed.now("set_board", view) else PLAIN[station]
		"sauce_pot", "meat_pot":
			return _pot(station.trim_suffix("_pot"), view, FoodWords.held_crate(view, me))
	return _working(station, view, me) if Allowed.work(view) else ""


static func _working(station: String, view: Dictionary, me: String) -> String:
	if station.begins_with(Stations.CRATE):
		var crate: Variant = view.crates.get(Stations.number_in(station))
		return "" if crate == null else HANDS_FULL if _has_full_hands(view, me) else "E: pick up the %s" % crate.kind
	match station:
		"sauce_fire", "meat_fire":
			var pot := station.trim_suffix("_fire")
			var heat: String = view.pots[pot].fire.heat
			return "E: light the %s fire" % pot if heat == "" else "%s\nE: feed the %s fire" % [FireWords.HEATS[heat], pot]
		"drop":
			return _deliveries(view)
		"rack":
			return "No fires laid yet" if view.rack.is_empty() else PLAIN.rack
		"chopping_board":
			return PLAIN.chopping_board if me == "" or ChopPage.can_chop(view, me) else "For whole, raw tomatoes"
	return PLAIN.get(station, "")


static func _bed(name: String, view: Dictionary, me: String) -> String:
	var bed: Dictionary = view.beds[name]
	if bed.crates <= 0:
		return "All picked"
	var ripeness: String = RIPENESS[bed.ripeness - Tuning.RIPENESS_MIN]
	if not Allowed.now("pick", view):
		return ripeness
	return ripeness + "\n" + (HANDS_FULL if _has_full_hands(view, me) else "E: pick %s tomatoes" % name)


static func _shelves(view: Dictionary, me: String) -> String:
	if FoodWords.held_crate(view, me) != null and Allowed.now("put", view):
		return "E: put it on the shelves"
	return "Nothing on the shelves yet" if me != "" and CratesPage.shelves(view, me).is_empty() else PLAIN.shelves


static func _pot(name: String, view: Dictionary, carried: Variant) -> String:
	var pot: Dictionary = view.pots[name]
	var use := "E: use the %s pot" % name
	if pot.crate == null:
		use = "For %s" % StationUse.POT_TAKES[name]
		if carried != null and Kitchen.POT_FOR.get(carried.kind) == name:
			use = "E: put it in the %s pot" % name
	elif pot.says == Lines.CATCHING:
		use = "E: stir it"
	return (pot.says + ("\n" + use if Allowed.work(view) else "")).strip_edges()


static func _radio(view: Dictionary, me: String) -> String:
	if not Allowed.now("answer_radio", view):
		return "Just static"
	if view.forecast.heard_by == "":
		return "E: answer the radio"
	return "E: hear the news again" if view.forecast.heard_by == me else "%s caught the news" % view.forecast.heard_by


static func _sign(view: Dictionary) -> String:
	if Allowed.now("set_sign", view):
		return "E: change the Sign"
	return "Nothing on the Sign tonight" if view.yard.sign.line == "" else "The Sign says %s" % view.yard.sign.line


static func _deliveries(view: Dictionary) -> String:
	if not CratesPage.crates_at(view, "road").is_empty():
		return "E: pick up a delivery"
	if view.today.planks_bought:
		return "No deliveries left"
	return "E: buy planks" if view.money >= Tuning.EXTRA_PLANKS_COST else "Planks cost $%d" % Tuning.EXTRA_PLANKS_COST


static func _has_full_hands(view: Dictionary, me: String) -> bool:
	return view.players.get(me, {}).get("holding") != null


static func is_waiting(diner: Dictionary) -> bool:
	return not diner.served and diner.patience > 0.0


# Their order has been taken, whether or not the bell is holding it.
static func is_in(diner: Dictionary, view: Dictionary) -> bool:
	return view.yard.orders.has(diner.id) or view.yard.bell.held.has(diner.id)


static func is_carrying_a_plate(view: Dictionary, me: String) -> bool:
	var holding: Variant = view.players.get(me, {}).get("holding")
	return holding != null and holding.what == "plate"
