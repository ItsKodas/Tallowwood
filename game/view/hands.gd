class_name Hands
extends Node3D

# What I do: swinging tools, hammering, placing things, taking them down, and using what's close by. Its children mark
# what that would be, in the world.

# Something I should know, in a few words.
signal said(text: String)
signal opened(id: int)
# What's in my hand, right clicked into a wheelie bin.
signal binned(id: int, slot: int, many: int)
# In build mode with Roof picked: the roof panel for the building there.
signal roof_asked(at: Vector2i)
# What's picked out in build mode has been picked, let go of, or trimmed as the land changed.
signal selection_changed
# Del in Build would take down more than Selection.ASKS_OVER things: confirm_take_down does it.
signal asks_to_take_down(count: int)

# How far the mouse goes before letting go puts it down, or a press with nothing picked is a drag rather than a click.
const DRAGS_FROM := 18.0
# With nothing picked, the button is down and hasn't gone far yet, is dragging out a box, or is dragging what's picked out
# whole tiles. Waiting is a drag that's over, or called off, till the button comes up.
const PRESSED := "pressed"
const BOXING := "boxing"
const SHIFTING := "shifting"
const WAITING := "waiting"
const NOT_A_TREE := {"low": 0.0, "high": 0.0, "wide": 0.0}
const PLACING := "placing"
# How wide the part of a see-through wall that can be pointed at is, round its edge.
const OUTLINE := 0.16
const DRAWING := "drawing"
const MOVING := "moving"
# Hanging strings of lights: a click on one hook, then the next. See Strings.
const HANGING := "hanging"
const HOOK_HINT := "Click a wooden post or a wall"
const NOTHING_TO_UNDO := "Nothing to undo"
# Hooks further than BUILD_REACH can still be pointed at, so a click on one says it's too far rather than nothing.
const SEES_HOOKS_WITHIN := 16.0
# How near the pointer a hook or a string has to be on screen to be picked, in tiles' worth of pixels. Never less than
# LEAST_GRACE.
const HOOK_GRACE := 0.4
const STRING_GRACE := 0.25
const STRING_GHOST_THICK := 0.03
const STRING_GHOST_PIECES := 12
# How near the pointer has to be to something to mean it, in units of the map.
const POINTS_WITHIN := 0.55
const RIGHT_ON := 0.3
const HITS_AT := Moves.LANDS
# How much paler, or redder, what I'm placing is.
const CAN := 0.06
const CANT := 0.75
const TOO_FAR_IN_BUILD := "Too far: walk closer"
const ADD_JOB := "Click to add it to your jobs"
const ON_JOBS := "On your jobs"
# Dragging what's picked out when it can't move on its own.
const SELECT_WHAT_ITS_ON := "Select what it's on to move it"
const SOIL_STAYS := "Soil stays where it is"
# Over anything that moves when it's dragged, so dragging it is something you find.
const DRAG_TO_MOVE := "Drag to move"
# With one thing picked out, so a crowded storeroom can still be boxed.
const SHIFT_FOR_A_BOX := "Shift and drag for a box"
# On anything that's only planned.
const RIGHT_CANCELS := "Right click to cancel it"
const ONLY_PLANNED := ["plans", "wants", "moves"]
# How much work a move is, while it's dragged.
const SWINGS := "%d swings of work"
const MARK := Color("fff3c4")
# The ring for how far I can reach: how high it lies, over the mist, and how wide its dark edge is on straw.
const RING_HIGH := 0.06
const RING_EDGE := 0.06
const MARK_OFF := Color("ff8a75")
# What I'm only pointing at, from too far off to use it.
const MARK_FAR := Color("b3a78f")
# Who I'm pointing at is this far to either side of their middle, and this high.
const PERSON_WIDE := 0.3
const PERSON_HIGH := 1.2
# How much of me the mouse can be on without my light turning: the middle, so there's little it can't point at behind me.
const MY_WIDE := 0.2
const MY_HIGH := 0.8
# How far in front of me Use ahead looks for something to work at.
const SPACE_AHEAD := 1.2
# How high each thing stands, for pointing at it.
const HEIGHTS := {"gum": 3.6, "wattle": 1.9, "boulder": 0.9, "bush": 0.7, "sapling": 0.8, "gum_stump": 0.35, "wattle_stump": 0.3}
const BUILD_HEIGHT := 0.9
# How high a lamp hangs.
const HUNG_HEIGHT := 1.4
# How much nearer the pointer a path has to be than what's on it.
const UNDER_THINGS := 0.2
# How far off a build's picture the pointer can be and still pick it, in tiles, and at least this many pixels.
const PICTURE_GRACE := 0.08
const LEAST_GRACE := 3.0
# Nothing's taller than this, or reaches further than this many cells off its own.
const PICKS_UP_TO := 3.0
const PICKS_NEAR := 1.0
# Corners go this much further out than something that isn't lined up with the tiles.
const ROUND_IT := 0.2
# Spinning something that can go anywhere, with Turn (T) held, goes this many degrees at a time. Every 45 it catches, and takes this
# many times as far to get past. A window's height of mouse goes round this many times.
const SPINS_BY := 5
const CATCHES_AT := 45
const CATCHES := 3.0
const SPINS := 1.25
# Less than this far, in pixels, was only a tap.
const SPINS_FROM := 5.0
# How high up a roof could be under the pointer.
const POINTS_AT_HIGHS := [3.4, 2.7, 2.1, 0.0]
# E sits down on a seat this close.
const SITS_WITHIN := 0.9
const TOO_FAR_SECONDS := 1.5
const NEEDS_SOIL := "Seeds go in soil. Dig some with a hoe first."
const SHOWS_SIDES_FOR := 2.0
const STAYS_WITH_ME := "Tools stay with you. Open it to put one away."
const CLOSER := "Walk a bit closer."
# About how high a car is, for whether the pointer's on it.
const CAR_HIGH := 1.5
const IM_THERE := "You're standing there."
const LEAVE_BE_SECONDS := 0.5
# Planting and picking by hand. Much quicker than a swing, so every click counts.
const BY_HAND_SECONDS := 0.16
# How far in front of what the pointer is on a wall could stand and still be under it.
const WALLS_WITHIN := 3
# From the map, only plans can be made. Everything else needs me there.
# Shift and drag with the watering can waters a row of tiles, no more than my can holds.
const SPRINKLES := "Waters %d tiles each morning"
const TAP_FILLS := "For a drink, or to fill a water bottle or a can"
const TAP_FILLS_CANS := "Fills a watering can"
# What rain brings the tank, one day with another, and what the garden wants of it.
const TANK_BRINGS := "Your roofs bring about %d a day."
const NO_ROOF := "No roof's joined to it, so rain brings about %d a day."
const GARDEN_USES := "The garden uses %d."
const CLICK_TO_JOIN := "Click to join it up"
# Where a can's filled.
const WATER_FROM := ["tank", "pond"] + Pipes.TAPS

# How to take down what's in the way, with the key I have for build mode.
static func dig_it_up() -> String:
	return "Something's growing there. To dig it up, press %s, click it, then %s." % [Keys.cap("build_mode"), Keys.cap("delete_picked")]


static func clear_dead() -> String:
	return "To clear it, press %s, click it, then %s" % [Keys.cap("build_mode"), Keys.cap("delete_picked")]


# What the host says of a dead crop, and how I clear it.
static func dead_words() -> String:
	return Farming.DEAD + " " + clear_dead() + "."


# Which slot of the hotbar is in my hand, unless the hammer is.
var slot := 0
# H picks the Off hand: my hands are empty, so they only pick what's ripe, and a click on nothing turns the flashlight on or
# off if it's there. slot stays where it
# was, so the wheel and 1 to 9 carry on from it.
var is_off_hand := false
# Whether I know how, so it needn't be said again.
var has_put_down := false
var mode := ""
# While placing or drawing.
var what := ""
var turn := 0
# The wild cell, the build or the plan I'd hit now: {"cell"}, {"id"}, {"piece"} or
# {"want"}, {"soil"} for a tile to dig, plant or pick, or {}.
var target := {}
# How much further round than turn it is, in degrees, and whether it goes anywhere instead of lined up with the tiles. Both are
# only for what Things says can.
var tilt := 0
var is_off_grid := false
# Which build I'm moving, or 0.
var moving := 0
# Bumped whenever something arrives that can change the roadside count, so words worked out from it know to count again.
static var roadside_changes := 0
# A few words for beside the pointer, or "".
var note := ""
# What the mouse should look like, from Cursors.
var cursor := Cursors.ARROW
var drafting: Drafting
# Where the pointer is on the ground: the 3D view's, or the map's while I'm building from it.
var ground_under: Callable
# Swinging at something, or picking it by hand, which turns me to it. It's still so between one swing and the next.
var is_at_it := false
# The bench crafting was opened by clicking, or 0: with two in reach, that one's meant.
var bench_clicked := 0
# What the line through each place was found to meet this frame: {pointer: [[id, far, is_ground]]}.
var _hits := {}
var _hits_frame := -1
# From the view: the line from the camera through a place in the window, [from, towards], or [] with no view.
var line_of := func(_pointer: Vector2) -> Array: return []
# From the view: every build such a line meets as drawn, near where it comes down: [[id, how far]].
var meets := func(_from: Vector3, _towards: Vector3) -> Array: return []
# From the view: every drawn build standing on a cell.
var stands_on := func(_cell: Vector2i) -> Array: return []
# {bay id: true} for every bay a car's in or heading for, from the traffic news.
var bays_in_use := func() -> Dictionary: return {}
# Everyone who could be under the pointer, as Persons.
var people_about := func() -> Array: return []
# In build mode, what's picked from the tray stays picked after each click, and plans go down from anywhere.
var in_build := false
# Build mode's tool, from BuildMode.
var build_tool := ""
# The building whose roof is being chosen, as {cell: true}, so it isn't offered again.
var roof_for := {}
# When its card last closed, in Time.get_ticks_msec.
var roof_shut_at := -Main.SECOND_CLICK_MSEC
# My character's jobs, for what I put down or pick out in build mode.
var worker: Builder
# How far my character can reach from where it stands, on the ground, while Move, Roof or something for a table is picked.
var _ring := MeshInstance3D.new()

var _folks: Folks
var _screen: PixelScreen
var _wild: WildLand
var _houses: Houses
var is_spinning := false
var _closed := {}
var _spins_at := Vector2.ZERO
var _spins_from := 0
var _has_spun := false
var _pointer := Vector2.ZERO
# Where what I'm placing or moving would go, as a build.
var _to := {}
# Whether a lamp for a wall goes on the side of it I can't see.
var _other_side := false
var _is_pressed := false
# Build mode with nothing picked: what's picked out, as Selection.of_box or of_one gives it, or {}. And whether something's
# changed on the land since it was last looked at.
var _held := {}
var _held_is_old := false
# What Del would do with it, for the note: [what it was worked out for, the words].
var _del_note := [[], ""]
# Counts each time what's picked out changes, so the note knows to count again.
var _held_serial := 0
# A press with nothing picked: what the button's doing, one of the drags below or "", where it went down, on the screen and
# the ground, and what was under it, {kind, key} or {}, and whether that's picked out.
var _drag := ""
var _press_at := Vector2.ZERO
var _press_ground := Vector2.ZERO
var _press_under := {}
var _is_press_on_held := false
# A box being dragged out: the tile it started on, and the box.
var _box_from: Variant = null
var _box := Rect2i()
# What's picked out going whole tiles: the move, {"ids", "ats"}, or {} if it can't go on its own, why it can't wherever
# it goes, the tiles it covers now, and why not and the zone note for each offset, worked out once.
var _shift := {}
var _shift_why := ""
var _shift_cells: Array[Vector2i] = []
var _shift_tried := {}
# How many swings the move being dragged would take.
var _shift_work := 0
# The selection whose move I've asked for: it stays picked out till the host says yes, so a refusal leaves it to try again.
var _planning := -1
# Where planned moves' outlines are, for finding one under the pointer: Shifting.landing, and the tiles a radio or bell is
# going to on another table or ledge, which hold no land of their own. Worked out again only when moves, or what's in
# them, change, and for whichever land it was worked out for.
var _outlines := {}
var _outlines_are_old := true
# What's in them, as Shifting.moving gives it, worked out with them.
var _busy := {"ids": {}, "ats": {}, "cells": {}}
var _outlines_for := {}
# Moving one build as its ghost, from what's picked out.
var _moves_held := false
var _was_pressed := false
var _swing := 0.0
var _has_hit := false
# This press has been chopping, so it doesn't go on to build something.
var _is_gathering := false
# Whether Shift was down as this swing started, to pick a whole patch (Perks.ARMFUL).
var _is_armful := false
# Where a row to water starts, while it's being dragged out, or null.
var _row_from: Variant = null
# How long till my hoe's ready again, by the host's own rule (Homestead.is_too_soon), and the rows let go of before then: [slot, cells].
var _until_dig := 0.0
var _rows_waiting := []
# What the row would do, worked out again only when the row or the land changes: [what it was worked out for, tiles, friend's name].
var _row_work := []
# From Drafting.
var _draws_by := Drafting.PAINT
var _cell := Vector2i.ZERO
var _why := ""
var _last_placed := Vector2i(-99, -99)
# From where I took hold of what I'm moving to the corner of it, and whether the button's been down since.
var _held_by := Vector2.ZERO
var _is_dragging := false
var _took_hold_at := Vector2.ZERO
var _quiet_for := {}
# Cells I've just finished off, that the host hasn't told me about yet: {cell: seconds to leave them be}.
var _just_hit := {}
var _ghost := MeshInstance3D.new()
var _mark := MeshInstance3D.new()
# The part of a row to water that's out of my reach.
var _far_mark := MeshInstance3D.new()
# The box picked out in build mode, lit over the ground, which stays while the pointer's elsewhere.
var _box_mark := MeshInstance3D.new()
# Drawn around the plant or rock I'd hit.
var _edge := MeshInstance3D.new()
# Round the tiles a sprinkler waters, while I'm placing one or pointing at it. Made as they're
# needed, and kept.
var _sprinkle_marks: Array[MeshInstance3D] = []
# The builds outlined now, dotted as the box picked out in build mode is: a till hovered in Y, or what the bench, storage or
# till I'm placing or have picked out works with. One mark each, made as they're needed, and kept.
var outlined: Array = []
var _outline_marks: Array[MeshInstance3D] = []
# Whether something I'm placing or have picked out put the outlines up, so they go when it does.
var _outlines_placing := false
# How far it reaches, on the ground, and what that was worked out for: [the build, its id, StorageReach.of].
var _reach := ReachMarks.new()
var _reaches := [{}, 0, {}]
var _off_paint := corner_paint(MARK_OFF)
# A drag of driveway, Shift for a line and Ctrl+Shift for a rectangle: the tile it began on, or null.
var _lay_from: Variant = null
var _lay_area := false
var _lay_end := Vector2i(-99, -99)
# What the drag would do, worked out again only when its end moves: {note, marks, sends, ghosts, why}.
var _lay_shown := {}
var _is_plan := false
# Laying pipes, while Pipes is picked in build mode.
var pipes := PipeTool.new()
var _tank_paint := corner_paint(MARK)
# The sides it can be used from.
var _sides := SideMarks.new()
var _ghost_paint := ShaderMaterial.new()
var _mark_paint := corner_paint(MARK)
# Whether a click while hanging keeps the hook I started from, for a fan of strings. Ctrl, unless a test says otherwise.
var holds_start := func() -> bool: return Input.is_key_pressed(KEY_CTRL)
# Whether a drag draws a box even from on top of something that would move. Shift, unless a test says otherwise.
var draws_a_box := func() -> bool: return Input.is_key_pressed(KEY_SHIFT)
# The hook the next string starts from, or null before the first click.
var _hang_from: Variant = null
# The strings I've hung since picking up the lights, newest last, so Backspace can take them back.
var _hung: Array[int] = []
# The one I've last asked to take back, and where it began. Nothing moves until it's down, so a no changes nothing.
var _taking_back := {}
# Rings on the hooks I could hang from, and the string I'm hanging or would take down.
var _hook_marks: Array[MeshInstance3D] = []
var _string_ghost := MeshInstance3D.new()
var _string_ghost_was := []
var _mark_paints := {}


func _init(folks: Folks, screen: PixelScreen, wild: WildLand, houses: Houses) -> void:
	_folks = folks
	_wild = wild
	_houses = houses
	_screen = screen
	ground_under = screen.on_ground
	_ghost_paint.shader = preload("res://view/ghost.gdshader")
	var corners := Blocks.new()
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			corners.box(Vector3(x * 0.42, 0.07, z * 0.5), Vector3(0.24, 0.03, 0.08), Color.WHITE)
			corners.box(Vector3(x * 0.5, 0.07, z * 0.42), Vector3(0.08, 0.03, 0.24), Color.WHITE)
			corners.box(Vector3(x * 0.42, 0.04, z * 0.5), Vector3(0.38, 0.02, 0.2), Color.BLACK)
			corners.box(Vector3(x * 0.5, 0.04, z * 0.42), Vector3(0.2, 0.02, 0.38), Color.BLACK)
	_mark.mesh = corners.mesh()
	_mark.material_override = _mark_paint
	_far_mark.mesh = _mark.mesh
	_far_mark.material_override = corner_paint(MARK_FAR)
	var lit := Blocks.new()
	lit.box(Vector3(0.0, 0.06, 0.0), Vector3(1.0, 0.01, 1.0), MARK)
	_box_mark.mesh = lit.mesh()
	# Dotted like a plan, so the land and what's on it show through.
	var lit_paint := ShaderMaterial.new()
	lit_paint.shader = preload("res://view/plan.gdshader")
	lit_paint.set_shader_parameter("tint", MARK)
	lit_paint.set_shader_parameter("amount", 1.0)
	_box_mark.material_override = lit_paint
	var corners_too := MeshInstance3D.new()
	corners_too.mesh = _mark.mesh
	corners_too.material_override = _tank_paint
	corners_too.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_box_mark.add_child(corners_too)
	_ghost.material_override = _ghost_paint
	_edge.material_override = Blocks.picked()
	_ring.mesh = ring_mesh(Homestead.BUILD_REACH, 0.06, RING_EDGE)
	# Its own, as the mark's turns red.
	_ring.material_override = corner_paint(MARK)
	Session.changed.connect(_hear_change)
	Session.joined.connect(func(_at, _facing) -> void: _held_is_old = true)
	for part in [_ghost, _mark, _far_mark, _box_mark, _edge, _string_ghost, _ring]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.visible = false
		add_child(part)
	add_child(_sides)
	add_child(_reach)
	var draft_paint := ShaderMaterial.new()
	draft_paint.shader = _ghost_paint.shader
	draft_paint.set_shader_parameter("tint", Color.WHITE)
	draft_paint.set_shader_parameter("amount", CAN)
	drafting = Drafting.new(draft_paint)
	add_child(drafting)


# For FirstLook: everything I ever draw over the land, all at once.
func show_paints(are_shown: bool) -> void:
	_ghost.mesh = BuildLook.mesh("crate") if are_shown else null
	_edge.mesh = WildLook.mesh("gum", 0) if are_shown else null
	if are_shown:
		_sides.show_for({"what": "shelves", "cell": Vector2i(_folks.spot), "turn": 0}, Obstacles.new())
	_sides.visible = are_shown
	for part in [_ghost, _mark, _edge]:
		part.position = Vector3(_folks.spot.x, 0.0, _folks.spot.y) if are_shown else Vector3.ZERO
		part.visible = are_shown


# Where the pointer, or wherever it was, is on the ground.
func _ground(pointer: Vector2) -> Vector2:
	return ground_under.call(pointer)


func reset() -> void:
	slot = 0
	is_off_hand = false
	stop()


# Puts away whatever I was placing.
func stop() -> void:
	mode = ""
	what = ""
	moving = 0
	_is_pressed = false
	_ghost.visible = false
	_row_from = null
	_hang_from = null
	_hung.clear()
	_taking_back.clear()
	_lay_from = null
	_hide_hanging()
	drafting.stop()
	pipes.stop()
	_moves_held = false
	_drag = ""
	_box_from = null
	_box = Rect2i()


func start_placing(build: String) -> void:
	stop()
	mode = PLACING
	what = build
	_other_side = false
	if not Things.can_go_anywhere(what):
		tilt = 0
	_last_placed = Vector2i(-99, -99)


# from is where on the ground it was taken hold of, or where the pointer is.
func start_moving(id: int, from: Variant = null) -> void:
	var build: Dictionary = Session.state.builds[id]
	var ground: Vector2 = _ground(_pointer) if from == null else from
	stop()
	mode = MOVING
	moving = id
	_other_side = false
	# Where it is, till the pointer says where it's going.
	_to = build.duplicate()
	what = build.what
	turn = build.turn
	tilt = 0
	if build.has("at"):
		turn = build.angle / 90
		tilt = build.angle % 90
		is_off_grid = true
	_held_by = (build.at if build.has("at") else Vector2(build.cell)) - ground
	if is_off_grid and Things.can_go_anywhere(what):
		_held_by = Plot.middle_of(build) - ground
	# What rides is held by its middle, because on a top it goes where the pointer is.
	if what in Tops.RIDERS:
		_hold_middle()
	# Till a drag says otherwise, a click puts it down.
	_is_dragging = false
	_took_hold_at = _pointer


func start_drawing(piece: String) -> void:
	# The same shape as the last one, so a floor and its walls go the same way.
	stop()
	drafting.shape = _draws_by
	mode = DRAWING
	what = piece


# Another kind of what I'm drawing, such as stone for timber. Unlike start_drawing this keeps a drag in progress.
# A road's kinds swap the same way.
func swap_kind(kind: String) -> void:
	if not mode in [DRAWING, PLACING]:
		return
	if mode == DRAWING:
		drafting.swap(kind)
	what = kind
	# A road being dragged out is worked out again as the new kind.
	_lay_end = Vector2i(-99, -99)


func pick_shape(shape: String) -> void:
	drafting.shape = shape
	if mode == DRAWING:
		_draws_by = shape


# String lights or Christmas lights: click a hook, then the next, and so on.
func start_hanging(kind: String) -> void:
	stop()
	mode = HANGING
	what = kind


func is_hanging_from() -> bool:
	return _hang_from != null


# A string someone's hung. Mine, while I'm hanging, can be taken back.
func string_hung(change: Dictionary) -> void:
	if mode == HANGING and change.by == Session.me and Session.state.strings.has(change.id):
		_hung.append(change.id)


func can_undo() -> bool:
	return _undoable() != 0


# The newest string I hung that's still up, or 0. Asking twice for one on its way down only gets a quiet no.
func _undoable() -> int:
	for i in range(_hung.size() - 1, -1, -1):
		if Session.state.strings.has(_hung[i]):
			return _hung[i]
	return 0


# Takes back the last string I hung. Once it's down, I start again from where it began.
func undo_hanging() -> void:
	var id := _undoable()
	if id == 0:
		_say(NOTHING_TO_UNDO)
		return
	var string: Dictionary = Session.state.strings[id]
	if Strings.far_from(Session.state, string, _folks.spot) > Homestead.BUILD_REACH + Homestead.REACH_SLACK:
		_say(Homestead.TOO_FAR)
		return
	_taking_back = {id: string.from}
	Session.ask("unhang", {"id": id})


# A string's come down, or been put up again.
func string_changed(id: int) -> void:
	if Session.state.strings.has(id):
		return
	if _taking_back.has(id) and mode == HANGING:
		_hang_from = _taking_back[id]
	_taking_back.erase(id)
	_hung.erase(id)


func pick_slot(number: int) -> void:
	slot = posmod(number, Things.BAR)
	is_off_hand = false
	stop()


func pick_off_hand() -> void:
	is_off_hand = true
	stop()


# The next along the hotbar, the Off hand after 9 and before 1. by is 1 or -1.
func pick_next(by: int) -> void:
	if is_off_hand:
		pick_slot(0 if by > 0 else Things.BAR - 1)
	elif slot + by < 0 or slot + by >= Things.BAR:
		pick_off_hand()
	else:
		pick_slot(slot + by)


# The stack in my hand, or null: the picked hotbar slot, and nothing while the Off hand is picked.
func in_hand() -> Variant:
	return null if is_off_hand else Session.my_bar()[slot]


func turn_it() -> void:
	if mode == DRAWING:
		if what == "door":
			drafting.turn_door()
		what = other_kind(what)
		return
	if Hung.from(what) == "wall":
		_other_side = not _other_side
		return
	turn = posmod(turn + 1, 4)
	_hold_middle()


# Once it's turned, it's held by its middle.
func _hold_middle() -> void:
	_held_by = Vector2.ZERO if mode != MOVING or _goes_anywhere() else -Vector2(Plot.size_of(what, turn)) / 2.0


func can_tilt() -> bool:
	# In build mode nothing in my hand is set down, and Shift draws a box.
	var down := "" if in_build else sets_down()
	return mode in [PLACING, MOVING] and Things.can_go_anywhere(what) or down != "" and Things.can_go_anywhere(down)


# R went down. What can go anywhere follows the mouse round until it comes up, and the rest just turns.
func start_spinning() -> void:
	if not can_tilt():
		turn_it()
		return
	is_spinning = true
	_spins_at = _pointer
	_spins_from = turn * 90 + tilt
	_has_spun = false


# R came up again. Gives where the mouse should go back to, or null if it never left.
func stop_spinning() -> Variant:
	if not is_spinning:
		return null
	is_spinning = false
	if _has_spun:
		_pointer = _spins_at
		return _spins_at
	# Square on to the next side, whatever angle it was at.
	tilt = 0
	turn_it()
	return null


func _spin(high: float) -> void:
	var across := _pointer.x - _spins_at.x
	_has_spun = _has_spun or absf(across) >= SPINS_FROM
	if _has_spun:
		var angle := posmod(spun(_spins_from, across / high * SPINS * 360.0), 360)
		turn = angle / 90
		tilt = angle % 90
		_hold_middle()
		note = "%d degrees" % angle


# The angle that's this far round from another, with all the catches on the way. by is in degrees too, on average.
static func spun(from: int, by: float) -> int:
	var steps := CATCHES_AT / SPINS_BY
	var round := steps - 1.0 + CATCHES
	var start := posmod(from, CATCHES_AT) / float(SPINS_BY)
	var at := floorf(float(from) / CATCHES_AT) * round + (start + (CATCHES - 1.0) / 2.0 if start > 0.0 else 0.0) + by / CATCHES_AT * round
	var whole := floorf((at + CATCHES / 2.0) / round)
	var past := at - whole * round - CATCHES / 2.0
	return int(whole) * CATCHES_AT + (0 if past < 0.0 else (int(past) + 1) * SPINS_BY)


func toggle_grid() -> void:
	is_off_grid = not is_off_grid
	if not is_off_grid:
		tilt = 0
	_hold_middle()


# At an angle, it isn't lined up with the tiles whatever else it is.
func _goes_anywhere() -> bool:
	return Things.can_go_anywhere(what) and (is_off_grid or tilt != 0)


# Where it'd go from here. at is the middle of it, and cell is for when it's lined up with the tiles.
func _place_for(at: Vector2, cell: Vector2i) -> Dictionary:
	if not _goes_anywhere():
		return {"what": what, "cell": cell, "turn": turn}
	return Plot.anywhere(what, at.snappedf(0.05) if is_off_grid else (at * 2.0).round() / 2.0, turn * 90 + tilt)


# Timber instead of stone, or the other way round. A door is only a door.
static func other_kind(piece: String) -> String:
	return piece.replace("timber", "stone") if "timber" in piece else piece.replace("stone", "timber")


# The left button went down or up, anywhere that isn't a panel.
func press(is_down: bool) -> void:
	_is_pressed = is_down
	_was_pressed = _was_pressed or is_down


# In the middle of something that can go anywhere on the screen, even behind a panel, or of a box or a move dragged with
# nothing picked. Esc calls it off.
func is_dragging() -> bool:
	return mode == MOVING or drafting.is_dragging() or _row_from != null or _drag in [BOXING, SHIFTING] or pipes.is_dragging()


# Esc while dragging: a box or a move is called off, and what a move was dragging stays picked out. Anything else is put
# away. The button's then ignored till it comes up.
func call_off_drag() -> void:
	if _drag in [BOXING, SHIFTING] or _moves_held:
		_box_from = null
		_box = Rect2i()
		if _moves_held:
			stop()
		_drag = WAITING
		return
	stop()


# A finished build of one of these kinds drawn under the mouse, or 0: a bell up on a counter or table is picked by where
# it's drawn, as a click to use it is.
func build_at_pointer(whats: Array) -> int:
	return _build_at_pointer(func(build: Dictionary) -> bool: return build.what in whats and build.left <= 0)


# Whoever's under the pointer, the closest to the camera, or null.


func person_at_pointer(people: Array) -> Person:
	var best: Person = null
	for person: Person in people:
		var at := Vector2(person.position.x, person.position.z)
		if person.visible and _off_pointer(at, PERSON_HIGH) < PERSON_WIDE and (best == null or _nearness(at) > _nearness(Vector2(best.position.x, best.position.z))):
			best = person
	return best


# Whether the mouse is on my own character, as drawn.
func is_on_me() -> bool:
	return _off_pointer(_folks.spot, MY_HIGH) < MY_WIDE


# In the middle of a swing, or of holding the button down on something.
func is_pressed_on() -> bool:
	return _swing > 0.0 or _is_pressed and not target.is_empty()


# Whether a click here would do something other than to a friend: a job for what's in my hand, a door, or something I can use
# from here. So a friend in front of the oven's never picked up by mistake.
func has_something_here() -> bool:
	if _swing > 0.0 or not target.is_empty():
		return true
	var id := _build_at_pointer(_can_use_held)
	# Cars park on a bay, but there's no hurry to open one with a friend standing on it.
	if id != 0 and not Parking.is_bay(Session.state.builds[id].what) and _can_use_now(id):
		return true
	var door: Variant = _door_at_pointer()
	return door != null and Pieces.far_from(_folks.spot, door) <= Homestead.REACH


# The button came up somewhere that nobody told me about.
func let_go() -> void:
	_is_pressed = false
	_was_pressed = false
	_row_from = null
	drafting.stop()
	if _drag == BOXING:
		_let_go_of_box()
	elif _drag in [PRESSED, SHIFTING, WAITING]:
		_drag = ""
	if _moves_held:
		stop()


# Whether F hops me into Wal's cab: it's waiting at the stand, I'm at the stop at the land's west end, and I'm facing it.
# Then it comes before anything else F would use.
func can_hop_in() -> bool:
	return Session.is_in() and faces_the_cab(Session.state, Session.me, _folks.spot, _folks.f_faces())


# Facing the cab within this much (west, at the land's west end), the cab's what I mean.
const FACES_THE_CAB := PI / 3.0


static func faces_the_cab(in_state: Dictionary, me: String, spot: Vector2, facing: float) -> bool:
	if Homestead.where_of(in_state, me) != Town.STOP or Taxi.cab_of(in_state, "out").get("doing", "") != "waiting" or not Taxi.at_the_stand(in_state, spot):
		return false
	# At the west end it's always west. Anywhere else, it's towards the cab.
	var stand := Taxi.stand_of(in_state)
	var towards := Vector2.LEFT if stand == Taxi.STAND else (Box.of(stand, Taxi.SIZE).nearest(spot) - spot).normalized() if Box.of(stand, Taxi.SIZE).far_from(spot) > 0.05 else Vector2.ZERO
	return towards == Vector2.ZERO or Vector2.from_angle(facing).dot(towards) >= cos(FACES_THE_CAB) - 0.0001


# The thing I'd use from here, or 0: storage, a painted sign or a bed, whichever is closest. Piles come last, because I can
# stand on them.
func usable() -> int:
	# Away from the stop, nothing there is to hand, even where its cells are the same as mine in town.
	if _folks.is_away():
		return 0
	# Standing behind a bell, it's the bell, not the table or crate it's on.
	var bell := bell_behind()
	if bell != 0:
		return bell
	var best := 0
	# Whether it's a pile, and how far off it is.
	var least := [true, Homestead.REACH]
	var ahead := _folks.spot + Vector2.from_angle(_folks.f_faces()) * 0.6
	for id in Session.state.builds:
		var build: Dictionary = Session.state.builds[id]
		var rank := [Things.is_pile(build.what), Plot.far_from(ahead, Plot.area(build))]
		if can_use(build, _folks.held) and not is_seat(build) and not _is_only_a_drink(build) and rank[1] < Homestead.REACH and rank < least and _houses.can_point_at(build.cell) and _why_not_reach(build) == "":
			best = id
			least = rank
	return best


# Whether this is a working tap or sink with nothing in my hand to fill at it. T has a drink there and so does a click, so F and
# what the hint line says are left for whatever else is by me, like a pile of tomatoes.
func _is_only_a_drink(build: Dictionary) -> bool:
	if not build.what in Pipes.TAPS or not Pipes.has_water(Session.state, build):
		return false
	return not _folks.held in Things.CANS and not (_folks.held == Things.BOTTLE and Water.has_room(Session.state.people[Session.me]))


# The finished bell I'm standing behind to serve at, or 0. The nearest, if there's more than one. On the server's own tile it's
# the bell whichever way I face; near enough to serve (Dishes.can_serve_from), only facing it, so F still uses what's beside.
func bell_behind() -> int:
	if _folks.is_away():
		return 0
	var best := 0
	var least := INF
	for id in Session.state.builds:
		var build: Dictionary = Session.state.builds[id]
		if build.what != "bell" or build.left > 0 or not Dishes.is_serving_spot(Session.state, build) or not _houses.can_point_at(build.cell):
			continue
		var far := _folks.spot.distance_to(Dishes.behind(Session.state, build))
		var middle := Plot.middle_of(build)
		var faces := _folks.spot.distance_to(middle) > 0.05 and Vector2.from_angle(_folks.f_faces()).dot((middle - _folks.spot).normalized()) >= cos(FACES_THE_CAB)
		if far < least and (Dishes.is_behind(Session.state, build, _folks.spot) or faces and Dishes.can_serve_from(Session.state, build, _folks.spot)):
			best = id
			least = far
	return best


# When there's nothing to use from here, it might only be that I'm behind it.
func point_out_front() -> void:
	if _folks.is_away():
		return
	for build in Session.state.builds.values():
		if can_use(build, _folks.held) and _why_not_reach(build) == Homestead.FROM_FRONT:
			_say(Homestead.FROM_FRONT)
			_point_out_sides(build, Homestead.FROM_FRONT)
			return


# The finished workbench that's close enough to use, or 0.
func bench_beside() -> int:
	if _folks.is_away():
		return 0
	# The one I clicked, for as long as I'm by it.
	var clicked: Variant = Session.state.builds.get(bench_clicked)
	if clicked is Dictionary and clicked.left <= 0 and Things.BUILDS[clicked.what].get("makes", false) and _why_not_reach(clicked) == "":
		return bench_clicked
	var best := 0
	var least := INF
	for id in Session.state.builds:
		var build: Dictionary = Session.state.builds[id]
		if build.left > 0 or not Things.BUILDS[build.what].get("makes", false) or _why_not_reach(build) != "":
			continue
		var far := Plot.far_from(_folks.spot, Plot.area(build))
		if far < least:
			best = id
			least = far
	return best


# Shows where to stand to use it, for a moment.
func point_out(id: int) -> void:
	if Session.state.builds.has(id):
		_sides.show_for(Session.state.builds[id], _folks.blocked(), SHOWS_SIDES_FOR)


func why_not_reach(build: Dictionary) -> String:
	return _why_not_reach(build)


func can_point_at(build: Dictionary) -> bool:
	return _can_point_at(build)


func _why_not_reach(build: Dictionary) -> String:
	var why := _why_not_touch(build)
	return Homestead.FROM_FRONT if why == "" and not Plot.is_at_side(_folks.spot, build) else why


func _why_not_touch(build: Dictionary) -> String:
	if Plot.far_from(_folks.spot, Plot.area(build)) > Homestead.REACH:
		return CLOSER
	return "" if Homestead.is_clear_to_build(_folks.spot, build, _folks.blocked()) else Homestead.BEHIND_WALL


# held is what's in my hand: a pond's only of use with a watering can.
static func can_use(build: Dictionary, held := "") -> bool:
	if build.what == "pond":
		return build.left <= 0 and held in Things.CANS
	# What's not joined to the tank is joined by a click, and a tap or a sink that is fills a can or a bottle, or it's for a drink.
	if build.what in Pipes.TAKERS:
		return build.left <= 0 and (build.what in Pipes.TAPS and (held in Things.CANS or Energy.is_on(Session.state)) or not Pipes.has_water(Session.state, build))
	return build.left <= 0 and (build.what == "tank" or is_seat(build) or build.has("slots") or build.what in ["sign", "donation_box", "honesty_box", "bin", "prep_table", "fryer", "oven", "hand_mill", "scrap_bay", "furnace", "anvil", "menu_board", "counter", "bell", "help_wanted", Mailbox.WHAT, Christmas.TREE] or RadioDial.is_radio(build.what) or Parking.is_bay(build.what) or Things.BUILDS[build.what].get("makes", false) or Things.BUILDS[build.what].get("is_bed", false))


func _can_use_held(build: Dictionary) -> bool:
	return can_use(build, _folks.held)


static func is_seat(build: Dictionary) -> bool:
	return build.left <= 0 and Things.BUILDS[build.what].has("seats")


# The seat right beside me, or 0 if there's something else I'm closer to facing.
func seat_beside() -> int:
	# Behind a bell on a picnic table, I'm there to serve. Away from the stop there's nothing to sit on of ours.
	if _folks.is_away() or bell_behind() != 0:
		return 0
	var ahead := _folks.spot + Vector2.from_angle(_folks.f_faces()) * 0.6
	var best := 0
	var least := INF
	for id in Session.state.builds:
		var build: Dictionary = Session.state.builds[id]
		if is_seat(build) and Plot.box_of(build).far_from(_folks.spot) < SITS_WITHIN and _why_not_reach(build) == "":
			var far := Plot.box_of(build).far_from(ahead)
			if far < least:
				best = id
				least = far
	var other := usable()
	if best != 0 and other != 0 and not Things.is_pile(Session.state.builds[other].what) and Plot.box_of(Session.state.builds[other]).far_from(ahead) < least:
		return 0
	return best


# Which part of a seat is closest to the mouse, or to me.
func place_on(id: int, is_by_mouse: bool) -> int:
	var at := _ground(_pointer) if is_by_mouse else _folks.spot
	var build: Dictionary = Session.state.builds[id]
	var places := range(Things.BUILDS[build.what].seats.size())
	return places.reduce(func(best, one): return one if Plot.seat(build, one, false).at.distance_to(at) < Plot.seat(build, best, false).at.distance_to(at) else best)


# Once a frame. pointer is where the mouse is in the window, and is_free is false while a panel or a box has it.
func step(seconds: float, pointer: Vector2, is_free: bool) -> void:
	for text in _quiet_for.keys():
		_quiet_for[text] -= seconds
		if _quiet_for[text] <= 0.0:
			_quiet_for.erase(text)
	_until_dig -= seconds
	if _until_dig <= 0.0 and not _rows_waiting.is_empty():
		var row: Array = _rows_waiting.pop_front()
		_send_hoe_row(row[0], row[1])
	for cell in _just_hit.keys():
		_just_hit[cell] -= seconds
		if _just_hit[cell] <= 0.0:
			_just_hit.erase(cell)
	var holding: Variant = in_hand()
	_folks.held = "" if holding == null else holding.item
	_folks.held_count = 1 if holding == null else holding.count
	_pointer = pointer
	is_spinning = is_spinning and can_tilt() and is_free
	_sides.step(seconds)
	_mark.visible = false
	_far_mark.visible = false
	_box_mark.visible = false
	_edge.visible = false
	_hide_hanging()
	for one in _sprinkle_marks:
		one.visible = false
	if _outlines_placing:
		_outlines_placing = false
		show_outlines([])
	_reach.visible = false
	note = ""
	cursor = Cursors.ARROW
	# Picking from the tray or a tool, or leaving build mode, lets go of what's picked out. The pointer's on the tray when
	# it's picked from, so this comes first. Dragging it as a ghost keeps it.
	if mode != "" and not _moves_held or not in_build:
		clear_selection()
	# Away from the stop my hands stand down: no tool swings, nothing's placed, drawn or hung.
	if _folks.is_away() and mode != "":
		stop()
	if _folks.is_asleep() or _folks.is_away():
		_rows_waiting = []
	if not is_free or _folks.is_asleep() or _folks.is_away() or Larks.is_busy(Session.state, Session.me):
		_is_pressed = false
		_was_pressed = false
		_is_dragging = false
		_ghost.visible = false
		_row_from = null
		_lay_from = null
		drafting.stop()
		pipes.stop()
		_stop_working()
		# A box dragged onto the tray ends there, as if let go. A move dragged there is called off.
		if _drag == BOXING:
			_let_go_of_box()
		elif _drag == SHIFTING or _moves_held:
			call_off_drag()
		_drag = ""
		return
	match mode:
		PLACING:
			_stop_working()
			_step_placing()
			cursor = Things.HAMMER + ("" if _why == "" else Cursors.OFF)
		MOVING:
			_stop_working()
			_step_moving()
			cursor = "fist"
		DRAWING:
			_stop_working()
			_step_drawing()
			cursor = Things.HAMMER
		HANGING:
			_stop_working()
			_step_hanging()
			cursor = Things.HAMMER
		_:
			var down := sets_down()
			# In build mode my character only works through the list, so a click never swings what's in my hand.
			if in_build:
				_stop_setting_down()
				_stop_working()
				_step_build_tool()
			elif down != "":
				_step_setting_down(down, seconds)
			else:
				_stop_setting_down()
				_step_working(seconds)
	if in_build:
		_say_shapes()
	_ring.visible = reach_ring_shows()
	if _ring.visible:
		_ring.position = Vector3(_folks.spot.x, RING_HIGH, _folks.spot.y)
	_was_pressed = false


# Whether the ring for how far my character can reach shows: in build mode, while Roof is picked, or something that sits on a
# table, which only goes down from where my character stands.
func reach_ring_shows() -> bool:
	if not in_build:
		return false
	return build_tool == BuildMode.ROOF or mode == PLACING and what in Tops.RIDERS


# Whether what I put down goes on my character's jobs.
func _adds_jobs() -> bool:
	return in_build and worker != null


# In build mode with nothing picked: a click picks out one thing, and a drag moves what it starts on or, from open ground,
# picks out a box. Roof opens the roof card instead.
func _step_build_tool() -> void:
	if build_tool == BuildMode.ROOF:
		clear_selection()
		_drag = ""
		_step_roof_tool()
		return
	if build_tool == BuildMode.PIPES:
		clear_selection()
		_drag = ""
		_step_pipes()
		return
	_step_select()


# What's picked out, as Selection.of_box or Selection.of_one gives it, less whatever's gone since, or {}.
func selection() -> Dictionary:
	_look_again()
	return _held


func has_selection() -> bool:
	return not selection().is_empty()


func clear_selection() -> void:
	_box_from = null
	_box = Rect2i()
	# Let go of mid-press too, or letting go would pick it out again.
	if _drag in [PRESSED, BOXING, SHIFTING]:
		_drag = WAITING
	_hold({})


func _hold(held: Dictionary) -> void:
	_held_is_old = false
	if held == _held:
		return
	_held = held
	_held_serial += 1
	selection_changed.emit()


# Anything picked out that's gone since something changed drops out, and with nothing left, nothing's picked out.
func _look_again() -> void:
	if _held_is_old and not _held.is_empty():
		_hold(Selection.still_there(Session.state, _held))
		# What I'd pressed on, or was dragging, has gone: the drag's over, and letting go does nothing.
		if _held.is_empty() and (_drag == SHIFTING or _drag == PRESSED and _is_press_on_held):
			_drag = WAITING
			_shift_cells.clear()
	_held_is_old = false


# The changes that can take away something that's picked out. Anything else, and there's a lot of it, isn't looked at.
const TAKES_AWAY := ["build", "string", "piece", "soil", "garden", "plans", "roof", "unroof", "wanted", "move_plan"]


# The changes that can move a planned move's outline.
const MOVES_OUTLINES := ["move_plan", "moved", "build", "piece"]


func _hear_change(change: Dictionary) -> void:
	if change.get("do") in TAKES_AWAY:
		_held_is_old = true
	if change.get("do") in MOVES_OUTLINES:
		_outlines_are_old = true
	# The move I asked for is planned: what was picked out for it lets go.
	if change.get("do") == "move_plan" and change.get("new", false) and change.move is Dictionary and change.move.get("by") == Session.me:
		_planned_it()


func _step_select() -> void:
	_look_again()
	var cell := _cell_under()
	if _was_pressed:
		_drag = PRESSED
		_press_at = _pointer
		_press_ground = _ground(_pointer)
		_press_under = _thing_at_pointer()
		_is_press_on_held = _is_on_held(_press_under, cell)
	if _drag == PRESSED and _is_pressed and _pointer.distance_to(_press_at) > DRAGS_FROM:
		var is_box: bool = draws_a_box.call()
		if _is_press_on_held and not is_box:
			_start_shift()
		elif _drags_at_once(_press_under) and not is_box:
			# Picked out as a click would, so there's no need to click it first.
			_hold(Selection.still_there(Session.state, Selection.of_one(_press_under.kind, _press_under.key)))
			_start_shift()
		elif _press_under.get("kind") in ["builds", "pieces"] and Selection.still_there(Session.state, Selection.of_one(_press_under.kind, _press_under.key)).is_empty():
			# Gone since I pressed on it, so there's nothing to drag.
			_drag = WAITING
		else:
			clear_selection()
			_drag = BOXING
			_box_from = Vector2i(_press_ground.floor()).clamp(Vector2i.ZERO, Plot.SIZE - Vector2i.ONE)
	if _drag == BOXING:
		_step_boxing(cell)
		return
	if _drag == SHIFTING:
		_step_shifting(cell)
		return
	# Taken hold of as a ghost just now.
	if mode == MOVING:
		return
	if not _is_pressed and _drag == PRESSED:
		_click(_press_under)
	if not _is_pressed and _drag in [PRESSED, WAITING]:
		_drag = ""
	_show_held()
	if _held.get("box", Rect2i()).has_point(cell) and _drag == "":
		_put_mark(_held.box, MARK)
		note = "\n".join([_del_words(Rect2i()), DRAG_TO_MOVE] if _can_drag() else [_del_words(Rect2i())])
		return
	_point_out_under(cell)


func _cell_under() -> Vector2i:
	return Vector2i(_ground(_pointer).floor()).clamp(Vector2i.ZERO, Plot.SIZE - Vector2i.ONE)


# Whether this is on what's picked out: for a box, anywhere in it, so a house's roof or a string over it counts.
func _is_on_held(under: Dictionary, cell: Vector2i) -> bool:
	if _held.is_empty():
		return false
	if _held.box != Rect2i():
		return _held.box.has_point(cell)
	if under.is_empty():
		return false
	# A roof is picked out by one tile of it and stands for the whole stretch.
	if under.kind == "roofs":
		return _held.get("roofs", []).any(func(at: Vector2i) -> bool: return Roofs.under(Session.state, at).has(under.key))
	return _held.get(under.kind, []).has(under.key)


# What Del would do, for the note: with box, what's in it; with Rect2i(), what's picked out. Counted again when it changes and
# now and then, as counting looks through everything built.
func _del_words(box: Rect2i) -> String:
	var key := [box, _held_serial]
	if _del_note[0] != key or Engine.get_process_frames() % 30 == 0:
		var held := Selection.of_box(Session.state, box) if box != Rect2i() else _held
		_del_note = [key, Selection.describe(Selection.to_clear(Session.state, held))]
	return _del_note[1]


# The pale dots over what's picked out, which stay while the pointer's elsewhere. A string of lights has its own line.
func _show_held() -> void:
	if _held.is_empty():
		return
	if _held.box == Rect2i() and not _held.strings.is_empty():
		var ends := Strings.ends_of(Session.state, Session.state.strings[_held.strings[0]])
		_show_string_ghost(ends[0], ends[1], MARK)
		return
	_show_box(_held_rect())
	if _held.box == Rect2i():
		for among: Array in [[_held.builds, Session.state.builds], [_held.wants, Session.state.wanted]]:
			for id: int in among[0]:
				_show_reach(among[1][id], id)


func _show_box(rect: Rect2i) -> void:
	if rect == Rect2i():
		return
	var middle := Plot.middle(rect)
	_box_mark.visible = true
	_box_mark.position = Vector3(middle.x, 0.0, middle.y)
	_box_mark.scale = Vector3(rect.size.x, 1.0, rect.size.y)


# The tiles what's picked out covers, or Rect2i() with nothing.
func _held_rect() -> Rect2i:
	if _held.is_empty():
		return Rect2i()
	if _held.box != Rect2i():
		return _held.box
	for kind in Selection.KINDS:
		for key in _held[kind]:
			return _tiles_of(kind, key)
	return Rect2i()


func _tiles_of(kind: String, key: Variant) -> Rect2i:
	var state := Session.state
	match kind:
		"builds":
			return Plot.area(state.builds[key])
		"wants":
			return Plot.area(state.wanted[key])
		"plans", "pieces":
			if Edges.is_cell(key):
				return Rect2i(Edges.cell_of(key), Vector2i.ONE)
			var sides := Edges.sides(key)
			return Rect2i(sides[0], Vector2i.ONE).merge(Rect2i(sides[1], Vector2i.ONE))
		"strings":
			var ends := Strings.ends_of(state, state.strings[key])
			var a := Vector2i(Vector2(ends[0].x, ends[0].z).floor())
			var b := Vector2i(Vector2(ends[1].x, ends[1].z).floor())
			return Rect2i(a.min(b), (a - b).abs() + Vector2i.ONE)
		"roofs":
			var rect := Rect2i(key, Vector2i.ONE)
			for cell in Roofs.under(state, key):
				rect = rect.merge(Rect2i(cell, Vector2i.ONE))
			return rect
		"soil":
			return Rect2i(key, Vector2i.ONE)
		"moves":
			var ends := Shifts.ends_of(state, state.moves[key])
			return Rect2i() if ends.is_empty() else ends[1]
	return Rect2i()


# What a click would pick out, looked for in the order the old Take down tool looked: a planned move's outline, a planned
# thing, a string of lights, a roof from outside, a build, a piece or a plan of one, then tilled soil. {"kind", "key"},
# kind one of Selection.KINDS, or {}. In build mode the roofs are hidden, so what's under one comes first, and the roof
# is picked out only from the bare floor under it.
func _thing_at_pointer() -> Dictionary:
	var state := Session.state
	var ground := _ground(_pointer)
	var cell := Vector2i(ground.floor())
	var move := _move_at(ground)
	if move != 0:
		return {"kind": "moves", "key": move}
	var wish := wish_at_pointer()
	if wish != 0:
		return {"kind": "wants", "key": wish}
	var string := string_at_pointer()
	if string != 0:
		return {"kind": "strings", "key": string}
	var is_open := _houses.open_all
	var roof: Variant = _house_under_pointer(is_open) if (is_open or _houses.inside.is_empty()) and piece_at_pointer(false, true) == null else null
	if roof != null and state.roofs.has(roof) and not is_open:
		return {"kind": "roofs", "key": roof}
	var found := _build_at_pointer(func(_build): return true)
	if found > 0 and _wall_in_front(Plot.area(state.builds[found]), false, state.builds[found]) == null:
		return {"kind": "builds", "key": found}
	if roof != null and state.roofs.has(roof):
		return {"kind": "roofs", "key": roof}
	var at: Variant = piece_at_pointer(false, false, false, true)
	if at != null:
		return {"kind": "plans" if state.plans.has(at) else "pieces", "key": at}
	if state.soil.has(cell) and _houses.can_point_at(cell):
		return {"kind": "soil", "key": cell}
	return {}


# The planned move whose outline is here, by where it's landing, or 0.
func _move_at(ground: Vector2) -> int:
	if Session.state.get("moves", {}).is_empty():
		return 0
	var outlines := _outlines_now()
	var cell := Vector2i(ground.floor())
	if outlines.cells.has(cell):
		return outlines.cells[cell]
	for edge: Vector2i in outlines.edges:
		if Edges.middle(edge).distance_to(ground) < RIGHT_ON:
			return outlines.edges[edge]
	return 0


# Where the planned moves' outlines are: {"cells": {cell: move id}, "edges": {edge: move id}}.
func _outlines_now() -> Dictionary:
	var state := Session.state
	if not _outlines_are_old and is_same(_outlines_for, state):
		return _outlines
	_outlines = Shifting.landing(state)
	_busy = Shifting.moving(state)
	# What rides holds no land where it's going, but its outline's there to click.
	for id in state.get("moves", {}):
		var move: Dictionary = state.moves[id]
		for one in move.ids:
			if not state.builds.has(one):
				continue
			var build := Shifting.shifted(state.builds[one], move.off) if Shifting.is_group(move) else Shifting.placed(state.builds[one], move.to)
			if Tops.rides(build):
				for cell in Plot.cells_of(build):
					_outlines.cells[cell] = id
	_outlines_for = state
	_outlines_are_old = false
	return _outlines


# A click picks out what's under the pointer in place of what was, and with nothing there lets go. A plan, a
# planned or half-built thing, or a planned move's outline, also goes on my jobs.
func _click(under: Dictionary) -> void:
	if under.is_empty():
		clear_selection()
		return
	_hold(Selection.still_there(Session.state, Selection.of_one(under.kind, under.key)))
	var job := _job_of(under)
	if not job.is_empty() and _adds_jobs():
		worker.add(job.kind, job.place, _folks.spot)


# The job a click adds for this, or {}.
func _job_of(under: Dictionary) -> Dictionary:
	var state := Session.state
	var key: Variant = under.key
	match under.kind:
		"wants":
			if state.wanted.has(key):
				return {"kind": Jobs.WANT, "place": Jobs.place_of(state.wanted[key])}
		"plans":
			if state.plans.has(key):
				return {"kind": Jobs.PIECE, "place": {"at": key}}
		"builds":
			if state.builds.has(key) and state.builds[key].left > 0:
				return {"kind": Jobs.FINISH, "place": Jobs.place_of(state.builds[key])}
		"moves":
			if state.get("moves", {}).has(key):
				return {"kind": Jobs.SHIFT, "place": {"move": key}}
	return {}


# The thing under the pointer lit, with its name in the note, what a click would add to my jobs, or why it can't be lifted.
# On what's picked out, what Del would do as well.
func _point_out_under(cell: Vector2i) -> void:
	var under := _thing_at_pointer()
	if under.is_empty():
		return
	var state := Session.state
	var key: Variant = under.key
	var color := MARK
	var words := _name_of_one(under)
	match under.kind:
		"builds":
			var build: Dictionary = state.builds[key]
			if build.left <= 0 and in_build:
				# Asphalt comes up from under anything, as it leaves the gravel.
				var why: String = "" if build.what == Parking.ASPHALT else Parking.PARKED_THERE if bays_in_use.call().has(key) else Homestead.why_not_lift(state, key)
				if why != "":
					color = MARK_OFF
					words = why
			_put_mark_on(build, color)
		"wants":
			_put_mark_on(state.wanted[key], color)
		"plans", "pieces":
			_mark_piece(key, color)
		"strings":
			var ends := Strings.ends_of(state, state.strings[key])
			_show_string_ghost(ends[0], ends[1], color)
		_:
			_put_mark(_tiles_of(under.kind, key), color)
	var job := _job_of(under)
	if _adds_jobs() and not job.is_empty():
		words = "%s\n%s" % [words, ON_JOBS] if worker.jobs.has(job) else ADD_JOB
	if under.kind in ONLY_PLANNED and not _is_started(under):
		words += "\n" + RIGHT_CANCELS
	if _is_on_held(under, cell):
		words += "\n" + _del_words(Rect2i())
		if _drag == "" and _can_drag():
			words += "\n" + DRAG_TO_MOVE
			if _held.box == Rect2i():
				words += "\n" + SHIFT_FOR_A_BOX
	elif _drag == "" and color != MARK_OFF and _drags_at_once(under) and not _is_moving(under):
		words += "\n" + DRAG_TO_MOVE
	note = words


# Whether this is in a planned move already, so it can't be planned another.
func _is_moving(under: Dictionary) -> bool:
	if Session.state.get("moves", {}).is_empty():
		return false
	_outlines_now()
	return _busy["ids" if under.kind == "builds" else "ats"].has(under.key)


# Whether dragging this moves it without a click first: something built that isn't a path or driveway, a wall, a window or a
# door. Dragging from a floor or a path draws a box, or there'd be nowhere in a building to start one, and so does
# dragging from what isn't built yet or can't move on its own.
func _drags_at_once(under: Dictionary) -> bool:
	var state := Session.state
	match under.get("kind", ""):
		"builds":
			return state.builds.has(under.key) and state.builds[under.key].left <= 0 and not Things.lies_flat(state.builds[under.key].what)
		"pieces":
			return not Edges.is_cell(under.key)
	return false


# Whether what's picked out is the kind that moves when it's dragged: built things and pieces, not a roof, a string, soil,
# a planned move or only plans.
func _can_drag() -> bool:
	return not (_held.builds.is_empty() and _held.pieces.is_empty()) and (_held.roofs + _held.strings + _held.soil + _held.moves).is_empty()


# One thing's name, as the selection card has it.
func _name_of_one(under: Dictionary) -> String:
	var state := Session.state
	var key: Variant = under.key
	match under.kind:
		"builds":
			return _name_of(state.builds[key])
		"wants":
			return "Plan: %s" % Things.BUILDS[state.wanted[key].what].name
		"plans":
			return "Plan: %s" % Things.PIECES[state.plans[key].what].name
		"pieces":
			return Things.PIECES[Carpentry.piece_at(state, key).what].name
		"strings":
			return Things.BUILDS[state.strings[key].what].name
		"roofs":
			return "Roof"
		"soil":
			var soil: Dictionary = state.soil[key]
			return Things.ITEMS[soil.what].name if Garden.is_planted(soil) else "Tilled soil"
	return "Move: %s" % state.moves[key].get("of", "")


# Dragging out a box: it picks out what's in it when the button comes up.
func _step_boxing(cell: Vector2i) -> void:
	_box = Rect2i(cell.min(_box_from), (cell - _box_from).abs() + Vector2i.ONE)
	_show_box(_box)
	_put_mark(_box, MARK)
	note = _del_words(_box)
	if not _is_pressed:
		_let_go_of_box()


# Letting go of a box picks out what's in it, and puts its plans on my jobs.
func _let_go_of_box() -> void:
	var box := _box
	var had := _box_from != null
	_box_from = null
	_box = Rect2i()
	_drag = ""
	if not had or box == Rect2i():
		return
	var held := Selection.of_box(Session.state, box)
	_hold(held if Selection.count(held) > 0 else {})
	if _adds_jobs():
		worker.jobs.add_batch(Session.state, Selection.to_build(Session.state, box), _folks.spot)


# Dragging what's picked out, or what the press picked out: one build follows the pointer as its ghost, and anything else goes whole tiles.
# A roof, a string, soil or a planned move picked out on its own doesn't move.
func _start_shift() -> void:
	var state := Session.state
	if _held.is_empty():
		_drag = WAITING
		return
	_drag = SHIFTING
	_shift = {}
	_shift_tried = {}
	_shift_cells.clear()
	var box: Rect2i = _held.box
	if box == Rect2i() and not (_held.roofs + _held.strings + _held.moves).is_empty():
		_shift_why = SELECT_WHAT_ITS_ON
		return
	if box == Rect2i() and not _held.soil.is_empty():
		_shift_why = SOIL_STAYS
		return
	var move := Shifting.for_box(state, box) if box != Rect2i() else {"ids": _held.builds.duplicate(), "ats": _held.pieces.duplicate(), "plans": _held.plans, "wants": _held.wants}
	var has_plans: bool = not move.plans.is_empty() or not move.wants.is_empty()
	if move.ids.is_empty() and move.ats.is_empty() and has_plans:
		_shift_why = Shifting.FINISH_FIRST
	else:
		_shift_why = _why_not_plan_move(move)
	_shift = {"ids": move.ids, "ats": move.ats}
	_shift_work = Shifting.work(state, move)
	if move.ids.size() == 1 and move.ats.is_empty() and not has_plans:
		start_moving(move.ids[0], _press_ground)
		_took_hold_at = _press_at
		_is_pressed = true
		_is_dragging = true
		_moves_held = true
		return
	var cells := {}
	for id: int in move.ids:
		if not Tops.rides(state.builds[id]):
			for one in Plot.cells_of(state.builds[id]):
				cells[one] = true
	for at: Vector2i in move.ats:
		if Edges.is_cell(at):
			cells[Edges.cell_of(at)] = true
	if cells.is_empty():
		for one in Plot.cells(_held_rect()):
			cells[one] = true
	_shift_cells.assign(cells.keys())


# What's picked out following the pointer whole tiles, pale where it can go and red where it can't, with why in the note.
# Letting go on the tile it started from does nothing; anywhere else asks the host to plan the move.
func _step_shifting(cell: Vector2i) -> void:
	if _held.is_empty():
		_drag = WAITING
		_shift_cells.clear()
		return
	var off := cell - Vector2i(_press_ground.floor())
	_show_held()
	var why := _shift_why
	var zone := ""
	if why == "" and off != Vector2i.ZERO:
		if not _shift_tried.has(off):
			_shift_tried[off] = _why_not_shift(off)
		why = _shift_tried[off][0]
		zone = _shift_tried[off][1]
	var marks := []
	var paint := _tank_paint if why == "" else _off_paint
	for one in _shift_cells:
		marks.append([Rect2i(one + off, Vector2i.ONE), paint])
	_show_tile_marks(marks)
	note = "\n".join([why, zone, SWINGS % _shift_work if why == "" else ""].filter(func(words): return words != ""))
	if _is_pressed:
		return
	_drag = ""
	if off == Vector2i.ZERO:
		return
	if why != "":
		_say(why)
		return
	var box: Rect2i = _held.box
	_ask_to_plan(Shifts.box_request(Session.state, box, off) if box != Rect2i() else {"ids": _shift.ids, "ats": _shift.ats, "off": off})


# Asks the host to plan a move of what's picked out. It lets go once the host says yes.
func _ask_to_plan(move: Dictionary) -> void:
	_planning = _held_serial
	Session.ask("plan_move", move)


# The move's planned. If what was picked out for it still is, it lets go.
func _planned_it() -> void:
	if _planning == _held_serial and _planning >= 0:
		clear_selection()
	_planning = -1


# Why this can't be planned at all, before where it's going, as the host will see it: "" or why not.
func _why_not_plan_move(move: Dictionary) -> String:
	var state := Session.state
	var why := Shifting.why_not_plan(state, Session.me, move, Shifting.moving(state))
	if why == "" and state.get("moves", {}).values().filter(func(one): return one.by == Session.me).size() >= Shifting.MOST_EACH:
		return Shifting.TOO_MANY
	return why


# [why it can't go off this far, or "", and the zone note], as the host will see it.
func _why_not_shift(off: Vector2i) -> Array:
	var state := Session.state
	var move := _shift.merged({"off": off})
	# Anyone standing where it lands only holds it up once the work's done, so they don't stop it being planned.
	return [Shifting.why_not_land(state, Session.me, move, []), Shifting.zone_note(state, move)]


# A right click in build mode with nothing from the tray in hand: the plan or planned move under the pointer is cancelled,
# and whatever else is picked out stays so. A move someone's done some work on is only picked out, so one slip never loses it.
func cancel_at_pointer() -> void:
	if not in_build or mode != "" or build_tool != BuildMode.PLACE or _drag != "" or _moves_held:
		return
	var under := _thing_at_pointer()
	if under.is_empty() or not under.kind in ONLY_PLANNED:
		return
	var one := Selection.of_one(under.kind, under.key)
	if _is_started(under):
		_hold(Selection.still_there(Session.state, one))
		return
	for ask in Selection.to_clear(Session.state, one).asks:
		Session.ask(ask[0], ask[1])


func _is_started(under: Dictionary) -> bool:
	return under.kind == "moves" and Shifts.is_started(Session.state.moves[under.key])


# Del, or the card's button, on what's picked out: plans are cancelled and the rest comes down, whoever's
# they are. Strings and roofs come off and planned moves are called off at once. Taking down more than Selection.ASKS_OVER
# things asks first.
func delete_selection() -> void:
	var held := selection()
	if held.is_empty() or _drag == SHIFTING or _moves_held:
		return
	var out := Selection.to_clear(Session.state, held)
	var many := Selection.takes_down(out)
	if many > Selection.ASKS_OVER:
		asks_to_take_down.emit(many)
		return
	_take_down(held, out)


# Does the take-down that was asked about, on what's picked out now.
func confirm_take_down() -> void:
	var held := selection()
	if not held.is_empty():
		_take_down(held, Selection.to_clear(Session.state, held))


func _take_down(held: Dictionary, out: Dictionary) -> void:
	var state := Session.state
	# Nothing it can do, as with things in a planned move: it stays picked out, and the note says why.
	if out.asks.is_empty() and out.jobs.is_empty():
		var why: String = Selection.card(state, held, _folks.spot).greyed
		if why != "":
			_say(why)
		return
	for ask in out.asks:
		Session.ask(ask[0], ask[1])
	if _adds_jobs() and held.box != Rect2i():
		# What letting go put on my jobs comes off, as it's coming down instead.
		var building := {}
		for job in Selection.to_build(state, held.box):
			building[Jobs.key_of(job)] = true
		for i in range(worker.jobs.list.size() - 1, -1, -1):
			if building.has(Jobs.key_of(worker.jobs.list[i])):
				worker.jobs.drop(i)
	if not out.jobs.is_empty():
		worker.jobs.add_batch(state, out.jobs, _folks.spot)
	clear_selection()


# A plan, a planned build or something half built under the pointer, as a job, or {}.
func _existing_job() -> Dictionary:
	var wish := wish_at_pointer()
	if wish != 0:
		_put_mark_on(Session.state.wanted[wish], MARK)
		return {"kind": Jobs.WANT, "place": Jobs.place_of(Session.state.wanted[wish])}
	var half := _build_at_pointer(func(build): return build.left > 0)
	if half != 0:
		_put_mark_on(Session.state.builds[half], MARK)
		return {"kind": Jobs.FINISH, "place": Jobs.place_of(Session.state.builds[half])}
	var at: Variant = piece_at_pointer(true, false, false, true)
	if at != null:
		_mark_piece(at, MARK)
		return {"kind": Jobs.PIECE, "place": {"at": at}}
	return {}


func _step_roof_tool() -> void:
	var at: Variant = house_at_pointer()
	# The second of a double click on the card's own button lands on whatever was behind it.
	if at == null or roof_for.has(at) or Time.get_ticks_msec() - roof_shut_at < Main.SECOND_CLICK_MSEC:
		return
	var is_near := Plot.far_from(_folks.spot, Rect2i(at, Vector2i.ONE)) <= Homestead.BUILD_REACH
	note = "Click for its roof" if is_near else TOO_FAR_IN_BUILD
	if _was_pressed and is_near:
		roof_asked.emit(at)
	elif _was_pressed:
		_say(TOO_FAR_IN_BUILD)


# Laying pipes, or rubbing them out. PipesLook draws them, and what's about to change.
func _step_pipes() -> void:
	note = pipes.step(Session.state, Vector2i(_ground(_pointer).floor()), _was_pressed, _is_pressed)
	if _was_pressed and pipes.is_dragging():
		worker.touched()


# A flat ring on the ground, this far out and this wide.
# edge is how wide the dark edge is either side of it that corners.gdshader shows on straw, in black just under it.
static func ring_mesh(radius: float, thick := 0.06, edge := 0.0) -> ArrayMesh:
	var points := _ring_points(radius, thick, 0.0)
	var colors := PackedColorArray()
	colors.resize(points.size())
	colors.fill(Color.WHITE)
	if edge > 0.0:
		points += _ring_points(radius + edge, thick + edge * 2.0, -0.01)
		var was := colors.size()
		colors.resize(points.size())
		for i in range(was, points.size()):
			colors[i] = Color.BLACK
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _ring_points(radius: float, thick: float, high: float) -> PackedVector3Array:
	var points := PackedVector3Array()
	var sides := 96
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var inner_a := Vector3(cos(a) * (radius - thick), high, sin(a) * (radius - thick))
		var outer_a := Vector3(cos(a) * radius, high, sin(a) * radius)
		var inner_b := Vector3(cos(b) * (radius - thick), high, sin(b) * (radius - thick))
		var outer_b := Vector3(cos(b) * radius, high, sin(b) * radius)
		points.append_array([inner_a, outer_a, outer_b, inner_a, outer_b, inner_b])
	return points


# While drawing in build mode, the note also says how to make a line or an area.
func _say_shapes() -> void:
	if mode == DRAWING and drafting.wants() == Drafting.PAINT and not drafting.is_dragging():
		note = "\n".join([note, "Shift: line, Ctrl+Shift: area"].filter(func(words: String) -> bool: return words != ""))


# Working.

func _stop_working() -> void:
	_folks.work = ""
	is_at_it = false
	_swing = 0.0
	target = {}


# A click with the Off hand picked, on nothing I could use or pick: the flashlight on or off, if it's there.
func _click_off_hand() -> void:
	var off: Variant = Session.state.people[Session.me].get("off_hand")
	if off != null and off.item == "flashlight":
		Session.ask("light")


func _is_by_hand(tool: String) -> bool:
	return target.has("soil") and not Farming.job(Session.state, target.soil, tool) in Farming.DIGS


func _step_working(seconds: float) -> void:
	var tool: String = _folks.held if Things.is_a_tool(_folks.held) else ""
	var by_keys := Input.is_action_pressed("use_ahead") and _folks.keys.are_free()
	var aim := _folks.spot + Vector2.from_angle(_folks.facing) * SPACE_AHEAD if by_keys and not _is_pressed else _ground(_pointer)
	if _was_pressed or not _is_pressed and not by_keys:
		_is_gathering = false
	if _swing <= 0.0:
		target = {} if _folks.is_seated() else _pick(aim, tool, by_keys and not _is_pressed)
		# Nothing where I point my light: what I walked up to, then.
		if target.is_empty() and by_keys and not _is_pressed and _folks.has_light_out and not _folks.is_seated():
			target = _pick(_folks.spot + Vector2.from_angle(_folks.walked) * SPACE_AHEAD, tool, true)
	var door: Variant = _door_at_pointer() if _swing <= 0.0 else null
	if _was_pressed and door != null:
		_is_pressed = false
		_stop_working()
		if Pieces.far_from(_folks.spot, door) > Homestead.REACH:
			_say(CLOSER)
		else:
			Session.ask("door", {"at": door, "is_open": not _is_held(door)})
		return
	if _was_pressed and _use_at_pointer():
		_stop_working()
		return
	if _row_from != null or _was_pressed and _starts_row():
		_step_row()
		return
	_show_mark()
	if door != null:
		var is_near := Pieces.far_from(_folks.spot, door) <= Homestead.REACH
		_mark_piece(door, MARK if is_near else MARK_FAR)
		note = "" if not is_near else "Click to let it shut" if _is_held(door) else "Click to keep it open"
		cursor = "point" + ("" if is_near else Cursors.OFF)
	else:
		_mark_pointed_at()
		var about := _show_water_at_pointer()
		note = about if about != "" else _tell_of_soil()
		var parked := _build_at_pointer(func(build: Dictionary) -> bool: return Parking.is_car_park(build.what))
		var unused := car_park_why(Session.state.builds[parked]) if parked != 0 else ""
		if unused != "":
			note = unused
		if note == "":
			var marked := _build_at_pointer(func(build: Dictionary) -> bool: return build.has("mark"))
			note = Miners.mark_words(Session.state, Session.state.builds[marked]) if marked != 0 else ""
	if door == null:
		cursor = _cursor_for(tool)
	var opening := _wait_line_at_pointer() if door == null and target.is_empty() and not is_off_hand else {}
	if not opening.is_empty():
		var is_stop := LaneMap.of(Session.state).is_stop(opening, Session.state.stop_lines)
		var mouth := LaneMap.mouth_at(opening)
		_put_mark(mouth, MARK)
		cursor = "point"
		note = "Stop. Click for Give way" if is_stop else "Give way. Click for Stop"
		if _was_pressed:
			_is_pressed = false
			Session.ask("stop_line", {"at": opening.from, "is_on": not is_stop})
			return
	var why := ""
	if _was_pressed and is_off_hand and target.is_empty():
		_click_off_hand()
	elif _was_pressed and target.is_empty():
		_explain()
	elif why != "" and _was_pressed:
		_say(why)
	var wants := (_is_pressed or by_keys) and not target.is_empty() and why == ""
	if _swing <= 0.0 and wants:
		_swing = 1.0
		_has_hit = false
		# As it starts, since a quick click lets go of Shift before the pick lands.
		_is_armful = Input.is_key_pressed(KEY_SHIFT)
		_is_gathering = target.has("cell") or target.has("soil")
		_folks.work = "hammer" if not _is_gathering else "" if _is_by_hand(tool) else Things.kind_of(tool)
	is_at_it = _swing > 0.0
	if not is_at_it:
		_folks.work = ""
		return
	_folks.pace = BY_HAND_SECONDS if _is_by_hand(tool) else Homestead.swing_seconds(Session.state, Session.me)
	_folks.look_towards(_middle_of(target), seconds)
	_swing -= seconds / _folks.pace
	if not _has_hit and _swing <= 1.0 - HITS_AT:
		_has_hit = true
		_folks.land_mine()
		if target.has("soil"):
			_just_hit[target.soil] = LEAVE_BE_SECONDS
			var does := Farming.job(Session.state, target.soil, _folks.held)
			if does in Farming.DIGS:
				_until_dig = Homestead.swing_seconds(Session.state, Session.me)
			if does == "pick" and _is_armful and _has_grown(Perks.ARMFUL):
				Session.ask("armful", {"cell": target.soil})
			else:
				Session.ask("tend", {"cell": target.soil, "slot": slot, "does": does})
		else:
			var cells := _swept(target.cell, tool)
			for cell in cells:
				if Session.state.wild.has(cell) and Session.state.dents.get(cell, 0) + 1 >= Things.swings(Session.state.wild[cell], tool):
					_just_hit[cell] = LEAVE_BE_SECONDS
			_until_dig = Homestead.swing_seconds(Session.state, Session.me)
			Session.ask("swing", {"slot": slot, "cells": cells})
	if _swing <= 0.0 and not wants:
		_folks.work = ""
		is_at_it = false


# A row to water, or with the perk to hoe or plant: Shift as the button goes down, with the can, the hoe or seeds in my hand. On something
# ripe, Shift with anything but the can picks the patch instead.
func _starts_row() -> bool:
	if not _folks.held in Things.CANS and Farming.job(Session.state, Vector2i(_ground(_pointer).floor()), _folks.held) == "pick":
		return false
	return Input.is_key_pressed(KEY_SHIFT) and (_folks.held in Things.CANS or (_folks.held == Things.HOE or Garden.crop_of(_folks.held) != "") and _has_grown(Perks.LONG_ROWS))


func _has_grown(perk: String) -> bool:
	return Perks.has(Session.state, Whose.id_of(Session.state, Session.me), Trades.GROWER, perk)


# Marks the row from where the button went down to the pointer, and sends it once the button's let go.
func _step_row() -> void:
	var cell := Vector2i(_ground(_pointer).floor())
	if _row_from == null:
		_stop_working()
		_row_from = cell
		_row_work = []
	var is_can := _folks.held in Things.CANS
	var most := Water.can_holds(Session.state.people[Session.me]) if is_can else Farming.ROW
	var row := row_of(_row_from, cell, most)
	# Only what I can reach from here counts. The rest is marked too far.
	var near := in_reach(row, _folks.spot, _folks.blocked())
	var job := "till" if _folks.held == Things.HOE else "plant"
	var is_for := [near, _folks.held, roadside_changes, Water.has_rained_by(Session.state, Session.state.hour)]
	if _row_work.is_empty() or _row_work[0] != is_for:
		_row_work = [is_for] + _work_of(near, job, is_can)
	var many: int = _row_work[1] if job != "plant" or is_can else mini(_row_work[1], _folks.held_count)
	var friend: String = _row_work[2]
	if near.size() < row.size():
		_far_mark.visible = true
		_far_mark.transform = _mark_over(row)
	if not near.is_empty():
		_put_mark(_rect_of(near), MARK if many > 0 else MARK_OFF)
	var water: int = Session.state.people[Session.me].get("water", 0)
	var tiles := "%d %s" % [many, "tile" if many == 1 else "tiles"]
	note = CLOSER if near.is_empty() else (Watering.NOTHING_TO_WATER if is_can else Farming.FRIENDS % friend if friend != "" else Farming.NOTHING_TO_DO) if many == 0 \
		else "Water %s\nCan: %d of %d" % [tiles, water, most] if is_can else ("Hoe %s" if job == "till" else "Plant %s") % tiles
	cursor = "hand"
	# The button may have come up over the hotbar, where I'd never hear of it.
	if not (_is_pressed and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
		if not near.is_empty():
			if is_can or job == "plant":
				Session.ask("water_row" if is_can else "tend_row", {"slot": slot, "cells": near})
			elif _until_dig > 0.0:
				_rows_waiting.append([slot, near])
			else:
				_send_hoe_row(slot, near)
		_row_from = null
		_is_pressed = false


func _send_hoe_row(from_slot: int, cells: Array) -> void:
	Session.ask("tend_row", {"slot": from_slot, "cells": cells})
	_until_dig = Homestead.swing_seconds(Session.state, Session.me)


# What a row would do to these: [how many tiles, a friend who dug some of them today or ""].
func _work_of(near: Array, job: String, is_can: bool) -> Array:
	var state := Session.state
	if is_can:
		return [near.filter(func(one: Vector2i) -> bool: return Water.needs_water(state, one)).size(), ""]
	var many := 0
	var friend := ""
	for one: Vector2i in near:
		var by := Farming.dug_by_friend(state, one, Session.me) if job == "plant" else ""
		if by != "":
			friend = by
		elif Farming.job(state, one, _folks.held) == job:
			many += 1
	return [many, friend]


# The tiles of a row I could water from where I stand, by the host's own rule.
static func in_reach(row: Array, spot: Vector2, around: Obstacles) -> Array:
	return row.filter(func(cell: Vector2i) -> bool: return Watering.reaches(spot, cell, around))


# The box round tiles in a straight line, from the first to the last.
static func _rect_of(row: Array) -> Rect2i:
	var first: Vector2i = row[0]
	var last: Vector2i = row[-1]
	return Rect2i(first.min(last), (last - first).abs() + Vector2i.ONE)


# Where the too-far mark goes, and how big, to go round these. A hair lower, so where it meets the near mark that one shows.
static func _mark_over(row: Array) -> Transform3D:
	var rect := _rect_of(row)
	var middle := Plot.middle(rect)
	return Transform3D(Basis.from_scale(Vector3(rect.size.x, 1.0, rect.size.y)), Vector3(middle.x, -0.005, middle.y))


# The tiles from one to the other in a straight line, along x or along y, whichever is further, and no more than most.
static func row_of(from: Vector2i, to: Vector2i, most := Water.CAN_HOLDS) -> Array:
	var off := to - from
	var way := Vector2i(signi(off.x), 0) if absi(off.x) >= absi(off.y) else Vector2i(0, signi(off.y))
	var out := []
	for i in mini(maxi(absi(off.x), absi(off.y)) + 1, most):
		out.append(from + way * i)
	return out


# What I'd hit: the thing under the pointer if it's in reach, or else whatever's nearest that way.
func _pick(aim: Vector2, tool: String, only_ahead: bool) -> Dictionary:
	var me := _folks.spot
	var ahead := me + (aim - me).limit_length(Homestead.REACH)
	var best := {}
	var best_score := INF
	var soil := _pick_soil(ahead, only_ahead)
	if not soil.is_empty() and soil.score < best_score:
		best_score = soil.score
		best = {"soil": soil.cell}
	if tool == "":
		return best
	for cell in Plot.cells(Rect2i(Vector2i(me.floor()), Vector2i.ONE).grow(ceili(Homestead.REACH))):
		if _can_hit(cell, tool) and Plot.far_from(me, Rect2i(cell, Vector2i.ONE)) <= Homestead.REACH:
			var score := _score(Vector2(cell) + Vector2.ONE * 0.5, HEIGHTS.get(Session.state.wild[cell], 0.4), ahead, only_ahead)
			if score < best_score:
				best_score = score
				best = {"cell": cell}
	return best


# The tile I'd dig, plant or pick with what's in my hand: {cell, score}, or {}. Only the very one that's aimed at.
func _pick_soil(ahead: Vector2, only_ahead: bool) -> Dictionary:
	var cell := Vector2i((ahead if only_ahead else _ground(_pointer)).floor())
	if _just_hit.has(cell) or Farming.job(Session.state, cell, _folks.held) == "" or _why_not_touch({"what": "pile", "cell": cell, "turn": 0}) != "":
		return {}
	# Something standing right under the pointer comes first.
	return {"cell": cell, "score": 0.5 if only_ahead else RIGHT_ON - 10.0}


func has_of(item: String) -> int:
	return Homestead.has_of(Session.state, Session.me, _folks.spot, item)


# What I'm putting down, and what'd use it if it's a stockpile.
func name_to_place() -> String:
	var out: String = Things.BUILDS[what].name
	if not Things.is_stockpile(what) or _to.is_empty():
		return out
	return out + (" for this building" if not Homestead.buildings_beside(Session.state, Plot.area(_to)).is_empty() else " for what's nearby")


# The planned build under the pointer, or 0.
# In the world a plan is only where it's marked out, so a tile beside one is never taken for it.
func wish_at_pointer() -> int:
	var cell := Vector2i(_ground(_pointer).floor())
	# Something standing in front hides the ground behind it, though not a pile the plan's waiting on, or what's on the plan.
	var met: Variant = _met_along(_pointer)
	if met != null and met.any(func(one): return one[2] == 0 and _hides_ground(one[0], cell)):
		return 0
	# A lamp planned over something else that's planned comes after it.
	var lamp := 0
	for id in Session.state.wanted:
		if Plot.area(Session.state.wanted[id]).has_point(cell) and _houses.can_point_at(cell):
			if not Hung.is_hung(Session.state.wanted[id].what):
				return id
			lamp = id
	return lamp


func _hides_ground(id: int, cell: Vector2i) -> bool:
	var build: Dictionary = Session.state.builds.get(id, {})
	return not build.is_empty() and not Things.is_loose(build.what) and not Hung.is_hung(build.what) and not Plot.area(build).has_point(cell)


# The piece of a building under the pointer, or null: the closest wall to the camera, or else the floor there. A see-through wall
# only counts low down, so I can click what's behind it, unless by_outline: then its posts, top and windows count too.
func piece_at_pointer(only_plans := false, only_walls := false, only_built := false, by_outline := false) -> Variant:
	var state := Session.state
	var ground := _ground(_pointer)
	var here := Edges.of_cell(Vector2i(ground.floor()))
	var best: Variant = null
	for at in Plot.cells(Rect2i(here, Vector2i.ONE).grow(WALLS_WITHIN * 2)):
		if not Edges.is_edge(at) or (only_built or not state.plans.has(at)) and (only_plans or not state.walls.has(at)):
			continue
		if not _houses.can_point_at_wall(at):
			continue
		if (best == null or _nearness(Edges.middle(at)) > _nearness(Edges.middle(best))) and _is_on_wall(at, by_outline):
			best = at
	if best == null and not only_walls and _houses.can_point_at(Edges.cell_of(here)) and (state.plans.has(here) or not only_plans and state.floors.has(Edges.cell_of(here))):
		return here
	return best


# A tile of the building under the pointer that's closed in or has a roof, or null. With its roof on, that's what gets pointed at.
func house_at_pointer() -> Variant:
	return _house_under_pointer() if in_build and build_tool == BuildMode.ROOF and mode == "" and not _folks.is_asleep() else null


# on_the_floor: only the floor under the pointer, as when the roofs are hidden, never where one would be overhead.
func _house_under_pointer(on_the_floor := false) -> Variant:
	var wall: Variant = piece_at_pointer(false, true, true)
	var cells := [] if wall == null else Array(Edges.sides(wall))
	for high in [0.0] if on_the_floor else POINTS_AT_HIGHS:
		var cell := Vector2i(_screen.on_level(_pointer, high).floor())
		if high == 0.0 or Session.state.roofs.has(cell):
			cells.append(cell)
	for cell in cells:
		if Session.state.floors.has(cell) and (Session.state.roofs.has(cell) or not _closed_in(cell).is_empty()):
			return cell
	return null


# Worked out again only when a piece has changed, because it goes through the whole building.
func _closed_in(cell: Vector2i) -> Dictionary:
	if not _closed.has(cell):
		_closed[cell] = Roofs.building(Session.state, cell)
	return _closed[cell]


func pieces_changed() -> void:
	_closed.clear()


func _is_on_wall(at: Vector2i, by_outline: bool) -> bool:
	# A plan and a finished piece can share an edge. It's only low if all that's drawn there is.
	var wall: String = Session.state.walls.get(at, {}).get("what", "")
	var is_low: bool = (not Session.state.plans.has(at) or _houses.is_low_plan(at)) and (wall == "" or _houses.is_clear(at))
	if not is_low:
		return _is_on_part(at, Rect2(-0.5, 0.0, 1.0, PieceLook.HIGH))
	if _is_on_part(at, Rect2(-0.5, 0.0, 1.0, PieceLook.LOW)):
		return true
	# A wall, a window or a plan for one has dropped, so there's nothing more of it.
	if wall == "" or PieceLook.drops(wall) or not by_outline or not _is_on_part(at, Rect2(-0.5, 0.0, 1.0, PieceLook.HIGH)):
		return false
	# Only the frame, so the glass can be seen through to what's behind it.
	return not _is_on_part(at, Rect2(-0.5 + OUTLINE, 0.0, 1.0 - OUTLINE * 2.0, PieceLook.HIGH - OUTLINE))


# part is along the wall from its middle, and up.
func _is_on_part(at: Vector2i, part: Rect2) -> bool:
	var stands := PieceLook.standing(at)
	var corners := PackedVector2Array([part.position, Vector2(part.position.x, part.end.y), part.end, Vector2(part.end.x, part.position.y)].map(
		func(corner): return _screen.on_screen(stands * Vector3(corner.x, corner.y, 0.0))))
	return Geometry2D.is_point_in_polygon(_pointer, corners)


func _can_hit(cell: Vector2i, tool: String) -> bool:
	return Session.state.wild.has(cell) and not _just_hit.has(cell) and Things.kind_of(tool) in Things.WILD[Session.state.wild[cell]].tools


# The lowest is what's meant. Right under the pointer beats everything, and behind me doesn't count.
func _score(middle: Vector2, high: float, ahead: Vector2, only_ahead: bool) -> float:
	if not only_ahead:
		var off := _off_pointer(middle, high)
		if off < POINTS_WITHIN:
			return off - 10.0
	var from_me := middle - _folks.spot
	if from_me.length() > 0.8 and from_me.normalized().dot((ahead - _folks.spot).normalized()) < 0.5:
		return INF
	return middle.distance_to(ahead)


# How far the pointer is from something standing here, as it looks on the screen.
func _off_pointer(middle: Vector2, high: float) -> float:
	var foot := _screen.on_screen(Vector3(middle.x, 0.0, middle.y))
	var top := _screen.on_screen(Vector3(middle.x, high, middle.y))
	return Geometry2D.get_closest_point_to_segment(_pointer, foot, top).distance_to(_pointer) / _screen.unit()


# Only a scythe takes more than one at a time, nearest to the aim first.
func _swept(cell: Vector2i, tool: String) -> Array:
	var out := [cell]
	var sweep := Things.sweep_of(tool)
	if sweep.many <= 1:
		return out
	var around := Plot.cells(Rect2i(cell, Vector2i.ONE).grow(ceili(sweep.within))).filter(func(one):
		return (one != cell and _can_hit(one, tool)
			and Vector2(one - cell).length() < sweep.within and Plot.far_from(_folks.spot, Rect2i(one, Vector2i.ONE)) <= Homestead.REACH))
	around.sort_custom(func(a, b): return (a - cell).length_squared() < (b - cell).length_squared())
	return out + around.slice(0, sweep.many - 1)


func _middle_of(one: Dictionary) -> Vector2:
	if one.has("soil"):
		return Vector2(one.soil) + Vector2.ONE * 0.5
	if one.has("piece"):
		return Edges.middle(one.piece)
	if one.has("want"):
		return Plot.middle_of(Session.state.wanted[one.want]) if Session.state.wanted.has(one.want) else _folks.spot
	if one.has("id"):
		return Plot.middle_of(Session.state.builds[one.id]) if Session.state.builds.has(one.id) else _folks.spot
	return Vector2(one.cell) + Vector2.ONE * 0.5


# Opens what's right under the pointer, if it's something to use. True if there was something. A tree I can hit that stands
# in front of it comes first, and so does anything I can hit if the build's too far away.
func _use_at_pointer() -> bool:
	var id := _build_at_pointer(func(build): return can_use(build, _folks.held))
	if id == 0:
		return false
	var area := Plot.area(Session.state.builds[id])
	if _wall_in_front(area, true, Session.state.builds[id]) != null:
		if target.is_empty():
			_say(Homestead.BEHIND_WALL)
			return true
		return false
	if target.has("cell") and Session.state.wild.has(target.cell):
		var middle := _middle_of(target)
		var off := _off_pointer(middle, HEIGHTS.get(Session.state.wild[target.cell], 0.4))
		var is_in_front := _nearness(middle) > _nearness(Plot.middle(area))
		if off < POINTS_WITHIN and (is_in_front and off < RIGHT_ON or Plot.far_from(_folks.spot, area) > Homestead.REACH):
			return false
	_is_pressed = false
	var why := _why_not_reach(Session.state.builds[id])
	if why == "":
		opened.emit(id)
	else:
		_say(why)
		_point_out_sides(Session.state.builds[id], why)
	return true


func _point_out_sides(build: Dictionary, why: String) -> void:
	if why == Homestead.FROM_FRONT:
		_sides.show_for(build, _folks.blocked(), SHOWS_SIDES_FOR)


# The wall or plan under the pointer, if it's between the camera and this. Plans are never in the way of using something.
# With the build, it's measured from its middle, and a radio's own ledge is never in its way.
func _wall_in_front(area: Rect2i, only_built := false, build := {}) -> Variant:
	var wall: Variant = piece_at_pointer(false, true, only_built)
	if wall == null or build.has("ledge") and wall == build.ledge:
		return null
	var middle := Plot.middle(area) if build.is_empty() else Plot.middle_of(build)
	return wall if _nearness(Edges.middle(wall)) > _nearness(middle) else null


# Whether what's in my hand is something that can go on the ground.
func can_put_down() -> bool:
	var stack: Variant = in_hand()
	return mode == "" and stack != null and Homestead.takes("pile", stack.item) and not stays_with_me(stack.item)


# Where an asphalt road meets the highway, if the pointer's on it, it's close enough and nothing and nobody's in front of it, or
# {}. A click there swaps its line between Give way and Stop.
func _wait_line_at_pointer() -> Dictionary:
	var at := _ground(_pointer)
	if at.y < Plot.ROAD_TO or at.y >= 0.0:
		return {}
	var map := LaneMap.of(Session.state)
	var opening := map.opening_at(floori(at.x))
	if opening.is_empty() or not map.joins(opening) or Plot.far_from(_folks.spot, LaneMap.mouth_at(opening)) > Homestead.REACH:
		return {}
	if _build_at_pointer(func(build: Dictionary) -> bool: return not Things.lies_flat(build.what)) != 0 or _wild_at_pointer() != null \
			or piece_at_pointer(false, true, true) != null or person_at_pointer(people_about.call()) != null or _is_on_a_car():
		return {}
	return opening


# Whether a car, as it's drawn, is under the pointer.
func _is_on_a_car() -> bool:
	for one: Dictionary in _folks.vehicles.call():
		var corners := PackedVector2Array()
		for corner: Vector2 in one.box.corners():
			for high: float in [0.0, CAR_HIGH]:
				corners.append(_screen.on_screen(Vector3(corner.x, high, corner.y)))
		if Geometry2D.is_point_in_polygon(_pointer, Geometry2D.convex_hull(corners)):
			return true
	return false


# Puts it down as a pile, in the nearest clear place to the pointer.
func _put_down() -> void:
	if not can_put_down():
		if in_hand() != null:
			_say(Homestead.KEEP_TOOLS)
		return
	var at := _ground(_pointer)
	var here := Vector2i(at.floor())
	var places := Plot.cells(Rect2i(here, Vector2i.ONE).grow(1))
	places.sort_custom(func(a, b): return _off_middle(a, at) < _off_middle(b, at))
	for cell in places:
		if _why_not_down(cell) == "":
			has_put_down = true
			Session.ask("drop", {"cell": cell, "slot": slot, "many": Clicks.of_stack(Session.my_bar()[slot].count, false)})
			return
	_say(_why_not_down(here))


static func _off_middle(cell: Vector2i, at: Vector2) -> float:
	return at.distance_squared_to(Vector2(cell) + Vector2.ONE * 0.5)


func _why_not_down(cell: Vector2i) -> String:
	# Goods for a build that's planned go beside it, or they'd be in its way.
	if Carpentry.is_wanted_in(Session.state, {"what": "pile", "cell": cell, "turn": 0}):
		return Homestead.NOT_CLEAR
	var why := _why_not_reach({"what": "pile", "cell": cell, "turn": 0})
	return why if why != "" else Homestead.why_not_here(Session.state, "pile", cell, 0, [])


# Whether a right click leaves this with me: every tool, the flashlight and the water bottle too. Dragging it into open storage still puts it away.
static func stays_with_me(item: String) -> bool:
	return Things.is_kept_on(item)


# Puts what's in my hand into the storage or onto the pile under the pointer, or down on the ground.
func put_in_at_pointer() -> void:
	if _folks.is_away():
		return
	# With the can in my hand, it goes into the tank, or fills up at a pond, a tap or a sink. A bottle fills at any but a pond.
	var is_pouring := _folks.held in Things.CANS
	var fills := func(build: Dictionary) -> bool: return build.what in WATER_FROM and (is_pouring or _folks.held == Things.BOTTLE and build.what != "pond")
	var id := _build_at_pointer(func(build): return (build.has("slots") or build.what == Bin.WHAT or fills.call(build)) and build.left <= 0)
	var is_water: bool = id != 0 and Session.state.builds[id].what in WATER_FROM
	if in_hand() != null and stays_with_me(in_hand().item) and not is_water:
		_say(STAYS_WITH_ME if id != 0 and not Things.is_pile(Session.state.builds[id].what) else Homestead.KEEP_TOOLS)
		return
	if id == 0 or _is_full_for(Session.state.builds[id]):
		_put_down()
		return
	if _wall_in_front(Plot.area(Session.state.builds[id]), true) != null:
		_say(Homestead.BEHIND_WALL)
		return
	var why := _why_not_reach(Session.state.builds[id])
	if why != "":
		_say(why)
		_point_out_sides(Session.state.builds[id], why)
	elif in_hand() == null:
		_say(Homestead.NOTHING_TO_STORE)
	elif Session.state.builds[id].what == Bin.WHAT:
		binned.emit(id, slot, Clicks.of_stack(Session.my_bar()[slot].count, false))
	elif is_water and not is_pouring:
		Session.ask("fill_bottle", {"id": id})
	elif Session.state.builds[id].what == "pond" or Session.state.builds[id].what in Pipes.TAPS:
		Session.ask("fill", {"id": id, "slot": slot})
	elif Session.state.builds[id].what == "tank":
		Session.ask("pour", {"id": id, "slot": slot})
	else:
		Session.ask("store", {"id": id, "slot": slot, "many": Clicks.of_stack(Session.my_bar()[slot].count, false)})


# A pile only takes more of the same, so anything else goes beside it.
func _is_full_for(build: Dictionary) -> bool:
	return is_full_for(build, in_hand())


static func is_full_for(build: Dictionary, stack: Variant) -> bool:
	if not Things.is_pile(build.what):
		return Things.is_loose(build.what)
	return stack == null or not Bag.same_stack(build.slots[0], stack.item, Bag.stamp_of(stack)) or build.slots[0].count >= Bag.stack_of(stack.item)


# Higher for what's closer to the camera. At turn 0 it looks from low y and high x.
static func _nearness(at: Vector2) -> float:
	var nearer := Iso.nearer()
	return at.x * nearer.x + at.y * nearer.y


# The cell of the plant or rock under the pointer, or null.
func _wild_at_pointer() -> Variant:
	var aim := _ground(_pointer)
	var best: Variant = null
	var nearest := POINTS_WITHIN
	for cell in Plot.cells(Rect2i(Vector2i(aim.floor()), Vector2i.ONE).grow(4)):
		if Session.state.wild.has(cell):
			var off := _off_pointer(Vector2(cell) + Vector2.ONE * 0.5, HEIGHTS.get(Session.state.wild[cell], 0.4))
			if off < nearest:
				nearest = off
				best = cell
	return best


# Clicked on nothing I can hit. If there's something there, say what it needs.
func _explain() -> void:
	var best: Variant = _wild_at_pointer()
	if best == null:
		_explain_soil()
		return
	var kind: Dictionary = Things.WILD[Session.state.wild[best]]
	if Plot.far_from(_folks.spot, Rect2i(best, Vector2i.ONE)) > Homestead.REACH:
		_say(CLOSER)
	else:
		_say("%s: use the %s." % [kind.name, kind.tools[0]])


func _explain_soil() -> void:
	var cell := Vector2i(_ground(_pointer).floor())
	var is_seed := Garden.crop_of(_folks.held) != ""
	var soil: Dictionary = Session.state.soil.get(cell, {})
	var is_can := _folks.held in Things.CANS and Garden.is_planted(soil)
	if _just_hit.has(cell) or _folks.held != Things.HOE and not is_seed and not is_can and (Things.kind_of(_folks.held) != Things.PICKAXE or soil.is_empty()):
		return
	if _why_not_touch({"what": "pile", "cell": cell, "turn": 0}) != "":
		_say(CLOSER)
	elif Garden.is_dead(soil):
		_say(dead_words())
	elif is_can:
		_say(Watering.NOTHING_TO_WATER)
	elif Things.kind_of(_folks.held) == Things.PICKAXE:
		_say(dig_it_up())
	elif Garden.is_planted(soil):
		_say(Farming.NOTHING_TO_PICK)
	elif is_seed:
		_say(Farming.TOO_ROUGH if Farming.is_too_rough(Session.state, cell) else NEEDS_SOIL)
	else:
		var why := Farming.why_not_till(Session.state, cell)
		if why != "":
			_say(why)


# How the tank, or a sprinkler or tap, under the pointer is, or "". A sprinkler's tiles are marked too.
func _show_water_at_pointer() -> String:
	var id := _water_build_at_pointer()
	if id != 0 and Session.state.builds[id].what in Water.SPRINKLERS:
		_mark_sprinkles(Session.state.builds[id])
	return tell_of_water(Session.state, id)


# How full the tank is and what comes and goes, or whether a sprinkler or tap will work, or "" for 0. id is from _water_build_at_pointer.
static func tell_of_water(state: Dictionary, id: int) -> String:
	if id == 0:
		return ""
	var build: Dictionary = state.builds[id]
	if build.what == Water.TANK:
		return "%s\n%d of %d\n%s" % [Water.tank_name(build), Water.level(state), Water.holds(build), "\n".join(tank_lines(state))]
	var called: String = Things.BUILDS[build.what].name
	var why := Water.why_idle(state, id)
	if why == Pipes.NOT_JOINED:
		return "\n".join([called, why, CLICK_TO_JOIN])
	return "%s\n%s" % [called, why if why != "" else (TAP_FILLS if Energy.is_on(state) else TAP_FILLS_CANS) if build.what in Pipes.TAPS else SPRINKLES % Water.sprinkles(build.what).size()]


# What the rain brings, taking one day with another, and what the garden wants.
static func tank_lines(state: Dictionary) -> Array[String]:
	var brings := Water.brings_a_day(state)
	return [(TANK_BRINGS if Pipes.net(state).roof > 0 else NO_ROOF) % brings, GARDEN_USES % Water.uses_a_day(state)]


# The tank, or a finished sprinkler or tap, right under the pointer, or 0. Only its own tiles count, with none of the room round it that
# clicks get, so the soil beside a sprinkler still tells of its crop. A tank's tall, so pointing at it on the screen counts too.
func _water_build_at_pointer() -> int:
	var cell := Vector2i(_ground(_pointer).floor())
	var is_tank := func(build: Dictionary) -> bool: return build.what == "tank" and build.left <= 0
	for id: int in stands_on.call(cell):
		var build: Dictionary = Session.state.builds.get(id, {})
		if not build.is_empty() and (build.what == Water.TANK or build.what in Pipes.TAKERS) and build.left <= 0 and _houses.can_point_at(cell):
			return id
	return maxi(_build_on_line(is_tank, _pointer), 0)


# What's growing under the pointer, when it's ready and whether it wants water, or "". With the can out and nothing else to say,
# how much is in it.
func _tell_of_soil() -> String:
	var out := _tell_of_crop()
	if out == "" and _folks.held in Things.CANS:
		var me: Dictionary = Session.state.people.get(Session.me, {})
		var water: int = me.get("water", 0)
		return "Can: %d of %d" % [water, Water.can_holds(me)]
	return out


func _tell_of_crop() -> String:
	var state := Session.state
	var cell := Vector2i(_ground(_pointer).floor())
	var soil: Dictionary = state.soil.get(cell, {})
	if soil.is_empty() or not _houses.can_point_at(cell):
		return ""
	if not Garden.is_planted(soil):
		if Things.kind_of(_folks.held) == Things.PICKAXE:
			return "Let the grass grow back"
		if Garden.crop_of(_folks.held) == "":
			return ""
		return "Too rough to plant\nHoe it first" if Farming.is_too_rough(state, cell) else "Click to plant" if target.get("soil") == cell else ""
	var crop: String = Things.ITEMS[soil.what].name
	if Garden.is_dead(soil):
		return "Dead %s\n%s" % [crop.to_lower(), clear_dead()]
	var days := Garden.days_left(soil, state.day)
	var when := "Ready to pick" if days == 0 else "Ready tomorrow" if days == 1 else "Ready in %d days" % days
	if Garden.is_growing(soil, state.day):
		when += "\n" + ("Watered today" if Water.looks_watered(state, cell) else "Wilting. Needs water" if Garden.is_wilted(soil) else "Needs water")
	var by: String = soil.get("by", "")
	if days == 0 and state.day - soil.ready > 1:
		when = "Ready for %d days" % (state.day - soil.ready)
	var grade := Trades.grade_of(Garden.mark(state, soil)) if days == 0 else 0
	if grade > Trades.PLAIN:
		when += "\n%s if it's picked today" % Trades.WORDS[grade]
	if by != "" and soil.get("parched", 0) > 0:
		when += "\nWent dry %s" % ("one night" if soil.parched == 1 else "%d nights" % soil.parched)
	return "%s\n%s%s" % [crop, when, "" if by in ["", Session.me] else "\nPlanted by %s" % by]


# Corners around whatever I'm pointing at, so it's plain what a click would mean.
func _mark_pointed_at() -> void:
	var id := _build_at_pointer(_is_marked)
	if id != 0 and _wall_in_front(Plot.area(Session.state.builds[id]), true) == null:
		_put_mark_on(Session.state.builds[id], MARK if _why_not_reach(Session.state.builds[id]) == "" else MARK_FAR)


static func _is_marked(build: Dictionary) -> bool:
	return build.left <= 0 and not Things.lies_flat(build.what) and Things.BUILDS[build.what].get("in", "") != "Fences"


# Why cars won't use this driveway or car space, or "", for pointing at it.
static func car_park_why(build: Dictionary) -> String:
	if not Parking.is_car_park(build.what) or build.get("left", 0) > 0:
		return ""
	var map := LaneMap.of(Session.state)
	return CarParkRoute.why_not(map, Vector2i(build.cell)) if build.what == Parking.SPACE else map.why_of(build)


# Something's arrived from the host. Anything that can change the roadside count means placing words count again.
static func heard(change: Dictionary) -> void:
	if change.get("do", "") in ParkingApp.COUNTS_AFTER:
		roadside_changes += 1


static func _is_held(door: Vector2i) -> bool:
	return Session.state.walls[door].get("is_open", false)


# The door a click would go to, or null. Whatever's in front of it comes first.
func _door_at_pointer() -> Variant:
	var at: Variant = piece_at_pointer(false, true, true)
	if at == null or Session.state.walls[at].what != "door":
		return null
	var near := _nearness(Edges.middle(at))
	var build := _build_at_pointer(_can_use_held)
	if build != 0 and _nearness(Plot.middle_of(Session.state.builds[build])) > near:
		return null
	var wild: Variant = _wild_at_pointer()
	return null if wild != null and _nearness(Vector2(wild) + Vector2.ONE * 0.5) > near else at


# Something under the pointer is waiting for the hammer.
func _is_on_unbuilt() -> bool:
	return wish_at_pointer() != 0 or piece_at_pointer(true) != null or _build_at_pointer(func(build): return build.left > 0) != 0


func _can_use_now(id: int) -> bool:
	return can_use(Session.state.builds[id], _folks.held) and _why_not_reach(Session.state.builds[id]) == "" and not _is_on_unbuilt()


# What the mouse looks like while I'm not placing anything.
func _cursor_for(tool: String) -> String:
	var id := _build_at_pointer(_can_use_held)
	var wild: Variant = _wild_at_pointer()
	# The same one as a click would go to.
	var is_wild_first: bool = wild != null and target.get("cell") == wild and id != 0 and _nearness(_middle_of(target)) > _nearness(Plot.middle_of(Session.state.builds[id]))
	if id != 0 and not is_wild_first and _wall_in_front(Plot.area(Session.state.builds[id]), true, Session.state.builds[id]) == null:
		return "point" + ("" if _why_not_reach(Session.state.builds[id]) == "" else Cursors.OFF)
	if target.has("soil"):
		return tool if Farming.job(Session.state, target.soil, tool) in Farming.DIGS else "hand"
	if wild == null:
		return Cursors.ARROW
	var tools: Array = Things.WILD[Session.state.wild[wild]].tools
	var is_near := Plot.far_from(_folks.spot, Rect2i(wild, Vector2i.ONE)) <= Homestead.REACH
	var does := Things.kind_of(tool) in tools
	return tool if does and is_near else (tool if does else tools[0]) + Cursors.OFF


func _show_mark() -> void:
	if target.is_empty():
		return
	if target.has("soil"):
		_put_mark(Rect2i(target.soil, Vector2i.ONE), MARK)
		return
	var drawn := _wild.drawn_at(target.cell) if target.has("cell") else {}
	if not drawn.is_empty():
		_edge.visible = true
		_edge.mesh = drawn.mesh
		_edge.transform = drawn.stands
		var paint: Material = drawn.mesh.surface_get_material(0)
		_edge.material_override.set_shader_parameter("tall", Blocks.tall_of(paint))
		_show_edge_of(WildLook.THINS.get(Session.state.wild.get(target.cell, ""), NOT_A_TREE))
		return
	var rect := Plot.area(Session.state.builds[target.id]) if target.has("id") and Session.state.builds.has(target.id) else Rect2i(target.get("cell", Vector2i.ZERO), Vector2i.ONE)
	_put_mark(rect, MARK)


func _mark_piece(at: Vector2i, color: Color) -> void:
	if Edges.is_cell(at):
		_put_mark(Rect2i(Edges.cell_of(at), Vector2i.ONE), color)
		return
	var state := Session.state
	_edge.visible = true
	_edge.mesh = _houses.mesh_at(at)
	_edge.transform = PieceLook.standing(at)
	_edge.material_override.set_shader_parameter("tall", 0.0)
	_show_edge_of(NOT_A_TREE)


# It goes thin where the thing itself does. thins is one of WildLook.THINS.
func _show_edge_of(thins: Dictionary) -> void:
	for field in thins:
		_edge.material_override.set_shader_parameter(field, thins[field])


# Round all of a build, however it's turned.
func _put_mark_on(build: Dictionary, color: Color) -> void:
	_put_mark(Plot.area(build), color)
	if build.has("at"):
		var room: Vector2 = Things.BUILDS[build.what].foot + Vector2.ONE * ROUND_IT
		_mark.position = Vector3(build.at.x, Tops.high_of(Session.state, build, _houses.ledge_drop), build.at.y)
		_mark.scale = Vector3(room.x, 1.0, room.y)
		_mark.rotation.y = -Plot.angle_of(build)


# Corners on each tile a sprinkler there would water, pale.
func _mark_sprinkles(sprinkler: Dictionary) -> void:
	var from: Vector2i = sprinkler.cell
	var marks: Array = []
	for offset in Water.sprinkles(sprinkler.what):
		if Plot.is_land(from + offset):
			marks.append([Rect2i(from + offset, Vector2i.ONE), _far_mark.material_override])
	_show_tile_marks(marks)


# How far a bench or some storage reaches from here, with what it works with outlined, and the words for that, or "" for
# anything else. id is its own, if it's built or planned already. Worked out again when it moves, and now and then, as it looks
# through everything built.
func _show_reach(build: Dictionary, id := 0) -> String:
	if not StorageReach.shows(build.what):
		return ""
	if _reaches[0] != build or _reaches[1] != id or Engine.get_process_frames() % 30 == 0:
		_reaches = [build.duplicate(), id, StorageReach.of(Session.state, build, id)]
	_reach.show_for(_reaches[2])
	# A panel's outlines come first.
	if outlined.is_empty() or _outlines_placing:
		show_outlines(_reaches[2].with)
		_outlines_placing = true
	return _reaches[2].words


# Dotted boxes over these builds, as over what's picked out in build mode, until they're shown again. [] takes them away.
func show_outlines(ids: Array) -> void:
	# A plan's outlined as well as what's built.
	var builds: Dictionary = Session.state.get("builds", {}).merged(Session.state.get("wanted", {}))
	outlined = ids.filter(func(id): return builds.has(id))
	while _outline_marks.size() < outlined.size():
		var one := MeshInstance3D.new()
		one.mesh = _box_mark.mesh
		one.material_override = _box_mark.material_override
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var corners := _box_mark.get_child(0).duplicate()
		one.add_child(corners)
		add_child(one)
		_outline_marks.append(one)
	for i in _outline_marks.size():
		var one := _outline_marks[i]
		one.visible = i < outlined.size()
		if one.visible:
			var rect := Plot.area(builds[outlined[i]])
			var middle := Plot.middle(rect)
			one.position = Vector3(middle.x, 0.0, middle.y)
			one.scale = Vector3(rect.size.x, 1.0, rect.size.y)


# Corners round each [rect, paint], a hair lower than the mark on what I'm pointing at, so that one shows where they meet.
func _show_tile_marks(marks: Array) -> void:
	while _sprinkle_marks.size() < marks.size():
		var one := MeshInstance3D.new()
		one.mesh = _mark.mesh
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		one.visible = false
		add_child(one)
		_sprinkle_marks.append(one)
	for i in marks.size():
		var rect: Rect2i = marks[i][0]
		var paint: Material = marks[i][1]
		var middle := Plot.middle(rect)
		var one := _sprinkle_marks[i]
		one.visible = true
		# A hair lower than the mark on what I'm pointing at, so that one shows where they meet.
		one.transform = Transform3D(Basis.from_scale(Vector3(rect.size.x, 1.0, rect.size.y)), Vector3(middle.x, -0.005, middle.y))
		if one.material_override != paint:
			one.material_override = paint


# For the corner marks, which stay one size however far the mark's stretched. See corners.gdshader.
static func corner_paint(color: Color) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = preload("res://view/corners.gdshader")
	out.set_shader_parameter("tint", color)
	return out


func _put_mark(rect: Rect2i, color: Color) -> void:
	var middle := Plot.middle(rect)
	_mark.visible = true
	_mark.position = Vector3(middle.x, 0.0, middle.y)
	_mark.rotation.y = 0.0
	_mark.scale = Vector3(rect.size.x, 1.0, rect.size.y)
	_mark_paint.set_shader_parameter("tint", color)


# Placing.

func _step_placing() -> void:
	if Parking.is_road(what) and (_lay_from != null or _was_pressed and Drafting.held_shape() != Drafting.PAINT):
		_step_laying()
		return
	_follow_pointer()
	_why = why_not()
	var is_plan := would_plan()
	_is_plan = is_plan
	if is_plan:
		_why = ""
		note = "Plan it for later"
	if in_build:
		note = Things.BUILDS[what].name if _why == "" else _why
	_show_ghost(is_plan)
	# What it would work with from there, so a bench isn't put out of reach of its storage, nor a till beside a friend's crates
	# by surprise.
	if not _to.is_empty():
		var reaches := _show_reach(_to)
		if _why == "" and reaches != "":
			note = "\n".join([note, reaches]) if note != "" else reaches
	if what in Water.SPRINKLERS:
		_mark_sprinkles(_to)
	if what in Pipes.TAKERS and _why == "" and not Pipes.has_water(Session.state, _to):
		note = "\n".join([note, Pipes.NOT_JOINED].filter(func(words: String) -> bool: return words != ""))
	if _was_pressed or _is_pressed and keeps_placing() and _cell != _last_placed:
		if _why == "":
			_last_placed = _cell
			if is_plan and _adds_jobs():
				worker.expect(Jobs.WANT, [Jobs.place_of(_to)], _folks.spot)
			Session.ask("want" if is_plan else "place", _to)
			if not keeps_placing() and not in_build:
				stop()
		elif _was_pressed:
			# In build mode, a click on a plan that's already there, or something half built, adds it to my jobs instead.
			var job := _existing_job() if _adds_jobs() else {}
			if job.is_empty():
				_say(_why)
			else:
				worker.add(job.kind, job.place, _folks.spot)


# Dragging out a road: marks on each tile, pale for what goes up now, dim for what's planned for later, red for what can't
# go, and all of it sent when the button comes up.
func _step_laying() -> void:
	_follow_pointer()
	_ghost.visible = false
	_why = ""
	if _lay_from == null:
		_lay_from = _cell
		_lay_area = Drafting.held_shape() == Drafting.AREA
		_lay_end = Vector2i(-99, -99)
	if _cell != _lay_end:
		_lay_end = _cell
		_lay_shown = _lay_out(_lay_from, _cell, _lay_area)
	note = _lay_shown.note
	_show_tile_marks(_lay_shown.marks)
	if _is_pressed and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return
	var cells: Array = _lay_shown.sends
	# In build mode it's all planned, and goes on my jobs.
	if _adds_jobs() and not cells.is_empty():
		worker.expect(Jobs.WANT, cells.map(func(cell: Vector2i) -> Dictionary: return Jobs.place_of({"what": what, "cell": cell, "turn": 0})), _folks.spot)
	for i in range(0, cells.size(), Carpentry.MOST_AT_ONCE):
		Session.ask("place_these", {"what": what, "cells": cells.slice(i, i + Carpentry.MOST_AT_ONCE), "plan": in_build})
	if cells.is_empty() and _lay_shown.why != "":
		_say(_lay_shown.why)
	_lay_from = null


const TOO_BIG := "Too big: %d tiles at most"


# What a drag of road from one tile to another would do, for _lay_shown.
func _lay_out(from: Vector2i, to: Vector2i, is_area: bool) -> Dictionary:
	var cells := Parking.laid(from, to, is_area)
	if cells.is_empty():
		return {"note": TOO_BIG % Parking.MOST_LAID, "marks": [], "sends": [], "ghosts": [], "why": ""}
	var shown := Homestead.lay_out(Session.state, what, cells, _folks.spots())
	var cost: Dictionary = Things.BUILDS[what].cost
	var item: String = cost.keys()[0]
	var can_pay: int = Homestead.has_of(Session.state, Session.me, _folks.spot, item) / int(cost[item])
	var far_paint: Material = _far_mark.material_override
	var paints := {}
	var planned := 0
	for cell: Vector2i in shown.fits:
		var is_now := not in_build and can_pay > 0 and Plot.far_from(_folks.spot, Rect2i(cell, Vector2i.ONE)) <= Homestead.BUILD_REACH
		paints[cell] = _tank_paint if is_now else far_paint
		if is_now:
			can_pay -= 1
		else:
			planned += 1
	for cell: Vector2i in shown.waits:
		paints[cell] = far_paint
		planned += 1
	var marks := []
	for cell in cells:
		marks.append([Rect2i(cell, Vector2i.ONE), paints.get(cell, _off_paint)])
	var sends: Array = shown.fits + shown.waits
	var lines: Array[String] = ["%d tiles of road, %s" % [sends.size(), Things.some(item, sends.size() * int(cost[item]))]]
	if planned > 0 and not in_build:
		lines.append("%d planned for later" % planned)
	if sends.size() < cells.size() and shown.why != "":
		lines.append(shown.why)
	var builds := sends.map(func(cell: Vector2i) -> Dictionary: return {"what": what, "cell": cell, "turn": 0})
	if sends.any(func(cell: Vector2i) -> bool: return cell.y < 0):
		var now := Parking.with_builds(Session.state, builds)
		lines.append(Parking.count_change(Session.state, now))
		lines.append(Parking.big_rig_words(Session.state, now))
	var ghosts := [] if in_build else builds.slice(0, shown.fits.size())
	return {"note": "\n".join(lines.filter(func(one: String) -> bool: return one != "")), "marks": marks, "sends": sends, "ghosts": ghosts, "why": shown.why}


# Where what I'm placing would go, under the pointer, as _to.
func _follow_pointer() -> void:
	if is_spinning:
		_spin(_screen.size.y)
	var size := Plot.size_of(what, turn)
	var ground := _ground(_spins_at if is_spinning else _pointer)
	_cell = Vector2i((ground - Vector2(size - Vector2i.ONE) / 2.0).floor())
	_to = _place_for(ground, _cell)
	_ride_top_under(_spins_at if is_spinning else _pointer)
	_go_on_wall(ground)


# The top or ledge under the pointer that what I've got could go on, from Tops.top_at, or {}. Never from the map, and
# never one I can't point at, under a roof or on a wall that's hidden.
func _top_under(pointer: Vector2) -> Dictionary:
	if not what in Tops.RIDERS:
		return {}
	var line: Array = line_of.call(pointer)
	var top := {} if line.is_empty() else Tops.top_at(Session.state, line[0], line[1], _houses.ledge_drop)
	if top.has("ledge"):
		return top if _houses.can_point_at_wall(top.ledge) else {}
	if top.has("on"):
		var at: Vector2 = top.at
		return top if _houses.can_point_at(Vector2i(at.floor())) else {}
	return top


# If there's a top under the pointer, _to goes on it, where the pointer is.
func _ride_top_under(pointer: Vector2) -> void:
	var top := _top_under(pointer)
	if top.is_empty():
		return
	var at: Vector2 = top.at
	# A bell on a ledge faces out, as the host will have it.
	_to = Dishes.faced(Session.state, Tops.riding(what, top.merged({"at": at.snappedf(0.05)}, true), turn * 90 + tilt))
	_cell = _to.cell


# A lamp for a wall goes on the wall under the pointer, on the side I can see, or the side that's in the room I'm in. Turned, it
# goes on the other side. Over the floor it goes on the nearest wall of that tile.
func _go_on_wall(ground: Vector2) -> void:
	if Hung.from(what) != "wall":
		return
	var state := Session.state
	var wall: Variant = piece_at_pointer(false, true)
	if wall != null and Hung.has_wall(state, wall):
		var sides := Edges.sides(wall)
		if _nearness(Vector2(sides[1])) > _nearness(Vector2(sides[0])):
			sides.reverse()
		if _houses.inside.has(sides[1]) and not _houses.inside.has(sides[0]):
			sides.reverse()
		_cell = sides[1 if _other_side else 0]
	else:
		_cell = Vector2i(ground.floor())
		var walls := Edges.around(_cell).filter(func(edge: Vector2i) -> bool: return Hung.has_wall(state, edge))
		wall = Edges.nearest(ground)
		if not walls.is_empty():
			wall = walls.reduce(func(best: Vector2i, edge: Vector2i) -> Vector2i:
				return edge if Edges.middle(edge).distance_to(ground) < Edges.middle(best).distance_to(ground) else best)
	_to = {"what": what, "cell": _cell, "turn": Hung.turn_to(_cell, wall)}


# Pale where it can go, red where it can't, with the sides it's used from.
func _show_ghost(is_plan := false) -> void:
	_ghost.visible = true
	_ghost.material_override = Houses.plan_paint() if is_plan else _ghost_paint
	_ghost.mesh = BuildLook.mesh(what, 0)
	_ghost.transform = BuildLook.standing_at(_to)
	_ghost.position.y = Tops.high_of(Session.state, _to, _houses.ledge_drop) + 0.04
	_ghost_paint.set_shader_parameter("tint", Color.WHITE if _why == "" else MARK_OFF)
	_ghost_paint.set_shader_parameter("amount", CAN if _why == "" else CANT)
	_put_mark_on(_to, MARK if _why == "" else MARK_OFF)
	_show_sides(_to)


# What I'm placing, for the map to draw flat: {build, is_ok, blocked}, or {} if there's nothing to show.
func ghost() -> Dictionary:
	if mode != PLACING or _to.is_empty() or not _ghost.visible:
		return {}
	return {"build": _to, "is_ok": _why == "", "blocked": _folks.blocked()}


func _show_sides(build: Dictionary) -> void:
	_sides.show_for(build, _around_moving() if moving != 0 else _folks.blocked())
	note = "\n".join([note, SideMarks.words(build, Session.state, moving)].filter(func(words): return words != ""))


# What's in the way once the thing I'm holding is out of it.
func _around_moving() -> Obstacles:
	var all := _folks.blocked()
	var out := Obstacles.new()
	out.edges = all.edges
	out.covered = all.covered
	out.grown = all.grown
	out.cells = all.cells.duplicate()
	for cell in Plot.cells(Plot.area(Session.state.builds[moving])):
		out.cells.erase(cell)
	return out


func why_not() -> String:
	# Not yet over anywhere it could go, as just after picking it.
	if _to.is_empty():
		return ""
	if _plans_from_afar():
		return _why_not_plan()
	var why := _why_not_there()
	if why == "" and not Homestead.can_afford(Session.state, Session.me, _folks.spot, what):
		# A plan never goes on a top.
		return Tops.real_only(what) if Tops.is_up(_to) else Homestead.NOT_ENOUGH
	return why


# Whether it fits where it'd go, from here, whatever it costs.
func _why_not_there() -> String:
	if Plot.far_from(_folks.spot, Plot.area(_to)) > Homestead.BUILD_REACH:
		return TOO_FAR_IN_BUILD if in_build else Homestead.TOO_FAR
	var why := Homestead.why_not_kept(Session.state, _to, _folks.spots())
	if why == Homestead.SOMEONE_THERE and Homestead.why_not_kept(Session.state, _to, [_folks.spot]) == why:
		return IM_THERE
	return why


# From the map, only whether a plan fits here. Anyone standing there, or a tree, can wait.
func _why_not_plan() -> String:
	var why := Homestead.why_not_kept(Session.state, _to, [])
	if not why in Carpentry.CAN_WAIT:
		return why
	return Homestead.NOT_CLEAR if Carpentry.is_wanted_in(Session.state, _to) else ""


# Whether a click here only plans it, because I don't have what it takes yet, or because it's from the map.
func would_plan() -> bool:
	if _to.is_empty():
		return false
	if _plans_from_afar():
		return _why_not_plan() == ""
	if Tops.is_up(_to):
		return false
	return (not Homestead.can_afford(Session.state, Session.me, _folks.spot, what) and Plot.far_from(_folks.spot, Plot.area(_to)) <= Homestead.BUILD_REACH
		and Homestead.why_not_kept(Session.state, _to, []) in Carpentry.CAN_WAIT and not Carpentry.is_wanted_in(Session.state, _to))


# In build mode it's only ever a plan, and my character then walks over and builds it. A radio or a bell can't be planned on
# a top, so it goes down from where my character stands, or it's too far.
func _plans_from_afar() -> bool:
	return in_build and not Tops.is_up(_to)


# Paths and fences go down one after another while the button's held.
func keeps_placing() -> bool:
	return Things.BUILDS[what].in in ["Ground", "Fences", "Parking"]


# Setting down.

# The build that what's in my hand is, so it goes down as it is, or "". Only while I'm not doing anything else, and never
# from the map.
func sets_down() -> String:
	if mode != "" or not Session.is_in():
		return ""
	var stack: Variant = in_hand()
	if stack == null:
		return ""
	var item: String = stack.item
	return build_of(item)


# The build that's made by setting this down, or "".
static func build_of(item: String) -> String:
	for one: String in Things.BUILDS:
		if Things.BUILDS[one].get("item", "") == item:
			return one
	return ""


# Whether its outline is following the pointer now.
func is_setting_down() -> bool:
	return sets_down() != "" and _ghost.visible


# It's made already, so it costs nothing and is never only a plan.
func why_not_set_down() -> String:
	return "" if _to.is_empty() else _why_not_there()


# Like placing, but a click sets down what's in my hand. Something to use, or a door, under the pointer is used instead, as
# it is with anything else in my hand.
func _step_setting_down(down: String, seconds: float) -> void:
	if what != down:
		what = down
		if not Things.can_go_anywhere(what):
			tilt = 0
	if _is_working_instead():
		_ghost.visible = false
		_to = {}
		_step_working(seconds)
		return
	_stop_working()
	_follow_pointer()
	_why = why_not_set_down()
	_show_ghost()
	cursor = "hand" + ("" if _why == "" else Cursors.OFF)
	if not _was_pressed:
		return
	if _why == "":
		Session.ask("set_down", _to.merged({"slot": slot}))
		# The button may still be down once my hands are empty, and that mustn't go on to build something.
		_is_pressed = false
	else:
		_say(_why)


# What I'd do with anything else in my hand comes first: something to use or a door under the pointer, something still going
# up or a plan, Space, or a swing that's already going.
func _is_working_instead() -> bool:
	if _swing > 0.0 or Input.is_action_pressed("use_ahead") and _folks.keys.are_free() or _door_at_pointer() != null or _is_on_unbuilt():
		return true
	var use := _build_at_pointer(_can_use_held)
	if use == 0:
		return false
	# A top it could go on is where it goes, before sitting at the table, opening the crate or serving at the counter. Not
	# if what's used is nearer, as a radio already on the top is.
	var top := _top_under(_pointer)
	if not top.is_empty() and (top.get("on", 0) == use or not _is_before(use, top)):
		return false
	return _wall_in_front(Plot.area(Session.state.builds[use]), true, Session.state.builds[use]) == null


# Whether the line from the camera through the pointer meets this build before the top.
func _is_before(id: int, top: Dictionary) -> bool:
	var line: Array = line_of.call(_pointer)
	var met: Variant = _met_along(_pointer)
	if line.is_empty() or met == null:
		return false
	var on_top := Tops.meets(line[0], line[1], Tops.high_of(Session.state, top, _houses.ledge_drop))
	if on_top.is_empty():
		return false
	var far: float = on_top[1]
	return (met as Array).any(func(one: Array) -> bool: return one[0] == id and one[1] < far)


func _stop_setting_down() -> void:
	if mode == "" and what != "":
		what = ""
		_to = {}
		_ghost.visible = false


# Moving.

static func _name_of(build: Dictionary) -> String:
	return Things.some(build.slots[0].item, build.slots[0].count) if Things.is_pile(build.what) else Things.BUILDS[build.what].name


# Planning where one build goes, by its ghost: dragged in build mode, letting go plans its move there, or does
# nothing back where it is. Taken hold of otherwise, a click plans it.
func _step_moving() -> void:
	if not Session.state.builds.has(moving):
		stop()
		_say(Homestead.GONE)
		return
	var build: Dictionary = Session.state.builds[moving]
	if is_spinning:
		_spin(_screen.size.y)
	var at := _ground(_spins_at if is_spinning else _pointer) + _held_by
	_cell = Vector2i(at.round())
	_to = _place_for(at, _cell)
	_ride_top_under(_spins_at if is_spinning else _pointer)
	_go_on_wall(_ground(_spins_at if is_spinning else _pointer))
	_why = why_not_put()
	_ghost.visible = true
	_ghost.material_override = _ghost_paint
	_ghost.mesh = BuildLook.mesh_of(build) if not Things.is_pile(what) else BuildLook.contents(what, build.slots)
	_ghost.transform = BuildLook.standing_at(_to)
	_ghost.position.y = Tops.high_of(Session.state, _to, _houses.ledge_drop) + 0.04
	_ghost_paint.set_shader_parameter("tint", Color.WHITE if _why == "" else MARK_OFF)
	_ghost_paint.set_shader_parameter("amount", CAN if _why == "" else CANT)
	_put_mark_on(_to, MARK if _why == "" else MARK_OFF)
	var reaches := _show_reach(build.merged(_to, true), moving) if not _to.is_empty() else ""
	note = "\n".join([_why, Shifting.zone_note(Session.state, _planned_move()), SWINGS % _shift_work if _why == "" else "", reaches if _why == "" else ""].filter(func(words): return words != ""))
	_show_sides(build.merged(_to, true))
	var has_dropped := false
	if _is_dragging and not _is_pressed:
		_is_dragging = false
		if Homestead.same_place(_to, build) or _pointer.distance_to(_took_hold_at) <= DRAGS_FROM:
			stop()
			return
		has_dropped = true
	if not _was_pressed and not has_dropped:
		return
	if _why == "":
		_ask_to_plan(_planned_move())
		stop()
		return
	_say(_why)
	if has_dropped:
		stop()


# The move of the build I've taken hold of to where its ghost is, as plan_move takes it.
func _planned_move() -> Dictionary:
	var to := {}
	for field in ["cell", "turn", "at", "angle", "on", "ledge"]:
		if _to.has(field):
			to[field] = _to[field]
	return {"ids": [moving], "ats": [], "to": to}


# While placing a road or a car space: {"ghosts": the builds being placed, "moving": the one being moved or 0}, for the
# car park's preview map. {} otherwise.
func car_park_preview() -> Dictionary:
	if not Parking.is_car_park(what):
		return {}
	if mode == PLACING and _lay_from != null:
		return {"ghosts": _lay_shown.get("ghosts", []), "moving": 0}
	if _to.is_empty() or _why != "" or not _ghost.visible:
		return {}
	if mode == PLACING and not _is_plan:
		return {"ghosts": [_to], "moving": 0}
	if mode == MOVING:
		return {"ghosts": [_to], "moving": moving}
	return {}


# Why the build I've taken hold of can't be planned to go where its ghost is, or "", as the host will say. Planned from
# anywhere, as plans are.
func why_not_put() -> String:
	var move := _planned_move()
	var why := _why_not_plan_move(move)
	# Anyone standing where it lands only holds it up once the work's done.
	return why if why != "" else Shifting.why_not_land(Session.state, Session.me, move, [])


# Drawing.

func _step_drawing() -> void:
	# The button may have come up over the hotbar, where I'd never hear of it.
	var is_down := _is_pressed and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	# On the map a door goes in the nearest wall, because walls there are only lines.
	var on: Variant = piece_at_pointer(false, true, false, true) if what == "door" else null
	drafting.adds_jobs = _expect_pieces if _adds_jobs() else Callable()
	drafting.draw(what, _ground(_pointer), on, _was_pressed, is_down)
	note = drafting.note


# Strings of lights.

# The posts and walls within reach that a string could hang from, or within within.
func hooks_in_reach(within := Homestead.BUILD_REACH) -> Array:
	var state := Session.state
	var out := []
	for id in state.builds:
		if state.builds[id].what == Strings.POST and Strings.is_hook(state, id) and Plot.middle_of(state.builds[id]).distance_to(_folks.spot) <= within:
			out.append(id)
	for edge in state.walls:
		if Edges.middle(edge).distance_to(_folks.spot) <= within:
			out.append(edge)
	return out


func _is_in_reach(hook: Variant) -> bool:
	var spot := hook_spot(Session.state, hook)
	return Vector2(spot.x, spot.z).distance_to(_folks.spot) <= Homestead.BUILD_REACH


static func hook_spot(state: Dictionary, hook: Variant) -> Vector3:
	var flat: Vector2 = Plot.middle_of(state.builds[hook]) if typeof(hook) == TYPE_INT else Edges.middle(hook)
	return Vector3(flat.x, Strings.HOOK_HIGH, flat.y)


# Of the hooks in reach, the one nearest the pointer on screen: a post by its top, a wall by where a string would hook on.
# null if none is near enough.
func hook_at_pointer() -> Variant:
	var best: Variant = null
	var nearest := maxf(HOOK_GRACE * _screen.unit(), LEAST_GRACE)
	for hook in hooks_in_reach(SEES_HOOKS_WITHIN):
		var spot := hook_spot(Session.state, hook)
		var far := _screen.on_screen(spot).distance_to(_pointer)
		# A wall that's dropped out of the way counts from what's left of it as well, as its hook's up in empty air.
		if hook is Vector2i and _houses.is_clear(hook):
			far = minf(far, _screen.on_screen(Vector3(spot.x, PieceLook.LOW, spot.z)).distance_to(_pointer))
		if far < nearest:
			best = hook
			nearest = far
	return best


# The string under the pointer, or 0. Near either end a post under the pointer wins, so the middle third of a string is
# where it's picked when a post is there too.
func string_at_pointer() -> int:
	var state := Session.state
	var best := 0
	var along := 0.0
	var nearest := maxf(STRING_GRACE * _screen.unit(), LEAST_GRACE)
	for id: int in state.get("strings", {}):
		var string: Dictionary = state.strings[id]
		if not Strings.is_hook(state, string.from) or not Strings.is_hook(state, string.to):
			continue
		var bulbs := Strings.bulbs(state, string)
		for i in bulbs.size() - 1:
			var a := _screen.on_screen(bulbs[i])
			var b := _screen.on_screen(bulbs[i + 1])
			var point := Geometry2D.get_closest_point_to_segment(_pointer, a, b)
			var far := point.distance_to(_pointer)
			if far < nearest:
				best = id
				nearest = far
				along = (i + (point.distance_to(a) / maxf(a.distance_to(b), 0.001))) / (bulbs.size() - 1)
	if best == 0:
		return 0
	# Anything else standing under the pointer, a table under a canopy say, wins. One of its own posts only wins near that
	# end. What's on the ground, a path, a deck or a parking bay, never does: strings over paths are the usual thing.
	var under := _build_at_pointer(func(build): return not Things.BUILDS[build.what].in in ["Ground", "Parking"])
	if under == 0:
		return best
	var string: Dictionary = state.strings[best]
	var is_its_post := Strings.is_same(string.from, under) or Strings.is_same(string.to, under)
	return best if is_its_post and along >= 1.0 / 3.0 and along <= 2.0 / 3.0 else 0


func _step_hanging() -> void:
	var state := Session.state
	if _hang_from != null and not Strings.is_hook(state, _hang_from):
		_hang_from = null
	var picked: Variant = hook_at_pointer()
	var marked := 0
	# A full post's ring is the colour of a no.
	for hook in hooks_in_reach():
		if typeof(hook) == TYPE_INT and not Strings.is_same(hook, picked):
			_show_hook_mark(marked, hook_spot(state, hook), MARK_OFF if Strings.on_hook(state, hook).size() >= Strings.MOST_ON_HOOK else MARK_FAR, -1)
			marked += 1
	if picked != null:
		var is_full := Strings.on_hook(state, picked).size() >= Strings.MOST_ON_HOOK
		_show_hook_mark(marked, hook_spot(state, picked), MARK if _is_in_reach(picked) and not is_full else MARK_OFF, Strings.on_hook(state, picked).size())
		if _hang_from == null and not _is_in_reach(picked):
			note = Homestead.TOO_FAR
	var why := ""
	if _hang_from != null:
		var to: Variant = picked if picked != null and not Strings.is_same(picked, _hang_from) else null
		if to != null:
			why = Strings.why_not(state, what, _hang_from, to)
			if why == "" and not _is_in_reach(to):
				why = Homestead.TOO_FAR
			if why == "" and not Homestead.can_afford(state, Session.me, _folks.spot, what):
				why = Carpentry.still_needs(Things.BUILDS[what].cost, has_of)
			var ends := Strings.ends_of(state, {"from": _hang_from, "to": to})
			_show_string_ghost(ends[0], ends[1], MARK if why == "" else MARK_OFF)
		else:
			var ground := _ground(_pointer)
			var from := Strings.flat_of(state, _hang_from, ground)
			_show_string_ghost(Vector3(from.x, Strings.HOOK_HIGH, from.y), Vector3(ground.x, 0.0, ground.y), MARK_FAR)
		note = why
	if not _was_pressed:
		return
	if picked == null:
		_say(HOOK_HINT)
		return
	if _hang_from == null:
		if not _is_in_reach(picked):
			_say(Homestead.TOO_FAR)
		elif Strings.on_hook(state, picked).size() >= Strings.MOST_ON_HOOK:
			_say(Strings.POST_FULL if typeof(picked) == TYPE_INT else Strings.WALL_FULL)
		else:
			_hang_from = picked
	elif not Strings.is_same(picked, _hang_from):
		if why != "":
			_say(why)
		else:
			Session.ask("hang", {"what": what, "from": _hang_from, "to": picked})
			if not holds_start.call():
				_hang_from = picked


func _hide_hanging() -> void:
	_string_ghost.visible = false
	for one in _hook_marks:
		one.visible = false


# A ring round a hook, and under the one I'm pointing at, a dot for each of the strings it can hold, filled for those it does.
func _show_hook_mark(index: int, at: Vector3, color: Color, holds: int) -> void:
	while _hook_marks.size() <= index:
		var one := MeshInstance3D.new()
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(one)
		_hook_marks.append(one)
	var mark := _hook_marks[index]
	mark.mesh = Blocks.keep("hook mark %d" % holds, _hook_mark_shape.bind(holds))
	mark.material_override = _mark_paint_of(color)
	mark.position = at
	mark.visible = true


static func _hook_mark_shape(holds: int) -> ArrayMesh:
	var blocks := Blocks.new()
	for side in [-1.0, 1.0]:
		blocks.box(Vector3(side * 0.13, 0.12, 0.0), Vector3(0.03, 0.03, 0.29), Color.WHITE)
		blocks.box(Vector3(0.0, 0.12, side * 0.13), Vector3(0.29, 0.03, 0.03), Color.WHITE)
	if holds >= 0:
		for i in Strings.MOST_ON_HOOK:
			var dot := Color.WHITE if i < holds else Color(0.35, 0.33, 0.3)
			blocks.box(Vector3(-0.15 + i * 0.1, 0.24, 0.0), Vector3(0.05, 0.05, 0.05), dot)
	return blocks.mesh(null)


func _mark_paint_of(color: Color) -> StandardMaterial3D:
	if not _mark_paints.has(color):
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.vertex_color_use_as_albedo = true
		paint.albedo_color = color
		paint.no_depth_test = true
		paint.render_priority = 5
		_mark_paints[color] = paint
	return _mark_paints[color]


# A thin line from one end to the other, sagging as a string of that length would.
func _show_string_ghost(a: Vector3, b: Vector3, color: Color) -> void:
	_string_ghost.visible = true
	_string_ghost.material_override = _mark_paint_of(color)
	if _string_ghost_was == [a, b]:
		return
	_string_ghost_was = [a, b]
	var dips := Strings.sag(Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))) if a.y == b.y else 0.0
	var blocks := Blocks.new()
	var points := []
	for i in STRING_GHOST_PIECES + 1:
		var u := i / float(STRING_GHOST_PIECES)
		points.append(a.lerp(b, u) + Vector3.DOWN * dips * 4.0 * u * (1.0 - u))
	for i in STRING_GHOST_PIECES:
		var along: Vector3 = points[i + 1] - points[i]
		if along.length() < 0.001:
			continue
		var x := along.normalized()
		var side := x.cross(Vector3.UP if absf(x.y) < 0.99 else Vector3.RIGHT).normalized()
		blocks.box((points[i] + points[i + 1]) / 2.0, Vector3(along.length() + STRING_GHOST_THICK, STRING_GHOST_THICK, STRING_GHOST_THICK), Color.WHITE, Basis(x, side.cross(x), side))
	_string_ghost.mesh = blocks.mesh(null)


func _expect_pieces(new: Array, held: Array) -> void:
	worker.expect(Jobs.PIECE, new.map(func(at): return {"at": at}), _folks.spot, held)


func _build_at_pointer(is_wanted: Callable, among: Dictionary = Session.state.builds) -> int:
	if is_same(among, Session.state.builds):
		var seen := _build_seen_at_pointer(is_wanted)
		if seen >= 0:
			return seen
	var ground := _ground(_pointer)
	var cell := Vector2i(ground.floor())
	var best := 0
	var nearest := POINTS_WITHIN
	for id in among:
		if not is_wanted.call(among[id]) or not _can_point_at(among[id]):
			continue
		var is_on: bool = Plot.box_of(among[id]).far_from(ground) < ROUND_IT / 2.0 if among[id].has("at") else Plot.area(among[id]).has_point(cell)
		# A bay on the strip is drawn nearer the road than its cells.
		if Parking.is_bay(among[id].what):
			is_on = Parking.drawn_rect(among[id]).has_point(ground)
		var off := 0.3 if is_on else _off_pointer(Plot.middle_of(among[id]), BUILD_HEIGHT if Things.is_solid_build(among[id].what) else 0.1)
		# What's on a path comes before the path.
		if Things.lies_flat(among[id].what):
			off += UNDER_THINGS
		# What's on a table comes before the table.
		if Tops.is_up(among[id]):
			off -= UNDER_THINGS
		# A lamp that hangs is where it's drawn, or anywhere on its tile if there's nothing else there.
		if Hung.is_hung(among[id].what):
			off = minf(_off_pointer(Hung.spot_of(among[id]), HUNG_HEIGHT), POINTS_WITHIN - 0.01 if is_on else INF)
		if off < nearest:
			nearest = off
			best = id
	return best


# The build drawn under the pointer: the first the line from the camera meets, so a tile beside something is never mistaken
# for it, and what's in front stands in the way of what's behind. Paths only if nothing standing is met. Missing
# everything, a few pixels' grace, then whatever stands on the ground there. 0 if there's nothing, or -1 with no view.
func _build_seen_at_pointer(is_wanted: Callable) -> int:
	var seen := _build_on_line(is_wanted, _pointer)
	# Something unwanted in the way is still in the way.
	if seen != 0 or _met_along(_pointer).any(func(one: Array) -> bool: return not _is_lamp_overhead(one[0])):
		return seen
	var grace := maxf(PICTURE_GRACE * _screen.unit(), LEAST_GRACE)
	for nudge in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		seen = _build_on_line(is_wanted, _pointer + nudge * grace)
		if seen != 0:
			return seen
	var cell := Vector2i(_ground(_pointer).floor())
	var best := [0, 0]
	for id in stands_on.call(cell):
		var build: Dictionary = Session.state.builds.get(id, {})
		if not build.is_empty() and not Hung.is_hung(build.what) and is_wanted.call(build) and _houses.can_point_at(cell):
			best[1 if Things.lies_flat(build.what) else 0] = id
	return best[0] if best[0] != 0 else best[1]


# A lamp that hangs is only in the way of the pointer when it's what's wanted.
func _is_lamp_overhead(id: int) -> bool:
	return Session.state.builds.has(id) and Hung.is_hung(Session.state.builds[id].what)


func _build_on_line(is_wanted: Callable, pointer: Vector2) -> int:
	var met: Variant = _met_along(pointer)
	if met == null:
		return -1
	# Whatever's standing nearest is all that can be meant; behind it can't be seen.
	var standing := [0, INF]
	var path := [0, INF]
	for one: Array in met:
		var build: Dictionary = Session.state.builds.get(one[0], {})
		if build.is_empty() or Hung.is_hung(build.what) and not is_wanted.call(build):
			continue
		if one[2] == 0:
			if one[1] < standing[1]:
				standing = [one[0], one[1]]
		elif one[1] < path[1] and is_wanted.call(build):
			path = [one[0], one[1]]
	if standing[0] != 0:
		return standing[0] if is_wanted.call(Session.state.builds[standing[0]]) else 0
	# Only a path's met: what stands on the tile under the pointer comes first, as from above its top is smaller than its tile.
	if path[0] != 0:
		for id in stands_on.call(Vector2i(_ground(pointer).floor())):
			var build: Dictionary = Session.state.builds.get(id, {})
			if not build.is_empty() and not Things.lies_flat(build.what) and not Hung.is_hung(build.what) and is_wanted.call(build) and _can_point_at(build):
				return id
	return path[0]


# Every build the line from the camera through here meets, as [id, how far, 1 if it's a path], or null with no view.
# Worked out once a frame for each place, because it's asked for several times.
func _met_along(pointer: Vector2) -> Variant:
	if _hits_frame != Engine.get_process_frames():
		_hits_frame = Engine.get_process_frames()
		_hits.clear()
	if _hits.has(pointer):
		return _hits[pointer]
	var line: Array = line_of.call(pointer)
	if line.is_empty():
		return null
	var met := []
	for one: Array in meets.call(line[0], line[1]):
		var build: Dictionary = Session.state.builds.get(one[0], {})
		if not build.is_empty() and _can_point_at(build):
			met.append([one[0], one[1], 1 if Things.lies_flat(build.what) else 0])
	_hits[pointer] = met
	return met


# Whether it's where I can see to point at it. A radio on a window's ledge is in the wall.
func _can_point_at(build: Dictionary) -> bool:
	if build.has("ledge"):
		return _houses.can_point_at_wall(build.ledge)
	return _houses.can_point_at(Vector2i(Plot.middle_of(build).floor()))


# Not the same thing over and over while the button's held.
func _say(text: String) -> void:
	if not _quiet_for.has(text):
		_quiet_for[text] = TOO_FAR_SECONDS
		said.emit(text)


# Why something I asked for wasn't done. A move I asked for that's planned lets go of what was picked out for it.
func hear_answer(why: String, action := "") -> void:
	if action == "plan_move" and why == "":
		_planned_it()
	if why != "":
		_just_hit.clear()
	if why == Farming.DEAD:
		why = dead_words()
	if why != "" and why != Homestead.NONSENSE:
		_say(why)
