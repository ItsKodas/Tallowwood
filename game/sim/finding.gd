class_name Finding
extends RefCounted

# Three in the morning, with someone still in town or at the mine. They pass out where they are, and one of the locals comes along
# with a flashlight, has a word, and drives them home: Bert in town, Glenys at the mine. Then the day ends as it always does. The
# clock stands still for it, though Wal's cabs drive on (see now). The host's only, apart from what's static.
#
# state.finding is the scenes there are, [] when there are none. Everyone who dropped near enough to be found together has one:
#   place: where, in Places.
#   by: who finds them.
#   who: everyone they find in that place, for the words, and near: those lying here.
#   way: the spots they walk along to them, in the place's own cells. The last is a step short.
#   at: where the one they walk up to is lying.
#   says: which of their lines it is, and then: which way the words in the black end.
#   is_short: whether this game's seen them come for someone before. Then it's over sooner.
# state.finders is kept for good: {who: which line they said last}, for everyone who's ever come.
# Each PC plays it by its own clock from when it hears of it, so all of it's worked out from how long that's been. Whoever's lying there
# has {"out": {at, late}}: see Rescue.is_late. Where there's only room to lie one way, it has that facing as well.

const BY := {Town.IN_TOWN: "Bert", Mine.IN_MINE: "Glenys"}
# Where each comes from: Bert's out of his shop, and Glenys along the track.
const COMES_FROM := {Town.IN_TOWN: Vector2i(32, 15), Mine.IN_MINE: Vector2i(33, 60)}
# How many tiles of the way they come from, the first time and after, and the least that's worth seeing.
const TILES := 6
const TILES_SHORT := 3
const TILES_AT_LEAST := 3
# Anyone this many tiles' walk from someone is found with them.
const TOGETHER := 6
# More than it is from where Glenys comes from to anywhere in the yard.
const TO_THE_MOUTH := 60
const STOPS_SHORT := 1.3
# How far someone lying down reaches either way.
const HALF := 0.75
const SPEED := 2.4
# In real seconds: down they go, and their eyes shut, then open again on someone coming.
const DROPS := 0.6
const SHUTS := 0.4
const WALKS_FROM := 1.2
const OPENS := 0.5
# Once they're there: a look, and what they say, and then the black, with its words.
const FULL := {"looks": 0.3, "says": 2.6, "fades": 0.8, "dark": 2.6}
# After the first time, they're talking before they've quite got there.
const SHORT := {"looks": -0.4, "says": 2.2, "fades": 0.5, "dark": 1.1}

const NOBODY_YET := -1

var _since := 0.0
# Who's had enough of it.
var _skipped := {}
var _land: WeakRef


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


static func scenes(in_state: Dictionary) -> Array:
	return in_state.get("finding", [])


static func is_on(in_state: Dictionary) -> bool:
	return not scenes(in_state).is_empty()


# The scene someone's lying in, or {}.
static func scene_of(in_state: Dictionary, name: String) -> Dictionary:
	for scene: Dictionary in scenes(in_state):
		if name in scene.near and Homestead.where_of(in_state, name) == scene.place and Rescue.is_late(in_state.people.get(name, {})):
			return scene
	return {}


# How long the walk is, in tiles.
static func _long(scene: Dictionary) -> float:
	var out := 0.0
	for i in range(1, scene.way.size()):
		out += scene.way[i - 1].distance_to(scene.way[i])
	return out


static func _times(scene: Dictionary) -> Dictionary:
	return SHORT if scene.get("is_short", false) else FULL


# When, from the start, they speak, it starts to go black, and it's over.
static func says_from(scene: Dictionary) -> float:
	return WALKS_FROM + _long(scene) / SPEED + _times(scene).looks


static func fades_from(scene: Dictionary) -> float:
	return says_from(scene) + _times(scene).says


static func lasts(scene: Dictionary) -> float:
	return fades_from(scene) + _times(scene).fades + _times(scene).dark


# How far it's gone black at the end, from 0 to 1, for whoever's found and for everyone at the stop.
static func goes_black(scene: Dictionary, since: float) -> float:
	return smoothstep(0.0, _times(scene).fades, since - fades_from(scene))


# The one that's on for longest, which the stop goes by.
static func longest(in_state: Dictionary) -> Dictionary:
	return scenes(in_state).reduce(func(best, scene): return scene if lasts(scene) > lasts(best) else best)


# Whether everyone's eyes have been shut by then, for what mustn't be seen to go: Wal's cab at the rank, which would be over them.
static func have_shut(since: float) -> bool:
	return since >= DROPS + SHUTS


# How black it is for whoever's found, from 0 to 1.
static func darkness(scene: Dictionary, since: float) -> float:
	var shut := smoothstep(DROPS, DROPS + SHUTS, since) * (1.0 - smoothstep(WALKS_FROM, WALKS_FROM + OPENS, since))
	return maxf(shut, goes_black(scene, since))


# Where whoever finds them is by then: {at, facing}, or {} while nobody's come yet.
static func finder_at(scene: Dictionary, since: float) -> Dictionary:
	if not have_shut(since):
		return {}
	var left := maxf(since - WALKS_FROM, 0.0) * SPEED
	var way: Array = scene.way
	for i in range(1, way.size()):
		var each: float = way[i - 1].distance_to(way[i])
		if left < each:
			return {"at": way[i - 1].lerp(way[i], left / each), "facing": (way[i] - way[i - 1]).angle()}
		left -= each
	return {"at": way[-1], "facing": (scene.at - way[-1]).angle()}


# It's three. If anyone's in town or at the mine, they're all found first: gives whether there's that to wait for. Whoever's in a cab
# rides on home, and isn't sore, nor's anyone only just home, and whoever else is up at the stop drops where they are too, so nobody can lie
# down once it's struck.
func starts() -> bool:
	var home := _home()
	var state := home.state
	# Whoever the dark's got to is found along with everyone else.
	home.fading.wake_all()
	if not BY.keys().any(func(place): return not _up_in(place).is_empty()):
		return false
	home.today.rode_home = home.today.get("rode_home", []) + home.taxi.riders()
	var all := []
	var found := []
	for place: String in BY:
		var who := _up_in(place)
		if who.is_empty():
			continue
		found.append({"by": BY[place], "place": place, "who": who})
		for name: String in who:
			_drop(name, place)
		all.append_array(_scenes_in(place, who))
	# In case it's all played again from a save: the morning's card still says.
	home.today.found = found
	for name: String in _up_in(Town.STOP):
		if not name in home.today.rode_home:
			_drop(name, Town.STOP)
	_since = 0.0
	_skipped.clear()
	home.change({"do": "clock", "hour": state.hour, "cook": state.get("cook_clock", 0.0)})
	home.change({"do": "finding", "scenes": all})
	home.taxi.leave_now()
	return true


# The time for Wal's cabs, in Pages.now units: while everyone else's stands still, theirs goes on.
func now() -> float:
	return Pages.now(_home().state) + (_since / Day.SECONDS_AN_HOUR if is_on(_home().state) else 0.0)


# Everyone here in a place and still on their feet.
func _up_in(place: String) -> Array:
	var home := _home()
	return home.connected().filter(func(name): return Homestead.where_of(home.state, name) == place and home.has_spot(name) \
		and not home.state.people[name].asleep and not Rescue.is_out(home.state.people[name]))


func _drop(name: String, place: String) -> void:
	drop(name, place, {"late": true})


# Someone passes out where they are, letting go of all they were doing. why is what their out says about it: see Rescue.
func drop(name: String, place: String, why: Dictionary) -> void:
	var home := _home()
	if place == Mine.IN_MINE:
		home.digging.let_go_of_deposit(name)
	home.larks.forget(name)
	home.put_out_of_hand(name)
	var at := Places.to_local(place, home.spot_of(name))
	if place == Town.STOP:
		at.y = maxf(at.y, Rescue.LANDS)
	var blocked := home.in_the_way() if place == Town.STOP else Places.blocked(place)
	var out := lies(Walking.way_out(at, blocked), blocked)
	home.set_person(name, {"out": out.merged(why), "asleep": false, "bed": 0, "seat": {}, "lark": {}})


# Where someone who dropped at a spot lies: {at}, and facing if there's only room for them one way, as in a tunnel they've dug. If
# there's none at all right there, it's the middle of the tile.
static func lies(spot: Vector2, blocked: Obstacles) -> Dictionary:
	for at: Vector2 in [spot, spot.floor() + Vector2.ONE * 0.5]:
		var ways := range(4).map(func(i): return i * PI / 4.0).filter(func(way: float) -> bool:
			return [-1.0, -0.5, 0.5, 1.0].all(func(part: float) -> bool: return Walking.is_free(at + Vector2.from_angle(way) * part * HALF, blocked)))
		if ways.size() == 4:
			return {"at": at}
		if not ways.is_empty():
			return {"at": at, "facing": ways[0]}
	return {"at": spot}


# A scene for everyone in a place who dropped near each other. It's whoever's least far along the way in that's walked up to.
func _scenes_in(place: String, who: Array) -> Array:
	var state := _home().state
	var blocked := Places.blocked(place)
	var spots := {}
	for name: String in who:
		spots[name] = state.people[name].out.at
	var way_in := _way_in(place)
	var left := who.duplicate()
	left.sort_custom(func(a, b): return _from_way_in(place, way_in, Vector2i(spots[a].floor())) < _from_way_in(place, way_in, Vector2i(spots[b].floor())))
	var by: String = BY[place]
	var last: int = state.get("finders", {}).get(by, NOBODY_YET)
	var lines := range(FoundWords.SAYS[by].size()).filter(func(i): return i != last)
	var says: int = lines[randi() % lines.size()]
	var then := randi() % FoundWords.AND_THEN.size()
	var out := []
	while not left.is_empty():
		var first: Vector2 = spots[left[0]]
		var walk := _steps_from(Vector2i(first.floor()), blocked, {}, TOGETHER)
		var is_near := func(name: String) -> bool: return name == left[0] or walk.has(Vector2i(spots[name].floor()))
		var near := left.filter(is_near)
		left = left.filter(func(name): return not name in near)
		var way := way_to(state, place, first, TILES if last == NOBODY_YET else TILES_SHORT)
		out.append({"place": place, "by": by, "who": who, "near": near, "at": first, "way": way, "says": says, "then": then, "is_short": last != NOBODY_YET})
	return out


# How many tiles' walk everywhere in a place is from where they come in. Not much further than the mouth of the mine: there could be miles
# of tunnel past that. See _from_way_in.
static func _way_in(place: String) -> Dictionary:
	return _steps_from(COMES_FROM[place], Places.blocked(place), {}, TO_THE_MOUTH if place == Mine.IN_MINE else Mine.FAR)


# How far along the way in a tile is, for which of two is further.
static func _from_way_in(place: String, way_in: Dictionary, cell: Vector2i) -> int:
	if place == Mine.IN_MINE and Mine.steps_out(cell) > 0:
		return TO_THE_MOUTH + Mine.steps_out(cell)
	return way_in.get(cell, Mine.FAR)


# How many tiles' walk everywhere is from a tile, never through avoid, for as far as within.
static func _steps_from(from: Vector2i, blocked: Obstacles, avoid: Dictionary, within: int) -> Dictionary:
	var out := {from: 0}
	var next: Array[Vector2i] = [from]
	var i := 0
	while i < next.size():
		var cell := next[i]
		i += 1
		if out[cell] >= within:
			break
		for side: Vector2i in Plot.SIDES:
			var beside := cell + side
			if not out.has(beside) and not avoid.has(beside) and blocked.can_walk_on(beside) and blocked.is_open_any(cell, beside):
				out[beside] = out[cell] + 1
				next.append(beside)
	return out


# The end of the way to someone lying at a spot, a few tiles of it: always open floor, and never over a lantern that's standing on it.
# They come from the way in, unless a lantern's in the way of that too near to them to see anyone come.
static func way_to(in_state: Dictionary, place: String, at: Vector2, tiles := TILES) -> Array:
	var blocked := Places.blocked(place)
	var to := Vector2i(at.floor())
	var avoid := _standing_lanterns(in_state) if place == Mine.IN_MINE else {}
	avoid.erase(to)
	var steps := _steps_from(to, blocked, avoid, tiles)
	var way_in := _way_in(place)
	var from := to
	for cell: Vector2i in steps:
		if _from_way_in(place, way_in, cell) < _from_way_in(place, way_in, from):
			from = cell
	if steps[from] < TILES_AT_LEAST:
		for cell: Vector2i in steps:
			if steps[cell] > steps[from]:
				from = cell
	var cells := [from]
	while cells[-1] != to:
		var here: Vector2i = cells[-1]
		cells.append(_nearer(here, steps, blocked))
	var way := cells.map(func(cell: Vector2i) -> Vector2: return Vector2(cell) + Vector2.ONE * 0.5)
	way[-1] = at
	return _short_of(_straightened(way, place, avoid), at)


# The tile beside this one that's a step nearer.
static func _nearer(cell: Vector2i, steps: Dictionary, blocked: Obstacles) -> Vector2i:
	for side: Vector2i in Plot.SIDES:
		if steps.get(cell + side, Mine.FAR) == steps[cell] - 1 and blocked.is_open_any(cell + side, cell):
			return cell + side
	return cell


static func _standing_lanterns(in_state: Dictionary) -> Dictionary:
	var out := {}
	var all := Lanterns.all(in_state)
	for cell: Vector2i in all:
		if all[cell] % Lanterns.DARK == Lanterns.STANDS:
			out[cell] = true
	return out


# Cuts the corners off where there's room to, as anyone would.
static func _straightened(way: Array, place: String, avoid: Dictionary) -> Array:
	var out := [way[0]]
	var i := 0
	while i < way.size() - 1:
		var next := i + 1
		for further in range(way.size() - 1, i + 1, -1):
			if _is_clear(way[i], way[further], place, avoid):
				next = further
				break
		out.append(way[next])
		i = next
	return out


static func _is_clear(from: Vector2, to: Vector2, place: String, avoid: Dictionary) -> bool:
	var blocked := Places.blocked(place)
	var many := ceili(from.distance_to(to) / 0.2)
	for i in many + 1:
		var spot := from.lerp(to, float(i) / maxi(many, 1))
		if avoid.has(Vector2i(spot.floor())) or i > 0 and i < many and not Walking.is_free(spot, blocked):
			return false
	return true


# The way up to where it first comes this near whoever's lying there, so they stop beside them.
static func _short_of(way: Array, at: Vector2) -> Array:
	var out := [way[0]]
	for i in range(1, way.size()):
		var there := Geometry2D.segment_intersects_circle(way[i - 1], way[i], at, STOPS_SHORT)
		if there >= 0.0:
			out.append(way[i - 1].lerp(way[i], there))
			return out
		if way[i].distance_to(at) <= STOPS_SHORT:
			return out
		out.append(way[i])
	return out


# Whether it's over: every scene's played, or everyone still lying in one has skipped it or gone.
func step(seconds: float) -> bool:
	_since += seconds
	var state := _home().state
	if scenes(state).all(func(scene): return _since >= lasts(scene)):
		return true
	return _home().connected().all(func(name): return _skipped.has(name) or scene_of(state, name).is_empty())


func skip(name: String) -> String:
	if scene_of(_home().state, name).is_empty():
		return Homestead.NONSENSE
	_skipped[name] = true
	return ""
