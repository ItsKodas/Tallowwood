extends "res://tests/build_main.gd"

# Looking closer and buying in town: the wares on the displays with their price tags, F at the display I'm facing (and still at
# the cab at the rank), and the BuyCard with Buy, Leave it and the pallet when my bag's full.


func tell() -> void:
	for change in land.take_changes():
		Session.changed.emit(change)


# The display Lorna shows item on.
func lornas(item: String) -> int:
	for id: int in Town.displays("lornas"):
		if Town.layout().builds[id].shows == item:
			return id
	return -1


# Bert's display for slot, with item put on show there.
func berts(slot: int, item: String) -> int:
	var town: Dictionary = land.state.town.duplicate(true)
	town.shown[slot] = item
	land.change({"do": "town", "town": town})
	return Town.displays("berts")[slot]


# Where to stand in front of a display, and the way to face it.
func front_of(display: int) -> Vector2:
	return Vector2(Town.front_cells(Town.layout().builds[display])[0]) + Vector2.ONE * 0.5


func facing(spot: Vector2, display: int) -> float:
	return (Rect2(Town.area_of(Town.layout().builds[display])).get_center() - spot).angle()


# Sam on the main street at 10 am with $230, the screen following.
func to_town(spot := Town.ARRIVES[0]) -> void:
	land.traffic._until_next = [1e9, 1e9]
	land.state.hour = 10.0
	land.change({"do": "money", "money": 230})
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR)})
	land.send_to(SAM, Town.RIDING, Town.RIDING_SPOT)
	tell()
	land.send_to(SAM, Town.IN_TOWN, Town.to_sim(spot))
	tell()
	await frames()


# Standing in front of a display, facing it, here and on the host.
func stand_at(display: int) -> void:
	var spot := front_of(display)
	land.stand(SAM, Town.to_sim(spot))
	main.folks.spot = spot
	main.folks.facing = facing(spot, display)


func test_card_reads_right(t):
	var lines := BuyCard.lines_for("find_bowser")
	t.eq(lines, ["Old bowser", "Off a servo that shut in '78.", "$150", "Comes on tomorrow's town pallet, free", "One of a kind. Bert won't see another."])
	t.eq(BuyCard.lines_for("neon_star"), ["Neon star", "Lights up after dark. From Lorna's.", "$45", "Fits in your bag"], "Lorna's say what they do")
	t.eq(BuyCard.lines_for("neon_open")[1], "Lights up while you're open. From Lorna's.", "")
	t.eq(BuyCard.lines_for("board_roos")[1], "Painted by hand at Lorna's.", "")
	for item in TownStock.LORNAS:
		t.eq(BuyCard.story_of(item), Things.BUILDS[item].about, item)
	t.eq(BuyCard.lines_for("old_kero_tin"), ["Kero tin", "Empty. Bert checked.", "$10", "Fits in your bag"], "Bert's ordinary pieces aren't one-offs")


func test_card_shows_money_and_wages(t):
	t.eq(BuyCard.money_line(230, 96), "You've got $230. Tonight's wages: $96.")
	t.eq(BuyCard.money_line(355, 0), "You've got $355.", "no wages, no wages part")
	# Red when what's left after buying it wouldn't cover the wages. Buy still works.
	t.ok(BuyCard.is_short(230, 150, 96), "")
	t.ok(not BuyCard.is_short(246, 150, 96), "exactly enough")
	t.ok(not BuyCard.is_short(230, 45, 0), "")
	t.ok(BuyCard.is_short(40, 45, 0), "")


# The money line goes red, and back, as the money changes; Buy's never greyed for it.
func test_money_goes_red_when_wages_would_be_short(t):
	await open_main()
	var bowser := berts(0, "find_bowser")
	await to_town(front_of(bowser))
	stand_at(bowser)
	main.look_closer(bowser)
	await frames()
	var card: BuyCard = main.panel
	t.eq(card._money.color, Chunky.FAINT, "$230 for $150, no wages")
	land.change({"do": "money", "money": 140})
	tell()
	await frames()
	t.eq(card._money.color, PlainLook.RATINGS.poor, "")
	t.ok(not card.buy_button.disabled, "it's only a warning")
	t.eq(card._money.text, "You've got $140.", "")
	land.change({"do": "money", "money": 400})
	tell()
	await frames()
	t.eq(card._money.color, Chunky.FAINT, "")
	close_main()


# A double click asks once. A refusal lets Buy be pressed again; sold, it stays greyed.
func test_pressing_twice_asks_once(t):
	start()
	var was := [Session.state, Session.me]
	Session.state = land.state
	Session.me = SAM
	var star := lornas("neon_star")
	var card := BuyCard.new(star)
	var asked := []
	card.wants.connect(func(which: int, deliver: bool): asked.append([which, deliver]))
	card.buy_button.pressed.emit()
	card.buy_button.pressed.emit()
	t.eq(asked, [[star, false]], "one ask")
	t.ok(card.buy_button.disabled, "greyed while it waits")
	card.hear(Orders.TOO_DEAR)
	t.ok(not card.buy_button.disabled, "")
	card.buy_button.pressed.emit()
	t.eq(asked.size(), 2, "")
	card.hear(TownTrade.FULL)
	card.buy_button.pressed.emit()
	t.eq(asked.back(), [star, true], "onto the pallet")
	card.hear(TownTrade.SOLD)
	t.ok(card.buy_button.disabled, "sold")
	card.free()
	Session.state = was[0]
	Session.me = was[1]


# On the host, two presses in one frame buy one star.
func test_a_double_click_buys_once(t):
	await open_main()
	var star := lornas("neon_star")
	await to_town(front_of(star))
	stand_at(star)
	main.look_closer(star)
	await frames()
	var card: BuyCard = main.panel
	card.buy_button.pressed.emit()
	card.buy_button.pressed.emit()
	tell()
	await frames()
	t.eq(land.state.money, 230 - 45, "paid once")
	t.eq(bar_count(SAM, "neon_star"), 1, "")
	close_main()


# An answer comes to the card that asked: one for another display's card, or once the card's gone, is dropped quietly.
func test_a_late_answer_goes_nowhere(t):
	await open_main()
	var star := lornas("neon_star")
	var leaf := lornas("neon_leaf")
	await to_town(front_of(star))
	stand_at(star)
	main.look_closer(star)
	await frames()
	var card: BuyCard = main.panel
	Session.answer_tag = Main.buy_tag(leaf, card.ask)
	Session.answered.emit("buy", Orders.TOO_DEAR)
	t.eq(card.says(), "", "not this card's answer")
	Session.answer_tag = Main.buy_tag(star, card.ask)
	Session.answered.emit("buy", Orders.TOO_DEAR)
	t.eq(card.says(), Orders.TOO_DEAR, "this one's")
	main.close_panel()
	await frames()
	var news := main.around.news.showing()
	Session.answered.emit("buy", Orders.TOO_DEAR)
	t.eq(main.around.news.showing(), news, "no card, nothing said")
	Session.answer_tag = ""
	close_main()


func test_price_tags(t):
	start()
	var star := lornas("neon_star")
	t.eq(TownFolk.tag_of(land.state, star), "$45", "")
	var bowser := berts(0, "find_bowser")
	t.eq(TownFolk.tag_of(land.state, bowser), "$150", "")
	var gone := berts(1, "")
	t.eq(TownFolk.tag_of(land.state, gone), "Sold", "")
	t.eq(TownFolk.ware_of(land.state, gone), "", "")
	# A find someone's found isn't for sale, whatever's on the shelf.
	var town: Dictionary = land.state.town.duplicate(true)
	town.found["find_bowser"] = {"by": SAM, "day": 1}
	land.change({"do": "town", "town": town})
	t.eq(TownFolk.tag_of(land.state, bowser), "Sold", "")


func test_f_goes_by_what_i_face(t):
	start()
	land.state.hour = 10.0
	var star := lornas("neon_star")
	var spot := front_of(star)
	land.send_to(SAM, Town.IN_TOWN, Town.to_sim(spot))
	t.eq(TownHands.pick(land.state, SAM, spot, facing(spot, star)), {"display": star}, "facing it")
	# Between two of Lorna's shelves, the one I face.
	var left: int = Town.displays("lornas")[0]
	var right: int = Town.displays("lornas")[1]
	var between := Vector2(20.0, 9.5)
	t.eq(TownHands.pick(land.state, SAM, between, PI), {"display": left}, "facing left")
	t.eq(TownHands.pick(land.state, SAM, between, 0.0), {"display": right}, "facing right")
	t.eq(TownHands.pick(land.state, SAM, Vector2(20.0, 17.0), -PI / 2.0), {}, "out on the footpath")
	# Through the wall from Bert's: Lorna's shelf on her east wall is in reach, but it's not in this shop.
	var shelf := lornas("board_welcome")
	var in_berts := Vector2(28.3, 12.5)
	t.eq(Town.shop_at(in_berts), "berts", "")
	t.ok(Plot.far_from(in_berts + Vector2.LEFT * TownHands.AHEAD, Town.area_of(Town.layout().builds[shelf])) < Homestead.REACH, "")
	var through: int = TownHands.pick(land.state, SAM, in_berts, PI).get("display", 0)
	t.ok(through != shelf and Town.layout().builds[through].shop == "berts", "nothing through a wall")
	# A sold display has nothing to look at, so it's never what F's for.
	var gone := berts(2, "")
	var by_gone := front_of(gone)
	t.ok(TownHands.pick(land.state, SAM, by_gone, facing(by_gone, gone)).get("display", 0) != gone, "")
	# The cab at the rank, as it always was, whichever way I face.
	var by_the_rank := Town.RANK + Vector2(0.0, -1.4)
	land.stand(SAM, Town.to_sim(by_the_rank))
	t.eq(TownHands.pick(land.state, SAM, by_the_rank, PI / 2.0), {"cab": true}, "")
	t.eq(TownHands.pick(land.state, SAM, by_the_rank, -PI / 2.0), {"cab": true}, "")
	# From the stop there's nothing in town to hand.
	land.send_to(SAM, Town.STOP, Plot.START)
	t.eq(TownHands.pick(land.state, SAM, spot, facing(spot, star)), {}, "")


func test_wares_on_show_with_tags(t):
	await open_main()
	var bowser := berts(0, "find_bowser")
	var gone := berts(1, "")
	await to_town(front_of(bowser))
	await frames()
	var star := lornas("neon_star")
	t.ok(main._town_folk._wares[star].node != null and main._town_folk._wares[star].node.visible, "Lorna's star on its shelf")
	t.ok(main._town_folk._wares[bowser].node != null, "the bowser on Bert's")
	t.eq(main._town_folk._wares[gone].node, null, "nothing on the sold one")
	var top: float = TownThingsLook.TOPS[Town.layout().builds[bowser].what]
	t.ok(is_equal_approx(main._town_folk._wares[bowser].node.position.y, top), "on top of the display")
	var tags := main._town_folk.tags_in("berts")
	t.eq(tags.size(), TownStock.SHOWS + Things.MOULDS.size() + TownStock.CHRISTMAS.size(), "a tag over each of Bert's, his moulds' and Christmas things too")
	t.eq(tags[0].words, "$150", "")
	t.eq(tags[1].words, "Sold", "")
	t.ok(tags[0].is_sold == false and tags[1].is_sold, "")
	t.eq(main._town_folk.tags_in("lornas").size(), Town.displays("lornas").size(), "")
	t.eq(main._overlay.price_tags().size(), tags.size(), "only the tags in the shop I'm in")
	# Sold while I watch: the bowser comes off its display.
	var town: Dictionary = land.state.town.duplicate(true)
	town.shown[0] = ""
	land.change({"do": "town", "town": town})
	tell()
	await frames()
	t.eq(main._town_folk._wares[bowser].node, null, "")
	close_main()


# A big find stands full size on one of Bert's floor spots. One on a shelf, as a step-1 save may have it, is shrunk to fit.
func test_big_finds_stand_full_size_on_the_floor(t):
	await open_main()
	var floor := berts(3, "find_bowser")
	var shelf := berts(0, "find_bowser")
	t.eq(Town.layout().builds[floor].what, "town_floor", "")
	await to_town(front_of(floor))
	await frames()
	t.eq(main._town_folk._wares[floor].node.scale, Vector3.ONE, "full size on the floor")
	t.ok(main._town_folk._wares[shelf].node.scale.x < 1.0, "shrunk on a shelf")
	# Its tag is over its full height.
	var high := TownThingsLook.mesh("find_bowser").get_aabb().end.y
	t.near(main._town_folk._wares[floor].tag_at.y, TownThingsLook.TOPS.town_floor + high + TownFolk.TAG_UP, "")
	close_main()


func test_look_closer_and_buy(t):
	await open_main()
	var star := lornas("neon_star")
	await to_town(front_of(star))
	stand_at(star)
	t.eq(main._what_now(), [Keys.part("use_facing"), {"words": "Look closer"}], "the hint")
	press(KEY_F)
	await frames()
	t.ok(main.panel is BuyCard, "F opens the card")
	var card: BuyCard = main.panel
	t.eq(card.item, "neon_star", "")
	t.eq(card._money.text, BuyCard.money_line(230, Staff.day_cost(land.state)), "")
	t.eq(main._what_now(), [], "no hint over the card")
	card.buy_button.pressed.emit()
	tell()
	await frames()
	t.eq(land.state.money, 230 - 45, "paid")
	t.eq(bar_count(SAM, "neon_star"), 1, "in my bag")
	t.eq(main.panel, null, "bought, it closes")
	close_main()


func test_full_bag_puts_it_on_the_pallet(t):
	await open_main()
	var star := lornas("neon_star")
	await to_town(front_of(star))
	stand_at(star)
	fill_bar(SAM)
	fill_pack(SAM)
	tell()
	press(KEY_F)
	await frames()
	var card: BuyCard = main.panel
	card.buy_button.pressed.emit()
	tell()
	await frames()
	t.eq(land.state.money, 230, "nothing paid yet")
	t.ok(main.panel == card, "still open")
	t.eq(card.buy_button.parts, [{"words": "Put it on the pallet"}], "")
	t.eq(card.says(), TownTrade.FULL, "")
	card.buy_button.pressed.emit()
	tell()
	await frames()
	t.eq(land.state.money, 230 - 45, "")
	t.eq(TownTrade.todays_orders(land.state).size(), 1, "on tomorrow's pallet")
	t.eq(main.panel, null, "")
	close_main()


func test_refusals_show_in_red(t):
	await open_main()
	var bowser := berts(0, "find_bowser")
	await to_town(front_of(bowser))
	land.change({"do": "money", "money": 100})
	tell()
	stand_at(bowser)
	press(KEY_F)
	await frames()
	var card: BuyCard = main.panel
	card.buy_button.pressed.emit()
	tell()
	await frames()
	t.eq(card.says(), Orders.TOO_DEAR, "")
	t.eq(card.buy_button.parts, [{"words": "Buy"}], "")
	# A friend buys it while I'm looking.
	var town: Dictionary = land.state.town.duplicate(true)
	town.shown[0] = ""
	town.found["find_bowser"] = {"by": JO, "day": land.state.day}
	land.change({"do": "town", "town": town})
	tell()
	await frames()
	t.eq(card.says(), TownTrade.SOLD, "")
	t.ok(card.buy_button.disabled, "")
	main.close_panel()
	# On a friend's PC, my own buy's news can come before the host's answer: it's not someone else's.
	var berts_jug := berts(3, "find_cream_can")
	land.change({"do": "money", "money": 200})
	tell()
	stand_at(berts_jug)
	press(KEY_F)
	await frames()
	card = main.panel
	town = land.state.town.duplicate(true)
	town.shown[3] = ""
	town.found["find_cream_can"] = {"by": SAM, "day": land.state.day}
	land.change({"do": "town", "town": town})
	tell()
	await frames()
	t.eq(card.says(), "", "not sold to someone else")
	t.ok(not card.buy_button.disabled, "")
	close_main()


func test_the_card_closes(t):
	await open_main()
	var star := lornas("neon_star")
	await to_town(front_of(star))
	# Leave it.
	stand_at(star)
	press(KEY_F)
	await frames()
	(main.panel as BuyCard).leave_button.pressed.emit()
	await frames()
	t.eq(main.panel, null, "Leave it")
	# Esc.
	press(KEY_F)
	await frames()
	t.ok(main.panel is BuyCard, "")
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	main._unhandled_input(esc)
	await frames()
	t.eq(main.panel, null, "Esc")
	# Walking off.
	press(KEY_F)
	await frames()
	main.folks.spot = front_of(star) + Vector2(0.0, 3.5)
	await frames()
	t.eq(main.panel, null, "walked off")
	# Swept into the cab.
	stand_at(star)
	press(KEY_F)
	await frames()
	t.ok(main.panel is BuyCard, "")
	land.send_to(SAM, Town.RIDING, Town.RIDING_SPOT)
	tell()
	await frames()
	t.eq(main.panel, null, "into the cab")
	close_main()


# While a friend waits in the cab home, its strip shows over the hotbar, and the card sits above it.
func test_the_card_sits_above_the_cab_strip(t):
	await open_main()
	land.arrive(JO, Looks.clean({"name": JO}))
	var star := lornas("neon_star")
	await to_town(front_of(star))
	land.send_to(JO, Town.IN_TOWN, Town.to_sim(Town.RANK + Vector2(0.0, -1.4)))
	t.eq(land.request(JO, "taxi_hop_in", {}), "")
	tell()
	var window := main.get_window()
	var was := [window.content_scale_mode, window.content_scale_factor, window.size]
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	window.size = Vector2i(UiSize.LEAST_ROOM)
	for steps in [-4, 8]:
		window.content_scale_factor = UiSize.pixels(UiSize.LEAST_ROOM, steps)
		stand_at(star)
		press(KEY_F)
		await frames(3)
		t.ok(main.panel is BuyCard, "")
		t.ok(main.cab_strip.visible, "the strip's up")
		t.ok(main.panel.get_global_rect().end.y <= main.cab_strip.get_global_rect().position.y, "%s over %s" % [main.panel.get_global_rect(), main.cab_strip.get_global_rect()])
		main.close_panel()
	window.content_scale_mode = was[0]
	window.content_scale_factor = was[1]
	window.size = was[2]
	close_main()


# F at the rank still hops in, with the card's displays about.
func test_f_at_the_rank_still_hops_in(t):
	await open_main()
	await to_town()
	var by_the_rank := Town.RANK + Vector2(0.0, -1.4)
	land.stand(SAM, Town.to_sim(by_the_rank))
	main.folks.spot = by_the_rank
	t.eq(main._what_now(), [Keys.part("use_facing"), {"words": "Hop in"}], "")
	press(KEY_F)
	tell()
	await frames()
	t.eq(Homestead.where_of(land.state, SAM), Town.RIDING, "in the cab home")
	close_main()


# The card fits the smallest window, at the smallest and biggest UI sizes, with the longest name and the longest of Bert's lines.
func test_card_fits_the_smallest_window(t):
	await open_main()
	await to_town()
	var longest_name := ""
	var longest_line := ""
	for item in TownStock.ABOUT:
		if longest_name == "" or Brush.words_size(Things.ITEMS[item].name, -1.0, Chunky.TITLE).x > Brush.words_size(Things.ITEMS[longest_name].name, -1.0, Chunky.TITLE).x:
			longest_name = item
		if longest_line == "" or Brush.words_size(TownStock.ABOUT[item].line).x > Brush.words_size(TownStock.ABOUT[longest_line].line).x:
			longest_line = item
	var window := main.get_window()
	var was := [window.content_scale_mode, window.content_scale_factor, window.size]
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	window.size = Vector2i(UiSize.LEAST_ROOM)
	for steps in [-4, 8]:
		window.content_scale_factor = UiSize.pixels(UiSize.LEAST_ROOM, steps)
		for item in [longest_name, longest_line, "neon_open"]:
			var display: int = berts(0, item) if TownStock.shop_of(item) == "berts" else lornas(item)
			tell()
			stand_at(display)
			main.look_closer(display)
			await frames(3)
			var room := Rect2(Vector2.ZERO, Vector2(main.size.x, main.hud.top_of_bar()))
			t.ok(main.panel is BuyCard, "")
			t.ok(room.encloses(main.panel.get_global_rect()), "%s at %s: %s in %s" % [item, steps, main.panel.get_global_rect(), room])
			# With the red line under the money too, the longest there is.
			(main.panel as BuyCard).say(TownTrade.PALLET_FULL)
			await frames(3)
			t.ok(room.encloses(main.panel.get_global_rect()), "%s at %s with the red line: %s in %s" % [item, steps, main.panel.get_global_rect(), room])
			main.close_panel()
	window.content_scale_mode = was[0]
	window.content_scale_factor = was[1]
	window.size = was[2]
	close_main()


# The card sits in the third of the screen away from me and the display, above the hotbar, at every UI size: never over me.
func test_the_card_sits_to_the_side(t):
	await open_main()
	await to_town()
	var window := main.get_window()
	var was := [window.content_scale_mode, window.content_scale_factor, window.size]
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	window.size = Vector2i(UiSize.LEAST_ROOM)
	var sides := {}
	for steps in [-4, 0, 8]:
		window.content_scale_factor = UiSize.pixels(UiSize.LEAST_ROOM, steps)
		for display in [lornas("neon_star"), lornas("board_welcome"), berts(0, "find_bowser"), berts(5, "find_cooler")]:
			stand_at(display)
			await frames(3)
			main.look_closer(display)
			await frames(3)
			var card: BuyCard = main.panel
			var rect := card.get_global_rect()
			var me := main.screen.on_screen(Vector3(main.folks.spot.x, 0.0, main.folks.spot.y))
			var room := Rect2(Vector2.ZERO, Vector2(main.size.x, main.hud.top_of_bar()))
			t.ok(room.encloses(rect), "on screen, above the hotbar: %s in %s" % [rect, room])
			t.ok(me.x < rect.position.x or me.x > rect.end.x, "not over me: %s, %s" % [me, rect])
			var middle := rect.get_center().x
			t.ok(middle > main.size.x / 2.0 if card.side > 0 else middle < main.size.x / 2.0, "on its side: %s of %s" % [middle, main.size.x])
			sides[card.side] = true
			main.close_panel()
	t.ok(not sides.has(0), "a side's always chosen")
	t.eq(Main.buy_card_at(Vector2(360, 300), Vector2(1090, 617), 560.0, 1), Vector2(718, 130), "kept on the screen")
	t.eq(Main.buy_card_at(Vector2(300, 300), Vector2(1800, 900), 840.0, -1), Vector2(150, 270), "the left third's middle")
	window.content_scale_mode = was[0]
	window.content_scale_factor = was[1]
	window.size = was[2]
	close_main()


# The first display in shop that shows item.
func shows(shop: String, item: String) -> int:
	for id: int in Town.displays(shop):
		if Town.layout().builds[id].shows == item:
			return id
	return -1


# A click on the count's - (way -1) or + (way 1).
func press_count(card: BuyCard, way: int) -> void:
	var button: ChunkyButton = card.count_box.get_child(0 if way < 0 else 2)
	button.button_down.emit()
	button.button_up.emit()


# Sam's state as Session's, for a card made outside Main.
func as_sam() -> Array:
	var was := [Session.state, Session.me]
	Session.state = land.state
	Session.me = SAM
	return was


func test_card_reads_right_for_phone_stock(t):
	t.eq(BuyCard.lines_for("tomato_seeds"), ["Tomato seeds", "$4 each", "Plant in Autumn, Spring and Summer. Ready in 4 days. Gives 3 tomatoes. " + ItemWords.NEEDS_WATER, "Carry it home, no delivery fee"])
	t.eq(BuyCard.lines_for("wireless"), ["Radio", "$40", "Plays the stations on the dial. Click it to tune in.", "Carry it home, no delivery fee"])
	t.eq(BuyCard.story_of("tomato_seeds"), "")
	t.eq(BuyCard.lines_for("valve_radio"), ["Valve radio", "Plays the stations on the dial. From Ray's.", "$70", "Fits in your bag"])
	t.eq(BuyCard.lines_for("canvas_awning")[-1], "Comes on tomorrow's town pallet, free")


func test_buy_words(t):
	t.eq(BuyCard.buy_words("tomato_seeds", 5), "Buy 5 for $20")
	t.eq(BuyCard.buy_words("tomato_seeds", 1), "Buy 1 for $4")
	t.eq(BuyCard.buy_words("wireless", 1), "Buy")
	t.eq(BuyCard.buy_words("valve_radio", 1), "Buy")


# F at every display in Ray's, Col's and Dot's opens a whole card, its price once in the head.
func test_every_phone_stock_display_opens_its_card(t):
	await open_main()
	await to_town()
	var seen := 0
	for shop in ["rays", "cols", "dots"]:
		for display: int in Town.displays(shop):
			var item: String = Town.layout().builds[display].shows
			stand_at(display)
			main.look_closer(display)
			await frames()
			t.ok(main.panel is BuyCard, "%s's %s" % [shop, item])
			if not main.panel is BuyCard:
				continue
			var card: BuyCard = main.panel
			t.eq(card.item, item, "")
			var prices := BuyCard.lines_for(item).filter(func(line): return line.begins_with("$"))
			t.eq(prices.size(), 1, item)
			var words := _words_in(card)
			t.eq(words.count(prices[0]), 1, "%s's price shows once: %s" % [item, words])
			if TownStock.is_phone_stock(item):
				seen += 1
				t.ok(BuyCard.PHONE_STOCK in words, item)
			main.close_panel()
			await frames()
	t.ok(seen >= 10, "phone stock in all three: %d" % seen)
	close_main()


# Every label's text on a card.
func _words_in(node: Node) -> Array:
	var out := []
	if node is PixelLabel:
		out.append(node.text)
	for child in node.get_children():
		out.append_array(_words_in(child))
	return out


func test_a_count_only_for_stacking_phone_stock(t):
	await open_main()
	var tomato := shows("dots", "tomato_seeds")
	await to_town(front_of(tomato))
	stand_at(tomato)
	main.look_closer(tomato)
	await frames()
	var card: BuyCard = main.panel
	t.ok(card.count_box is KeepBox, "")
	t.eq([card.count_box.many, card.count_box.least, card.count_box.most, card.count_box.is_shared], [1, 1, 20, false], "")
	t.ok(card.count_box.get_children().all(func(part): return part.tooltip_text == ""), "no tips")
	press_count(card, -1)
	t.eq(card.many, 1, "never under 1")
	press_count(card, 1)
	t.eq(card.many, 2, "straight away, before it settles")
	t.eq(card.buy_button.parts, [{"words": "Buy 2 for $8"}], "")
	main.close_panel()
	await frames()
	# Room for 3 more.
	fill_bar(SAM)
	fill_pack(SAM)
	var bar: Array = land.state.people[SAM].bar.duplicate(true)
	bar[0] = {"item": "tomato_seeds", "count": Bag.stack_of("tomato_seeds") - 3}
	land.set_person(SAM, {"bar": bar})
	tell()
	main.look_closer(tomato)
	await frames()
	card = main.panel
	t.eq(card.count_box.most, 3, "")
	main.close_panel()
	await frames()
	# No room at all.
	fill_bar(SAM)
	tell()
	main.look_closer(tomato)
	await frames()
	card = main.panel
	t.eq(card.count_box.most, 1, "")
	main.close_panel()
	await frames()
	# A radio doesn't stack, and Lorna's star isn't phone stock.
	for display in [shows("rays", "wireless"), lornas("neon_star")]:
		stand_at(display)
		main.look_closer(display)
		await frames()
		card = main.panel
		t.eq([card.count_box, card.many], [null, 1], card.item)
		main.close_panel()
		await frames()
	close_main()


func test_no_room_never_offers_the_pallet(t):
	start()
	var was := as_sam()
	var radish := shows("dots", "radish_seeds")
	var card := BuyCard.new(radish)
	card._ask()
	card.hear(TownTrade.NO_ROOM % "Dot's")
	t.eq(card.deliver, false, "")
	t.eq(card.buy_button.parts, [{"words": BuyCard.buy_words(card.item, card.many)}], "")
	t.ok(not card.buy_button.disabled, "Buy works")
	t.eq(card.says(), "No room in your bag. Ring Dot's to have it delivered.", "")
	card.free()
	Session.state = was[0]
	Session.me = was[1]


# On the host: with a full bag at Dot's, nothing's paid and Buy stays Buy.
func test_a_full_bag_at_dots(t):
	await open_main()
	var radish := shows("dots", "radish_seeds")
	await to_town(front_of(radish))
	stand_at(radish)
	fill_bar(SAM)
	fill_pack(SAM)
	tell()
	main.look_closer(radish)
	await frames()
	var card: BuyCard = main.panel
	card.buy_button.pressed.emit()
	tell()
	await frames()
	t.eq(land.state.money, 230, "")
	t.ok(main.panel == card, "still open")
	t.eq(card.says(), TownTrade.NO_ROOM % "Dot's", "")
	t.eq(card.buy_button.parts, [{"words": "Buy 1 for $1"}], "")
	t.ok(not card.buy_button.disabled, "")
	close_main()


func test_buy_wakes_up_with_no_answer_and_retries_the_same_ask(t):
	start()
	var was := as_sam()
	var radish := shows("dots", "radish_seeds")
	var card := BuyCard.new(radish)
	var first := card.ask
	card._ask()
	t.ok(card.count_box.is_locked, "the count can't change while asking")
	t.ok([card.count_box.get_child(0).disabled, card.count_box.get_child(2).disabled] == [true, true], "its buttons are greyed")
	card._process(BuyCard.ANSWER_WAIT - 0.1)
	t.ok(card.buy_button.disabled, "still waiting")
	card._process(0.2)
	t.eq([card.buy_button.disabled, card.is_asking, card.says()], [false, false, "No answer yet. Try again?"])
	t.ok(card.waiting and card.count_box.is_locked, "the count stays locked after the wake-up")
	card._ask()
	t.eq(card.ask, first, "a retry is the same ask")
	card.hear(TownTrade.NO_ROOM % "Dot's")
	t.ok(card.ask != first and not card.waiting and not card.count_box.is_locked, "an answer starts a new ask")
	t.ok(not card.count_box.get_child(2).disabled, "")
	var late := BuyCard.new(radish)
	var is_closed := [false]
	late.closed.connect(func(): is_closed[0] = true)
	late._ask()
	late._process(BuyCard.ANSWER_WAIT + 0.1)
	late.hear("")
	t.ok(is_closed[0], "a late answer still closes the card")
	var refused := BuyCard.new(radish)
	var asked := refused.ask
	refused._ask()
	refused.stop_waiting()
	t.ok(not refused.waiting and not refused.count_box.is_locked and refused.ask != asked, "what look_closer does when Session.ask fails")
	# A locked count changes nothing.
	var locked := BuyCard.new(radish)
	locked._ask()
	press_count(locked, 1)
	t.eq(locked.many, 1, "locked")
	for one in [card, late, refused, locked]:
		one.free()
	Session.state = was[0]
	Session.me = was[1]


func test_a_failed_ask_stops_waiting(t):
	await open_main()
	var radish := shows("dots", "radish_seeds")
	await to_town(front_of(radish))
	stand_at(radish)
	main.look_closer(radish)
	await frames()
	var card: BuyCard = main.panel
	var asked := card.ask
	Session.me = ""
	card.buy_button.pressed.emit()
	Session.me = SAM
	t.ok(not card.waiting and not card.count_box.is_locked, "")
	t.ok(not card.is_asking and not card.buy_button.disabled, "Buy works again")
	t.ok(card.ask != asked, "a fresh ask")
	close_main()


func test_buying_five_from_the_card(t):
	await open_main()
	var tomato := shows("dots", "tomato_seeds")
	await to_town(front_of(tomato))
	land.change({"do": "money", "money": 500})
	tell()
	stand_at(tomato)
	main.look_closer(tomato)
	await frames()
	var card: BuyCard = main.panel
	for i in 4:
		press_count(card, 1)
	t.eq(card.buy_button.parts, [{"words": "Buy 5 for $20"}], "")
	var asked := card.ask
	card.buy_button.pressed.emit()
	t.eq(land.town_trade._answered[SAM], {"ask": asked, "why": ""}, "sent with its ask")
	tell()
	await frames()
	t.eq(land.state.money, 480, "")
	t.eq(bar_count(SAM, "tomato_seeds"), 5, "")
	t.eq(main._overlay._floating.map(func(one): return one.text), ["-$20"], "")
	t.eq(main.panel, null, "")
	close_main()


# The money goes red, and TOO_DEAR clears, by the price of as many as the count says.
func test_the_money_line_counts_the_count(t):
	await open_main()
	var tomato := shows("dots", "tomato_seeds")
	await to_town(front_of(tomato))
	land.change({"do": "money", "money": 10})
	tell()
	stand_at(tomato)
	main.look_closer(tomato)
	await frames()
	var card: BuyCard = main.panel
	t.eq(card._money.color, Chunky.FAINT, "$4 of $10")
	for i in 2:
		press_count(card, 1)
	t.eq(card._money.color, PlainLook.RATINGS.poor, "$12 of $10, straight away")
	card.buy_button.pressed.emit()
	tell()
	await frames()
	t.eq(card.says(), Orders.TOO_DEAR, "")
	press_count(card, -1)
	t.eq(card.says(), "", "$8 of $10")
	close_main()


func test_hidden_tags_are_left_out(t):
	var tags := [{"at": Vector3.ZERO, "words": "$4", "is_sold": false, "cell": Vector2(51.0, 8.5)},
		{"at": Vector3.ZERO, "words": "$40", "is_sold": false, "cell": Vector2(41.0, 8.5)}]
	t.eq(Main.seen_tags(tags, func(cell): return cell.x > 50.0).map(func(tag): return tag.words), ["$4"])


# Each tag says where its display's middle is.
func test_tags_know_their_display(t):
	await open_main()
	await to_town(front_of(lornas("neon_star")))
	var tags := main._town_folk.tags_in("lornas")
	var displays := Town.displays("lornas")
	for i in displays.size():
		t.eq(tags[i].cell, Rect2(Town.area_of(Town.layout().builds[displays[i]])).get_center(), "")
	close_main()


# The longest phone-stock name, with its count and the red line for no room, fits the smallest window.
func test_phone_stock_card_fits_the_smallest_window(t):
	await open_main()
	await to_town()
	var longest := ""
	for shop in TownStock.BUSINESSES:
		for display: int in Town.displays(shop):
			var item: String = Town.layout().builds[display].shows
			if TownStock.is_phone_stock(item) and (longest == "" or Brush.words_size(Things.ITEMS[item].name, -1.0, Chunky.TITLE).x > Brush.words_size(Things.ITEMS[longest].name, -1.0, Chunky.TITLE).x):
				longest = item
	t.eq(Things.ITEMS[longest].name, "Strawberry runners", "")
	var display := shows("dots", longest)
	var window := main.get_window()
	var was := [window.content_scale_mode, window.content_scale_factor, window.size]
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	window.size = Vector2i(UiSize.LEAST_ROOM)
	for steps in [-4, 8]:
		window.content_scale_factor = UiSize.pixels(UiSize.LEAST_ROOM, steps)
		stand_at(display)
		main.look_closer(display)
		await frames(3)
		var card: BuyCard = main.panel
		for i in 19:
			press_count(card, 1)
		card.say(TownTrade.NO_ROOM % Town.SHOPS.dots.short)
		await frames(3)
		var room := Rect2(Vector2.ZERO, Vector2(main.size.x, main.hud.top_of_bar()))
		t.eq(card.buy_button.parts, [{"words": BuyCard.buy_words(longest, 20)}], "")
		t.ok(room.encloses(card.get_global_rect()), "at %s: %s in %s" % [steps, card.get_global_rect(), room])
		for part in _labels_in(card):
			t.ok(part.get_global_rect().end.x <= card.get_global_rect().end.x + 0.5, "%s inside the card" % part.text)
		main.close_panel()
	window.content_scale_mode = was[0]
	window.content_scale_factor = was[1]
	window.size = was[2]
	close_main()


func _labels_in(node: Node) -> Array:
	var out := []
	if node is PixelLabel and node.visible:
		out.append(node)
	for child in node.get_children():
		out.append_array(_labels_in(child))
	return out
