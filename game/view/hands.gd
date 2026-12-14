class_name Hands
extends Node3D

# What I do: swinging tools, hammering, placing things, taking them down, and using what's close by. Its children mark
# what that would be, in the world.

# Something I should know, in a few words.
signal said(text: String)
signal opened(id: int)

const PLACING := "placing"
const TAKING_DOWN := "taking down"
# How near the pointer has to be to something to mean it, in units of the map.
const POINTS_WITHIN := 0.55
const RIGHT_ON := 0.3
# How far the scythe reaches either side of what it's aimed at.
const SWEEPS_WITHIN := 1.6
const HITS_AT := 0.45
# How much paler, or redder, what I'm placing is.
const CAN := 0.06
const CANT := 0.75
const MARK := Color("fff3c4")
const MARK_OFF := Color("ff8a75")
# How high each thing stands, for pointing at it.
const HEIGHTS := {"gum": 3.6, "wattle": 1.9, "boulder": 0.9, "bush": 0.7, "sapling": 0.8}
const BUILD_HEIGHT := 0.9
const TOO_FAR_SECONDS := 1.5
const CLOSER := "Walk a bit closer."
const IM_THERE := "You're standing there."
const LEAVE_BE_SECONDS := 0.5

# Which slot of the hotbar is in my hand, unless the hammer is.
var slot := 0
var has_hammer_out := false
var mode := ""
# While placing.
var what := ""
var turn := 0
# The wild cell or the build I'd hit now: {"cell"} or {"id"}, or {}.
var target := {}

var _folks: Folks
var _screen: PixelScreen
var _wild: WildLand
var _pointer := Vector2.ZERO
var _is_pressed := false
var _was_pressed := false
var _swing := 0.0
var _has_hit := false
var _cell := Vector2i.ZERO
var _why := ""
var _last_placed := Vector2i(-99, -99)
var _quiet_for := {}
# Cells I've just finished off, that the host hasn't told me about yet: {cell: seconds to leave them be}.
var _just_hit := {}
var _ghost := MeshInstance3D.new()
var _mark := MeshInstance3D.new()
# Drawn around the plant or rock I'd hit.
var _edge := MeshInstance3D.new()
var _ghost_paint := ShaderMaterial.new()
var _mark_paint := StandardMaterial3D.new()


func _init(folks: Folks, screen: PixelScreen, wild: WildLand) -> void:
	_folks = folks
	_wild = wild
	_screen = screen
	_ghost_paint.shader = preload("res://view/ghost.gdshader")
	_mark_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var corners := Blocks.new()
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			corners.box(Vector3(x * 0.42, 0.07, z * 0.5), Vector3(0.24, 0.03, 0.08), Color.WHITE)
			corners.box(Vector3(x * 0.5, 0.07, z * 0.42), Vector3(0.08, 0.03, 0.24), Color.WHITE)
	_mark.mesh = corners.mesh()
	_mark.material_override = _mark_paint
	_ghost.material_override = _ghost_paint
	_edge.material_override = ShaderMaterial.new()
	_edge.material_override.shader = preload("res://view/picked.gdshader")
	for part in [_ghost, _mark, _edge]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.visible = false
		add_child(part)


# For FirstLook: everything I ever draw over the land, all at once.
func show_paints(are_shown: bool) -> void:
	_ghost.mesh = BuildLook.mesh("crate") if are_shown else null
	_edge.mesh = WildLook.mesh("gum", 0) if are_shown else null
	for part in [_ghost, _mark, _edge]:
		part.position = Vector3(_folks.spot.x, 0.0, _folks.spot.y) if are_shown else Vector3.ZERO
		part.visible = are_shown


func reset() -> void:
	slot = 0
	has_hammer_out = false
	stop()


# Puts away whatever I was placing.
func stop() -> void:
	mode = ""
	what = ""
	_is_pressed = false
	_ghost.visible = false


func start_placing(build: String) -> void:
	stop()
	mode = PLACING
	what = build
	_last_placed = Vector2i(-99, -99)


func start_taking_down() -> void:
	stop()
	mode = TAKING_DOWN


func pick_slot(number: int) -> void:
	slot = posmod(number, Things.BAR)
	has_hammer_out = false
	stop()


func pick_hammer() -> void:
	stop()
	has_hammer_out = Session.state.people[Session.me].get("has_hammer", false)


func turn_it() -> void:
	turn = posmod(turn + 1, 4)


# The left button went down or up, anywhere that isn't a panel.
func press(is_down: bool) -> void:
	_is_pressed = is_down
	_was_pressed = _was_pressed or is_down


# The button came up somewhere that nobody told me about.
func let_go() -> void:
	_is_pressed = false
	_was_pressed = false


# The thing I'd use from here, or 0: storage, a painted sign or a bed, whichever is closest.
func usable() -> int:
	var best := 0
	var nearest := Homestead.REACH
	var ahead := _folks.spot + Vector2.from_angle(_folks.facing) * 0.6
	for id in Session.state.builds:
		var build: Dictionary = Session.state.builds[id]
		if can_use(build) and Plot.far_from(_folks.spot, Plot.area(build)) < Homestead.REACH and Plot.far_from(ahead, Plot.area(build)) < nearest:
			best = id
			nearest = Plot.far_from(ahead, Plot.area(build))
	return best


static func can_use(build: Dictionary) -> bool:
	return build.left <= 0 and (build.has("slots") or build.has("sells") or Things.BUILDS[build.what].get("makes", false) or Things.BUILDS[build.what].get("is_bed", false))


# Once a frame. pointer is where the mouse is in the window, and is_free is false while a panel or a box has it.
func step(seconds: float, pointer: Vector2, is_free: bool) -> void:
	for text in _quiet_for.keys():
		_quiet_for[text] -= seconds
		if _quiet_for[text] <= 0.0:
			_quiet_for.erase(text)
	for cell in _just_hit.keys():
		_just_hit[cell] -= seconds
		if _just_hit[cell] <= 0.0:
			_just_hit.erase(cell)
	var bar := Session.my_bar()
	has_hammer_out = has_hammer_out and Session.state.people[Session.me].get("has_hammer", false)
	var in_hand: Variant = {"item": Things.HAMMER, "count": 1} if has_hammer_out else bar[slot]
	_folks.held = "" if in_hand == null else in_hand.item
	_folks.held_count = 1 if in_hand == null else in_hand.count
	_pointer = pointer
	_mark.visible = false
	_edge.visible = false
	if not is_free or _folks.is_asleep():
		_is_pressed = false
		_was_pressed = false
		_ghost.visible = false
		_stop_working()
		return
	match mode:
		PLACING:
			_stop_working()
			_step_placing()
		TAKING_DOWN:
			_stop_working()
			_step_taking_down()
		_:
			_step_working(seconds)
	_was_pressed = false


# Working.

func _stop_working() -> void:
	_folks.work = ""
	_swing = 0.0
	target = {}


func _step_working(seconds: float) -> void:
	var tool: String = _folks.held if Things.is_a_tool(_folks.held) else ""
	var by_keys := Input.is_physical_key_pressed(KEY_SPACE) and _folks.keys.are_free()
	var aim := _folks.spot + Vector2.from_angle(_folks.facing) * 1.2 if by_keys and not _is_pressed else _screen.on_ground(_pointer)
	if _swing <= 0.0:
		target = _pick(aim, tool, by_keys and not _is_pressed)
	if _was_pressed and _use_at_pointer():
		_stop_working()
		return
	_show_mark()
	if _was_pressed and target.is_empty():
		_explain(aim)
	var wants := (_is_pressed or by_keys) and not target.is_empty()
	if _swing <= 0.0 and wants:
		_swing = 1.0
		_has_hit = false
		_folks.work = "hammer" if target.has("id") else tool
	if _swing <= 0.0:
		_folks.work = ""
		return
	_folks.pace = Homestead.swing_seconds(Session.state.people[Session.me], Session.state.hour)
	_folks.look_towards(_middle_of(target), seconds)
	_swing -= seconds / _folks.pace
	if not _has_hit and _swing <= 1.0 - HITS_AT:
		_has_hit = true
		if target.has("id"):
			Session.ask("hammer", {"id": target.id})
		else:
			var cells := _swept(target.cell, tool)
			for cell in cells:
				if Session.state.wild.has(cell) and Session.state.dents.get(cell, 0) + 1 >= Things.WILD[Session.state.wild[cell]].hits:
					_just_hit[cell] = LEAVE_BE_SECONDS
			Session.ask("swing", {"slot": slot, "cells": cells})
	if _swing <= 0.0 and not wants:
		_folks.work = ""


# What I'd hit: the thing under the pointer if it's in reach, or else whatever's nearest that way.
func _pick(aim: Vector2, tool: String, only_ahead: bool) -> Dictionary:
	var me := _folks.spot
	var ahead := me + (aim - me).limit_length(Homestead.REACH)
	var best := {}
	var best_score := INF
	for id in Session.state.builds:
		var build: Dictionary = Session.state.builds[id]
		if build.left > 0 and Plot.far_from(me, Plot.area(build)) <= Homestead.REACH:
			var score := _score(Plot.middle(Plot.area(build)), BUILD_HEIGHT, ahead, only_ahead)
			if score < best_score:
				best_score = score
				best = {"id": id}
	if tool == "":
		return best
	for cell in Plot.cells(Rect2i(Vector2i(me.floor()), Vector2i.ONE).grow(ceili(Homestead.REACH))):
		if _can_hit(cell, tool) and Plot.far_from(me, Rect2i(cell, Vector2i.ONE)) <= Homestead.REACH:
			var score := _score(Vector2(cell) + Vector2.ONE * 0.5, HEIGHTS.get(Session.state.wild[cell], 0.4), ahead, only_ahead)
			if score < best_score:
				best_score = score
				best = {"cell": cell}
	return best


func _can_hit(cell: Vector2i, tool: String) -> bool:
	return Session.state.wild.has(cell) and not _just_hit.has(cell) and tool in Things.WILD[Session.state.wild[cell]].tools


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


# Only the scythe takes more than one at a time, nearest to the aim first.
func _swept(cell: Vector2i, tool: String) -> Array:
	var out := [cell]
	if tool != Things.SCYTHE:
		return out
	var around := Plot.cells(Rect2i(cell, Vector2i.ONE).grow(1)).filter(func(one):
		return (one != cell and _can_hit(one, tool)
			and Vector2(one - cell).length() < SWEEPS_WITHIN and Plot.far_from(_folks.spot, Rect2i(one, Vector2i.ONE)) <= Homestead.REACH))
	around.sort_custom(func(a, b): return (a - cell).length_squared() < (b - cell).length_squared())
	return out + around.slice(0, Homestead.SWEEP - 1)


func _middle_of(one: Dictionary) -> Vector2:
	if one.has("id"):
		return Plot.middle(Plot.area(Session.state.builds[one.id])) if Session.state.builds.has(one.id) else _folks.spot
	return Vector2(one.cell) + Vector2.ONE * 0.5


# Opens what's right under the pointer, if it's something to use. True if there was something. A tree I can hit that stands
# in front of it comes first, and so does anything I can hit if the build's too far away.
func _use_at_pointer() -> bool:
	var id := _build_at_pointer(func(build): return can_use(build))
	if id == 0:
		return false
	var area := Plot.area(Session.state.builds[id])
	if target.has("cell") and Session.state.wild.has(target.cell):
		var middle := _middle_of(target)
		var off := _off_pointer(middle, HEIGHTS.get(Session.state.wild[target.cell], 0.4))
		var is_in_front := _nearness(middle) > _nearness(Plot.middle(area))
		if off < POINTS_WITHIN and (is_in_front and off < RIGHT_ON or Plot.far_from(_folks.spot, area) > Homestead.REACH):
			return false
	_is_pressed = false
	if Plot.far_from(_folks.spot, Plot.area(Session.state.builds[id])) <= Homestead.REACH:
		opened.emit(id)
	else:
		_say(CLOSER)
	return true


# Puts what's in my hand into the storage under the pointer, if there is one.
func put_in_at_pointer() -> void:
	var id := _build_at_pointer(func(build): return build.has("slots") and build.left <= 0)
	if id == 0:
		return
	if Plot.far_from(_folks.spot, Plot.area(Session.state.builds[id])) > Homestead.REACH:
		_say(CLOSER)
	elif has_hammer_out or Session.my_bar()[slot] == null:
		_say(Homestead.NOTHING_TO_STORE)
	else:
		Session.ask("store", {"id": id, "slot": slot, "many": Clicks.of_stack(Session.my_bar()[slot].count, false)})


# Higher for what's closer to the camera, which looks from low y and high x.
static func _nearness(at: Vector2) -> float:
	return at.x - at.y


# Clicked on nothing I can hit. If there's something there, say what it needs.
func _explain(aim: Vector2) -> void:
	var best: Variant = null
	var nearest := POINTS_WITHIN
	for cell in Plot.cells(Rect2i(Vector2i(aim.floor()), Vector2i.ONE).grow(4)):
		if Session.state.wild.has(cell):
			var off := _off_pointer(Vector2(cell) + Vector2.ONE * 0.5, HEIGHTS.get(Session.state.wild[cell], 0.4))
			if off < nearest:
				nearest = off
				best = cell
	if best == null:
		return
	var kind: Dictionary = Things.WILD[Session.state.wild[best]]
	if Plot.far_from(_folks.spot, Rect2i(best, Vector2i.ONE)) > Homestead.REACH:
		_say(CLOSER)
	else:
		_say("%s: use the %s." % [kind.name, Things.ITEMS[kind.tools[0]].name.to_lower()])


func _show_mark() -> void:
	if target.is_empty():
		return
	var drawn := _wild.drawn_at(target.cell) if target.has("cell") else {}
	if not drawn.is_empty():
		_edge.visible = true
		_edge.mesh = drawn.mesh
		_edge.transform = drawn.stands
		# Only trees go thin. Nothing else has a height to speak of.
		var thins: Dictionary = WildLook.THINS.get(Session.state.wild.get(target.cell, ""), {})
		_edge.material_override.set_shader_parameter("me", Vector3(_folks.spot.x, 0.7, _folks.spot.y) if not thins.is_empty() else Vector3.DOWN * 1000.0)
		for field in thins:
			_edge.material_override.set_shader_parameter(field, thins[field])
		return
	var rect := Plot.area(Session.state.builds[target.id]) if target.has("id") and Session.state.builds.has(target.id) else Rect2i(target.get("cell", Vector2i.ZERO), Vector2i.ONE)
	_put_mark(rect, MARK)


func _put_mark(rect: Rect2i, color: Color) -> void:
	var middle := Plot.middle(rect)
	_mark.visible = true
	_mark.position = Vector3(middle.x, 0.0, middle.y)
	_mark.scale = Vector3(rect.size.x, 1.0, rect.size.y)
	_mark_paint.albedo_color = color


# Placing.

func _step_placing() -> void:
	var size := Plot.size_of(what, turn)
	var ground := _screen.on_ground(_pointer)
	_cell = Vector2i((ground - Vector2(size - Vector2i.ONE) / 2.0).floor())
	_why = why_not()
	_ghost.visible = true
	_ghost.mesh = BuildLook.mesh(what, 0)
	_ghost.transform = BuildLook.standing(what, _cell, turn)
	_ghost.position.y = 0.04
	_ghost_paint.set_shader_parameter("tint", Color.WHITE if _why == "" else MARK_OFF)
	_ghost_paint.set_shader_parameter("amount", CAN if _why == "" else CANT)
	_put_mark(Rect2i(_cell, size), MARK if _why == "" else MARK_OFF)
	if _was_pressed or _is_pressed and keeps_placing() and _cell != _last_placed:
		if _why == "":
			_last_placed = _cell
			Session.ask("place", {"what": what, "cell": _cell, "turn": turn})
			if not keeps_placing():
				stop()
		elif _was_pressed:
			_say(_why)


func why_not() -> String:
	if not Homestead.can_afford(Session.state, Session.me, _folks.spot, what):
		return Homestead.NOT_ENOUGH
	if Plot.far_from(_folks.spot, Rect2i(_cell, Plot.size_of(what, turn))) > Homestead.BUILD_REACH:
		return Homestead.TOO_FAR
	var why := Homestead.why_not_here(Session.state, what, _cell, turn, _folks.spots())
	if why == Homestead.SOMEONE_THERE and Homestead.why_not_here(Session.state, what, _cell, turn, [_folks.spot]) == why:
		return IM_THERE
	return why


# Paths and fences go down one after another while the button's held.
func keeps_placing() -> bool:
	return Things.BUILDS[what].in in ["Ground", "Fences"]


# Taking down.

func _step_taking_down() -> void:
	var found := _build_at_pointer(func(_build): return true)
	if found == 0:
		return
	var build: Dictionary = Session.state.builds[found]
	var is_near := Plot.far_from(_folks.spot, Plot.area(build)) <= Homestead.BUILD_REACH
	_put_mark(Plot.area(build), MARK if is_near else MARK_OFF)
	if _was_pressed:
		Session.ask("take_down", {"id": found})


func _build_at_pointer(is_wanted: Callable) -> int:
	var cell := Vector2i(_screen.on_ground(_pointer).floor())
	var best := 0
	var nearest := POINTS_WITHIN
	for id in Session.state.builds:
		if not is_wanted.call(Session.state.builds[id]):
			continue
		var area := Plot.area(Session.state.builds[id])
		var off := 0.3 if area.has_point(cell) else _off_pointer(Plot.middle(area), BUILD_HEIGHT if Things.is_solid_build(Session.state.builds[id].what) else 0.1)
		if off < nearest:
			nearest = off
			best = id
	return best


# Not the same thing over and over while the button's held.
func _say(text: String) -> void:
	if not _quiet_for.has(text):
		_quiet_for[text] = TOO_FAR_SECONDS
		said.emit(text)


# Why something I asked for wasn't done.
func hear_answer(why: String) -> void:
	if why != "":
		_just_hit.clear()
	if why != "" and why != Homestead.NONSENSE:
		_say(why)
