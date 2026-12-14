class_name WoodPage
extends RefCounted

# The wood pile: lay a fire for the rack. The three fires are told apart by what they burn like.


static func page(view: Dictionary, _me: String) -> Dictionary:
	var lines := ["It waits on the rack, and burns much longer than single logs."]
	if not view.rack.is_empty():
		lines.append("On the rack now: %s." % ", ".join(view.rack.map(func(bundle): return FireWords.burns(bundle.heat).to_lower())))
	return {"title": "Wood pile", "lines": lines, "rows": Tuning.LAID_FIRE_WOOD.keys().map(_fire_row.bind(view))}


# The host wants a label, so it gets an empty one. What a fire burns like says enough.
static func _fire_row(heat: String, view: Dictionary) -> Dictionary:
	var has_wood := FireWords.has_wood(view, heat)
	return {
		"key": heat, "name": FireWords.burns(heat) + ("" if has_wood else ", not enough wood"), "detail": "%s. %s" % [FireWords.LAID[heat], FireWords.LAID_DOES[heat]],
		"buttons": [{"text": "Lay it", "do": {"ask": "lay_fire", "args": {"logs": FireWords.logs_for(heat), "label": ""}}}] if has_wood else [],
	}
