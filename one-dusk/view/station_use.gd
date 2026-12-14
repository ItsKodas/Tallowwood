class_name StationUse
extends RefCounted

# What E does at a station right now. If only one thing makes sense, it's done at once. Otherwise a panel opens.
# The answer is a deed, for Hands to do:
#   {ask, args}         ask the host. If it takes time (TimedWork.SECONDS), still(view, me) says whether it can go on
#   {open}              open a panel, from a page(view, me)
#   {place}             choose where with the mouse. See Placing
#   {say}               show this above my head
#   {}                  nothing
# The host refuses whatever can't be done and says why, so this only answers where its reason wouldn't help.
# mine is what only this PC knows. See Hands.mine().

const POT_TAKES := {"sauce": "tomatoes", "meat": "beef"}
const NOTHING_MOVES := "Nothing moves until everyone's ready."
const ALL_DONE := "That's the evening done."
const PRACTICE_DONE := "That's practice done."


static func at(station: String, view: Dictionary, me: String, mine := {}) -> Dictionary:
	if view.over:
		return {"say": PRACTICE_DONE if view.phase == "practice" else ALL_DONE}
	if station.begins_with(Stations.VEHICLE):
		return YardUse.at(Stations.number_in(station), view, me, mine).do
	match station:
		"pass":
			return {"open": BoardPage.page} if Allowed.now("set_board", view) else {"open": PassPage.page.bind(mine.get("ticket", 0))}
		"radio":
			return _radio(view, me)
		"sign":
			return {"open": SignPage.page} if Allowed.now("set_sign", view) else {}
		"shelves":
			return _shelves(view, me)
	return _working(station, view, me) if Allowed.work(view) else {"say": NOTHING_MOVES}


static func _working(station: String, view: Dictionary, me: String) -> Dictionary:
	var crate: Variant = FoodWords.held_crate(view, me)
	match station:
		"hill", "creek":
			return {"ask": "pick", "args": {"bed": station}}
		"drop":
			return _deliveries(view, me)
		"chopping_board":
			return _chopping_board(view, me, crate)
		"sauce_pot", "meat_pot":
			return _pot(station.trim_suffix("_pot"), view, crate)
		"sauce_fire", "meat_fire":
			return {"open": FirePage.fire.bind(station.trim_suffix("_fire"))}
		"rack":
			return {"say": "No fires on the rack. Lay one at the wood pile."} if view.rack.is_empty() else {"open": FirePage.rack}
		"wood":
			return {"open": WoodPage.page}
		Stations.BUILD_AREA:
			return {"open": BuildPage.page}
	if station.begins_with(Stations.CRATE) and view.crates.has(Stations.number_in(station)):
		return {"ask": "take", "args": {"crate": Stations.number_in(station)}}
	return {}


# Anyone can look things over and taste them, even in the pause.
static func _shelves(view: Dictionary, me: String) -> Dictionary:
	if FoodWords.held_crate(view, me) != null and Allowed.now("put", view):
		return {"ask": "put", "args": {"spot": "shelf"}}
	return {"say": "Nothing on the shelves yet."} if CratesPage.shelves(view, me).is_empty() else {"open": CratesPage.shelves}


# Planks cost everyone's money, so they always go through the panel.
static func _deliveries(view: Dictionary, me: String) -> Dictionary:
	var crates := CratesPage.crates_at(view, "road")
	if crates.size() == 1 and view.players[me].holding == null:
		return {"ask": "take", "args": {"crate": crates[0].id}}
	if crates.is_empty() and not view.today.planks_bought and view.money < Tuning.EXTRA_PLANKS_COST:
		return {"say": "More planks cost $%d, and we haven't got it yet." % Tuning.EXTRA_PLANKS_COST}
	return {"ask": "buy", "args": {"item": "planks"}} if CratesPage.deliveries(view, me).is_empty() else {"open": CratesPage.deliveries}


static func _chopping_board(view: Dictionary, me: String, crate: Variant) -> Dictionary:
	if crate == null:
		return {"say": "Bring a crate of tomatoes here to chop."}
	if ChopPage.page(view, me).is_empty():
		return {"ask": "chop", "args": {"style": Food.CUTS[0]}, "still": ChopPage.can_chop}
	return {"open": ChopPage.page}


static func _pot(pot: String, view: Dictionary, crate: Variant) -> Dictionary:
	if view.pots[pot].crate == null:
		return {"say": "The %s pot's empty. It takes %s." % [pot, POT_TAKES[pot]]} if crate == null else {"ask": "load_pot", "args": {"pot": pot}}
	if view.pots[pot].says == Lines.CATCHING:
		return {"ask": "stir", "args": {"pot": pot}}
	return {"open": PotPage.page.bind(pot)}


# Only whoever answered it knows the news. They can hear it again.
static func _radio(view: Dictionary, me: String) -> Dictionary:
	if not Allowed.now("answer_radio", view):
		return {"say": "Only static."}
	if not view.forecast.heard_by in ["", me]:
		return {"say": "%s caught the news. Ask them." % view.forecast.heard_by}
	return {"ask": "answer_radio", "args": {}, "hear": RadioPage.page}
