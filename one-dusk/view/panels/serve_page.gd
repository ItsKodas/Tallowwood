class_name ServePage
extends RefCounted

# Two people from one vehicle are waiting and I've got one plate. Who's it for?


static func page(view: Dictionary, me: String, vehicle_id: int) -> Dictionary:
	if not StationWords.is_carrying_a_plate(view, me):
		return {}
	var waiting := YardWords.together(vehicle_id, view).filter(func(diner): return StationWords.is_waiting(diner) and StationWords.is_in(diner, view))
	if waiting.is_empty():
		return {}
	var plate: Dictionary = view.plates[view.players[me].holding.id]
	return {"title": "Who's it for?", "lines": [FoodWords.plate(plate, view.now)], "rows": waiting.map(_row.bind(view))}


static func _row(diner: Dictionary, view: Dictionary) -> Dictionary:
	return {
		"key": "diner:%d" % diner.id, "name": "The " + YardWords.seat(diner, view), "detail": YardWords.order(diner), "at_once": true,
		"buttons": [{"text": "Serve", "icon": "plate", "do": {"ask": "serve", "args": {"diner": diner.id}, "closes": true}}],
	}
