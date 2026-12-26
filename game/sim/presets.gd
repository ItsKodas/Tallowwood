class_name Presets
extends RefCounted

# Stops part way through the game, to try it from there without playing up to it: see the console's preset command. Each is built from
# code when it's asked for, out of the game's own builds and rules, so there's no old save to go stale. Anything that can't go where
# it's put any more is left out, and left_out says so. Nothing done in one is ever saved, so trying things can't leave saves behind.
#
# They're one stop as it grows, on the same land: each stage has what the one before had, unless something better has taken its place.
# x runs along the highway and y away from it, as in Plot. From left to right it's long bays, the yard with a farm stall in front, the old
# shack, where everyone starts, the garden with the diner beside it, the seats, and the car park.

# says is for the console. nodes is what's been researched since the stage before. deeds is what the stop's done by then, which
# also decides the points there have been.
const LIST := {
	"stall": {"name": "Farm stall", "says": "Autumn 6. Chapter 2's just begun: the shack's mended, with a salad bell, an honesty box and a garden",
		"day": 6, "chapter": 2, "money": 220, "nodes": ["shop_1", "kitchen_1", "comfort_1"],
		"deeds": {"days": 4, "best_day": 170, "took": 520, "took_box": 210, "took_self": 210, "took_meals": 260, "served": 70, "meals": 34, "dishes": 1,
			"sold:garden_salad": 34, "sold:lettuces": 12, "sold:tomatoes": 22, "sold:radishes": 9, "picked": 84, "made": 60, "made:planks": 90, "stopped": 60, "sat": 12, "slept": 5,
			"gathered:wood": 180, "gathered:stone": 90, "gathered:grass": 60, "gathered:sticks": 40}},
	"diner": {"name": "Diner", "says": "Autumn 14, in chapter 2: a diner with two staff, car spaces, sprinklers and a hand mill",
		"day": 14, "chapter": 2, "money": 1100, "nodes": ["shop_2", "kitchen_2", "garden_2", "making_2", "yard_1", "yard_2", "comfort_2"],
		"deeds": {"days": 10, "best_day": 420, "took": 2300, "took_box": 480, "took_self": 780, "took_meals": 1300, "served": 330, "meals": 165, "dishes": 3, "busy_days": 1,
			"sold:salad_sandwich": 60, "sold:pumpkin_wrap": 30, "sold:loaves": 20, "sold:pumpkins": 24, "sold:strawberries": 60, "picked": 240, "made": 115, "made:planks": 300, "made:bricks": 120, "made:flour": 20,
			"stopped": 260, "trucks": 13, "best_trucks": 3, "sat": 48, "slept": 13, "dusk_days": 4,
			"gathered:wood": 520, "gathered:stone": 320, "gathered:grass": 140, "gathered:sticks": 160}},
	"metal": {"name": "Metal yard", "says": "Autumn 18, in chapter 2: copper's researched, with a mould, copper and tin in your bag for the first bronze pickaxe",
		"day": 18, "chapter": 2, "money": 1800, "nodes": ["yard_3", "comfort_3", "metal_1"],
		"deeds": {"days": 10, "best_day": 520, "took": 3900, "took_box": 590, "took_self": 800, "took_meals": 2300, "served": 520, "meals": 290, "busy_days": 2,
			"sold:salad_sandwich": 120, "sold:pumpkin_wrap": 60, "picked": 380, "made": 230, "stopped": 430, "trucks": 24, "best_trucks": 5, "sat": 110, "slept": 17, "dusk_days": 6,
			"scrapped": 30, "poured": 4, "made:copper_bars": 4, "made:copper_sheets": 2, "gathered:wood": 700, "gathered:stone": 440, "gathered:grass": 200}},
	"truckstop": {"name": "Truck stop", "says": "Autumn 24. Chapter 3's just begun: long bays, a fryer, beds and lights, and the mine's open",
		"day": 24, "chapter": 3, "money": 4200, "nodes": ["shop_3", "kitchen_3", "yard_5"],
		"deeds": {"days": 21, "best_day": 760, "took": 6900, "took_box": 720, "took_self": 1600, "took_meals": 4100, "served": 860, "meals": 510, "dishes": 5, "hot": 45, "busy_days": 4,
			"sold:hot_chips": 45, "sold:fruit_cup": 30, "picked": 620, "made": 390, "stopped": 720, "trucks": 58, "best_trucks": 9, "sat": 210, "slept": 23, "dusk_days": 11,
			"mined": 40, "scrapped": 60, "poured": 9, "gathered:wood": 900, "gathered:stone": 640, "gathered:grass": 320}},
	"rust": {"name": "The Rust", "says": "Autumn 30, in chapter 3: a tunnel to where The Rust starts with a landing by it, and iron, coal and a mould in your bag for the first iron pickaxe",
		"day": 30, "chapter": 3, "money": 6000, "nodes": [],
		"deeds": {"days": 27, "mined": 90}},
	"cafe": {"name": "Nearly a cafe", "says": "Winter 16, the end of chapter 3: everything's done to open the Café, with the points for it",
		"day": 46, "chapter": 3, "money": 12000, "nodes": ["shop_4", "kitchen_4", "garden_3", "making_3", "yard_4", "yard_6", "comfort_4", "comfort_5"],
		"deeds": {"days": 43, "best_day": 1650, "took": 24000, "took_box": 1300, "took_self": 3600, "took_meals": 14600, "served": 2300, "meals": 1500, "dishes": 6, "hot": 420, "busy_days": 17, "tips": 130,
			"sold:hot_chips": 240, "sold:chicken_wings": 180, "sold:loaves": 160, "picked": 1500, "made": 980, "made:loaves": 200, "stopped": 2000, "trucks": 230, "best_trucks": 27, "sat": 640, "slept": 45, "dusk_days": 30,
			"mined": 150, "scrapped": 110, "poured": 24, "gathered:wood": 1500, "gathered:stone": 1300, "gathered:grass": 800}},
	"everything": {"name": "The lot", "says": "Summer 17, chapter 4: everything's researched and most of it's built",
		"day": 107, "chapter": 4, "money": 60000, "nodes": ["kitchen_5", "garden_4", "cafe"],
		"deeds": {"days": 103, "best_day": 3100, "took": 118000, "took_box": 3200, "took_self": 13000, "took_meals": 82000, "served": 9800, "meals": 8200, "hot": 3200, "busy_days": 70, "tips": 900,
			"picked": 6100, "made": 3900, "stopped": 8100, "trucks": 1100, "best_trucks": 61, "sat": 4100, "slept": 99, "dusk_days": 82,
			"mined": 900, "scrapped": 320, "poured": 120, "gathered:wood": 3600, "gathered:stone": 3900, "gathered:grass": 2300}},
}
# How good a Cook whoever's hosting is by then.
const COOKS := {"diner": 3, "metal": 4, "truckstop": 5, "rust": 6, "cafe": 8, "everything": 10}
# What each one's place is called, so it's plain which they are.
const CALLED := "Test: %s"
# The same land every time.
const NUMBER := 7
const STARTS := 7.0
# Who's on staff, by the number they'd have as a driver, which gives them their look and name.
const STAFF := [4101, 4102, 4103, 4104]

const WOOD := "planks"
const DINER := Rect2i(52, 3, 9, 6)
const BUNKHOUSE := Rect2i(24, 14, 5, 4)

# What couldn't go where it's put, for whoever changes these: "fridge at (56, 8): why".
var left_out: Array[String] = []

var _land: Homestead
var _stage := 0


static func title(which: String) -> String:
	return CALLED % LIST[which].name


# This one as a save that Session.host opens, but with nowhere to be written. player is who's to have spent the points on
# what's been researched: the one hosting it.
static func save_of(which: String, player: String) -> Dictionary:
	return Presets.new().build(which, player)


func build(which: String, player: String) -> Dictionary:
	_stage = LIST.keys().find(which)
	var about: Dictionary = LIST[which]
	_land = Homestead.start(NUMBER, false, true, true, true)
	var state := _land.state
	state.day = about.day
	state.hour = STARTS
	Ages.set_clock(state)
	state.place_name = title(which)
	state.tutorial = {"step": Tutorial.STEPS.size(), "done": true, "ticks": [], "controls": true, "shack": true, "seeded": true}
	_clear()
	_ground()
	_shack()
	_stall()
	_yard()
	if _has("diner"):
		_diner()
		_car_park()
	if _has("metal"):
		_metal()
	if _has("truckstop"):
		_bunkhouse()
		_open_mine()
	if which == "rust":
		_tunnel()
	_seats()
	_garden()
	_lights()
	_water()
	_research(about, player)
	_hire()
	_sign()
	state.money = about.money
	state.money_at_dawn = about.money
	# Made afresh for the day it is as it's opened, so Bert's shelves don't all change at once.
	state.erase("town")
	# With a fridge already, they're past the farmer dropping by.
	state.erase("farmer")
	Farmer.fill_in(state)
	Discovered.for_old(state)
	for item: String in Things.GATHERED + (Things.SEEDS + Things.PRODUCE if _has("diner") else []):
		state.discovered[item] = true
	var out := _land.saved()
	_land = null
	return out.merged({"format": Session.SAVE_FORMAT, "saved_at": Time.get_unix_time_from_system(), "tokens": {}, "places": {}, "path": ""})


# What whoever's hosting it has on them, once they're there.
static func hand_out(world: Homestead, name: String, which: String) -> void:
	var at := LIST.keys().find(which)
	var bag := world.carried(name)
	var goods := {"planks": 20}
	if at >= LIST.keys().find("diner"):
		goods.merge({"flashlight": 1, "radish_seeds": 10})
	if which == "metal":
		goods.merge({Bronze.mould(Things.PICKAXE): 1, "copper_bits": Bronze.COPPER_NEEDS, Bronze.TIN: Bronze.TIN_NEEDS, "wood": 20}, true)
	if which == "rust":
		goods.merge({"iron_ore": 5, "coal": 3, "iron_pickaxe_mould": 1, "planks": 30, "copper_bars": 8}, true)
	if at >= LIST.keys().find("truckstop"):
		goods[Lanterns.ITEM] = 6
		# In the place of their copper one.
		for row: Array in [bag.bar, bag.pack]:
			for i in row.size():
				if row[i] != null and row[i].item == Things.PICKAXE:
					row[i] = {"item": Bronze.done(Things.PICKAXE), "count": 1}
	for item: String in goods:
		Carry.put(bag, item, goods[item])
	world.set_carried(name, bag)
	if COOKS.has(which):
		var learnt := {"player": Whose.id_of(world.state, name), "learnt": Trades.to_reach(COOKS[which], Trades.COOK), "trade": Trades.COOK}
		world.change({"do": "trade"}.merged(learnt))
		if COOKS[which] > Trades.FREE_TO:
			world.change({"do": "further", "player": learnt.player, "trades": [Trades.COOK], "learnt": {}})
	world.set_person(name, {"knows_controls": true, "knows_mine": at >= LIST.keys().find("truckstop")})


# Whether it's come as far as this one.
func _has(which: String) -> bool:
	return _stage >= LIST.keys().find(which)


# Putting things down.

# Finished, if it can go there. Gives its number, or 0.
func _put(what: String, cell: Vector2i, turn := 0, more := {}) -> int:
	return _add({"what": what, "cell": cell, "turn": turn}, more)


func _add(place: Dictionary, more := {}) -> int:
	var why := Homestead.why_not_there(_land.state, place, [])
	if why != "":
		left_out.append("%s at %s: %s" % [place.what, place.cell, why])
		return 0
	var id: int = _land.state.next_id
	var made := place.merged({"left": 0, "by": ""})
	var kind: Dictionary = Things.BUILDS[place.what]
	if kind.has("slots"):
		made.slots = Bag.empty(kind.slots)
	if place.what in ["donation_box", Tills.BOX]:
		made.merge({"coins": 0, "notes": []})
	if RadioDial.is_radio(place.what):
		made.merge(RadioDial.fields({}))
	if place.what in Tills.KINDS:
		made.till = Tills.only([])
	made.merge(more, true)
	_land.change({"do": "build", "id": id, "build": made})
	return id


# One of the same on each of these.
func _lay(what: String, cells: Array) -> void:
	for cell: Vector2i in cells:
		_put(what, cell)


# Storage with these in it.
func _store(what: String, cell: Vector2i, goods: Dictionary, turn := 0, takes := []) -> int:
	var slots := Bag.empty(Things.BUILDS[what].slots)
	for item: String in goods:
		if Bag.put(slots, item, goods[item], {"day": Ages.today, "hot": Hot.in_hotbox()} if Dishes.is_hot(item) else {}) > 0:
			left_out.append("%s at %s: no room for all the %s" % [what, cell, item])
	var more := {"slots": slots}
	if not takes.is_empty():
		more.takes = {"tags": takes, "items": [], "by": ""}
	return _put(what, cell, turn, more)


func _piece(what: String, at: Vector2i) -> void:
	_land.change({"do": "piece", "at": at, "piece": {"what": what, "drew": "", "built": ""}})


# Floor, walls all round with these in place of some of them, as {edge: what}, and a roof.
func _house(area: Rect2i, instead: Dictionary, roof: String, of: String) -> void:
	for cell in Plot.cells(area):
		_piece("timber_floor", Edges.of_cell(cell))
	for cell in Plot.cells(area):
		for side in Plot.SIDES:
			if not area.has_point(cell + side):
				var edge := Edges.between(cell, cell + side)
				_piece(instead.get(edge, "timber_wall"), edge)
	_cover(area, roof, of)


func _cover(area: Rect2i, roof: String, of: String) -> void:
	_land.change({"do": "roof", "cells": Plot.cells(area), "what": roof, "of": of, "turn": 0, "by": ""})


# The edge on this side of a tile.
static func _edge(x: int, y: int, side: Vector2i) -> Vector2i:
	return Edges.between(Vector2i(x, y), Vector2i(x, y) + side)


# The stop itself.

func _clear() -> void:
	var area := Rect2i(2, 0, 85, 23) if _has("diner") else Rect2i(20, 0, 34, 17)
	for cell in Plot.cells(area):
		if not _land.state.wild.get(cell, "") in Things.TRAMPLED:
			_land.state.wild.erase(cell)
	# Whoever hosts one has their tools on them.
	for id: int in _land.state.builds.keys():
		if Shack.has_tools(_land.state.builds[id]):
			_land.state.builds.erase(id)


func _ground() -> void:
	var path := "stone_path" if _has("cafe") else "gravel_path"
	_lay(path, Plot.cells(Rect2i(35, 0, 1, 2)) + Plot.cells(Rect2i(28, 0, 1, 1)) + Plot.cells(Rect2i(38, 2, 6, 1)))
	if _has("diner"):
		_lay(path, Plot.cells(Rect2i(44, 2, 26, 1)) + Plot.cells(Rect2i(54, 0, 1, 2)))
	if _has("cafe"):
		_lay("deck", Plot.cells(Rect2i(61, 3, 9, 8)))


func _shack() -> void:
	var at := Shack.CELL
	for cell in Shack.NO_FLOOR:
		_piece("timber_floor", Edges.of_cell(at + cell))
	for edge in Shack.NO_WALL:
		_piece("timber_wall", at * 2 + edge)
	_cover(Rect2i(at, Shack.SIZE), "gable", WOOD)
	if _has("diner"):
		# The kitchen's moved to the diner, so it's a shed.
		_store("shelves", at + Vector2i(0, 2), {"glass": 30, "sticks": 40, "gravel": 40, "bricks": 40})
		_store("shelves", at + Vector2i(3, 2), {"wheat_seeds": 20, "tomato_seeds": 20, "pumpkin_seeds": 20, "seed_potatoes": 20})
		return
	_put("prep_table", at + Vector2i(0, 2))
	_store("fridge", at + Vector2i(3, 2), {"garden_salad": 10, "lettuces": 10, "tomatoes": 14, "radishes": 8})
	_store("crate", at + Vector2i(0, 0), {"loaves": 6, "wraps": 6})
	var bell := Dishes.faced(_land.state, Tops.riding("bell", {"ledge": at * 2 + Shack.WINDOW}, 0))
	_add(bell, {"till": Tills.only(["garden_salad"])})


func _stall() -> void:
	var sells := ["tomatoes", "lettuces", "radishes"] + (["pumpkins", "strawberries", "potatoes"] if _has("diner") else [])
	_put(Tills.BOX, Vector2i(28, 1), 0, {"till": Tills.only(sells)})
	_store("crate", Vector2i(27, 1), {"tomatoes": 24}, 0, ["Produce"])
	_store("crate", Vector2i(29, 1), {"lettuces": 14, "radishes": 16}, 0, ["Produce"])
	if _has("diner"):
		_store("crate", Vector2i(26, 1), {"pumpkins": 12, "potatoes": 20}, 0, ["Produce"])
		_store("crate", Vector2i(30, 1), {"strawberries": 20}, 0, ["Produce"])


# Behind it all, the back store.
func _yard() -> void:
	var many := 200 if not _has("diner") else 400 if not _has("cafe") else 600
	_put("workbench", Vector2i(30, 8))
	_store("wood_stockpile", Vector2i(22, 8), {"wood": many})
	_store("stone_stockpile", Vector2i(26, 8), {"stone": many / 2})
	_store("crate", Vector2i(33, 8), {"sticks": 20, "grass": 20, "gravel": 20, "glass": 4})
	_store("crate", Vector2i(34, 8), {"lettuce_seeds": 12, "tomato_seeds": 12, "radish_seeds": 12})
	if _has("diner"):
		_put("hand_mill", Vector2i(30, 11))
		_store("sticks_stockpile", Vector2i(18, 8), {"sticks": many / 2})
		_store("planks_stockpile", Vector2i(22, 11), {"planks": many})
		_store("bricks_stockpile", Vector2i(26, 11), {"bricks": many / 2})
		_store("grass_stockpile", Vector2i(18, 11), {"grass": many / 2})
		_store("crate", Vector2i(35, 8), {"wheat": 40, "flour": 20})
	if _has("everything"):
		_store("tall_shelves", Vector2i(33, 11), {"copper_bars": 40, "copper_sheets": 20, "glass": 40, Bronze.TIN: 20, "copper_bits": 40})
	if not _has("truckstop"):
		_put("swag", Vector2i(36, 11))
		_put("swag", Vector2i(37, 11))
	_put("campfire", Vector2i(40, 11))
	for cell: Vector2i in [Vector2i(39, 9), Vector2i(41, 9), Vector2i(40, 13)]:
		_put("stump", cell)


func _diner() -> void:
	var glass := [_edge(56, 3, Vector2i.UP), _edge(60, 3, Vector2i.UP), _edge(52, 3, Vector2i.UP), _edge(60, 8, Vector2i.DOWN), _edge(52, 7, Vector2i.LEFT)]
	var instead := {_edge(54, 3, Vector2i.UP): "serving_window", _edge(58, 3, Vector2i.UP): "door", _edge(59, 8, Vector2i.DOWN): "door"}
	for edge: Vector2i in glass:
		instead[edge] = "timber_glass_window"
	if _has("cafe"):
		instead[_edge(56, 3, Vector2i.UP)] = "serving_window"
	_house(DINER, instead, "hip", Roofs.COPPER if _has("everything") else "bricks" if _has("cafe") else WOOD)
	for x: int in [54, 56] if _has("cafe") else [54]:
		_put("counter", Vector2i(x, 3), 0, {"till": Tills.only(["loaves", "pumpkins", "strawberries"]).merged({"every_dish": true}, true)})
	_put("prep_table", Vector2i(52, 8))
	_put("prep_table", Vector2i(54, 8))
	var cold := {"garden_salad": 10, "salad_sandwich": 12, "pumpkin_wrap": 14, "lettuces": 20, "tomatoes": 40, "radishes": 20}
	if _has("truckstop"):
		cold.merge({"fruit_cup": 8}, true)
	_store("fridge", Vector2i(56, 8), cold)
	_store("shelves", Vector2i(60, 4), {"loaves": 30, "wraps": 30, "pumpkins": 20}, 3)
	_store("shelves", Vector2i(60, 6), {"strawberries": 20, "potatoes": 40}, 3)
	_put("help_wanted", Vector2i(50, 1))
	_put("bin", Vector2i(51, 6))
	if _has("truckstop"):
		_put("fryer", Vector2i(52, 4), 1)
		_put("menu_board", Vector2i(57, 1), 0, {"meal": "salad_sandwich"})
	if _has("cafe"):
		_store("hotbox", Vector2i(52, 5), {"hot_chips": 4, "chicken_wings": 4}, 1)
		_put("oven", Vector2i(52, 6), 1)
		_put("wireless", Vector2i(58, 8))
		_put("donation_box", Vector2i(59, 1))


# A lane in from the road with spaces along both sides of it.
func _car_park() -> void:
	# Twice as many once it's a big stop.
	var deep := 16 if _has("cafe") else 8
	_lay(Parking.DRIVEWAY, Plot.cells(Rect2i(74, -2, 6, deep + 9)) + Plot.cells(Rect2i(70, 3, 4, deep)) + Plot.cells(Rect2i(80, 3, 4, deep)))
	for y in range(3, 3 + deep, 2):
		_put(Parking.SPACE, Vector2i(70, y), 1)
		_put(Parking.SPACE, Vector2i(80, y), 3)
	if _has("truckstop"):
		_put("long_bay", Vector2i(2, -2), 1)
		_put("long_bay", Vector2i(14, -2), 1)


func _metal() -> void:
	_put("scrap_bay", Vector2i(8, 8))
	_put("furnace", Vector2i(11, 8))
	_put("anvil", Vector2i(14, 8))
	_store("copper_bits_stockpile", Vector2i(8, 11), {"copper_bits": 40 if not _has("truckstop") else 120})
	if _has("truckstop"):
		_store("copper_ore_stockpile", Vector2i(12, 11), {"copper_ore": 80})
	_store("crate", Vector2i(15, 8), {"copper_bars": 6, "copper_sheets": 4, Bronze.TIN: 6})


func _bunkhouse() -> void:
	var at := BUNKHOUSE.position
	_house(BUNKHOUSE, {_edge(at.x + 2, at.y, Vector2i.UP): "door", _edge(at.x, at.y + 1, Vector2i.LEFT): "timber_glass_window", _edge(at.x + 4, at.y + 1, Vector2i.RIGHT): "timber_glass_window"}, "gable", WOOD)
	for x: int in [0, 1, 3, 4]:
		_put("bed", at + Vector2i(x, 2))
	_put("hanging_lamp", at + Vector2i(2, 1))


func _open_mine() -> void:
	var mine: Dictionary = _land.state.mine
	Hill.shut_mouth(mine.hill, false)
	mine.merge({"opened": true, "lamp": true, "has_been": true}, true)


# Three wide from the second chamber straight back to a room where The Rust starts, lit all the way, with a landing in it. The first iron's home already, so there's a forge.
func _tunnel() -> void:
	var mine: Dictionary = _land.state.mine
	var room := Rect2i(44, -176, 9, 7)
	var way := Rect2i(48, room.position.y, 3, Mine.CHAMBERS[0].position.y - room.position.y)
	for y in range(way.end.y, room.position.y - 30, -30):
		_land.digging._make_all_near(Vector2(48, y), 34.0)
	for cell in Plot.cells(way) + Plot.cells(room):
		var first := Deposits.first_of(mine.hill, cell)
		for tile: Vector2i in [cell] if first == Mine.NOWHERE else Plot.cells(Deposits.tiles(first, Hill.kind_at(mine.hill, first))):
			Hill.open_up(mine.hill, tile)
	for y in range(way.end.y - 6, room.end.y, -9):
		mine.lanterns[Vector2i(48, y)] = Lanterns.STANDS
	mine.landings = {room.position + Vector2i(0, 3): 0}
	mine.metals = {Metals.RUST: true, Metals.IRON: true}
	mine.heard = true
	_put("forge", Vector2i(14, 6))


func _seats() -> void:
	if not _has("diner"):
		return
	_put("campfire", Vector2i(65, 6))
	_put("log_bench", Vector2i(64, 4), 2)
	_put("log_bench", Vector2i(64, 8))
	if _has("cafe"):
		for cell: Vector2i in [Vector2i(62, 4), Vector2i(67, 4), Vector2i(62, 8), Vector2i(67, 8)]:
			_put("picnic_table", cell)
		_put("bench", Vector2i(46, 0))
		for cell: Vector2i in [Vector2i(52, 1), Vector2i(61, 1), Vector2i(49, 4)]:
			_put("planter", cell)
		_put("birdbath", Vector2i(49, 6))
	if _has("everything"):
		_put("bbq", Vector2i(66, 9))
		_put("pond", Vector2i(46, 8))
		_lay("wall", Plot.cells(Rect2i(61, 11, 9, 1)))


func _garden() -> void:
	_rows(11, ["lettuces", "tomatoes", "", "radishes"] + (["pumpkins"] if _has("diner") else []))
	if not _has("diner"):
		return
	_put(Pipes.TAP, Vector2i(53, 11))
	_put("sprinkler", Vector2i(45, 13))
	_put("sprinkler", Vector2i(49, 13))
	_lay("fence", Plot.cells(Rect2i(43, 10, 1, 3)) + Plot.cells(Rect2i(43, 14, 1, 3)) + Plot.cells(Rect2i(44, 16, 3, 1)) + Plot.cells(Rect2i(49, 16, 3, 1)))
	if _has("truckstop"):
		_rows(17, ["wheat", "wheat", "", "potatoes", "strawberries"])
		_put(Pipes.TAP, Vector2i(53, 18))
		_put("wide_sprinkler", Vector2i(47, 19))


# Every roof, sprinkler and tap joined to the tank, which is full, and a bigger one by the truck stop.
func _water() -> void:
	var state := _land.state
	var id := Water.tank_in(state)
	var size := 1 if _has("truckstop") else 0
	_land.set_build(id, {"size": size, "water": Water.TANKS[size].holds})
	_land.change({"do": "pipes", "cells": Pipes.way_to_all(state, Pipes.left_out(state), true), "is_on": true, "by": ""})


# Beds from here back, one crop to a row with "" for a gap to walk along: half's ready to pick and the rest went in yesterday.
func _rows(from: int, crops: Array) -> void:
	var day: int = _land.state.day
	for i in crops.size():
		for x in range(44, 52) if crops[i] != "" else []:
			var cell := Vector2i(x, from + i)
			_land.change({"do": "wild", "cell": cell, "what": ""})
			var soil := Garden.plant(crops[i], day - (Things.CROPS[crops[i]].days if x < 48 else 1))
			_land.change({"do": "soil", "cell": cell, "soil": soil.merged({"watered": day - 1}, true)})


func _lights() -> void:
	if not _has("metal"):
		return
	for x: int in [38, 48, 62, 68]:
		_put("copper_lamp" if _has("everything") else "lantern", Vector2i(x, 1))
	_put("hanging_lamp", Vector2i(54, 5))
	_put("hanging_lamp", Vector2i(58, 5))
	_put("hanging_lamp", Shack.CELL + Vector2i(2, 1))
	if not _has("cafe"):
		return
	var posts := [Vector2i(61, 3), Vector2i(69, 3), Vector2i(69, 10), Vector2i(61, 10)].map(func(cell: Vector2i) -> int: return _put(Strings.POST, cell))
	for i in posts.size():
		if posts[i] != 0 and posts[(i + 1) % posts.size()] != 0:
			_land.change({"do": "string", "id": _land.state.next_id, "string": {"what": "string_lights", "from": posts[i], "to": posts[(i + 1) % posts.size()], "by": ""}})


# Who works here and what they've earned.

# What's been researched up to here, and what the deeds have paid. The deeds are the last there were of each, as they only go up.
func _research(about: Dictionary, player: String) -> void:
	var state := _land.state
	var cost := 0
	for each: String in LIST.keys().slice(0, _stage + 1):
		state.deeds.merge(LIST[each].deeds, true)
		for node: String in LIST[each].nodes:
			state.nodes[node] = true
			cost += Unlocks.NODES[node].cost
	for what: String in Unlocks.THINGS:
		if Unlocks.nodes_of(what).all(func(node: String) -> bool: return state.nodes.has(node)):
			state.open[what] = true
	state.chapter = about.chapter
	state.crew_days = range(mini(about.day - 1, Unlocks.CREW_DAYS)).map(func(_day: int) -> int: return 1)
	state.tiers = Unlocks.new_tiers(state, Unlocks.standing(state), true)
	state.spent[player] = mini(cost, Unlocks.earned(state))


func _hire() -> void:
	if not _has("diner"):
		return
	var state := _land.state
	var counter := _first("counter")
	# As many as the chapter has room for (Staff.most). One's on the counter by day, and in the last chapter another for the evening.
	var jobs := [["counter", counter, 7, 15] if _has("everything") else ["counter", counter, 11, 19], ["prep", _first("prep_table"), 9, 17], ["farmhand", 0, 7, 15],
		["counter", _last("counter"), 14, 22]].slice(0, Staff.most(state))
	for i in jobs.size():
		var id: int = STAFF[i]
		var known := Known.entry(id, "car")
		known.name = Names.unused(known.name, id, state.get("staff", {}))
		_land.change({"do": "know", "id": id, "known": known})
		var job: Array = jobs[i]
		_land.change({"do": "staff", "name": known.name, "by": "", "staff": {"look": id, "job": job[0], "works_in": Staff.ANYWHERE, "post": job[1], "start": job[2], "end": job[3], "worked": 0.0}})


func _first(what: String) -> int:
	for id: int in _land.state.builds:
		if _land.state.builds[id].what == what:
			return id
	return 0


func _last(what: String) -> int:
	return _land.state.builds.keys().filter(func(id: int) -> bool: return _land.state.builds[id].what == what).max()


func _sign() -> void:
	var state := _land.state
	_put("sign", Vector2i(41, 0))
	var up := ["tomatoes", "garden_salad"] if not _has("diner") else ["garden_salad", "salad_sandwich", "pumpkins"] if not _has("cafe") else ["hot_chips", "salad_sandwich", "loaves"]
	_land.change({"do": "promotes", "list": Promotion.tidy(up), "by": {}})
	for id: int in state.zones:
		var shops: Array = Zones.shops_in(state, id).map(func(shop: int) -> String: return state.builds[shop].what)
		_land.change({"do": "zone_name", "id": id, "name": "Diner" if "counter" in shops else "Farm stall" if Tills.BOX in shops else "Kitchen"})
