class_name Guide
extends Control

# One line under the clock with the next thing worth doing, until the first driver has paid,
# and then until there's a building. It's worked out from the
# land itself, so it's the same for everyone and right for anyone who joins late.

const GAP := 8.0
# With a lot planned and a lot stored, it takes too long to work out every frame.
const LOOKS_EVERY := 0.25

var _note := ChunkyButton.new([])
var _parts := []
var _looked_at := -INF


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_note)


# The next step, in parts as for Brush, or [] once there's nothing left to explain.
static func next(state: Dictionary) -> Array:
	var builds: Array = state.builds.values()
	var storage := builds.filter(func(build): return build.has("slots") and not Things.is_loose(build.what))
	var signs := builds.filter(func(build): return build.what == "sign")
	if state.is_closed and not signs.is_empty():
		return [{"icon": "sign"}, {"words": "We're closed, so nobody will buy. Click CLOSED in Business"}, Keys.part("business")]
	# Money in an honesty box counts: a driver has paid.
	if state.money > 0 or builds.any(func(build): return Tills.is_box(build) and build.get("coins", 0) > 0):
		return _next_building(state)
	if storage.any(Shack.has_tools):
		return [{"icon": "crate"}, {"words": "Take the tools out of the crate by the shack"}]
	if storage.is_empty():
		var wood := Bag.count(_everything(state), "wood")
		if wood == 0:
			return [{"key": Keys.walk_caps()}, {"words": "Walk to a tree, then hold the mouse on it to cut it down"}]
		if wood < Things.BUILDS.crate.cost.wood:
			return [{"icon": "axe"}, {"words": "Cut down more trees: %d of %d wood for a crate" % [wood, Things.BUILDS.crate.cost.wood]}]
		return [{"icon": "crate"}] + _build("a crate")
	if builds.any(func(build): return build.left > 0):
		return [{"icon": "hammer"}, {"words": "Finish what you're building: %s, then click it" % Keys.cap("build_mode")}]
	if storage.all(func(build): return Bag.is_empty(build.slots)):
		return [{"icon": "crate"}, {"words": "Pick what to store below, then right click your storage"}]
	if signs.is_empty():
		return [{"icon": "sign"}] + _build("a road sign beside the highway")
	if not builds.any(func(build): return Tills.is_till(state, build) and build.get("left", 0) <= 0):
		return [{"icon": Tills.BOX}] + _build("an honesty box near your crate")
	if Homestead.on_offer(state).is_empty():
		if _is_kept_back(state):
			return [{"icon": "crate"}, {"words": "Store more than you're keeping, or keep less in Business"}, Keys.part("business")]
		if _sells_nothing(state):
			return [{"icon": Tills.BOX}, {"words": "Choose what to sell in Business"}, Keys.part("business")]
		return [{"icon": "crate"}, {"words": "Put goods for sale in a crate near your till"}]
	return [{"icon": "ute"}, {"words": "Keep gathering. Drivers will stop."}]


# Whether every finished till still has nothing on its list.
static func _sells_nothing(state: Dictionary) -> bool:
	return state.builds.keys().all(func(id): return state.builds[id].get("left", 0) > 0 or not Tills.is_till(state, state.builds[id]) or Tills.is_blank(state, id))


# Whether an open till sells a good that's in its zone's shop storage, but all of it's being kept.
static func _is_kept_back(state: Dictionary) -> bool:
	for zone: int in Zones.index(state):
		var held := Tills.stock(state, zone)
		for id in Tills.in_zone(state, zone).filter(func(till): return Tills.is_open(state, till)):
			for item in Tills.sells(state, id):
				var have: int = held.get(item, 0)
				if item in Things.GOODS and have > 0 and have <= state.keeps.get(item, 0):
					return true
	return false


static func _next_building(state: Dictionary) -> Array:
	var has_door: bool = state.walls.values().any(func(piece): return piece.what == "door")
	if has_door and not state.floors.is_empty():
		return []
	if not state.plans.is_empty():
		var short := _short_of(state)
		if short != "":
			if not state.builds.values().any(func(build): return Things.BUILDS[build.what].get("makes", false)):
				return [{"icon": short}] + _build("a workbench, to make %s for what's drawn" % Things.ITEMS[short].name.to_lower())
			if state.work.values().any(func(work): return work.jobs.any(func(job): return job.item == short)):
				var bench := Tutorial.queued_at(state, short)
				if bench == 0 or Benches.is_worked(state, bench):
					return [{"icon": short}, {"words": "%s are being made" % Things.ITEMS[short].name}]
				return [{"icon": short}, {"words": "Click the workbench to get on with the %s" % Things.ITEMS[short].name.to_lower()}]
			return [{"icon": short}, {"words": "Stand by the workbench and make %s, for what's drawn" % Things.ITEMS[short].name.to_lower()}, Keys.part("craft")]
		return [{"icon": "hammer"}, {"words": "In build mode, click a plan to build it, floors first"}]
	if not state.walls.is_empty() and not state.floors.is_empty():
		return [{"icon": "house"}, {"words": "Draw a door in a wall"}, Keys.part("build_mode")]
	return [{"icon": "house"}, {"words": "Draw a floor, walls and a door"}, Keys.part("build_mode")]


# What has to be made before any of the plans can go up, or "".
static func _short_of(state: Dictionary) -> String:
	var kinds := {}
	for plan in state.plans.values():
		kinds[plan.what] = true
	var all := _everything(state)
	var short := ""
	for what in kinds:
		var cost: Dictionary = Things.PIECES[what].cost
		var lacks: Array = cost.keys().filter(func(item): return Bag.count(all, item) < cost[item])
		if lacks.is_empty():
			return ""
		short = lacks[0]
	return short


# Every stack that anyone's carrying, or that's stored or on the ground.
static func _everything(state: Dictionary) -> Array:
	var out := []
	for person in state.people.values():
		out.append_array(person.bar + person.get("pack", []))
	for build in state.builds.values():
		if build.has("slots"):
			out.append_array(build.slots)
	for work in state.work.values():
		for item in work.ready:
			out.append({"item": item, "count": work.ready[item]})
	return out


static func _build(what: String) -> Array:
	return [{"words": "Build %s" % what}, Keys.part("build_mode")]


# How far down the screen the hint comes, or 0 when there's none.
func bottom() -> float:
	return box().end.y


# Its line's box, or an empty one while it says nothing. The guide itself covers the window.
func box() -> Rect2:
	return _note.get_global_rect() if _note.is_visible_in_tree() else Rect2()


func show_state(state: Dictionary, corner: Rect2) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _looked_at > LOOKS_EVERY:
		_looked_at = now
		_parts = next(state)
	_note.visible = not _parts.is_empty()
	if _note.parts != _parts:
		_note.parts = _parts
	# Every time, because the window may have changed too.
	_note.reset_size()
	_note.position = Vector2(corner.position.x, corner.end.y + GAP)
