class_name Slabs
extends RefCounted

# The slabs of rock at the ends of the mine, which people split for copper ore: the loose rock's knocked off, the crack's found by
# lights from the side and chalked, wedges go in along it and are struck until each sings, and what comes away is broken up. Nothing
# here ticks: see Digging for the host's side, and SlabLook, WedgeStrip and MineHands for what's seen and done.
#
# state.mine is {"slabs": {face: slab}, "took": {player: {"day", "lumps"}}, "owed": {name: lumps}, "on": {name: face}, "lease", "number",
# "hill", "hits": {tile: swings}, "lanterns": {tile: way}, "old": {tile: what}}. Each tile's its cell. The hill's the rock itself, and number what it's made from (see Hill), hits how many swings each
# tile that's been started on has had, which is never saved, lanterns are Lanterns' and old is OldWorks'. A face is its place in Mine.FACES. took is the lumps each player's had on which day, by Unlocks.player_of, or their name when that's empty. owed is what
# didn't fit in someone's bag, and on is who's working at which face, which is never saved.
#
# A slab is {"n", "loose", "seen", "chalked", "wedges", "groans", "is_down", "is_short", "left", "by", "back_at"}. n is its number, which no other
# slab ever has, and what it's like inside comes from that (see shape). loose is how many swings the loose rock's had, chalked
# {stretch: true}, and wedges [{"spot", "driven", "jam", "by"}] in the order they go along the crack, where jam is how many more clicks
# one stuck in a hollow takes to work loose. left is how many swings are left once it's down. Its by is everyone who's helped. Once
# it's gone it's kept, for its number, and back_at is when on the cook clock there's a new one.

const ORE := "copper_ore"
# How many lumps each player gets in a day.
const A_DAY := 12
# How many lumps a slab gives if it splits clean, or if it snaps short. Either way there's a stone too.
const CLEAN := 3
const SHORT := 2
const STONES := 1
const FIELDS: Array[String] = ["slabs", "took", "owed", "on", "lease", "number", "hill", "hits", "lanterns", "old"]

# How many swings of a pickaxe clear one, and break it up.
const LOOSE := 3
const BREAKS := 4
# One that snapped short comes away in a heap and takes more, or snapping them on purpose would be quicker than going gently.
const BREAKS_SHORT := 7
# How many clicks a wedge stuck in a hollow takes to work loose.
const JAMS := 3
# What a blow's worth, and how far one wedge can be ahead of the next along that isn't singing yet before the slab groans.
const LIGHT := 1
const HEAVY := 3
const AHEAD := 4
# The groan it snaps on.
const GROANS := 2
const NEEDS := Vector2i(4, 7)
# How many can have their wedges out at one slab.
const AT_ONCE := 2
# How long a face is bare, in seconds on the cook clock.
const AGAIN_IN := 30.0
# In each chamber: how many spots are hollow, and how many wedges are wanted. The chamber that's harder to read wants fewer.
const HOLLOWS: Array[Vector2i] = [Vector2i(1, 2), Vector2i(2, 3)]
const WANTS: Array[Vector2i] = [Vector2i(4, 5), Vector2i(3, 4)]

# A light shows a crack from this near, turned no further than this from the slab, and from this far off square on to it, in tiles
# and degrees. From FAINT_FROM it begins to show.
const LIT_WITHIN := 5.0
const LIT_AHEAD := 32.0
const FAINT_FROM := 30.0
const SHOWS_FROM := 45.0
const SHOWS_TO := 85.0
# How long one light has to be on a side, in seconds, before its crack's seen for good. Friends' lights add up.
const SEEN_AFTER := 0.9
# What the host allows besides, as what it knows is a moment old.
const KIND_BY := 10.0
const KIND_TILES := 0.9
# A light has to clear the wall by this much to fall on the slab.
const OFF_WALL := 0.3

# What there is to do at a slab.
const CLEAR := "clear"
const READ := "read"
const WEDGE := "wedge"
const STRIKE := "strike"
const BREAK := "break"

static var _shapes := {}


static func none() -> Dictionary:
	return {"slabs": {}, "took": {}, "owed": {}, "on": {}, "lease": false, "number": 0, "hill": {}, "hits": {}, "lanterns": {}, "old": {}}


# A slab nobody's touched.
static func fresh(n: int) -> Dictionary:
	return {"n": n, "loose": 0, "seen": {}, "chalked": {}, "wedges": [], "groans": 0, "is_down": false, "is_short": false, "left": 0, "by": [], "back_at": 0.0}


# A bare face, until a new slab comes up on it.
static func bare(n: int, back_at: float) -> Dictionary:
	return fresh(n).merged({"back_at": back_at}, true)


# A number no slab here has had.
static func next_n(state: Dictionary) -> int:
	var most := 0
	for slab: Dictionary in state.mine.slabs.values():
		most = maxi(most, slab.n)
	return most + 1


# The slab on a face now, or {} if there's none there.
static func at(state: Dictionary, face: int) -> Dictionary:
	var slab: Dictionary = state.get("mine", {}).get("slabs", {}).get(face, {})
	return slab if not slab.is_empty() and slab.back_at <= 0.0 else {}


# What a slab's like inside, the same on every PC: {"path", "stretches", "spots", "wants"}. path is the crack, as points across the slab
# from 0 to 1 and down it from 0 to 1. stretches are {"from", "to", "side"}: which part of the way across, and whether it shows from the
# "left" or the "right", as someone facing the slab has them. There's always one of each. spots are where a wedge could go,
# {"at", "is_hollow", "needs"}, and wants is how many wedges it takes.
static func shape(state: Dictionary, face: int, n: int) -> Dictionary:
	return shape_of(int(state.get("number", 0)), Mine.FACES[face].end, n)


static func shape_of(number: int, end: int, n: int) -> Dictionary:
	var key := [number, end, n]
	if _shapes.has(key):
		return _shapes[key]
	if _shapes.size() > 40:
		_shapes.clear()
	var luck := RandomNumberGenerator.new()
	luck.seed = number * 1000003 + n * 31 + end * 7
	var path := PackedVector2Array()
	# It wanders, with a jog in it here and there, as a crack in rock does. A zigzag looks drawn on.
	var high := luck.randf_range(0.35, 0.65)
	var drift := luck.randf_range(-0.03, 0.03)
	for i in 25:
		path.append(Vector2(i / 24.0, high))
		drift = clampf(drift + luck.randf_range(-0.03, 0.03) + (0.5 - high) * 0.05, -0.05, 0.05)
		var jog := luck.randf_range(-0.13, 0.13) if luck.randf() < 0.22 else luck.randf_range(-0.015, 0.015)
		high = clampf(high + drift + jog, 0.2, 0.8)
	var many := 3 if luck.randf() < 0.35 else 2
	var is_left := luck.randf() < 0.5
	var stretches := []
	var from := 0.0
	for i in many:
		var to := 1.0 if i == many - 1 else (i + 1.0) / many + luck.randf_range(-0.07, 0.07)
		stretches.append({"from": from, "to": to, "side": "left" if is_left else "right"})
		is_left = not is_left
		from = to
	var spots := []
	var places := luck.randi_range(6, 7)
	for i in places:
		spots.append({"at": (i + 0.5 + luck.randf_range(-0.18, 0.18)) / places, "is_hollow": false, "needs": luck.randi_range(NEEDS.x, NEEDS.y)})
	var hollows := luck.randi_range(HOLLOWS[end].x, HOLLOWS[end].y)
	var order := range(places)
	for i in hollows:
		var pick := luck.randi_range(i, places - 1)
		var was: int = order[i]
		order[i] = order[pick]
		order[pick] = was
		spots[order[i]].is_hollow = true
	var wants := mini(luck.randi_range(WANTS[end].x, WANTS[end].y), places - hollows)
	_shapes[key] = {"path": path, "stretches": stretches, "spots": spots, "wants": wants}
	return _shapes[key]


# How far down the slab the crack is, this much of the way across.
static func crack_at(slab_shape: Dictionary, across: float) -> float:
	var path: PackedVector2Array = slab_shape.path
	var along := clampf(across, 0.0, 1.0) * (path.size() - 1)
	var i := mini(int(along), path.size() - 2)
	return lerpf(path[i].y, path[i + 1].y, along - i)


# What there is to do next at a slab, or "" with no slab there.
static func stage(slab: Dictionary, slab_shape: Dictionary) -> String:
	if slab.is_empty() or slab.back_at > 0.0:
		return ""
	if slab.is_down:
		return BREAK
	if slab.loose < LOOSE:
		return CLEAR
	if slab.chalked.size() < slab_shape.stretches.size():
		return READ
	return STRIKE if set_in(slab) >= slab_shape.wants and slab.wedges.all(func(one): return one.jam <= 0) else WEDGE


# How many wedges are in solid rock.
static func set_in(slab: Dictionary) -> int:
	return slab.wedges.filter(func(one): return one.jam <= 0).size()


# Where in a slab's wedges the one at a spot is, or -1.
static func wedge_at(slab: Dictionary, spot: int) -> int:
	return slab.wedges.find_custom(func(one): return one.spot == spot)


static func sings(wedge: Dictionary, slab_shape: Dictionary) -> bool:
	return wedge.jam <= 0 and wedge.driven >= slab_shape.spots[wedge.spot].needs


# What a blow on a wedge would do: {"driven", "groans"}. The slab groans if it goes past what the wedge needs, or leaves it too far
# ahead of the next one along, either way, that isn't singing yet. i is its place in the slab's wedges.
static func blow(slab: Dictionary, slab_shape: Dictionary, i: int, worth: int) -> Dictionary:
	var needs: int = slab_shape.spots[slab.wedges[i].spot].needs
	var to: int = slab.wedges[i].driven + worth
	return {"driven": mini(to, needs), "groans": to > needs or lead(slab, slab_shape, i, mini(to, needs)) >= AHEAD}


# How far ahead of its neighbours that aren't singing a wedge is, once it's been driven this far.
static func lead(slab: Dictionary, slab_shape: Dictionary, i: int, driven: int) -> int:
	var most := 0
	for other: int in [i - 1, i + 1]:
		if other >= 0 and other < slab.wedges.size() and not sings(slab.wedges[other], slab_shape):
			most = maxi(most, driven - slab.wedges[other].driven)
	return most


# The slab after that blow. It splits once they all sing, and snaps short on its last groan.
static func struck(slab: Dictionary, slab_shape: Dictionary, i: int, worth: int) -> Dictionary:
	var out := slab.duplicate(true)
	var did := blow(slab, slab_shape, i, worth)
	out.wedges[i].driven = did.driven
	if did.groans:
		out.groans += 1
	if out.groans >= GROANS:
		out.merge({"is_down": true, "is_short": true, "left": BREAKS_SHORT}, true)
	elif out.wedges.all(func(one): return sings(one, slab_shape)):
		out.merge({"is_down": true, "left": BREAKS}, true)
	return out


# How well the crack on a face shows from each side, {"left", "right"} from 0 to 1, by everyone's lights. It's all there at 1, and
# what's under that is only a hint of it. people is {name: {"at", "facing"}} in the mine's own cells.
static func raked(state: Dictionary, people: Dictionary, face: int) -> Dictionary:
	var out := {"left": 0.0, "right": 0.0}
	for name: String in people:
		var one := _rakes(state, name, people[name], face, false)
		if one[1] > 0.0:
			out[one[0]] = maxf(out[one[0]], one[1])
	return out


# How long each side's had a light showing its crack fully, {"left", "right"} in seconds, this much later. Every light on it counts, and
# with none on it, it goes as it came.
static func lit_for(had: Dictionary, state: Dictionary, people: Dictionary, face: int, seconds: float) -> Dictionary:
	var lights := {"left": 0, "right": 0}
	for name: String in people:
		var one := _rakes(state, name, people[name], face, false)
		if one[1] >= 1.0:
			lights[one[0]] += 1
	var out := {}
	for side: String in lights:
		out[side] = clampf(had.get(side, 0.0) + seconds * (lights[side] if lights[side] > 0 else -1), 0.0, SEEN_AFTER)
	return out


# Whether someone's light alone shows any of it fully. is_kind is for the host, which hears where everyone is a moment late.
static func is_raking(state: Dictionary, name: String, person: Dictionary, face: int, is_kind := false) -> bool:
	return _rakes(state, name, person, face, is_kind)[1] >= 1.0


# [which side they're on, how well it shows from there].
static func _rakes(state: Dictionary, name: String, person: Dictionary, face: int, is_kind: bool) -> Array:
	var about: Dictionary = Mine.FACES[face]
	var out_way: Vector2 = about.out
	var away: Vector2 = person.at - about.at
	var side := "left" if away.dot(Vector2(-out_way.y, out_way.x)) > 0.0 else "right"
	var by := KIND_BY if is_kind else 0.0
	if not state.get("people", {}).get(name, {}).get("light_on", false) or not Homestead.has_light(state, name):
		return [side, 0.0]
	if away.length() < 0.05 or away.length() > LIT_WITHIN + (KIND_TILES if is_kind else 0.0):
		return [side, 0.0]
	if absf(rad_to_deg(angle_difference(person.facing, (-away).angle()))) > LIT_AHEAD + by:
		return [side, 0.0]
	var off := absf(rad_to_deg(out_way.angle_to(away)))
	if off < FAINT_FROM - by or off > SHOWS_TO + by or not Mine.clear_line(person.at, about.at + out_way * OFF_WALL):
		return [side, 0.0]
	return [side, 1.0 if off >= SHOWS_FROM - by else 0.2 + 0.4 * (off - FAINT_FROM + by) / (SHOWS_FROM - FAINT_FROM)]


# The stretches that can be chalked: a light's been on them for long enough since the slab came up.
static func showing(slab: Dictionary) -> Array:
	return slab.seen.keys().filter(func(i): return not slab.chalked.has(i))


# Who's working at a face.
static func on_it(state: Dictionary, face: int) -> Array:
	var on: Dictionary = state.get("mine", {}).get("on", {})
	return on.keys().filter(func(name): return on[name] == face)


# Whose lumps someone's are: their player's, or for whoever has none, their name's.
static func taker(state: Dictionary, name: String) -> String:
	var player := Unlocks.player_of(state, name)
	return player if player != "" else name


# How many more lumps someone can have today.
static func left_today(state: Dictionary, name: String) -> int:
	var took: Dictionary = state.mine.took.get(taker(state, name), {})
	return maxi(A_DAY - (took.lumps if took.get("day") == state.day else 0), 0)


# On opening a save. One with no mine, or whose hill can't be kept, gets a new one here, with whatever lease and slabs it had. Nobody can keep one
# from before the hill went on for ever. Anything that makes no sense goes. Nobody's at a slab yet, no tile's half dug, and only today's lumps
# count. Gives how many lanterns people had hung in one that's gone, or -1 if there wasn't one.
static func drop_bad(state: Dictionary) -> int:
	var mine: Variant = state.get("mine")
	var hung := -1
	var out := none()
	out.number = int(state.get("number", 0))
	if mine is Dictionary:
		if mine.get("number") is int:
			out.number = mine.number
		out.hill = Hill.unpack(mine.get("hill"), out.number)
		out.lanterns = Lanterns.good(mine.get("lanterns"), out.hill)
		out.old = OldWorks.good(mine.get("old"), out.hill)
		out.lease = mine.get("lease") is bool and mine.lease
		if mine.get("slabs") is Dictionary:
			for face: Variant in mine.slabs:
				if face is int and face >= 0 and face < Mine.FACES.size() and _is_slab(state, face, mine.slabs[face]):
					var slab: Dictionary = mine.slabs[face]
					# Never bare for longer than it should be, however the clock's changed.
					slab.back_at = minf(slab.back_at, float(state.get("cook_clock", 0.0)) + AGAIN_IN)
					out.slabs[face] = slab
		if mine.get("took") is Dictionary:
			for player: Variant in mine.took:
				var took: Variant = mine.took[player]
				if player is String and took is Dictionary and took.get("day") is int and took.day == state.get("day") and took.get("lumps") is int and took.lumps > 0:
					out.took[player] = took
		if mine.get("owed") is Dictionary:
			for name: Variant in mine.owed:
				if name is String and mine.owed[name] is int and mine.owed[name] > 0:
					out.owed[name] = mine.owed[name]
	if out.hill.is_empty():
		if mine is Dictionary:
			hung = Lanterns.hung_in(mine.get("lanterns"))
		out.hill = Hill.start(out.number)
		out.old = {}
		out.lanterns = Lanterns.first()
	state.mine = out
	return hung


static func _is_slab(state: Dictionary, face: int, slab: Variant) -> bool:
	if not slab is Dictionary:
		return false
	var whole := fresh(1)
	if not whole.keys().all(func(field): return typeof(slab.get(field)) == typeof(whole[field])) or slab.n <= 0 or not is_finite(slab.back_at):
		return false
	if slab.back_at > 0.0:
		return true
	var about := shape(state, face, slab.n)
	if slab.loose < 0 or slab.loose > LOOSE or slab.groans < 0 or slab.groans > GROANS or slab.is_down != (slab.left > 0) or slab.left > (BREAKS_SHORT if slab.is_short else BREAKS):
		return false
	if not slab.is_down and slab.groans >= GROANS or not slab.by.all(func(name): return name is String):
		return false
	if not (slab.chalked.keys() + slab.seen.keys()).all(func(i): return i is int and i >= 0 and i < about.stretches.size()):
		return false
	var last := -1
	for one: Variant in slab.wedges:
		if not one is Dictionary or not one.get("spot") is int or not one.get("driven") is int or not one.get("jam") is int or not one.get("by") is String:
			return false
		if one.spot <= last or one.spot >= about.spots.size() or one.driven < 0 or one.driven > about.spots[one.spot].needs:
			return false
		if one.jam < 0 or one.jam > JAMS or (one.jam > 0) != about.spots[one.spot].is_hollow:
			return false
		last = one.spot
	return set_in(slab) <= about.wants


# The one change for everything in state.mine, on every PC: {"do": "mine", "field": one of FIELDS, "key", "value"}. A null value takes
# that key out. With no key, value is the whole field. A tile dug out is {"field": "hill", "key": tile, "old"}, and opens any hollow it breaks
# into, with old what's in there (see OldWorks). A new block of the hill is {"field": "hill", "block", "value": its rock}, for before
# anyone can see or dig that far. What's changed on a slab also says what did it, for the pictures and sounds:
# "did" is what (see Digging._show), "by" who, and the rest is Digging's to say.
static func apply(state: Dictionary, change: Dictionary) -> void:
	var mine: Dictionary = state.get_or_add("mine", none())
	if change.field == "hill":
		_apply_hill(mine, change)
	elif not change.has("key"):
		mine[change.field] = change.value.duplicate(true) if change.value is Dictionary else change.value
	elif change.value == null:
		mine[change.field].erase(change.key)
	else:
		mine[change.field][change.key] = change.value.duplicate(true) if change.value is Dictionary else change.value


# Mine keeps the hill too, for everything that asks what's rock.
static func _apply_hill(mine: Dictionary, change: Dictionary) -> void:
	if change.has("block"):
		mine.hill[change.block] = change.value.duplicate()
		Mine.add_block(change.block, change.value)
		return
	if not change.has("key"):
		mine.hill = change.value.duplicate(true)
		Mine.use(mine.hill)
		return
	var opened := Hill.opens(mine.hill, change.key)
	for cell in opened:
		Hill.open_up(mine.hill, cell)
		mine.hits.erase(cell)
	mine.old.merge(change.get("old", {}))
	Mine.open_up(opened)
