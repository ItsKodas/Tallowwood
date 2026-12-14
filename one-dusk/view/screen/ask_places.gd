class_name AskPlaces
extends RefCounted

# Which station a goal is at, for the arrow. A goal can name its own. Otherwise it's where its ask is done.

const PLACES := {
	"put": "shelves", "chop": "chopping_board", "lay_fire": "wood", "set_board": "pass", "open_crock": "shelves", "buy": "drop",
	"plate": "pass", "taste": "pass", "leave_plate": "pass", "take_plate": "pass", "scrap_plate": "pass", "bell": "pass",
	"build": Stations.BUILD_AREA, "answer_radio": "radio", "set_sign": "sign",
}
const CRATES_AT := {"shelf": "shelves", "road": "drop"}


# "" if it's nowhere in particular, or has gone.
static func station_for(goal: Dictionary, view: Dictionary) -> String:
	if goal.get("station", "") != "":
		return goal.station
	var args: Dictionary = goal.get("args", {})
	var ask: String = goal.get("ask", "")
	match ask:
		"pick":
			return args.get("bed", "")
		"load_pot", "pull_pot", "lid", "stir":
			return args.get("pot", "") + "_pot"
		"feed", "light":
			return args.get("pot", "") + "_fire"
		"take":
			return _crate(args.get("crate", 0), view)
		"park", "patch":
			return Stations.VEHICLE + str(args.get("vehicle", 0))
		"take_order", "serve":
			var diners: Array = view.yard.diners.filter(func(diner): return diner.id == args.get("diner", 0))
			return "" if diners.is_empty() else Stations.VEHICLE + str(diners[0].vehicle)
	return PLACES.get(ask, "")


static func _crate(id: int, view: Dictionary) -> String:
	if not view.crates.has(id):
		return ""
	var where: String = view.crates[id].where
	return Stations.CRATE + str(id) if where == "ground" else CRATES_AT.get(where, "")
