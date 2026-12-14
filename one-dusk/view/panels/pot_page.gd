class_name PotPage
extends RefCounted

# What's in a pot, and what can be done with it.


static func page(view: Dictionary, me: String, pot: String) -> Dictionary:
	var inside: Dictionary = view.pots[pot]
	if inside.crate == null:
		return {}
	var crate: Dictionary = view.crates[inside.crate]
	var cold := "cold" if inside.fire.heat == "" else "warming up"
	var lines := [
		"%s %s" % [FoodWords.sentence(FoodWords.looks(crate, view.now, cold)), FoodWords.cooked_so_far(crate)],
		FireWords.fire(inside.fire),
	]
	if inside.says != "":
		lines.append(inside.says)
	var rows := []
	if not inside.lid and inside.fire.heat != "":
		rows.append(_row("stir", "spoon", "Stir it", "Keeps it from catching on a flame, for a little while.", {"ask": "stir", "args": {"pot": pot}}))
	if inside.lid:
		rows.append(_row("lid", "lid", "Lid off", "It starts cooking down again.", {"ask": "lid", "args": {"pot": pot, "on": false}}))
	else:
		rows.append(_row("lid", "lid", "Lid on", "Keeps it hot, and stops it cooking down, burning or taking smoke.", {"ask": "lid", "args": {"pot": pot, "on": true}}))
	if view.players[me].holding == null:
		rows.append(_row("pull", "pick_up", "Take it out", "All of it, to carry. It can come back later to warm up.", {"ask": "pull_pot", "args": {"pot": pot}, "closes": true}))
	else:
		lines.append("Your hands are full.")
	rows.append(_row("taste", "taste", "Taste it", "", {"note": FoodWords.taste(crate)}))
	return {"title": "%s pot" % pot.capitalize(), "lines": lines, "rows": rows}


static func _row(key: String, icon: String, text: String, detail: String, deed: Dictionary) -> Dictionary:
	return {"key": key, "name": "", "detail": detail, "buttons": [{"text": text, "icon": icon, "do": deed}]}
