class_name BenchHands
extends RefCounted

# Staff working at the benches, on the host: somebody on Whatever's needed once the shops, orders and tables have all they want, and a Stocker with
# nothing to carry. On Whatever's needed they take turns with the gardens. They only ever make what's been queued, one of them to a bench, at the nearest with something to do in the zone they work in.
# They share one with one of us, and leave it to two. On their walker, bench is the one they're at or off to.

# A look for a bench that found nothing isn't made again for this long.
const LOOKS_EVERY := 2.0
const BESIDE := 0.7

var _land: WeakRef
# {name: cook clock} of when each may look again.
var _looks_at := {}


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


func clear() -> void:
	_looks_at.clear()


# Gets on with it, or gives false if there's nothing for them at a bench. Anything they had going in the garden is put away first.
func work(walker: Dictionary, one: Dictionary) -> bool:
	var home := _home()
	var state := home.state
	if not Staff.is_on(one, state.hour):
		return false
	var id: int = walker.get("bench", 0)
	if id == 0 or not _is_for(walker, one, id):
		walker.erase("bench")
		id = _nearest(walker, one)
		if id == 0:
			return false
	home.staff.farm.leave(walker)
	walker.bench = id
	var build: Dictionary = state.builds[id]
	var spot := _spot_at(walker, build)
	if walker.at.distance_to(spot) > 0.3:
		walker.doing = "to_post"
		home.staff._go_to(walker, spot)
		return true
	walker.doing = "at_post"
	walker.facing = (Plot.middle_of(build) - walker.at).angle()
	home.making.benches.staffed(id, walker.name)
	return true


# Whether they're at a bench or off to one, and not at something else since.
static func is_at_one(walker: Dictionary) -> bool:
	return walker.get("bench", 0) != 0 and not walker.has("trip") and not walker.has("table") and walker.get("till", 0) == 0 and walker.get("order", 0) == 0 \
		and walker.doing in ["to_post", "at_post"]


func _is_for(walker: Dictionary, one: Dictionary, id: int) -> bool:
	var home := _home()
	var state := home.state
	if not Making.has_work(state, id) or not Benches.is_bench(state.builds.get(id)):
		return false
	var build: Dictionary = state.builds[id]
	var zone := Staff.works_in(state, one)
	if zone != Staff.ANYWHERE and Zones.zone_of(state, id) != zone:
		return false
	if Homestead.hands_on_by(state, id) != "" or Benches.working_at(state, id).size() >= Benches.places(build):
		return false
	return not home.staff.walkers.any(func(other): return other.name != walker.name and other.get("bench", 0) == id and is_at_one(other))


func _nearest(walker: Dictionary, one: Dictionary) -> int:
	var home := _home()
	var state := home.state
	var now: float = state.get("cook_clock", 0.0)
	if state.work.is_empty() or now < _looks_at.get(walker.name, -INF):
		return 0
	var could: Array = state.work.keys().filter(func(id): return id is int and _is_for(walker, one, id))
	could.sort_custom(func(a, b): return walker.at.distance_squared_to(Plot.middle_of(state.builds[a])) < walker.at.distance_squared_to(Plot.middle_of(state.builds[b])))
	var from := Vector2i(walker.at.floor())
	for id: int in could:
		var cells := _cells(state.builds[id])
		if not cells.is_empty() and (cells.has(from) or Plot.way(from, cells, home.in_the_way()) != null):
			return id
	_looks_at[walker.name] = now + LOOKS_EVERY
	return 0


# The tiles beside it that aren't through a wall from it.
func _cells(build: Dictionary) -> Dictionary:
	var around := _home().in_the_way()
	var out := Staff.round_about(build, around)
	for cell: Vector2i in out.keys():
		if not Homestead.is_clear_to_build(Vector2(cell) + Vector2.ONE * 0.5, build, around):
			out.erase(cell)
	return out


# Beside it, where nobody's standing already.
func _spot_at(walker: Dictionary, build: Dictionary) -> Vector2:
	var home := _home()
	var spots := _cells(build).keys().map(func(cell): return Vector2(cell) + Vector2.ONE * 0.5)
	var ours := home.people_here().filter(func(name): return home.has_spot(name)).map(func(name): return home.spot_of(name))
	var free := spots.filter(func(spot): return not ours.any(func(at): return at.distance_to(spot) < BESIDE))
	if free.is_empty():
		free = spots
	var best: Vector2 = walker.at
	var least := INF
	for spot: Vector2 in free:
		var far: float = walker.at.distance_to(spot)
		if far < least:
			best = spot
			least = far
	return best
