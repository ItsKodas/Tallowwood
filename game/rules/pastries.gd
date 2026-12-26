class_name Pastries
extends RefCounted

# Pastries and pies, made at the prep table and baked in the oven (see the design, docs/superpowers/specs/2026-12-21-pastries-
# design.md). Dough first: 2 flour and a block of butter, or 2 flour and water for plain. Then a shape and its fillings make a
# tray of raw pastries, which the oven bakes as it bakes bread (Baking.BAKES).
#
# Every shape and filling set is a real item, so slots stay {item, count} and storage, shelves, ages, saves and messages need
# nothing new. They're all made from the tables below when the game starts, the same on every PC: nothing here reads Things,
# a clock or luck, and everything goes in a fixed order (shapes as listed, sets in alphabetical order). An id is
# pastry_<shape>_<fillings, sorted>, with _plain for plain dough, and raw_ in front while it's unbaked:
# pastry_pie_pumpkins_wings, raw_pastry_roll_wings_plain. Ids are never changed once a save could have them, and new
# fillings and shapes only ever go on the end, so Things.ITEMS keeps its order (a held item is sent as its place in it).
#
# Worth, for one pastry: each filling's worth (its sign price capped at 10, so pineapple doesn't fill everything; wings at
# what Hollis's charge, $6.50 a serve) added up, times the shape's times, plus the pairing (2 classic, 4 loved), plus 3 for a
# sausage roll, all times 0.9 for plain dough, to the nearest dollar.
#
# A tray takes one dough and USES of each filling for each time it's in the set. Checked against what the crops would fetch
# on the sign, plus butter dough at $15 (2 flour at $6 and butter at $3), before pairings and the home-baked tip:
#   tray                               each   worth   crops + dough   times   paired
#   6 pumpkin sausage rolls            16     96      75 + 15         1.07    1.2 (classic)
#   6 chicken sausage rolls            12     72      32.5 + 15       1.52    2.0 (loved)
#   6 potato sausage rolls             7      42      15 + 15         1.4
#   4 chicken & potato pasties         14     56      19 + 15         1.65    2.1 (loved)
#   4 tomato pasties                   7      28      10 + 15         1.12
#   4 pumpkin & lettuce pasties        28     112     50 + 15         1.72
#   4 chicken & pumpkin pies           26     104     64.5 + 15       1.31    1.51 (loved)
#   4 potato pies                      5      20      9 + 15          0.83
#   4 chicken, potato & tomato pies    23     92      43.5 + 15       1.57    1.71 (classic)
#   4 triple pineapple pies            45     180     180 + 15        0.92    (the cap at work)
# Across every set, before pairings, the middle tray is about 1.5 times for rolls, 1.5 for pasties and 1.3 for pies: one
# cheap filling on its own barely pays for the dough, and pairings and a full pie pay best. A tray is a little over the
# dishes, which make about twice their crops (a garden salad lot: $20 of crops for $40), as it also takes milling, dough and
# an hour in the oven.

const PREFIX := "pastry_"
const RAW := "raw_"
const PLAIN := "plain"
const TAG := "Pastry"

# Dough: what a ball takes. Water's free. Each ball makes one tray.
const DOUGHS := {
	"butter_dough": {"flour": 2, "butter": 1},
	"plain_dough": {"flour": 2},
}
const BUTTER := "butter_dough"

# In the order the prep table shows them, which is also the order they're named in. worth is for one pastry (see above),
# word is its word in a name, and color its dot on the icon.
const FILLINGS := {
	"wings": {"worth": 7, "word": "chicken", "color": Color("f6e3b5")},
	"pumpkins": {"worth": 10, "word": "pumpkin", "color": Color("ef8a2c")},
	"potatoes": {"worth": 3, "word": "potato", "color": Color("e8d27a")},
	"tomatoes": {"worth": 5, "word": "tomato", "color": Color("d94a3d")},
	"lettuces": {"worth": 10, "word": "lettuce", "color": Color("4fa75a")},
	"radishes": {"worth": 5, "word": "radish", "color": Color("ff5fa8")},
	"strawberries": {"worth": 4, "word": "strawberry", "color": Color("8f2a36")},
	"pineapples": {"worth": 10, "word": "pineapple", "color": Color("ffd45c")},
}

# most is how many fillings it holds, tray how many a tray makes, uses how many of each filling a tray takes, times the
# shape's times in tenths, and plus what it adds on top.
const SHAPES := {
	"roll": {"word": "sausage roll", "words": "sausage rolls", "most": 1, "tray": 6, "uses": 5, "times": 13, "plus": 3},
	"pasty": {"word": "pasty", "words": "pasties", "most": 2, "tray": 4, "uses": 2, "times": 14, "plus": 0},
	"pie": {"word": "pie", "words": "pies", "most": 3, "tray": 4, "uses": 3, "times": 15, "plus": 0},
}

const CLASSIC := 2
const LOVED := 4
# Fillings that go together in each shape, by the fillings in it, sorted and joined by +. Repeats don't matter: a double
# pumpkin and chicken pie is still chicken and pumpkin. Two or three a shape, so no one set wins every time.
const PAIRINGS := {
	"roll": {"wings": LOVED, "pumpkins": CLASSIC, "tomatoes": CLASSIC},
	"pasty": {"potatoes+wings": LOVED, "potatoes+pumpkins": CLASSIC, "potatoes+radishes": CLASSIC},
	"pie": {"pumpkins+wings": LOVED, "strawberries": CLASSIC, "potatoes+tomatoes+wings": CLASSIC},
}

# A pastry keeps two days on a shelf, five in a fridge. A raw tray is meant for the oven, so it doesn't go off.
const LIFE := {"shelf": 48.0, "fridge": 120.0}
# In the oven as long as bread (a game hour on the cook clock), but it burns half an hour after it is done, not bread's three.
const BAKES := 60.0
const BURNS := 30.0

# Mince pies are for Christmas. They aren't a shape with fillings, but a thing of their own: a jar of fruit mince and a ball of dough make
# a tray, and they bake as pastries do. The mince keeps for good, and Kerr's only has it in summer.
const MINCE := "mince_pies"
const RAW_MINCE := RAW + MINCE
const FRUIT := "fruit_mince"
const MINCE_TRAY := 6
const NO_FRUIT := "No fruit mince. Kerr's sells it in Summer"

const NO_DOUGH := "No dough. Make some first: 2 flour and a block of butter, or 2 flour for plain"
const PICK_FILLING := "Pick a filling"
const TOO_MANY := "That's as many fillings as it holds"


static func id_of(shape: String, fillings: Array, plain := false) -> String:
	var sorted := fillings.duplicate()
	sorted.sort()
	return PREFIX + shape + "_" + "_".join(sorted) + ("_" + PLAIN if plain else "")


static func raw_of(id: String) -> String:
	return RAW + id


static func is_pastry(item: String) -> bool:
	return item.begins_with(PREFIX) or item.begins_with(RAW + PREFIX)


static func is_baked(item: String) -> bool:
	return item.begins_with(PREFIX)


# A pastry or a mince pie, for everywhere the two are treated the same.
static func is_a_bake(item: String) -> bool:
	return is_baked(item) or item == MINCE


static func is_raw(item: String) -> bool:
	return item.begins_with(RAW + PREFIX)


# {shape, fillings, plain} from an id, raw or baked, or {} for anything else.
static func parts_of(item: String) -> Dictionary:
	if not is_pastry(item):
		return {}
	var bits := item.trim_prefix(RAW).trim_prefix(PREFIX).split("_")
	var plain := bits[-1] == PLAIN
	var fillings: Array = Array(bits.slice(1, bits.size() - (1 if plain else 0)))
	return {"shape": bits[0], "fillings": fillings, "plain": plain}


# Whether a shape can hold these: between 1 and its most, every one from the list. Order doesn't matter.
static func can_hold(shape: String, fillings: Array) -> bool:
	return SHAPES.has(shape) and fillings.size() >= 1 and fillings.size() <= SHAPES[shape].most \
		and fillings.all(func(filling): return filling is String and FILLINGS.has(filling))


# CLASSIC, LOVED or 0.
static func pairing(shape: String, fillings: Array) -> int:
	var kinds := []
	for filling in fillings:
		if not filling in kinds:
			kinds.append(filling)
	kinds.sort()
	return PAIRINGS.get(shape, {}).get("+".join(kinds), 0)


# The price of one, in whole dollars, worked out in tenths so every PC gets the same.
static func worth(shape: String, fillings: Array, plain := false) -> int:
	var kind: Dictionary = SHAPES[shape]
	var tenths: int = fillings.reduce(func(sum, filling): return sum + int(FILLINGS[filling].worth), 0) * int(kind.times)
	tenths += (pairing(shape, fillings) + int(kind.plus)) * 10
	return (tenths * (9 if plain else 10) + 50) / 100


# What a tray takes: the dough, and USES of each filling for each time it's in the set.
static func takes(shape: String, fillings: Array, dough: String) -> Dictionary:
	var out := {dough: 1}
	for filling in fillings:
		out[filling] = out.get(filling, 0) + int(SHAPES[shape].uses)
	return out


# "chicken & double pumpkin", "chicken, potato & tomato": the fillings in list order, a repeat said once.
static func filling_words(fillings: Array) -> String:
	var words := []
	for filling in FILLINGS:
		var many := fillings.count(filling)
		if many > 0:
			words.append(("double " if many == 2 else "triple " if many == 3 else "") + FILLINGS[filling].word)
	if words.size() == 1:
		return words[0]
	return ", ".join(words.slice(0, -1)) + " & " + words[-1]


# {one, many} for a pastry: "chicken & pumpkin pie", "plain-crust chicken & pumpkin pies", "unbaked ...".
static func names(shape: String, fillings: Array, plain: bool, raw: bool) -> Dictionary:
	var front := ("unbaked " if raw else "") + ("plain-crust " if plain else "") + filling_words(fillings) + " "
	return {"one": front + SHAPES[shape].word, "many": front + SHAPES[shape].words}


static func _big(words: String) -> String:
	return words.left(1).to_upper() + words.substr(1)


# Every set a shape can hold, each sorted: one filling, then two, then three, in alphabetical order, repeats allowed.
static func sets(most: int) -> Array:
	var kinds: Array = FILLINGS.keys()
	kinds.sort()
	var out := []
	for size in range(1, most + 1):
		_pick(kinds, 0, size, [], out)
	return out


static func _pick(kinds: Array, from: int, left: int, so_far: Array, out: Array) -> void:
	if left == 0:
		out.append(so_far)
		return
	for i in range(from, kinds.size()):
		_pick(kinds, i, left - 1, so_far + [kinds[i]], out)


# [shape, fillings, plain] for every pastry, in the order they're made.
static func _every() -> Array:
	var out := []
	for shape in SHAPES:
		for fillings in sets(SHAPES[shape].most):
			for plain in [false, true]:
				out.append([shape, fillings, plain])
	return out


# Every baked pastry, then every raw one, for Things.ITEMS: named, priced and tagged.
static func items() -> Dictionary:
	var baked := {}
	var raw := {}
	for each in _every():
		var shape: String = each[0]
		var id := id_of(shape, each[1], each[2])
		var words := names(shape, each[1], each[2], false)
		baked[id] = {"name": _big(words.many), "one": words.one, "many": words.many, "price": worth(shape, each[1], each[2]),
			"tags": ["Food", TAG]}
		var raw_words := names(shape, each[1], each[2], true)
		raw[raw_of(id)] = {"name": _big(raw_words.many), "one": raw_words.one, "many": raw_words.many, "tags": [TAG]}
	return baked.merged(raw)


static func baked_ids() -> Array:
	return _every().map(func(each): return id_of(each[0], each[1], each[2]))


static func raw_ids() -> Array:
	return baked_ids().map(raw_of)


# For Ages.LIVES.
static func lives() -> Dictionary:
	var out := {}
	for id in baked_ids():
		out[id] = LIFE
	out[MINCE] = LIFE
	return out


# For Baking.BAKES: a whole tray goes in, and comes out baked.
static func bakes() -> Dictionary:
	var out := {}
	for each in _every():
		var id := id_of(each[0], each[1], each[2])
		var tray: int = SHAPES[each[0]].tray
		out[raw_of(id)] = {"needs": tray, "makes": id, "gives": tray, "bakes": BAKES, "burns": BURNS}
	out[RAW_MINCE] = {"needs": MINCE_TRAY, "makes": MINCE, "gives": MINCE_TRAY, "bakes": BAKES, "burns": BURNS}
	return out


# The butter version's id, for the shared log of pairings found: a pairing's found whichever dough it's in, and a double or triple of a filling is the same find as one.
static func found_id(shape: String, fillings: Array) -> String:
	var kinds := []
	for filling in fillings:
		if not filling in kinds:
			kinds.append(filling)
	return id_of(shape, kinds, false)
