class_name Icons
extends RefCounted

# The one table of which picture stands for what. Anything that needs an icon asks here, with a plain name, an action
# from the actions() tables, a station, a crate, or a row or button from a page. Something nobody has named still gets
# one, from what it asks for.

const EDGE := Color("2a2438")
const UNKNOWN := "order"
# Other names for the same picture.
const ALSO := {
	"money": "coin", "buy": "plank", "planks": "plank", "scrap": "bin", "serve": "hand_over", "patch": "hammer", "build": "hammer",
	"fire": "light", "stir": "spoon", "chop": "knife", "feed": "logs", "hill": "tomato", "creek": "creek_tomato",
	"fine": "chop_fine", "chunky": "chop_chunky", "splash": "pickle", "blank": "wipe",
	"SMOKED BEEF": "smoke", "HEARTY FEEDS": "hearty", "GOOD FOR KIDS": "kids", "FRESH SALAD": "salad",
	"sign_smoky": "smoke", "sign_hearty": "hearty", "sign_mild": "kids", "sign_light": "salad", "parts": "swap",
}
# Every action the host knows.
const ASKS := {
	"pick": "tomato", "take": "pick_up", "put": "put_down", "chop": "knife", "load_pot": "load", "pull_pot": "pick_up",
	"lid": "lid", "stir": "spoon", "lay_fire": "logs", "light": "light", "feed": "logs", "set_board": "board",
	"open_crock": "crock", "buy": "plank", "plate": "plate", "taste": "taste", "leave_plate": "put_down",
	"take_plate": "plate", "scrap_plate": "bin", "build": "hammer", "patch": "hammer", "answer_radio": "radio",
	"set_sign": "sign", "park": "park", "take_order": "order", "bell": "bell", "serve": "hand_over", "ready": "ready",
}
# The argument that says it better than the action does, such as which log.
const BETTER := {"pick": "bed", "chop": "style", "feed": "log", "plate": "dish", "build": "what", "buy": "item"}
# What each station is for, for when E opens a choice.
const STATIONS := {
	"hill": "tomato", "creek": "creek_tomato", "shelves": "pick_up", "drop": "pick_up", "chopping_board": "knife",
	"sauce_pot": "spoon", "meat_pot": "spoon", "sauce_fire": "logs", "meat_fire": "logs", "rack": "light", "wood": "logs",
	"pass": "plate", "radio": "radio", "sign": "sign", Stations.BUILD_AREA: "hammer",
}
# What gets painted in a vehicle's own colors, light and shade.
const PAINT := {"ute": ["u", "U"], "caravan": ["o", "o"], "semi": ["u", "U"]}
const CURTAIN := ["r", "R"]
const COLS := "col"
# For a row that's only words. The first one in its name wins.
const IN_A_NAME := ["sauce", "cooked beef", "beef", "chicken", "cheese", "bread", "pickle", "tomato", "driver", "passenger"]

# Made once each. Main lets go of them when the game closes.
static var kept := {}


# The picture for a name, or "".
static func picture(name: String) -> String:
	var found: String = ALSO.get(name, name)
	return found if IconPictures.PICTURES.has(found.get_slice("/", 0)) else ""


static func for_ask(ask: String, args := {}) -> String:
	if ask == "lid" and not args.get("on", true):
		return "lid_off"
	var better := picture(str(args.get(BETTER.get(ask, ""), "")))
	return better if better != "" else ASKS.get(ask, "")


static func for_button(button: Dictionary) -> String:
	var deed: Dictionary = button.get("do", {})
	var asks := for_ask(deed.get("ask", ""), deed.get("args", {}))
	# Pages call both of them lid.
	if asks == "lid_off":
		return asks
	return _first([picture(button.get("icon", "")), "taste" if deed.has("note") else "", asks, UNKNOWN])


# What the row is about, such as the food in a crate, and not what's done with it. A row with no name is only its button.
static func for_row(row: Dictionary, view: Dictionary) -> String:
	var kind: String = row.key.get_slice(":", 0)
	var about := picture(kind)
	match kind:
		"crate":
			about = for_crate(view.crates[Stations.number_in(row.key)]) if view.crates.has(Stations.number_in(row.key)) else ""
		"fire":
			about = _first(view.rack.filter(func(bundle): return bundle.id == Stations.number_in(row.key)).map(func(bundle): return bundle.heat))
		"plate":
			about = view.plates.get(Stations.number_in(row.key), {"dish": "plate"}).dish
		"ticket":
			var diner: Variant = YardWords.find(view.yard.diners, Stations.number_in(row.key))
			about = "ticket" if diner == null else for_vehicle(YardWords.vehicle_of(diner, view))
	var in_its_name := _first(IN_A_NAME.filter(func(word): return row.get("name", "").to_lower().contains(word)))
	var buttons: Array = row.get("buttons", [])
	if row.get("name", "") == "" and not buttons.is_empty():
		about = for_button(buttons[0])
	return _first([picture(row.get("icon", "")), about, in_its_name.replace(" ", "_"), UNKNOWN if buttons.is_empty() else for_button(buttons[0])])


static func for_crate(crate: Dictionary) -> String:
	if crate.cooked:
		return "sauce" if crate.kind == "tomato" else "cooked_beef"
	if crate.cut != "":
		return "chop_" + crate.cut
	return "creek_tomato" if crate.bed == "creek" else crate.kind


# In the same paint as it has in the yard: "ute/3", which texture() knows how to make.
static func for_vehicle(vehicle: Dictionary) -> String:
	return "%s/%s" % [vehicle.kind, COLS if vehicle.col else str(vehicle.id)]


static func for_station(station: String, view: Dictionary) -> String:
	if station.begins_with(Stations.VEHICLE):
		return "park"
	if station.begins_with(Stations.CRATE):
		return "pick_up"
	if station == "drop" and CratesPage.crates_at(view, "road").is_empty():
		return "plank"
	return STATIONS.get(station, "")


# What E does here. "" if it does nothing.
static func for_deed(deed: Dictionary, station: String, view: Dictionary) -> String:
	if deed.is_empty() or deed.has("say"):
		return ""
	return _first([picture(deed.get("icon", "")), _for_a_crate(deed, view), for_ask(deed.get("ask", ""), deed.get("args", {})), for_station(station, view)])


# How to chop, what to burn and what to plate up are for whoever's doing it to choose, so a goal doesn't show those.
static func for_goal(goal: Dictionary, view: Dictionary) -> String:
	var ask: String = goal.get("ask", "")
	return _first([picture(goal.get("icon", "")), _for_a_crate(goal, view), for_ask(ask, {} if ask in ["chop", "feed", "plate"] else goal.get("args", {})), for_station(goal.get("station", ""), view), UNKNOWN])


# With its dark edge, one pixel bigger all round.
static func texture(name: String) -> ImageTexture:
	var kind := name.get_slice("/", 0)
	return _kept(name, IconPictures.PICTURES[kind], {} if kind == name else _paint(kind, name.get_slice("/", 1)))


static func small(name: String) -> ImageTexture:
	return _kept("small " + name, IconPictures.SMALL[name])


# Also for anything else drawn as text, such as the arrow. paint is {letter: color} for any that aren't their usual color.
static func make(rows: PackedStringArray, paint := {}) -> ImageTexture:
	var size := Vector2i(rows[0].length(), rows.size())
	var image := Image.create_empty(size.x + 2, size.y + 2, false, Image.FORMAT_RGBA8)
	for y in size.y:
		for x in size.x:
			if rows[y][x] != ".":
				for side in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
					image.set_pixelv(Vector2i(x + 1, y + 1) + side, EDGE)
	for y in size.y:
		for x in size.x:
			if rows[y][x] != ".":
				image.set_pixel(x + 1, y + 1, paint.get(rows[y][x], IconPictures.COLORS[rows[y][x]]))
	return ImageTexture.create_from_image(image)


static func _kept(key: String, text: String, paint := {}) -> ImageTexture:
	if not kept.has(key):
		kept[key] = make(text.strip_edges().split("\n"), paint)
	return kept[key]


static func _paint(kind: String, id: String) -> Dictionary:
	var cab: Color = VehicleLook.COLS_CAB if id == COLS else VehicleLook.CABS[id.to_int() % VehicleLook.CABS.size()]
	var out := {PAINT[kind][1]: cab.darkened(0.3)}
	out[PAINT[kind][0]] = cab
	if kind == "semi":
		var curtain: Color = VehicleLook.CURTAIN[(0 if id == COLS else id.to_int()) % VehicleLook.CURTAIN.size()]
		out.merge({CURTAIN[0]: curtain, CURTAIN[1]: curtain.darkened(0.3)})
	return out


static func _for_a_crate(what: Dictionary, view: Dictionary) -> String:
	if what.get("ask", "") != "take":
		return ""
	var crate: Variant = view.crates.get(what.get("args", {}).get("crate", 0))
	return "" if crate == null else for_crate(crate)


static func _first(names: Array) -> String:
	for name in names:
		if name != "":
			return name
	return ""
