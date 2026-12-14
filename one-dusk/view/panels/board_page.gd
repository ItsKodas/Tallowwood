class_name BoardPage
extends RefCounted

# Tonight's board, until dusk: two of the three dishes. Taking one off puts the third one on.


static func page(view: Dictionary, _me: String) -> Dictionary:
	if not Allowed.now("set_board", view):
		return {}
	var off: String = Food.DISH_PARTS.keys().filter(func(dish): return not view.board.has(dish))[0]
	var rows: Array = view.board.map(func(dish):
		var keeps: Array = view.board.filter(func(other): return other != dish)
		return {
			"key": dish, "name": dish.capitalize(), "label": "Swap %s for %s" % [dish, off], "is_on": true, "at_once": true, "detail": "%s Take it off and %s goes on." % [Kitchen.DISH_TAKES[dish], off],
			"buttons": [{"text": "Take off", "icon": dish, "do": {"ask": "set_board", "args": {"dishes": keeps + [off]}}}],
		})
	rows.append({"key": off, "name": off.capitalize(), "label": "%s, not on tonight" % off.capitalize(), "detail": Kitchen.DISH_TAKES[off] + " Not on tonight.", "at_once": true, "buttons": []})
	return {"title": "Tonight's board", "lines": ForecastWords.lines(view), "rows": rows}
