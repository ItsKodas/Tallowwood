class_name CratesPage
extends RefCounted

# The shelves and the deliveries: pick up or taste a crate. Opening the pickle crock is done at the shelves, where
# it ends up, and planks are bought where the truck drops things off.


static func shelves(view: Dictionary, me: String) -> Dictionary:
	var rows := crates_at(view, "shelf").map(_crate_row.bind(view, me))
	if Allowed.now("open_crock", view) and view.day >= Tuning.PICKLE_CROCK_DAY and view.crock.crates > 0:
		rows.append({"key": "crock", "name": "The pickle crock", "detail": "Ready at last. Makes one crate.", "buttons": [{"text": "Open it", "icon": "pickle", "do": {"ask": "open_crock", "args": {}}}]})
	return {} if rows.is_empty() else {"title": "Shelves", "lines": _hands(view, me), "rows": rows}


static func deliveries(view: Dictionary, me: String) -> Dictionary:
	var rows := crates_at(view, "road").map(_crate_row.bind(view, me))
	if Allowed.now("buy", view) and not view.today.planks_bought:
		rows.append(planks_row(view))
	return {} if rows.is_empty() else {"title": "Deliveries", "lines": _hands(view, me), "rows": rows}


# In the order they're drawn on the shelves.
static func crates_at(view: Dictionary, where: String) -> Array:
	var found: Array = view.crates.values().filter(func(crate): return crate.where == where)
	found.sort_custom(func(a, b): return [Stores.KINDS.find(a.kind), a.id] < [Stores.KINDS.find(b.kind), b.id])
	return found


static func _hands(view: Dictionary, me: String) -> Array:
	return [] if view.players[me].holding == null else ["Your hands are full."]


static func _crate_row(crate: Dictionary, view: Dictionary, me: String) -> Dictionary:
	var looks := FoodWords.looks(crate, view.now).split(", ")
	var detail := [FoodWords.how_much(crate)]
	if looks.size() > 1:
		detail.push_front(FoodWords.sentence(", ".join(looks.slice(1))))
	if crate.good_until_day <= view.day:
		detail.append("Goes off tonight.")
	var buttons := [{"text": "Taste", "icon": "taste", "do": {"note": FoodWords.taste(crate)}}]
	if Allowed.now("take", view) and view.players[me].holding == null:
		buttons.push_front({"text": "Pick up", "icon": "pick_up", "do": {"ask": "take", "args": {"crate": crate.id}, "closes": true}})
	return {"key": "crate:%d" % crate.id, "name": FoodWords.sentence(looks[0]).trim_suffix("."), "detail": " ".join(detail), "buttons": buttons}


# Also on the building panel, where you find out you're short.
static func planks_row(view: Dictionary) -> Dictionary:
	var can_pay: bool = view.money >= Tuning.EXTRA_PLANKS_COST
	return {
		"key": "planks", "name": "%d extra planks" % Tuning.EXTRA_PLANKS, "label": "%d planks for $%d" % [Tuning.EXTRA_PLANKS, Tuning.EXTRA_PLANKS_COST],
		"detail": "$%d, once a day." % Tuning.EXTRA_PLANKS_COST + ("" if can_pay else " We can't afford them yet."),
		"buttons": [{"text": "Buy", "icon": "money", "do": {"ask": "buy", "args": {"item": "planks"}}}] if can_pay else [],
	}
