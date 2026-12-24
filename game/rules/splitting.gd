class_name Splitting
extends RefCounted

# How a deposit's split (see Deposits for where it is in the rock): a light finds its crack a third at a time, wedges go in along it, and
# they're struck until each is gold, or till the rock gives out. Then it falls open, and a few swings of a pickaxe collect what's in it.
# Nothing here ticks: see Digging for the host's side, and DepositLook, WedgeStrip and MineHands for what's seen and done.
#
# state.mine.deposits is {its first tile: what's been done to it}, only for those anything has been: {"seen", "wedges", "blows", "groans",
# "is_down", "gives", "left", "by"}. seen is {third: true}, and wedges [{"spot", "driven", "is_over", "jam", "by"}] in the order they go along
# the crack, where is_over is for one that's been driven past gold, and jam is how many more clicks one stuck in a hollow takes to work
# loose. gives is what's in it once it's down (see gives), and left how many swings it takes to collect. Its by is everyone who's helped:
# whoever lit any of its crack, or set or struck a wedge.

# By Deposits' sizes: how many wedges each takes, how many lumps are in it at most, how many spots a wedge could go in, and how many swings
# collect it.
const WANTS: Array[int] = [3, 4, 5]
const MOST: Array[int] = [3, 5, 8]
const SPOTS: Array[int] = [5, 6, 7]
const COLLECTS: Array[int] = [3, 4, 5]
# How many of the spots are hollow, at least and at most.
const HOLLOWS := Vector2i(1, 2)

# How many blows the rock takes for each of its wedges. When they're used up it cracks as it stands.
const BLOWS_EACH := 3
# How many clicks a wedge stuck in a hollow takes to work loose.
const JAMS := 3
# What a blow's worth, and how far one wedge can be ahead of the next along that isn't gold yet before the rock groans.
const LIGHT := 1
const HEAVY := 3
const AHEAD := 4
# The groan it cracks on, and how long whoever made one can't strike for, in seconds.
const GROANS := 2
const WAITS := 3.0
const NEEDS := Vector2i(4, 7)
# What a wedge that's gone past gold counts for, against 1 for one that's just gold.
const OVER := 0.5

# A thunder egg gives a whole pair if it splits clean, a good half with its wedges this far in, and otherwise it's gravel.
const GRAVEL := 0
const HALF := 1
const PAIR := 2
const HALF_FROM := 0.6

# What went wrong with a blow, or had one crack short: see trouble.
const TOO_HARD := "too hard"
const ALREADY_IN := "already in"
const TOO_FAR_AHEAD := "too far ahead"
const OUT_OF_BLOWS := "out of blows"
const ONE_BENT := "one bent"

# What there is to do at one.
const READ := "read"
const WEDGE := "wedge"
const STRIKE := "strike"
const COLLECT := "collect"

static var _shapes := {}


# One nobody's touched.
static func fresh() -> Dictionary:
	return {"seen": {}, "wedges": [], "blows": 0, "groans": 0, "is_down": false, "gives": 0, "left": 0, "by": []}


# What's been done to the one with this first tile.
static func at(state: Dictionary, first: Vector2i) -> Dictionary:
	return state.get("mine", {}).get("deposits", {}).get(first, fresh())


# What one's like inside, the same on every PC: {"path", "spots", "wants", "blows", "most", "kind", "size", "coloring"}. path is the crack, as points along it
# from 0 to 1 and across it from 0 to 1. spots are where a wedge could go, {"at", "is_hollow", "needs"}, wants is how many
# wedges it takes, blows how many blows, most how many lumps, and coloring which of ThunderEggs' an egg is.
static func shape(state: Dictionary, first: Vector2i) -> Dictionary:
	return shape_of(state.mine.number, first, Mine.kind(first))


static func shape_of(number: int, first: Vector2i, byte: int) -> Dictionary:
	var key := [number, first, byte]
	if _shapes.has(key):
		return _shapes[key]
	if _shapes.size() > 60:
		_shapes.clear()
	var kind := Deposits.kind_of(byte)
	var size := Deposits.size_of(byte)
	var luck := RandomNumberGenerator.new()
	luck.seed = hash([number, first, "split"])
	var path := PackedVector2Array()
	# It wanders, with a jog in it here and there, as a crack in rock does. A zigzag looks drawn on.
	var high := luck.randf_range(0.35, 0.65)
	var drift := luck.randf_range(-0.03, 0.03)
	for i in 25:
		path.append(Vector2(i / 24.0, high))
		drift = clampf(drift + luck.randf_range(-0.03, 0.03) + (0.5 - high) * 0.05, -0.05, 0.05)
		var jog := luck.randf_range(-0.13, 0.13) if luck.randf() < 0.22 else luck.randf_range(-0.015, 0.015)
		high = clampf(high + drift + jog, 0.2, 0.8)
	var spots := []
	var places := SPOTS[size]
	for i in places:
		spots.append({"at": (i + 0.5 + luck.randf_range(-0.18, 0.18)) / places, "is_hollow": false, "needs": luck.randi_range(NEEDS.x, NEEDS.y)})
	for i in luck.randi_range(HOLLOWS.x, HOLLOWS.y):
		var solid := spots.filter(func(one: Dictionary) -> bool: return not one.is_hollow)
		solid[luck.randi() % solid.size()].is_hollow = true
	_shapes[key] = {
		"path": path, "spots": spots, "wants": WANTS[size], "blows": WANTS[size] * BLOWS_EACH, "most": MOST[size], "kind": kind, "size": size,
		"coloring": ThunderEggs.coloring_of(luck, first) if kind == Deposits.EGG else 0,
	}
	return _shapes[key]


# How far across the rock the crack is, this much of the way along it.
static func crack_at(about: Dictionary, along: float) -> float:
	var path: PackedVector2Array = about.path
	var far := clampf(along, 0.0, 1.0) * (path.size() - 1)
	var i := mini(int(far), path.size() - 2)
	return lerpf(path[i].y, path[i + 1].y, far - i)


# What there is to do next at one.
static func stage(work: Dictionary, about: Dictionary) -> String:
	if work.is_down:
		return COLLECT
	if work.seen.size() < Deposits.THIRDS:
		return READ
	return STRIKE if set_in(work) >= about.wants and work.wedges.all(func(one: Dictionary) -> bool: return one.jam <= 0) else WEDGE


# How many wedges are in solid rock.
static func set_in(work: Dictionary) -> int:
	return work.wedges.filter(func(one: Dictionary) -> bool: return one.jam <= 0).size()


# Where in its wedges the one at a spot is, or -1.
static func wedge_at(work: Dictionary, spot: int) -> int:
	return work.wedges.find_custom(func(one: Dictionary) -> bool: return one.spot == spot)


# Whether one's in as far as it goes.
static func is_gold(wedge: Dictionary, about: Dictionary) -> bool:
	return wedge.jam <= 0 and wedge.driven >= about.spots[wedge.spot].needs


# Whether one's in and went in just right. One that's been driven past gold is bent, and only counts for OVER.
static func is_right(wedge: Dictionary, about: Dictionary) -> bool:
	return is_gold(wedge, about) and not wedge.is_over


# What was wrong with a blow on the wedge at a spot, or "": why the rock groaned, or why it's cracked with less in it than there could be.
static func trouble(before: Dictionary, after: Dictionary, about: Dictionary, spot: int, worth: int) -> String:
	var i := wedge_at(before, spot)
	if i < 0 or after.is_down and is_clean(after, about):
		return ""
	if after.is_down and after.groans < GROANS:
		return ONE_BENT if after.wedges.all(func(one: Dictionary) -> bool: return is_gold(one, about)) else OUT_OF_BLOWS
	var did := blow(before, about, i, worth)
	if did.is_over:
		return ALREADY_IN if is_gold(before.wedges[i], about) else TOO_HARD
	return TOO_FAR_AHEAD if did.groans else ""


static func blows_left(work: Dictionary, about: Dictionary) -> int:
	return maxi(about.blows - work.blows, 0)


# What a blow on a wedge would do: {"driven", "is_over", "groans"}. The rock groans if it goes past gold, or leaves the wedge too far ahead
# of the next one along, either way, that isn't gold yet. i is its place in the wedges.
static func blow(work: Dictionary, about: Dictionary, i: int, worth: int) -> Dictionary:
	var needs: int = about.spots[work.wedges[i].spot].needs
	var to: int = work.wedges[i].driven + worth
	return {"driven": mini(to, needs), "is_over": to > needs, "groans": to > needs or lead(work, about, i, mini(to, needs)) >= AHEAD}


# How far ahead of its neighbours that aren't gold a wedge is, once it's been driven this far.
static func lead(work: Dictionary, about: Dictionary, i: int, driven: int) -> int:
	var most := 0
	for other: int in [i - 1, i + 1]:
		if other >= 0 and other < work.wedges.size() and not is_gold(work.wedges[other], about):
			most = maxi(most, driven - work.wedges[other].driven)
	return most


# It after that blow. It splits once every wedge is gold, and cracks as it stands on its last groan, or its last blow.
static func struck(work: Dictionary, about: Dictionary, i: int, worth: int) -> Dictionary:
	var out := work.duplicate(true)
	var did := blow(work, about, i, worth)
	out.wedges[i].driven = did.driven
	out.wedges[i].is_over = work.wedges[i].is_over or did.is_over
	out.blows += 1
	if did.groans:
		out.groans += 1
	if out.groans >= GROANS or out.blows >= about.blows or out.wedges.all(func(one: Dictionary) -> bool: return is_gold(one, about)):
		out.merge({"is_down": true, "gives": gives(out, about), "left": COLLECTS[about.size]}, true)
	return out


# How well it's been wedged, from 0 to 1: the average of all it takes. A gold one's 1, one partly in is that much of it, one never hit is
# nothing, and one that's gone past gold is OVER.
static func evenness(work: Dictionary, about: Dictionary) -> float:
	var sum := 0.0
	for one: Dictionary in work.wedges:
		if one.jam <= 0:
			sum += OVER if one.is_over else float(one.driven) / about.spots[one.spot].needs
	return sum / about.wants


# What it would give if it cracked as it is now: how many lumps, or for an egg GRAVEL, HALF or PAIR.
static func gives(work: Dictionary, about: Dictionary) -> int:
	# A hair over, so that an exact half always rounds up.
	var share := evenness(work, about) + 0.0001
	if about.kind == Deposits.EGG:
		return PAIR if share >= 1.0 else HALF if share >= HALF_FROM else GRAVEL
	return clampi(roundi(about.most * share), 1, about.most)


# Whether every wedge went in just right.
static func is_clean(work: Dictionary, about: Dictionary) -> bool:
	return evenness(work, about) > 0.999


# How many can have their wedges out at one.
static func at_once(about: Dictionary) -> int:
	return 3 if about.size == Deposits.LARGE else 2


# Who's working at one.
static func on_it(state: Dictionary, first: Vector2i) -> Array:
	var on: Dictionary = state.get("mine", {}).get("on", {})
	return on.keys().filter(func(name: String) -> bool: return on[name] == first)


# Finding the crack.

# A light finds it from this near, no further than this to either side of where it points, in tiles and degrees, and it has to stay on
# a third of it for this long, in seconds. So one sweep along it finds the lot.
const LIT_WITHIN := 5.0
const LIT_AHEAD := 5.0
const SEEN_AFTER := 0.05
# How much of the length of its foot the crack goes along the top, by kind, as that's where anyone runs a light. An egg's rounder.
const ON_TOP: Array[float] = [0.85, 0.65, 0.85, 0.85]


# Where the middle of a third of its crack is, on the ground.
static func third_at(first: Vector2i, byte: int, third: int) -> Vector2:
	var tiles := Rect2(Deposits.tiles(first, byte))
	var off := ((third + 0.5) / Deposits.THIRDS - 0.5) * (Deposits.SIZES[Deposits.size_of(byte)].x - Deposits.OFF_EDGE[Deposits.kind_of(byte)] * 2.0) * ON_TOP[Deposits.kind_of(byte)]
	return tiles.get_center() + (Vector2(off, 0.0) if Deposits.turn_of(byte) == 0 else Vector2(0.0, off))


# Whether someone's light is on a third of its crack. person is {"at", "facing"}, in the mine's own cells.
static func is_lighting(state: Dictionary, name: String, person: Dictionary, first: Vector2i, byte: int, third: int) -> bool:
	var holder: Dictionary = state.get("people", {}).get(name, {})
	if not holder.get("light_on", false) or not Homestead.has_flashlight(holder):
		return false
	var away: Vector2 = third_at(first, byte, third) - person.at
	return away.length() <= LIT_WITHIN and away.length() > 0.05 and absf(rad_to_deg(angle_difference(person.facing, away.angle()))) <= LIT_AHEAD \
		and Mine.clear_line(person.at, person.at + away)


# On opening a save. Whether what's been done to a deposit makes sense for it.
static func is_sound(work: Variant, about: Dictionary) -> bool:
	var whole := fresh()
	if not work is Dictionary or not whole.keys().all(func(field: String) -> bool: return typeof(work.get(field)) == typeof(whole[field])):
		return false
	if not work.seen.keys().all(func(i: Variant) -> bool: return i is int and i >= 0 and i < Deposits.THIRDS) or not work.by.all(func(name: Variant) -> bool: return name is String):
		return false
	if work.blows < 0 or work.blows > about.blows or work.groans < 0 or work.groans > GROANS or work.is_down != (work.left > 0) or work.left > COLLECTS[about.size]:
		return false
	if work.gives < 0 or work.gives > (PAIR if about.kind == Deposits.EGG else about.most) or not work.is_down and (work.groans >= GROANS or work.blows >= about.blows):
		return false
	var last := -1
	for one: Variant in work.wedges:
		if not one is Dictionary or not one.get("spot") is int or not one.get("driven") is int or not one.get("is_over") is bool or not one.get("jam") is int or not one.get("by") is String:
			return false
		if one.spot <= last or one.spot >= about.spots.size() or one.driven < 0 or one.driven > about.spots[one.spot].needs:
			return false
		if one.jam < 0 or one.jam > JAMS or (one.jam > 0) != about.spots[one.spot].is_hollow:
			return false
		last = one.spot
	return set_in(work) <= about.wants and (work.wedges.is_empty() or work.seen.size() == Deposits.THIRDS)
