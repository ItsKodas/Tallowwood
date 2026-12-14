class_name ChopPage
extends RefCounted

# The chopping board: fine or chunky.

const WAYS := {
	"fine": ["Chop fine", "Cooks down twice as fast, and catches twice as fast too."],
	"chunky": ["Chop chunky", "Cooks no faster, but the sauce stays hot twice as long."],
}


static func page(view: Dictionary, me: String) -> Dictionary:
	if not _is_choppable(FoodWords.held_crate(view, me)):
		return {}
	var rows := Food.CUTS.map(func(style): return {
		"key": style, "name": "", "detail": WAYS[style][1], "at_once": true,
		"buttons": [{"text": WAYS[style][0], "icon": "chop_" + style, "do": {"ask": "chop", "args": {"style": style}, "still": can_chop, "closes": true}}],
	})
	return {"title": "Chopping board", "lines": ["Chopped tomatoes can't go in a salad."], "rows": rows}


static func can_chop(view: Dictionary, me: String) -> bool:
	return view.phase in World.WORKING and _is_choppable(FoodWords.held_crate(view, me))


static func _is_choppable(crate: Variant) -> bool:
	return crate != null and crate.kind == "tomato" and crate.cut == "" and not crate.cooked
