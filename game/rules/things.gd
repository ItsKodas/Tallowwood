class_name Things
extends RefCounted

# What everything is: goods, tools, what grows on the land, and what can be built. Names in here are never changed once
# a save could have them.

const AXE := "axe"
const PICKAXE := "pickaxe"
const SCYTHE := "scythe"
# Everyone starts with these.
const TOOLS := [AXE, PICKAXE, SCYTHE]
# One that's made, so it can be put away as well.
const HOE := "hoe"
# Waters crops. The water's kept with whoever's holding it, not in the can. See Watering.
const WATERING_CAN := "watering_can"
# Everyone has one. It has a place of its own, so it's never in a hotbar or storage.
const HAMMER := "hammer"
const STACK := 20
const BAR := 9
# What you can wear on your back, smallest first. Everyone starts with the first. slots is how many it holds.
const PACKS := ["small_pack", "day_pack", "hiking_pack"]
const STARTING_PACK := "small_pack"

# tags are what storage can be set up to take. See Storing. on_sign is what the highway reads. price is for one. one is what a single one's called, where leaving off the s won't do.
# bulk is how many times fewer of them anyone buys at once.
const ITEMS := {
	"axe": {"name": "Axe", "many": "axes"},
	"pickaxe": {"name": "Pickaxe", "many": "pickaxes"},
	"scythe": {"name": "Scythe", "many": "scythes"},
	"wood": {"name": "Wood", "on_sign": "Firewood", "price": 4, "tags": ["Raw", "Wood", "Building"]},
	"sticks": {"name": "Sticks", "on_sign": "Kindling", "price": 2, "tags": ["Raw", "Wood", "Building"]},
	"stone": {"name": "Stone", "on_sign": "Stone", "price": 5, "tags": ["Raw", "Stone", "Building"]},
	"gravel": {"name": "Gravel", "on_sign": "Gravel", "price": 3, "tags": ["Raw", "Stone", "Building"]},
	"grass": {"name": "Grass", "on_sign": "Cut grass", "price": 1, "tags": ["Raw", "Building"]},
	"flowers": {"name": "Flowers", "on_sign": "Flowers", "price": 3, "tags": ["Raw"]},
	"planks": {"name": "Planks", "tags": ["Wood", "Building"]},
	"bricks": {"name": "Bricks", "tags": ["Stone", "Building"]},
	"glass": {"name": "Glass", "one": "pane of glass", "tags": ["Building"]},
	"flashlight": {"name": "Flashlight", "stack": 1, "tags": ["Gear"]},
	"wireless": {"name": "Radio", "stack": 1, "tags": ["Gear"]},
	"bell": {"name": "Service bell", "stack": 1, "tags": ["Gear"]},
	"hoe": {"name": "Hoe", "many": "hoes", "tags": ["Farming", "Gear"]},
	"watering_can": {"name": "Watering can", "many": "watering cans", "tags": ["Farming", "Gear"]},
	"small_pack": {"name": "Small backpack", "stack": 1, "slots": 8, "tags": ["Gear"]},
	"day_pack": {"name": "Day pack", "stack": 1, "slots": 12, "tags": ["Gear"]},
	"hiking_pack": {"name": "Hiking pack", "stack": 1, "slots": 16, "tags": ["Gear"]},
	"radish_seeds": {"name": "Radish seeds", "tags": ["Farming"]},
	"lettuce_seeds": {"name": "Lettuce seeds", "tags": ["Farming"]},
	"tomato_seeds": {"name": "Tomato seeds", "tags": ["Farming"]},
	"strawberry_runners": {"name": "Strawberry runners", "tags": ["Farming"]},
	"pumpkin_seeds": {"name": "Pumpkin seeds", "tags": ["Farming"]},
	"pineapple_tops": {"name": "Pineapple tops", "tags": ["Farming"]},
	"radishes": {"name": "Radishes", "one": "radish", "on_sign": "Radishes", "price": 5, "tags": ["Produce", "Food"]},
	"lettuces": {"name": "Lettuces", "on_sign": "Lettuces", "price": 10, "bulk": 2, "tags": ["Produce", "Food"]},
	"tomatoes": {"name": "Tomatoes", "one": "tomato", "on_sign": "Tomatoes", "price": 5, "tags": ["Produce", "Food"]},
	"strawberries": {"name": "Strawberries", "one": "strawberry", "on_sign": "Strawberries", "price": 4, "tags": ["Produce", "Food"]},
	"pumpkins": {"name": "Pumpkins", "on_sign": "Pumpkins", "price": 15, "bulk": 3, "tags": ["Produce", "Food"]},
	"pineapples": {"name": "Pineapples", "on_sign": "Pineapples", "price": 20, "bulk": 3, "tags": ["Produce", "Food"]},
	"loaves": {"name": "Loaves of bread", "one": "loaf of bread", "tags": ["Food"]},
	"wraps": {"name": "Packs of wraps", "one": "pack of wraps", "tags": ["Food"]},
	"garden_salad": {"name": "Garden salads", "one": "garden salad", "price": 8, "tags": ["Meal"]},
	"salad_sandwich": {"name": "Salad sandwiches", "one": "salad sandwich", "price": 7, "tags": ["Meal"]},
	"pumpkin_wrap": {"name": "Pumpkin and tomato wraps", "one": "pumpkin and tomato wrap", "price": 8, "tags": ["Meal"]},
	"fruit_cup": {"name": "Fruit cups", "one": "fruit cup", "price": 9, "tags": ["Meal"]},
	"potatoes": {"name": "Potatoes", "one": "potato", "on_sign": "Potatoes", "price": 3, "tags": ["Produce", "Food"]},
	"seed_potatoes": {"name": "Seed potatoes", "one": "seed potato", "tags": ["Farming"]},
	"cut_chips": {"name": "Cut chips", "one": "portion of cut chips", "many": "portions of cut chips", "tags": ["Food"]},
	"wings": {"name": "Raw chicken wings", "one": "serve of raw wings", "many": "serves of raw wings", "tags": ["Food"]},
	"hot_chips": {"name": "Hot chips", "one": "bag of hot chips", "many": "bags of hot chips", "price": 6, "tags": ["Meal"]},
	"chicken_wings": {"name": "Chicken wings", "one": "box of chicken wings", "many": "boxes of chicken wings", "price": 8, "tags": ["Meal"]},
	"burnt_food": {"name": "Burnt food", "tags": ["Waste"]},
	"fryer": {"name": "Deep fryer", "stack": 1, "tags": ["Gear"]},
	"hotbox": {"name": "Hotbox", "stack": 1, "tags": ["Gear"]},
	"rotten_food": {"name": "Rotten food", "tags": ["Waste"]},
}
const GATHERED := ["wood", "sticks", "stone", "gravel", "grass", "flowers"]
const PRODUCE := ["radishes", "lettuces", "tomatoes", "strawberries", "pumpkins", "pineapples", "potatoes"]
# What can go on the sign.
const GOODS := GATHERED + PRODUCE
const SEEDS := ["radish_seeds", "lettuce_seeds", "tomato_seeds", "strawberry_runners", "pumpkin_seeds", "pineapple_tops", "seed_potatoes"]
# What can go in storage.
const STORABLE := GOODS + ["planks", "bricks", "glass", "wireless", "bell", HOE, WATERING_CAN, "flashlight"] + SEEDS + ["loaves", "wraps", "cut_chips", "wings", "rotten_food", "burnt_food", "fryer", "hotbox"] + PACKS

# What grows from what, in how many days, and how many come off each. again is how many days until there are more on the same
# plant, and times is how often that happens in all. Each tile earns about $2 a day, and a little more for the slowest to start.
const CROPS := {
	"radishes": {"seed": "radish_seeds", "days": 2, "gives": 1},
	"lettuces": {"seed": "lettuce_seeds", "days": 3, "gives": 1},
	"tomatoes": {"seed": "tomato_seeds", "days": 4, "gives": 3},
	"strawberries": {"seed": "strawberry_runners", "days": 4, "gives": 2, "again": 2, "times": 4},
	"pumpkins": {"seed": "pumpkin_seeds", "days": 6, "gives": 1},
	"pineapples": {"seed": "pineapple_tops", "days": 8, "gives": 1},
	"potatoes": {"seed": "seed_potatoes", "days": 5, "gives": 4},
}

# What can be made, from what, and how long each lot takes. The rest need a workbench. None of them is worth more on the sign
# than what went into it.
const RECIPES := {
	"sticks": {"takes": {"wood": 1}, "gives": 2, "seconds": 1.0, "by_hand": true},
	"gravel": {"takes": {"stone": 2}, "gives": 3, "seconds": 2.0, "by_hand": true},
	"planks": {"takes": {"wood": 1}, "gives": 2, "seconds": 1.5},
	"bricks": {"takes": {"stone": 1}, "gives": 3, "seconds": 2.0},
	"wood": {"takes": {"planks": 2}, "gives": 1, "seconds": 1.0},
	"hoe": {"takes": {"wood": 2, "stone": 1}, "gives": 1, "seconds": 3.0},
	"watering_can": {"takes": {"planks": 2, "stone": 1}, "gives": 1, "seconds": 3.0},
	"flashlight": {"takes": {"glass": 1, "sticks": 2}, "gives": 1, "seconds": 3.0},
}
# What can go in the Off hand. Plates go there too, but they're carried, not dragged.
const OFF_HAND := ["flashlight"]

# tools are the ones that work on it, best first. The first of what it gives is what it's for. leaves is what's still there once it's down, and that has to go too
# before anything's built there. is_solid keeps travellers and staff off its whole tile. People only bump into its body:
# anywhere within round of its foot, or of a line long through it. Rocks lie to one side, at a spot for each shape. A bush slows them to slows of their speed
# instead. See WildBody.
const WILD := {
	"gum": {"name": "Gum tree", "tools": [AXE], "hits": 6, "gives": {"wood": 3, "sticks": 1}, "is_solid": true, "leaves": "gum_stump",
		"body": {"round": 0.16}},
	"gum_stump": {"name": "Stump", "tools": [AXE], "hits": 2, "gives": {"wood": 1}, "is_solid": true, "body": {"round": 0.24}},
	"wattle": {"name": "Wattle", "tools": [AXE], "hits": 3, "gives": {"wood": 1, "sticks": 2}, "is_solid": true, "leaves": "wattle_stump",
		"body": {"round": 0.1}},
	"wattle_stump": {"name": "Stump", "tools": [AXE], "hits": 2, "gives": {"wood": 1}, "is_solid": true, "body": {"round": 0.15}},
	"sapling": {"name": "Sapling", "tools": [AXE, SCYTHE], "hits": 1, "gives": {"sticks": 1}, "is_solid": false},
	"log": {"name": "Fallen log", "tools": [AXE], "hits": 4, "gives": {"wood": 3}, "is_solid": true, "body": {"round": 0.2, "long": 0.6}},
	"bush": {"name": "Bush", "tools": [AXE, SCYTHE], "hits": 2, "gives": {"sticks": 2}, "is_solid": true, "slows": 0.5},
	"grass": {"name": "Long grass", "tools": [SCYTHE], "hits": 1, "gives": {"grass": 1}, "is_solid": false},
	"weeds": {"name": "Weeds", "tools": [SCYTHE], "hits": 1, "gives": {"grass": 1}, "is_solid": false},
	"flowers": {"name": "Wildflowers", "tools": [SCYTHE], "hits": 1, "gives": {"flowers": 1}, "is_solid": false},
	"rock": {"name": "Rocks", "tools": [PICKAXE], "hits": 3, "gives": {"gravel": 2}, "is_solid": true, "body": {"round": 0.21, "long": 0.28,
		"at": [Vector2(-0.2, 0.04), Vector2(0.05, 0.05), Vector2(-0.05, 0.01)]}},
	"boulder": {"name": "Boulder", "tools": [PICKAXE], "hits": 8, "gives": {"stone": 3, "gravel": 2}, "is_solid": true, "body": {"round": 0.42,
		"at": [Vector2(-0.04, -0.02), Vector2(-0.04, -0.02), Vector2(-0.04, -0.02)]}},
}

# Wild plants low and soft enough to build on: they're flattened under what goes down, and nothing's given for them.
const TRAMPLED := ["grass", "weeds", "flowers"]

# Who can use something from a side of it. Anyone includes customers, and us is whoever works here.
const ANYONE := "anyone"
const US := "us"
# Going round with the clock from the front, as it stands before it's turned.
const SIDES := ["front", "right", "back", "left"]

# Any more than this and it says how many.
const MOST_NAMED := 3
const CATEGORIES := ["Storage", "Selling", "Kitchen", "Sleeping", "Making", "Garden", "Ground", "Fences", "Comforts", "Parking"]
# is_stockpile is for a lot of one thing, which belongs to the building beside it. size is across and deep, before turning. hits is how much hammering it takes. slots and only are for storage.
# is_loose is for goods on the ground: nobody builds it, it's gone once it's empty, and drivers leave it alone.
const BUILDS := {
	"pile": {"name": "Pile", "in": "", "cost": {}, "hits": 0, "size": Vector2i(1, 1), "slots": 1, "is_solid": false, "is_loose": true,
		"about": "One stack, on the ground."},
	"pallet": {"name": "Pallet", "in": "", "cost": {}, "hits": 0, "size": Vector2i(2, 1), "slots": 8, "is_loose": true, "only": [],
		"about": "Whatever the truck brought."},
	"crate": {"name": "Crate", "in": "Storage", "cost": {"wood": 6}, "hits": 3, "size": Vector2i(1, 1), "slots": 4,
		"about": "Four stacks of anything."},
	# The wood rack and the stone bay are retired, as stockpiles hold far more. Old wood racks become stick stockpiles where
	# there's room (see OldRacks), and the rest keep working, as old stone bays do.
	"wood_rack": {"name": "Wood rack", "in": "Storage", "cost": {"wood": 4, "sticks": 4}, "hits": 3, "size": Vector2i(2, 1), "slots": 4, "is_retired": true,
		"only": ["wood", "sticks"], "about": "Four stacks of wood or sticks."},
	"bay": {"name": "Stone bay", "in": "Storage", "cost": {"wood": 4, "stone": 2}, "hits": 3, "size": Vector2i(2, 1), "slots": 4, "sides": {"front": ANYONE}, "is_retired": true,
		"only": ["stone", "gravel"], "about": "Four stacks of stone or gravel."},
	"shelves": {"name": "Shelves", "in": "Storage", "cost": {"wood": 12, "sticks": 4}, "hits": 5, "size": Vector2i(2, 1), "slots": 8, "sides": {"front": ANYONE},
		"about": "Eight stacks of anything."},
	"wood_stockpile": {"name": "Wood stockpile", "in": "Storage", "cost": {"wood": 20}, "hits": 5, "size": Vector2i(3, 2), "slots": 30, "only": ["wood"], "is_stockpile": true,
		"about": "600 wood, for the building beside it and anything near."},
	"sticks_stockpile": {"name": "Stick stockpile", "in": "Storage", "cost": {"wood": 20}, "hits": 5, "size": Vector2i(3, 2), "slots": 30, "only": ["sticks"], "is_stockpile": true,
		"about": "600 sticks, tied in bundles, for the building beside it and anything near."},
	"planks_stockpile": {"name": "Plank stockpile", "in": "Storage", "cost": {"wood": 20}, "hits": 5, "size": Vector2i(3, 2), "slots": 30, "only": ["planks"], "is_stockpile": true,
		"about": "600 planks, for the building beside it and anything near."},
	"stone_stockpile": {"name": "Stone stockpile", "in": "Storage", "cost": {"wood": 20}, "hits": 5, "size": Vector2i(3, 2), "slots": 30, "only": ["stone"], "is_stockpile": true,
		"about": "600 stone, for the building beside it and anything near."},
	"bricks_stockpile": {"name": "Brick stockpile", "in": "Storage", "cost": {"wood": 20}, "hits": 5, "size": Vector2i(3, 2), "slots": 30, "only": ["bricks"], "is_stockpile": true,
		"about": "600 bricks, for the building beside it and anything near."},
	"gravel_stockpile": {"name": "Gravel stockpile", "in": "Storage", "cost": {"wood": 20}, "hits": 5, "size": Vector2i(3, 2), "slots": 30, "only": ["gravel"], "is_stockpile": true,
		"about": "600 gravel, for the building beside it and anything near."},
	"grass_stockpile": {"name": "Hay stockpile", "in": "Storage", "cost": {"wood": 20}, "hits": 5, "size": Vector2i(3, 2), "slots": 30, "only": ["grass"], "is_stockpile": true,
		"about": "600 grass, baled, for the building beside it and anything near."},
	"sign": {"name": "Road sign", "in": "Selling", "cost": {"wood": 5, "sticks": 2}, "hits": 4, "size": Vector2i(2, 1), "by_road": true,
		"about": "Goes beside the highway, so drivers stop."},
	"prep_table": {"name": "Prep table", "in": "Kitchen", "cost": {"planks": 6, "wood": 2}, "hits": 3, "size": Vector2i(2, 1), "foot": Vector2(1.8, 0.7),
		"about": "Make salads, sandwiches, wraps and fruit cups from what you grow. Stand at it while it's made."},
	"fridge": {"name": "Fridge", "in": "Kitchen", "cost": {"planks": 8, "glass": 1}, "hits": 4, "size": Vector2i(2, 1), "slots": 8, "only": Dishes.COLD + PRODUCE + ["loaves", "wraps", "cut_chips", "wings"],
		"about": "Keeps food cold, so it lasts longer, and what's made till tomorrow night."},
	# Ordered from Hillcrest and set down from your hands, never built: the build tray shows them greyed.
	"fryer": {"name": "Deep fryer", "in": "Kitchen", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.7, 0.6), "item": "fryer", "is_ordered": true,
		"about": "One basket of hot chips or wings, 1 to 4 at a time. Click it to put food in, lower, shake and lift."},
	"hotbox": {"name": "Hotbox", "in": "Kitchen", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.8, 0.6), "slots": 8, "only": Dishes.HOT, "item": "hotbox", "is_ordered": true,
		"about": "Keeps hot chips and wings hot for about 10 hours. A fryer beside it tips its batch straight in."},
	"bin": {"name": "Wheelie bin", "in": "Kitchen", "cost": {"planks": 3}, "hits": 2, "size": Vector2i(1, 1), "foot": Vector2(0.6, 0.6),
		"about": "Rotten food goes in here, and it's gone."},
	"counter": {"name": "Counter", "in": "Kitchen", "cost": {"planks": 4}, "hits": 2, "size": Vector2i(1, 1), "foot": Vector2(0.9, 0.6),
		"about": "Customers queue at the front. Stand behind it to serve."},
	# Anywhere a radio goes, and it makes that somewhere to serve from. Taking it down gives the bell back.
	"bell": {"name": "Service bell", "in": "Kitchen", "cost": {"planks": 2}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.3, 0.3), "item": "bell",
		"about": "Makes anywhere a counter. Customers queue at the front."},
	"help_wanted": {"name": "Help Wanted sign", "in": "Kitchen", "cost": {"wood": 2, "planks": 1}, "hits": 2, "size": Vector2i(1, 1), "foot": Vector2(0.5, 0.3),
		"about": "Now and then someone who stops asks for work. Click it to see who works here, each job and the hours."},
	"menu_board": {"name": "Menu board", "in": "Kitchen", "cost": {"wood": 2, "planks": 2}, "hits": 2, "size": Vector2i(1, 1), "foot": Vector2(0.5, 0.3),
		"about": "Decoration for now. What's sold is chosen in Business."},
	"swag": {"name": "Swag", "in": "Sleeping", "cost": {"grass": 8, "sticks": 2}, "hits": 2, "size": Vector2i(1, 2), "is_solid": false, "is_bed": true, "sore_until": Day.SORE_AFTER_SWAG,
		"about": "A bedroll for one. Better than the ground."},
	"bed": {"name": "Bed", "in": "Sleeping", "cost": {"wood": 8, "grass": 12}, "hits": 4, "size": Vector2i(1, 2), "is_bed": true,
		"about": "A proper bed for one. Never a sore back."},
	"workbench": {"name": "Workbench", "in": "Making", "cost": {"wood": 10, "stone": 2}, "hits": 4, "size": Vector2i(2, 1), "makes": true,
		"about": "Makes planks and bricks, for real buildings."},
	"gravel_path": {"name": "Gravel path", "in": "Ground", "cost": {"gravel": 1}, "hits": 0, "size": Vector2i(1, 1), "is_solid": false,
		"about": "Joins up with any path and the roadside."},
	"stone_path": {"name": "Stone path", "in": "Ground", "cost": {"stone": 1}, "hits": 0, "size": Vector2i(1, 1), "is_solid": false,
		"about": "Flat stones. Joins up with any path."},
	"deck": {"name": "Boardwalk", "in": "Ground", "cost": {"wood": 1}, "hits": 0, "size": Vector2i(1, 1), "is_solid": false,
		"about": "Boards. Joins up with any path."},
	"fence": {"name": "Rail fence", "in": "Fences", "cost": {"sticks": 2}, "hits": 1, "size": Vector2i(1, 1),
		"about": "Two rails. Joins up with itself."},
	"wall": {"name": "Low stone wall", "in": "Fences", "cost": {"stone": 1, "gravel": 1}, "hits": 2, "size": Vector2i(1, 1),
		"about": "Low and solid. Joins up with itself."},
	"campfire": {"name": "Campfire", "in": "Comforts", "cost": {"stone": 3, "wood": 3}, "hits": 2, "size": Vector2i(1, 1),
		"foot": Vector2(0.8, 0.8),
		"about": "Burns from dusk until morning."},
	"lantern": {"name": "Lantern post", "in": "Comforts", "cost": {"wood": 2, "grass": 2}, "hits": 2, "size": Vector2i(1, 1),
		# Only the post's in the way. The lamp hangs out over whoever's walking past.
		"foot": Vector2(0.14, 0.14),
		"about": "Lights up after dark."},
	"bench": {"name": "Park bench", "in": "Comforts", "cost": {"wood": 3}, "hits": 2, "size": Vector2i(2, 1), "foot": Vector2(1.8, 0.56), "seats": [-0.44, 0.44], "has_back": true,
		"about": "Somewhere to look at the road from."},
	"log_bench": {"name": "Log bench", "in": "Comforts", "cost": {"wood": 2}, "hits": 2, "size": Vector2i(2, 1), "foot": Vector2(1.8, 0.48), "seats": [-0.44, 0.44],
		"about": "Half a log, for around a fire. Room for two."},
	"stump": {"name": "Stump seat", "in": "Comforts", "cost": {"wood": 1}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.5, 0.5), "seats": [0.0],
		"about": "Pull one up to the fire."},
	"planter": {"name": "Flower box", "in": "Comforts", "cost": {"wood": 2, "flowers": 4}, "hits": 2, "size": Vector2i(1, 1),
		"foot": Vector2(0.9, 0.6),
		"about": "Your own wildflowers, kept."},
	"bbq": {"name": "Barbecue", "in": "Comforts", "cost": {"bricks": 6, "planks": 2}, "hits": 3, "size": Vector2i(1, 1),
		"foot": Vector2(0.86, 0.6),
		"about": "Brick, with a hotplate. Visitors cook on it."},
	"birdbath": {"name": "Birdbath", "in": "Comforts", "cost": {"stone": 3}, "hits": 2, "size": Vector2i(1, 1),
		"foot": Vector2(0.5, 0.5),
		"about": "Water for the birds. They come in the morning."},
	# item is what it is in someone's hands: taking it down gives that one back, and it can be set down from there without building.
	"wireless": {"name": "Radio", "in": "Comforts", "cost": {"planks": 4, "glass": 1}, "hits": 2, "size": Vector2i(1, 1), "foot": Vector2(0.5, 0.5), "item": "wireless",
		"about": "Plays the stations on the dial. Click it to tune in."},
	"donation_box": {"name": "Donation box", "in": "Comforts", "cost": {"wood": 4}, "hits": 2, "size": Vector2i(1, 1),
		"foot": Vector2(0.36, 0.36),
		"about": "Visitors who liked the stop leave a few coins. Click it to empty it."},
	"honesty_box": {"name": "Honesty box", "in": "Selling", "cost": {"wood": 4}, "hits": 2, "size": Vector2i(1, 1),
		"foot": Vector2(0.36, 0.36),
		"about": "Drivers pay here when nobody's serving. Click it to empty it."},
	# Two on each side, facing the table. across is how far each seat is from the middle, turned which way it faces.
	"picnic_table": {"name": "Picnic table", "in": "Comforts", "cost": {"wood": 6}, "hits": 3, "size": Vector2i(2, 2), "foot": Vector2(1.8, 0.8),
		"seats": [-0.45, 0.45, -0.45, 0.45], "across": [0.62, 0.62, -0.62, -0.62], "turned": [false, false, true, true], "has_back": true,
		"about": "Seats four, two on each side. The classic."},
	"pond": {"name": "Pond", "in": "Comforts", "cost": {"stone": 4, "gravel": 4}, "hits": 3, "size": Vector2i(2, 2), "foot": Vector2(1.7, 1.7),
		"about": "Reeds, and frogs at night."},
	# Strings of lights hang between wooden posts and walls. See Strings. A string isn't a build: it's in nobody's way.
	"light_post": {"name": "Wooden post", "in": "Comforts", "cost": {"wood": 1}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.12, 0.12),
		"about": "Hang string lights between posts. Each holds 4 strings."},
	"string_lights": {"name": "String lights", "in": "Comforts", "cost": {"grass": 2}, "hits": 0, "size": Vector2i(1, 1), "is_string": true,
		"about": "Click a post or a wall, then the next. Ctrl keeps the same start."},
	"christmas_lights": {"name": "Christmas lights", "in": "Comforts", "cost": {"grass": 2, "glass": 1}, "hits": 0, "size": Vector2i(1, 1), "is_string": true,
		"about": "Coloured bulbs that twinkle. Hang them like string lights."},
	# Car parks: driveway you lay, tile by tile, and car spaces on it. See Parking and LaneMap.
	"driveway": {"name": "Driveway", "in": "Parking", "cost": {"gravel": 1}, "hits": 0, "size": Vector2i(1, 1), "is_solid": false,
		"about": "Where cars drive. Lay it across the roadside for a way in. Shift drags a line, Ctrl and Shift a rectangle."},
	"car_space": {"name": "Car space", "in": "Parking", "cost": {"gravel": 2}, "hits": 0, "size": Vector2i(2, 4), "is_solid": false,
		"about": "One car or ute. Goes on driveway, its open end facing a lane."},
	# Where drivers park. See Parking. size is across and deep, so turned a quarter they run along the road. The parking bay
	# is retired: the build menu doesn't offer it, but old ones keep working.
	"parking_bay": {"name": "Parking bay", "in": "Parking", "cost": {"gravel": 6}, "hits": 0, "size": Vector2i(2, 7), "is_solid": false, "is_retired": true,
		"about": "One car, ute or delivery truck. Goes beside the road."},
	"long_bay": {"name": "Long bay", "in": "Parking", "cost": {"gravel": 12}, "hits": 0, "size": Vector2i(2, 12), "is_solid": false,
		"about": "Room for a caravan or a semi. Goes beside the road."},
	# Watering. See Water. A tank that's is_gift came with the land. Taking it down gives back what one costs, like any other.
	"tank": {"name": "Rainwater tank", "in": "Garden", "cost": {"planks": 10, "bricks": 4}, "hits": 5, "size": Vector2i(2, 2),
		"about": "Holds water for 100 tiles. Rain off a roof beside it fills it. Fill a watering can here."},
	"sprinkler": {"name": "Sprinkler", "in": "Garden", "cost": {"planks": 2, "stone": 2}, "hits": 2, "size": Vector2i(1, 1), "is_solid": false,
		"about": "Waters 12 tiles around it each morning, from a tank within 8 tiles."},
}

# What buildings are made of. Floors go on tiles and the rest on the edges of one. stops means nobody gets through it.
const PIECES := {
	"timber_floor": {"name": "Timber floor", "cost": {"planks": 1}, "is_floor": true, "stops": false,
		"about": "Boards to build on. Goes on clear land."},
	"stone_floor": {"name": "Stone floor", "cost": {"bricks": 1}, "is_floor": true, "stops": false,
		"about": "Paving to build on. Goes on clear land."},
	"timber_wall": {"name": "Timber wall", "cost": {"planks": 2}, "is_floor": false, "stops": true,
		"about": "Weatherboards, on any edge of a floor."},
	"stone_wall": {"name": "Stone wall", "cost": {"bricks": 2}, "is_floor": false, "stops": true,
		"about": "Solid, on any edge of a floor."},
	"timber_window": {"name": "Timber window", "cost": {"planks": 2}, "is_floor": false, "stops": true,
		"about": "A gap over a ledge. Ones side by side join up."},
	"stone_window": {"name": "Stone window", "cost": {"bricks": 2}, "is_floor": false, "stops": true,
		"about": "A gap over a ledge. Ones side by side join up."},
	"timber_glass_window": {"name": "Timber glass window", "cost": {"planks": 2, "glass": 1}, "is_floor": false, "stops": true,
		"about": "Lets the sun in. Order glass on your phone."},
	"stone_glass_window": {"name": "Stone glass window", "cost": {"bricks": 2, "glass": 1}, "is_floor": false, "stops": true,
		"about": "Lets the sun in. Order glass on your phone."},
	"serving_window": {"name": "Serving window", "cost": {"planks": 3}, "is_floor": false, "stops": true,
		"about": "A hatch to serve food through. Put a counter just inside it facing out, or a bell on its ledge."},
	"door": {"name": "Door", "cost": {"planks": 3}, "is_floor": false, "stops": false,
		"about": "Opens by itself, or click to keep it open."},
}


# "2 planks", or "1 more plank" with "more " between. A tool's name is for one, so many says what more than one are.
static func some(item: String, many: int, between := "") -> String:
	var words: String = ITEMS[item].name.to_lower()
	return "%d %s%s" % [many, between, ITEMS[item].get("one", words.trim_suffix("s")) if many == 1 and item != "grass" else ITEMS[item].get("many", words)]


# "Koda", "Koda and Sam" or "Koda, Sam, Jo and 2 more".
static func names(list: Array) -> String:
	if list.size() > MOST_NAMED:
		return "%s and %d more" % [", ".join(list.slice(0, MOST_NAMED)), list.size() - MOST_NAMED]
	return list[0] if list.size() == 1 else "%s and %s" % [", ".join(list.slice(0, -1)), list[-1]]


static func is_a_tool(item: String) -> bool:
	return item in TOOLS or item == HOE or item == WATERING_CAN


static func is_solid_build(what: String) -> bool:
	return BUILDS[what].get("is_solid", true)


static func is_loose(what: String) -> bool:
	return BUILDS[what].get("is_loose", false)


# Loose goods that are all picked up at once. A pallet's loose too, but it has to be opened.
static func is_pile(what: String) -> bool:
	return what == "pile"


static func is_stockpile(what: String) -> bool:
	return BUILDS[what].get("is_stockpile", false)


# Whether it's a stockpile of something that goes on the sign.
static func sells_from(what: String) -> bool:
	return is_stockpile(what) and BUILDS[what].only[0] in GOODS


# Things that look different from the front, so it matters which way they're turned. The rest look much the same any way round,
# or face whatever's near, like a log bench round a fire. A counter's queue already shows its front.
const FACES := ["sign", "fridge", "help_wanted", "menu_board", "workbench", "bed", "swag", "bench", "bbq", "donation_box", "bin", "honesty_box", "lantern", "car_space", "fryer", "hotbox"]


static func has_front(what: String) -> bool:
	return what in FACES


# Whether it can go anywhere, at any angle, instead of lined up with the tiles. foot is the room it really takes up. Counters
# and bells can, so where their customers stand is worked out from their middle (Dishes.queue_spots).

static func can_go_anywhere(what: String) -> bool:
	return BUILDS[what].has("foot")


# Whether two things can be on the same tile: a path, and whatever's on it. Parking only shares with itself: a car space on
# driveway.
static func can_share(one: String, other: String) -> bool:
	if one == "driveway" and other == "car_space" or one == "car_space" and other == "driveway":
		return true
	# Cars drive over parking, so nothing else goes on it, not even a path.
	if BUILDS[one].in == "Parking" or BUILDS[other].in == "Parking":
		return false
	return (BUILDS[one].in == "Ground") != (BUILDS[other].in == "Ground")


# {side: who} for every side it's used from, or {} for what nobody uses. Customers leave storage in the back store alone, so
# is_back makes storage only ours. Anything that doesn't say is used from all the way round.
static func sides_of(build: Dictionary, is_back := false) -> Dictionary:
	var kind: Dictionary = BUILDS[build.what]
	var who := ANYONE if kind.has("slots") else US if kind.has("makes") or kind.has("is_bed") or build.what == "sign" else ""
	if who == "" or is_loose(build.what):
		return {}
	var out: Dictionary = kind.get("sides", {}).duplicate()
	if out.is_empty():
		for side in SIDES:
			out[side] = who
	if is_back and kind.has("slots"):
		for side in out:
			out[side] = US
	return out


# What the build menu offers. Retired builds still work where they're built.
static func builds_in(category: String) -> Array:
	return BUILDS.keys().filter(func(what): return BUILDS[what].in == category and not is_retired(what))


# Bought from Hillcrest and set down from your hands: the tray shows it, but it can't be built or planned.
static func is_ordered(what: String) -> bool:
	return BUILDS[what].get("is_ordered", false)


static func is_retired(what: String) -> bool:
	return BUILDS[what].get("is_retired", false)


# What lies flat on the ground, so what stands on it is picked first.
static func lies_flat(what: String) -> bool:
	return BUILDS[what].in == "Ground" or what == "driveway"
