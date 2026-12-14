class_name FirePage
extends RefCounted

# The fire under a pot, and the rack of laid fires.

static func fire(view: Dictionary, _me: String, pot: String) -> Dictionary:
	var burning: Dictionary = view.pots[pot].fire
	var rows := Kitchen.LOG_HEAT.keys().map(func(log): return _log_row(log, pot, view.wood[log], burning.heat))
	for bundle in view.rack:
		rows.append(_bundle_row(bundle, {"Light it": pot}))
	return {"title": "%s fire" % pot.capitalize(), "lines": [FireWords.fire(burning)], "rows": rows}


static func rack(view: Dictionary, _me: String) -> Dictionary:
	if view.rack.is_empty():
		return {}
	var rows: Array = view.rack.map(_bundle_row.bind({"Sauce pot": "sauce", "Meat pot": "meat"}))
	return {"title": "Laid fires", "lines": ["Under which pot?"], "rows": rows}


static func _log_row(log: String, pot: String, left: int, burning: String) -> Dictionary:
	var detail: String = FireWords.LOG_DOES[log]
	if burning != "":
		detail += " Keeps it going." if Kitchen.LOG_HEAT[log] == burning else " Takes over from what's there."
	return {
		"key": log, "name": "%s, %s" % [FireWords.LOGS[log], "none left" if left == 0 else "%d left" % left], "detail": detail,
		"buttons": [] if left == 0 else [{"text": "Put one on", "icon": log, "do": {"ask": "feed", "args": {"pot": pot, "log": log}}}],
	}


# pots is {what the button says: pot}.
static func _bundle_row(bundle: Dictionary, pots: Dictionary) -> Dictionary:
	return {
		"key": "fire:%d" % bundle.id, "name": FireWords.LAID_NAMES[bundle.heat], "detail": "Laid fire. " + FireWords.LAID_DOES[bundle.heat], "wide": pots.size() > 1,
		"buttons": pots.keys().map(func(text): return {"text": text, "icon": bundle.heat, "do": {"ask": "light", "args": {"pot": pots[text], "fire": bundle.id}, "closes": true}}),
	}
