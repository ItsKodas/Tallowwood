class_name Garden
extends RefCounted

# Soil and what's growing in it: state.soil is {cell: {what, planted, from, ready, left, by}}. what is a crop, or "" for bare soil.
# It grows by the day, from one morning to the next, so nothing has to be sent while it does. planted is the day it went in,
# from is when this lot of it started, ready is when it can be picked, and left is how many more times. watered is the last day
# it was watered and dry is how many dry days it has had in a row. A crop that dry for too long has dead set on it. Bare soil can
# have worn, how worn it is, and claimed, the day one of us dug it.
# For how good it comes out (care), parched is how many nights this lot of it stood dry that count against it, and tended is set once a
# player's watered it. Neither is there till it's needed.

const BARE := {"what": ""}
# The day a crop was last watered, for one that hasn't been yet.
const NEVER := -1
# The looks of it, from what's only just been planted to ripe.
const STAGES := 4
# How worn bare soil is, in soil.worn: it loses its rows a stage at a time while nothing's in it (see Watering.morning), and past
# ROUGH it's gone. Rough soil has to be hoed again before anything's planted.
const FRESH := 0
const SETTLING := 1
const ROUGH := 2
# What comes off a crop's care for a night it stood dry, for a day it stood ripe, and the most that waiting ripe can. One no player had
# a hand in is never worth more than UNTENDED.
const PARCHED := 0.2
const LATE := 0.05
const MOST_LATE := 0.2
const UNTENDED := 0.8


static func is_planted(soil: Dictionary) -> bool:
	return soil.get("what", "") != ""


# Bare, and not too worn.
static func can_plant(soil: Dictionary) -> bool:
	return not is_planted(soil) and soil.get("worn", FRESH) < ROUGH


# Bare soil one of us has just dug or cleared. Staff leave it alone for the rest of that day, in case there's a plan for it.
static func dug(by: String, day: int) -> Dictionary:
	return {"what": "", "by": by, "claimed": day}


static func is_claimed(soil: Dictionary, day: int) -> bool:
	return soil.get("claimed", 0) == day


static func is_ripe(soil: Dictionary, day: int) -> bool:
	return is_planted(soil) and not is_dead(soil) and day >= soil.ready


static func is_dead(soil: Dictionary) -> bool:
	return soil.get("dead", false) == true


# Planted, alive and not yet ripe.
static func is_growing(soil: Dictionary, day: int) -> bool:
	return is_planted(soil) and not is_dead(soil) and day < soil.ready


static func is_wilted(soil: Dictionary) -> bool:
	return is_planted(soil) and not is_dead(soil) and soil.get("dry", 0) >= Water.WILTS_FROM


# The soil at the end of the day. A crop that's watered goes on as it was; one that's dry waits a day, and if somebody's about
# to see it, it gets a dry day counted too, until it dies. Ripe and dead ones stay as they are.
static func overnight(soil: Dictionary, day: int, is_watered: bool, counts: bool) -> Dictionary:
	var out := soil.duplicate()
	if not is_growing(soil, day):
		return out
	if is_watered:
		out.dry = 0
		return out
	out.ready = soil.ready + 1
	if counts:
		out.dry = soil.get("dry", 0) + 1
		out.parched = soil.get("parched", 0) + 1
		if out.dry >= Water.DIES_AT:
			out.dead = true
	return out


# Bare soil after a night it wore: a stage further on, or null once it's ordinary ground again.
static func wear(soil: Dictionary) -> Variant:
	var worn: int = soil.get("worn", FRESH) + 1
	return {"what": "", "worn": worn} if worn <= ROUGH else null


# Puts right what a save from before watering, or a broken one, leaves out. Soil from before it wore is fresh.
static func fill_in(soil: Dictionary, day: int) -> void:
	if soil.has("worn") and (is_planted(soil) or not soil.worn is int or soil.worn <= FRESH or soil.worn > ROUGH):
		soil.erase("worn")
	if soil.has("claimed") and (is_planted(soil) or not soil.claimed is int):
		soil.erase("claimed")
	if not is_planted(soil):
		return
	if not soil.get("watered") is int:
		soil.watered = day
	if not soil.get("dry") is int or soil.dry < 0:
		soil.dry = 0
	if soil.has("dead") and not soil.dead is bool:
		soil.erase("dead")
	if soil.has("parched") and (not soil.parched is int or soil.parched < 0):
		soil.erase("parched")
	if soil.has("tended") and not soil.tended is bool:
		soil.erase("tended")


static func days_left(soil: Dictionary, day: int) -> int:
	return maxi(soil.ready - day, 0)


# How far on it looks. That goes by how many days it has left, not how long it's been in, so a crop that's waited for water
# looks no further on than it is.
static func stage(soil: Dictionary, day: int) -> int:
	if is_ripe(soil, day):
		return STAGES - 1
	# What's been picked already has its leaves.
	if soil.from > soil.planted:
		return 2
	if day <= soil.planted:
		return 0
	var grows: int = Things.CROPS[soil.what].days
	return 1 if days_left(soil, day) * 2 >= grows else 2


# Seeds go in dry, so they want watering the day they're planted.
static func plant(what: String, day: int, by := "") -> Dictionary:
	return {"what": what, "by": by, "planted": day, "from": day, "ready": day + Things.CROPS[what].days, "left": Things.CROPS[what].get("times", 1),
		"watered": NEVER, "dry": 0}


# What's there once it's been picked.
static func picked(soil: Dictionary, day: int) -> Dictionary:
	if soil.left <= 1:
		return BARE.duplicate()
	var out := soil.merged({"from": day, "ready": day + Things.CROPS[soil.what].again, "left": soil.left - 1, "watered": day, "dry": 0}, true)
	# The next lot starts with full marks.
	out.erase("parched")
	out.erase("tended")
	return out


# This soil once a player's watered it.
static func watered(soil: Dictionary, day: int) -> Dictionary:
	return soil.merged({"watered": day, "tended": true}, true)


# How well a ripe crop was looked after, from 0 to 1, if it's picked today. A player picking it is a hand in it too.
static func care(soil: Dictionary, day: int, is_by_staff := false) -> float:
	var out := maxf(1.0 - PARCHED * soil.get("parched", 0) - minf(LATE * maxi(day - soil.ready, 0), MOST_LATE), 0.0)
	return minf(out, UNTENDED) if is_by_staff and not soil.get("tended", false) else out


# The stamp for it as it's picked: it's whoever planted it's, whoever picks it. Wheat carries none.
static func mark(state: Dictionary, soil: Dictionary, is_by_staff := false) -> Dictionary:
	if Trades.of_item(soil.what) != Trades.GROWER:
		return {}
	return Trades.mark(state, soil.get("by", ""), Trades.GROWER, care(soil, state.day, is_by_staff))


# Which crop this grows into, or "".
static func crop_of(seeds: String) -> String:
	for what in Things.CROPS:
		if Things.CROPS[what].seed == seeds:
			return what
	return ""


static func is_soil(one: Variant) -> bool:
	if not one is Dictionary or not one.get("what") is String:
		return false
	return one.what == "" or Things.CROPS.has(one.what) and ["planted", "from", "ready", "left"].all(func(field): return one.get(field) is int)


# What a crop's tiles are called in a line: {what: how many tiles}, most first, as "tomatoes on 3 tiles, lettuces on 1 tile". Past so many
# kinds the rest are only counted, if most isn't 0.
static func on_tiles(many: Dictionary, most := 0) -> String:
	var kinds := many.keys()
	kinds.sort_custom(func(a, b): return many[a] > many[b] or many[a] == many[b] and a < b)
	var said := kinds.slice(0, most) if most > 0 else kinds
	var out := ", ".join(said.map(func(what): return "%s on %d %s" % [Things.ITEMS[what].name.to_lower(), many[what], "tile" if many[what] == 1 else "tiles"]))
	return out if said.size() == kinds.size() else "%s and %d more %s" % [out, kinds.size() - said.size(), "crop" if kinds.size() - said.size() == 1 else "crops"]


# {what: how many tiles} of every one that is_so (a Callable given the tile and its soil).
static func count(state: Dictionary, is_so: Callable) -> Dictionary:
	var out := {}
	for cell: Vector2i in state.soil:
		var soil: Dictionary = state.soil[cell]
		if is_planted(soil) and is_so.call(cell, soil):
			out[soil.what] = out.get(soil.what, 0) + 1
	return out


# Every ripe tile of the same crop joined side to side to this one, that can_reach (a Callable given a tile), the nearest first, up to most.
static func patch(state: Dictionary, cell: Vector2i, can_reach: Callable, most: int) -> Array:
	var what: String = state.soil.get(cell, {}).get("what", "")
	var out := [cell]
	var at := 0
	while at < out.size() and out.size() < most:
		for way: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
			var next: Vector2i = out[at] + way
			var soil: Dictionary = state.soil.get(next, {})
			if out.size() < most and not next in out and soil.get("what", "") == what and is_ripe(soil, state.day) and can_reach.call(next):
				out.append(next)
		at += 1
	return out


# How many tiles of each can be picked on this day.
static func ripe(state: Dictionary, day: int) -> Dictionary:
	var out := {}
	for soil in state.soil.values():
		if is_ripe(soil, day):
			out[soil.what] = out.get(soil.what, 0) + 1
	return out
