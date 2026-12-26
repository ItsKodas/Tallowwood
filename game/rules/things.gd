class_name Things
extends RefCounted

# What everything is: goods, tools, what grows on the land, and what can be built. Names in here are never changed once
# a save could have them.

const AXE := "axe"
const PICKAXE := "pickaxe"
const SCYTHE := "scythe"
# Everyone starts with these, and they've copper heads. What they're called in here never changes, so old saves' tools are copper too.
const TOOLS := [AXE, PICKAXE, SCYTHE]
# {the bronze one: which of those it is}. Ask kind_of() for anything that goes by what a tool does and not what it's made of.
const BRONZE := {"bronze_axe": AXE, "bronze_pickaxe": PICKAXE, "bronze_scythe": SCYTHE}
# The same with the iron ones too.
const BETTER := {"bronze_axe": AXE, "bronze_pickaxe": PICKAXE, "bronze_scythe": SCYTHE, "iron_pickaxe": PICKAXE}
# How much a scythe takes in one swing: this many tiles, all within this far of the one it's aimed at.
const SWEEPS := {"many": 5, "within": 1.6}
const BRONZE_SWEEPS := {"many": 9, "within": 2.3}
# Everyone gets one of these and a can as well, and more are made at an anvil, so they can be put away.
const HOE := "hoe"
# Waters crops. The water's kept with whoever's holding it, not in the can. See Watering.
const WATERING_CAN := "watering_can"
const COPPER_CAN := "copper_can"
# Its water's kept with whoever has it too, as sips. See Water.BOTTLE_HOLDS.
const BOTTLE := "water_bottle"
# Either does for watering. Water.can_holds says how much each carries.
const CANS := [WATERING_CAN, COPPER_CAN]
# What scrap, the furnace and the mine give. None has a price or is a good, so drivers, the road sign, the phone and the town never
# deal in it, and it never counts as made (NOT_MADE).
const METAL := ["copper_bits", "copper_bars", "copper_sheets", "copper_ore", "tin_bits", "iron_ore", "iron_bits", "iron_bars"]
# What burns in a furnace or a forge, besides wood. Coal's from the mine and charcoal's from gum wood. Never sold either.
const FUEL := ["charcoal", "coal"]
# What Bert's moulds and the furnace make bronze and iron tools with, as in Bronze. Never sold either.
const MOULDS := ["pickaxe_mould", "axe_mould", "scythe_mould", "iron_pickaxe_mould"]
const ROUGH := ["rough_pickaxe", "rough_axe", "rough_scythe", "rough_iron_pickaxe"]
# What the Making deeds leave out, as Metal has deeds of its own.
const NOT_MADE := METAL + FUEL + [COPPER_CAN, HOE, WATERING_CAN] + MOULDS + ROUGH
# Everyone has one. It has a place of its own, so it's never in a hotbar or storage.
const HAMMER := "hammer"
const STACK := 20
const BAR := 9
# What you can wear on your back, smallest first. Everyone starts with the first. slots is how many it holds.
const PACKS := ["small_pack", "day_pack", "hiking_pack"]
const STARTING_PACK := "small_pack"

# tags are what storage can be set up to take. See Storing. on_sign is what the highway reads. price is for one. one is what a single one's called, where leaving off the s won't do.
# bulk is how many times fewer of them anyone buys at once.
const _ITEMS := {
	"axe": {"name": "Copper axe", "many": "copper axes"},
	"pickaxe": {"name": "Copper pickaxe", "many": "copper pickaxes"},
	"scythe": {"name": "Copper scythe", "many": "copper scythes"},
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
	"water_bottle": {"name": "Water bottle", "many": "water bottles", "stack": 1, "tags": ["Gear"]},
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
	"loaves": {"name": "Loaves of bread", "one": "loaf of bread", "on_sign": "Fresh bread", "price": 3, "tags": ["Food"]},
	"wraps": {"name": "Packs of wraps", "one": "pack of wraps", "tags": ["Food"]},
	"garden_salad": {"name": "Garden salads", "one": "garden salad", "price": 8, "tags": ["Meal"]},
	"salad_sandwich": {"name": "Salad sandwiches", "one": "salad sandwich", "price": 7, "tags": ["Meal"]},
	"pumpkin_wrap": {"name": "Pumpkin and tomato wraps", "one": "pumpkin and tomato wrap", "price": 8, "tags": ["Meal"]},
	"fruit_cup": {"name": "Fruit cups", "one": "fruit cup", "price": 9, "tags": ["Meal"]},
	# From town (see TownStock). They have no price here, so they're never sold, and each is a build of the same id.
	"neon_open": {"name": "Neon OPEN sign", "stack": 1, "tags": ["Town"]},
	"neon_leaf": {"name": "Neon gum leaf", "stack": 1, "tags": ["Town"]},
	"neon_kookaburra": {"name": "Neon kookaburra", "stack": 1, "tags": ["Town"]},
	"neon_star": {"name": "Neon star", "stack": 1, "tags": ["Town"]},
	"neon_arrow": {"name": "Neon road arrow", "stack": 1, "tags": ["Town"]},
	"board_welcome": {"name": "WELCOME board", "stack": 1, "tags": ["Town"]},
	"board_drive_safe": {"name": "DRIVE SAFE board", "stack": 1, "tags": ["Town"]},
	"board_roos": {"name": "MIND THE ROOS board", "stack": 1, "tags": ["Town"]},
	"valve_radio": {"name": "Valve radio", "stack": 1, "tags": ["Town"]},
	"camp_chair": {"name": "Camp chair", "stack": 1, "tags": ["Town"]},
	"bunting": {"name": "Bunting flags", "stack": 1, "tags": ["Town"]},
	"canvas_awning": {"name": "Canvas awning", "stack": 1, "tags": ["Town"]},
	"pot_fern": {"name": "Potted fern", "stack": 1, "tags": ["Town"]},
	"pot_frangipani": {"name": "Potted frangipani", "stack": 1, "tags": ["Town"]},
	"find_bowser": {"name": "Old bowser", "stack": 1, "tags": ["Town"]},
	"find_enamel_sign": {"name": "Enamel SERVICE sign", "stack": 1, "tags": ["Town"]},
	"find_mile_post": {"name": "Old mile post", "stack": 1, "tags": ["Town"]},
	"find_bus_bench": {"name": "Bus-stop bench", "stack": 1, "tags": ["Town"]},
	"find_drum_planter": {"name": "Oil-drum planter", "stack": 1, "tags": ["Town"]},
	"find_kero_lamp": {"name": "Kerosene lamp", "stack": 1, "tags": ["Town"]},
	"find_rail_lamp": {"name": "Railway lamp", "stack": 1, "tags": ["Town"]},
	"find_tractor_seat": {"name": "Tractor-seat stool", "stack": 1, "tags": ["Town"]},
	"find_cream_can": {"name": "Cream can", "stack": 1, "tags": ["Town"]},
	"find_road_map": {"name": "Framed road map", "stack": 1, "tags": ["Town"]},
	"find_servo_clock": {"name": "Servo clock", "stack": 1, "tags": ["Town"]},
	"find_cooler": {"name": "Old tin cooler", "stack": 1, "tags": ["Town"]},
	"find_phone_box": {"name": "Old phone box", "stack": 1, "tags": ["Town"]},
	"find_truck_grille": {"name": "Old truck grille", "stack": 1, "tags": ["Town"]},
	"find_wagon_wheel": {"name": "Wagon wheel", "stack": 1, "tags": ["Town"]},
	"find_delivery_bike": {"name": "Delivery bike", "stack": 1, "tags": ["Town"]},
	"find_oil_rack": {"name": "Oil-tin rack", "stack": 1, "tags": ["Town"]},
	"find_water_bag": {"name": "Canvas water bag", "stack": 1, "tags": ["Town"]},
	"find_thermos": {"name": "Old thermos", "stack": 1, "tags": ["Town"]},
	"find_school_bell": {"name": "School bell", "stack": 1, "tags": ["Town"]},
	"old_milk_crate": {"name": "Milk crate", "stack": 1, "tags": ["Town"]},
	"old_enamel_jug": {"name": "Enamel jug", "stack": 1, "tags": ["Town"]},
	"old_kero_tin": {"name": "Kero tin", "stack": 1, "tags": ["Town"]},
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
	# Grown, milled at a hand mill and baked in an oven. None is worth more on the sign than the wheat that went into it.
	"wheat": {"name": "Wheat", "on_sign": "Wheat sheaves", "price": 3, "tags": ["Produce"]},
	"wheat_seeds": {"name": "Wheat seeds", "tags": ["Farming"]},
	"flour": {"name": "Flour", "one": "bag of flour", "many": "bags of flour", "on_sign": "Flour", "price": 6, "tags": ["Food"]},
	# Bought from Hollis's until there are cows, and made into dough at a prep table for pastries (see Pastries).
	"butter": {"name": "Butter", "one": "block of butter", "many": "blocks of butter", "tags": ["Food"]},
	"butter_dough": {"name": "Butter dough", "one": "ball of butter dough", "many": "balls of butter dough", "tags": ["Food"]},
	"plain_dough": {"name": "Plain dough", "one": "ball of plain dough", "many": "balls of plain dough", "tags": ["Food"]},
	# Bits come off scrap, bars out of a furnace, and the rest from a workbench.
	"copper_bits": {"name": "Copper bits", "tags": ["Building"]},
	"copper_bars": {"name": "Copper bars", "tags": ["Building"]},
	"copper_sheets": {"name": "Copper sheets", "tags": ["Building"]},
	"copper_can": {"name": "Copper watering can", "many": "copper watering cans", "stack": 1, "tags": ["Farming", "Gear"]},
	# From Hillcrest, only for the look of a kitchen.
	"crockery": {"name": "Crockery", "one": "stack of crockery", "many": "stacks of crockery", "stack": 1, "tags": ["Gear"]},
	"tea_towels": {"name": "Tea towels", "one": "rail of tea towels", "many": "rails of tea towels", "stack": 1, "tags": ["Gear"]},
	# Split out of the rock at the mine.
	"copper_ore": {"name": "Copper ore", "one": "lump of copper ore", "many": "lumps of copper ore", "tags": ["Building"]},
	# For the tunnels people dig: see Lanterns.
	"mine_lantern": {"name": "Mine lantern", "many": "mine lanterns", "tags": ["Gear"]},
	# Bert's ten later finds and five more ordinary pieces, from town as above.
	"find_roo_sign": {"name": "Old roo sign", "stack": 1, "tags": ["Town"]},
	"find_hand_pump": {"name": "Hand pump", "stack": 1, "tags": ["Town"]},
	"find_traffic_light": {"name": "Old traffic light", "stack": 1, "tags": ["Town"]},
	"find_post_box": {"name": "Old post box", "stack": 1, "tags": ["Town"]},
	"find_crossing_sign": {"name": "Old crossing sign", "stack": 1, "tags": ["Town"]},
	"find_lunch_tin": {"name": "Old lunch tin", "stack": 1, "tags": ["Town"]},
	"find_fruit_crate": {"name": "Old fruit crate", "stack": 1, "tags": ["Town"]},
	"find_suitcase": {"name": "Old suitcase", "stack": 1, "tags": ["Town"]},
	"find_tin_truck": {"name": "Tin toy truck", "stack": 1, "tags": ["Town"]},
	"find_typewriter": {"name": "Old typewriter", "stack": 1, "tags": ["Town"]},
	"old_teapot": {"name": "Old teapot", "stack": 1, "tags": ["Town"]},
	"old_hubcap": {"name": "Old hubcap", "stack": 1, "tags": ["Town"]},
	"old_cordial_bottle": {"name": "Cordial bottle", "stack": 1, "tags": ["Town"]},
	"old_fishing_reel": {"name": "Old fishing reel", "stack": 1, "tags": ["Town"]},
	"old_picture_frame": {"name": "Picture frame", "stack": 1, "tags": ["Town"]},
	# Thunder eggs out of the mine: see ThunderEggs. Nobody buys more than one: see Traffic._pick_up.
	"blue_egg_half": {"name": "Blue thunder egg halves", "one": "blue thunder egg half", "on_sign": "Thunder eggs", "price": 15, "bulk": 6, "tags": ["Stone"]},
	"honey_egg_half": {"name": "Honey thunder egg halves", "one": "honey thunder egg half", "on_sign": "Thunder eggs", "price": 15, "bulk": 6, "tags": ["Stone"]},
	"red_egg_half": {"name": "Red thunder egg halves", "one": "red thunder egg half", "on_sign": "Thunder eggs", "price": 15, "bulk": 6, "tags": ["Stone"]},
	"smoky_egg_half": {"name": "Smoky thunder egg halves", "one": "smoky thunder egg half", "on_sign": "Thunder eggs", "price": 15, "bulk": 6, "tags": ["Stone"]},
	"opal_egg_half": {"name": "Opal thunder egg halves", "one": "opal thunder egg half", "on_sign": "Thunder eggs", "price": 15, "bulk": 6, "tags": ["Stone"]},
	"blue_egg_pair": {"name": "Blue thunder egg pairs", "one": "blue thunder egg pair", "on_sign": "Thunder eggs", "price": 40, "bulk": 6, "tags": ["Stone"]},
	"honey_egg_pair": {"name": "Honey thunder egg pairs", "one": "honey thunder egg pair", "on_sign": "Thunder eggs", "price": 40, "bulk": 6, "tags": ["Stone"]},
	"red_egg_pair": {"name": "Red thunder egg pairs", "one": "red thunder egg pair", "on_sign": "Thunder eggs", "price": 40, "bulk": 6, "tags": ["Stone"]},
	"smoky_egg_pair": {"name": "Smoky thunder egg pairs", "one": "smoky thunder egg pair", "on_sign": "Thunder eggs", "price": 40, "bulk": 6, "tags": ["Stone"]},
	"opal_egg_pair": {"name": "Opal thunder egg pairs", "one": "opal thunder egg pair", "on_sign": "Thunder eggs", "price": 60, "bulk": 6, "tags": ["Stone"]},
	# Bronze: off scrap, from Bert's, out of a furnace, then off an anvil. See Bronze.
	"tin_bits": {"name": "Tin bits", "tags": ["Building"]},
	"pickaxe_mould": {"name": "Pickaxe mould", "many": "pickaxe moulds", "stack": 1, "tags": ["Gear"]},
	"axe_mould": {"name": "Axe mould", "many": "axe moulds", "stack": 1, "tags": ["Gear"]},
	"scythe_mould": {"name": "Scythe mould", "many": "scythe moulds", "stack": 1, "tags": ["Gear"]},
	"rough_pickaxe": {"name": "Rough bronze pickaxe", "many": "rough bronze pickaxes", "stack": 1, "tags": ["Gear"]},
	"rough_axe": {"name": "Rough bronze axe", "many": "rough bronze axes", "stack": 1, "tags": ["Gear"]},
	"rough_scythe": {"name": "Rough bronze scythe", "many": "rough bronze scythes", "stack": 1, "tags": ["Gear"]},
	"bronze_pickaxe": {"name": "Bronze pickaxe", "many": "bronze pickaxes"},
	"bronze_axe": {"name": "Bronze axe", "many": "bronze axes"},
	"bronze_scythe": {"name": "Bronze scythe", "many": "bronze scythes"},
	# Comes by the drum, and a drum does this many tiles of road: see Pages.PACKS.
	"asphalt": {"name": "Asphalt", "tags": ["Building"]},
	# Iron: from further into the mine, or off scrap once somebody's brought some home, and what the forge burns to work it. See Metals.
	"iron_ore": {"name": "Iron ore", "one": "lump of iron ore", "many": "lumps of iron ore", "tags": ["Building"]},
	"iron_bits": {"name": "Iron bits", "tags": ["Building"]},
	"iron_bars": {"name": "Iron bars", "tags": ["Building"]},
	"coal": {"name": "Coal", "one": "lump of coal", "many": "lumps of coal", "tags": ["Building"]},
	"charcoal": {"name": "Charcoal", "one": "lump of charcoal", "many": "lumps of charcoal", "tags": ["Building"]},
	"iron_pickaxe_mould": {"name": "Iron pickaxe mould", "many": "iron pickaxe moulds", "stack": 1, "tags": ["Gear"]},
	"rough_iron_pickaxe": {"name": "Rough iron pickaxe", "many": "rough iron pickaxes", "stack": 1, "tags": ["Gear"]},
	"iron_pickaxe": {"name": "Iron pickaxe", "many": "iron pickaxes"},
	"beetroot_seeds": {"name": "Beetroot seeds", "tags": ["Farming"]},
	"corn_seeds": {"name": "Sweet corn seeds", "tags": ["Farming"]},
	"sweet_potato_slips": {"name": "Sweet potato slips", "tags": ["Farming"]},
	"watermelon_seeds": {"name": "Watermelon seeds", "tags": ["Farming"]},
	"beetroot": {"name": "Beetroot", "one": "beetroot", "on_sign": "Beetroot", "price": 5, "tags": ["Produce", "Food"]},
	"sweet_corn": {"name": "Sweet corn", "one": "cob of corn", "many": "cobs of corn", "on_sign": "Sweet corn", "price": 4, "tags": ["Produce", "Food"]},
	"sweet_potatoes": {"name": "Sweet potatoes", "one": "sweet potato", "on_sign": "Sweet potatoes", "price": 4, "tags": ["Produce", "Food"]},
	"watermelons": {"name": "Watermelons", "on_sign": "Watermelons", "price": 18, "bulk": 3, "tags": ["Produce", "Food"]},
	"beetroot_salad": {"name": "Beetroot salads", "one": "beetroot salad", "price": 8, "tags": ["Meal"]},
	"corn_salad": {"name": "Corn salads", "one": "corn salad", "price": 8, "tags": ["Meal"]},
	"beetroot_sandwich": {"name": "Beetroot sandwiches", "one": "beetroot sandwich", "price": 7, "tags": ["Meal"]},
	"melon_cup": {"name": "Melon cups", "one": "melon cup", "price": 9, "tags": ["Meal"]},
	"cut_sweet_chips": {"name": "Cut sweet potato chips", "one": "portion of cut sweet potato chips", "many": "portions of cut sweet potato chips", "tags": ["Food"]},
	"sweet_chips": {"name": "Sweet potato chips", "one": "bag of sweet potato chips", "many": "bags of sweet potato chips", "price": 8, "tags": ["Meal"]},
	# For Christmas (see Christmas). Mince pies are baked from a tray, as pastries are, but they're a kind of their own.
	"fruit_mince": {"name": "Fruit mince", "one": "jar of fruit mince", "many": "jars of fruit mince", "tags": ["Food"]},
	"raw_mince_pies": {"name": "Unbaked mince pies", "one": "unbaked mince pie", "many": "unbaked mince pies", "tags": [Pastries.TAG]},
	"mince_pies": {"name": "Mince pies", "one": "mince pie", "on_sign": "Mince pies", "price": 8, "tags": ["Food", Pastries.TAG]},
	"christmas_tree": {"name": "Christmas tree", "stack": 1, "tags": ["Town"]},
	"wreath": {"name": "Gum leaf wreath", "stack": 1, "tags": ["Town"]},
	"tinsel": {"name": "Tinsel", "stack": 1, "tags": ["Town"]},
	"carved_kookaburra": {"name": "Carved kookaburra", "stack": 1, "tags": ["Town"]},
}
# Everything there is: the above, then every pastry, raw and baked, made from Pastries' tables the same on every PC. They go
# on the end, so nothing above moves: what someone holds is sent as its place in here.
static var ITEMS: Dictionary = _ITEMS.merged(Pastries.items())
const GATHERED := ["wood", "sticks", "stone", "gravel", "grass", "flowers"]
const _FIRST_PRODUCE := ["radishes", "lettuces", "tomatoes", "strawberries", "pumpkins", "pineapples", "potatoes"]
# These came with the seasons, so they go on the end of the lists below.
const _LATER_PRODUCE := ["beetroot", "sweet_corn", "sweet_potatoes", "watermelons"]
const _LATER_SEEDS := ["beetroot_seeds", "corn_seeds", "sweet_potato_slips", "watermelon_seeds"]
const PRODUCE := _FIRST_PRODUCE + _LATER_PRODUCE
# Grain and what's made from it, which keep without a fridge. Drivers want these as they do produce.
const PANTRY := ["wheat", "flour", "loaves"]
# What can go on the sign, and be sold anywhere. New ones go on the end, as a good's place in here is how it's sent: baked
# pastries came last until the seasons did.
const _GOODS := GATHERED + _FIRST_PRODUCE + PANTRY
static var GOODS: Array = _GOODS + ThunderEggs.items() + Pastries.baked_ids() + _LATER_PRODUCE + [Pastries.MINCE]
# The same as sets, for the checks that run per vehicle or per frame.
static var IS_GOOD: Dictionary = _set_of(GOODS)
const _FIRST_SEEDS := ["radish_seeds", "lettuce_seeds", "tomato_seeds", "strawberry_runners", "pumpkin_seeds", "pineapple_tops", "seed_potatoes", "wheat_seeds"]
const SEEDS := _FIRST_SEEDS + _LATER_SEEDS
# Everything from town, as in TownStock.ALL: Lorna's, Ray's, Col's and Dot's own, Bert's finds, his ordinary pieces, then what's for Christmas.
const FROM_TOWN := ["neon_open", "neon_leaf", "neon_kookaburra", "neon_star", "neon_arrow", "board_welcome", "board_drive_safe", "board_roos",
	"valve_radio", "camp_chair", "bunting", "canvas_awning", "pot_fern", "pot_frangipani",
	"find_bowser", "find_enamel_sign", "find_mile_post", "find_bus_bench", "find_drum_planter", "find_kero_lamp", "find_rail_lamp",
	"find_tractor_seat", "find_cream_can", "find_road_map", "find_servo_clock", "find_cooler", "find_phone_box", "find_truck_grille",
	"find_wagon_wheel", "find_delivery_bike", "find_oil_rack", "find_water_bag", "find_thermos", "find_school_bell", "find_roo_sign",
	"find_hand_pump", "find_traffic_light", "find_post_box", "find_crossing_sign", "find_lunch_tin", "find_fruit_crate", "find_suitcase",
	"find_tin_truck", "find_typewriter", "old_milk_crate", "old_enamel_jug", "old_kero_tin", "old_teapot", "old_hubcap", "old_cordial_bottle",
	"old_fishing_reel", "old_picture_frame", "christmas_tree", "wreath", "tinsel", "carved_kookaburra"]
# What can go in storage. Pastries go on the end, baked then raw.
static var STORABLE: Array = _GOODS + ["planks", "bricks", "glass", "wireless", "bell", HOE, WATERING_CAN, "flashlight", BOTTLE] + _FIRST_SEEDS + ["wraps", "cut_chips", "wings", "rotten_food", "burnt_food", "fryer", "hotbox"] + PACKS + FROM_TOWN \
	+ ["butter", "butter_dough", "plain_dough"] + METAL + [COPPER_CAN, "crockery", "tea_towels", "mine_lantern"] + ThunderEggs.items() + MOULDS + ROUGH + FUEL + ["asphalt"] + Pastries.baked_ids() + Pastries.raw_ids() + _LATER_PRODUCE + _LATER_SEEDS + ["cut_sweet_chips", "fruit_mince", "raw_mince_pies", Pastries.MINCE]
static var IS_STORABLE: Dictionary = _set_of(STORABLE)


static func _set_of(items: Array) -> Dictionary:
	var out := {}
	for item in items:
		out[item] = true
	return out

# What grows from what, in how many days, and how many come off each. again is how many days until there are more on the same
# plant, and times is how often that happens in all. in is the seasons it can be planted in: once it's in, it finishes whatever the date. Each tile earns about $2 a day, and a little more for the slowest to start.
const CROPS := {
	"radishes": {"seed": "radish_seeds", "days": 2, "gives": 1, "in": Seasons.ALL},
	"lettuces": {"seed": "lettuce_seeds", "days": 3, "gives": 1, "in": [Seasons.AUTUMN, Seasons.WINTER, Seasons.SPRING]},
	"tomatoes": {"seed": "tomato_seeds", "days": 4, "gives": 3, "in": [Seasons.AUTUMN, Seasons.SPRING, Seasons.SUMMER]},
	"strawberries": {"seed": "strawberry_runners", "days": 4, "gives": 2, "again": 2, "times": 4, "in": [Seasons.WINTER, Seasons.SPRING]},
	"pumpkins": {"seed": "pumpkin_seeds", "days": 6, "gives": 1, "in": [Seasons.SPRING, Seasons.SUMMER]},
	"pineapples": {"seed": "pineapple_tops", "days": 8, "gives": 1, "in": Seasons.ALL},
	"potatoes": {"seed": "seed_potatoes", "days": 5, "gives": 4, "in": [Seasons.AUTUMN, Seasons.WINTER, Seasons.SPRING]},
	"wheat": {"seed": "wheat_seeds", "days": 4, "gives": 3, "in": [Seasons.AUTUMN, Seasons.WINTER, Seasons.SPRING]},
	"beetroot": {"seed": "beetroot_seeds", "days": 4, "gives": 2, "in": [Seasons.WINTER, Seasons.SPRING]},
	"sweet_corn": {"seed": "corn_seeds", "days": 5, "gives": 3, "in": [Seasons.SPRING, Seasons.SUMMER]},
	"sweet_potatoes": {"seed": "sweet_potato_slips", "days": 6, "gives": 4, "in": [Seasons.AUTUMN, Seasons.SUMMER]},
	"watermelons": {"seed": "watermelon_seeds", "days": 7, "gives": 1, "in": [Seasons.SUMMER]},
}

# What can be made, from what, and how long each lot takes. The rest need a workbench, or what at says, and motion is how it's done
# there (see Benches). None of them is worth
# more on the sign than what went into it.
const RECIPES := {
	"sticks": {"takes": {"wood": 1}, "gives": 2, "seconds": 1.0, "by_hand": true},
	"gravel": {"takes": {"stone": 2}, "gives": 3, "seconds": 2.0},
	"planks": {"takes": {"wood": 1}, "gives": 2, "seconds": 1.5, "motion": "saw"},
	"bricks": {"takes": {"stone": 1}, "gives": 3, "seconds": 2.0},
	"wood": {"takes": {"planks": 2}, "gives": 1, "seconds": 1.0, "motion": "saw"},
	"hoe": {"takes": {"copper_bars": 1, "wood": 1}, "gives": 1, "seconds": 3.0, "at": "anvil"},
	"watering_can": {"takes": {"copper_sheets": 1, "sticks": 1}, "gives": 1, "seconds": 3.0, "at": "anvil"},
	"flashlight": {"takes": {"glass": 1, "sticks": 2}, "gives": 1, "seconds": 3.0},
	"water_bottle": {"takes": {"glass": 1, "sticks": 1}, "gives": 1, "seconds": 3.0},
	"copper_sheets": {"takes": {"copper_bars": 1}, "gives": 2, "seconds": 2.0},
	"copper_can": {"takes": {"copper_bars": 1, "planks": 1}, "gives": 1, "seconds": 3.0, "at": "anvil"},
	"mine_lantern": {"takes": {"wood": 1, "glass": 1}, "gives": 1, "seconds": 2.0, "by_hand": true},
	# Burnt down at a forge, somebody on the bellows.
	"charcoal": {"takes": {"wood": 2}, "gives": 1, "seconds": 6.0, "at": "forge", "motion": "bellows"},
}
# Flour is ground at a hand mill and bread baked in an oven, each of which works its own way: see Baking.
# What can go in the Off hand. Plates go there too, but they're carried, not dragged.
const OFF_HAND := ["flashlight"]

# tools are the ones that work on it, best first. The first of what it gives is what it's for. leaves is what's still there once it's down, and that has to go too
# before anything's built there. is_solid keeps travellers and staff off its whole tile. People only bump into its body:
# anywhere within round of its foot, or of a line long through it. Rocks lie to one side, at a spot for each shape. A bush slows them to slows of their speed
# instead. See WildBody. hits is how many swings it takes, and bronze how many with a bronze tool, where that's fewer: see swings().
const WILD := {
	"gum": {"name": "Gum tree", "tools": [AXE], "hits": 6, "bronze": 4, "gives": {"wood": 3, "sticks": 1}, "is_solid": true, "leaves": "gum_stump",
		"body": {"round": 0.16}},
	"gum_stump": {"name": "Stump", "tools": [AXE], "hits": 2, "gives": {"wood": 1}, "is_solid": true, "body": {"round": 0.24}},
	"wattle": {"name": "Wattle", "tools": [AXE], "hits": 3, "bronze": 2, "gives": {"wood": 1, "sticks": 2}, "is_solid": true, "leaves": "wattle_stump",
		"body": {"round": 0.1}},
	"wattle_stump": {"name": "Stump", "tools": [AXE], "hits": 2, "gives": {"wood": 1}, "is_solid": true, "body": {"round": 0.15}},
	"sapling": {"name": "Sapling", "tools": [AXE, SCYTHE], "hits": 1, "gives": {"sticks": 1}, "is_solid": false},
	"log": {"name": "Fallen log", "tools": [AXE], "hits": 4, "bronze": 3, "gives": {"wood": 3}, "is_solid": true, "body": {"round": 0.2, "long": 0.6}},
	"bush": {"name": "Bush", "tools": [AXE, SCYTHE], "hits": 2, "gives": {"sticks": 2}, "is_solid": true, "slows": 0.5},
	"grass": {"name": "Long grass", "tools": [SCYTHE], "hits": 1, "gives": {"grass": 1}, "is_solid": false},
	"weeds": {"name": "Weeds", "tools": [SCYTHE], "hits": 1, "gives": {"grass": 1}, "is_solid": false},
	"flowers": {"name": "Wildflowers", "tools": [SCYTHE], "hits": 1, "gives": {"flowers": 1}, "is_solid": false},
	"rock": {"name": "Rocks", "tools": [PICKAXE], "hits": 3, "bronze": 2, "gives": {"gravel": 2}, "is_solid": true, "body": {"round": 0.21, "long": 0.28,
		"at": [Vector2(-0.2, 0.04), Vector2(0.05, 0.05), Vector2(-0.05, 0.01)]}},
	"boulder": {"name": "Boulder", "tools": [PICKAXE], "hits": 8, "bronze": 6, "gives": {"stone": 3, "gravel": 2}, "is_solid": true, "body": {"round": 0.42,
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
# The build menu's tabs, after Building (the walls and floors), each build's "tab". A build's "in" is what it is to the sim
# ("Ground" lies under what stands on it, and Parking, Storage and Town are read too), so the menu never uses it.
const CATEGORIES := ["Land", "Storage", "Making", "Garden", "Shopfront", "Kitchen", "Seats", "Looks", "Parking", "Sleep"]
# is_stockpile is for a lot of one thing, which belongs to the building beside it. size is across and deep, before turning. hits is how much hammering it takes. slots and only are for storage.
# is_loose is for goods on the ground: nobody builds it, it's gone once it's empty, and drivers leave it alone.
const BUILDS := {
	"pile": {"name": "Pile", "in": "", "cost": {}, "hits": 0, "size": Vector2i(1, 1), "slots": 1, "is_solid": false, "is_loose": true,
		"about": "One stack, on the ground."},
	"pallet": {"name": "Pallet", "in": "", "cost": {}, "hits": 0, "size": Vector2i(2, 1), "slots": 8, "is_loose": true, "only": [],
		"about": "Whatever the truck brought."},
	"crate": {"name": "Crate", "in": "Storage", "tab": "Storage", "cost": {"wood": 6}, "hits": 3, "size": Vector2i(1, 1), "slots": 4,
		"about": "Four stacks of anything."},
	# The wood rack and the stone bay are retired, as stockpiles hold far more. Old wood racks become stick stockpiles where
	# there's room (see OldRacks), and the rest keep working, as old stone bays do.
	"wood_rack": {"name": "Wood rack", "in": "Storage", "cost": {"wood": 4, "sticks": 4}, "hits": 3, "size": Vector2i(2, 1), "slots": 4, "is_retired": true,
		"only": ["wood", "sticks"], "about": "Four stacks of wood or sticks."},
	"bay": {"name": "Stone bay", "in": "Storage", "cost": {"wood": 4, "stone": 2}, "hits": 3, "size": Vector2i(2, 1), "slots": 4, "sides": {"front": ANYONE}, "is_retired": true,
		"only": ["stone", "gravel"], "about": "Four stacks of stone or gravel."},
	"shelves": {"name": "Shelves", "in": "Storage", "tab": "Storage", "cost": {"wood": 12, "sticks": 4}, "hits": 5, "size": Vector2i(2, 1), "slots": 8, "sides": {"front": ANYONE},
		"about": "Eight stacks of anything."},
	"tall_shelves": {"name": "Copper shelves", "in": "Storage", "tab": "Storage", "cost": {"copper_bars": 2, "planks": 8}, "hits": 5, "size": Vector2i(2, 1), "slots": 16, "sides": {"front": ANYONE},
		"about": "Sixteen stacks of anything, in the space shelves take."},
	# The one stockpile there is to build. It holds nothing till someone chooses what goes in it (BULKY), and then it's that
	# one's kind below, each with a look of its own. So whatever asks what a stockpile's for only has to ask what it is.
	"stockpile": {"name": "Stockpile", "in": "Storage", "tab": "Storage", "cost": {"wood": 20}, "hits": 5, "size": Vector2i(3, 2), "slots": 30, "only": [], "is_stockpile": true,
		"about": "600 of one bulky material. Choose what goes in it once it's up."},
	"wood_stockpile": {"name": "Wood stockpile", "in": "Storage", "tab": "Storage", "cost": {"wood": 20}, "hits": 5, "size": Vector2i(3, 2), "slots": 30, "only": ["wood"], "is_stockpile": true,
		"about": "600 wood, for the building beside it and anything near."},
	"sticks_stockpile": {"name": "Stick stockpile", "in": "Storage", "tab": "Storage", "cost": {"wood": 20}, "hits": 5, "size": Vector2i(3, 2), "slots": 30, "only": ["sticks"], "is_stockpile": true,
		"about": "600 sticks, tied in bundles, for the building beside it and anything near."},
	"planks_stockpile": {"name": "Plank stockpile", "in": "Storage", "tab": "Storage", "cost": {"wood": 20}, "hits": 5, "size": Vector2i(3, 2), "slots": 30, "only": ["planks"], "is_stockpile": true,
		"about": "600 planks, for the building beside it and anything near."},
	"stone_stockpile": {"name": "Stone stockpile", "in": "Storage", "tab": "Storage", "cost": {"wood": 20}, "hits": 5, "size": Vector2i(3, 2), "slots": 30, "only": ["stone"], "is_stockpile": true,
		"about": "600 stone, for the building beside it and anything near."},
	"bricks_stockpile": {"name": "Brick stockpile", "in": "Storage", "tab": "Storage", "cost": {"wood": 20}, "hits": 5, "size": Vector2i(3, 2), "slots": 30, "only": ["bricks"], "is_stockpile": true,
		"about": "600 bricks, for the building beside it and anything near."},
	"gravel_stockpile": {"name": "Gravel stockpile", "in": "Storage", "tab": "Storage", "cost": {"wood": 20}, "hits": 5, "size": Vector2i(3, 2), "slots": 30, "only": ["gravel"], "is_stockpile": true,
		"about": "600 gravel, for the building beside it and anything near."},
	"grass_stockpile": {"name": "Grass stockpile", "in": "Storage", "tab": "Storage", "cost": {"wood": 20}, "hits": 5, "size": Vector2i(3, 2), "slots": 30, "only": ["grass"], "is_stockpile": true,
		"about": "600 grass, baled, for the building beside it and anything near."},
	"copper_bits_stockpile": {"name": "Copper bits stockpile", "in": "Storage", "tab": "Storage", "cost": {"wood": 20}, "hits": 5, "size": Vector2i(3, 2), "slots": 30, "only": ["copper_bits"], "is_stockpile": true,
		"about": "600 copper bits, for the building beside it and anything near."},
	"copper_ore_stockpile": {"name": "Copper ore stockpile", "in": "Storage", "tab": "Storage", "cost": {"wood": 20}, "hits": 5, "size": Vector2i(3, 2), "slots": 30, "only": ["copper_ore"], "is_stockpile": true,
		"about": "600 lumps of copper ore, for the building beside it and anything near."},
	"sign": {"name": "Road sign", "in": "Selling", "tab": "Shopfront", "cost": {"wood": 5, "sticks": 2}, "hits": 4, "size": Vector2i(2, 1), "by_road": true,
		"about": "Goes beside the highway, so drivers stop. Promote up to three things on it in Business to bring more in."},
	# Came with the land, and there's only ever the one: see Mailbox.
	"mailbox": {"name": "Mailbox", "in": "Mail", "cost": {}, "hits": 0, "size": Vector2i(1, 1), "foot": Vector2(0.42, 0.66), "by_road": true, "stays": true,
		"about": "Wal's cabs and deliveries come to it. It can be moved, but not taken down."},
	"prep_table": {"name": "Prep table", "in": "Kitchen", "tab": "Kitchen", "cost": {"planks": 6, "wood": 2}, "hits": 3, "size": Vector2i(2, 1), "foot": Vector2(1.8, 0.7),
		"about": "Make salads, sandwiches, wraps and fruit cups from what you grow, and dough, pies, pasties and sausage rolls. Stand at it while it's made."},
	"fridge": {"name": "Fridge", "in": "Kitchen", "tab": "Kitchen", "cost": {"planks": 8, "glass": 1}, "hits": 4, "size": Vector2i(2, 1), "slots": 8, "only": Dishes.COLD + PRODUCE + ["loaves", "wraps", "cut_chips", "cut_sweet_chips", "wings", "butter", "butter_dough", "plain_dough"],
		"about": "Keeps food cold, so it lasts longer, and what's made till tomorrow night."},
	# Each comes back as itself when it's taken down, never as its bricks, as the ones sold by phone once cost none.
	"fryer": {"name": "Deep fryer", "in": "Kitchen", "tab": "Kitchen", "cost": {"bricks": 8, "planks": 4, "glass": 1}, "hits": 4, "size": Vector2i(1, 1), "foot": Vector2(0.7, 0.6), "item": "fryer",
		"about": "One basket of hot chips or wings, 1 to 4 at a time. Click it to put food in, lower, shake and lift."},
	"hotbox": {"name": "Hotbox", "in": "Kitchen", "tab": "Kitchen", "cost": {"planks": 8, "bricks": 4, "glass": 3}, "hits": 4, "size": Vector2i(1, 1), "foot": Vector2(0.8, 0.6), "slots": 8, "only": Dishes.HOT, "item": "hotbox",
		"about": "Keeps hot chips and wings hot for about 10 hours. A fryer beside it tips its batch straight in."},
	"sink": {"name": "Sink", "in": "Kitchen", "tab": "Kitchen", "cost": {"planks": 4, "stone": 2}, "hits": 3, "size": Vector2i(1, 1), "foot": Vector2(0.9, 0.7),
		"about": "Have a drink, or fill a water bottle or a watering can, once pipes join it to the tank."},
	"bin": {"name": "Wheelie bin", "in": "Kitchen", "tab": "Kitchen", "cost": {"planks": 3}, "hits": 2, "size": Vector2i(1, 1), "foot": Vector2(0.6, 0.6),
		"about": "Throw anything out. You can take it back till the end of the day, when it's emptied."},
	"counter": {"name": "Counter", "in": "Kitchen", "tab": "Shopfront", "cost": {"planks": 4}, "hits": 2, "size": Vector2i(1, 1), "foot": Vector2(0.9, 0.6),
		"about": "Customers queue at the front. Stand behind it to serve."},
	# Anywhere a radio goes, and it makes that somewhere to serve from. Taking it down gives back what it cost, and never the
	# bell, as nothing else can be done with one. One from the host's console can still be set down.
	"bell": {"name": "Service bell", "in": "Kitchen", "tab": "Kitchen", "cost": {"planks": 2}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.3, 0.3), "item": "bell", "gives_cost": true,
		"about": "Makes anywhere a counter. Customers queue at the front."},
	"help_wanted": {"name": "Help Wanted sign", "in": "Kitchen", "tab": "Shopfront", "cost": {"wood": 2, "planks": 1}, "hits": 2, "size": Vector2i(1, 1), "foot": Vector2(0.5, 0.3),
		"about": "Now and then someone who stops asks for work. Click it to see who works here, each job and the hours."},
	"menu_board": {"name": "Menu board", "in": "Kitchen", "tab": "Shopfront", "cost": {"wood": 2, "planks": 2}, "hits": 2, "size": Vector2i(1, 1), "foot": Vector2(0.5, 0.3),
		"about": "Shows one meal its counter or bell sells, so more people order it. Pick the meal in Business."},
	"swag": {"name": "Swag", "in": "Sleeping", "tab": "Sleep", "cost": {"grass": 8, "sticks": 2}, "hits": 2, "size": Vector2i(1, 2), "is_solid": false, "is_bed": true, "sore_until": Day.SORE_AFTER_SWAG,
		"about": "A bedroll for one. Better than the ground."},
	"bed": {"name": "Bed", "in": "Sleeping", "tab": "Sleep", "cost": {"wood": 8, "grass": 12}, "hits": 4, "size": Vector2i(1, 2), "is_bed": true,
		"about": "A proper bed for one. The best rest there is."},
	"workbench": {"name": "Workbench", "in": "Making", "tab": "Making", "cost": {"wood": 10, "stone": 2}, "hits": 4, "size": Vector2i(2, 1), "makes": true,
		"about": "Makes planks, bricks and gravel, as fast as you work at it."},
	# Neither is a workbench: you turn a mill's handle yourself, and put a tray in an oven and take it out, as at a fryer. See Baking.
	"hand_mill": {"name": "Hand mill", "in": "Making", "tab": "Making", "cost": {"stone": 4, "planks": 2}, "hits": 3, "size": Vector2i(1, 1), "foot": Vector2(0.7, 0.7),
		"about": "Two millstones and a crank. Turn it to grind wheat into flour."},
	"oven": {"name": "Brick oven", "in": "Kitchen", "tab": "Kitchen", "cost": {"bricks": 10, "stone": 2}, "hits": 4, "size": Vector2i(1, 1), "smokes": true, "foot": Vector2(0.9, 0.8),
		"about": "Bakes flour into bread, a tray an hour. Get it out before it burns."},
	"scrap_bay": {"name": "Scrap bay", "in": "Making", "tab": "Making", "cost": {"wood": 4, "planks": 2}, "hits": 3, "size": Vector2i(2, 2),
		"about": "Drivers leave old copper and pewter here. Click it to take a piece apart for copper or tin."},
	"furnace": {"name": "Furnace", "in": "Making", "tab": "Making", "cost": {"bricks": 12, "stone": 4}, "hits": 5, "size": Vector2i(2, 1), "smokes": true,
		"about": "Melts copper or iron, to pour into bars. Burns wood. With one of Bert's moulds, makes bronze and iron tools."},
	"anvil": {"name": "Anvil", "in": "Making", "tab": "Making", "cost": {"stone": 6, "wood": 2}, "hits": 4, "size": Vector2i(1, 1), "makes": true,
		"about": "A big flat stone on a log. Makes hoes and watering cans, and taps a tool sharp once it's out of the furnace. Iron needs a forge near it."},
	"forge": {"name": "Forge", "in": "Making", "tab": "Making", "cost": {"bricks": 8, "stone": 6, "wood": 4}, "hits": 5, "size": Vector2i(2, 1), "smokes": true, "makes": true,
		"about": "A bed of hot coals. Put it by an anvil to heat iron on. Burns charcoal, which it makes from wood."},
	"gravel_path": {"name": "Gravel path", "in": "Ground", "tab": "Land", "cost": {"gravel": 1}, "hits": 0, "size": Vector2i(1, 1), "is_solid": false,
		"about": "Joins up with any path and the roadside."},
	"stone_path": {"name": "Stone path", "in": "Ground", "tab": "Land", "cost": {"stone": 1}, "hits": 0, "size": Vector2i(1, 1), "is_solid": false,
		"about": "Flat stones. Joins up with any path."},
	"deck": {"name": "Boardwalk", "in": "Ground", "tab": "Land", "cost": {"wood": 1}, "hits": 0, "size": Vector2i(1, 1), "is_solid": false,
		"about": "Boards. Joins up with any path."},
	"fence": {"name": "Rail fence", "in": "Fences", "tab": "Land", "cost": {"sticks": 2}, "hits": 1, "size": Vector2i(1, 1),
		"about": "Two rails. Joins up with itself."},
	"wall": {"name": "Low stone wall", "in": "Fences", "tab": "Land", "cost": {"stone": 1, "gravel": 1}, "hits": 2, "size": Vector2i(1, 1),
		"about": "Low and solid. Joins up with itself."},
	"campfire": {"name": "Campfire", "in": "Comforts", "tab": "Seats", "cost": {"stone": 3, "wood": 3}, "hits": 2, "size": Vector2i(1, 1),
		"foot": Vector2(0.8, 0.8),
		"about": "Burns from dusk until morning."},
	"lantern": {"name": "Lantern post", "in": "Comforts", "tab": "Looks", "cost": {"wood": 2, "grass": 2}, "hits": 2, "size": Vector2i(1, 1),
		# Only the post's in the way. The lamp hangs out over whoever's walking past.
		"foot": Vector2(0.14, 0.14),
		"about": "Lights up after dark."},
	"copper_lamp": {"name": "Copper lamp post", "in": "Comforts", "tab": "Looks", "cost": {"copper_bars": 1, "glass": 1, "wood": 1}, "hits": 2, "size": Vector2i(1, 1), "counts_as": "lantern",
		"foot": Vector2(0.14, 0.14),
		"about": "Lights up after dark, and reaches further than a lantern."},
	# These two have no foot: they hang over a tile or on a side of one, out of everyone's way. See Hung.
	"hanging_lamp": {"name": "Hanging lamp", "in": "Comforts", "tab": "Looks", "cost": {"planks": 1, "glass": 1}, "hits": 1, "size": Vector2i(1, 1), "counts_as": "lantern",
		"hangs": "roof", "about": "Hangs from a roof, over whatever's there. Lights a whole room after dark."},
	"wall_lamp": {"name": "Wall lamp", "in": "Comforts", "tab": "Looks", "cost": {"planks": 1, "glass": 1}, "hits": 1, "size": Vector2i(1, 1), "counts_as": "lantern",
		"hangs": "wall", "about": "Goes on either side of a wall. Lights up after dark."},
	"candle": {"name": "Candle", "in": "Comforts", "tab": "Looks", "cost": {"sticks": 2}, "hits": 1, "size": Vector2i(1, 1), "counts_as": "lantern",
		"foot": Vector2(0.22, 0.22), "about": "Goes on a table, a windowsill or the floor. A small light after dark."},
	"bench": {"name": "Park bench", "in": "Comforts", "tab": "Seats", "cost": {"wood": 3}, "hits": 2, "size": Vector2i(2, 1), "foot": Vector2(1.8, 0.56), "seats": [-0.44, 0.44], "has_back": true,
		"about": "Somewhere to look at the highway from."},
	"log_bench": {"name": "Log bench", "in": "Comforts", "tab": "Seats", "cost": {"wood": 2}, "hits": 2, "size": Vector2i(2, 1), "foot": Vector2(1.8, 0.48), "seats": [-0.44, 0.44],
		"about": "Half a log, for around a fire. Room for two."},
	"stump": {"name": "Stump seat", "in": "Comforts", "tab": "Seats", "cost": {"wood": 1}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.5, 0.5), "seats": [0.0],
		"about": "Pull one up to the fire."},
	"planter": {"name": "Flower box", "in": "Comforts", "tab": "Looks", "cost": {"wood": 2, "flowers": 4}, "hits": 2, "size": Vector2i(1, 1),
		"foot": Vector2(0.9, 0.6),
		"about": "Your own wildflowers, kept."},
	"bbq": {"name": "Barbecue", "in": "Comforts", "tab": "Seats", "cost": {"bricks": 6, "planks": 2}, "hits": 3, "size": Vector2i(1, 1), "smokes": true,
		"foot": Vector2(0.86, 0.6),
		"about": "Brick, with a hotplate. Visitors cook on it."},
	"birdbath": {"name": "Birdbath", "in": "Comforts", "tab": "Looks", "cost": {"stone": 3}, "hits": 2, "size": Vector2i(1, 1),
		"foot": Vector2(0.5, 0.5),
		"about": "Water for the birds. They come in the morning."},
	# item is what it is in someone's hands: taking it down gives that one back, and it can be set down from there without building.
	"wireless": {"name": "Radio", "in": "Comforts", "tab": "Looks", "cost": {"planks": 4, "glass": 1}, "hits": 2, "size": Vector2i(1, 1), "foot": Vector2(0.5, 0.5), "item": "wireless",
		"about": "Plays the stations on the dial. Click it to tune in."},
	# Hillcrest's, for the look of a kitchen. They're in no tab and cost nothing, as they're only ever set down from someone's
	# hands (is_set_down), on a table or a ledge as a radio is, and they count for nothing beside a seat.
	"crockery": {"name": "Crockery", "in": "Kitchen", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.46, 0.28), "item": "crockery",
		"about": "Plates and cups, stacked. From Hillcrest."},
	"tea_towels": {"name": "Tea towels", "in": "Kitchen", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.6, 0.2), "item": "tea_towels",
		"about": "Three on a rail. From Hillcrest."},
	# Thunder eggs, for show, set down on anything Hillcrest's are.
	"blue_egg_half": {"name": "Blue thunder egg half", "in": "Comforts", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.34, 0.3), "item": "blue_egg_half",
		"about": "Bands of blue, right into the middle."},
	"blue_egg_pair": {"name": "Blue thunder egg", "in": "Comforts", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.68, 0.34), "item": "blue_egg_pair",
		"about": "Bands of blue, right into the middle."},
	"honey_egg_half": {"name": "Honey thunder egg half", "in": "Comforts", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.34, 0.3), "item": "honey_egg_half",
		"about": "Like honey with the light behind it."},
	"honey_egg_pair": {"name": "Honey thunder egg", "in": "Comforts", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.68, 0.34), "item": "honey_egg_pair",
		"about": "Like honey with the light behind it."},
	"red_egg_half": {"name": "Red thunder egg half", "in": "Comforts", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.34, 0.3), "item": "red_egg_half",
		"about": "Red as the dirt it came out of."},
	"red_egg_pair": {"name": "Red thunder egg", "in": "Comforts", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.68, 0.34), "item": "red_egg_pair",
		"about": "Red as the dirt it came out of."},
	"smoky_egg_half": {"name": "Smoky thunder egg half", "in": "Comforts", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.34, 0.3), "item": "smoky_egg_half",
		"about": "Smoke and milk, in rings."},
	"smoky_egg_pair": {"name": "Smoky thunder egg", "in": "Comforts", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.68, 0.34), "item": "smoky_egg_pair",
		"about": "Smoke and milk, in rings."},
	"opal_egg_half": {"name": "Opal thunder egg half", "in": "Comforts", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.34, 0.3), "item": "opal_egg_half",
		"about": "Every colour there is. They don't come any rarer."},
	"opal_egg_pair": {"name": "Opal thunder egg", "in": "Comforts", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.68, 0.34), "item": "opal_egg_pair",
		"about": "Every colour there is. They don't come any rarer."},
	"donation_box": {"name": "Donation box", "in": "Comforts", "tab": "Shopfront", "cost": {"wood": 4}, "hits": 2, "size": Vector2i(1, 1),
		"foot": Vector2(0.36, 0.36),
		"about": "Visitors who liked the stop leave a few coins. The coins go into your money each night, or when you click it."},
	"honesty_box": {"name": "Honesty box", "in": "Selling", "tab": "Shopfront", "cost": {"wood": 4}, "hits": 2, "size": Vector2i(1, 1),
		"foot": Vector2(0.36, 0.36),
		"about": "Drivers pay here when nobody's serving. The coins go into your money each night, or when you click it."},
	# Two on each side, facing the table. across is how far each seat is from the middle, turned which way it faces.
	"picnic_table": {"name": "Picnic table", "in": "Comforts", "tab": "Seats", "cost": {"wood": 6}, "hits": 3, "size": Vector2i(2, 2), "foot": Vector2(1.8, 0.8),
		"seats": [-0.45, 0.45, -0.45, 0.45], "across": [0.62, 0.62, -0.62, -0.62], "turned": [false, false, true, true], "has_back": true,
		"about": "Seats four, two on each side. The classic."},
	"pond": {"name": "Pond", "in": "Comforts", "tab": "Looks", "cost": {"stone": 4, "gravel": 4}, "hits": 3, "size": Vector2i(2, 2), "foot": Vector2(1.7, 1.7),
		"about": "Reeds, and frogs at night."},
	# Strings of lights hang between wooden posts and walls. See Strings. A string isn't a build: it's in nobody's way.
	"light_post": {"name": "Wooden post", "in": "Comforts", "tab": "Looks", "cost": {"wood": 1}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.12, 0.12),
		"about": "Hang string lights between posts. Each holds 4 strings."},
	"string_lights": {"name": "String lights", "in": "Comforts", "tab": "Looks", "cost": {"grass": 2}, "hits": 0, "size": Vector2i(1, 1), "is_string": true,
		"about": "Click a post or a wall, then the next. Ctrl keeps the same start."},
	"christmas_lights": {"name": "Christmas lights", "in": "Comforts", "tab": "Looks", "cost": {"grass": 2, "glass": 1}, "hits": 0, "size": Vector2i(1, 1), "is_string": true,
		"about": "Coloured bulbs that twinkle. Hang them like string lights."},
	# Car parks: driveway you lay, tile by tile, and car spaces on it. See Parking and LaneMap.
	"driveway": {"name": "Gravel road", "in": "Parking", "tab": "Parking", "cost": {"gravel": 1}, "hits": 0, "size": Vector2i(1, 1), "is_solid": false,
		"about": "Where cars drive. Lay it out to the highway for a way in. Shift drags a line, Ctrl and Shift a rectangle."},
	"asphalt_road": {"name": "Asphalt road", "in": "Parking", "tab": "Parking", "cost": {"asphalt": 1}, "hits": 0, "size": Vector2i(1, 1), "is_solid": false,
		"about": "Goes over a gravel road and joins up with the highway. Only for looks. Take it up and the gravel's still there."},
	"car_space": {"name": "Car space", "in": "Parking", "tab": "Parking", "cost": {"gravel": 2}, "hits": 0, "size": Vector2i(2, 4), "is_solid": false,
		"about": "One car or ute. Goes on a road, its open end facing a lane."},
	# Where drivers park. See Parking. size is across and deep, so turned a quarter they run along the road. The parking bay
	# is retired: the build menu doesn't offer it, but old ones keep working.
	"parking_bay": {"name": "Parking bay", "in": "Parking", "cost": {"gravel": 6}, "hits": 0, "size": Vector2i(2, 7), "is_solid": false, "is_retired": true,
		"about": "One car, ute or delivery truck. Goes beside the highway."},
	"long_bay": {"name": "Long bay", "in": "Parking", "tab": "Parking", "cost": {"gravel": 12}, "hits": 0, "size": Vector2i(2, 12), "is_solid": false,
		"about": "Room for a caravan or a semi. Goes beside the highway."},
	# Watering. See Water. There's only ever the one tank, which came with the land. Pipes join everything else to it.
	"tank": {"name": "Water tank", "in": "Garden", "cost": {}, "hits": 0, "size": Vector2i(2, 2), "stays": true,
		"about": "Holds water for the whole stop. Join roofs to it with pipes, and the rain fills it. It can be moved, but not taken down."},
	"garden_tap": {"name": "Garden tap", "in": "Garden", "tab": "Garden", "cost": {"planks": 2, "stone": 1}, "hits": 2, "size": Vector2i(1, 1), "foot": Vector2(0.4, 0.4),
		"about": "Have a drink, or fill a water bottle or a watering can, once pipes join it to the tank."},
	"sprinkler": {"name": "Sprinkler", "in": "Garden", "tab": "Garden", "cost": {"planks": 2, "stone": 2}, "hits": 2, "size": Vector2i(1, 1), "is_solid": false,
		"about": "Waters 12 tiles around it each morning, once pipes join it to the tank."},
	"wide_sprinkler": {"name": "Wide sprinkler", "in": "Garden", "tab": "Garden", "cost": {"copper_bars": 2, "stone": 2}, "hits": 2, "size": Vector2i(1, 1), "is_solid": false,
		"about": "Waters 40 tiles around it each morning, once pipes join it to the tank."},
	# From town (see TownStock), so in Town, which build mode never lists. They cost nothing, as they're only ever set down
	# from someone's hands. counts_as is what one counts for beside a seat (see Rest.town_counts), and lit is when it's lit:
	# while the place is open, at night, or by day. The small ones ride on tables and ledges, as a radio does.
	"neon_open": {"name": "Neon OPEN sign", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.88, 0.2), "item": "neon_open",
		"counts_as": "string_lights", "lit": "open", "about": "Lights up while you're open. From Lorna's."},
	"neon_leaf": {"name": "Neon gum leaf", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.88, 0.2), "item": "neon_leaf",
		"counts_as": "string_lights", "lit": "night", "about": "Lights up after dark. From Lorna's."},
	"neon_kookaburra": {"name": "Neon kookaburra", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.88, 0.2), "item": "neon_kookaburra",
		"counts_as": "string_lights", "lit": "night", "about": "Lights up after dark. From Lorna's."},
	"neon_star": {"name": "Neon star", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.88, 0.2), "item": "neon_star",
		"counts_as": "string_lights", "lit": "night", "about": "Lights up after dark. From Lorna's."},
	"neon_arrow": {"name": "Neon road arrow", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.88, 0.2), "item": "neon_arrow",
		"counts_as": "string_lights", "lit": "night", "about": "Lights up after dark. From Lorna's."},
	"board_welcome": {"name": "WELCOME board", "in": "Town", "cost": {}, "hits": 2, "size": Vector2i(2, 1), "item": "board_welcome",
		"about": "Painted by hand at Lorna's."},
	"board_drive_safe": {"name": "DRIVE SAFE board", "in": "Town", "cost": {}, "hits": 2, "size": Vector2i(2, 1), "item": "board_drive_safe",
		"about": "Painted by hand at Lorna's."},
	"board_roos": {"name": "MIND THE ROOS board", "in": "Town", "cost": {}, "hits": 2, "size": Vector2i(2, 1), "item": "board_roos",
		"about": "Painted by hand at Lorna's."},
	# Ray's valve radio is a radio (RadioDial.KINDS): it's tuned and heard as the wireless is, and counts for nothing.
	"valve_radio": {"name": "Valve radio", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.5, 0.3), "item": "valve_radio",
		"about": "Plays the stations on the dial. From Ray's."},
	# A seat, so it stays on the ground.
	"camp_chair": {"name": "Camp chair", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.5, 0.5), "item": "camp_chair",
		"seats": [0.0], "has_back": true, "about": "Folds up and seats one. From Col's."},
	"bunting": {"name": "Bunting flags", "in": "Town", "cost": {}, "hits": 2, "size": Vector2i(2, 1), "foot": Vector2(1.9, 0.12), "item": "bunting",
		"counts_as": "string_lights", "lit": "day", "about": "Flags on a line between two poles. From Col's."},
	# Counts for nothing, but a seat under one isn't in the sun (Rest.AWNING_SHADES).
	"canvas_awning": {"name": "Canvas awning", "in": "Town", "cost": {}, "hits": 2, "size": Vector2i(2, 1), "foot": Vector2(1.9, 0.9), "item": "canvas_awning",
		"about": "Canvas on four poles, for the look of it. From Col's."},
	"pot_fern": {"name": "Potted fern", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.4, 0.4), "item": "pot_fern",
		"counts_as": "flowers", "about": "A fern in a glazed pot. From Dot's."},
	"pot_frangipani": {"name": "Potted frangipani", "in": "Town", "cost": {}, "hits": 2, "size": Vector2i(1, 1), "foot": Vector2(0.6, 0.6), "item": "pot_frangipani",
		"counts_as": "flowers", "about": "A frangipani in a half-barrel. From Dot's."},
	"find_bowser": {"name": "Old bowser", "in": "Town", "cost": {}, "hits": 2, "size": Vector2i(2, 1), "item": "find_bowser",
		"about": "Off a servo that shut in '78."},
	"find_enamel_sign": {"name": "Enamel SERVICE sign", "in": "Town", "cost": {}, "hits": 2, "size": Vector2i(2, 1), "item": "find_enamel_sign",
		"about": "Hung over a garage workshop on the old road."},
	"find_mile_post": {"name": "Old mile post", "in": "Town", "cost": {}, "hits": 2, "size": Vector2i(2, 1), "item": "find_mile_post",
		"about": "BRISBANE 38. Dug up when the road went metric."},
	"find_bus_bench": {"name": "Bus-stop bench", "in": "Town", "cost": {}, "hits": 2, "size": Vector2i(2, 1), "item": "find_bus_bench",
		"seats": [-0.44, 0.44], "has_back": true, "about": "Sat outside the general store till the bus stopped coming."},
	"find_drum_planter": {"name": "Oil-drum planter", "in": "Town", "cost": {}, "hits": 2, "size": Vector2i(1, 1), "item": "find_drum_planter",
		"counts_as": "planter", "about": "Painted by the kids at the old school in '83."},
	"find_kero_lamp": {"name": "Kerosene lamp", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.3, 0.3), "item": "find_kero_lamp",
		"counts_as": "lantern", "lit": "night", "about": "Lit a farmhouse kitchen before the power came through."},
	"find_rail_lamp": {"name": "Railway lamp", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.3, 0.3), "item": "find_rail_lamp",
		"counts_as": "lantern", "lit": "night", "about": "Swung on the platform when the line still ran to the coast."},
	# A seat, so it stays on the ground.
	"find_tractor_seat": {"name": "Tractor-seat stool", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.5, 0.5), "item": "find_tractor_seat",
		"seats": [0.0], "about": "A dairy farmer's milking stool, made from his old tractor."},
	"find_cream_can": {"name": "Cream can", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.36, 0.36), "item": "find_cream_can",
		"about": "Left at the farm gate for the cream truck every morning."},
	"find_road_map": {"name": "Framed road map", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.6, 0.12), "item": "find_road_map",
		"about": "The old highway before the motorway, from a servo window."},
	"find_servo_clock": {"name": "Servo clock", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.4, 0.16), "item": "find_servo_clock",
		"about": "Kept time over a counter for forty years. Still a bit slow."},
	"find_cooler": {"name": "Old tin cooler", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.6, 0.4), "item": "find_cooler",
		"about": "Went to every cricket match in the district."},
	# None of these counts near a seat or seats anyone: they're for the look of the place.
	"find_phone_box": {"name": "Old phone box", "in": "Town", "cost": {}, "hits": 2, "size": Vector2i(1, 1), "foot": Vector2(0.8, 0.8), "item": "find_phone_box",
		"about": "Stood outside the post office till everyone had a mobile."},
	"find_truck_grille": {"name": "Old truck grille", "in": "Town", "cost": {}, "hits": 2, "size": Vector2i(2, 1), "foot": Vector2(1.9, 0.3), "item": "find_truck_grille",
		"about": "Off a cattle truck that did the coast run for thirty years."},
	"find_wagon_wheel": {"name": "Wagon wheel", "in": "Town", "cost": {}, "hits": 2, "size": Vector2i(1, 1), "foot": Vector2(0.9, 0.3), "item": "find_wagon_wheel",
		"about": "Off a bullock dray that hauled logs down the range."},
	"find_delivery_bike": {"name": "Delivery bike", "in": "Town", "cost": {}, "hits": 2, "size": Vector2i(2, 1), "foot": Vector2(1.7, 0.5), "item": "find_delivery_bike",
		"about": "The butcher's boy rode it round town with the Saturday orders."},
	"find_oil_rack": {"name": "Oil-tin rack", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.5, 0.3), "item": "find_oil_rack",
		"about": "Stood by the pumps till the servo went self-serve."},
	"find_water_bag": {"name": "Canvas water bag", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.3, 0.2), "item": "find_water_bag",
		"about": "Hung off a bull bar on every trip to the coast."},
	"find_thermos": {"name": "Old thermos", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.2, 0.2), "item": "find_thermos",
		"about": "Kept a truckie's tea hot on the night run."},
	# Not the counter bell, so its card says so.
	"find_school_bell": {"name": "School bell", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.24, 0.24), "item": "find_school_bell",
		"about": "For show. It doesn't ring for service."},
	"find_roo_sign": {"name": "Old roo sign", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.7, 0.12), "item": "find_roo_sign",
		"about": "Stood on the range road till a log truck clipped it."},
	"find_hand_pump": {"name": "Hand pump", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.5, 0.5), "item": "find_hand_pump",
		"about": "Pumped bore water for a farmhouse up the range."},
	"find_traffic_light": {"name": "Old traffic light", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.4, 0.4), "item": "find_traffic_light",
		"about": "Stood at the only crossroads in town till '91."},
	"find_post_box": {"name": "Old post box", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.5, 0.5), "item": "find_post_box",
		"about": "Emptied every Tuesday, outside the pub."},
	"find_crossing_sign": {"name": "Old crossing sign", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.8, 0.12), "item": "find_crossing_sign",
		"about": "Warned the road of the cane train till the mill shut."},
	"find_lunch_tin": {"name": "Old lunch tin", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.3, 0.2), "item": "find_lunch_tin",
		"about": "Went to the cane fields every day for forty years."},
	"find_fruit_crate": {"name": "Old fruit crate", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.5, 0.34), "item": "find_fruit_crate",
		"about": "Carried pineapples down to the rail siding."},
	"find_suitcase": {"name": "Old suitcase", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.6, 0.2), "item": "find_suitcase",
		"about": "Left on the platform at the old station. Nobody came back for it."},
	"find_tin_truck": {"name": "Tin toy truck", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.4, 0.18), "item": "find_tin_truck",
		"about": "Somebody's Christmas present in '62. Still has its tray."},
	"find_typewriter": {"name": "Old typewriter", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.44, 0.36), "item": "find_typewriter",
		"about": "Typed the shire's letters for thirty years."},
	"old_milk_crate": {"name": "Milk crate", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.44, 0.44), "item": "old_milk_crate",
		"about": "There's always one more milk crate."},
	"old_enamel_jug": {"name": "Enamel jug", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.3, 0.3), "item": "old_enamel_jug",
		"about": "Chipped, but it pours."},
	"old_kero_tin": {"name": "Kero tin", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.3, 0.3), "item": "old_kero_tin",
		"about": "Empty. Bert checked."},
	"old_teapot": {"name": "Old teapot", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.3, 0.24), "item": "old_teapot",
		"about": "Pours a bit sideways."},
	"old_hubcap": {"name": "Old hubcap", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.4, 0.12), "item": "old_hubcap",
		"about": "Rolled off something on the range road."},
	"old_cordial_bottle": {"name": "Cordial bottle", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.14, 0.14), "item": "old_cordial_bottle",
		"about": "Green glass. Empty a long time."},
	"old_fishing_reel": {"name": "Old fishing reel", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.2, 0.12), "item": "old_fishing_reel",
		"about": "Caught a few in the creek, apparently."},
	"old_picture_frame": {"name": "Picture frame", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.4, 0.12), "item": "old_picture_frame",
		"about": "The picture's long gone."},
	"christmas_tree": {"name": "Christmas tree", "in": "Town", "cost": {}, "hits": 2, "size": Vector2i(2, 2), "foot": Vector2(1.3, 1.3), "item": "christmas_tree",
		"counts_as": "string_lights", "lit": "night", "about": "Presents go under it. Wrap one for a friend at Christmas. From Bert's."},
	"wreath": {"name": "Gum leaf wreath", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "item": "wreath",
		"hangs": "wall", "about": "Goes on either side of a solid wall, not a door. From Bert's."},
	"tinsel": {"name": "Tinsel", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "item": "tinsel",
		"hangs": "wall", "about": "Goes along either side of a solid wall. From Bert's."},
	"carved_kookaburra": {"name": "Carved kookaburra", "in": "Town", "cost": {}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.24, 0.24), "item": "carved_kookaburra",
		"about": "The town's Christmas present to you."},
	# The shops' own displays in town (see Town.layout), never at the stop.
	"town_table": {"name": "Shop table", "in": "Town", "cost": {}, "hits": 2, "size": Vector2i(2, 1), "about": "What's for sale, laid out."},
	"town_shelf": {"name": "Shop shelf", "in": "Town", "cost": {}, "hits": 2, "size": Vector2i(2, 1), "about": "What's for sale, up where you can see it."},
	"town_floor": {"name": "Shop floor spot", "in": "Town", "cost": {}, "hits": 2, "size": Vector2i(2, 1), "about": "What's for sale, standing where you can walk round it."},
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


# The build a recipe's made at: a workbench unless it says. Never asked of what's made by hand.
static func made_at(item: String) -> String:
	return RECIPES[item].get("at", "workbench")


static func is_a_tool(item: String) -> bool:
	return item in TOOLS or BETTER.has(item) or item == HOE or item in CANS


# What someone keeps on them besides: their own things, that go straight to whoever makes them and don't get put away by mistake.
static func is_kept_on(item: String) -> bool:
	return is_a_tool(item) or item in OFF_HAND or item == BOTTLE


# Which of the starting tools this is, whatever it's made of, or just itself for anything else.
static func kind_of(item: String) -> String:
	return BETTER.get(item, item)


# Every tool that's one of these, copper first.
static func of_kind(kind: String) -> Array:
	return [kind] + BETTER.keys().filter(func(item): return BETTER[item] == kind)


# How many swings something wild takes in all with this tool. Everyone's add up, whatever each of them swings.
static func swings(what: String, tool: String) -> int:
	return WILD[what].get("bronze", WILD[what].hits) if BETTER.has(tool) else WILD[what].hits


# What one swing of this takes, as in SWEEPS: only a scythe takes more than what it's aimed at.
static func sweep_of(tool: String) -> Dictionary:
	if kind_of(tool) != SCYTHE:
		return {"many": 1, "within": 0.0}
	return BRONZE_SWEEPS if BETTER.has(tool) else SWEEPS


static func is_solid_build(what: String) -> bool:
	return BUILDS[what].get("is_solid", true)


static func is_loose(what: String) -> bool:
	return BUILDS[what].get("is_loose", false)


# Loose goods that are all picked up at once. A pallet's loose too, but it has to be opened.
static func is_pile(what: String) -> bool:
	return what == "pile"


static func is_stockpile(what: String) -> bool:
	return BUILDS[what].get("is_stockpile", false)


# A stockpile nobody's chosen anything for yet.
const BLANK_PILE := "stockpile"
# What a stockpile can be for, in the order it's offered: bulky materials, never food or anything finished. Each has its own
# kind, named after it (pile_for).
const BULKY := ["wood", "sticks", "planks", "stone", "bricks", "gravel", "grass", "copper_bits", "copper_ore"]


# The kind of stockpile that's for this, or the blank one for "".
static func pile_for(item: String) -> String:
	return item + "_stockpile" if item in BULKY else BLANK_PILE


# What a stockpile's for, or "" for a blank one and for anything else.
static func piled_in(what: String) -> String:
	return BUILDS[what].only[0] if is_stockpile(what) and what != BLANK_PILE else ""


# Whether it's a stockpile of something that goes on the sign.
static func sells_from(what: String) -> bool:
	return piled_in(what) in GOODS


# Things that look different from the front, so it matters which way they're turned. The rest look much the same any way round,
# or face whatever's near, like a log bench round a fire. A counter's queue already shows its front.
const FACES := ["sign", "fridge", "help_wanted", "menu_board", "workbench", "bed", "swag", "bench", "bbq", "donation_box", "bin", "honesty_box", "lantern", "car_space", "fryer", "hotbox", "scrap_bay", "furnace", "copper_lamp", "forge", "mailbox", "garden_tap", "sink"]


static func has_front(what: String) -> bool:
	return what in FACES


# Whether it can go anywhere, at any angle, instead of lined up with the tiles. foot is the room it really takes up. Counters
# and bells can, so where their customers stand is worked out from their middle (Dishes.queue_spots).

static func can_go_anywhere(what: String) -> bool:
	return BUILDS[what].has("foot")


# What taking one down gives back: the one thing it is, for a radio or something from town, or else what it cost.
static func given_back(what: String) -> Dictionary:
	var kind: Dictionary = BUILDS[what]
	return {kind.item: 1} if kind.has("item") and not kind.get("gives_cost", false) else kind.cost


# Whether two things can be on the same tile: a path, and whatever's on it. Parking only shares with itself: a car space on
# a road.
static func can_share(one: String, other: String) -> bool:
	# Cars drive over parking, so nothing else goes on it, not even a path.
	if BUILDS[one].in == "Parking" or BUILDS[other].in == "Parking":
		return one == "car_space" and Parking.is_road(other) or other == "car_space" and Parking.is_road(one)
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


# What the build menu offers in a tab. Retired builds still work where they're built. Of the stockpiles it's only the blank
# one, as what goes in it is chosen after.
static func builds_in(category: String) -> Array:
	return BUILDS.keys().filter(func(what): return BUILDS[what].get("tab", "") == category and not is_retired(what) and piled_in(what) == "")


# Bought, and only ever set down from someone's hands, or came with the land. It has no cost, so building one would give it away.
static func is_set_down(what: String) -> bool:
	return (BUILDS[what].has("item") or stays(what)) and BUILDS[what].cost.is_empty()


# Whether it can only be moved, and never taken down.
static func stays(what: String) -> bool:
	return BUILDS[what].get("stays", false)


# Why one that stays can't be taken down.
static func why_it_stays(what: String) -> String:
	return Water.STAYS if what == Water.TANK else Mailbox.STAYS


static func is_retired(what: String) -> bool:
	return BUILDS[what].get("is_retired", false)


# What lies flat on the ground, so what stands on it is picked first.
static func lies_flat(what: String) -> bool:
	return BUILDS[what].in == "Ground" or Parking.is_road(what)
