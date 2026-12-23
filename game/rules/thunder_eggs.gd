class_name ThunderEggs
extends RefCounted

# Thunder eggs: knobbly balls of stone out of the hill (see Deposits.EGG), with banded agate inside. One that's split clean comes home as a
# whole pair, and most others as one good half. They're for showing off, or selling, and nothing needs any. How each looks inside is its
# coloring, and the last is the rarest.

const COLORINGS: Array[String] = ["blue", "honey", "red", "smoky", "opal"]
const RAREST := 4
# How likely one's the rarest by the mouth, and from HillMaker.FAR_OFF tiles away on.
const RARE := Vector2(0.04, 0.16)


static func coloring_of(luck: RandomNumberGenerator, first: Vector2i) -> int:
	return RAREST if luck.randf() < lerpf(RARE.x, RARE.y, HillMaker.far_off(first)) else luck.randi() % RAREST


# The item: one good half, or a whole pair.
static func item(coloring: int, is_pair: bool) -> String:
	return "%s_egg_%s" % [COLORINGS[coloring], "pair" if is_pair else "half"]


# Every one of them.
static func items() -> Array[String]:
	var out: Array[String] = []
	for is_pair: bool in [false, true]:
		for i in COLORINGS.size():
			out.append(item(i, is_pair))
	return out


# {"coloring", "is_pair"} for one of those, or {}.
static func about(what: String) -> Dictionary:
	var parts := what.split("_egg_")
	return {"coloring": COLORINGS.find(parts[0]), "is_pair": parts[1] == "pair"} if parts.size() == 2 and parts[0] in COLORINGS else {}
