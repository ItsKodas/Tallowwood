class_name ServePulse
extends RefCounted

# What I could click to hand over the food in my hands: the counter or bell someone's ordered it at, or whoever's waiting for it.
# Each has a warm edge round it that breathes in and out, bright from where a click would do it and fainter from further off.
#
# It's worked out here for whoever's playing on this PC and never sent.

# Going through the builds is only done this often, and when something it goes by has changed.
const LOOKS_EVERY := 0.25
const SERVES := ["counter", "bell"]
# A breath every two and a half seconds or so.
const PULSE_SPEED := 2.5
const FAR := 0.85
# How near the guide's arrow is to the middle of something to be pointing at it, in tiles.
const GUIDED_WITHIN := 0.3
# The order see-through things are drawn in: after glass and light, which are at 0, or they'd go over it. The edges come one after this.
const FILLS_AT := 2

var _main: Main
var _time := 0.0
var _until_look := 0.0
# The shapes it's on now, by instance id, as they can be taken away in between: {id: whether it's in reach}.
var _on := {}


func _init(main: Main) -> void:
	_main = main
	Session.changed.connect(_hear)


func _hear(change: Dictionary) -> void:
	match change.do:
		"meal_order", "meal_orders":
			_until_look = 0.0
		"build" when change.build is Dictionary and change.build.what in SERVES:
			_until_look = 0.0
		"person" when change.name == Session.me:
			_until_look = 0.0


# Every frame. shown is whether my hands are free to serve.
func step(delta: float, shown: bool) -> void:
	_time += delta
	_until_look -= delta
	if not shown or Session.state.people[Session.me].get("plates", []).is_empty():
		_until_look = 0.0
		_put_on({})
		return
	if _until_look <= 0.0:
		_until_look = LOOKS_EVERY
		_put_on(_look(Session.state))
	if not _on.is_empty():
		for is_near in [true, false]:
			show_beat(paint(is_near), (sin(_time * PULSE_SPEED) + 1.0) / 2.0)


static func show_beat(part: ShaderMaterial, beat: float) -> void:
	while part != null:
		part.set_shader_parameter("beat", beat)
		part = part.next_pass


# What a click hands my food over at: {"builds", "people"}, by id. A plate counts by the host's own rule (Service.in_hand), so
# one that's gone cold is for nobody. A bell on a counter serves for it, so both are in. Someone a friend's already bringing it to
# is left out while anyone else is after the same dish. Where orders are only taken at the till, a click takes the order but
# keeps the food in my hands, so that's in only when there's nobody else
# still needing it.
static func wanted(state: Dictionary, me: String) -> Dictionary:
	var person: Dictionary = state.people[me]
	var tickets := {}
	for id: int in state.builds:
		var build: Dictionary = state.builds[id]
		if build.left > 0 or not build.what in SERVES:
			continue
		var ticket: Variant = state.builds.get(Dishes.spot_for(state, id), {}).get("ticket")
		if ticket is Dictionary and not ticket.get("out", false) and Service.in_hand(person, ticket.get("dish", "")) > 0:
			tickets[id] = ticket
	var orders: Dictionary = state.get("meal_orders", {})
	var people := orders.keys().filter(func(id: int) -> bool: return Service.in_hand(person, orders[id].dish) > 0)
	var is_mine := func(id: int) -> bool: return orders[id].by in ["", me]
	# The dishes I could hand straight to somebody no friend's bringing one to, and the ones asked for where I'd only take the order.
	var to_hand := {}
	var to_take := {}
	for ticket: Dictionary in tickets.values():
		(to_take if ticket.get("order", false) else to_hand)[ticket.dish] = true
	for id: int in people.filter(is_mine):
		to_hand[orders[id].dish] = true
	return {
		"builds": tickets.keys().filter(func(id: int) -> bool: return not tickets[id].get("order", false) or not to_hand.has(tickets[id].dish)),
		"people": people.filter(func(id: int) -> bool: return is_mine.call(id) or not (to_hand.has(orders[id].dish) or to_take.has(orders[id].dish))),
	}


# The shapes to put it on: whatever's wanted that I can see to click, but for what the guide's arrow is already over.
func _look(state: Dictionary) -> Dictionary:
	var out := {}
	var me := _main.folks.spot
	var found := wanted(state, Session.me)
	for id: int in found.builds:
		var build: Dictionary = state.builds[id]
		var serves := Dishes.spot_for(state, id)
		var shape := _main.shape_of(id)
		if shape == null or not _main.hands.can_point_at(build) or [id, serves].any(func(one): return _is_guided(Plot.middle_of(state.builds[one]))):
			continue
		out[shape.get_instance_id()] = _main.hands.why_not_reach(build) == "" and Dishes.can_serve_from(state, state.builds[serves], me)
	for id: int in found.people:
		var person := _main.highway().person_of(id)
		if person == null or not person.visible:
			continue
		var at := Vector2(person.position.x, person.position.z)
		# Under a roof, the edge would show through it.
		if _main.can_see(at) and not _is_guided(at):
			for part in person.find_children("*", "MeshInstance3D", true, false):
				out[part.get_instance_id()] = me.distance_to(at) <= Homestead.REACH
	return out


func _is_guided(at: Vector2) -> bool:
	var arrow: Variant = _main.guide_marks.at
	return _main.guide_marks.visible and arrow is Vector3 and Vector2(arrow.x, arrow.z).distance_to(at) < GUIDED_WITHIN


func _put_on(now: Dictionary) -> void:
	for id: int in _on:
		if not now.has(id) and is_instance_id_valid(id):
			instance_from_id(id).material_overlay = null
	for id: int in now:
		instance_from_id(id).material_overlay = paint(now[id])
	_on = now


# It goes over the thing as it's drawn: first what fills it in, which also keeps the edge off it, and then the edge. Every fill
# comes before every edge, so a bell and the counter it's on have one edge round them both.
static func paint(is_near: bool) -> ShaderMaterial:
	return Blocks.keep("serve pulse %s" % is_near, func() -> ShaderMaterial:
		var fill := ShaderMaterial.new()
		fill.shader = preload("res://view/serve_fill.gdshader")
		fill.render_priority = FILLS_AT
		# Pushed out to the corners, and then straight to the sides, or something low like a bell has gaps there.
		var edge := ShaderMaterial.new()
		edge.shader = preload("res://view/serve_edge.gdshader")
		edge.render_priority = FILLS_AT + 1
		var sides: ShaderMaterial = edge.duplicate()
		sides.set_shader_parameter("pushed", Vector2(1.0, 0.0))
		edge.next_pass = sides
		fill.next_pass = edge
		for part: ShaderMaterial in [fill, edge, sides]:
			# Paler than the highlight's orange, which is lost against timber.
			part.set_shader_parameter("tint", GuideMarks.SHINE)
			part.set_shader_parameter("strength", 1.0 if is_near else FAR)
		return fill)
