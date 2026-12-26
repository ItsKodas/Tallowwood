class_name Trips
extends RefCounted

# Staff walking the trips Stocking plans, on the host: to each pick-up in the back store, then each drop in the shop, and
# what's held for them meanwhile so two never plan the same goods.
#
# A walker on a trip has trip: the plan ({zone, pickups, drops}) plus stage (which stop they're at: the pick-ups, then the
# drops), job (theirs when it started), help (a helper at a post, with post, its middle), back (going back to the post, with
# to, where they stand there, and kinds {item: kind}, see go_back), tried {id: true} (storage that didn't take the goods),
# and waited, leg and too_long for the stop they're on. loads is the goods in their arms:
# [{item, many, from, cell, keep, like}], cell being the middle tile of where they came from, in case it's gone, keep, for goods
# picked up tidying, the reaches they stay in (Stocking.kept_in_reach), worked out before a pile picked up is gone, and like,
# for food, how old each lot of it was (Bag.stamp_of; none is fresh today), so moving food never makes it any fresher or older.

# How far from the walker goods with nowhere else to go are put down, before looking further.
const SPILLS_WITHIN := 12
# A stockpile that took too long to walk to is left out of plans for this long.
const FAR_PILE_SECONDS := 600.0

# What's held for the trips being walked (see Stocking.no_holds). Every plan is given it.
var held := Stocking.no_holds()
# Planning rounds, trips set off on (or tried: start called), and helpers called back to their posts, for tests.
var plans_made := 0
var starts := 0
var went_back := 0
var _land: WeakRef
# How long the step being worked is.
var _seconds := 0.0


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


func clear() -> void:
	held = Stocking.no_holds()


func step(seconds: float) -> void:
	_seconds = seconds
	var skip: Dictionary = held.skip
	for id in skip.keys():
		skip[id] -= seconds
		if skip[id] <= 0.0:
			skip.erase(id)


# Left out of plans for a while: it didn't work out.
func skip(id: int, seconds := Stocking.SKIPS_FOR) -> void:
	held.skip[id] = seconds


# Off on a trip, holding its goods and room, if the first pick-up can be walked to, and a bin or stockpile it goes to.
func start(walker: Dictionary, trip: Dictionary, is_help := false) -> void:
	starts += 1
	var state := _home().state
	var first: int = trip.pickups[0].id
	var way: Variant = _way_to(walker, state.builds.get(first, {}))
	if way == null:
		skip(first)
		return
	# A bin or stockpile there's no way to would only have the goods lifted and put back: it's left out for a while instead.
	for drop in trip.drops:
		if (drop.kind == "bin" or _is_pile_drop(state, drop)) and _way_to(walker, state.builds.get(drop.id, {})) == null:
			skip(drop.id)
			return
	var one: Dictionary = trip.duplicate(true)
	one.merge({"stage": 0, "job": state.get("staff", {}).get(walker.name, {}).get("job", ""), "help": is_help, "back": false, "tried": {}})
	_new_stop(one)
	for pick in one.pickups:
		_hold(held.from, pick.id, pick.item, pick.many)
	for drop in one.drops:
		_hold_into(drop.id, drop.item, drop.many, drop.get("like", {}))
	walker.trip = one
	if not walker.has("loads"):
		walker.loads = []
	walker.doing = "stocking"
	walker.way = way


# Counts the time on the way to a stop. Too long, and they stop walking and the stop is left out of plans for a while.
func walked(walker: Dictionary, seconds: float) -> void:
	var trip: Dictionary = walker.trip
	trip.leg += seconds
	if trip.leg <= Staff.LEG_SECONDS or trip.too_long:
		return
	walker.way = []
	trip.too_long = true
	var stop := _stop(trip)
	if not stop.is_empty():
		# A stockpile this far off will be as far next time, and what they carry goes back where it was.
		skip(stop.id, FAR_PILE_SECONDS if _is_pile_drop(_home().state, stop) else Stocking.SKIPS_FOR)


# Whether this stop puts tidied goods in a stockpile.
static func _is_pile_drop(state: Dictionary, stop: Dictionary) -> bool:
	return stop.get("kind", "") == "tidy" and state.builds.has(stop.id) and Things.is_stockpile(state.builds[stop.id].what)


# Whoever's on their way to this build looks for it again.
func has_moved(id: int) -> void:
	for walker in _home().staff.walkers:
		if walker.has("trip") and _stop(walker.trip).get("id", 0) == id:
			walker.way = []


# At the stop they're on, or on the way to it.
func work(walker: Dictionary) -> void:
	var trip: Dictionary = walker.trip
	var stop := _stop(trip)
	if stop.is_empty():
		if trip.get("back", false):
			_next_back(walker)
		else:
			_fall_back(walker)
		return
	var home := _home()
	var state := home.state
	var is_pickup: bool = trip.stage < trip.pickups.size()
	if not is_pickup and _loaded(walker, stop.item) == 0:
		_next(walker)
		return
	var build: Dictionary = state.builds.get(stop.id, {})
	if trip.too_long or build.is_empty() or build.get("left", 0) > 0 or Homestead.carried_by(state, stop.id) != "":
		_give_up(walker)
		return
	var cell := Vector2i(walker.at.floor())
	var blocked := home.in_the_way()
	var goals := beside(build, blocked)
	if not goals.has(cell):
		var way: Variant = Plot.way(cell, goals, blocked)
		if way == null:
			skip(stop.id)
			_give_up(walker)
		else:
			walker.way = way
		return
	walker.facing = (Plot.middle_of(build) - walker.at).angle()
	# Players come first, for a moment, counted step by step: a walker's wait would add a step each time it ran out.
	if trip.waited < Staff.WAITS_FOR_US and _is_player_at(build):
		trip.waited += _seconds
		return
	if is_pickup:
		_pick_up(walker, stop, build)
		_next(walker)
	elif _drop(walker, stop, build):
		_next(walker)
	else:
		_give_up(walker)


func _stop(trip: Dictionary) -> Dictionary:
	var stage: int = trip.stage
	if stage < trip.pickups.size():
		return trip.pickups[stage]
	stage -= trip.pickups.size()
	return trip.drops[stage] if stage < trip.drops.size() else {}


# Done with this stop: its hold goes, and on to the next. Nothing in their arms once the pick-ups are done, and it's over.
func _next(walker: Dictionary) -> void:
	var trip: Dictionary = walker.trip
	_release(trip, trip.stage)
	trip.stage += 1
	_new_stop(trip)
	if trip.stage >= trip.pickups.size() and walker.loads.is_empty():
		_finish(walker)


# The stop was no use: storage there isn't tried again this trip.
func _give_up(walker: Dictionary) -> void:
	var trip: Dictionary = walker.trip
	if trip.stage >= trip.pickups.size():
		trip.tried[_stop(trip).id] = true
	_next(walker)


func _new_stop(trip: Dictionary) -> void:
	trip.waited = 0.0
	trip.leg = 0.0
	trip.too_long = false


# Every hold left goes, and they're idle where they are.
func _finish(walker: Dictionary) -> void:
	_release_all(walker.trip)
	walker.erase("trip")
	walker.way = []
	walker.doing = "idle"


func _release_all(trip: Dictionary) -> void:
	for stage in range(trip.stage, trip.pickups.size() + trip.drops.size()):
		_release(trip, stage)


# At once, with no walk, when their shift ends, they're let go, their job changes or it's bedtime: each load into storage
# that wants it with room, the trip's shop's nearest them first (only what its tables reach, for ingredients), then the back
# store's (not goods on the ground, and a fridge only for food that lasts longer in one, before the rest), never another shop's, and for goods picked up tidying, only in the reaches
# they keep to; rotten food in a bin, else as _put_away_rotten says; what's left on piles beside them. Every hold goes, and
# the trip's over.
func put_away_now(walker: Dictionary) -> void:
	var trip: Dictionary = walker.get("trip", {})
	if not trip.is_empty():
		_release_all(trip)
		walker.erase("trip")
		walker.way = []
		walker.doing = "idle"
	var loads: Array = walker.get("loads", [])
	if loads.is_empty():
		return
	walker.loads = []
	var home := _home()
	var state := home.state
	var zone: int = trip.get("zone", 0)
	var left := {}
	var likes := {}
	for load in loads:
		left[load.item] = left.get(load.item, 0) + load.many
	for item: String in left:
		likes[item] = _like_of(loads, item)
	for item: String in left:
		if Ages.is_waste(item):
			left[item] = _put_away_rotten(loads, item, left[item], walker.at)
			continue
		var kind := _kind_of(trip, item) if not trip.is_empty() else ""
		var keep := _keep_of(loads, item)
		var like: Dictionary = likes[item]
		var into := _put_away_into(state, zone, kind, item, walker.at, like).filter(func(id): return Stocking.is_kept(keep, id))
		for id in _tidied_to(state, trip, loads, item, like) + into:
			var build: Dictionary = state.builds[id]
			var slots: Array = build.get("slots", Bag.empty(Things.BUILDS[build.what].slots)).duplicate(true)
			var want := mini(left[item], _room(state, id, item, like))
			var many: int = want - Bag.put(slots, item, want, like)
			if many > 0:
				home.set_build(id, {"slots": slots})
				left[item] -= many
				like = Bag.past(like, many)
			if left[item] <= 0:
				break
		likes[item] = like
	var used := {}
	for item: String in left:
		if left[item] <= 0:
			continue
		var like: Dictionary = likes[item]
		var spots := spill_plan(state, Vector2i(walker.at.floor()), item, left[item], used, {}, like)
		_say_if_lost(spots, item, left[item], "from %s's arms were lost" % walker.name)
		for spot in spots:
			if spot.id != 0:
				var slots: Array = state.builds[spot.id].slots.duplicate(true)
				Bag.put(slots, item, spot.many, like)
				home.set_build(spot.id, {"slots": slots})
			else:
				home.change({"do": "build", "id": state.next_id, "build": {"what": "pile", "cell": spot.cell, "turn": 0, "left": 0, "slots": _pile_slots(item, spot.many, like)}})
			like = Bag.past(like, spot.many)


# For goods picked up tidying: where they were going, then where they came from, if that still wants them, with room.
func _tidied_to(state: Dictionary, trip: Dictionary, loads: Array, item: String, like: Dictionary) -> Array:
	var ids := []
	for drop: Dictionary in trip.get("drops", []):
		if drop.item == item and drop.kind == "tidy" and state.builds.has(drop.id) and _is_for(state, trip.zone, "tidy", drop.id, state.builds[drop.id], item):
			ids.append(drop.id)
	if ids.is_empty():
		return []
	for load: Dictionary in loads:
		if load.item == item and state.builds.has(load.from) and not Things.is_loose(state.builds[load.from].what) and Storing.wants(state.builds[load.from], item):
			ids.append(load.from)
	return ids.filter(func(id: int) -> bool: return state.builds[id].has("slots") and Homestead.carried_by(state, id) == "" and _room(state, id, item, like) > 0)


# Where put_away_now puts the item, best first: the zone's storage that wants it as planning would (Stocking.is_wanted_for),
# nearest first, then the back store's, its own stockpiles first. Room held for other trips is left for them. like is the stamp the goods go in with.
func _put_away_into(state: Dictionary, zone: int, kind: String, item: String, near: Vector2, like: Dictionary) -> Array:
	var reach := Stocking.reach(state, zone) if kind == "menu" else []
	var out := []
	for in_zone in ([zone, 0] if zone != 0 else [0]):
		# A kitchen's fridge too, for what it cooks with and doesn't sell as it is.
		var goes_cold: bool = Cold.gains(item) and (in_zone == 0 or kind == "menu" and Stocking.stays_out(state, in_zone, item))
		var ids: Array = Zones.storage_in(state, in_zone).filter(func(id):
			var build: Dictionary = state.builds[id]
			var is_wanted := Storing.wants(build, item) if in_zone == 0 else Stocking.is_wanted_for(build, kind, item)
			return (build.what != "fridge" or goes_cold) and is_wanted and Homestead.carried_by(state, id) == "" \
				and (in_zone == 0 or kind != "menu" or reach.has(id)) and _room(state, id, item, like) > 0)
		var far := {}
		for id in ids:
			far[id] = Plot.middle_of(state.builds[id]).distance_to(near)
		ids.sort_custom(func(a, b): return far[a] < far[b] if far[a] != far[b] else a < b)
		ids = _piles_first(state, ids, item)
		out.append_array(Cold.first(state, ids, item) if in_zone == 0 or goes_cold else ids)
	return out


# The same storage, the item's own stockpiles before the rest.
static func _piles_first(state: Dictionary, ids: Array, item: String) -> Array:
	var own := ids.filter(func(id): return Storing.is_own_pile(state.builds[id], item))
	return own + ids.filter(func(id): return not id in own)


# A helper called back to their post, at to. With nothing picked up, the trip's over. With goods, the stops not yet done go,
# and they drop what they carry on the way back (see _next_back). back is set, so they're never called back again on this
# trip, and kinds keeps what each item was carried for, as the drops that said so are gone.
func go_back(walker: Dictionary, to: Vector2) -> void:
	went_back += 1
	var trip: Dictionary = walker.trip
	trip.back = true
	trip.to = to
	walker.way = []
	if walker.get("loads", []).is_empty():
		_finish(walker)
		return
	var kinds := {}
	for load in walker.loads:
		kinds[load.item] = _kind_of(trip, load.item)
	trip.kinds = kinds
	# The stops already done stay as they were, and the rest go.
	_release_all(trip)
	var done: int = trip.stage
	if done < trip.pickups.size():
		trip.pickups.resize(done)
		trip.drops.clear()
	else:
		trip.drops.resize(done - trip.pickups.size())
	trip.stage = trip.pickups.size() + trip.drops.size()
	_new_stop(trip)
	_next_back(walker)


# A helper going back: the next drop for what's left, one at a time. Of storage within HELPS_WITHIN of the post, whichever is
# least out of the way from where they are to their post: the trip's zone's that may take it (for ingredients, only what its
# tables reach), where it came from, or back store at most Staff.DETOUR out of the way. Or else the back store nearest the
# post, its own stockpiles first; or else back where it came from, however far; or else piles beside them. Rotten food goes as _rotten_next says.
func _next_back(walker: Dictionary) -> void:
	if walker.loads.is_empty():
		_finish(walker)
		return
	var trip: Dictionary = walker.trip
	var state := _home().state
	var item: String = walker.loads[0].item
	if Ages.is_waste(item):
		_rotten_next(walker, trip.to)
		return
	var kind := _kind_of(trip, item)
	var like := _like_of(walker.loads, item)
	var id := _back_to(state, walker, kind, item, like)
	if id != 0:
		_add_stop(trip, id, item, mini(_loaded(walker, item), _room(state, id, item, like)), kind if Zones.zone_of(state, id) != 0 else "back", like)
	elif not _back_where_from(walker, item, like):
		_spill(walker, item, _loaded(walker, item))


# See _next_back. 0 for none.
func _back_to(state: Dictionary, walker: Dictionary, kind: String, item: String, like: Dictionary) -> int:
	var trip: Dictionary = walker.trip
	var to: Vector2 = trip.to
	var post: Vector2 = trip.get("post", to)
	var at: Vector2 = walker.at
	var reach := Stocking.reach(state, trip.zone) if kind == "menu" else []
	var froms := {}
	for load in walker.loads:
		if load.item == item:
			froms[load.from] = true
	var longest := at.distance_to(to) + Staff.DETOUR
	var best := 0
	var least := INF
	var ids: Array = froms.keys()
	for zone in ([trip.zone, 0] if trip.zone != 0 else [0]):
		ids.append_array(Zones.storage_in(state, zone))
	for id: int in ids:
		var build: Dictionary = state.builds.get(id, {})
		if build.is_empty() or Plot.far_from(post, Plot.area(build)) > Stocking.HELPS_WITHIN:
			continue
		var middle := Plot.middle_of(build)
		var way := at.distance_to(middle) + middle.distance_to(to)
		if way > least or way == least and id > best:
			continue
		var zone := Zones.zone_of(state, id)
		if froms.has(id):
			if build.get("left", 0) > 0:
				continue
		elif build.what == "fridge" or not Storing.wants(build, item) or zone == 0 and way > longest or zone != 0 and kind == "menu" and not reach.has(id):
			continue
		if trip.tried.has(id) or held.skip.has(id) or Homestead.carried_by(state, id) != "" or _room(state, id, item, like) <= 0:
			continue
		best = id
		least = way
	if best != 0:
		return best
	var far := INF
	var is_pile := false
	for id: int in Zones.storage_in(state, 0):
		var build: Dictionary = state.builds[id]
		var off := Plot.far_from(post, Plot.area(build))
		var is_own := Storing.is_own_pile(build, item)
		if is_pile and not is_own or is_pile == is_own and (off > far or off == far and id > best):
			continue
		if build.what == "fridge" or not Storing.wants(build, item) or trip.tried.has(id) or held.skip.has(id) \
				or Homestead.carried_by(state, id) != "" or _room(state, id, item, like) <= 0:
			continue
		best = id
		far = off
		is_pile = is_own
	return best


# Every walker's loads, copied, and the seeds a farmhand's planting.
func carried() -> Array:
	var out := []
	for walker in _home().staff.walkers:
		for load in walker.get("loads", []) + walker.get("seeds", []):
			out.append(load.duplicate())
	return out


# A save never has goods in anyone's arms: into the copy only, never through change, so the walkers, what they carry and
# what's held for them go on as they were. Each load goes back where it came from as far as it fits, then on piles beside
# it. Where there's ground is judged by live, which has the same builds on the same cells as the copy; the piles' room by
# the copy.
static func put_back_in(copy: Dictionary, live: Dictionary, loads: Array) -> void:
	var rest := []
	var rooms := {}
	for load in loads:
		var from: Dictionary = copy.builds.get(load.from, {})
		var many: int = load.many
		var like: Dictionary = load.get("like", {})
		if from.has("slots") and not _is_another_pile(from, load.item):
			many = Bag.put(from.slots, load.item, many, like)
			like = Bag.past(like, load.many - many)
			if Things.is_pile(from.what) and from.slots[0] != null:
				rooms[load.from] = Bag.stack_of(from.slots[0].item) - from.slots[0].count
		if many > 0:
			rest.append({"item": load.item, "many": many, "cell": load.cell, "like": like})
	var used := {}
	for one in rest:
		var item: String = one.item
		var like: Dictionary = one.like
		var spots := spill_plan(live, one.cell, item, one.many, used, rooms, like)
		_say_if_lost(spots, item, one.many, "were left out of the save")
		for spot in spots:
			var id: int = spot.id
			if id == 0:
				id = copy.next_id
				copy.next_id += 1
				copy.builds[id] = {"what": "pile", "cell": spot.cell, "turn": 0, "left": 0, "slots": _pile_slots(item, spot.many, like)}
			else:
				Bag.put(copy.builds[id].slots, item, spot.many, like)
			rooms[id] = Bag.stack_of(item) - copy.builds[id].slots[0].count
			like = Bag.past(like, spot.many)


# With the whole plot taken there's no ground for goods with nowhere else to go, and they're lost (Ruling T5a: as good as
# impossible). The log says how many of what, so it's seen if it ever happens.
static func _say_if_lost(spots: Array, item: String, many: int, how: String) -> void:
	var down: int = spots.reduce(func(sum, spot): return sum + spot.many, 0)
	if down < many:
		push_warning("No ground left on the plot: %d %s %s." % [many - down, item, how])


func _hold(into: Dictionary, id: int, item: String, many: int) -> void:
	var at: Dictionary = into.get_or_add(id, {})
	at[item] = at.get(item, 0) + many


# Room held at a destination, and for food how old what's coming is (see Stocking.no_holds).
func _hold_into(id: int, item: String, many: int, like: Dictionary) -> void:
	_hold(held.into, id, item, many)
	if like.is_empty():
		return
	var likes: Dictionary = held.get_or_add("likes", {}).get_or_add(id, {})
	likes[item] = Ages.older(likes[item], like) if likes.has(item) else like


func _release(trip: Dictionary, stage: int) -> void:
	var is_pickup: bool = stage < trip.pickups.size()
	var list: Array = trip.pickups if is_pickup else trip.drops
	var i: int = stage if is_pickup else stage - trip.pickups.size()
	if i >= list.size():
		return
	var stop: Dictionary = list[i]
	var into: Dictionary = held.from if is_pickup else held.into
	var at: Dictionary = into.get(stop.id, {})
	var left: int = at.get(stop.item, 0) - stop.many
	if left > 0:
		at[stop.item] = left
	else:
		at.erase(stop.item)
		if at.is_empty():
			into.erase(stop.id)
		if not is_pickup:
			var likes: Dictionary = held.get("likes", {})
			var of: Dictionary = likes.get(stop.id, {})
			of.erase(stop.item)
			if of.is_empty():
				likes.erase(stop.id)


# Where they stand to use it. Goods on the ground can be got at from any side.
static func beside(build: Dictionary, blocked: Obstacles) -> Dictionary:
	if not Things.sides_of(build).is_empty():
		return Plot.beside(build, blocked)
	var out := {}
	for cell in Staff.round_about(build, blocked):
		if not blocked.edges.has(Edges.between(cell, Plot.next_to(build, cell))):
			out[cell] = true
	return out


# The way there, [] when they're there already, or null.
func _way_to(walker: Dictionary, build: Dictionary) -> Variant:
	if build.is_empty():
		return null
	var blocked := _home().in_the_way()
	return Plot.way(Vector2i(walker.at.floor()), beside(build, blocked), blocked)


func _is_player_at(build: Dictionary) -> bool:
	var home := _home()
	var area := Plot.area(build)
	for name in home.state.people:
		if home.state.people[name].get("here", false) and home.has_spot(name) and not home.idlers.is_idle(name) and Plot.far_from(home.spot_of(name), area) <= Staff.AT_STORAGE:
			return true
	return false


# As many as are there, up to what was planned. Never dishes, and never from a shop's storage, except a stockpile in the
# trip's own zone, marked goods when tidying (then only what's still marked, or on the ground) and rotten food on a bin run.
func _pick_up(walker: Dictionary, stop: Dictionary, build: Dictionary) -> void:
	var state := _home().state
	if Dishes.MADE.has(stop.item) or not build.has("slots"):
		return
	var kind := _kind_of(walker.trip, stop.item)
	# A bin run takes rotten and burnt food from anywhere, a shop's storage too, and nothing else.
	if kind == "bin":
		if not Ages.is_waste(stop.item):
			return
	elif kind == "tidy":
		# Goods on their way to their own stockpile are fine where they are, unless it's been set up for them since, or the
		# shop there has started selling them.
		var here := Zones.zone_of(state, stop.id)
		var is_moved: bool = stop.get("to_pile", false) and build.get("takes") == null and (here == 0 or Stocking.stays_out(state, here, stop.item))
		var is_cooled: bool = stop.get("to_fridge", false) and not Cold.is_named(build, stop.item) and (here == 0 or Stocking.stays_out(state, here, stop.item))
		if not Things.is_loose(build.what) and Storing.wants(build, stop.item) and not is_moved and not is_cooled:
			return
	elif Zones.zone_of(state, stop.id) != 0 and not (Things.is_stockpile(build.what) and Zones.zone_of(state, stop.id) == walker.trip.zone):
		return
	var slots: Array = build.slots.duplicate(true)
	var took := []
	# Bought food and our own never stack, so all they've got of one item is one or the other, and goes down as one.
	var mine: Array = walker.loads.filter(func(load): return load.item == stop.item)
	var got := Bag.take_alike(slots, stop.item, stop.many, took, null if mine.is_empty() else mine[0].get("like", {}))
	if got <= 0:
		return
	var load := {"item": stop.item, "many": got, "from": stop.id, "cell": Vector2i(Plot.middle_of(build).floor())}
	var like := Bag.like_of(took) if Ages.is_food(stop.item) else {}
	if not like.is_empty():
		load.like = like
	if kind == "tidy":
		load.keep = Stocking.kept_in_reach(state, [stop.id], stop.item, stop.get("to_fridge", false))
	walker.loads.append(load)
	_home().set_build(stop.id, {"slots": slots})


# Puts in what fits, if it's still somewhere these goods should go. Gives whether anything went in.
func _drop(walker: Dictionary, stop: Dictionary, build: Dictionary) -> bool:
	var trip: Dictionary = walker.trip
	var state := _home().state
	if stop.kind == "bin":
		return _throw_in(walker, stop, build)
	# Rotten and burnt food never go in a shop's storage they didn't come from.
	if Ages.is_waste(stop.item) and Zones.zone_of(state, stop.id) != 0 and _loaded_from(walker, stop.item, stop.id) <= 0:
		return false
	if _is_another_pile(build, stop.item):
		return false
	if stop.kind != "back" and not _is_for(state, trip.zone, stop.kind, stop.id, build, stop.item):
		return false
	var slots: Array = build.get("slots", Bag.empty(Things.BUILDS[build.what].slots)).duplicate(true)
	var want := mini(stop.many, _loaded(walker, stop.item))
	var from: int = stop.id if stop.kind == "back" else 0
	var put := want - Bag.put(slots, stop.item, want, _like_of(walker.loads, stop.item, from))
	# No food went in though a stack of it had room: bought food and our own don't stack, which a plan may not have seen. It's left out
	# of plans for a while, so a plan that can't work isn't walked again and again. Anything else, and storage that's simply
	# full, is planned with the same room it finds, so it's only tried elsewhere.
	if put <= 0:
		var size := Bag.stack_of(stop.item)
		if Ages.is_food(stop.item) and slots.any(func(slot): return slot != null and slot.item == stop.item and slot.count < size):
			skip(stop.id)
		return false
	_unload(walker, stop.item, put, from)
	_home().set_build(stop.id, {"slots": slots})
	if stop.kind != "back":
		_home().staff.did(walker.name, Skills.STOCK)
	# Into a shop that needs it, not tidied or put back where it was.
	if not stop.kind in ["back", "tidy"]:
		_home().staff.worth.carried(walker.name, stop.item, put)
	return true


# Into the bin: the rotten food planned for it, as much as they still have. Gives whether any went in.
func _throw_in(walker: Dictionary, stop: Dictionary, build: Dictionary) -> bool:
	var many := mini(stop.many, _loaded(walker, stop.item))
	if build.what != "bin" or not Ages.is_waste(stop.item) or many <= 0:
		return false
	_unload(walker, stop.item, many, 0)
	_home().throw_away(stop.id, {stop.item: many})
	_home().staff.did(walker.name, Skills.STOCK)
	return true


# Still in the trip's zone, in reach of its tables for a "menu" drop, and wanting the item as planning would
# (Stocking.is_wanted_for: a "fill" never goes in storage open to Anything). Tidying puts goods in their own stockpile
# wherever it is.
static func _is_for(state: Dictionary, zone: int, kind: String, id: int, build: Dictionary, item: String) -> bool:
	if kind == "tidy" and (Storing.is_own_pile(build, item) or Cold.takes(build, item)):
		return true
	if Zones.zone_of(state, id) != zone or not Stocking.is_wanted_for(build, kind, item):
		return false
	return kind != "menu" or Stocking.reach(state, zone).has(id)


# What's left after the planned drops: into the zone's other storage, nearest first, then back where it came from, then on
# piles beside them. One stop at a time. A tidy trip's zone is the back store, and an ingredient it carries stays where the
# kitchens that reached it reach (the loads' keep). Rotten food goes as _rotten_next says.
func _fall_back(walker: Dictionary) -> void:
	var trip: Dictionary = walker.trip
	if walker.loads.is_empty():
		_finish(walker)
		return
	var state := _home().state
	var item: String = walker.loads[0].item
	if Ages.is_waste(item):
		_rotten_next(walker)
		return
	var many := _loaded(walker, item)
	var kind := _kind_of(trip, item)
	var keep := _keep_of(walker.loads, item)
	var like := _like_of(walker.loads, item)
	# Their own stockpile was full, or gone: another one, before a crate or shelf.
	if kind == "tidy":
		var from: int = Zones.zone_of(state, walker.loads[0].from) if state.builds.has(walker.loads[0].from) else 0
		var others := Stocking.piles_for(state, item, from, held) \
			.filter(func(id): return not trip.tried.has(id) and _room(state, id, item, like) > 0 and Stocking.is_kept(keep, id))
		if not others.is_empty():
			others.sort_custom(func(a, b): return Plot.middle_of(state.builds[a]).distance_squared_to(walker.at) < Plot.middle_of(state.builds[b]).distance_squared_to(walker.at))
			_add_stop(trip, others[0], item, mini(many, _room(state, others[0], item, like)), kind, like)
			return
	var ids := Stocking.destinations(state, {"zone": trip.zone, "kind": kind, "item": item}, held) \
		.filter(func(id): return not trip.tried.has(id) and _room(state, id, item, like) > 0 and Stocking.is_kept(keep, id))
	if not ids.is_empty():
		var near := {}
		for id in ids:
			near[id] = Plot.middle_of(state.builds[id]).distance_to(walker.at)
		ids.sort_custom(func(a, b): return near[a] < near[b] if near[a] != near[b] else a < b)
		_add_stop(trip, ids[0], item, mini(many, _room(state, ids[0], item, like)), kind, like)
		return
	if not _back_where_from(walker, item, like):
		_spill(walker, item, many)


# Rotten food in their arms, one stop at a time, never into a shop's storage it didn't come from: a bin not tried yet,
# least out of the way (nearest them, or on their way to `to`), else back where it came from, else back-store storage that
# takes it (not a fridge), least out of the way, else piles beside them. On their way back to `to`, a helper called back
# only goes to that bin when it's at most Staff.DETOUR out of the way; otherwise back where it came from comes first.
func _rotten_next(walker: Dictionary, to: Variant = null) -> void:
	var trip: Dictionary = walker.trip
	var state := _home().state
	var item: String = walker.loads[0].item
	var many := _loaded(walker, item)
	var at: Vector2 = walker.at
	var off := func(id: int) -> float:
		var middle := Plot.middle_of(state.builds[id])
		return at.distance_to(middle) + (middle.distance_to(to) if to is Vector2 else 0.0)
	var bins := Stocking.bins(state).filter(func(id): return not trip.tried.has(id) and not held.skip.has(id) \
		and Homestead.carried_by(state, id) == "")
	var bin := _least(bins, off) if not bins.is_empty() else 0
	# On their way back to `to`, a bin more than Staff.DETOUR out of the way comes after where it came from.
	if bin != 0 and (not (to is Vector2) or off.call(bin) - at.distance_to(to) <= Staff.DETOUR):
		_add_stop(trip, bin, item, many, "bin", {})
		return
	if _back_where_from(walker, item, {}):
		return
	if bin != 0:
		_add_stop(trip, bin, item, many, "bin", {})
		return
	var ids := Zones.storage_in(state, 0).filter(func(id):
		var build: Dictionary = state.builds[id]
		return build.what != "fridge" and Storing.wants(build, item) and not trip.tried.has(id) and not held.skip.has(id) \
			and Homestead.carried_by(state, id) == "" and _room(state, id, item, {}) > 0)
	if not ids.is_empty():
		var id := _least(ids, off)
		_add_stop(trip, id, item, mini(many, _room(state, id, item, {})), "back", {})
		return
	_spill(walker, item, many)


# The id with the least cost, a tie to the lower id.
static func _least(ids: Array, cost: Callable) -> int:
	var best := 0
	var least := INF
	for id: int in ids:
		var one: float = cost.call(id)
		if one < least or one == least and id < best:
			best = id
			least = one
	return best


# put_away_now for rotten food: all of it in a bin, if there's one; else back where it came from, as far as it fits; else
# back-store storage that takes it (not a fridge), nearest them first. Never a shop's storage it didn't come from. Gives how
# many are left for piles.
func _put_away_rotten(loads: Array, item: String, many: int, near: Vector2) -> int:
	var home := _home()
	var state := home.state
	var bins := Stocking.bins(state).filter(func(id): return Homestead.carried_by(state, id) == "")
	if not bins.is_empty():
		home.throw_away(_least(bins, func(id): return near.distance_to(Plot.middle_of(state.builds[id]))), {item: many})
		return 0
	# {from: how many came from there}: each place only takes back what it gave.
	var gave := {}
	for load in loads:
		if load.item == item:
			gave[load.from] = gave.get(load.from, 0) + load.many
	var ids := gave.keys()
	var back := Zones.storage_in(state, 0).filter(func(id): return not gave.has(id) and state.builds[id].what != "fridge" \
		and Storing.wants(state.builds[id], item))
	var far := {}
	for id in back:
		far[id] = Plot.middle_of(state.builds[id]).distance_to(near)
	back.sort_custom(func(a, b): return far[a] < far[b] if far[a] != far[b] else a < b)
	ids.append_array(back)
	for id: int in ids:
		var build: Dictionary = state.builds.get(id, {})
		if build.is_empty() or build.get("left", 0) > 0 or Homestead.carried_by(state, id) != "":
			continue
		var slots: Array = build.get("slots", Bag.empty(Things.BUILDS[build.what].slots)).duplicate(true)
		var want := mini(mini(many, gave.get(id, many)), _room(state, id, item, {}))
		var put: int = want - Bag.put(slots, item, want, {})
		if put > 0:
			home.set_build(id, {"slots": slots})
			many -= put
		if many <= 0:
			break
	return many


# A stop back where some of the item came from, if it's still there with room and not tried yet. Gives whether there was one.
func _back_where_from(walker: Dictionary, item: String, like: Dictionary) -> bool:
	var trip: Dictionary = walker.trip
	var state := _home().state
	for load in walker.loads:
		var from: Dictionary = state.builds.get(load.from, {})
		if load.item == item and not trip.tried.has(load.from) and not from.is_empty() and from.get("left", 0) <= 0 \
				and Homestead.carried_by(state, load.from) == "" and _room(state, load.from, item, like) > 0:
			var back := _loaded_from(walker, item, load.from)
			_add_stop(trip, load.from, item, mini(back, _room(state, load.from, item, like)), "back", like)
			return true
	return false


func _add_stop(trip: Dictionary, id: int, item: String, many: int, kind: String, like: Dictionary) -> void:
	trip.drops.append({"id": id, "item": item, "many": many, "kind": kind})
	_hold_into(id, item, many, like)


# The reaches goods of the item picked up tidying stay in: every load's keep.
static func _keep_of(loads: Array, item: String) -> Array:
	var out := []
	for load in loads:
		if load.item == item:
			out.append_array(load.get("keep", []))
	return out


# The kind of need the item was carried for.
static func _kind_of(trip: Dictionary, item: String) -> String:
	if trip.get("kinds", {}).has(item):
		return trip.kinds[item]
	for drop in trip.drops:
		if drop.item == item and drop.kind != "back":
			return drop.kind
	return "till"


# Room for the item going in as old as like, less what's held for other trips.
func _room(state: Dictionary, id: int, item: String, like: Dictionary) -> int:
	var build: Dictionary = state.builds[id]
	if _is_another_pile(build, item):
		return 0
	var slots: Array = build.get("slots", Bag.empty(Things.BUILDS[build.what].slots)).duplicate(true)
	Stocking.put_held(slots, held, id)
	return Cold.room(state, build, slots, item, like)


# A stockpile that isn't for this. Emptied, one can be made into another kind while goods for it, or out of it, are in
# someone's arms, and then they never go in, not even back where they came from.
static func _is_another_pile(build: Dictionary, item: String) -> bool:
	return Things.is_stockpile(build.what) and not Storing.is_own_pile(build, item)


# For a Farmhand carrying the harvest: _room, and _like_of.
func room(state: Dictionary, id: int, item: String, like: Dictionary) -> int:
	return _room(state, id, item, like)


static func like_of(loads: Array, item: String) -> Dictionary:
	return _like_of(loads, item)


# How old goods of the item in these loads are, lot by lot in the order _unload takes them, or {} for fresh today.
static func _like_of(loads: Array, item: String, from := 0) -> Dictionary:
	if not Ages.is_food(item):
		return {}
	var lots := []
	for is_from in [true, false]:
		for load: Dictionary in loads:
			if load.item == item and (load.from == from) == is_from:
				lots.append_array(Bag.first_lots(load.get("like", {}), load.many))
	return Bag.like_of(lots)


# A new pile's one slot.
static func _pile_slots(item: String, many: int, like: Dictionary) -> Array:
	var slots := Bag.empty(1)
	Bag.put(slots, item, many, like)
	return slots


# On piles beside them. Whatever there's no ground for is kept for another try.
func _spill(walker: Dictionary, item: String, many: int) -> void:
	var home := _home()
	var state := home.state
	var like := _like_of(walker.loads, item)
	for spot in spill_plan(state, Vector2i(walker.at.floor()), item, many, {}, {}, like):
		_unload(walker, item, spot.many, 0)
		lay(home, spot, item, like)
		like = Bag.past(like, spot.many)
	if _loaded(walker, item) > 0:
		walker.wait = Staff.PLANS_EVERY
	elif walker.loads.is_empty():
		_finish(walker)


# Puts one of spill_plan's spots down: onto its pile, or a new one.
static func lay(home: Homestead, spot: Dictionary, item: String, like: Dictionary) -> void:
	var state := home.state
	if spot.id != 0:
		var slots: Array = state.builds[spot.id].slots.duplicate(true)
		Bag.put(slots, item, spot.many, like)
		home.set_build(spot.id, {"slots": slots})
	else:
		home.change({"do": "build", "id": state.next_id, "build": {"what": "pile", "cell": spot.cell, "turn": 0, "left": 0, "slots": _pile_slots(item, spot.many, like)}})


func _loaded(walker: Dictionary, item: String) -> int:
	var out := 0
	for load in walker.get("loads", []):
		if load.item == item:
			out += load.many
	return out


func _loaded_from(walker: Dictionary, item: String, from: int) -> int:
	var out := 0
	for load in walker.loads:
		if load.item == item and load.from == from:
			out += load.many
	return out


# Takes this many of the item out of their arms, from what came from `from` first.
static func _unload(walker: Dictionary, item: String, many: int, from: int) -> void:
	var loads: Array = walker.loads
	for is_from in [true, false]:
		for load: Dictionary in loads:
			if many > 0 and load.item == item and (load.from == from) == is_from:
				var off := mini(many, load.many)
				load.many -= off
				many -= off
				if load.has("like"):
					load.like = Bag.past(load.like, off)
	walker.loads = loads.filter(func(load): return load.many > 0)


# Where goods with nowhere else to go are put down: [{id, cell, many}], a stack at most each, onto a pile of the item with room
# (id) or a new pile (id 0), nearest near first, out to SPILLS_WITHIN tiles, then twice as far each time until it's all
# down or the whole plot's been looked at, so a crowded plot is never gone through all at once. Within each, bare ground
# comes before long grass and flowers. rooms is {pile id: its room} when what's in the piles isn't the state's. Cells in
# used are passed over, and those picked are added to it. like is how old the goods are.
static func spill_plan(state: Dictionary, near: Vector2i, item: String, many: int, used: Dictionary, rooms := {}, like := {}) -> Array:
	var out := []
	# Never where a planned move's landing, or on a floor that's moving.
	var known := {"on": Parking.index_of(state), "held": Shifts.holds(state)}
	var middle := Vector2(near) + Vector2.ONE * 0.5
	var wild: Dictionary = state.wild
	var off := func(cell: Vector2i) -> float: return middle.distance_squared_to(Vector2(cell) + Vector2.ONE * 0.5) + (100.0 if wild.has(cell) else 0.0)
	var plot := Rect2i(Vector2i.ZERO, Plot.SIZE)
	var widest := Vector2(Plot.SIZE).length()
	var inside := -1.0
	var within := float(SPILLS_WITHIN)
	while many > 0 and inside < widest:
		var ring := Plot.cells(Rect2i(near, Vector2i.ONE).grow(ceili(within)).intersection(plot)).filter(func(cell):
			var far := middle.distance_to(Vector2(cell) + Vector2.ONE * 0.5)
			return far > inside and far <= within and Plot.is_land(cell))
		ring.sort_custom(func(a, b): return off.call(a) < off.call(b))
		many = _spill_onto(state, ring, item, many, used, rooms, known, out, like)
		inside = within
		within *= 2.0
	return out


# Gives how many there was no room for.
static func _spill_onto(state: Dictionary, cells: Array, item: String, many: int, used: Dictionary, rooms: Dictionary, known: Dictionary, out: Array, like: Dictionary) -> int:
	var stack := Bag.stack_of(item)
	for cell: Vector2i in cells:
		if many <= 0:
			break
		if used.has(cell) or Shifts.is_held_cell(known.held, cell):
			continue
		var pile := 0
		var is_free := true
		for id: int in known.on.get(cell, []):
			if Things.is_pile(state.builds[id].what):
				pile = id
			else:
				is_free = false
		if not is_free:
			continue
		var room := 0
		if pile != 0:
			if Homestead.carried_by(state, pile) != "":
				continue
			var slot: Variant = state.builds[pile].slots[0]
			if slot == null or not Bag.same_stack(slot, item, like):
				continue
			room = rooms[pile] if rooms.has(pile) else stack - slot.count
		else:
			var build := {"what": "pile", "cell": cell, "turn": 0}
			if Homestead.why_not_there(state, build, [], 0, known) != "" or Carpentry.is_wanted_in(state, build):
				continue
			room = stack
		var put := mini(room, many)
		if put <= 0:
			continue
		out.append({"id": pile, "cell": cell, "many": put})
		used[cell] = true
		many -= put
	return many
