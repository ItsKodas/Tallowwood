class_name Jobs
extends RefCounted

# The list of jobs my character works through in build mode, in the order it'll do them. Only my own PC has it. Each job is
# kept by where it is, and whether it's done is read from the land, never from what the host answered.
# A job is {kind, place, why, in_budget, serial}. why is "" unless it's waiting, and in_budget is whether it's still done once
# I've stepped out of build mode. serial is new for every job, so an answer from the host finds the job it was for. One
# that's been held up and woken to try again also has later: it waits till there's nothing else to do. squeeze is
# Builder's, for one with parked cars in the way.

# Build a planned floor, wall, door or window. place: {at}.
const PIECE := "piece"
# Start a planned build. place: the build's place, as place_of gives it.
const WANT := "want"
# Finish something half built.
const FINISH := "finish"
# Take a build down.
const TAKE_DOWN := "take_down"
# Take a floor, wall, door or window down. place: {at, what}.
const TAKE_PIECE := "take_piece"
# Clear soil, or what's growing in it. place: {cell, what}, with what growing there when it was asked.
const CLEAR_SOIL := "clear_soil"
# Work at a planned move: packing it up where it is, then setting it up where it's going. place: {move}, the move's id.
const SHIFT := "shift"

# How far inside the host's reach my character stands, so a step to one side never puts it out of reach.
const STAND_IN := 0.5
# How far my character keeps from both ends of a planned move it's working at: further than the host counts anyone as in
# the way of what lands, so it never holds up its own move.
const CLEAR_OF_MOVE := Walking.ELBOW + 0.1

# Waiting reasons of my own, and the words on the job sheet.
const CANT_GET_THERE := "Can't get there"
const FAR_STORAGE := "%s in storage too far away: carry some"
const WALKING := "walking"
const FETCHING := "fetching %s"
const BUILDING := "building"
const STOPPED := "Stopped while you were away"
const COUNTDOWN := "Stopping in %d s: move the mouse"
# Bigger batches than this go along the rows, back and forth, rather than nearest first, which would take too long.
const MOST_NEAREST := 64

# How far from a job, in tiles, something that's changed may have cleared the way for it: about as far as my character stands
# from it, or a car space is long.
const NEAR := 4
# What waiting never changes. Everything else that's held up is tried again.
const _FOR_GOOD := [Homestead.NONSENSE, Unlocks.LOCKED, Water.STAYS, Mailbox.STAYS]
const _NO_ROOM := [Homestead.NO_ROOM, Homestead.NO_ROOM_YET]
# A job the host's turned down is worth walking back to after this long, in seconds, then twice as long each time, up to the
# most.
const WAIT_FIRST := 3.0
const WAIT_MOST := 90.0
const _SHORT := {
	Homestead.CLEAR_IT: "clear the land", Homestead.NOT_CLEAR: "something in the way", Homestead.SOMEONE_THERE: "someone there",
	Carpentry.FLOOR_FIRST: "floor first", Carpentry.WALLS_FIRST: "walls first", Farming.GROWING: "crop growing",
	Carpentry.NO_FIRES: "campfire there", Carpentry.ON_A_FLOOR: "floor there", Carpentry.MOVE_IT_FIRST: "move what's on it",
	CANT_GET_THERE: "can't get there", Homestead.TOO_FAR: "can't reach", Homestead.BEHIND_WALL: "can't reach",
	Hung.NO_ROOF: "no roof there", Hung.NO_WALL: "no wall there", Hung.ROOF_FIRST: "roof first", Hung.WALL_FIRST: "wall first",
	Parking.GRAVEL_FIRST: "gravel first", Parking.SPACE_ON_IT: "car space on it", Homestead.PICK_IT_UP: "pick up first",
	Homestead.NOT_EMPTY: "empty it first", Homestead.BIN_NOT_EMPTY: "empty it first",
	Homestead.NO_ROOM: "no room for it", Homestead.NO_ROOM_YET: "no room for it", Shifting.CALL_OFF_FIRST: "being moved",
	# What holds a planned move up.
	Homestead.SITTING: "someone sitting", Parking.PARKED_THERE: "car parked", Homestead.CARRIED: "being carried",
	Shifting.ROOF: "roof stays", Shifting.STRINGS: "lights hung there",
	Shifting.NO_FLOOR: "wall left bare", Shifting.WHATS_ON: "move what's on it", Shifting.PATH: "path there",
	Homestead.PLANNED: "planned there", Shifting.MOVE_HERE: "move planned there", Shifting.FINISH_FIRST: "finish it first",
	Shifting.ALREADY: "already moving", Shifting.CAR_PARKS: "car park piece",
}

const _BUILD_FIELDS := ["what", "cell", "turn", "at", "angle", "on", "ledge"]
const _TAKE_DOWNS := [TAKE_DOWN, TAKE_PIECE, CLEAR_SOIL]
const _PIECES := [PIECE, TAKE_PIECE]

var list: Array[Dictionary] = []
# {key: true} for what's on the list, so nothing goes on twice.
var _keys := {}
var _serial := 0


# Where a build or a planned build is, as a job keeps it. A stockpile's only a stockpile, so a job on one goes on whatever's
# chosen to go in it meanwhile.
static func place_of(build: Dictionary) -> Dictionary:
	var out := {}
	for field in _BUILD_FIELDS:
		if build.has(field):
			out[field] = build[field]
	if out.has("what"):
		out.what = _kind_of(out.what)
	return out


static func _kind_of(what: String) -> String:
	return Things.BLANK_PILE if Things.BUILDS.has(what) and Things.is_stockpile(what) else what


static func key_of(job: Dictionary) -> String:
	return "%s %s" % [job.kind, var_to_str(job.place)]


# Whether a job's on the list already.
func has(job: Dictionary) -> bool:
	return _keys.has(key_of(job))


# Adds the jobs that aren't on the list already, and says how many. A batch is one drag, or one click: it's put in order
# once, here, and never shuffled after. Anything to take down that's in the way of a job already on the list goes just
# before it. The rest go on the end: what's in the way first, then every floor, then everything else, and each of those
# nearest first, from the last job on the list, or from where I'm standing.
func add_batch(state: Dictionary, kind_places: Array, from: Vector2) -> int:
	var new: Array[Dictionary] = []
	for one: Dictionary in kind_places:
		var job := {"kind": one.kind, "place": one.place, "why": "", "in_budget": true, "serial": _next_serial()}
		var key := key_of(job)
		if _keys.has(key):
			continue
		_keys[key] = true
		new.append(job)
	var groups: Array[Array] = [[], [], []]
	for job in new:
		if job.kind in _TAKE_DOWNS:
			var before := _first_clash(job, list)
			if before >= 0:
				list.insert(before, job)
			elif _first_clash(job, new) >= 0:
				groups[0].append(job)
			else:
				groups[2].append(job)
		elif job.kind == PIECE and _is_floor(state, job):
			groups[1].append(job)
		else:
			groups[2].append(job)
	var spot := from if list.is_empty() else middle(state, list.back())
	for group in groups:
		for job in _in_order(state, group, spot):
			list.append(job)
			spot = middle(state, job)
	return new.size()


# Nearest first from spot. A big batch, like a whole floor dragged at once, goes along its rows instead, back and forth,
# starting at the end nearest spot.
static func _in_order(state: Dictionary, group: Array, spot: Vector2) -> Array:
	var middles := group.map(func(job): return middle(state, job))
	var left := range(group.size())
	var out := []
	if group.size() > MOST_NEAREST:
		var rows := {}
		for i in left:
			rows.get_or_add(floori(middles[i].y), []).append(i)
		var ys := rows.keys()
		ys.sort()
		if absf(ys.back() - spot.y) < absf(ys.front() - spot.y):
			ys.reverse()
		var is_right := true
		for y in ys:
			var row: Array = rows[y]
			row.sort_custom(func(a, b): return middles[a].x < middles[b].x if is_right else middles[a].x > middles[b].x)
			for i in row:
				out.append(group[i])
			is_right = not is_right
		return out
	while not left.is_empty():
		var best := 0
		for k in left.size():
			if spot.distance_squared_to(middles[left[k]]) < spot.distance_squared_to(middles[left[best]]):
				best = k
		var i: int = left.pop_at(best)
		out.append(group[i])
		spot = middles[i]
	return out


# The first job I'd do now, or -1. One that's waiting is skipped, and so is one that isn't in the budget once I've stepped
# out of build mode, and a piece someone else's character is already heading for, unless it's the one I'm on (doing is its
# serial) and my name comes before theirs: when two set off for one piece, one keeps it and the other moves on, so they
# neither swap back and forth nor stay paired on every piece. Two can always help on one build. One that's been held up
# before (later) comes after all the rest, so my character never goes back and forth to it between them.
func next(state: Dictionary, me: String, out_of_build: bool, doing := -1) -> int:
	var taken := {}
	var heading: Dictionary = state.get("heading", {})
	for name in heading:
		# Someone asleep or out cold isn't going anywhere, whatever they were heading for.
		var person: Dictionary = state.people.get(name, {})
		if person.is_empty() or person.get("asleep", false) or Rescue.is_out(person):
			continue
		if name != me and heading[name].has("at"):
			taken.get_or_add(heading[name].at, []).append(name)
	var held_up := -1
	for i in list.size():
		var job := list[i]
		if job.why != "" or out_of_build and not job.in_budget:
			continue
		if job.kind in _PIECES and taken.has(job.place.at) and (job.serial != doing or taken[job.place.at].any(func(name): return name < me)):
			continue
		if job.get("later", false) and job.serial != doing:
			if held_up < 0 and doing < 0:
				held_up = i
			continue
		return i
	return held_up


# Why the land won't have it just now, as far as I can tell from here, so my character needn't walk over to find out. The
# host may still say no. spots are where the others are standing.
static func land_why(state: Dictionary, me: String, job: Dictionary, spots: Array) -> String:
	match job.kind:
		PIECE:
			if state.plans.has(job.place.at):
				var at := Carpentry.first_for(state, job.place.at)
				return Carpentry.why_not(state, state.plans[at].what, at, spots)
		WANT:
			var id := _wanted_at(state, job.place)
			if id != 0:
				var why := Homestead.why_not_kept(state, state.wanted[id], spots)
				return why if why != "" else Shifts.why_not_put(state, state.wanted[id])
		TAKE_DOWN:
			var id := _build_at(state, job.place)
			if id == 0:
				return ""
			if Shifts.is_moving(state, id):
				return Shifting.CALL_OFF_FIRST
			if Homestead.carried_by(state, id) not in ["", me]:
				return Homestead.CARRIED
			# Asphalt comes up from under anything.
			if state.builds[id].what == Parking.ASPHALT:
				return ""
			if state.get("in_spaces", {}).has(id):
				return Parking.PARKED_THERE
			var why := Homestead.why_not_lift(state, id)
			return why if why != "" or Things.is_pile(state.builds[id].what) else Homestead.why_not_empty(state, id)
		TAKE_PIECE:
			return Shifting.CALL_OFF_FIRST if Shifts.is_moving(state, job.place.at) else Carpentry.why_not_take(state, job.place.at)
	return ""


func _next_serial() -> int:
	_serial += 1
	return _serial


func drop(index: int) -> void:
	_keys.erase(key_of(list[index]))
	list.remove_at(index)


func clear() -> void:
	list.clear()
	_keys.clear()


# Drops what's done. A planned build someone has started stays where it is on the list, as something to finish.
func prune(state: Dictionary) -> void:
	var kept: Array[Dictionary] = []
	var places := {}
	for job in list:
		var is_over := is_done(state, job, places)
		if is_over:
			_keys.erase(key_of(job))
			if job.kind == WANT and _build_at(state, job.place, places) != 0:
				job = {"kind": FINISH, "place": job.place, "why": "", "in_budget": job.in_budget, "serial": _next_serial()}
				is_over = is_done(state, job, places)
				if not is_over:
					_keys[key_of(job)] = true
		if not is_over:
			kept.append(job)
	list = kept


# places is for asking about a lot of jobs at once: see _id_at.
static func is_done(state: Dictionary, job: Dictionary, places: Variant = null) -> bool:
	var place: Dictionary = job.place
	match job.kind:
		PIECE:
			return not state.plans.has(place.at)
		WANT:
			return _wanted_at(state, place, places) == 0
		FINISH:
			var id := _build_at(state, place, places)
			return id == 0 or state.builds[id].get("left", 0) <= 0
		TAKE_DOWN:
			return _build_at(state, place, places) == 0
		TAKE_PIECE:
			return Carpentry.piece_at(state, place.at).get("what", "") != place.what
		CLEAR_SOIL:
			return not state.soil.has(place.cell) or state.soil[place.cell].get("what", "") != place.what
		# Moved, or called off.
		SHIFT:
			return not state.get("moves", {}).has(place.move)
	return true


# The planned build's id for a WANT, the build's for anything else that's a build, or 0.
static func id_of(state: Dictionary, job: Dictionary) -> int:
	match job.kind:
		WANT:
			return _wanted_at(state, job.place)
		FINISH, TAKE_DOWN:
			return _build_at(state, job.place)
	return 0


# Which end of a planned move still has work: 0 where it is, until it's all packed up, then 1 where it's going. -1 once
# it's gone.
static func end_of(state: Dictionary, job: Dictionary) -> int:
	var move: Dictionary = state.get("moves", {}).get(job.place.move, {})
	if move.is_empty():
		return -1
	return 0 if move.pack > 0 else 1


# The tiles of the end of a planned move that still has work, or an empty Rect2i.
static func end_rect(state: Dictionary, job: Dictionary) -> Rect2i:
	var end := end_of(state, job)
	if end < 0:
		return Rect2i()
	var ends := Shifts.ends_of(state, state.moves[job.place.move])
	return ends[end] if not ends.is_empty() else Rect2i()


# Whether my character standing here is clear of both ends of a planned move, so it's never in the way of what lands.
static func is_clear_of_move(state: Dictionary, job: Dictionary, spot: Vector2) -> bool:
	var move: Dictionary = state.get("moves", {}).get(job.place.move, {})
	if move.is_empty():
		return true
	return Shifts.ends_of(state, move).all(func(rect): return Plot.far_from(spot, rect) >= CLEAR_OF_MOVE)


# Jobs pointing at what a planned move has just moved, by where it was: every job there goes, so nobody's character takes
# down what's moved in to where it was. moved is the host's "moved" news, heard once the builds are where they've gone. A
# build moved on its own, not by a box, leaves nothing where it was, so prune drops those, and so does any job on
# something that's now gone from where it was.
func drop_moved(state: Dictionary, moved: Dictionary) -> void:
	var was: Array[Dictionary] = []
	for id in moved.ids:
		if state.builds.has(id) and moved.get("off") is Vector2i:
			was.append(Shifting.shifted(state.builds[id], -moved.off))
	var ats := {}
	for at in moved.ats:
		ats[at] = true
	var kept: Array[Dictionary] = []
	for job in list:
		var gone := false
		match job.kind:
			PIECE, TAKE_PIECE:
				gone = ats.has(job.place.at)
			WANT, FINISH, TAKE_DOWN:
				gone = was.any(func(build): return _is_at(build, job.place)) or moved.ids.has(id_of(state, job))
		if not gone:
			kept.append(job)
	list = kept
	_keys.clear()
	for job in list:
		_keys[key_of(job)] = true


# What it costs to do: only building something new costs anything.
static func cost_of(state: Dictionary, job: Dictionary) -> Dictionary:
	match job.kind:
		PIECE:
			return Things.PIECES[state.plans[job.place.at].what].cost if state.plans.has(job.place.at) else {}
		WANT:
			return Things.BUILDS[job.place.what].cost
	return {}


# Why it can't be done from what I have, before anyone walks anywhere or asks the host: "Needs ..." or "".
static func local_why(state: Dictionary, me: String, job: Dictionary) -> String:
	var cost := cost_of(state, job)
	if cost.is_empty():
		return ""
	var at := middle(state, job)
	return Carpentry.still_needs(cost, func(item): return Homestead.has_of(state, me, at, item))


# What the job sheet says for why it's waiting. When there'd be enough but it's in storage too far from the job, that's
# what it says, so it's plain what to do.
static func reason(state: Dictionary, me: String, job: Dictionary, host_why: String) -> String:
	if not host_why.begins_with("Needs "):
		return host_why
	var cost := cost_of(state, job)
	var at := middle(state, job)
	for item in cost:
		if Homestead.has_of(state, me, at, item) >= cost[item]:
			continue
		var anywhere: int = Carry.count(state.people[me], item)
		for id in state.builds:
			if state.builds[id].has("slots"):
				anywhere += Bag.count(state.builds[id].slots, item)
		if anywhere >= cost[item]:
			return FAR_STORAGE % Things.ITEMS[item].name
		break
	return host_why


# Fetching what a job's short of from storage too far from it: {id, item, many, goals}, the storage, what to take, as
# many as the jobs on the list want of it (what fits comes), and the cells to stand at for it. {} if it's not short of
# something that's in storage somewhere, or nowhere it's kept can be stood by, or it's in skip. From the back store
# first, nearest to spot first, then the shop's; never a pallet, which is for putting away. Only jobs short of it count,
# and out of build mode only those in the budget.
static func fetch_for(state: Dictionary, me: String, job: Dictionary, list: Array, spot: Vector2, blocked: Obstacles, in_build := true, skip := {}) -> Dictionary:
	var cost := cost_of(state, job)
	var at := middle(state, job)
	var item := ""
	for one in cost:
		if Homestead.has_of(state, me, at, one) < cost[one]:
			item = one
			break
	if item == "" or skip.has(item):
		return {}
	var many := 0
	for other: Dictionary in list:
		if not (other.why == "" or _is_goods(other.why) or other.serial == job.serial) or not (in_build or other.in_budget):
			continue
		var wants: int = cost_of(state, other).get(item, 0)
		if wants > 0 and Homestead.has_of(state, me, middle(state, other), item) < wants:
			many += wants
	many -= Carry.count(state.people[me], item)
	if many <= 0:
		return {}
	var ids: Array = state.builds.keys().filter(func(id):
		var build: Dictionary = state.builds[id]
		return build.has("slots") and build.get("left", 0) <= 0 and not build.what in Kitchen.PLATES_FROM and build.what != "pallet" and Bag.count(build.slots, item) > 0)
	var key := func(id: int) -> Array: return [Zones.zone_of(state, id) != 0, Plot.far_from(spot, Plot.area(state.builds[id]))]
	ids.sort_custom(func(a, b): return key.call(a) < key.call(b))
	for id in ids:
		var goals := _fetch_goals(state.builds[id], blocked)
		if not goals.is_empty():
			return {"id": id, "item": item, "many": many, "goals": goals}
	return {}


# Where my character can stand to take from this: in reach, with nothing but air between.
static func _fetch_goals(build: Dictionary, blocked: Obstacles) -> Dictionary:
	var area := Plot.area(build)
	var reach := Homestead.REACH - STAND_IN
	var out := {}
	for cell in Plot.cells(area.grow(ceili(reach) + 1)):
		if area.has_point(cell) or not Plot.can_walk_on(cell) or blocked.is_taken(cell):
			continue
		var spot := Vector2(cell) + Vector2.ONE * 0.5
		if Plot.far_from(spot, area) <= reach and Plot.is_at_side(spot, build) and Homestead.is_clear_to_build(spot, build, blocked):
			out[cell] = true
	return out


# The few words the job sheet has room for. Pointing at the line shows the whole reason.
static func short_words(why: String) -> String:
	if _SHORT.has(why):
		return _SHORT[why]
	if why.begins_with("Needs ") and why.ends_with("."):
		return "short " + why.trim_prefix("Needs ").trim_suffix(".").replace(" more ", " ")
	if not why.ends_with(" in storage too far away: carry some"):
		return "can't do it"
	# Pastries are never a build's cost, so they're skipped.
	for item in Things.ITEMS:
		if Pastries.is_pastry(item):
			continue
		if why == FAR_STORAGE % Things.ITEMS[item].name:
			return "%s too far away" % Things.ITEMS[item].name.to_lower()
	return "can't do it"


# Waiting on what I'm carrying or what's in storage, or on room to carry more.
static func _is_goods(why: String) -> bool:
	return why.begins_with("Needs ") or why.ends_with(" in storage too far away: carry some") or why in _NO_ROOM


# Lets waiting jobs try again, but only while I'm in build mode. "goods": what's in my pockets changed (near is null) or
# what's in the storage build near is; only jobs that storage is for wake, and me is for whether what I've no room for would
# go in now. "land": everything else that's held up and isn't waiting its own while, or with near only what's near those
# tiles, where something's changed, so a friend building somewhere else doesn't send my character back and forth. spot is
# where I am: something changed there may be what was keeping me in. "look": only for someone standing there, a car parked
# there or someone carrying it, which can be seen from here.
func wake(state: Dictionary, kind: String, near: Variant, in_build: bool, spot := Vector2.INF, me := "") -> void:
	if not in_build:
		return
	for job in list:
		if job.why == "":
			continue
		match kind:
			"goods":
				if not _is_goods(job.why) or near != null and near not in Homestead.storage_for(state, middle(state, job)):
					continue
				# Building uses something up each time, so this goes last, or my character would be back here after every piece.
				if job.why in _NO_ROOM:
					if has_room(state, me, job):
						_try_again(job)
				else:
					job.why = ""
			"land":
				if _is_goods(job.why) or job.why in _FOR_GOOD:
					continue
				if near == null:
					if not job.has("left"):
						_try_again(job)
				elif is_near(state, job, near) or job.why == CANT_GET_THERE and near.has_point(Vector2i(spot.floor())):
					job.erase("wait")
					job.erase("left")
					_try_again(job)
			"look":
				# The host's seen something I can't, so looking again from here says nothing.
				if job.has("left"):
					continue
				if job.why == Homestead.SOMEONE_THERE and job.kind in [PIECE, WANT] or job.why in [Parking.PARKED_THERE, Homestead.CARRIED] and job.kind == TAKE_DOWN:
					_try_again(job)


# The host's turned this one down after my character walked there, so it waits a while of its own.
static func turned_down(job: Dictionary) -> void:
	if _is_goods(job.why):
		return
	job.wait = clampf(job.get("wait", 0.0) * 2.0, WAIT_FIRST, WAIT_MOST)
	job.left = job.wait


# This long's gone by for them.
func pass_time(seconds: float) -> void:
	for job in list:
		if job.has("left"):
			job.left -= seconds
			if job.left <= 0.0:
				job.erase("left")
				if job.why != "" and job.why not in _FOR_GOOD:
					_try_again(job)


# Whether what this would give back goes in my pockets and the storage by it, as far as I can tell from here.
static func has_room(state: Dictionary, me: String, job: Dictionary) -> bool:
	var gives := {}
	var own := 0
	match job.kind:
		TAKE_DOWN:
			own = _build_at(state, job.place)
			var build: Dictionary = state.builds.get(own, {})
			if not build.is_empty() and Things.is_pile(build.what):
				# As much of it as fits comes.
				return build.slots.any(func(one): return one != null and Carry.room_for(state.people[me], one.item, one) > 0)
			if not build.is_empty():
				gives = Things.given_back(build.what)
		TAKE_PIECE:
			var piece := Carpentry.piece_at(state, job.place.at)
			if not piece.is_empty() and not piece.get("old", false):
				gives = Things.PIECES[piece.what].cost
	var pockets := Carry.copy(state.people[me])
	var over := {}
	for item in gives:
		var left := Carry.put(pockets, item, gives[item])
		if left > 0:
			over[item] = left
	if over.is_empty():
		return true
	for id in Homestead.storage_for(state, middle(state, job)):
		var what: String = state.builds[id].what
		# Nothing goes in what's coming down.
		if id == own or Things.is_loose(what):
			continue
		var slots: Array = state.builds[id].slots.duplicate(true)
		for item in over.keys():
			if Homestead.takes(what, item):
				over[item] = Bag.put(slots, item, over[item])
				if over[item] <= 0:
					over.erase(item)
	return over.is_empty()


static func is_near(state: Dictionary, job: Dictionary, tiles: Rect2i) -> bool:
	match job.kind:
		PIECE, TAKE_PIECE:
			return tiles.intersects(tiles_of(job.place.at))
		CLEAR_SOIL:
			return tiles.has_point(job.place.cell)
		SHIFT:
			var move: Dictionary = state.get("moves", {}).get(job.place.move, {})
			return not move.is_empty() and Shifts.ends_of(state, move).any(func(rect): return tiles.intersects(rect))
	return tiles.intersects(Plot.area(job.place))


# The tile a floor's on, or the two a wall's between.
static func tiles_of(at: Vector2i) -> Rect2i:
	if Edges.is_cell(at):
		return Rect2i(Edges.cell_of(at), Vector2i.ONE)
	var sides := Edges.sides(at)
	return Rect2i(sides[0], sides[1] - sides[0] + Vector2i.ONE)


# What's been held up tries again only once there's nothing else to do, so a long wait never pulls my character off other
# jobs, back and forth.
static func _try_again(job: Dictionary) -> void:
	job.why = ""
	job.later = true


# Back in build mode, everything tries again, since anything could have changed while I was away.
func wake_all() -> void:
	for job in list:
		job.why = ""
		for field in ["later", "wait", "left"]:
			job.erase(field)


# As I step out of build mode: down the list in order, each job counted against what I have and the storage near it right
# now. The jobs that fit are in, and nothing more is spent, even if a friend fills the storage. Jobs that cost nothing are
# always in.
func set_budget(state: Dictionary, me: String) -> void:
	var spent := {}
	var has := {}
	for job in list:
		var cost := cost_of(state, job)
		var at := middle(state, job)
		var key := Vector2i(at.floor())
		var fits := true
		for item in cost:
			var known: Dictionary = has.get_or_add(key, {})
			if not known.has(item):
				known[item] = Homestead.has_of(state, me, at, item)
			if known[item] - spent.get(item, 0) < cost[item]:
				fits = false
		job.in_budget = fits
		if fits:
			for item in cost:
				spent[item] = spent.get(item, 0) + cost[item]


func clear_budget() -> void:
	for job in list:
		job.in_budget = true


# The middle of where the job is, on the land.
static func middle(_state: Dictionary, job: Dictionary) -> Vector2:
	var place: Dictionary = job.place
	match job.kind:
		PIECE, TAKE_PIECE:
			return Edges.middle(place.at)
		CLEAR_SOIL:
			return Vector2(place.cell) + Vector2.ONE * 0.5
		SHIFT:
			var rect := end_rect(_state, job)
			return Vector2(rect.position) + Vector2(rect.size) * 0.5
	return Plot.middle_of(place)


# {cell: true} for where my character can stand to do this: the cells it can walk on whose middles are close enough, and,
# for a build, with nothing but air between. Never on a floor being laid or a build's own tiles, nor where a wall is going
# up. Never somewhere a wall going up would shut it in. Goals are always the middles of tiles, and a wall's strip never
# reaches a tile's middle, so nobody stands where a wall is going up.
static func goals(state: Dictionary, job: Dictionary, blocked: Obstacles) -> Dictionary:
	if job.kind == SHIFT:
		return _shift_goals(state, job, blocked)
	var place: Dictionary = job.place
	var reach := (Homestead.BUILD_REACH if job.kind in _TAKE_DOWNS else Homestead.REACH) - STAND_IN
	var at: Vector2i = Carpentry.first_for(state, place.at) if job.kind == PIECE and state.plans.has(place.at) else place.get("at", Vector2i.ZERO)
	var own := {}
	if job.kind in [WANT, FINISH, TAKE_DOWN]:
		for cell in Plot.cells_of(place):
			own[cell] = true
	elif job.kind == PIECE and Edges.is_cell(at):
		own[Edges.cell_of(at)] = true
	var shut := {}
	if job.kind == PIECE and Edges.is_edge(place.at) and state.plans.has(place.at) and Things.PIECES[state.plans[place.at].what].stops:
		shut = _shut_in_by(place.at, blocked)
	var middle := middle(state, job)
	var out := {}
	var most := ceili(reach) + 2
	var from := Vector2i(middle.floor())
	for x in range(from.x - most, from.x + most + 1):
		for y in range(from.y - most, from.y + most + 1):
			var cell := Vector2i(x, y)
			if own.has(cell) or shut.has(cell) or not Plot.can_walk_on(cell) or blocked.is_taken(cell):
				continue
			var spot := Vector2(cell) + Vector2.ONE * 0.5
			if _can_reach(state, job, at, spot, reach, blocked):
				out[cell] = true
	return out


# In build reach of the end with work left, never on the tiles of either end, so my character is never where it lands
# and never holds the move up itself. A big move is reached from anywhere round its edge, not only near its middle.
static func _shift_goals(state: Dictionary, job: Dictionary, blocked: Obstacles) -> Dictionary:
	var end := end_of(state, job)
	if end < 0:
		return {}
	var ends := Shifts.ends_of(state, state.moves[job.place.move])
	if ends.is_empty():
		return {}
	var rect: Rect2i = ends[end]
	var reach := Homestead.BUILD_REACH - STAND_IN
	var out := {}
	for cell in Plot.cells(rect.grow(ceili(reach) + 1)):
		if ends.any(func(one): return one.has_point(cell)) or not Plot.can_walk_on(cell) or blocked.is_taken(cell):
			continue
		if Plot.far_from(Vector2(cell) + Vector2.ONE * 0.5, rect) <= reach:
			out[cell] = true
	return out


static func _can_reach(_state: Dictionary, job: Dictionary, at: Vector2i, spot: Vector2, reach: float, blocked: Obstacles) -> bool:
	var place: Dictionary = job.place
	match job.kind:
		PIECE, TAKE_PIECE:
			return Pieces.far_from(spot, at) <= reach
		CLEAR_SOIL:
			var rect := Rect2i(place.cell, Vector2i.ONE)
			return Plot.far_from(spot, rect) <= reach and Homestead.is_clear_to(spot, rect, blocked)
	return Plot.far_from(spot, Plot.area(place)) <= reach and Homestead.is_clear_to_build(spot, place, blocked)


# The tiles a wall going up here would shut off from everywhere else, so nobody stands there to build it: {cell: true}, or
# nothing if it shuts nobody in. It searches out from both sides of the wall at once and stops when they meet, so a wall
# that closes nothing off costs only a few steps, and one that closes a room costs about the room.
static func _shut_in_by(at: Vector2i, blocked: Obstacles) -> Dictionary:
	var with := Obstacles.new()
	with.cells = blocked.cells
	with.grown = blocked.grown
	with.shut = blocked.shut
	with.edges = blocked.edges.duplicate()
	with.edges[at] = true
	var sides := Edges.sides(at)
	var seen: Array[Dictionary] = [{sides[0]: true}, {sides[1]: true}]
	var waiting: Array[Array] = [[sides[0]], [sides[1]]]
	while not waiting[0].is_empty() and not waiting[1].is_empty():
		for side in 2:
			var cell: Vector2i = waiting[side].pop_front()
			for step in Plot.SIDES + Plot.CORNERS:
				var to: Vector2i = cell + step
				if seen[side].has(to) or not Plot.can_walk_on(to) or not with.is_open_any(cell, to):
					continue
				if seen[1 - side].has(to):
					return {}
				seen[side][to] = true
				waiting[side].append(to)
	# The side that ran out of places is shut in, unless it's the side with the road, when the other is.
	var small := 0 if waiting[0].is_empty() else 1
	if seen[small].keys().any(func(cell): return cell.y < 0):
		return seen[1 - small]
	return seen[small]


static func _wanted_at(state: Dictionary, place: Dictionary, places: Variant = null) -> int:
	return _id_at(state.wanted, "wanted", place, places)


static func _build_at(state: Dictionary, place: Dictionary, places: Variant = null) -> int:
	return _id_at(state.builds, "builds", place, places)


# places keeps which are where, worked out the first time it's wanted, so a long list of jobs doesn't go over everything
# on the land for each of them. It's {} to start with, and only good until something changes.
static func _id_at(all: Dictionary, called: String, place: Dictionary, places: Variant) -> int:
	if places == null:
		for id in all:
			if _is_at(all[id], place):
				return id
		return 0
	if not places.has(called):
		var ids := {}
		for id in all:
			ids.get_or_add(_spot_of(all[id]), []).append(id)
		places[called] = ids
	for id in places[called].get(_spot_of(place), []):
		if _is_at(all[id], place):
			return id
	return 0


static func _spot_of(place: Dictionary) -> Variant:
	return place.get("at", place.get("cell"))


static func _is_at(build: Dictionary, place: Dictionary) -> bool:
	return _kind_of(build.get("what", "")) == place.what and Homestead.same_place(build, place)


static func _is_floor(state: Dictionary, job: Dictionary) -> bool:
	return Edges.is_cell(job.place.at) and (not state.plans.has(job.place.at) or Things.PIECES[state.plans[job.place.at].what].is_floor)


# The cells a job covers, for whether taking something down is in the way of it.
static func _cells_of(job: Dictionary) -> Array:
	match job.kind:
		PIECE, TAKE_PIECE:
			return [Edges.cell_of(job.place.at)] if Edges.is_cell(job.place.at) else Array(Edges.sides(job.place.at))
		CLEAR_SOIL:
			return [job.place.cell]
		SHIFT:
			return []
	return Array(Plot.cells_of(job.place))


# The first job in these that this take-down is in the way of, or -1.
static func _first_clash(take: Dictionary, jobs: Array) -> int:
	var cells := _cells_of(take)
	for i in jobs.size():
		if jobs[i].kind in [PIECE, WANT] and _cells_of(jobs[i]).any(func(cell): return cell in cells):
			return i
	return -1
