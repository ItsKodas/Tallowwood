class_name WoodPage
extends RefCounted

# The wood pile: lay a fire, with a name, for the rack.


static func page(view: Dictionary, _me: String) -> Dictionary:
	var lines := ["A laid fire sits on the rack until someone lights it. It burns much longer than single logs."]
	if not view.rack.is_empty():
		lines.append("On the rack now: %s." % ", ".join(view.rack.map(func(bundle): return FireWords.label(bundle).to_lower() if bundle.label == "" else bundle.label)))
	return {
		"title": "Wood pile", "lines": lines,
		"box": {"hint": "Name it, so people know what it's for", "letters": Tuning.LABEL_LETTERS},
		"rows": Tuning.LAID_FIRE_WOOD.keys().map(_fire_row.bind(view)),
	}


static func _fire_row(heat: String, view: Dictionary) -> Dictionary:
	var has_wood := FireWords.has_wood(view, heat)
	return {
		"key": heat, "name": FireWords.LAID[heat], "detail": FireWords.LAID_DOES[heat] if has_wood else "There isn't enough wood left for this one.",
		"buttons": [{"text": "Lay it", "do": {"ask": "lay_fire", "args": {"logs": FireWords.logs_for(heat), "label": ""}, "typed": "label"}}] if has_wood else [],
	}
