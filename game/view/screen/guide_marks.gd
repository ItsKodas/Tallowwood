class_name GuideMarks
extends Control

# Where the first-days guide's next task is (Tutorial's marks): a chunky arrow bobbing over it, or at the edge of the screen
# pointing the way when it's off it. Something to build gets a patch of ground marked where it could go (GuideSpots), and
# something to press on the screen gets an orange pulse round it. The old shack's gaps are marked just as they are.
#
# A delivery that's come (GuideCard.deliveries) gets the arrow too, when there's no guide or it's put away, or its next task is only waiting.
#
# One thing at a time, worked out here for whoever's playing on this PC and never sent. It never moves or turns the camera.

# Looking for the nearest tree goes through a lot of land, so what's marked is worked out a few times a second and only bobs in
# between. A spot to build on is dearer still: it's checked less often, and if there's none it's a while before the next look.
const LOOKS_EVERY := 0.25
const TRIES_AGAIN := 8.0
const CHECKS_EVERY := 1.0
# How far off a tree, a boulder or a crop can be and still be marked, in tiles, and how much nearer another has to be before the
# arrow leaves the one it's on.
const SEES := 45
const STICKS := 3.0
# The arrow: this many chunky pixels across, bobbing this many, and its point this many above what it's over.
const CELLS := 19
const BOBS := 3.0
const BOB_SPEED := 4.0
const LIFT := 2.0
const EDGE_IN := 30.0
# How high up things are, in tiles, for the arrow to clear them.
const BUILD_HIGH := {"sign": 3.4, "tank": 1.8, "fridge": 1.6, "help_wanted": 1.5}
const GROUND_HIGH := 0.35
# Just over what's on a window's ledge.
const LEDGE_HIGH := 1.4
const PATCH_LOW := -0.02
# How much of the patch shows through the grass and trees in front of it.
const THROUGH := 0.75
const PULSE_SPEED := 5.0
# How far out from a missing wall its mark goes, so it's wide enough to see.
const WALL_OUT := 0.06
# Its shape pointing right, from -1 to 1 each way.
const SHAPE: Array[Vector2] = [Vector2(0.95, 0.0), Vector2(0.05, 0.85), Vector2(0.05, 0.33), Vector2(-0.9, 0.33), Vector2(-0.9, -0.33), Vector2(0.05, -0.33), Vector2(0.05, -0.85)]
const SHINE := Color("ffc070")
const WALK_TO_BENCH := "You're too far from the workbench. Close this, walk up to it and press {craft} again."
const HALF_BENCH := "Finish building your workbench first."
const NO_BENCH := "There's no workbench now. Press {build_mode} and build another."

# Drawn over panels, so main adds it further up.
var pulses := Control.new()
# What's marked: where in the world, or null.
var at: Variant = null
# The patch to build on, as GuideSpots has it, or {}. For the old shack's gaps it's {"ats"}, each named as in Edges.
var spot := {}
# What to say when I can't do the next thing from where I am, or "", for the guide's card.
var says := ""
# Gives where on the screen to pulse, as a Rect2 with no size when it's not there, or an empty Callable.
var _press := Callable()
var _main: Main
var _time := 0.0
var _until_look := 0.0
var _no_spot_until := {}
# When the spot marked was last known to be good.
var _good_until := 0.0
# The wild thing or crop the arrow's on, so it stays on it.
var _on: Variant = null
var _patch := MeshInstance3D.new()
var _patch_is := {}
# The arrow's pixels for each way it points, in eighths of a turn: {way: [[Vector2i, Color]]}.
var _arrows := {}


func _init(main: Main) -> void:
	_main = main
	for part: Control in [self, pulses]:
		part.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pulses.draw.connect(_draw_pulse)
	var paint := SideMarks.make_paint(false)
	paint.next_pass = SideMarks.make_paint(true)
	paint.next_pass.albedo_color.a = THROUGH
	_patch.material_override = paint
	_patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_patch.position.y = PATCH_LOW
	_patch.visible = false


# The patch goes in the world.
func patch() -> MeshInstance3D:
	return _patch


# Every frame. shown is whether there's a guide or a delivery to mark and nothing full screen is over the land.
func step(delta: float, shown: bool) -> void:
	visible = shown and _main.panel == null
	pulses.visible = shown
	_time += delta
	_until_look -= delta
	if not shown:
		at = null
		spot = {}
		says = ""
		_press = Callable()
		_until_look = 0.0
	elif _until_look <= 0.0:
		_until_look = LOOKS_EVERY
		_look(Session.state)
	_show_patch()
	queue_redraw()
	pulses.queue_redraw()


# What to mark.

func _look(state: Dictionary) -> void:
	at = null
	_press = Callable()
	var was := spot
	spot = {}
	says = ""
	var card := _main.guide_card
	var is_guiding := Tutorial.is_on(state) and not card.is_put_away
	if is_guiding:
		_look_for_guide(state, was)
	if not is_guiding or not Tutorial.needs_controls(state, Session.me) and Tutorial.is_waiting(state):
		var ids := card.shown_deliveries()
		if not ids.is_empty():
			_mark_nearest(state, func(id, _build): return id in ids)


func _look_for_guide(state: Dictionary, was: Dictionary) -> void:
	if Tutorial.needs_controls(state, Session.me):
		if _main.guide_card.next_control() == "hotbar" and _main.panel == null and not _main.build_mode.is_on:
			_press = func(): return _main.hud.bar.get_global_rect()
		return
	# Keeping some back is only pointed out once a till's card is open, as nothing waits on it.
	if _main.panel != null and Tutorial.wants_kept(state):
		_mark_keep(state)
	var task := Tutorial.next_task(state)
	var mark: Dictionary = task.get("mark", {})
	if mark.get("does", "") == "start_day":
		var morning := _main.around.screen as MorningCard
		if morning != null and morning.go_button != null:
			_press_on(morning.go_button)
		return
	# Everything else is at the stop, once the day's started.
	if mark.is_empty() or _main.around.showing != "" or not _main.is_at_stop():
		return
	_mark(state, mark, was)


func _mark(state: Dictionary, mark: Dictionary, was: Dictionary) -> void:
	match mark.does:
		"take_tools":
			if Tutorial.has_tools(state, Session.me):
				return
			if _main.panel == null and not _main.build_mode.is_on:
				_mark_nearest(state, func(_id, build): return Shack.has_tools(build))
			elif _main.panel is StoragePanel and _main.panel.take_everything_button != null:
				_press_on(_main.panel.take_everything_button)
		"hit":
			_mark_wild(state, mark.wild, mark.get("with", Things.AXE))
		"seat":
			# The one that's down needs moving, not another beside it.
			var seats := Tutorial.seats(state)
			if seats.is_empty():
				_mark_build(state, "stump", was)
			elif _main.panel == null:
				_point_at(seats[-1])
		"build":
			_mark_build(state, mark.what, was)
		"mend":
			_mark_mend(state, mark.what, was)
		"roof":
			_mark_roof(state, was)
		"join":
			_mark_join(state, was)
		"make":
			_mark_make(state, mark.item, was)
		"dig":
			_mark_dig(state, was)
		"plant":
			if not Tutorial.has_empty_bed(state):
				_mark_dig(state, was)
			elif not _mark_lost(state, Things.SEEDS, was) and _is_ready_with(func(item): return Garden.crop_of(item) != ""):
				_mark_soil(state, func(cell): return Garden.can_plant(state.soil[cell]))
		"fill":
			if not _mark_lost(state, Things.CANS, was) and _is_ready_with(func(item): return item in Things.CANS):
				_mark_nearest(state, func(id, _build): return Water.fills_cans(state, id))
		"water":
			if not Tutorial.has_crops(state):
				_mark(state, {"does": "plant"}, was)
				return
			if _mark_lost(state, Things.CANS, was) or not _is_ready_with(func(item): return item in Things.CANS):
				return
			if state.people[Session.me].get("water", 0) > 0:
				_mark_soil(state, func(cell): return Water.needs_water(state, cell))
			else:
				_mark_nearest(state, func(id, _build): return Water.fills_cans(state, id))
		"choose":
			_mark_nearest(state, func(id, build): return Tills.is_box(build) and not Tutorial.lists_something(state, id))
		"stock":
			_mark_stock(state)
		"choose_pile":
			_mark_choose_pile(state, was)
		"pile_up":
			_mark_pile_up(state, was)
		"applicant":
			at = _main.above_speaker(state.get("applicant", {}).get("id", 0))
		"farmer":
			at = _main.above_speaker(Farmer.waiting_id(state))
		"staff":
			_mark_staff(state)
		"order":
			_mark_order(state, mark.from, mark.item)
		"pick":
			# Whichever's ripe, not only the first on the list.
			var wanted := Tutorial.ripe_wanted(state)
			_mark_soil(state, func(cell): return state.soil[cell].get("what", "") in wanted and Garden.is_ripe(state.soil[cell], state.day))
		"use":
			_mark_use(state, mark.what)
		"behind_bell":
			_mark_behind(state)


func _mark_behind(state: Dictionary) -> void:
	var bells := Dishes.serving_spots(state).filter(func(id): return Tills.menu(state, id).has(Tutorial.SALAD))
	if not bells.is_empty() and Tutorial.have(state, Tutorial.SALAD) > 0:
		var stand := Dishes.behind(state, state.builds[bells[0]])
		at = Vector3(stand.x, GROUND_HIGH, stand.y)
		spot = {"what": GuideSpots.BED, "cell": Vector2i(stand.floor()), "turn": 0}


func _mark_dig(state: Dictionary, was: Dictionary) -> void:
	if _mark_lost(state, [Things.HOE], was) or not _is_ready_with(func(item): return item == Things.HOE):
		return
	# A bed that's gone rough comes before a new one.
	if Tutorial.has_rough_bed(state):
		_mark_soil(state, func(cell): return Farming.is_too_rough(state, cell))
	else:
		_mark_spot(state, GuideSpots.BED, was)


# When nobody here has any of these on them any more: where they are, or where to get more. Gives whether that's so.
func _mark_lost(state: Dictionary, items: Array, was: Dictionary) -> bool:
	if Tutorial.is_carried(state, items):
		return false
	for item: String in items:
		if _mark_take(state, item):
			return true
	if _mark_nearest(state, func(_id, build): return items.any(func(item): return Bag.count(build.get("slots", []), item) > 0)) != 0:
		return true
	if Things.RECIPES.has(items[0]):
		if Things.made_at(items[0]) == "workbench":
			_mark_make(state, items[0], was)
	elif not items.any(func(item): return Tutorial.is_coming(state, item)):
		_mark_order(state, "seeds", items[0])
	return true


# Take, or the way to it, when some of this is made and still at a workbench. Gives whether it is.
func _mark_take(state: Dictionary, item: String) -> bool:
	var bench := Tutorial.waits_at(state, item)
	if bench == 0:
		return false
	var crafting := _main.crafting()
	if crafting != null and crafting.bench_queue.bench == bench:
		_press_on(crafting.bench_queue.take_button())
	elif crafting != null:
		_send_to_bench()
	else:
		_point_at(state.builds[bench])
	return true


# There's enough of these at the stop, but not for me to use: what's still at a workbench, then more of it, unless someone
# else has all it takes.
func _mark_short(state: Dictionary, short: Dictionary, cost: Dictionary, was: Dictionary) -> void:
	for item: String in short:
		if _mark_take(state, item):
			return
	if Tutorial.who_has(state, cost, Session.me) == "" and short.keys()[0] != "glass":
		_mark_source(state, short.keys()[0], was)


# The + on the first thing a box's card has one for.
func _mark_keep(state: Dictionary) -> void:
	for card: TillCard in _main.panel.find_children("*", "TillCard", true, false):
		if Tills.is_box(state.builds.get(card.till, {})) and not card.keep_boxes.is_empty():
			_press_on(card.keep_boxes.values()[0].plus_button())
			return


func _press_on(button: Control) -> void:
	# Weakly, as a panel can go between one look and the next.
	var about: WeakRef = weakref(button)
	_press = func():
		var one: Control = about.get_ref()
		return _seen_of(one, one.get_global_rect()) if one != null and one.is_visible_in_tree() else Rect2()


# As much of this as shows, when it's in a list that may be scrolled past it.
static func _seen_of(on: Control, rect: Rect2) -> Rect2:
	var over := on.get_parent()
	while over is Control:
		if over is ScrollContainer:
			rect = rect.intersection(over.get_global_rect())
		over = over.get_parent()
	return rect


# Whether what this needs is in my hand. When it's elsewhere on my hotbar its slot's marked first. When I haven't got one at all,
# somebody else might. One in my backpack has its slot marked while that's open, and the help line says so till then.
func _is_ready_with(wants: Callable) -> bool:
	if _main.build_mode.is_on:
		return false
	var in_pack := _slot_with(Session.state.people[Session.me].get("pack", []), wants)
	if _main.panel != null:
		if _main.panel is CharacterPanel and in_pack != -1 and _slot_with(Session.my_bar(), wants) == -1:
			var row: WeakRef = weakref(_main.panel.pack_row)
			_press = func(): return _seen_of(row.get_ref(), row.get_ref().global_rect_of(in_pack)) if row.get_ref() != null else Rect2()
		return false
	var holding: Variant = _main.hands.in_hand()
	if holding != null and wants.call(holding.item):
		return true
	var on_bar := _slot_with(Session.my_bar(), wants)
	if on_bar != -1:
		_press = func(): return _main.hud.bar.global_rect_of(on_bar)
		return false
	return in_pack == -1


static func _slot_with(slots: Array, wants: Callable) -> int:
	return slots.find_custom(func(slot): return slot != null and wants.call(slot.item))


func _mark_wild(state: Dictionary, kinds: Array, tool: String) -> void:
	# Put away in storage, that's where to go first.
	var any := Things.of_kind(tool)
	if not Tutorial.is_carried(state, any) and _mark_nearest(state, func(_id, build): return any.any(func(item): return Bag.count(build.get("slots", []), item) > 0)) != 0:
		return
	if not _is_ready_with(func(item): return item in any):
		return
	var cell: Variant = _nearest_cell(func(one): return state.wild.get(one, "") in kinds)
	if cell != null:
		var middle := Plot.middle(Rect2i(cell, Vector2i.ONE))
		at = Vector3(middle.x, Hands.HEIGHTS.get(state.wild[cell], 0.6), middle.y)


# The nearest bed that will do.
func _mark_soil(state: Dictionary, will_do: Callable) -> void:
	if _main.panel != null or _main.build_mode.is_on:
		return
	# There are only ever a few beds, so all of them are looked at, not all the land round me.
	var me := _main.folks.spot
	var least := INF
	var best: Variant = null
	for cell: Vector2i in state.soil:
		var far := me.distance_to(Vector2(cell) + Vector2.ONE * 0.5) - (STICKS if _on is Vector2i and _on == cell else 0.0)
		if far < least and will_do.call(cell):
			best = cell
			least = far
	_on = best
	if best != null:
		at = Vector3(best.x + 0.5, 0.7, best.y + 0.5)


# Round me in rings, so it stops at the first ones it comes to. Stays on the one it was on unless another's a good bit nearer.
func _nearest_cell(will_do: Callable) -> Variant:
	var me := _main.folks.spot
	var middle := Vector2i(me.floor())
	var least := INF
	var best: Variant = null
	if _on is Vector2i and will_do.call(_on):
		best = _on
		least = maxf(me.distance_to(Vector2(_on) + Vector2.ONE * 0.5) - STICKS, 0.0)
	for ring in SEES:
		if ring - 1 > least:
			break
		for step_on in range(-ring, ring + 1):
			for cell: Vector2i in [middle + Vector2i(step_on, -ring), middle + Vector2i(step_on, ring), middle + Vector2i(-ring, step_on), middle + Vector2i(ring, step_on)]:
				var far := me.distance_to(Vector2(cell) + Vector2.ONE * 0.5)
				if far < least and will_do.call(cell):
					best = cell
					least = far
	_on = best
	return best


# The nearest finished build that will do. Gives its id, or 0.
func _mark_nearest(state: Dictionary, will_do: Callable) -> int:
	var best := 0
	var least := INF
	for id in state.builds:
		var build: Dictionary = state.builds[id]
		if build.left > 0 or not will_do.call(id, build):
			continue
		var far := _main.folks.spot.distance_to(Plot.middle_of(build))
		if far < least:
			best = id
			least = far
	if best != 0:
		_point_at(state.builds[best])
	return best


func _point_at(build: Dictionary) -> void:
	if _main.panel != null:
		return
	var middle := Plot.middle_of(build)
	at = Vector3(middle.x, BUILD_HIGH.get(build.what, 1.1), middle.y)


# One that's planned or half built comes first, then what it's short of, then where it could go.
func _mark_build(state: Dictionary, what: String, was: Dictionary) -> void:
	if _main.panel != null and _main.crafting() == null and not _main.panel is PhonePanel:
		return
	for build: Dictionary in state.builds.values():
		if Tutorial.is_a(build.what, what) and build.left > 0:
			_point_at(build)
			return
	var short := Tutorial.lacks(state, Things.BUILDS[what].cost)
	if not short.is_empty():
		_mark_source(state, short.keys()[0], was)
		return
	var mine := Tutorial.out_of_reach(state, Things.BUILDS[what].cost, Session.me)
	if not mine.is_empty():
		_mark_short(state, mine, Things.BUILDS[what].cost, was)
		return
	if _main.panel != null:
		return
	for plan: Dictionary in state.get("wanted", {}).values():
		if Tutorial.is_a(plan.what, what):
			_point_at(plan)
			return
	# There's glass, but it's still on the pallet or in a crate somewhere.
	if Things.BUILDS[what].cost.has("glass") and Homestead.has_of(state, Session.me, _main.folks.spot, "glass") == 0 \
			and _mark_nearest(state, func(_id, build): return Bag.count(build.get("slots", []), "glass") > 0) != 0:
		return
	if _main.build_mode.is_on and not (_main.hands.mode == Hands.PLACING and _main.hands.what == what):
		_mark_tray(what)
		return
	_mark_spot(state, what, was)


# The old shack's missing floor or walls, all of them at once: whatever's in the way of one first, then planks, then the way
# to the card, then the gaps.
func _mark_mend(state: Dictionary, what: String, was: Dictionary) -> void:
	if Shack.where(state) == null or _main.panel != null and _main.crafting() == null:
		return
	var task := "shack_floor" if Things.PIECES[what].is_floor else "shack_walls"
	var gaps := Tutorial.shack_gaps(state, task)
	if gaps.is_empty():
		return
	if _mark_blocked(state, gaps) or _mark_no_planks(state, task, Things.PIECES[what].cost, was):
		return
	if _main.panel != null:
		return
	if _main.build_mode.is_on and not (_main.hands.mode == Hands.DRAWING and _main.hands.what in PieceKinds.kinds_of(what)):
		_mark_tray(what)
	_show_gaps(gaps)


# The Roof button, then the shack, then the button that puts it on.
func _mark_roof(state: Dictionary, was: Dictionary) -> void:
	if Shack.where(state) == null:
		return
	if _main.tray.roof_card != null:
		var put_on := _main.tray.roof_card.put_on_button()
		if _main.tray.roof_card.cells.has(Vector2i(Plot.middle(Shack.area(state)).floor())) and not put_on.disabled:
			_press_on(put_on)
		return
	if _main.panel != null and _main.crafting() == null:
		return
	var gaps := Tutorial.shack_gaps(state, "shack_roof")
	if _mark_blocked(state, gaps):
		return
	if not gaps.is_empty():
		_show_gaps(gaps)
		return
	if _mark_no_planks(state, "shack_roof", Tutorial.shack_cost(state, "shack_roof"), was) or _main.panel != null:
		return
	if _main.build_mode.is_on and _main.build_mode.tool != BuildMode.ROOF:
		_press_on(_main.tray.tool_button(BuildMode.ROOF))
	var middle := Plot.middle(Shack.area(state))
	at = Vector3(middle.x, PieceLook.HIGH, middle.y)


# The Pipes button, then the first building with a roof to drag from.
func _mark_join(state: Dictionary, was: Dictionary) -> void:
	if not Tutorial.is_done(state, "shack_roof"):
		_mark_roof(state, was)
		return
	if _main.panel != null or Water.tank_in(state) == 0:
		return
	if _main.build_mode.is_on and _main.build_mode.tool != BuildMode.PIPES:
		_press_on(_main.tray.tool_button(BuildMode.PIPES))
		return
	var roofs: Array = Pipes.net(state).roofs
	if roofs.is_empty():
		return
	var middle := Vector2.ZERO
	for cell: Vector2i in roofs[0].cells:
		middle += (Vector2(cell) + Vector2.ONE / 2.0) / roofs[0].cells.size()
	at = Vector3(middle.x, PieceLook.HIGH, middle.y)


# Whatever's where a floor or a wall has to go. Gives whether there's anything.
func _mark_blocked(state: Dictionary, gaps: Array[Vector2i]) -> bool:
	var in_the_way: Variant = Shack.blocked(state, gaps)
	if in_the_way != null and _main.panel == null:
		var middle := Edges.middle(in_the_way)
		at = Vector3(middle.x, 1.1, middle.y)
	return in_the_way != null


# Where to get planks, when there aren't enough for what's left, or not for me to use. each is what I'd pay in one go.
func _mark_no_planks(state: Dictionary, task: String, each: Dictionary, was: Dictionary) -> bool:
	if not Tutorial.lacks(state, Tutorial.shack_cost(state, task)).is_empty():
		_mark_source(state, "planks", was)
		return true
	var mine := Tutorial.out_of_reach(state, each, Session.me)
	if not mine.is_empty():
		_mark_short(state, mine, each, was)
	return not mine.is_empty()


# The arrow's over the one nearest the middle of them all, as they needn't be side by side.
func _show_gaps(gaps: Array[Vector2i]) -> void:
	spot = {"ats": gaps}
	var among := Vector2.ZERO
	for gap in gaps:
		among += Edges.middle(gap) / gaps.size()
	var middle := Edges.middle(gaps[0])
	for gap in gaps:
		if Edges.middle(gap).distance_to(among) < middle.distance_to(among):
			middle = Edges.middle(gap)
	at = Vector3(middle.x, GROUND_HIGH, middle.y)


# The way to its card: its tab, then the card.
func _mark_tray(what: String) -> void:
	var tray := _main.tray
	if BuildTray.category != BuildTray.tab_of(what):
		_press_on(tray.tab_button(BuildTray.tab_of(what)))
	else:
		# A floor or a wall's card shows whichever kind I last picked.
		var tiles := tray.tiles().filter(func(tile): return tile.what == what or what in tile.kinds)
		# One that isn't open yet can't be pressed.
		if not tiles.is_empty() and tiles[0].lock == Unlocks.OPEN:
			var about: WeakRef = weakref(tiles[0])
			# Scrolled off, it's the end of the row that it's past.
			_press = func():
				var tile: Control = about.get_ref()
				if tile == null or not tile.is_visible_in_tree():
					return Rect2()
				var room := tray.cards_room()
				var seen := tile.get_global_rect().intersection(room)
				if seen.size.x >= 8.0:
					return seen
				var is_left := tile.get_global_rect().position.x < room.position.x
				return Rect2(Vector2(room.position.x if is_left else room.end.x - 12.0, room.position.y), Vector2(12.0, room.size.y))


func _mark_spot(state: Dictionary, what: String, was: Dictionary) -> void:
	if _time < _no_spot_until.get(what, 0.0):
		return
	if was.get("what", "") == what and _time < _good_until:
		spot = was
	else:
		spot = GuideSpots.find(state, what, was)
		_good_until = _time + CHECKS_EVERY
	if spot.is_empty():
		_no_spot_until[what] = _time + TRIES_AGAIN
		return
	if spot.has("ledge"):
		var sill := Edges.middle(spot.ledge)
		at = Vector3(sill.x, LEDGE_HIGH, sill.y)
		return
	var middle := Plot.middle(GuideSpots.area(spot))
	at = Vector3(middle.x, GROUND_HIGH, middle.y)


# Where to get more of something.
func _mark_source(state: Dictionary, item: String, was: Dictionary) -> void:
	match item:
		"planks":
			_mark_make(state, "planks", was)
		"glass":
			if not Tutorial.is_coming(state, "glass"):
				_mark_order(state, "glass", "glass")
		"stone":
			_mark_wild(state, ["boulder"], Things.PICKAXE)
		"sticks":
			_mark_wild(state, ["wattle", "gum", "bush"], Things.AXE)
		_:
			_mark_wild(state, ["gum", "wattle", "log"], Things.AXE)


func _mark_make(state: Dictionary, item: String, was: Dictionary) -> void:
	var queued := Tutorial.queued_at(state, item)
	if queued != 0:
		# There's no room at it for me, so they've got it in hand.
		if Benches.why_not(state, queued, Session.me) != "":
			return
		# Back to the bench it's waiting at, and to work.
		var menu := _main.crafting()
		if menu != null and menu.bench_queue.bench == queued:
			_press_on(menu.bench_queue.work_button())
		elif menu != null:
			_send_to_bench()
		else:
			_point_at(state.builds[queued])
		return
	if not Tutorial.is_being_made(state, item):
		var short := Tutorial.lacks(state, Things.RECIPES[item].takes)
		if not short.is_empty():
			if short.keys()[0] != item:
				_mark_source(state, short.keys()[0], was)
			return
		var mine := Tutorial.out_of_reach(state, Things.RECIPES[item].takes, Session.me)
		if not mine.is_empty():
			_mark_short(state, mine, Things.RECIPES[item].takes, was)
			return
		var crafting := _main.crafting()
		if crafting != null:
			# Only what can be made where I'm standing shows.
			if not crafting.squares.has(item) or not crafting.squares[item].is_here:
				_send_to_bench()
			elif crafting.picked != item:
				_press_on(crafting.squares[item])
			elif not crafting.make_button.disabled:
				_press_on(crafting.make_button)
			return
	if not Tutorial.has_bench(state):
		says = _no_bench(state)
		_mark_build(state, "workbench", was)
	elif _main.panel == null and not _main.build_mode.is_on:
		_mark_nearest(state, func(_id, build): return build.what == "workbench")


# Crafting's open, too far from the workbench for what's next.
func _send_to_bench() -> void:
	says = WALK_TO_BENCH if Tutorial.has_bench(Session.state) else _no_bench(Session.state)
	_press_on((_main.panel as CharacterPanel).close_button())


func _no_bench(state: Dictionary) -> String:
	return HALF_BENCH if Tutorial.stands(state, "workbench") else NO_BENCH


# Wood or stone in my hand, then the crate.
func _mark_stock(state: Dictionary) -> void:
	var is_stock := func(item): return item in Tutorial.STOCK
	if not Tutorial.STOCK.any(func(item): return Carry.count(state.people[Session.me], item) > 0):
		if _main.panel == null and not _main.build_mode.is_on:
			_mark_source(state, "wood", {})
		return
	if not _is_ready_with(is_stock):
		return
	var shops: Array = state.builds.keys().filter(func(id): return Tills.is_box(state.builds[id]) and state.builds[id].left <= 0)
	var storage := []
	for id in shops:
		storage.append_array(Tills.shop_storage(state, Zones.zone_of(state, id)))
	_mark_nearest(state, func(id, _build): return id in storage)


# One that's for nothing yet, or if it's been taken down, somewhere for another or the one that's going up.
func _mark_choose_pile(state: Dictionary, was: Dictionary) -> void:
	if not Tutorial.is_done(state, "pile"):
		_mark_build(state, Things.BLANK_PILE, was)
	else:
		_mark_nearest(state, func(_id, build): return build.what == Things.BLANK_PILE)


# The stockpile, once I've some of what it's for. It goes in from my backpack too, so it needn't be in my hand.
func _mark_pile_up(state: Dictionary, was: Dictionary) -> void:
	if Tutorial.piled_goods(state).is_empty():
		_mark_choose_pile(state, was)
		return
	if _main.panel != null or _main.build_mode.is_on:
		return
	var goods := Tutorial.piled_goods(state)
	if goods.any(func(item): return Carry.count(state.people[Session.me], item) > 0):
		_mark_nearest(state, func(_id, build): return Carry.count(state.people[Session.me], Things.piled_in(build.what)) > 0 if Things.is_stockpile(build.what) and build.what != Things.BLANK_PILE else false)
	elif not goods.is_empty() and goods[0] in ["wood", "stone", "sticks", "planks"]:
		_mark_source(state, goods[0], {})


func _mark_staff(state: Dictionary) -> void:
	if _main.panel != null or _main.build_mode.is_on:
		return
	var least := INF
	for one: Dictionary in state.get("staff", {}).values():
		var above: Variant = _main.above_speaker(one.get("look", 0))
		if above is Vector3 and Vector2(above.x, above.z).distance_to(_main.folks.spot) < least:
			least = Vector2(above.x, above.z).distance_to(_main.folks.spot)
			at = above
	if state.get("staff", {}).is_empty():
		_mark_nearest(state, func(_id, build): return build.what == "help_wanted")


# Money first, then the phone, Delivery, who sells it, how many, and the order button.
func _mark_order(state: Dictionary, from: String, item: String) -> void:
	if _main.panel is PhonePanel:
		var phone: PhonePanel = _main.panel
		var button: Control = null
		if phone.app == PhonePanel.HOME:
			button = phone.app_tile(PhonePanel.DELIVERY)
		elif phone.app == PhonePanel.DELIVERY:
			button = phone.delivery().press_for(from, item)
			if button == null and phone.delivery().from not in ["", from]:
				button = phone.back_button
		else:
			button = phone.home_button
		if button != null:
			_press_on(button)
	elif _main.panel == null:
		if state.money < Pages.BUSINESSES[from].sells[item] + Pages.BUSINESSES[from].standard.fee:
			_mark_nearest(state, func(_id, build): return Tills.is_box(build) and build.get("coins", 0) > 0)
		elif not _main.build_mode.is_on:
			_press_on(_main.hud.phone_button())


func _mark_use(state: Dictionary, what: String) -> void:
	if _main.panel != null or _main.build_mode.is_on:
		return
	match what:
		"fridge":
			_mark_nearest(state, func(_id, build): return build.what == what and Bag.count(build.get("slots", []), Tutorial.SALAD) > 0)
		"bell":
			# They can have given up and gone. Then it's back behind the bell for the next.
			if Tutorial.is_done(state, "ordered"):
				_mark_nearest(state, func(_id, build): return build.get("ticket") is Dictionary and build.ticket.get("dish", "") == Tutorial.SALAD)
			else:
				_mark_behind(state)
		_:
			if Tutorial.CROPS.all(func(item): return Tutorial.have(state, item) > 0) or state.get("prepping", {}).has(Session.me):
				_mark_nearest(state, func(_id, build): return build.what == what)


# Drawing it.

# Outlined on the ground, fainter in the middle.
func _show_patch() -> void:
	_patch.visible = visible and not spot.is_empty()
	if not _patch.visible:
		return
	(_patch.material_override as StandardMaterial3D).albedo_color.a = 0.8 + 0.2 * sin(_time * PULSE_SPEED)
	if _patch_is == spot:
		return
	_patch_is = spot
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	if spot.has("ats"):
		for gap: Vector2i in spot.ats:
			_outline(tool, Rect2(Edges.cell_of(gap), Vector2.ONE).grow(-SideMarks.INSET) if Edges.is_cell(gap) else Edges.rect(gap).grow(WALL_OUT))
	elif spot.has("ledge"):
		_outline(tool, Edges.rect(spot.ledge).grow(WALL_OUT))
	else:
		_outline(tool, Rect2(GuideSpots.area(spot)).grow(-SideMarks.INSET))
	_patch.mesh = tool.commit()


static func _outline(tool: SurfaceTool, box: Rect2) -> void:
	var thick := SideMarks.THICK * 1.6
	SideMarks.add_box(tool, box, Color(PlainLook.HIGHLIGHT, 0.7))
	for edge in [Rect2(box.position, Vector2(box.size.x, thick)), Rect2(box.position + Vector2(0.0, box.size.y - thick), Vector2(box.size.x, thick)),
			Rect2(box.position + Vector2(0.0, thick), Vector2(thick, box.size.y - thick * 2.0)), Rect2(box.position + Vector2(box.size.x - thick, thick), Vector2(thick, box.size.y - thick * 2.0))]:
		SideMarks.add_box(tool, edge, SideMarks.EDGE)


func _draw() -> void:
	if at == null:
		return
	var each := Pixels.of(self)
	var half := CELLS / 2.0 * each
	var bob := roundf((sin(_time * BOB_SPEED) + 1.0) / 2.0 * BOBS) * each
	var target := _main.screen.on_screen(at)
	var covers := _covers()
	var room := Rect2(Vector2.ZERO, Vector2(size.x, _bottom())).grow(-EDGE_IN)
	if room.size.x <= 0.0 or room.size.y <= 0.0:
		return
	var over := target - Vector2(0.0, half + LIFT * each)
	if room.grow(EDGE_IN - half).has_point(over) and not covers.any(func(cover): return cover.grow(half).has_point(over)):
		_draw_arrow(over - Vector2(0.0, bob), 2, each)
		return
	var edge := Overlay.out_from_under(target.clamp(room.position, room.end), room, covers, half + BOBS * each)
	var towards := (target - edge).angle()
	_draw_arrow(edge - Vector2.from_angle(towards) * bob, posmod(roundi(towards / (PI / 4.0)), 8), each)


# How far down the land shows: above the build tray, or the hotbar.
func _bottom() -> float:
	return _main.tray.top() if _main.build_mode.is_on else _main.hud.top_of_bar()


func _covers() -> Array[Rect2]:
	var out: Array[Rect2] = _main.overlay_covers()
	for one: Control in [_main.guide_card, _main.orders_list, _main.hud.phone_button()]:
		if one.is_visible_in_tree():
			out.append(one.get_global_rect())
	return out


# way is in eighths of a turn from pointing right, clockwise.
func _draw_arrow(middle: Vector2, way: int, each: float) -> void:
	if not _arrows.has(way):
		_arrows[way] = arrow_pixels(way, CELLS, PlainLook.HIGHLIGHT, SHINE)
	var corner := Brush.snapped_on(self, middle - Vector2.ONE * CELLS / 2.0 * each)
	for one in _arrows[way]:
		draw_rect(Rect2(corner + Vector2(one[0]) * each, Vector2.ONE * each), one[1])


# An arrow this many pixels across, drawn from its shape a pixel at a time, with a dark edge all round and a lighter one up its top left.
static func arrow_pixels(way: int, across: int, colour: Color, shine: Color) -> Array:
	var shape := PackedVector2Array()
	for point in SHAPE:
		shape.append((point.rotated(way * PI / 4.0) * (across / 2.0 - 1.0)) + Vector2.ONE * across / 2.0)
	var filled := {}
	for x in across:
		for y in across:
			if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), shape):
				filled[Vector2i(x, y)] = true
	var out := []
	for x in range(-1, across + 1):
		for y in range(-1, across + 1):
			var cell := Vector2i(x, y)
			if filled.has(cell):
				var is_lit: bool = not filled.has(cell + Vector2i.UP) or not filled.has(cell + Vector2i.LEFT)
				out.append([cell, shine if is_lit else colour])
			elif [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT].any(func(way_to): return filled.has(cell + way_to)):
				out.append([cell, PlainLook.FIELD])
	return out


# A thick orange edge round what to press, breathing in and out.
func _draw_pulse() -> void:
	if not _press.is_valid():
		return
	var rect: Rect2 = _press.call()
	if not rect.has_area():
		return
	var each := Pixels.of(pulses)
	var beat := (sin(_time * PULSE_SPEED) + 1.0) / 2.0
	var box := rect.grow((1.0 + roundf(beat * 2.0)) * each)
	box = Rect2(Brush.snapped_on(pulses, box.position), box.size)
	for i in 2:
		pulses.draw_rect(box.grow((i - 0.5) * each), Color(SHINE if i == 0 else PlainLook.HIGHLIGHT, 0.65 + 0.35 * beat), false, each)
