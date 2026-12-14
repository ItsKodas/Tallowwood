extends "res://tests/pages_kit.gd"

# Every action, station and thing has an icon, and something with no icon named still gets a sensible one.

# What Task 10b's pages call theirs.
const USED_BY_PAGES := [
	"spoon", "lid", "pick_up", "put_down", "put_back", "taste", "chop_fine", "chop_chunky", "dry_gum", "dry_pine", "green_gum", "fire",
	"money", "swap", "bench", "parking", "bin", "bell", "ticket", "parmy", "roll", "salad", "pickle", "plate", "sign", "wipe",
	"order", "serve", "radio", "board", "park", "plank", "patch", "ready", "buy", "scrap", "semi", "ute", "caravan",
	"parts", "sign_smoky", "sign_hearty", "sign_mild", "sign_light", "coals", "flame", "smoke",
]


func all_actions() -> Array:
	return World._actions().keys() + Kitchen.actions().keys() + Yard.actions().keys() + Building.actions().keys()


func test_every_picture_is_the_right_shape(t):
	for set in [IconPictures.PICTURES, IconPictures.SMALL]:
		for name in set:
			var rows: PackedStringArray = set[name].strip_edges().split("\n")
			for row in rows:
				t.eq(row.length(), rows[0].length(), "%s has straight sides" % name)
				for letter in row:
					t.ok(letter == "." or IconPictures.COLORS.has(letter), "%s: '%s' is a color" % [name, letter])
			if set == IconPictures.PICTURES:
				t.eq([rows.size(), rows[0].length()], [IconPictures.SIZE, IconPictures.SIZE], name)

func test_every_action_has_an_icon(t):
	for action in all_actions():
		t.ok(Icons.ASKS.has(action), "%s is in the table" % action)
		t.ok(IconPictures.PICTURES.has(Icons.for_ask(action)), "%s has a picture" % action)
	for action in Icons.ASKS:
		t.ok(all_actions().has(action), "%s is a real action" % action)

func test_every_name_a_page_uses_has_a_picture(t):
	for name in USED_BY_PAGES + Icons.ALSO.keys():
		t.ok(IconPictures.PICTURES.has(Icons.picture(name)), name)
	t.eq(Icons.picture("no such thing"), "", "and an unknown one doesn't")

func test_the_choice_made_shows_in_the_icon(t):
	t.eq(Icons.for_ask("feed", {"pot": "meat", "log": "dry_pine"}), "dry_pine", "which log")
	t.eq(Icons.for_ask("chop", {"style": "chunky"}), "chop_chunky", "which cut")
	t.eq(Icons.for_ask("plate", {"dish": "salad", "crates": []}), "salad", "which dish")
	t.eq(Icons.for_ask("build", {"what": "bench"}), "bench", "what to build")
	t.eq(Icons.for_ask("pick", {"bed": "creek"}), "creek_tomato", "which bed")
	t.eq([Icons.for_ask("lid", {"on": true}), Icons.for_ask("lid", {"on": false})], ["lid", "lid_off"], "on or off")

func test_a_goal_never_shows_which_choice_to_make(t):
	t.eq(Icons.for_goal({"ask": "chop", "args": {"style": "fine"}}, view_in()), "knife", "how to chop is up to them")
	t.eq(Icons.for_goal({"ask": "feed", "args": {"pot": "meat", "log": "dry_pine"}}, view_in()), "logs", "and what to burn")
	t.eq(Icons.for_goal({"ask": "plate", "args": {"dish": "parmy", "crates": []}}, view_in()), "plate", "and what to make")
	t.eq(Icons.for_goal({"ask": "pick", "args": {"bed": "hill"}}, view_in()), "tomato", "but it says what to pick")

func test_a_button_with_no_icon_goes_by_what_it_asks(t):
	t.eq(Icons.for_button({"text": "Stir it", "do": {"ask": "stir", "args": {"pot": "sauce"}}}), "spoon", "by its ask")
	t.eq(Icons.for_button({"text": "Taste it", "do": {"note": "Very sweet."}}), "taste", "a taste asks for nothing")
	t.eq(Icons.for_button({"text": "Stir it", "icon": "flibbet", "do": {"ask": "stir", "args": {}}}), "spoon", "a name nobody knows")
	t.eq(Icons.for_button({"text": "Scrap", "icon": "bin", "do": {"ask": "taste", "args": {}}}), "bin", "its own name wins")
	t.eq(Icons.for_button({"text": "Go on", "do": {"open": Callable()}}), Icons.UNKNOWN, "nothing to go by")

func test_a_row_shows_the_thing_itself(t):
	var view := full_view("dusk", 3)
	var seen := {}
	for page in every_page(view):
		for row in page.rows:
			var icon := Icons.for_row(row, view)
			t.ok(IconPictures.PICTURES.has(icon.get_slice("/", 0)), "%s in %s" % [row.key, page.title])
			t.ok(icon != Icons.UNKNOWN, "%s in %s is known" % [row.key, page.title])
			if row.key.begins_with("crate:"):
				seen[icon] = true
	for icon in ["sauce", "beef", "chicken", "cheese", "bread", "pickle"]:
		t.ok(seen.has(icon), "%s is on the shelves" % icon)

func test_rows_from_pages_that_only_have_words(t):
	for one in [["part:0", "Creek tomato sauce, hot", "sauce"], ["part:1", "Crumbed chicken", "chicken"], ["diner:4", "The passenger", "passenger"],
			["ticket:4", "Blue ute, driver", "ticket"], ["salad", "Salad, off tonight", "salad"], ["SMOKED BEEF", "SMOKED BEEF", "smoke"], ["blank", "Nothing", "wipe"]]:
		t.eq(Icons.for_row({"key": one[0], "name": one[1], "detail": "", "buttons": []}, view_in()), one[2], one[0])
	t.eq(Icons.for_row({"key": "x", "icon": "bell", "name": "Beef", "detail": "", "buttons": []}, view_in()), "bell", "its own icon wins")

func test_crates_look_like_whats_in_them(t):
	t.eq(Icons.for_crate(Food.make("tomato", "hill")), "tomato", "hill")
	t.eq(Icons.for_crate(Food.make("tomato", "creek")), "creek_tomato", "creek")
	t.eq(Icons.for_crate(Food.make("tomato", "hill").merged({"cut": "fine"}, true)), "chop_fine", "chopped")
	t.eq(Icons.for_crate(Food.make("tomato", "hill").merged({"cut": "fine", "cooked": true}, true)), "sauce", "cooked")
	t.eq(Icons.for_crate(Food.make("beef").merged({"cooked": true}, true)), "cooked_beef", "cooked beef")
	for kind in Tuning.STOCK_KG:
		t.eq(Icons.for_crate(Food.make(kind)), kind, kind)

func test_every_station_every_log_fire_dish_and_vehicle(t):
	var view := view_in()
	for station in Layout.STATIONS.keys() + [Stations.BUILD_AREA, "vehicle:7", "crate:12"]:
		t.ok(IconPictures.PICTURES.has(Icons.for_station(station, view)), station)
	for name in Kitchen.LOG_HEAT.keys() + Tuning.LAID_FIRE_SECONDS.keys() + Food.DISH_PARTS.keys() + Evenings.VEHICLE.values().map(func(one): return one.kind):
		t.ok(IconPictures.PICTURES.has(name), name)
	for dish in Food.DISH_PARTS:
		t.ok(IconPictures.SMALL.has(dish), "a small %s for the corner" % dish)

func test_icons_have_a_dark_edge_all_round(t):
	var texture := Icons.texture("tomato")
	t.eq(Vector2i(texture.get_size()), Vector2i.ONE * (IconPictures.SIZE + 2), "room for it")
	var image := texture.get_image()
	for x in image.get_width():
		for y in image.get_height():
			if image.get_pixel(x, y).a > 0.0 and (x == 0 or y == 0 or x == image.get_width() - 1 or y == image.get_height() - 1):
				t.ok(image.get_pixel(x, y).is_equal_approx(Icons.EDGE), "dark at the very outside")

# "Taste what's on the shelves" is somewhere to go with nothing to ask for.
func test_a_goal_with_nothing_to_ask_still_has_an_icon(t):
	t.eq(Icons.for_goal({"ask": "", "args": {}, "station": "shelves"}, view_in()), "pick_up", "what the station is for")
	t.eq(Icons.for_goal({"ask": "", "args": {}, "station": "nowhere we know"}, view_in()), Icons.UNKNOWN, "or anything at all")

func test_taking_the_lid_off_looks_different(t):
	var off := {"text": "Lid off", "icon": "lid", "do": {"ask": "lid", "args": {"pot": "sauce", "on": false}}}
	t.eq(Icons.for_button(off), "lid_off", "even from a page that calls both of them lid")
	t.eq(Icons.for_row({"key": "lid", "name": "", "detail": "", "buttons": [off]}, view_in()), "lid_off", "and on the strip")

# So a ticket matches what's parked in the yard.
func test_a_vehicle_is_painted_like_the_real_one(t):
	var shows := func(vehicle: Dictionary, color: Color) -> bool:
		var image := Icons.texture(Icons.for_vehicle(vehicle)).get_image()
		for x in image.get_width():
			for y in image.get_height():
				if image.get_pixel(x, y).is_equal_approx(color):
					return true
		return false
	for id in VehicleLook.CABS.size():
		for kind in Icons.PAINT:
			t.ok(shows.call({"id": id, "kind": kind, "col": false}, VehicleLook.CABS[id]), "a %s %s" % [VehicleLook.CAB_NAMES[id], kind])
	t.ok(shows.call({"id": 1, "kind": "semi", "col": true}, VehicleLook.COLS_CAB), "Col's")
	t.eq(Icons.picture("ute/3"), "ute/3", "it's a name like any other")
