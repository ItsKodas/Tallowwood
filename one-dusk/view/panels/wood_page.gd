class_name WoodPage
extends RefCounted

# The wood pile: lay a fire for the rack. It sits there until someone lights it.


static func page(view: Dictionary, _me: String) -> Dictionary:
	var lines := ["It burns longer than single logs."]
	if not view.rack.is_empty():
		lines.append("On the rack: %s." % ", ".join(view.rack.map(func(bundle): return FireWords.LAID_NAMES[bundle.heat].to_lower())))
	return {"title": "Wood pile", "lines": lines, "rows": Tuning.LAID_FIRE_WOOD.keys().map(_fire_row.bind(view))}


static func _fire_row(heat: String, view: Dictionary) -> Dictionary:
	var has_wood := FireWords.has_wood(view, heat)
	return {
		"key": heat, "name": FireWords.LAID_NAMES[heat], "detail": "%s. %s" % [FireWords.LAID[heat], FireWords.LAID_DOES[heat] if has_wood else "There isn't enough wood left."],
		"buttons": [{"text": "Lay it", "icon": heat, "do": {"ask": "lay_fire", "args": {"logs": FireWords.logs_for(heat), "label": ""}}}] if has_wood else [],
	}
