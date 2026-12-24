class_name Garden
extends RefCounted

# Soil and what's growing in it: state.soil is {cell: {what, planted, from, ready, left, by}}. what is a crop, or "" for bare soil.
# It grows by the day, from one morning to the next, so nothing has to be sent while it does. planted is the day it went in,
# from is when this lot of it started, ready is when it can be picked, and left is how many more times. watered is the last day
# it was watered and dry is how many dry days it has had in a row. A crop that dry for too long has dead set on it. Bare soil can
# have worn, how worn it is, and claimed, the day one of us dug it.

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
	return soil.merged({"from": day, "ready": day + Things.CROPS[soil.what].again, "left": soil.left - 1, "watered": day, "dry": 0}, true)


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


# How many tiles of each can be picked on this day.
static func ripe(state: Dictionary, day: int) -> Dictionary:
	var out := {}
	for soil in state.soil.values():
		if is_ripe(soil, day):
			out[soil.what] = out.get(soil.what, 0) + 1
	return out
