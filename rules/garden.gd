class_name Garden
extends RefCounted

# Soil and what's growing in it: state.soil is {cell: {what, planted, from, ready, left, by}}. what is a crop, or "" for bare soil.
# It grows by the day, from one morning to the next, so nothing has to be sent while it does. planted is the day it went in,
# from is when this lot of it started, ready is when it can be picked, and left is how many more times.

const BARE := {"what": ""}
# The looks of it, from what's only just been planted to ripe.
const STAGES := 4


static func is_planted(soil: Dictionary) -> bool:
	return soil.get("what", "") != ""


static func is_ripe(soil: Dictionary, day: int) -> bool:
	return is_planted(soil) and day >= soil.ready


static func days_left(soil: Dictionary, day: int) -> int:
	return maxi(soil.ready - day, 0)


static func stage(soil: Dictionary, day: int) -> int:
	if is_ripe(soil, day):
		return STAGES - 1
	# What's been picked already has its leaves.
	if soil.from > soil.planted:
		return 2
	return 0 if day <= soil.planted else 1 if (day - soil.from) * 2 <= soil.ready - soil.from else 2


static func plant(what: String, day: int, by := "") -> Dictionary:
	return {"what": what, "by": by, "planted": day, "from": day, "ready": day + Things.CROPS[what].days, "left": Things.CROPS[what].get("times", 1)}


# What's there once it's been picked.
static func picked(soil: Dictionary, day: int) -> Dictionary:
	if soil.left <= 1:
		return BARE.duplicate()
	return soil.merged({"from": day, "ready": day + Things.CROPS[soil.what].again, "left": soil.left - 1}, true)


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
