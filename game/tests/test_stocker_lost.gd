extends "res://tests/stocking_land.gd"

# Nothing a Stocker carries is ever lost: not at a save, when they're let go or their job changes, at the end of their shift
# or at bedtime.

var _time := 0.0


# An honesty box in the shop that lists just this.
func box_selling(item: String, cell := Vector2i(24, 4)) -> int:
	var id := till_selling([item], cell)
	assert(Zones.zone_of(land.state, id) == zone)
	return id


# A box short of pumpkins, and 60 in the back store.
func pumpkin_shop() -> void:
	shop()
	box_selling("pumpkins")
	fill(back, {"pumpkins": 60})


func paint(cell: Vector2i, is_on: bool) -> void:
	assert(land.request(SAM, "zone_paint", {"id": zone, "from": cell, "to": cell, "is_on": is_on}) == "")


# Wood in every empty slot, so there's no room left for anything else.
func stuff(id: int) -> void:
	var slots: Array = land.state.builds[id].slots.duplicate(true)
	for i in slots.size():
		if slots[i] == null:
			slots[i] = {"item": "wood", "count": Bag.stack_of("wood")}
	land.set_build(id, {"slots": slots})


# Goods on the ground, as a pile or a pallet.
func loose(what: String, cell: Vector2i, item: String, many: int) -> int:
	var id: int = land.state.next_id
	var slots: Array = Bag.empty(Things.BUILDS[what].slots)
	Bag.put(slots, item, many)
	land.change({"do": "build", "id": id, "build": {"what": what, "cell": cell, "turn": 0, "left": 0, "by": SAM, "slots": slots}})
	return id


func mo() -> Dictionary:
	return land.staff.walker_of("Mo")


func count(id: int, item: String) -> int:
	return Bag.count(land.state.builds[id].get("slots", []), item)


func loaded(walker: Dictionary) -> int:
	return walker.get("loads", []).reduce(func(sum, one): return sum + one.many, 0)


# Mo has picked up everything and set off with it.
func is_carrying() -> bool:
	var walker := mo()
	return walker.has("trip") and walker.trip.stage >= walker.trip.pickups.size() and loaded(walker) > 0


func step() -> void:
	drive_quiet(0.05)
	_time += 0.05


func until(is_there: Callable, seconds := 120.0) -> bool:
	for i in int(seconds / 0.05):
		if is_there.call():
			return true
		step()
	return is_there.call()


# The stop Mo's trip is at, or {}.
func stop_of(walker: Dictionary) -> Dictionary:
	var trip: Dictionary = walker.trip
	var stage: int = trip.stage
	if stage < trip.pickups.size():
		return trip.pickups[stage]
	stage -= trip.pickups.size()
	return trip.drops[stage] if stage < trip.drops.size() else {}


# Steps until Mo has no trip (or has gone), checking after every step that there are as many of the item as ever, in builds
# and arms. Gives when there weren't, and "never ended" if the trip went on.
func lost_until_done(item: String, total: int, seconds := 180.0) -> Array:
	var lost := []
	for i in int(seconds / 0.05):
		step()
		var now := everywhere(item)
		if now != total:
			lost.append("%.2f s: %d" % [_time, now])
		if not mo().has("trip"):
			return lost
	lost.append("never ended")
	return lost


# Every pile of the item in the state, by id.
func piles_of(item: String, in_state := {}) -> Array:
	var state: Dictionary = land.state if in_state.is_empty() else in_state
	return state.builds.keys().filter(func(id):
		var build: Dictionary = state.builds[id]
		return build.what == "pile" and build.slots[0] != null and build.slots[0].item == item)


func on_piles(item: String, in_state: Dictionary) -> int:
	return piles_of(item, in_state).reduce(func(sum, id): return sum + Bag.count(in_state.builds[id].slots, item), 0)


func sources_of(item: String) -> int:
	return Stocking.sources(land.state, land.staff.trips.held).get(item, []).reduce(func(sum, one): return sum + one[1], 0)


func test_a_save_mid_trip_loses_nothing(t):
	shop()
	box_selling("pumpkins")
	var shelves := put("shelves", Vector2i(60, 44))
	fill(shelves, {"pumpkins": 60})
	# Room for two stacks.
	fill(crate_in, {"wood": 40})
	stocker()
	t.ok(until(is_carrying, 60.0), "")
	t.eq(loaded(mo()), 40, "carrying 40")
	var save := land.saved()
	t.eq(everywhere("pumpkins", save.state), 60, "all 60 in the save's builds")
	t.eq(Bag.count(save.state.builds[shelves].slots, "pumpkins"), 60, "40 back on the shelves")
	t.eq(count(shelves, "pumpkins"), 20, "the live shelves still have 20")
	t.eq(loaded(mo()), 40, "and they still carry 40")
	t.ok(mo().has("trip"), "on the same trip")
	var kept: Dictionary = bytes_to_var(var_to_bytes(save))
	var again := Homestead.new(kept.state, kept.today)
	t.eq(everywhere("pumpkins", again.state), 60, "opened again, 60")
	t.eq(lost_until_done("pumpkins", 60), [], "")
	t.eq(everywhere("pumpkins"), 60, "")
	t.eq(count(crate_in, "pumpkins"), 40, "the trip finished")
	t.eq(land.staff.trips.held, Stocking.no_holds(), "")


func test_a_save_at_any_moment_counts_the_same(t):
	pumpkin_shop()
	var shelves := put("shelves", Vector2i(26, 10))
	t.eq(Zones.zone_of(land.state, shelves), zone, "")
	stocker()
	var lost := []
	var check := func():
		var live := everywhere("pumpkins")
		var kept := everywhere("pumpkins", land.saved().state)
		if live != 60 or kept != 60:
			lost.append("%.2f s: %d live, %d saved" % [_time, live, kept])
	var hit := {}
	var other := 0
	var ended := false
	for i in int(240.0 / 0.05):
		step()
		check.call()
		if not hit.has("spill") and not piles_of("pumpkins").is_empty():
			hit.spill = true
		var walker := mo()
		if not walker.has("trip"):
			if hit.has("carrying"):
				ended = true
				break
			continue
		var stop := stop_of(walker)
		# Carrying: the shop's storage they're heading for is filled.
		if not hit.has("carrying") and is_carrying():
			hit.carrying = true
			var first: int = walker.trip.drops[0].id
			other = shelves if first == crate_in else crate_in
			stuff(first)
		# On to the shop's other storage: filled too.
		elif hit.has("carrying") and not hit.has("other") and stop.get("id", 0) == other:
			hit.other = true
			stuff(other)
		# Back where they came from: full as well, so it's a pile.
		elif not hit.has("back") and stop.get("kind", "") == "back":
			hit.back = true
			stuff(stop.id)
	t.eq(lost, [], "never more or less than 60, live or saved")
	t.ok(ended, "the trip ended")
	t.eq(hit.keys().map(func(key): return String(key)), ["carrying", "other", "back", "spill"], "every fall-back")
	t.eq(on_piles("pumpkins", land.state), 60, "")
	t.eq(land.staff.trips.held, Stocking.no_holds(), "")
	# A helper at the counter, called back with goods in their arms.
	shop()
	land._spots[SAM] = Vector2(5.5, 30.5)
	box_selling("pumpkins")
	out_back(Vector2i(33, 8), {"pumpkins": 40})
	var kim := worker("counter", counter)
	var helped := []
	var check_kim := func():
		var live := everywhere("pumpkins")
		var kept := everywhere("pumpkins", land.saved().state)
		if live != 40 or kept != 40:
			helped.append("%.2f s: %d live, %d saved" % [_time, live, kept])
	var is_called := false
	var is_back := false
	for i in int(60.0 / 0.05):
		step()
		check_kim.call()
		if not is_called and kim.has("trip") and kim.trip.stage >= kim.trip.pickups.size() and not kim.get("loads", []).is_empty():
			is_called = true
			land.set_build(counter, {"ticket": {"id": 1, "dish": "garden_salad"}})
		elif is_called and not kim.has("trip"):
			is_back = true
			break
	t.eq(helped, [], "a helper's never more or less than 40, live or saved")
	t.ok(is_called and is_back, "called back, and the trip ended")
	t.eq(land.staff.trips.went_back, 1, "")
	t.eq(land.staff.trips.held, Stocking.no_holds(), "")


func test_saving_twice_counts_nothing_twice(t):
	pumpkin_shop()
	stocker()
	t.ok(until(is_carrying, 60.0), "")
	var carried := loaded(mo())
	# So the save makes piles of its own.
	stuff(back)
	var builds: Dictionary = land.state.builds.duplicate(true)
	var next: int = land.state.next_id
	var held: Dictionary = land.staff.trips.held.duplicate(true)
	var one := land.saved()
	var two := land.saved()
	t.eq([everywhere("pumpkins", one.state), everywhere("pumpkins", two.state)], [60, 60], "")
	t.eq(one.state.builds, two.state.builds, "the same both times")
	t.ok(not piles_of("pumpkins", one.state).is_empty(), "piles in the save")
	t.eq(land.state.builds, builds, "the live builds are as they were")
	t.eq(land.state.next_id, next, "")
	t.eq(land.staff.trips.held, held, "and what's held")
	t.eq(loaded(mo()), carried, "")
	t.ok(mo().has("trip"), "")


func test_a_save_puts_goods_beside_a_full_or_gone_source(t):
	pumpkin_shop()
	stocker()
	t.ok(until(is_carrying, 60.0), "")
	var carried := loaded(mo())
	stuff(back)
	var save := land.saved()
	var near := Plot.middle_of(land.state.builds[back])
	t.eq(everywhere("pumpkins", save.state), 60, "")
	t.eq(on_piles("pumpkins", save.state), carried, "on piles")
	t.ok(piles_of("pumpkins", save.state).all(func(id): return Plot.middle_of(save.state.builds[id]).distance_to(near) <= Trips.SPILLS_WITHIN), "beside the full crate")
	t.eq(piles_of("pumpkins"), [], "none live")

	shop()
	box_selling("pumpkins")
	var pallet := loose("pallet", Vector2i(60, 44), "pumpkins", 40)
	var at := Plot.middle_of(land.state.builds[pallet])
	stocker()
	t.ok(until(is_carrying, 60.0), "")
	t.eq(loaded(mo()), 40, "")
	t.ok(not land.state.builds.has(pallet), "the pallet's gone")
	save = land.saved()
	t.eq(everywhere("pumpkins", save.state), 40, "")
	t.eq(on_piles("pumpkins", save.state), 40, "")
	t.ok(piles_of("pumpkins", save.state).all(func(id): return Plot.middle_of(save.state.builds[id]).distance_to(at) <= Trips.SPILLS_WITHIN), "where it was")


func test_two_walkers_saved_with_full_sources_make_sound_piles(t):
	pumpkin_shop()
	fill(back, {"pumpkins": 80})
	var pile := loose("pile", Vector2i(50, 30), "pumpkins", 15)
	stocker("Mo")
	stocker("Jay", Vector2(31.5, 5.5))
	# What each picked up: Mo from the pile and the full crate, Jay from the same pile.
	mo().loads = [{"item": "pumpkins", "many": 45, "from": pile, "cell": Vector2i(50, 30)},
		{"item": "pumpkins", "many": 30, "from": back, "cell": Vector2i(60, 40)}]
	land.staff.walker_of("Jay").loads = [{"item": "pumpkins", "many": 25, "from": pile, "cell": Vector2i(50, 30)}]
	var total := everywhere("pumpkins")
	t.eq(total, 80 + 15 + 100, "")
	var save := land.saved()
	t.eq(everywhere("pumpkins", save.state), total, "the totals match")
	t.eq(Bag.count(save.state.builds[pile].slots, "pumpkins"), Bag.stack_of("pumpkins"), "the pile topped up")
	var piles := piles_of("pumpkins", save.state)
	t.ok(piles.all(func(id): return Bag.count(save.state.builds[id].slots, "pumpkins") <= Bag.stack_of("pumpkins")), "a stack at most each")
	var on := {}
	var shared := []
	for id in save.state.builds:
		for cell in Plot.cells_of(save.state.builds[id]):
			if on.has(cell) and (id in piles or on[cell] in piles):
				shared.append(cell)
			on[cell] = id
	t.eq(shared, [], "no pile shares a cell")
	# 40 and 25 by the pile, 30 by the crate: two piles each.
	t.eq(piles.size(), 1 + 6, "the pile, and six more: %s" % [piles])


func test_saving_beside_a_boxed_in_source_is_quick(t):
	full_land()
	var state := land.state
	var source := 0
	for id in state.builds:
		var build: Dictionary = state.builds[id]
		if build.what == "crate" and build.cell.x >= 30 and build.cell.y >= 24 and build.cell.y <= 30:
			source = id
			break
	t.ok(source != 0, "")
	var cell: Vector2i = state.builds[source].cell
	var on := Parking.index_of(state)
	t.ok(Plot.SIDES.all(func(side): return on.has(cell + side)), "boxed in")
	fill(source, {"pumpkins": 80})
	stocker("Mo", Plot.middle_of(state.builds[source]))
	mo().loads = [{"item": "pumpkins", "many": 120, "from": source, "cell": cell}]
	var total := everywhere("pumpkins")
	var save := land.saved()
	t.eq(everywhere("pumpkins", save.state), total, "")
	# The best of three, so a busy PC doesn't fail it: it's the code being timed.
	var best := 1 << 30
	for i in 3:
		var began := Time.get_ticks_usec()
		land.saved()
		best = mini(best, Time.get_ticks_usec() - began)
	print("  saved() took %d us" % best)
	t.ok(best < 20000, "under 20 ms: %d us" % best)


func test_a_shift_ends_with_nothing_lost(t):
	pumpkin_shop()
	# Another shop, selling wood, with a crate that would take pumpkins.
	var box := till_selling(["wood"], Vector2i(40, 24))
	var other := put("crate", Vector2i(41, 24))
	var theirs := Zones.zone_of(land.state, other)
	t.ok(theirs != 0 and theirs != zone and theirs == Zones.zone_of(land.state, box), "another shop")
	stocker()
	t.ok(until(is_carrying, 60.0), "")
	var carried := loaded(mo())
	var walker := mo()
	# Right beside the other shop's crate when the shift ends.
	walker.way = []
	walker.at = Vector2(41.5, 25.5)
	land.state.hour = 16.5
	t.eq(lost_until_done("pumpkins", 60), [], "")
	t.ok(not walker.has("trip"), "the trip's over before the walk home")
	t.eq(walker.get("loads", []), [], "nothing in their arms")
	t.eq(count(other, "pumpkins"), 0, "nothing in another shop's crate")
	t.eq(count(crate_in, "pumpkins"), carried, "in the shop they were for")
	t.eq(count(back, "pumpkins"), 60 - carried, "")
	t.eq(land.staff.trips.held, Stocking.no_holds(), "")


# A shop that sells stone with none anywhere, a crate of its set up for wood, and its other crate open to Anything: the
# Stocker carries wood out of the back store to fill the wood crate. Gives the wood crate.
func wood_fill() -> int:
	shop()
	till_selling(["stone"], Vector2i(24, 4))
	var wood_crate := put("crate", Vector2i(26, 10))
	assert(Zones.zone_of(land.state, wood_crate) == zone)
	land.set_build(wood_crate, {"takes": {"tags": ["Wood"], "items": []}})
	assert(land.state.builds[crate_in].get("takes") == null)
	fill(back, {"wood": 40})
	stocker()
	return wood_crate


# Filling up is only ever for storage set up for the goods, never storage open to Anything: not even put away at once.
func test_a_fill_put_away_never_goes_in_storage_open_to_anything(t):
	var wood_crate := wood_fill()
	t.ok(until(is_carrying, 60.0), "")
	t.ok(mo().trip.drops.all(func(drop): return drop.kind == "fill"), "a fill: %s" % [mo().trip.drops])
	var carried := loaded(mo())
	stuff(wood_crate)
	var total := everywhere("wood")
	# Right beside the Anything crate when the shift ends.
	var walker := mo()
	walker.way = []
	walker.at = Vector2(22.5, 12.5)
	land.state.hour = 16.5
	t.eq(lost_until_done("wood", total), [], "")
	t.eq(walker.get("loads", []), [], "nothing in their arms")
	t.eq(count(crate_in, "wood"), 0, "nothing in the Anything crate")
	t.eq(count(back, "wood"), 40, "back in the back store, %d of them carried" % carried)
	t.eq(piles_of("wood"), [], "")
	t.eq(land.staff.trips.held, Stocking.no_holds(), "")

func test_ingredients_put_away_stay_in_reach(t):
	shop()
	var far := put("crate", Vector2i(60, 12))
	paint(Vector2i(60, 12), true)
	t.eq(Zones.zone_of(land.state, far), zone, "")
	t.ok(not far in Stocking.reach(land.state, zone), "out of the tables' reach")
	fill(back, {"lettuces": 20, "tomatoes": 20, "radishes": 20})
	stocker()
	t.ok(until(is_carrying, 60.0), "")
	t.ok(mo().trip.drops.all(func(drop): return drop.kind == "menu"), "")
	stuff(crate_in)
	var walker := mo()
	walker.way = []
	walker.at = Vector2(59.5, 13.5)
	land.state.hour = 16.5
	var lost := []
	for i in int(30.0 / 0.05):
		step()
		for item in ["lettuces", "tomatoes", "radishes"]:
			if everywhere(item) != 20:
				lost.append(item)
		if not mo().has("trip"):
			break
	t.eq(lost, [], "")
	t.ok(not walker.has("trip"), "")
	t.ok(Bag.is_empty(land.state.builds[far].slots), "nothing in the far crate: %s" % [land.state.builds[far].slots])
	for item in ["lettuces", "tomatoes", "radishes"]:
		t.eq(count(back, item), 20, "%s in the back store" % item)
	t.eq(land.staff.trips.held, Stocking.no_holds(), "")


func test_letting_go_mid_trip_loses_nothing(t):
	pumpkin_shop()
	stocker()
	t.ok(until(is_carrying, 60.0), "")
	var carried := loaded(mo())
	t.ok(carried > 0, "")
	stuff(crate_in)
	var walker := mo()
	t.eq(land.staff.let_go(SAM, "Mo"), "")
	t.eq(lost_until_done("pumpkins", 60), [], "")
	t.ok(not walker.has("trip"), "")
	t.eq(walker.get("loads", []), [], "")
	t.eq(count(back, "pumpkins"), 60, "all in the back store")
	t.eq(count(crate_in, "pumpkins"), 0, "")
	t.eq(land.staff.trips.held, Stocking.no_holds(), "nothing held")
	t.eq(sources_of("pumpkins"), 60, "every one there for the next plan")


func test_a_job_change_mid_trip_loses_nothing(t):
	pumpkin_shop()
	stocker()
	t.ok(until(is_carrying, 60.0), "")
	var carried := loaded(mo())
	var walker := mo()
	t.eq(land.staff.set_up(SAM, "Mo", {"job": "counter"}), "")
	# Wherever they are when they next look.
	walker.way = []
	step()
	t.ok(not walker.has("trip"), "the trip's over at once")
	t.eq(lost_until_done("pumpkins", 60), [], "")
	t.ok(not walker.has("trip"), "")
	t.eq(walker.get("loads", []), [], "")
	t.eq(count(crate_in, "pumpkins"), carried, "in the shop")
	t.eq(count(back, "pumpkins"), 60 - carried, "")
	t.eq(land.staff.trips.held, Stocking.no_holds(), "nothing held")

	# Someone at the counter with a plate in hand, made a Stocker.
	shop()
	land.change({"do": "staff", "name": "Kim", "by": SAM, "staff": {"look": 950, "job": "counter", "post": counter, "start": 8, "end": 16, "worked": 0.0}})
	land.staff.arrived({"staff": "Kim", "id": 950, "door": Vector2(21.5, 11.5)})
	land.set_build(fridge, {"slots": [{"item": "garden_salad", "count": 2}, null, null, null]})
	var kim := land.staff.walker_of("Kim")
	kim.fridge = fridge
	kim.dish = "garden_salad"
	land.staff._take_plate(kim)
	t.eq([kim.carries, count(fridge, "garden_salad")], ["garden_salad", 1], "a plate in hand")
	t.eq(land.staff.set_up(SAM, "Kim", {"job": "stocker"}), "")
	drive_quiet(2.0)
	t.eq(kim.carries, "", "")
	t.eq(count(fridge, "garden_salad"), 2, "the plate's back")


func test_the_end_of_the_day_loses_nothing(t):
	pumpkin_shop()
	stocker()
	t.ok(until(is_carrying, 60.0), "")
	var carried := loaded(mo())
	var walker := mo()
	land.end_day()
	t.eq(everywhere("pumpkins"), 60, "")
	t.eq(land.staff.walkers, [], "everyone's gone home")
	t.ok(not walker.has("trip"), "")
	t.eq(walker.get("loads", []), [], "")
	t.eq(count(crate_in, "pumpkins") + count(back, "pumpkins"), 60, "in the shop or the back store: %d carried" % carried)
	t.eq(land.staff.trips.held, Stocking.no_holds(), "")


# What push_warning says.
class Warnings extends Logger:
	var said: Array[String] = []
	var _lock := Mutex.new()

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			_lock.lock()
			said.append(rationale if rationale != "" else code)
			_lock.unlock()


# With every tile of the plot taken (Ruling T5a: as good as impossible), goods with nowhere to go have no ground to go on
# and are lost: the log says how many of what, at once and in a save.
func test_goods_lost_on_a_full_plot_are_in_the_log(t):
	start([SAM])
	clear_land()
	for y in Plot.SIZE.y:
		for x in Plot.SIZE.x:
			Homestead.apply(land.state, {"do": "build", "id": land.state.next_id, "build": {"what": "pile", "cell": Vector2i(x, y), "turn": 0, "left": 0, "slots": [{"item": "stone", "count": Bag.stack_of("stone")}]}})
	var warnings := Warnings.new()
	OS.add_logger(warnings)
	var walker := {"name": "Mo", "at": Vector2(5.5, 5.5), "way": [], "doing": "idle", "loads": [{"item": "pumpkins", "many": 7, "from": 0, "cell": Vector2i(5, 5)}]}
	land.staff.trips.put_away_now(walker)
	var copy := land.state.duplicate(true)
	Trips.put_back_in(copy, land.state, [{"item": "wood", "many": 3, "from": 0, "cell": Vector2i(5, 5)}])
	OS.remove_logger(warnings)
	t.eq(walker.loads, [], "")
	t.eq(warnings.said.size(), 2, "%s" % [warnings.said])
	t.ok(warnings.said.size() == 2 and warnings.said[0].contains("7 pumpkins"), "%s" % [warnings.said])
	t.ok(warnings.said.size() == 2 and warnings.said[1].contains("3 wood"), "%s" % [warnings.said])
