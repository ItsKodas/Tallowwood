class_name PassPage
extends RefCounted

# The pass once there's food to send out: dishes to make, the bell, plates, and the order tickets, oldest first. Plates
# come and go, so they're after the rest, where they don't move anyone's number keys.
# ticket is the diner whose ticket I've picked up, or 0. Once I've got one, the others make room for it.
# TicketNote keeps its words in front of me.

# The most things to choose from at once. The newest tickets wait their turn, and the page
# says how many there are.
const MOST_ROWS := 9
const FEWEST_TICKETS := 2


static func page(view: Dictionary, me: String, ticket: int) -> Dictionary:
	if not Allowed.work(view):
		return {}
	var holding: Variant = view.players[me].holding
	var orders: Array = view.yard.orders.map(func(id): return YardWords.find(view.yard.diners, id)).filter(func(diner): return diner != null)
	var chosen: Variant = YardWords.find(orders, ticket)
	var rows := []
	if holding != null and holding.what == "plate":
		rows.append_array(_in_hand(view.plates[holding.id], view.now))
	else:
		for dish in view.board:
			rows.append(PlatePage.dish_row(view, dish) if holding == null else _full_hands(view, dish))
	if Allowed.now("bell", view):
		rows.append(_bell(view.yard.bell))
	var tickets := orders if chosen == null else [chosen]
	var plates: Array = view.plates.values().filter(func(plate): return plate.where == "pass")
	var room := MOST_ROWS - rows.size()
	var more := {"plates": plates.size(), "tickets": tickets.size()}
	plates = plates.slice(0, room - mini(tickets.size(), FEWEST_TICKETS))
	tickets = tickets.slice(0, room - plates.size())
	more.plates -= plates.size()
	more.tickets -= tickets.size()
	rows.append_array(plates.map(_on_the_pass.bind(holding == null, view.now)))
	rows.append_array(tickets.map(_ticket.bind(view, ticket, holding != null and holding.what == "plate")))
	return {"title": "The pass", "lines": ["No orders yet."] if orders.is_empty() else [], "rows": rows, "more": more, "start": _start(rows, chosen == null)}


# Never the bell. Where there's nothing to make a plate from, the faded dish says what's missing.
static func _start(rows: Array, wants_ticket: bool) -> String:
	var groups := rows.map(func(row): return row.group)
	for group in (["tickets"] if wants_ticket else []) + ["plates"]:
		if groups.has(group):
			return group
	return "dishes"


static func _full_hands(view: Dictionary, dish: String) -> Dictionary:
	return PlatePage.dish_row(view, dish).merged({"label": "Can't make %s yet" % dish, "detail": "Your hands are full.", "buttons": []}, true)


static func _in_hand(plate: Dictionary, now: float) -> Array:
	var key := "plate:%d" % plate.id
	return [
		{"key": key, "name": FoodWords.plate(plate, now), "detail": "In your hands.", "group": "plates", "buttons": [
			{"text": "Leave it", "icon": "put_down", "do": {"ask": "leave_plate", "args": {}, "closes": true}}, _taste(plate)]},
		{"key": "scrap", "name": "Scrap it", "detail": "It's gone for good.", "group": "plates", "buttons": [
			{"text": "Scrap it", "icon": "scrap", "do": {"ask": "scrap_plate", "args": {"plate": plate.id}, "closes": true}}]},
	]


static func _on_the_pass(plate: Dictionary, has_free_hands: bool, now: float) -> Dictionary:
	var buttons := [_taste(plate)]
	if has_free_hands:
		buttons.push_front({"text": "Take it", "icon": "plate", "do": {"ask": "take_plate", "args": {"plate": plate.id}, "closes": true}})
	return {"key": "plate:%d" % plate.id, "name": FoodWords.plate(plate, now), "detail": "Ready to go out.", "group": "plates", "buttons": buttons}


# The host says how it tastes.
static func _taste(plate: Dictionary) -> Dictionary:
	return {"text": "Taste", "icon": "taste", "do": {"ask": "taste", "args": {"plate": plate.id}, "tells": true}}


static func _bell(bell: Dictionary) -> Dictionary:
	var detail := "Holds new orders for a minute, so the kitchen can catch up."
	if bell.hold_left > 0.0:
		detail = "Holding new orders. Ring it again to let them through."
	elif bell.wait_left > 0.0:
		detail = "Just rung. Give it a rest for a bit."
	return {"key": "bell", "name": "The bell", "detail": detail, "group": "bell", "buttons": [] if bell.wait_left > 0.0 else [{"text": "Ring it", "icon": "bell", "do": {"ask": "bell", "args": {}}}]}


static func _ticket(diner: Dictionary, view: Dictionary, ticket: int, has_plate: bool) -> Dictionary:
	var button := {"text": "Pick up", "icon": "ticket", "do": {"ticket": diner.id, "open": page.bind(diner.id)}}
	if diner.id == ticket:
		button = {"text": "Put back", "icon": "put_back", "do": {"ticket": 0, "open": page.bind(0)}}
	elif has_plate:
		button = {"text": "For them", "icon": "ticket", "do": {"ticket": diner.id, "closes": true}}
	var heading := YardWords.heading(diner, view)
	return {"key": "ticket:%d" % diner.id, "name": heading, "label": heading, "detail": YardWords.order(diner), "group": "tickets", "at_once": true, "buttons": [button]}
