extends "res://tests/helper.gd"

# The phone book's new pages: Hollis's wings by the pack, Hillcrest's crockery and tea towels, potatoes at Dot's and Kerr's, and
# setting a fryer or a hotbox down from your hands.

const HERE := Vector2i(23, 5)

var _was := []
var _real: Array = Pages.HIDDEN.duplicate()


func begin() -> void:
	# Hidden businesses refuse orders; these tests are about their pages, so they're shown.
	Pages.HIDDEN = []
	start([SAM, JO])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	land.state.money = 1000
	land.state.hour = 10.0
	for name in [SAM, JO]:
		land.set_person(name, {"bar": Bag.empty(Things.BAR)})
		land.stand(name, Vector2(22.5, 4.5))


func order(from: String, goods: Dictionary, way := Pages.STANDARD, who := SAM) -> String:
	return land.request(who, "order", {"from": from, "goods": goods, "way": way})


func set_down(slot: int, what: String, cell := HERE) -> String:
	return land.request(SAM, "set_down", {"what": what, "cell": cell, "turn": 0, "slot": slot})


func test_hollis_sells_wings_in_fours(t):
	begin()
	t.eq(Pages.BUSINESSES.butcher.sells, {"wings": 26, "butter": 3}, "")
	t.eq([Pages.pack_of("wings"), Pages.pack_of("butter"), Pages.pack_of("flowers")], [4, 1, 1], "")
	t.eq(Pages.price("butcher", {"wings": 8}), 52, "")
	t.eq(Pages.price("butcher", {"wings": 4}), 26, "")
	t.eq(order("butcher", {"wings": 6}), Homestead.NONSENSE, "not whole packs")
	t.eq(order("butcher", {"wings": 3}), Homestead.NONSENSE, "")
	t.eq([land.state.money, land.state.orders.size()], [1000, 0], "and nothing was taken")
	t.eq(order("butcher", {"wings": 8}), "", "")
	t.eq(land.state.money, 1000 - 52 - 10, "")
	var id: int = land.state.orders.keys()[0]
	t.eq(land.state.orders[id].due, (land.state.day + 1) * 24.0 + 8.0, "the next morning at 8:00")
	land.state.day += 1
	land.state.hour = 8.5
	land.orders.unload(id, 24.0)
	var pallets: Array = land.state.builds.values().filter(func(one): return one.what == "pallet")
	t.eq(pallets.size(), 1, "the pallet came")
	t.eq(Bag.count(pallets[0].slots, "wings"), 8, "with 8 wings")
	# The old way, for everyone else.
	t.eq(order("seeds", {"radish_seeds": 3}), "", "")
	Pages.HIDDEN = _real


func test_hillcrest(t):
	begin()
	t.eq(Pages.BUSINESSES.catering.sells, {"crockery": 12, "tea_towels": 8}, "")
	t.eq(Pages.price("catering", {"crockery": 1, "tea_towels": 1}), 20, "")
	t.eq(order("catering", {"crockery": 1, "tea_towels": 1}), "", "")
	t.eq(order("catering", {"fryer": 1}), Homestead.NONSENSE, "fryers are built now")
	t.eq(land.state.money, 1000 - 20 - 15, "")
	var one: Dictionary = land.state.orders.values()[0]
	t.eq(one.due, (land.state.day + 2) * 24.0 + 10.0, "in 2 days at 10:00")
	t.eq(Pages.fee("catering", Pages.EXPRESS), 35, "")
	t.eq(Pages.due(land.state, "catering", Pages.EXPRESS), (land.state.day + 1) * 24.0 + 7.0, "")
	var kind: Dictionary = Pages.BUSINESSES.catering
	t.eq([kind.name, kind.short, kind.phone, kind.icon], ["Hillcrest Catering", "Hillcrest", "5550 0195", "crockery"], "")
	var meat: Dictionary = Pages.BUSINESSES.butcher
	t.eq([meat.name, meat.short, meat.phone, meat.icon], ["Hollis Butchery & Deli", "Hollis's", "5550 0157", "wings"], "")
	Pages.HIDDEN = _real


func test_potatoes_on_the_phone(t):
	t.eq(Pages.BUSINESSES.seeds.sells.seed_potatoes, 2, "")
	t.eq(Pages.BUSINESSES.veg.sells.potatoes, 6, "")
	t.eq(DeliveryApp.about("seed_potatoes"), "Ready in 5 days. Gives 4 potatoes. Drivers pay $3 each", "")


func test_set_down_fryer_and_hotbox(t):
	begin()
	var bar := Bag.empty(Things.BAR)
	bar[3] = {"item": "fryer", "count": 1}
	bar[5] = {"item": "hotbox", "count": 1}
	land.set_person(SAM, {"bar": bar})
	t.eq(set_down(3, "fryer"), "", "")
	var fryer: Dictionary = land.state.builds[land.state.next_id - 1]
	t.eq([fryer.what, fryer.left, fryer.by, land.state.people[SAM].bar[3]], ["fryer", 0, SAM, null], "")
	t.eq(set_down(5, "hotbox", HERE + Vector2i(2, 0)), "", "")
	var hotbox_id: int = land.state.next_id - 1
	var hotbox: Dictionary = land.state.builds[hotbox_id]
	t.eq(hotbox.what, "hotbox", "")
	t.eq([hotbox.slots.size(), Bag.is_empty(hotbox.slots)], [8, true], "8 empty slots")
	# A plate in it can't come down.
	var full: Array = hotbox.slots.duplicate(true)
	full[0] = {"item": "hot_chips", "count": 1}
	land.set_build(hotbox_id, {"slots": full})
	t.eq(land.request(SAM, "take_down", {"id": hotbox_id}), Homestead.NOT_EMPTY, "")
	land.set_build(hotbox_id, {"slots": Bag.empty(8)})
	t.eq(land.request(SAM, "take_down", {"id": hotbox_id}), "", "")
	t.eq(bar_count(SAM, "hotbox"), 1, "the hotbox comes back")
	t.eq(land.request(SAM, "take_down", {"id": land.state.next_id - 2}), "", "")
	t.eq(bar_count(SAM, "fryer"), 1, "and the fryer")
	# What's only ever set down is never built.
	t.eq(land.request(SAM, "place", {"what": "crockery", "cell": HERE, "turn": 0}), Homestead.NONSENSE, "")
	Pages.HIDDEN = _real


func in_session() -> void:
	begin()
	_was = [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = SAM
	Session.world = land


func leave_session() -> void:
	Pages.HIDDEN = _real
	Session.state = _was[0]
	Session.me = _was[1]
	Session.world = _was[2]


func test_delivery_rows(t):
	in_session()
	var app := DeliveryApp.new()
	app.show_one("butcher")
	t.eq(DeliveryApp.each("wings", 26), "$26 for 4", "")
	t.eq(DeliveryApp.each("flowers", 5), "$5 each", "")
	t.eq(app.goods(), {}, "")
	app._boxes.wings.many = 2
	t.eq(app.goods(), {"wings": 8}, "2 packs make 8 wings")
	t.eq(app._boxes.wings.most, Bag.stack_of("wings") * Pages.STACKS / 4, "as many packs as a pallet takes")
	app.show_one("catering")
	t.eq(DeliveryApp.note("butcher"), "Fried food sells only with a hotbox in the shop. Without one, it comes out two at a time and goes cold in about a minute.", "")
	t.eq(DeliveryApp.note("catering"), "", "")
	t.eq(DeliveryApp.about("crockery"), "A stack of plates and cups. For looks", "")
	t.eq(DeliveryApp.about("tea_towels"), "A rail of three. For looks", "")
	t.eq(DeliveryApp.about("wings"), "Fry 1 to 4 at a time. Drivers pay $8 a serve", "")
	app.free()
	leave_session()


# A hidden business is on nobody's phone, and the host refuses its orders. The test hides them on purpose.
func test_not_on_the_phone_while_hidden(t):
	in_session()
	Pages.HIDDEN = ["butcher", "catering"]
	var hidden: Array = Pages.HIDDEN.duplicate()
	t.eq(order("butcher", {"wings": 4}), Homestead.NONSENSE, "the host refuses it too")
	t.eq(order("catering", {"crockery": 1}), Homestead.NONSENSE, "")
	var app := DeliveryApp.new()
	app.show_all()
	var rows := app.get_children().filter(func(one): return one is BusinessRow)
	var names: Array = rows.map(func(row): return row._kind.name)
	t.ok(hidden.all(func(who): return not Pages.BUSINESSES[who].name in names), "none of them is listed")
	t.eq(rows.size(), Pages.BUSINESSES.size() - hidden.size() - 1, "and the town pallet's never listed")
	Pages.HIDDEN = []
	app.free()
	leave_session()


# Now the fryer can fry, every phone lists Hollis's and Hillcrest, and orders from them go through.
func test_on_the_phone_now(t):
	t.eq(_real, [], "nothing's hidden")
	in_session()
	t.eq(order("butcher", {"wings": 4}), "", "")
	t.eq(order("catering", {"crockery": 1}), "", "")
	var app := DeliveryApp.new()
	app.show_all()
	var names: Array = app.get_children().filter(func(one): return one is BusinessRow).map(func(row): return row._kind.name)
	t.ok(Pages.BUSINESSES.butcher.name in names and Pages.BUSINESSES.catering.name in names, "both listed: %s" % [names])
	t.eq(names.size(), Pages.BUSINESSES.size() - 1, "all but the town pallet")
	app.free()
	leave_session()
