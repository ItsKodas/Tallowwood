class_name YardUse
extends RefCounted

# What E does at a vehicle, or beside one of its people at a bench, and what the prompt says about it: {words, do}.
# They're worked out together, so the prompt never offers something E doesn't do.
# mine is what only this PC knows: {ticket, at_bench}. See Hands.mine().

const NO_ROOM := "There's no room for %s yet."


static func at(vehicle_id: int, view: Dictionary, me: String, mine := {}) -> Dictionary:
	var vehicle: Variant = YardWords.find(view.yard.vehicles, vehicle_id)
	if vehicle == null:
		return _what("", {})
	if vehicle.square == 0:
		return _on_the_road(vehicle, view)
	var waiting := YardWords.together(vehicle_id, view).filter(StationWords.is_waiting)
	var ordered := waiting.filter(func(diner): return StationWords.is_in(diner, view))
	if not ordered.is_empty() and StationWords.is_carrying_a_plate(view, me):
		return _serve(ordered, vehicle_id, view, mine.get("ticket", 0))
	for diner in waiting:
		if not ordered.has(diner):
			var ask := {"ask": "take_order", "args": {"diner": diner.id}}
			if view.yard.bell.hold_left > 0.0:
				ask.done = "Got their order. The bell's holding it for now."
			return _what("E: take an order", ask)
	if vehicle.loose and not mine.get("at_bench", false):
		return _what("E: fix their tray board", {"ask": "patch", "args": {"vehicle": vehicle_id}, "still": _can_patch.bind(vehicle_id)})
	if not ordered.is_empty():
		return _what("Waiting for their food", {"say": "They've ordered. Bring them a plate from the pass."})
	return _what("They're all done", {})


static func _on_the_road(vehicle: Dictionary, view: Dictionary) -> Dictionary:
	var called: String = "Col's semi" if vehicle.col else "the " + vehicle.kind
	if PlaceSpots.first_gap(vehicle, view.yard) == 0:
		return _what(NO_ROOM % called, {"say": NO_ROOM % called + " Someone has to leave, or we could build more parking."})
	return _what("E: park " + called, {"place": PlaceSpots.park.bind(vehicle.id), "hint": "Click a square to park %s" % called, "focus": PlaceSpots.row_middle(view)})


static func _serve(ordered: Array, vehicle_id: int, view: Dictionary, ticket: int) -> Dictionary:
	var chosen := ordered.filter(func(diner): return diner.id == ticket)
	if ordered.size() > 1 and chosen.is_empty():
		return _what("E: serve one of them", {"open": ServePage.page.bind(vehicle_id), "icon": "serve"})
	var diner: Dictionary = (chosen + ordered)[0]
	var called: String = "them" if YardWords.together(vehicle_id, view).size() == 1 else "the " + YardWords.seat(diner, view)
	return _what("E: serve " + called, {"ask": "serve", "args": {"diner": diner.id}})


static func _can_patch(view: Dictionary, _me: String, vehicle_id: int) -> bool:
	var vehicle: Variant = YardWords.find(view.yard.vehicles, vehicle_id)
	return vehicle != null and vehicle.loose


static func _what(words: String, deed: Dictionary) -> Dictionary:
	return {"words": words, "do": deed}
