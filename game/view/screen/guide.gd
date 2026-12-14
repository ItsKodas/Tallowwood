class_name Guide
extends Control

# One line under the clock with the next thing worth doing, until the first driver has paid,
# and then until there's a building. It's worked out from the
# land itself, so it's the same for everyone and right for anyone who joins late.

const GAP := 8.0

var _note := ChunkyButton.new([])


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_note)


# The next step, in parts as for Brush, or [] once there's nothing left to explain.
static func next(state: Dictionary) -> Array:
	var builds: Array = state.builds.values()
	var storage := builds.filter(func(build): return build.has("slots") and not Things.is_loose(build.what))
	var signs := builds.filter(func(build): return build.has("sells"))
	if state.money > 0:
		return _next_building(state)
	if storage.is_empty():
		var wood: int = state.people.values().reduce(func(sum, person): return sum + Bag.count(person.bar, "wood"), 0)
		if wood == 0:
			return [{"key": "WASD"}, {"words": "Walk to a tree, then hold the mouse on it to cut it down"}]
		if wood < Things.BUILDS.crate.cost.wood:
			return [{"icon": "axe"}, {"words": "Cut down more trees: %d of %d wood for a crate" % [wood, Things.BUILDS.crate.cost.wood]}]
		return [{"icon": "crate"}, {"words": "Build a crate"}, {"key": "E"}]
	if builds.any(func(build): return build.left > 0):
		return [{"icon": "hammer"}, {"words": "Finish what you're building"}]
	if storage.all(func(build): return Bag.is_empty(build.slots)):
		return [{"icon": "crate"}, {"words": "Right click the crate to put in what's in your hand"}]
	if signs.is_empty():
		return [{"icon": "sign"}, {"words": "Build a sign beside the highway"}, {"key": "E"}]
	if signs.all(func(build): return build.sells.is_empty()):
		return [{"icon": "sign"}, {"words": "Choose what to sell at the sign"}, {"key": "F"}]
	if Homestead.on_offer(state).is_empty():
		if signs.any(func(sign): return sign.sells.any(func(item): return Homestead.stock_near(state, sign, item) > 0)):
			return [{"icon": "sign"}, {"words": "Store more than you're keeping, or keep less at the sign"}, {"key": "F"}]
		if signs.any(func(sign): return sign.sells.any(func(item): return Homestead.stock_near(state, sign, item, true) > 0)):
			return [{"icon": "crate"}, {"words": "Click the storage near the sign and let drivers buy"}]
		return [{"icon": "crate"}, {"words": "Put what's on the sign in storage near it"}]
	return [{"icon": "ute"}, {"words": "Keep gathering. Drivers will stop."}]


static func _next_building(state: Dictionary) -> Array:
	var has_door: bool = state.walls.values().any(func(piece): return piece.what == "door")
	if has_door and not state.floors.is_empty():
		return []
	if not state.plans.is_empty():
		var short := _short_of(state)
		if short != "":
			if not state.builds.values().any(func(build): return Things.BUILDS[build.what].get("makes", false)):
				return [{"icon": "hammer"}, {"words": "Build a workbench, to make %s for what's drawn" % Things.ITEMS[short].name.to_lower()}, {"key": "E"}]
			return [{"icon": short}, {"words": "Make %s at the workbench, for what's drawn" % Things.ITEMS[short].name.to_lower()}]
		return [{"icon": "hammer"}, {"words": "Take out your hammer and hold the mouse on a plan, floors first"}, {"key": "B"}]
	if not state.walls.is_empty() and not state.floors.is_empty():
		return [{"icon": "house"}, {"words": "Draw a door in a wall, with your hammer out"}, {"key": "B"}, {"key": "E"}]
	return [{"icon": "house"}, {"words": "Take out your hammer and draw a floor, walls and a door"}, {"key": "B"}, {"key": "E"}]


# What has to be made before any of the plans can go up, or "".
static func _short_of(state: Dictionary) -> String:
	var bags: Array = state.people.values().map(func(person): return person.bar)
	bags.append_array(state.builds.values().filter(func(build): return build.has("slots")).map(func(build): return build.slots))
	var short := ""
	for plan in state.plans.values():
		var cost: Dictionary = Things.PIECES[plan.what].cost
		var lacks: Array = cost.keys().filter(func(item): return bags.reduce(func(sum, bag): return sum + Bag.count(bag, item), 0) < cost[item])
		if lacks.is_empty():
			return ""
		short = lacks[0]
	return short


func show_state(state: Dictionary, corner: Rect2) -> void:
	var parts := next(state)
	_note.visible = not parts.is_empty()
	if _note.parts != parts:
		_note.parts = parts
	# Every time, because the window may have changed too.
	_note.reset_size()
	_note.position = Vector2(corner.position.x, corner.end.y + GAP)
