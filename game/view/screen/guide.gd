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
var _had_hammer := false


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_note)


# The next step, in parts as for Brush, or [] once there's nothing left to explain. The build menu isn't the one for this
# while my hammer's out, so it says to put it away.
static func next(state: Dictionary, has_hammer_out := false) -> Array:
	var builds: Array = state.builds.values()
	var storage := builds.filter(func(build): return build.has("slots") and not Things.is_loose(build.what))
	var signs := builds.filter(func(build): return build.has("sells"))
	if state.money > 0:
		return _next_building(state, has_hammer_out)
	if storage.is_empty():
		var wood := Bag.count(_everything(state), "wood")
		if wood == 0:
			return [{"key": "WASD"}, {"words": "Walk to a tree, then hold the mouse on it to cut it down"}]
		if wood < Things.BUILDS.crate.cost.wood:
			return [{"icon": "axe"}, {"words": "Cut down more trees: %d of %d wood for a crate" % [wood, Things.BUILDS.crate.cost.wood]}]
		return [{"icon": "crate"}] + _build("a crate", has_hammer_out)
	if builds.any(func(build): return build.left > 0):
		return [{"icon": "hammer"}, {"words": "Finish what you're building"}]
	if storage.all(func(build): return Bag.is_empty(build.slots)):
		return [{"icon": "crate"}, {"words": "Pick what to store below, then right click the crate"}]
	if signs.is_empty():
		return [{"icon": "sign"}] + _build("a sign beside the highway", has_hammer_out)
	if signs.all(func(build): return build.sells.is_empty()):
		return [{"icon": "sign"}, {"words": "Choose what to sell at the sign"}, {"key": "F"}]
	if Homestead.on_offer(state).is_empty():
		if signs.any(func(sign): return sign.sells.any(func(item): return Homestead.stock_near(state, sign, item) > 0)):
			return [{"icon": "sign"}, {"words": "Store more than you're keeping, or keep less at the sign"}, {"key": "F"}]
		if signs.any(func(sign): return sign.sells.any(func(item): return Homestead.stock_near(state, sign, item, true) > 0)):
			return [{"icon": "crate"}, {"words": "Click the storage near the sign and let drivers buy"}]
		return [{"icon": "crate"}, {"words": "Put what's on the sign in storage near it"}]
	return [{"icon": "ute"}, {"words": "Keep gathering. Drivers will stop."}]


static func _next_building(state: Dictionary, has_hammer_out: bool) -> Array:
	var has_door: bool = state.walls.values().any(func(piece): return piece.what == "door")
	if has_door and not state.floors.is_empty():
		return []
	if not state.plans.is_empty():
		var short := _short_of(state)
		if short != "":
			if not state.builds.values().any(func(build): return Things.BUILDS[build.what].get("makes", false)):
				return [{"icon": short}] + _build("a workbench, to make %s for what's drawn" % Things.ITEMS[short].name.to_lower(), has_hammer_out)
			return [{"icon": short}, {"words": "Make %s at the workbench, for what's drawn" % Things.ITEMS[short].name.to_lower()}]
		return [{"icon": "hammer"}, {"words": "Take out your hammer and hold the mouse on a plan, floors first"}, {"key": "B"}]
	if not state.walls.is_empty() and not state.floors.is_empty():
		return [{"icon": "house"}, {"words": "Draw a door in a wall, with your hammer out"}, {"key": "B"}, {"key": "E"}]
	return [{"icon": "house"}, {"words": "Take out your hammer and draw a floor, walls and a door"}, {"key": "B"}, {"key": "E"}]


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
		out.append_array(person.bar)
	for build in state.builds.values():
		if build.has("slots"):
			out.append_array(build.slots)
	return out


static func _build(what: String, has_hammer_out: bool) -> Array:
	if has_hammer_out:
		return [{"words": "Put your hammer away"}, {"key": "1"}, {"words": "and build %s" % what}, {"key": "E"}]
	return [{"words": "Build %s" % what}, {"key": "E"}]


func show_state(state: Dictionary, corner: Rect2, has_hammer_out: bool) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _looked_at > LOOKS_EVERY or has_hammer_out != _had_hammer:
		_looked_at = now
		_had_hammer = has_hammer_out
		_parts = next(state, has_hammer_out)
	_note.visible = not _parts.is_empty()
	if _note.parts != _parts:
		_note.parts = _parts
	# Every time, because the window may have changed too.
	_note.reset_size()
	_note.position = Vector2(corner.position.x, corner.end.y + GAP)
