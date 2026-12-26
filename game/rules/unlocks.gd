class_name Unlocks
extends RefCounted

# What the stop has earned the right to build. Its deeds pay each player points at each tier (TIERS), and players chip
# them into the stop's tree (NODES), which opens what's in each node for everyone. The designs are
# docs/superpowers/specs/2026-12-21-progression-design.md and 2026-12-21-tech-tree-design.md, and all the tuning is in
# the tables here.
#
# state.open is {what: true} for each build and building piece that's open, and unlocks never close. Land with no open
# field (tests, and land made by hand) has everything open. state.chapter counts from 1: only things in it and before it
# show. state.deeds is {deed: count} for every day before today, folded in each morning, and state.deeds_today is today's
# so far, which the host sends whole about every 5 seconds, so hearing one twice does no harm.
#
# state.tiers is {deed: tiers reached}, and each player gets every tier's points. A player is a Steam ID, or "local" for the
# host off Steam, or "pc:<code>" for a character who came by the port (people's player field, set by Progress.meet).
# state.spent is {player: points spent}, counting what's in nodes not open yet and less any the console gave
# (Progress.gift), state.chipped is {node: {player: points}} for those, state.nodes is {node: true} for the open ones,
# state.share is {player: true} for those who let the crew spend
# their points, here or away, and state.seen is {player: the last day they played}.
#
# A deed is a flat string: a tally ("meals"), one for each item ("sold:loaves", "gathered:stone", "made:flour"), one counted
# from what stands now ("paths", "used:planks"), or one about whole days ("days", "best_day").

const LOCKED := "That isn't open yet. Build mode shows what opens it."
# For what's ordered or made, which build mode may not show yet.
const NOT_YET := "That isn't open yet. The stop has more to do first."
# A day counts once it took this much.
const DAY_TAKES := 50
# A busy day served this many customers.
const BUSY := 60
# Worked out from today's so far, not added up each morning.
const DAILY := ["days", "best_day", "best_trucks", "busy_days", "dusk_days"]
# What's kept in today's tallies only to work out a daily deed.
const NOT_ADDED := ["dusk"]

# Each chapter is finished by its capstone: everything in needs, and some of of. Finishing one opens the next, but one with
# a node is finished by opening that node, which needs the deeds. The last has no capstone yet: the Café's chapter fills
# when it's made.
const CHAPTERS := [
	{"name": "A patch of dirt", "needs": [], "of": [["guide_done", 1], ["sold:garden_salad", 1], ["took_box", 100], ["sold:loaves", 10]], "some": 1},
	{"name": "The roadside stall", "needs": [["days", 14]], "of": [["best_day", 600], ["meals", 120], ["took_self", 1200], ["busy_days", 3]], "some": 3},
	{"name": "The truck stop", "needs": [["days", 30]], "of": [["best_day", 1500], ["meals", 300], ["best_trucks", 25], ["busy_days", 8]], "some": 3, "node": "cafe"},
	{"name": "The Café", "needs": [], "of": [], "some": 1},
]

# Everything that's earned, in the order it shows in its tab, and the node of the stop's tree (NODES) that opens it. Nothing
# in node means it's one of chapter 1's basics, open from the start. guide is the id of the step of the first-days guide that
# opens it free while the guide's on. also is another node it needs as well, on another branch: it opens once the stop has
# both. Most are builds and building pieces, a few are items that are made, and one's a size of tank.
const THINGS := {
	# Chapter 1: a patch of dirt. All the first-days guide needs.
	"timber_floor": {}, "stone_floor": {}, "timber_wall": {}, "stone_wall": {}, "door": {},
	"workbench": {}, "crate": {}, "stockpile": {},
	"gravel_path": {}, "sign": {}, "honesty_box": {}, "garden_tap": {}, "sink": {}, "swag": {},
	"stump": {}, "campfire": {}, "candle": {}, "bin": {},
	"help_wanted": {"node": "shop_1", "guide": "hire"},
	"bell": {"node": "shop_1", "guide": "kitchen"},
	"prep_table": {"node": "kitchen_1", "guide": "kitchen"},
	"fridge": {"node": "kitchen_1", "guide": "kitchen"},
	"serving_window": {"node": "kitchen_1", "guide": "kitchen"},
	"timber_window": {"node": "comfort_1", "guide": "kitchen"},
	"stone_window": {"node": "comfort_1", "guide": "kitchen"},
	"timber_glass_window": {"node": "comfort_1", "guide": "kitchen"},
	"stone_glass_window": {"node": "comfort_1", "guide": "kitchen"},
	# Chapter 2: the roadside stall.
	"shelves": {"node": "shop_2"},
	"counter": {"node": "kitchen_2"},
	"sprinkler": {"node": "garden_2"},
	Water.CORRUGATED: {"node": "garden_2"},
	"hand_mill": {"node": "making_2"},
	"fence": {"node": "yard_1"},
	"driveway": {"node": "yard_2"},
	"car_space": {"node": "yard_2"},
	"light_post": {"node": "yard_3"},
	"lantern": {"node": "yard_3"},
	"hanging_lamp": {"node": "yard_3"},
	"wall_lamp": {"node": "yard_3"},
	"log_bench": {"node": "comfort_2"},
	"bed": {"node": "comfort_3"},
	# Chapter 3: the truck stop.
	"menu_board": {"node": "shop_3"},
	"donation_box": {"node": "shop_4"},
	"wireless": {"node": "shop_4"},
	"fryer": {"node": "kitchen_3"},
	"hotbox": {"node": "kitchen_4"},
	"bbq": {"node": "kitchen_5"},
	"planter": {"node": "garden_3"},
	"birdbath": {"node": "garden_3"},
	"pond": {"node": "garden_4"},
	"oven": {"node": "making_3"},
	"stone_path": {"node": "yard_4"},
	"wall": {"node": "yard_4"},
	"long_bay": {"node": "yard_5"},
	"asphalt_road": {"node": "yard_5"},
	"deck": {"node": "yard_6"},
	"picnic_table": {"node": "comfort_4"},
	"bench": {"node": "comfort_4"},
	"string_lights": {"node": "comfort_5"},
	"christmas_lights": {"node": "comfort_5"},
	"scrap_bay": {"node": "metal_1"},
	"furnace": {"node": "metal_1"},
	"anvil": {"node": "metal_1"},
	"tall_shelves": {"node": "metal_1"},
	"copper_lamp": {"node": "metal_1"},
	"copper_sheets": {"node": "metal_1"},
	"copper_can": {"node": "metal_1"},
	"mine_lantern": {"node": "metal_1"},
	"wide_sprinkler": {"node": "metal_1", "also": "garden_2"},
}

# The stop's tree, a branch for each way of running a stop. A node opens what's in it (THINGS) for the whole stop once the
# points players chip into it reach its cost times the crew (cost_crew()). after is the nodes it needs first. Its things show
# from its chapter on. name is roughly what it's about, and shows from the start. capstone is the chapter it ends: it needs that chapter's capstone deeds, and opening it starts the next.
# after_mine is for one that also waits till somebody's been out to the mine and heard Wal (MineState.has_heard).
const BRANCHES := ["shop", "kitchen", "garden", "making", "yard", "comfort", "metal"]
const NODES := {
	"shop_1": {"name": "Service", "chapter": 1, "cost": 3, "after": []},
	"shop_2": {"name": "Shelves", "chapter": 2, "cost": 6, "after": ["shop_1"]},
	"shop_3": {"name": "Menus", "chapter": 3, "cost": 8, "after": ["shop_2"]},
	"shop_4": {"name": "Tips", "chapter": 3, "cost": 24, "after": ["shop_3"]},
	"kitchen_1": {"name": "Cooking", "chapter": 1, "cost": 4, "after": []},
	"kitchen_2": {"name": "Counter", "chapter": 2, "cost": 6, "after": ["kitchen_1"]},
	"kitchen_3": {"name": "Frying", "chapter": 3, "cost": 8, "after": ["kitchen_2"]},
	"kitchen_4": {"name": "Warming", "chapter": 3, "cost": 24, "after": ["kitchen_3", "shop_3"]},
	"kitchen_5": {"name": "Grill", "chapter": 3, "cost": 34, "after": ["kitchen_4", "comfort_4"]},
	"garden_2": {"name": "Water", "chapter": 2, "cost": 8, "after": []},
	"garden_3": {"name": "Flowers", "chapter": 3, "cost": 22, "after": ["garden_2"]},
	"garden_4": {"name": "Ponds", "chapter": 3, "cost": 34, "after": ["garden_3", "yard_4"]},
	"making_2": {"name": "Milling", "chapter": 2, "cost": 8, "after": []},
	"making_3": {"name": "Baking", "chapter": 3, "cost": 24, "after": ["making_2", "kitchen_2"]},
	"yard_1": {"name": "Fences", "chapter": 2, "cost": 5, "after": []},
	"yard_2": {"name": "Parking", "chapter": 2, "cost": 8, "after": ["yard_1"]},
	"yard_3": {"name": "Lights", "chapter": 2, "cost": 8, "after": ["yard_1"]},
	"yard_4": {"name": "Paving", "chapter": 3, "cost": 9, "after": ["yard_1"]},
	"yard_5": {"name": "Trucks", "chapter": 3, "cost": 10, "after": ["yard_2"]},
	"yard_6": {"name": "Decks", "chapter": 3, "cost": 24, "after": ["yard_4"]},
	"comfort_1": {"name": "Windows", "chapter": 1, "cost": 3, "after": []},
	"comfort_2": {"name": "Seating", "chapter": 2, "cost": 6, "after": ["comfort_1"]},
	"comfort_3": {"name": "Beds", "chapter": 2, "cost": 8, "after": ["comfort_2"]},
	"comfort_4": {"name": "Picnics", "chapter": 3, "cost": 8, "after": ["comfort_2"]},
	"comfort_5": {"name": "Festive", "chapter": 3, "cost": 24, "after": ["comfort_4", "yard_3"]},
	"metal_1": {"name": "Copper", "chapter": 2, "cost": 10, "after": ["making_2"], "after_mine": true},
	# Nobody gets here by one business alone.
	"cafe": {"chapter": 3, "cost": 30, "after": ["shop_3", "kitchen_3", "garden_2", "making_2", "yard_2", "comfort_2"], "capstone": 3, "name": "The Café"},
}

# Each deed's tiers, and the business it's for. Reaching a tier pays every player of the stop its points (points()). Each
# business pays BUDGET over all its tiers however many deeds it has, so a meal, which ticks several, earns no faster than a
# plank. Days and any one business pay over 1.3 times what the Café and every node it needs cost (103), so any business
# can get there. A crew working everything can open about half of chapter 3 when it starts, and the whole tree takes
# tiers 4 and 5. Deeds counted from what stands (STANDING, used:) pay at dawn, so building and taking down pays nothing.
const BUDGET := 100
# How a deed's share of its business's budget is split over its tiers: the last pays most.
const WEIGHTS := [1, 2, 4, 7, 11]
const TIERS := {
	"meals": ["Kitchen", [10, 40, 120, 350, 1000]],
	"took_meals": ["Kitchen", [80, 400, 1500, 5000, 15000]],
	"hot": ["Kitchen", [10, 50, 150, 400, 1000]],
	"dishes": ["Kitchen", [1, 2, 3, 4, 6]],
	"served": ["Shop", [10, 50, 200, 600, 2000]],
	"took": ["Shop", [100, 500, 2000, 7000, 20000]],
	"took_self": ["Shop", [50, 250, 1000, 3000, 8000]],
	"tips": ["Shop", [5, 25, 100, 300, 800]],
	"picked": ["Garden", [20, 80, 250, 700, 2000]],
	"took_box": ["Garden", [20, 150, 600, 2000, 6000]],
	"gathered:grass": ["Garden", [30, 150, 500, 1500, 4000]],
	"made": ["Making", [5, 30, 120, 400, 1200]],
	"gathered:stone": ["Making", [30, 150, 500, 1500, 4000]],
	"used:planks": ["Making", [20, 80, 250, 600, 1500]],
	"stopped": ["Yard", [10, 50, 200, 700, 2500]],
	"trucks": ["Yard", [3, 15, 60, 200, 600]],
	"paths": ["Yard", [10, 40, 100, 250, 500]],
	"fences": ["Yard", [8, 30, 80, 200, 400]],
	"sat": ["Comfort", [10, 50, 200, 600, 2000]],
	"slept": ["Comfort", [2, 7, 20, 50, 120]],
	"looks": ["Comfort", [3, 10, 25, 50, 100]],
	"dusk_days": ["Comfort", [1, 5, 15, 40, 100]],
	"mined": ["Metal", [12, 60, 200, 600, 1500]],
	# In copper bits, not pieces of scrap.
	"scrapped": ["Metal", [3, 15, 45, 120, 300]],
	"poured": ["Metal", [1, 5, 15, 40, 100]],
	"metal": ["Metal", [1, 3, 6, 10, 16]],
	"days": ["Days", [3, 10, 30, 60, 120]],
	"best_day": ["Days", [150, 400, 1000, 2000, 4000]],
	"busy_days": ["Days", [1, 5, 15, 40, 100]],
	"best_trucks": ["Days", [3, 10, 25, 50, 100]],
}
# The crew is the players a day, on average, over the last this many days played (state.crew_days).
const CREW_DAYS := 10
# Whether nodes cost more with a bigger crew. Everyone can chip in from the tree's phone page.
const CREW_COSTS := true
# Deeds about a single day, which ask about half as much of a crew of one, and all of it of FULL_CREW or more.
const PER_DAY := ["best_day", "best_trucks"]
const FULL_CREW := 4

# Left off till donation boxes are open, as what's still locked isn't named (see asks).
const DONATED := " and donation boxes"
# What each deed asks, for one and for more. %s is the count, with a $ before it for money.
const WORDS := {
	"guide_at": ["Reach step %s of the guide", "Reach step %s of the guide"],
	"guide_done": ["Finish the first-days guide", "Finish the first-days guide"],
	"staff_minutes": ["Have staff work a minute", "Have staff work %s minutes"],
	"took_box": ["Take %s at honesty boxes", "Take %s at honesty boxes"],
	"took_self": ["Take %s at shelves and honesty boxes", "Take %s at shelves and honesty boxes"],
	"took": ["Take %s from sales", "Take %s from sales"],
	"took_meals": ["Take %s from meals", "Take %s from meals"],
	"tips": ["Take %s in table tips" + DONATED, "Take %s in table tips" + DONATED],
	"best_day": ["Take %s in a day", "Take %s in a day"],
	"meals": ["Serve a meal", "Serve %s meals"],
	"served": ["Make a sale", "Serve %s customers"],
	"dishes": ["Serve a dish", "Serve %s different dishes"],
	"hot": ["Sell something hot", "Sell %s hot things"],
	"sat": ["Have a customer sit", "Have customers sit %s times"],
	"stopped": ["Have a driver stop", "Have %s drivers stop"],
	"trucks": ["Have a truck stop", "Have %s trucks stop"],
	"best_trucks": ["Feed a truck driver in a day", "Feed %s truck drivers in a day"],
	"thrown": ["Throw something out", "Throw out %s things"],
	"picked": ["Pick a crop", "Pick %s crops"],
	"dusk_days": ["Sell after dusk", "Sell after dusk on %s days"],
	"slept": ["Sleep a night at the stop", "Sleep %s nights at the stop"],
	"days": ["Take $50 in a day", "Take $50 or more on %s days"],
	"busy_days": ["Serve 60 customers in a day", "Serve 60 customers on %s days"],
	"paths": ["Lay a path tile", "Lay %s path tiles"],
	"fences": ["Put up a fence piece", "Put up %s fence pieces"],
	"looks": ["Put up a seat or a look", "Put up %s seats and looks"],
	"made": ["Make something", "Make %s things"],
	"mined": ["Dig a lump of ore", "Dig %s lumps of ore"],
	"scrapped": ["Get a copper bit from scrap", "Get %s copper bits from scrap"],
	"poured": ["Pour a metal bar", "Pour %s metal bars"],
	"metal": ["Build something with copper in it", "Build %s things with copper in them"],
}
const MONEY := ["took_box", "took_self", "took", "took_meals", "tips", "best_day"]
# Item deeds: the verb before the item.
const VERBS := {"sold": "Sell", "gathered": "Gather", "made": "Make", "used": "Use"}
const STANDING := ["paths", "fences", "looks", "metal"]


static func is_on(state: Dictionary) -> bool:
	return state.get("open") is Dictionary


# Whether a build or building piece can be asked for. Anything that isn't earned is always open.
static func is_open(state: Dictionary, what: String) -> bool:
	if Metals.OPENS.has(what) and is_on(state) and (Metals.is_home(state, Metals.OPENS[what]) or not THINGS.has(what)):
		return Metals.is_home(state, Metals.OPENS[what])
	return not THINGS.has(what) or not is_on(state) or state.open.has(what)


# Whether an item can be ordered or made: what it is, or the build it sets down as, is open.
static func is_item_open(state: Dictionary, item: String) -> bool:
	# Whoever can get to the mine can light it.
	if item == Lanterns.ITEM and MineState.is_open(state):
		return true
	if not is_open(state, item):
		return false
	# Asphalt's only for roads.
	if item == "asphalt":
		return is_open(state, Parking.ASPHALT)
	for what: String in Things.BUILDS:
		if Things.BUILDS[what].get("item", "") == item and not is_open(state, what):
			return false
	return true


# A broken save's fields are mended: a broken open list goes, so it's worked out again as for a save from before. A save
# from before the tree gets one (for_tree).
static func drop_bad(state: Dictionary) -> void:
	Whose.drop_bad(state)
	if state.has("open") and not state.open is Dictionary:
		state.erase("open")
	if not is_on(state):
		return
	for field in ["deeds", "deeds_today"]:
		if not state.get(field) is Dictionary:
			state[field] = {}
	state.chapter = clampi(int(state.get("chapter", 1)) if state.get("chapter") is int else 1, 1, CHAPTERS.size())
	if not state.has("nodes"):
		for_tree(state)
	# Whatever's become a basic since the save was made is open there too.
	state.open.merge(fresh().open)
	for field in TREE_FIELDS:
		if not state.get(field) is Dictionary:
			state[field] = {}
	if not state.get("crew_days") is Array:
		state.crew_days = []
	_drop_old_nodes(state)


# What the nodes that opened each kind of stockpile cost each player.
const OLD_NODES := {"garden_1": 5, "making_1": 6, "making_4": 9}


# Nodes that aren't in the tree any more. What players had chipped into one that wasn't open yet goes back to them, and so
# does what one that was open would cost the crew now (cost_crew). The save doesn't say who paid for those, so it's shared out
# (_pay_back). They go from the save with it, so it's only paid back once.
static func _drop_old_nodes(state: Dictionary) -> void:
	for node: Variant in state.chipped.keys():
		if NODES.has(node):
			continue
		var into: Variant = state.chipped[node]
		state.chipped.erase(node)
		if into is Dictionary:
			for player: Variant in into:
				state.spent[player] = int(state.spent.get(player, 0)) - int(into[player])
	for node: Variant in state.nodes.keys():
		if NODES.has(node):
			continue
		state.nodes.erase(node)
		_pay_back(state, OLD_NODES.get(node, 0) * cost_crew(state))


# Shares this many points out between whoever's spent any, by how much they have, and never more than that. It's only between
# who's played lately, if anyone has: someone who came once counts as having spent what they weren't here to earn. What the
# console gave counts as less than nothing spent, and stays given.
static func _pay_back(state: Dictionary, many: int) -> void:
	var out_of: Array = state.spent.keys().filter(func(player): return int(state.spent[player]) > 0)
	var lately := out_of.filter(func(player): return int(state.seen.get(player, 0)) > int(state.get("day", 1)) - CREW_DAYS)
	if not lately.is_empty():
		out_of = lately
	out_of.sort_custom(func(a, b): return state.spent[a] > state.spent[b] or state.spent[a] == state.spent[b] and str(a) < str(b))
	var total := 0
	for player: Variant in out_of:
		total += int(state.spent[player])
	var left := mini(many, total)
	for player: Variant in out_of:
		var spent := int(state.spent[player])
		# Rounded up while there's any left, so it all goes.
		var back := ceili(float(left) * spent / total)
		state.spent[player] = spent - back
		left -= back
		total -= spent


const TREE_FIELDS := ["nodes", "tiers", "spent", "chipped", "share", "seen"]


# The fields new land starts with.
static func fresh() -> Dictionary:
	var open := {}
	for what: String in THINGS:
		if not THINGS[what].has("node"):
			open[what] = true
	var out := {"open": open, "chapter": 1, "deeds": {}, "deeds_today": {}}
	for field in TREE_FIELDS:
		out[field] = {}
	return out


# Every node something needs: its own, then the other one if it has one (also). None for a basic.
static func nodes_of(what: String) -> Array:
	var it: Dictionary = THINGS[what]
	return [it.node] + ([it.also] if it.has("also") else []) if it.has("node") else []


# The node to research next for something: the first it needs that isn't the stop's, or its last once they all are.
static func node_for(state: Dictionary, what: String) -> String:
	var needs := nodes_of(what)
	for node: String in needs:
		if not state.get("nodes", {}).has(node):
			return node
	return needs[-1] if not needs.is_empty() else ""


# The nodes something still needs once node is the stop's.
static func needs_too(state: Dictionary, what: String, node: String) -> Array:
	return nodes_of(what).filter(func(one): return one != node and not state.get("nodes", {}).has(one))


# The chapter something shows from: the later one, if it needs two nodes.
static func chapter_of(what: String) -> int:
	return nodes_of(what).reduce(func(most, node): return maxi(most, NODES[node].chapter), 1)


# A save from before: it starts in the chapter of its furthest build, with every earlier chapter open, and everything
# built open. A guide in progress gets the guide's things. The counts start from nothing.
static func for_old(state: Dictionary) -> void:
	var chapter := 1
	for build: Variant in state.get("builds", {}).values():
		if build is Dictionary and THINGS.has(build.get("what")):
			chapter = maxi(chapter, chapter_of(build.what))
	var fields := fresh()
	for what: String in THINGS:
		if chapter_of(what) < chapter or Tutorial.is_on(state) and THINGS[what].has("guide"):
			fields.open[what] = true
	for what in built(state):
		fields.open[what] = true
	fields.chapter = chapter
	state.merge(fields, true)
	for_tree(state)


# A save from before the tree: every node holding anything built or open is the stop's, with the nodes it needs first.
# The tiers the counts so far reach are paid, and everyone here before gets all of them (Progress.meet).
static func for_tree(state: Dictionary) -> void:
	var nodes := {}
	for what: String in built(state) + state.open.keys():
		if THINGS.has(what):
			for node: String in nodes_of(what):
				_own(nodes, node)
	for field in TREE_FIELDS:
		state[field] = {}
	state.nodes = nodes
	var stand := standing(state)
	for deed: String in TIERS:
		var at := tiers_at(state, deed, stand)
		if at > 0:
			state.tiers[deed] = at
	for person: Variant in state.get("people", {}).values():
		if person is Dictionary:
			person.old_crew = true


static func _own(nodes: Dictionary, node: String) -> void:
	if nodes.has(node):
		return
	nodes[node] = true
	for before: String in NODES[node].after:
		_own(nodes, before)


# Every earned kind standing now, half built or hung: what's ever been built stays open. The old shack came with the land.
static func built(state: Dictionary) -> Array:
	var out := {}
	for build: Variant in state.get("builds", {}).values():
		if build is Dictionary and THINGS.has(build.get("what")):
			out[build.what] = true
	for into in ["floors", "walls", "strings"]:
		for piece: Variant in state.get(into, {}).values():
			if piece is Dictionary and THINGS.has(piece.get("what")) and not piece.get("old", false):
				out[piece.what] = true
	return out.keys()


# What stands now, for the deeds counted from it: {paths, fences, looks, metal, used:<item>}.
static func standing(state: Dictionary) -> Dictionary:
	var out := {"paths": 0, "fences": 0, "looks": 0, "metal": 0}
	for build: Variant in state.get("builds", {}).values():
		# What came with the land was a gift, so it's no deed.
		if not build is Dictionary or not Things.BUILDS.has(build.get("what")) or build.get("left", 0) > 0 or build.get("is_gift", false):
			continue
		var kind: Dictionary = Things.BUILDS[build.what]
		if kind.in == "Ground":
			out["paths"] += 1
		elif kind.in == "Fences":
			out["fences"] += 1
		if kind.get("tab", "") in ["Seats", "Looks"]:
			out["looks"] += 1
		if Things.METAL.any(func(item): return kind.cost.has(item)):
			out["metal"] += 1
		_add_cost(out, kind.cost)
	out["metal"] += Roofs.copper_ones(state)
	for into in ["floors", "walls"]:
		for piece: Variant in state.get(into, {}).values():
			if piece is Dictionary and Things.PIECES.has(piece.get("what")) and not piece.get("old", false):
				_add_cost(out, Things.PIECES[piece.what].cost)
	return out


static func _add_cost(out: Dictionary, cost: Dictionary) -> void:
	for item: String in cost:
		out["used:" + item] = out.get("used:" + item, 0) + cost[item]


# How far the stop's got with a deed. stand is standing(state), worked out once by whoever asks about many.
static func value(state: Dictionary, key: String, stand: Dictionary) -> float:
	var lasting: Dictionary = state.get("deeds", {})
	var today: Dictionary = state.get("deeds_today", {})
	match key:
		"days":
			return lasting.get("days", 0) + (1 if today.get("took", 0) >= DAY_TAKES else 0)
		"best_day":
			return maxf(lasting.get("best_day", 0), today.get("took", 0))
		"best_trucks":
			return maxf(lasting.get("best_trucks", 0), today.get("fed_trucks", 0))
		"busy_days":
			return lasting.get("busy_days", 0) + (1 if today.get("served", 0) >= busy(state) else 0)
		"dusk_days":
			return lasting.get("dusk_days", 0) + mini(today.get("dusk", 0), 1)
		"dishes":
			return Dishes.ALL.filter(func(dish): return value(state, "sold:" + dish, stand) > 0).size()
		"guide_at":
			if Tutorial.is_on(state):
				return Tutorial.step_of(state)
			return Tutorial.STEPS.size() + 1 if _finished_guide(state) else 0
		"guide_done":
			return 1 if _finished_guide(state) else 0
	if key in STANDING or key.begins_with("used:"):
		return stand.get(key, 0)
	return lasting.get(key, 0) + today.get(key, 0)


static func _finished_guide(state: Dictionary) -> bool:
	var guide: Variant = state.get("tutorial")
	return guide is Dictionary and guide.get("done", false) and not guide.get("skipped", false)


static func is_done(state: Dictionary, way: Array, stand: Dictionary) -> bool:
	return way.all(func(deed): return value(state, deed[0], stand) >= deed[1])


static func is_capstone_met(state: Dictionary, chapter: int, stand: Dictionary) -> bool:
	var cap: Dictionary = CHAPTERS[chapter - 1]
	if cap.needs.is_empty() and cap.of.is_empty():
		return false
	var needs := scaled(state, cap.needs)
	return is_done(state, needs, stand) and scaled(state, cap.of).filter(func(deed): return is_done(state, [deed], stand)).size() >= cap.some


# How much of a day's count a crew this size is asked: half for one, all for FULL_CREW.
static func _share_of(state: Dictionary) -> float:
	return minf(1.0, 0.5 + (crew(state) - 1) * 0.5 / (FULL_CREW - 1))


# Customers served in a day for it to be busy.
static func busy(state: Dictionary) -> int:
	return roundi(BUSY * _share_of(state))


# Deeds as this crew is asked them: those about a single day ask less of a small crew.
static func scaled(state: Dictionary, deeds: Array) -> Array:
	return deeds.map(func(deed): return [deed[0], roundi(deed[1] * _share_of(state))] if deed[0] in PER_DAY else deed)


# Whether a chapter's finished, with nodes opening now.
static func _is_finished(state: Dictionary, chapter: int, stand: Dictionary, nodes: Array) -> bool:
	var cap: Dictionary = CHAPTERS[chapter - 1]
	if cap.has("node"):
		return state.get("nodes", {}).has(cap.node) or cap.node in nodes
	return is_capstone_met(state, chapter, stand)


# What's newly open, for the host: {open: every new thing, news: the ones earned now, which everyone hears about, nodes:
# the nodes opening, free: those of them that came free, back: {player: points given back}, chapter, from: the chapter
# before}, or {} for nothing.
static func newly_open(state: Dictionary) -> Dictionary:
	if not is_on(state):
		return {}
	var stand := standing(state)
	var owned: Dictionary = state.get("nodes", {})
	var nodes := []
	for node: String in NODES:
		if not owned.has(node) and why_not(state, node, stand) == "" and chipped_in(state, node) >= cost(state, node):
			nodes.append(node)
	# What's built, and what's in a node that's open, opens quietly: saves from before the tree own nodes before what's open.
	var quiet: Array = built(state).filter(func(what): return not state.open.has(what))
	for what: String in THINGS:
		var needs := nodes_of(what)
		if not state.open.has(what) and not what in quiet and not needs.is_empty() and needs.all(func(node): return owned.has(node)):
			quiet.append(what)
	var guide_at := value(state, "guide_at", stand) if Tutorial.is_on(state) else 0.0
	var news := []
	for what: String in THINGS:
		var it: Dictionary = THINGS[what]
		var needs := nodes_of(what)
		var is_earned := not needs.is_empty() and needs.all(func(node): return owned.has(node) or node in nodes)
		if not state.open.has(what) and not what in quiet and (is_earned or it.has("guide") and guide_at >= Tutorial.step_at(it.guide)):
			news.append(what)
	# A node whose things are all open, by the guide or built from plans made before, is the stop's for nothing. One that
	# needs another node as well doesn't count: it may still be shut with this one open.
	var free := []
	for node: String in NODES:
		var inside := things_in(node).filter(func(what): return not THINGS[what].has("also"))
		if not owned.has(node) and not node in nodes and not inside.is_empty() and inside.all(func(what): return state.open.has(what) or what in quiet or what in news):
			free.append(node)
	# What's in a node past its cost, as the crew's shrunk, goes back to who put it in, as they put it in, and all of it in
	# one that came free.
	nodes.append_array(free)
	var back := {}
	for node: String in nodes:
		var into: Dictionary = state.get("chipped", {}).get(node, {})
		var total := chipped_in(state, node)
		var over := total - cost(state, node)
		var shares := split(total if node in free else clampi(over, 0, total), into)
		for player: String in shares:
			back[player] = back.get(player, 0) + shares[player]
	var was := int(state.get("chapter", 1))
	var chapter := was
	while chapter < CHAPTERS.size() and _is_finished(state, chapter, stand, nodes):
		chapter += 1
	if quiet.is_empty() and news.is_empty() and nodes.is_empty() and chapter == was:
		return {}
	return {"open": quiet + news, "news": news, "nodes": nodes, "free": free, "back": back, "chapter": chapter, "from": was}


# many shared out by how much each put in: {player: points}, adding up to exactly many, with what doesn't divide evenly
# going to those who came nearest to one more.
static func split(many: int, into: Dictionary) -> Dictionary:
	var total: int = into.values().reduce(func(sum, one): return sum + one, 0)
	var out := {}
	if many <= 0 or total <= 0:
		return out
	var left := many
	for player: String in into:
		out[player] = floori(many * into[player] / float(total))
		left -= out[player]
	var nearest := into.keys()
	nearest.sort_custom(func(one, other):
		var over_one: int = many * into[one] % total
		var over_other: int = many * into[other] % total
		return over_one > over_other or over_one == over_other and one < other)
	for i in left:
		out[nearest[i]] += 1
	return out


# What a node opens, in the order it shows.
static func things_in(node: String) -> Array:
	return THINGS.keys().filter(func(what): return THINGS[what].get("node", "") == node)


# "Frying", or the Café.
static func node_name(node: String) -> String:
	return NODES[node].name


# A thing's name, as the build menu has it, or the item's for what's made and not built.
static func thing_name(what: String) -> String:
	for kinds: Dictionary in [Things.PIECES, Things.BUILDS]:
		if kinds.has(what):
			return kinds[what].name
	var size := Water.size_opened_by(what)
	return Water.TANKS[size].name if size >= 0 else Things.ITEMS[what].name


# What reaching tier (from 0) of a deed pays each player.
static func points(deed: String, tier: int) -> int:
	var business: String = TIERS[deed][0]
	var many := TIERS.values().filter(func(one): return one[0] == business).size()
	var weights: int = WEIGHTS.reduce(func(sum, one): return sum + one, 0)
	return maxi(1, roundi(BUDGET * WEIGHTS[tier] / float(many * weights)))


# How many of a deed's tiers its count has reached.
static func tiers_at(state: Dictionary, deed: String, stand: Dictionary) -> int:
	var got := value(state, deed, stand)
	return TIERS[deed][1].filter(func(at): return got >= at).size()


# The tiers newly reached, for the host: {deed: tiers reached now}. Deeds counted from what stands only at dawn.
static func new_tiers(state: Dictionary, stand: Dictionary, is_dawn := false) -> Dictionary:
	var out := {}
	var had: Dictionary = state.get("tiers", {})
	for deed: String in TIERS:
		if not is_dawn and (deed in STANDING or deed.begins_with("used:")):
			continue
		var now := tiers_at(state, deed, stand)
		if now > int(had.get(deed, 0)):
			out[deed] = now
	return out


# What the tiers from had to now pay each player: {deed: tiers reached} each.
static func paid(had: Dictionary, now: Dictionary) -> int:
	var out := 0
	for deed: String in now:
		if TIERS.has(deed):
			for tier in range(int(had.get(deed, 0)), mini(int(now[deed]), WEIGHTS.size())):
				out += points(deed, tier)
	return out


# What the stop's deeds have paid each player so far.
static func earned(state: Dictionary) -> int:
	return paid({}, state.get("tiers", {}))


# Who plays as name, or "" before they're known.
static func player_of(state: Dictionary, name: String) -> String:
	var person: Variant = state.get("people", {}).get(name)
	return str(person.get("player", "")) if person is Dictionary else ""


# A player's points left to spend.
static func balance(state: Dictionary, player: String) -> int:
	return earned(state) - int(state.get("spent", {}).get(player, 0))


# Players a day over the last CREW_DAYS days played, on average, and at least 1. Before a day's done, today's.
# What a day's deeds ask goes by this, so someone visiting doesn't move them.
static func crew(state: Dictionary) -> int:
	var days: Array = state.get("crew_days", [])
	if days.is_empty():
		return maxi(1, played_today(state))
	return maxi(1, roundi(days.reduce(func(sum, many): return sum + many, 0) / float(days.size())))


static func played_today(state: Dictionary) -> int:
	return state.get("seen", {}).values().filter(func(day): return int(day) == int(state.get("day", 1))).size()


# The crew costs are multiplied by: the average, or everyone who's played today or lets the crew spend their points, if
# that's more. So nobody's points come without their share of the price, and a visit only counts for its day.
static func cost_crew(state: Dictionary) -> int:
	if not CREW_COSTS:
		return 1
	var seen: Dictionary = state.get("seen", {})
	var wallets: Dictionary = state.get("share", {}).duplicate()
	for player: String in seen:
		if int(seen[player]) == int(state.get("day", 1)):
			wallets[player] = true
	return maxi(crew(state), wallets.size())


# The player first, then everyone who lets the crew spend theirs, the most to spend first: whose points a player can use.
static func payers(state: Dictionary, player: String) -> Array:
	var others: Array = state.get("share", {}).keys().filter(func(one): return one != player)
	others.sort_custom(func(one, other): return balance(state, one) > balance(state, other))
	return [player] + others


# How many points a player can chip in: their own, and those of everyone who lets the crew spend theirs.
static func purse(state: Dictionary, player: String) -> int:
	if player == "":
		return 0
	return payers(state, player).reduce(func(sum, one): return sum + maxi(balance(state, one), 0), 0)


# How many points in a node are a player's own, which only they can take back out.
static func own_in(state: Dictionary, player: String, node: String) -> int:
	return int(state.get("chipped", {}).get(node, {}).get(player, 0))


const COSTS := "Costs %d point%s"
const COSTS_CREW := "Costs %d points: %d x %d players"


# What a node costs, and why: "Costs 24 points: 8 x 3 players".
static func cost_words(state: Dictionary, node: String) -> String:
	var price := cost(state, node)
	if cost_crew(state) > 1:
		return COSTS_CREW % [price, NODES[node].cost, cost_crew(state)]
	return COSTS % [price, "" if price == 1 else "s"]


# What a node costs now. It opens once what's in it reaches this.
static func cost(state: Dictionary, node: String) -> int:
	return NODES[node].cost * cost_crew(state)


static func chipped_in(state: Dictionary, node: String) -> int:
	return state.get("chipped", {}).get(node, {}).values().reduce(func(sum, many): return sum + many, 0)


# Someone new starts with the middle of what everyone known has to spend, or all of it with nobody known.
static func newcomer_balance(state: Dictionary) -> int:
	var all: Array = state.get("spent", {}).keys().map(func(player): return balance(state, player))
	if all.is_empty():
		return earned(state)
	all.sort()
	var middle := floori(all.size() / 2.0)
	return all[middle] if all.size() % 2 == 1 else floori((all[middle - 1] + all[middle]) / 2.0)


const NO_NODE := "There's no %s to research."
const IS_OPEN := "%s is open already."
const NOT_YET_NODE := "%s isn't in this chapter."
const NEEDS := "%s needs %s first."
const NEEDS_MINE := "%s needs a trip to the old mine first. Take a cab there and hear Wal out."
const NEEDS_DEEDS := "%s needs the chapter's last deeds first: %s."
const NO_POINTS := "No points to put in."
const NONE_IN := "None of those points are in %s."


# Why a node can't be chipped into now, or "".
static func why_not(state: Dictionary, node: String, stand: Dictionary) -> String:
	if not NODES.has(node):
		return NO_NODE % node
	var it: Dictionary = NODES[node]
	if state.get("nodes", {}).has(node):
		return IS_OPEN % node_name(node)
	if it.chapter > int(state.get("chapter", 1)):
		return NOT_YET_NODE % node_name(node)
	var missing: Array = it.after.filter(func(one): return not state.get("nodes", {}).has(one))
	if not missing.is_empty():
		return NEEDS % [node_name(node), Things.names(missing.map(func(one): return node_name(one)))]
	if waits_for_mine(state, node):
		return NEEDS_MINE % node_name(node)
	if it.has("capstone") and not is_capstone_met(state, it.capstone, stand):
		var cap: Dictionary = CHAPTERS[it.capstone - 1]
		return NEEDS_DEEDS % [node_name(node), ", ".join(scaled(state, cap.needs + cap.of).map(func(deed): return "%s (%s)" % [asks(state, deed), progress(state, deed, stand)]))]
	return ""


# Whether a node's waiting for somebody to go out to the mine.
static func waits_for_mine(state: Dictionary, node: String) -> bool:
	return NODES[node].get("after_mine", false) and not state.get("nodes", {}).has(node) and not MineState.has_heard(state)


# The branch a node's on, or "" for a capstone, which is on none.
static func branch_of(node: String) -> String:
	var branch := node.get_slice("_", 0)
	return branch if branch in BRANCHES else ""


# Whether what's in a node is still a secret: it isn't open, and can't be chipped into yet. Capstones are never secret.
static func is_secret(state: Dictionary, node: String, stand: Dictionary) -> bool:
	return not state.get("nodes", {}).has(node) and not NODES[node].has("capstone") and why_not(state, node, stand) != ""


# The deed nearest its next tier for a business (a TIERS group, such as Kitchen): {deed: [key, count], pays, is_due}, or {}
# once they've all reached their last. is_due is for one that's there and pays at dawn, given only with nothing else left.
static func next_deed(state: Dictionary, business: String, stand: Dictionary) -> Dictionary:
	var best := {}
	var best_share := -1.0
	for deed: String in TIERS:
		var tier := int(state.get("tiers", {}).get(deed, 0))
		if TIERS[deed][0] != business or tier >= WEIGHTS.size():
			continue
		# Not one nobody can do yet.
		if deed == "mined" and not MineState.is_open(state):
			continue
		var share := value(state, deed, stand) / float(TIERS[deed][1][tier])
		# What's done and waiting for dawn comes after anything still to do.
		var is_due := share >= 1.0
		if is_due:
			share = -0.5
		if share > best_share:
			best_share = share
			best = {"deed": [deed, TIERS[deed][1][tier]], "pays": points(deed, tier), "is_due": is_due}
	return best


# The tree's own changes, on every PC. See the top for the fields.
static func apply(to: Dictionary, change: Dictionary) -> void:
	match change.do:
		"tiers":
			to.get_or_add("tiers", {}).merge(change.tiers, true)
		"chip":
			var chipped: Dictionary = to.get_or_add("chipped", {})
			var into: Dictionary = chipped.get_or_add(change.node, {})
			into[change.player] = into.get(change.player, 0) + change.many
			if into[change.player] <= 0:
				into.erase(change.player)
			if into.is_empty():
				chipped.erase(change.node)
			var spent: Dictionary = to.get_or_add("spent", {})
			spent[change.player] = spent.get(change.player, 0) + change.many
		"player":
			if to.people.get(change.name) is Dictionary:
				to.people[change.name].player = change.player
				to.people[change.name].erase("old_crew")
			if change.get("is_host", false):
				to.host_player = change.player
			if change.has("from"):
				_move_wallet(to, change.from, change.player)
			if change.has("whose"):
				Whose.met(to, change)
			if change.has("spent"):
				to.get_or_add("spent", {})[change.player] = change.spent
		"seen":
			for player: String in change.players:
				to.get_or_add("seen", {})[player] = change.day
		"crew_days":
			to.crew_days = change.days
		"share":
			if change.on:
				to.get_or_add("share", {})[change.player] = true
			else:
				to.get_or_add("share", {}).erase(change.player)
		"unlock":
			# What was in a node that's opened is spent, but what's past its cost is given back.
			var nodes: Dictionary = to.get_or_add("nodes", {})
			for node: String in change.get("nodes", []):
				nodes[node] = true
				to.get_or_add("chipped", {}).erase(node)
			var back: Dictionary = change.get("back", {})
			var spent: Dictionary = to.get_or_add("spent", {})
			for player: String in back:
				spent[player] = spent.get(player, 0) - back[player]


# Someone's known by a new id: what they had is theirs under it. If that has a wallet of its own already, it keeps it, and
# only their points in nodes not open yet move across, still spent.
static func _move_wallet(to: Dictionary, from: String, player: String) -> void:
	var spent: Dictionary = to.get_or_add("spent", {})
	var is_new := not spent.has(player)
	var moved := 0
	for into: Dictionary in to.get_or_add("chipped", {}).values():
		if into.has(from):
			moved += into[from]
			into[player] = into.get(player, 0) + into[from]
			into.erase(from)
	spent[player] = spent.get(from, 0) if is_new else spent[player] + moved
	spent.erase(from)
	var share: Dictionary = to.get_or_add("share", {})
	if share.erase(from) and is_new:
		share[player] = true
	var seen: Dictionary = to.get_or_add("seen", {})
	if seen.has(from):
		seen[player] = maxi(seen.get(player, 0), seen[from])
		seen.erase(from)


# Today's deeds so far, from the host's today.
static func of_today(today: Dictionary) -> Dictionary:
	var out := {}
	var sold: Dictionary = today.get("sold", {})
	for item: String in sold:
		var line: Dictionary = sold[item]
		out["sold:" + item] = line.many
		_add(out, "took", line.paid)
		if Dishes.is_dish(item) or "Meal" in Things.ITEMS.get(item, {}).get("tags", []):
			_add(out, "meals", line.many)
			_add(out, "took_meals", line.paid)
		if Dishes.is_hot(item) or Baking.is_home(item):
			_add(out, "hot", line.many)
	var gathered: Dictionary = today.get("gathered", {})
	for item: String in gathered:
		out["gathered:" + item] = gathered[item]
		if item in Things.PRODUCE:
			_add(out, "picked", gathered[item])
	var made: Dictionary = today.get("made", {})
	for item: String in made:
		out["made:" + item] = made[item]
		_add(out, "made", made[item])
	for key in ["stopped", "trucks", "fed_trucks", "served", "took_box", "took_self", "tips", "sat", "dusk", "slept", "mined", "scrapped", "poured"]:
		if today.get(key, 0) > 0:
			out[key] = today[key]
	if today.get("staff_minutes", 0.0) > 0.0:
		out["staff_minutes"] = floori(today.staff_minutes)
	if today.get("thrown_out", 0) > 0:
		out["thrown"] = today.thrown_out
	return out


static func _add(out: Dictionary, key: String, many: int) -> void:
	out[key] = out.get(key, 0) + many


# The deeds once today's are folded in, in the morning.
static func folded(state: Dictionary) -> Dictionary:
	var out: Dictionary = state.get("deeds", {}).duplicate()
	for key in DAILY:
		out[key] = roundi(value(state, key, {}))
	var today: Dictionary = state.get("deeds_today", {})
	for key: String in today:
		if not key in NOT_ADDED:
			out[key] = out.get(key, 0) + today[key]
	return out


# What a deed asks, in words: "Take $150 at honesty boxes".
static func words(deed: Array) -> String:
	var key: String = deed[0]
	var many: int = deed[1]
	var at := key.find(":")
	if at > 0 and VERBS.has(key.left(at)):
		var item := key.substr(at + 1)
		var some := Things.some(item, many) if Things.ITEMS.has(item) else "%d %s" % [many, item]
		return "%s %s%s" % [VERBS[key.left(at)], some, " in builds" if key.begins_with("used:") else ""]
	var said: Array = WORDS.get(key, [key, key + " %s"])
	var line: String = said[0] if many == 1 else said[1]
	return line % ("$%d" % many if key in MONEY else str(many)) if line.contains("%s") else line


# What finishes the chapter, as this crew's asked it: {needs: deeds, of: deeds, some: how many of those, node: the capstone
# that ends it, or ""}. A deed is ["", 0] while what makes its item is still a secret, and the guide's isn't there once it
# can't be done.
static func goals(state: Dictionary, stand: Dictionary) -> Dictionary:
	var cap: Dictionary = CHAPTERS[clampi(int(state.get("chapter", 1)), 1, CHAPTERS.size()) - 1]
	var told := func(deeds: Array) -> Array:
		return scaled(state, deeds).filter(func(deed): return deed[0] != "guide_done" or Tutorial.is_on(state) or _finished_guide(state)) \
			.map(func(deed): return ["", 0] if _is_goal_secret(state, deed[0], stand) else deed)
	return {"needs": told.call(cap.needs), "of": told.call(cap.of), "some": cap.some, "node": cap.get("node", "")}


# Whether a deed names an item made at something that isn't open, and that the tree doesn't name yet.
static func _is_goal_secret(state: Dictionary, deed: String, stand: Dictionary) -> bool:
	var item := deed.get_slice(":", 1) if deed.contains(":") else ""
	var maker := "oven" if Baking.is_home(item) else Dishes.made_at(item)
	if maker == "" or is_open(state, maker) or not THINGS[maker].has("node"):
		return false
	return is_secret(state, THINGS[maker].node, stand)


# The same as this crew's asked it: a busy day is fewer customers for a small crew.
static func asks(state: Dictionary, deed: Array) -> String:
	if deed[0] == "tips" and not state.get("nodes", {}).has(THINGS.donation_box.node):
		return words(deed).replace(DONATED, "")
	return words(deed).replace(str(BUSY), str(busy(state))) if deed[0] == "busy_days" else words(deed)


# Where a deed's up to: "$82/$150", or "12/20".
static func progress(state: Dictionary, deed: Array, stand: Dictionary) -> String:
	var got := mini(floori(value(state, deed[0], stand)), deed[1])
	return ("$%d/$%d" if deed[0] in MONEY else "%d/%d") % [got, deed[1]]


const TREE_TIP := "Researching %s opens this, with %s. It costs %d points%s, and %d are in it. Players chip their points in."
const TOO_TIP := " It needs %s too."
const CREW_TIP := ", %d for each of %d players"
const GUIDE_STEP := "Guide step %d opens it"


# What a next card says: {words, progress, tip}. In the tree: "Research: Frying, 8 points" and what's in it.
static func tree_line(state: Dictionary, what: String) -> Dictionary:
	var it: Dictionary = THINGS.get(what, {})
	if Tutorial.is_on(state) and it.has("guide"):
		var opens: String = GUIDE_STEP % Tutorial.step_at(it.guide)
		return {"words": opens, "progress": "", "tip": opens}
	if not it.has("node"):
		return {"words": "", "progress": "", "tip": ""}
	var node := node_for(state, what)
	var named := node_name(node)
	var price := cost(state, node)
	var others: Array = things_in(node).filter(func(one): return one != what and needs_too(state, one, node).is_empty()).map(func(one): return thing_name(one))
	var crew_line := CREW_TIP % [NODES[node].cost, cost_crew(state)] if cost_crew(state) > 1 else ""
	var too := needs_too(state, what, node)
	var too_line := TOO_TIP % Things.names(too.map(func(one): return node_name(one))) if not too.is_empty() else ""
	return {"words": "Research: %s, %d points" % [named, price], "progress": "%d in" % chipped_in(state, node),
		"tip": TREE_TIP % [named, Things.names(others) if not others.is_empty() else "nothing else", price, crew_line, chipped_in(state, node)] + too_line}


# OPEN, NEXT or LATER for each of whats that shows in its tab, in the order they show: what's open, what's next to earn,
# then the rest of this chapter. Later chapters aren't shown.
const OPEN := ""
const NEXT := "next"
const LATER := "later"


# What can be chipped into now is next, and so is what the guide opens while it's on.
static func listed(state: Dictionary, whats: Array) -> Array:
	if not is_on(state):
		return whats.map(func(what): return [what, OPEN])
	var keys := THINGS.keys()
	# By place in THINGS, then as they came, so it's stable.
	# What only the mine opens comes after them all, and isn't there till it has.
	var ranked := range(whats.size()).map(func(i): return [keys.size() if Metals.OPENS.has(whats[i]) and not THINGS.has(whats[i]) else keys.find(whats[i]), i])
	ranked.sort_custom(func(one, other): return one[0] < other[0] or one[0] == other[0] and one[1] < other[1])
	var open := []
	var next := []
	var later := []
	var chapter := int(state.get("chapter", 1))
	var is_guide := Tutorial.is_on(state)
	for rank: Array in ranked:
		var what: String = whats[rank[1]]
		if is_open(state, what):
			open.append([what, OPEN])
		elif not THINGS.has(what):
			continue
		elif chapter_of(what) <= chapter:
			var it: Dictionary = THINGS[what]
			if is_guide and it.has("guide") or it.has("node") and why_not(state, node_for(state, what), {}) == "":
				next.append([what, NEXT])
			else:
				later.append([what, LATER])
	return open + next + later


# The chapter's name, with its number.
static func chapter_name(chapter: int) -> String:
	return "Chapter %d: %s" % [chapter, CHAPTERS[clampi(chapter, 1, CHAPTERS.size()) - 1].name]
