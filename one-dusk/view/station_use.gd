class_name StationUse
extends RefCounted

# What E does at a station right now. If only one thing makes sense, it's done at once. Otherwise a panel opens.
# The answer is a deed, for Hands to do:
#   {ask, args}         ask the host. If it takes time (TimedWork.SECONDS), still(view, me) says whether it can go on
#   {open}              open a panel, from a page(view, me)
#   {say}               show this above my head
#   {}                  nothing
# The host refuses whatever can't be done and says why, so this only answers where its reason wouldn't help.

const POT_TAKES := {"sauce": "tomatoes", "meat": "beef"}


static func at(station: String, view: Dictionary, me: String) -> Dictionary:
	var crate: Variant = FoodWords.held_crate(view, me)
	match station:
		"hill", "creek":
			return {"ask": "pick", "args": {"bed": station}}
		"shelves":
			return _shelves(view, me, crate)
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
	if station.begins_with(Stations.CRATE) and view.crates.has(Stations.number_in(station)):
		return {"ask": "take", "args": {"crate": Stations.number_in(station)}}
	return {}


static func _shelves(view: Dictionary, me: String, crate: Variant) -> Dictionary:
	if crate != null:
		return {"ask": "put", "args": {"spot": "shelf"}}
	return {"say": "Nothing on the shelves yet."} if CratesPage.shelves(view, me).is_empty() else {"open": CratesPage.shelves}


# Planks cost everyone's money, so they always go through the panel.
static func _deliveries(view: Dictionary, me: String) -> Dictionary:
	var crates := CratesPage.crates_at(view, "road")
	if crates.size() == 1 and view.players[me].holding == null:
		return {"ask": "take", "args": {"crate": crates[0].id}}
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
