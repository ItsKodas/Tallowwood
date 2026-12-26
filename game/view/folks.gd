class_name Folks
extends Node3D

# Everyone who lives here. Mine walks with the keys, and the others go where Session says.

const TURN_SPEED := 14.0
# Aiming a light with the mouse is quicker. Nearer than AIMS_NEAR the mouse is as good as on me and says nothing about which way.
# Out to AIMS_FAR I'm a little slower, as the least move of it by my feet is a long way round.
const AIM_SPEED := 30.0
const AIMS_NEAR := 0.35
const AIMS_FAR := 0.8
const AIMS_SLOWEST := 0.35
# Swinging, they stroll, and going sideways or back from what they face, this much slower again.
const WORKS_ASIDE := 0.6
# If the window freezes with a key held, carry on from there instead of leaping.
const LONGEST_STEP := 0.1
# How fast someone is moved off a spot that something now stands on.
const GET_OUT_SPEED := 7.0
const CRAFT_SECONDS := 1.4
# How near a friend is to look round at them, and how long they've been apart when it's a smile as well.
const NEAR := 3.2
const LOOKS_EVERY := 0.25
const APART := 25.0
const SMILES := 2.5
# Who's pleased about a sale.
const SEES_SALE := 8.0
const RING := Color("fff3c4")
const RING_EDGE := Color("2f2848")
const RING_PARTS := 14
# It opens out as it comes up.
const RING_FROM := 0.6
const RING_SECONDS := 0.12
# On the ground, people lie across the screen, so it's plain they're lying down. This is at turn 0, and it turns with the
# camera.
const ACROSS := PI
# How fast a car sends someone, and how long until another one could.
const FLIES := 9.0
const HIT_AGAIN := 1.0
# How high each is, and how far in front of its middle they sit, so their knees are past the edge and not in it.
const SEATS := Rest.SITS
# This close to a seat they sit, and they get up this far in front of it.
const SITS_FROM := 0.5
const IN_FRONT := 0.72
# In front of one of the mine's benches, clear of the tiles it's on.
const OFF_BENCH := 1.0
const GETS_UP_SPEED := 5.5
# How high they sit on the edge, and how far down they lie: under the blanket, head on the pillow.
const BED_HEIGHTS := {"swag": 0.14, "bed": 0.42}
# How far over the straight way down a throw goes, how far round they spin on the way, and how fast they go up overhead.
const THROWN_UP := 0.9
const SPINS := TAU
const LIFTED_AT := 6.0
# How fast I go when I'm nudged out of staff's way, and the longest that takes.
const SLIDE_SPEED := 2.6
const SLIDES_FOR := 1.0
const LIES_IN := {"swag": 0.14, "bed": 0.42}
# Into bed: walk round to a side that's free (see ToBed.way_in), sit on the edge, swing in and lie back (see Lying). Out the
# same way, backwards. How long they sit on the edge, and how far from the middle towards the foot their hips are, lying in it.
const SITS_ON_EDGE := 0.35
# How much slower than walking they step back onto the edge.
const BACKS_UP := 0.5
const IN_BED := {"swag": -0.12, "bed": -0.12}

var spot := Plot.START
var facing := -PI / 4.0
# Nobody walks while someone else has these.
var keys := KeySwitch.new()
# Build mode has the keys for its camera but lets my character walk on the others: build mode while it does, or null.
var lets_walk: Object = null
# What I'm holding, from Things.ITEMS, how many, and what I'm doing, from Messages.WORK.
var held := ""
var held_count := 1
var work := ""
var pace := Homestead.SWING_SECONDS
# My flashlight's lit and nothing else says which way I face, so that's for the mouse, and whether the mouse is pointing it at
# anything just now: then walking doesn't turn me. Main says both.
var has_light_out := false
var aims_light := false
# Which way I'm looking in first person, or null. The keys walk me by it, and it's the way I face.
var looks_out: Variant = null
# My eyes are where my head is then, so I'm not drawn.
var hides_me := false
# Which way I'm walked on without a key down, in tiles, as I dig along a tunnel. My keys always win. See DigHands.
var walks_on := Vector2.ZERO
# Where I'm being nudged to, and how much longer for at most.
var _slides_to := Vector2.ZERO
var _slides_for := 0.0
# The way I last walked, and the way F goes by with my light out, which is that or the way I face. See Main._pick_f_way.
var walked := 0.0
var f_way := 0.0
# Working out what to make. Everyone can see that.
var is_thinking := false
# How many times I've been sent somewhere, as I last took it: it goes with every place I send, so the host can drop one from
# before. See Homestead.send_to.
var moves := 0
# Which place is drawn: any of Places but the cab. Only those whose where is this one are drawn. Spots are the place's own cells,
# and to_sent() and to_drawn() add or take away how far off the host keeps it.
var place := Town.STOP

# Off while I'm still on my way here, and while there's nothing for me to do.
var shows_me := true
# Whether what's at a spot is drawn. Everyone is, unless a test says otherwise.
var sees := func(_at: Vector2) -> bool: return true
# What's on the road that I can't walk through. See Highway.in_the_way().
var vehicles := func() -> Array: return []
var shows_ring := true

var _people := {}
# Where each of the others was last heard, drawn or not, and the place they were last seen in: someone who comes into view is
# put down there at once, or where they landed if they've just been sent somewhere.
var _last_heard := {}
var _where_seen := {}
# {player: how many times they'd been sent somewhere, as last heard}, for the ore cart, which goes from one spot in the mine to another.
var _moves_seen := {}
# A player's gone since faces were last let go, and when they can be let go next.
var _has_removed := false
var _let_go_after := 0.0
var _walks := {}
var _looks := {}
# Friends whose looks have shapes nobody's made yet: {player: look}. Their shapes are made one a frame, so a friend joining
# never makes everyone's game stutter. Until then someone new isn't seen, and anyone changing keeps what they had on.
var _dressing := {}
var _blocked := Obstacles.new()
var _until_hit := 0.0
var _is_blocked_old := true
# Where each build was when _blocked was worked out, {id: Plot.place_of}.
var _places := {}
# Around whoever the mouse is on, and since when.
var _ring: MeshInstance3D
var _ringed: Person = null
var _ring_since := 0.0
var _until_look := 0.0
# {player: {at, facing}} for everyone on a seat, or getting on or off one.
var _sliding := {}
# Who's getting into or out of bed, or in it: {player: {bed, what, middle, feet, side, edge, stand, lies_at, route, at,
# facing, t, is_in, done, high, lies}}. side, edge and stand are as in ToBed.way_in(). t is less than 0 on the way there.
var _bedding := {}
# Whoever's lying on the ground, or getting up off it: {player: {flip, facing}}. They lie across the screen, head to whichever
# side they were nearer facing, and turn to it as they go down.
var _lay := {}
# Whoever's off to bed but still getting up off the ground first.
var _up_for_bed := {}
# Whoever's been thrown or let down and isn't on their feet yet: {player: {from, high, facing, since}}. See Larks.
var _flights := {}
var _my_seat := {}
var _unsteady := Unsteady.new()
var _has_got_up := false
# The keys I walked up to a seat with are still down.
var _holds_on := false
# {"Jo and Sam": when they were last beside each other}
var _met := {}
# In build mode, a ring at my feet in my colour, seen through everything, so my character's easy to find.
var _marker := MeshInstance3D.new()
var _marker_paint := StandardMaterial3D.new()


func _init() -> void:
	var ring := Blocks.new()
	for i in RING_PARTS:
		var turn := Basis(Vector3.UP, i * TAU / RING_PARTS)
		ring.box(turn * Vector3(0.0, 0.05, 0.5), Vector3(0.28, 0.02, 0.14), RING_EDGE, turn)
		ring.box(turn * Vector3(0.0, 0.06, 0.45), Vector3(0.22, 0.02, 0.08), RING, turn)
	_ring = ring.node(Blocks.bright())
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	add_child(_ring)
	_marker.mesh = Hands.ring_mesh(0.42, 0.1)
	_marker_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_marker_paint.no_depth_test = true
	_marker_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	_marker_paint.render_priority = 10
	_marker.material_override = _marker_paint
	_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker.visible = false
	add_child(_marker)


func clear() -> void:
	for player in _people.keys():
		_remove(player)
	_last_heard.clear()
	_where_seen.clear()
	_moves_seen.clear()
	_ring.visible = false


func enter(at: Vector2, my_facing: float) -> void:
	clear()
	spot = at
	facing = my_facing
	walked = my_facing
	f_way = my_facing
	# Everyone joins at the stop. Main isn't made again between games, so moves is taken afresh with each one.
	place = Town.STOP
	moves = Session.state.people[Session.me].get("moves", 0) if Session.state.get("people", {}).has(Session.me) else 0
	held = ""
	work = ""
	_my_seat = {}
	_has_got_up = false
	for player in Session.state.people:
		change(player)
	ground_changed()


# What can be walked through may be different now.
func ground_changed() -> void:
	_is_blocked_old = true


# Only a build put down, moved or taken up changes what's in the way, not filling or emptying it.
func build_changed(id: int, build: Variant) -> void:
	if Plot.keeps_out(build) != _places.get(id, []):
		_is_blocked_old = true


func blocked() -> Obstacles:
	if place != Town.STOP:
		return Places.blocked(place)
	if _is_blocked_old:
		_is_blocked_old = false
		_blocked = Plot.blocked(Session.state)
		_places = {}
		for id in Session.state.builds:
			_places[id] = Plot.keeps_out(Session.state.builds[id])
	return _blocked


# Someone came, went, changed clothes or lay down.
func change(player: String) -> void:
	var person: Dictionary = Session.state.people[player]
	var where := Homestead.where_of(Session.state, player)
	var has_gone: bool = _where_seen.get(player, where) != where
	_where_seen[player] = where
	var is_sent: bool = _moves_seen.get(player, person.get("moves", 0)) != person.get("moves", 0)
	_moves_seen[player] = person.get("moves", 0)
	if not person.here or not _is_in_my_place(player):
		_dressing.erase(player)
		if _people.has(player):
			_remove(player)
		return
	var is_new := not _people.has(player) and not _dressing.has(player)
	if player != Session.me and _looks.get(player) != person.look and not PersonLook.is_ready(person.look):
		_dressing[player] = person.look
		if not _people.has(player):
			return
	else:
		_dressing.erase(player)
	if not _people.has(player):
		_people[player] = Person.new()
		_walks[player] = SmoothWalk.new()
		add_child(_people[player])
	# Someone who's just come into view is put down at once, never glided there from somewhere else: where they landed if
	# they've just been sent here, or else where they were last heard.
	var last: Dictionary = _last_heard.get(player, {})
	if is_new and player != Session.me:
		if (has_gone or last.is_empty() or not is_here(last.position)) and person.get("landed") is Vector2 and is_here(person.landed):
			_walks[player].hear(_now(), to_drawn(person.landed), last.get("facing", 0.0))
		elif not last.is_empty() and is_here(last.position):
			_walks[player].hear(_now(), to_drawn(last.position), last.facing)
	elif is_sent and not has_gone and player != Session.me and person.get("landed") is Vector2 and is_here(person.landed):
		_walks[player] = SmoothWalk.new()
		_walks[player].hear(_now(), to_drawn(person.landed), last.get("facing", 0.0))
	if player == Session.me:
		var seat: Dictionary = person.get("seat", {})
		if seat != _my_seat:
			_my_seat = seat
			_has_got_up = false
			if is_seated():
				_take_seat()
	if _looks.get(player) != person.look and not _dressing.has(player):
		_looks[player] = person.look
		_people[player].wear(person.look)
	# Off a seat, or halfway out of bed, and straight up in the air.
	if not Larks.of(person).is_empty():
		for list in [_sliding, _bedding, _lay, _up_for_bed]:
			list.erase(player)
		_people[player].sit(-1.0)
	var bed := _bed_of(person)
	var going: Dictionary = _bedding.get(player, {})
	if Rescue.is_out(person) or going.get("done", false) and bed.is_empty() and person.asleep:
		_bedding.erase(player)
		going = {}
	if not Rescue.is_out(person) and not bed.is_empty() and going.is_empty() and _people[player].visible and _people[player].lying() == 0.0:
		_into_bed(player, bed)
		return
	# Off to bed while still getting up off the ground: up first, then over to it.
	elif not Rescue.is_out(person) and not bed.is_empty() and going.is_empty() and _people[player].visible and _people[player].lying() > 0.0:
		_people[player].lie(-1.0, true)
		_up_for_bed[player] = true
		return
	elif not going.is_empty() and going.is_in and going.t >= 0.0 and not person.asleep:
		_out_of_bed(player)
		return
	elif not going.is_empty():
		return
	var is_flat := Rescue.is_out(person) or Larks.is_flat(person)
	var how := "fall" if is_flat else "ground" if bed.is_empty() else "bed"
	_people[player].lie(0.0 if is_flat else -1.0 if not person.asleep else LIES_IN.get(bed.get("what", ""), 0.0), false, how)
	# Asleep in bed already when I first see them: they'll get out of it the proper way.
	if not bed.is_empty() and _people[player].lying() >= 1.0 and not _bedding.has(player):
		_into_bed(player, bed, true)


# Someone's been renamed: whatever's kept under the old name goes, and the next change about them shows them again. They're
# away, so there's seldom anything.
func forget(player: String) -> void:
	if _people.has(player):
		_remove(player)
	for list in [_walks, _looks, _dressing, _sliding, _bedding, _lay, _up_for_bed, _last_heard, _where_seen, _moves_seen]:
		list.erase(player)
	for both in _met.keys():
		if player in both:
			_met.erase(both)


func hear(player: String, heard: Dictionary) -> void:
	if player != Session.me:
		_last_heard[player] = heard
	if player != Session.me and _people.has(player) and is_here(heard.position):
		_walks[player].hear(_now(), to_drawn(heard.position), heard.facing)
		_people[player].carry(CrewHook.seen_as(Session.state, player, heard.held), 6, Plates.dishes(Session.state.people[player]))
		_people[player].hold_off(_off_hand_of(player))
		_people[player].manner.is_thinking = heard.work == Messages.THINKS
		var at_bench := Benches.seen_swinging(Session.state, player)
		_people[player].work("" if heard.work == Messages.THINKS or heard.work in Messages.MILLING else heard.work, at_bench if at_bench > 0.0 else Homestead.swing_seconds(Session.state, player))


# Whether a spot the host sent is in the place I'm drawing: one from the stop is nothing to town, and the other way round. A
# rider's spot is in none.
func is_here(sent: Vector2) -> bool:
	return Places.has_spot(place, sent)


# What's sent for a spot drawn here, and where to draw a spot the host sent.
func to_sent(drawn: Vector2) -> Vector2:
	return Places.to_sim(place, drawn)


func to_drawn(sent: Vector2) -> Vector2:
	return Places.to_local(place, sent)


# I've been sent somewhere (see Homestead.send_to): moves is taken with it, so what I send next is from there. To the stop,
# town or the mine, that's the place drawn, and I'm put down where I landed at once. Riding, the place and the camera stay, and I'm hidden
# and stay put. Everyone else is drawn or not for the place I'm in now.
func go_to_place(where: String, landed: Vector2, sent_moves: int) -> void:
	moves = sent_moves
	if Places.is_walked(where):
		place = where
		spot = to_drawn(landed)
		_is_blocked_old = true
		_my_seat = {}
		_has_got_up = false
		for list in [_sliding, _bedding, _lay, _up_for_bed]:
			list.erase(Session.me)
		if _people.has(Session.me):
			_people[Session.me].sit(-1.0)
			_people[Session.me].lie(-1.0, true)
	for player in Session.state.people:
		change(player)


# Riding, the place I'm going to is drawn before I get there, under the ride's black, so I step out the moment the cab stops:
# everyone there is drawn or not for it, and I stay hidden. The host lands me there later with go_to_place, which then finds
# the place already drawn. Until then what I send is in its cells, and the host drops it, as it does anything a rider sends.
func show_ahead(where: String) -> void:
	place = where
	_is_blocked_old = true
	for player in Session.state.people:
		change(player)


# Whether I'm in the cab, and so hidden and still.
func is_riding() -> bool:
	return Session.is_in() and Homestead.where_of(Session.state, Session.me) == Town.RIDING


# Whether I'm anywhere but the stop: in the cab, in town or in the mine. My hands are off the stop then.
func is_away() -> bool:
	return Session.is_in() and Homestead.where_of(Session.state, Session.me) != Town.STOP


# Whether someone's in the place I'm drawing. I always am, even riding, though then I'm hidden.
func _is_in_my_place(player: String) -> bool:
	return player == Session.me or Homestead.where_of(Session.state, player) == place



# Their swing landed, on every PC at once.
func land(player: String) -> void:
	if player != Session.me and _people.has(player):
		_people[player].land()


# Mine landed. That's when Hands says so, whatever the host thinks of it.
func land_mine() -> void:
	if _people.has(Session.me):
		_people[Session.me].land()


# They bend down to what they just put there or picked up.
func reach_for(player: String) -> void:
	if _people.has(player):
		_people[player].reach_for()


func craft(player: String, item: String, at: Vector2) -> void:
	if not _people.has(player):
		return
	if player == Session.me:
		facing = (at - spot).angle()
	_people[player].craft("saw" if item == "planks" else "hammer", CRAFT_SECONDS)


# They finished making something.
func please(player: Variant) -> void:
	if _people.has(player):
		_people[player].manner.please(SMILES)


# Whoever's there to see it.
func please_near(at: Vector2) -> void:
	for player in _people:
		if places().get(player, Vector2.INF).distance_to(at) < SEES_SALE:
			_people[player].manner.please(SMILES, true)


# How they're all feeling, and who's beside who.
func _look_about(seconds: float) -> void:
	_until_look -= seconds
	if _until_look > 0.0:
		return
	_until_look = LOOKS_EVERY
	var here := places()
	for player in here:
		var person: Dictionary = Session.state.people[player]
		var manner: Manner = _people[player].manner
		var making: Dictionary = Session.state.work.get(player, {})
		var gloom := Gloom.of(Session.state, player)
		manner.tired = maxf(Tiredness.at(Session.state.hour), Gloom.felt(gloom))
		_people[player].unsteady = Gloom.stumbles(gloom)
		manner.is_sore = Energy.groggy(Session.state, player) > 0.0
		manner.is_worn = Energy.is_on(Session.state) and Energy.of(Session.state, player).now < Energy.WORN_FROM
		manner.is_making = not making.is_empty() and not making.jobs.is_empty() and making.ready.is_empty()
		var nearest := NEAR
		_people[player].friend = null
		for other in here:
			if other == player or Session.state.people[other].asleep or person.asleep:
				continue
			var far: float = here[player].distance_to(here[other])
			if far < NEAR:
				_meet(player, other)
			if far < nearest:
				nearest = far
				_people[player].friend = here[other]


func _meet(one: String, other: String) -> void:
	var both := [one, other]
	both.sort()
	if _now() - _met.get(both, -APART) >= APART:
		for player in both:
			_people[player].manner.please(SMILES)
	_met[both] = _now()


func is_asleep() -> bool:
	return Session.is_in() and (Session.state.people[Session.me].asleep or is_out())


# Out cold: a car hit me, it was three in the morning, or the dark of the mine got to me. See Rescue.
func is_out() -> bool:
	return Session.is_in() and Rescue.is_out(Session.state.people[Session.me])


# {player: where to write their name} for everyone here, even outside while I'm in, so nobody gets lost.
func name_places() -> Dictionary:
	var out := {}
	for player in _people:
		if _people[player].visible or _sliding.has(player):
			out[player] = _people[player].above_head()
	return out


# {player: the spots on them that Hiding looks for} for everyone who's here.
func seen_spots() -> Dictionary:
	var out := {}
	for player in _people:
		if _people[player].visible:
			out[player] = _people[player].spots()
	return out


# {player: [where they are, which of Messages.MILLING]} for everyone here turning a hand mill's handle, me too.
func milling() -> Dictionary:
	var out := {}
	if work in Messages.MILLING:
		out[Session.me] = [spot, work]
	for player in _last_heard:
		# Only someone still shown: what was last heard from someone who's gone would turn the mill for ever.
		if not _people.has(player):
			continue
		var heard: Dictionary = _last_heard[player]
		if heard.get("work", "") in Messages.MILLING and heard.get("position") is Vector2 and is_here(heard.position):
			out[player] = [to_drawn(heard.position), heard.work]
	return out


# What's known here of what someone's doing: {work, held, position}, or {} before anything's been heard.
func heard_of(player: String) -> Dictionary:
	if player != Session.me:
		return _last_heard.get(player, {})
	return {"work": Messages.THINKS if is_thinking and work == "" else work, "held": held, "position": to_sent(spot)}


# {player: [where they are, which of Messages.METAL]} for everyone else here who's at it.
func at_metal() -> Dictionary:
	var out := {}
	for player in _last_heard:
		var heard: Dictionary = _last_heard[player]
		if player != Session.me and _people.has(player) and heard.get("work", "") in Messages.METAL and heard.get("position") is Vector2 and is_here(heard.position):
			out[player] = [to_drawn(heard.position), heard.work]
	return out


# {player: where they are} for everyone who can be seen.
func places() -> Dictionary:
	var out := {}
	for player in _people:
		if _people[player].visible:
			out[player] = Vector2(_people[player].position.x, _people[player].position.z)
	return out


# {player: where they are} for everyone who's here, seen or not, for the map. Others count once they've been heard.
func all_places() -> Dictionary:
	var out := {}
	for player in _people:
		if player == Session.me:
			out[player] = spot
		elif _walks[player].is_known():
			out[player] = Vector2(_people[player].position.x, _people[player].position.z)
	return out


# {player: {at, steps}}, for hearing them walk.
func steps() -> Dictionary:
	var out := places()
	for player in out:
		out[player] = {"at": out[player], "steps": _people[player].steps()}
	return out


func everyone() -> Array:
	return _people.values()


# Puts the ring around someone, or around nobody for null.
func point_at(person: Person) -> void:
	if person != _ringed:
		_ringed = person
		_ring_since = 0.0


# Someone's drawing, or null.
func person_of(name: String) -> Person:
	return _people.get(name)


# Where someone stands, as drawn here, or null if they aren't.
func spot_of(name: String) -> Variant:
	if name == Session.me:
		return spot
	if not _people.has(name):
		return null
	return Vector2(_people[name].position.x, _people[name].position.z)


# Where everyone stands, as drawn here.
func spots() -> Array:
	return _people.values().map(func(person): return Vector2(person.position.x, person.position.z))


# {who: where they are} for everyone who's here.
func walkers() -> Dictionary:
	var out := {}
	for player in _people:
		var person: Person = _people[player]
		if person.visible:
			out[player] = Vector2(person.position.x, person.position.z)
	return out


# Where everyone else does.
func others() -> Array:
	return _people.keys().filter(func(name): return name != Session.me).map(spot_of)


func look_towards(there: Vector2, seconds: float) -> void:
	if there.distance_to(spot) > 0.05:
		facing = lerp_angle(facing, (there - spot).angle(), 1.0 - exp(-TURN_SPEED * seconds))


# Round to what I'm pointing my light at.
func aim_at(there: Vector2, seconds: float) -> void:
	var sure := lerpf(AIMS_SLOWEST, 1.0, smoothstep(AIMS_NEAR, AIMS_FAR, there.distance_to(spot)))
	facing = wrapf(lerp_angle(facing, (there - spot).angle(), 1.0 - exp(-AIM_SPEED * sure * seconds)), -PI, PI)


# Which way counts as in front of me for F, and for its hint.
func f_faces() -> float:
	return f_way if has_light_out else facing


func step(seconds: float) -> void:
	# Once a player who's gone has left the tree, the faces only they wore go too: at most once a second.
	if _has_removed and _now() >= _let_go_after:
		_has_removed = false
		_let_go_after = _now() + 1.0
		FarFace.let_go()
	_dress_one()
	var held_up := []
	for player in _walks:
		if player != Session.me and _walks[player].is_known():
			# Whoever's over someone's head goes where that one does, so they're drawn after everyone else.
			if _is_held_up(player):
				held_up.append(player)
				continue
			var drawn: Dictionary = _walks[player].step(_now(), seconds)
			_put(player, drawn.position, drawn.facing, seconds)
	_look_about(seconds)
	if not _people.has(Session.me):
		_put_held(held_up, seconds)
		return
	var is_shown := shows_me and not hides_me and not is_riding()
	if is_riding():
		pass
	elif is_larking():
		# Flat on the road isn't a safe place to be.
		_until_hit -= seconds
		var flight: Dictionary = _flights.get(Session.me, {})
		var hit := Walking.hit_by(spot, vehicles.call()) if _until_hit <= 0.0 and flight.get("since", 0.0) >= Larks.FLIES else 0
		if hit != 0:
			_until_hit = HIT_AGAIN
			Session.ask("knocked", {"id": hit})
	elif not is_asleep() and not _bedding.has(Session.me) and not _lay.has(Session.me):
		var was := spot
		_walk(minf(seconds, LONGEST_STEP))
		# Nothing drives in town or the mine.
		if place == Town.STOP and not is_seated() and shows_me:
			var on_road: Array = vehicles.call()
			spot = Walking.round_vehicles(was, spot, minf(seconds, LONGEST_STEP), on_road, blocked())
			_until_hit -= seconds
			var hit := Walking.hit_by(spot, on_road) if _until_hit <= 0.0 else 0
			if hit != 0:
				_until_hit = HIT_AGAIN
				Session.ask("knocked", {"id": hit})
	elif is_out() and not is_larking():
		spot = spot.move_toward(Session.state.people[Session.me].out.at, FLIES * seconds)
	# With a friend overhead, or over theirs, nothing's in my hands.
	if Larks.is_busy(Session.state, Session.me):
		held = ""
		work = ""
	Session.move(to_sent(spot), facing, held, Messages.THINKS if is_thinking and work == "" else work, moves)
	_people[Session.me].manner.is_thinking = is_thinking and work == ""
	_people[Session.me].carry(CrewHook.seen_as(Session.state, Session.me, held), held_count, Plates.dishes(Session.state.people[Session.me]))
	_people[Session.me].hold_off(_off_hand_of(Session.me))
	# Turning a mill shows on the mill, not in my hands.
	_people[Session.me].work("" if work in Messages.MILLING else work, pace)
	_put(Session.me, spot, facing, seconds)
	_put_held(held_up, seconds)
	_people[Session.me].visible = is_shown
	_ring_since += seconds
	_ring.scale = Vector3.ONE * lerpf(RING_FROM, 1.0, smoothstep(0.0, RING_SECONDS, _ring_since))
	_ring.visible = shows_ring and _ringed != null and is_instance_valid(_ringed)
	if _ring.visible:
		_ring.position = Vector3(_ringed.position.x, 0.0, _ringed.position.z)
	if _marker.visible:
		_marker.position = Vector3(_people[Session.me].position.x, 0.04, _people[Session.me].position.z)


# The marker at my feet, in build mode.
func show_marker(on: bool) -> void:
	_marker.visible = on and _people.has(Session.me) and shows_me and not is_riding()
	if _marker.visible:
		_marker_paint.albedo_color = colour_of(Session.state.people[Session.me])


func marker_shows() -> bool:
	return _marker.visible


func marker_colour() -> Color:
	return _marker_paint.albedo_color


# Someone's colour, for what marks them out: their shirt's.
static func colour_of(person: Dictionary) -> Color:
	return PlainLook.PEOPLE.get(person.get("look", {}).get("color", ""), PlainLook.CREAM)


# Where they stand, or the bed they're in.
# What's in someone's Off hand to draw: the flashlight, lit or not. Plates are drawn in both
# hands instead.
func _off_hand_of(player: String) -> Dictionary:
	var person: Dictionary = Session.state.people[player]
	if not Homestead.has_flashlight(person) or not person.get("plates", []).is_empty() or Larks.is_busy(Session.state, player):
		return {}
	return {"item": "flashlight", "lit": person.get("light_on", false)}


# Over someone's head, and that someone's drawn here.
func _is_held_up(player: String) -> bool:
	return _people.has(Larks.held_by(Session.state.people[player]))


func _put_held(players: Array, seconds: float) -> void:
	for player in players:
		_put(player, Vector2.ZERO, 0.0, seconds)


# Whether I'm over someone's head, in the air, or flat on the ground from it.
func is_larking() -> bool:
	return Session.is_in() and not Larks.of(Session.state.people[Session.me]).is_empty()


# Who I have over my head, or "".
func holding_up() -> String:
	return Larks.holds(Session.state, Session.me) if Session.is_in() else ""


# Over someone's head they lie across it, wherever that someone goes. Let go, they go over in an arc to where the host says
# they land. Every PC times that itself, from when it heard.
func _put_lark(player: String, lark: Dictionary, at: Vector2, their_facing: float, seconds: float) -> void:
	var person: Person = _people[player]
	person.flails = Larks.is_flat(Session.state.people[player])
	if lark.has("by"):
		_flights.erase(player)
		var by: Person = _people.get(lark.by)
		if by != null:
			at = Vector2(by.position.x, by.position.z)
			their_facing = by.aim() + PI / 2.0
			person.high = move_toward(person.high, by.lifts_to(), LIFTED_AT * seconds)
	else:
		if not _flights.has(player):
			var from := Vector2(person.position.x, person.position.z) if person.visible else to_drawn(lark.to)
			_flights[player] = {"from": from, "high": person.high, "facing": person.aim(), "since": 0.0}
		var flight: Dictionary = _flights[player]
		flight.since += seconds
		var is_thrown: bool = lark.get("how", "") == "thrown"
		var through := clampf(flight.since / (Larks.FLIES if is_thrown else Larks.HOPS), 0.0, 1.0)
		at = flight.from.lerp(to_drawn(lark.to), through)
		person.high = flight.high * (1.0 - through * through) + (THROWN_UP * 4.0 * through * (1.0 - through) if is_thrown else 0.0)
		their_facing = flight.facing + (SPINS * through if is_thrown else 0.0)
		person.flails = is_thrown and through < 1.0
	person.stand_at(at, their_facing, seconds)
	person.visible = sees.call(at)
	if player == Session.me:
		spot = at
		facing = wrapf(their_facing, -PI, PI)


func _put(player: String, at: Vector2, their_facing: float, seconds: float) -> void:
	var person: Dictionary = Session.state.people[player]
	_people[player].lifts = Larks.holds(Session.state, player) != ""
	var lark := Larks.of(person)
	if not lark.is_empty():
		_put_lark(player, lark, at, their_facing, seconds)
		return
	_flights.erase(player)
	_people[player].high = 0.0
	_people[player].flails = false
	if _up_for_bed.has(player) and _people[player].lying() <= 0.0:
		_up_for_bed.erase(player)
		change(player)
	var bed := {} if _up_for_bed.has(player) else _bed_of(person)
	if _bedding.has(player) and _bedtime(player, seconds):
		_people[player].visible = sees.call(_bedding[player].at)
		return
	if not bed.is_empty():
		at = _bedding[player].lies_at if _bedding.has(player) else Plot.middle_of(bed)
		# Heads go at the end with the pillow.
		their_facing = PI / 2.0 + bed.turn * PI / 2.0
	elif person.asleep or Rescue.is_out(person) or _lay.has(player):
		their_facing = _lay_facing(player, their_facing, seconds)
	if bed.is_empty() and not person.asleep and not Rescue.is_out(person) and _sit(player, at, their_facing, seconds):
		pass
	else:
		_people[player].stand_at(at, their_facing, seconds)
	var person_at: Vector3 = _people[player].position
	_people[player].visible = sees.call(Vector2(person_at.x, person_at.z))
	# Worked out on every PC from the plates' own times, so it stops when they go cold with nothing sent.
	_people[player].steam(Hot.steams(person))


# Which way someone lying on the ground faces, where there's room: across the screen, turning to it as they go down. Once they're up again, my own
# character faces the way they got up, and anyone else turns to the way they're heard facing: each PC's screen is turned its
# own way.
func _lay_facing(player: String, heard: float, seconds: float) -> float:
	var person: Person = _people[player]
	var person_info: Dictionary = Session.state.people[player]
	# In a tunnel there's only room to lie along it.
	var across: float = person_info.get("out", {}).get("facing", ACROSS + Iso.angle())
	if not _lay.has(player):
		var now := person.aim() if person.visible else across
		var flip := absf(angle_difference(now, across)) > PI / 2.0
		_lay[player] = {"flip": flip, "facing": now}
	var lay: Dictionary = _lay[player]
	var is_up: bool = not person_info.asleep and not Rescue.is_out(person_info) and person.lying() <= 0.0
	var to: float = heard if is_up else across + (PI if lay.flip else 0.0)
	lay.facing = lerp_angle(lay.facing, to, 1.0 - exp(-TURN_SPEED * 0.6 * seconds))
	if is_up and (player == Session.me or absf(angle_difference(lay.facing, heard)) < 0.05):
		_lay.erase(player)
		if player == Session.me:
			facing = lay.facing
	return lay.facing


# The beds with someone lying in them, for the covers.
func tucked_in() -> Array:
	var out := []
	for player in _people:
		var person: Dictionary = Session.state.people.get(player, {})
		var going: Dictionary = _bedding.get(player, {})
		if person.get("asleep", false) and _people[player].lying() >= 1.0 and (going.is_empty() or going.get("done", false)):
			out.append(person.bed)
	return out


# Whether anyone's still on their way into bed, so night waits for them.
func is_getting_into_bed() -> bool:
	return not _up_for_bed.is_empty() or _bedding.values().any(func(going): return going.is_in and not going.get("done", false))


# Over to a side of the bed that's free, then sit on its edge, swing in and lie back. Joining while they're asleep in it,
# they're in it already, and get out of the side that's free.
func _into_bed(player: String, bed: Dictionary, is_in := false) -> void:
	var person: Person = _people[player]
	var from := _heard_at(player) if is_in else Vector2(person.position.x, person.position.z)
	var way := _way_in(bed, _heard_at(player))
	var feet := Plot.angle_of(bed) + PI / 2.0
	_lay.erase(player)
	var going := {"bed": Session.state.people[player].bed, "what": bed.what, "middle": Plot.middle_of(bed), "feet": feet, "at": from,
		"facing": person.aim() if person.visible else (way.stand - from).angle(), "t": -1.0, "is_in": true, "high": BED_HEIGHTS.get(bed.what, 0.0), "lies": LIES_IN.get(bed.what, 0.0),
		"route": null if is_in or way.get("is_straight", false) else Route.find(from, {Vector2i(way.stand.floor()): true}, blocked())}
	going.merge(way)
	going.lies_at = going.middle + Vector2.from_angle(feet) * IN_BED.get(bed.what, 0.0)
	if is_in:
		going.merge({"at": going.lies_at, "facing": feet, "t": 0.0, "done": true}, true)
	# Walled off from every side of it, where nobody could walk: on its edge at once, never through the wall.
	elif way.get("is_walled_off", false):
		going.merge({"at": going.edge, "facing": going.side.angle(), "t": 0.0}, true)
	_bedding[player] = going


func _out_of_bed(player: String) -> void:
	var going: Dictionary = _bedding[player]
	going.is_in = false
	going.done = false
	going.t = 0.0
	# Out the side they got in, unless something's been built there while they slept.
	if Session.state.builds.has(going.bed):
		going.merge(_way_in(Session.state.builds[going.bed], _heard_at(player)), true)
	_people[player].lie(-1.0, true, "bed")


# Round the short way to where they stand beside the bed, then a step back to its edge, turning round to sit on it. Stuck on
# the way, or with no way round, they go to the edge from wherever they are, or else they're at where they'd stand: never
# through a wall.
func _to_the_edge(going: Dictionary, seconds: float) -> void:
	var route: Route = going.route
	var turns := 1.0 - exp(-TURN_SPEED * seconds)
	if route != null and not route.is_there() and not route.is_stuck():
		going.at = route.step(going.at, seconds, blocked())
		going.facing = lerp_angle(going.facing, route.facing, turns)
		return
	if (route == null or route.is_stuck()) and not going.get("has_stood", false):
		if Edges.is_clear(going.at, going.edge, blocked().edges):
			going.stand = going.at
		else:
			going.at = going.stand
		going.has_stood = true
	if not going.get("has_stood", false):
		going.at = going.at.move_toward(going.stand, Walking.SPEED * seconds)
		if going.at.distance_to(going.stand) > 0.02:
			going.facing = lerp_angle(going.facing, (going.stand - going.at).angle(), turns)
			return
		going.has_stood = true
	var out_to: float = going.side.angle()
	going.at = going.at.move_toward(going.edge, Walking.SPEED * BACKS_UP * seconds)
	going.facing = lerp_angle(going.facing, out_to, turns)
	if going.at.distance_to(going.edge) < 0.02 and absf(angle_difference(going.facing, out_to)) < 0.15:
		going.t = 0.0


func _way_in(bed: Dictionary, from: Vector2) -> Dictionary:
	return ToBed.way_in(bed, from, blocked(), ToBed.beds_of(Session.state))


# Where someone is as far as everyone knows: where they last said they were, not where they're drawn on the way there. Each
# PC works out the same way into bed from it.
func _heard_at(player: String) -> Vector2:
	if player == Session.me:
		return spot
	if _walks.has(player) and _walks[player].is_known():
		return _walks[player].latest()
	return Vector2(_people[player].position.x, _people[player].position.z)


# Getting in or out of bed. Whether that's still going on.
func _bedtime(player: String, seconds: float) -> bool:
	var going: Dictionary = _bedding[player]
	if going.get("done", false):
		return false
	var person: Person = _people[player]
	var out_to: float = going.side.angle()
	if going.is_in:
		if not Session.state.people[player].asleep:
			# Up before they got in: they stay where they'd got to.
			_bedding.erase(player)
			if player == Session.me and Walking.is_free(going.at, blocked()):
				spot = going.at
				facing = going.facing
			# Stepping back onto the edge of a bed: off it again, to where they stood.
			elif player == Session.me and Walking.is_free(going.stand, blocked()):
				spot = going.stand
				facing = going.facing
			person.lie(-1.0, true, "bed")
			person.sit(-1.0)
			_sliding[player] = {"at": going.at, "facing": going.facing}
			return false
		if going.t < 0.0:
			_to_the_edge(going, seconds)
			person.lie(-1.0, true, "bed")
			person.sit(-1.0)
			person.stand_at(going.at, going.facing, seconds)
			return true
		going.t += seconds
		person.sit(going.high)
		if going.t >= SITS_ON_EDGE:
			person.lie(going.lies, true, "bed")
		var swing := Lying.swung(person.lying())
		going.at = going.edge.lerp(going.lies_at, swing)
		going.facing = lerp_angle(out_to, going.feet, swing)
		person.stand_at(going.at, going.facing, seconds)
		if person.lying() >= 1.0:
			person.sit(-1.0)
			# Still in bed, so they know which side to get out of.
			_bedding[player] = going.merged({"t": 0.0, "done": true}, true)
			return false
		return true
	# Sit up, swing out to the edge, and stand.
	going.t += seconds
	person.lie(-1.0, true, "bed")
	person.sit(going.high)
	var swing := Lying.swung(person.lying())
	going.at = going.edge.lerp(going.lies_at, swing)
	going.facing = lerp_angle(out_to, going.feet, swing)
	person.stand_at(going.at, going.facing, seconds)
	if person.lying() <= 0.0:
		going.sat = going.get("sat", 0.0) + seconds
	if going.get("sat", 0.0) >= SITS_ON_EDGE * 0.5:
		person.sit(-1.0)
		person.manner.then("stretch")
		_bedding.erase(player)
		if player == Session.me and Walking.is_free(going.stand, blocked()):
			spot = going.stand
			facing = out_to
		_sliding[player] = {"at": going.at, "facing": going.facing}
		# Back to bed already, while they were getting out.
		if Session.state.people[player].asleep:
			change.call_deferred(player)
		return false
	return true


# Onto their seat, or back off it to place. Whether they're on it or on the way.
func _sit(player: String, at: Vector2, their_facing: float, seconds: float) -> bool:
	var seat := seat_of(player)
	if seat.is_empty() and not _sliding.has(player):
		return false
	var person: Person = _people[player]
	var there: Vector2 = at if seat.is_empty() else seat.at
	if not _sliding.has(player):
		# Anyone who was there before I could see them is on it already.
		_sliding[player] = {"at": Vector2(person.position.x, person.position.z) if person.visible else there, "facing": their_facing}
	var slide: Dictionary = _sliding[player]
	var was: Vector2 = slide.at
	slide.at = was.move_toward(there, (GETS_UP_SPEED if seat.is_empty() else Walking.SPEED) * seconds)
	var far: float = slide.at.distance_to(there)
	var is_on := not seat.is_empty() and far < SITS_FROM
	var to: float = seat.facing if is_on else (there - was).angle() if far > 0.05 and not seat.is_empty() else their_facing
	slide.facing = lerp_angle(slide.facing, to, 1.0 - exp(-TURN_SPEED * seconds))
	person.sit(seat.high if is_on else -1.0)
	person.stand_at(slide.at, slide.facing, seconds)
	if seat.is_empty() and far < 0.02:
		_sliding.erase(player)
	return true


# {at, facing, high}, or {}.
func seat_of(player: String) -> Dictionary:
	var seat: Dictionary = Session.state.people[player].get("seat", {})
	if player == Session.me and _has_got_up or seat.is_empty():
		return {}
	# One of the mine's benches, which nobody built.
	if seat.has("stop"):
		var bench := Landings.seat(Session.state, seat.stop, seat.place) if place == Mine.IN_MINE and Homestead.where_of(Session.state, player) == Mine.IN_MINE else {}
		return bench.merged({"high": Landings.SEAT_HIGH}) if not bench.is_empty() else {}
	if not Session.state.builds.has(seat.id):
		return {}
	var build: Dictionary = Session.state.builds[seat.id]
	var out := Plot.seat(build, seat.place, seat.is_turned)
	out.at += Vector2.from_angle(out.facing) * SEATS[build.what][1]
	out.high = SEATS[build.what][0]
	return out


func is_seated() -> bool:
	return _people.has(Session.me) and not seat_of(Session.me).is_empty()


# I'm off before the host knows.
func get_up() -> void:
	if is_seated():
		_has_got_up = true
		Session.ask("get_up")


# I stand in front of the seat as far as anyone else knows, so that's where I'll get up.
func _take_seat() -> void:
	var seat := seat_of(Session.me)
	_holds_on = true
	facing = seat.facing
	var on: Dictionary = Session.state.people[Session.me].seat
	var front: Vector2 = seat.at + Vector2.from_angle(seat.facing) * OFF_BENCH if on.has("stop") else Plot.off_seat(Session.state.builds[on.id], seat, IN_FRONT)
	if Walking.is_free(front, blocked()) and Edges.is_clear(seat.at, front, blocked().edges):
		spot = front


static func _bed_of(person: Dictionary) -> Dictionary:
	return Session.state.builds.get(person.bed, {}) if person.asleep else {}


# Whether the keys are mine to walk with: nobody has them, or only build mode, which lets me.
func can_walk() -> bool:
	return keys.are_free() or lets_walk != null and keys.are_free_but(lets_walk)


# Where the keys I walk with point, on the screen. In build mode, Swap with walking has the Pan keys walk me instead.
func walking_keys() -> Vector2:
	return pans() if lets_walk != null and Keys.build_swap else wasd()


static func wasd() -> Vector2:
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


static func pans() -> Vector2:
	return Input.get_vector("pan_left", "pan_right", "pan_up", "pan_down")


func _walk(seconds: float) -> void:
	if is_seated():
		_slides_for = 0.0
		# Whoever walked up to it lets go first, or they'd be straight off again.
		var is_going := can_walk() and walking_keys() != Vector2.ZERO
		_holds_on = _holds_on and is_going
		if not is_going or _holds_on:
			return
		get_up()
	if not Walking.is_free(spot, blocked()):
		spot = spot.move_toward(Walking.way_out(spot, blocked()), GET_OUT_SPEED * seconds)
		return
	if not can_walk():
		_slide(seconds)
		return
	var keyed := walking_keys()
	var direction := Iso.map_direction(keyed) if looks_out == null else Vector2(-keyed.y, keyed.x).rotated(looks_out)
	if direction == Vector2.ZERO:
		direction = walks_on
	if direction == Vector2.ZERO:
		_slide(seconds)
		return
	_slides_for = 0.0
	# Too long in the dark, and my feet don't quite go where I send them. Never while I'm swinging.
	var how := _unsteady.step(seconds, Gloom.of(Session.state, Session.me), work == "")
	spot = Walking.step(spot, direction.rotated(how.veers), seconds, blocked(), walking_speed(Input.is_action_pressed("walk"), work != "", direction, facing) * minf(how.pace, Energy.pace(Session.state, Session.me)))
	walked = direction.angle()
	if work == "" and not aims_light and looks_out == null:
		facing = lerp_angle(facing, direction.angle(), 1.0 - exp(-TURN_SPEED * seconds))


# Staff want where I'm standing, so I'm nudged over to here, unless I walk off first. See Idlers.
func nudge(to: Vector2) -> void:
	_slides_to = to
	_slides_for = SLIDES_FOR


func _slide(seconds: float) -> void:
	if _slides_for <= 0.0:
		return
	_slides_for -= seconds
	var off := _slides_to - spot
	if off.length() < 0.02:
		_slides_for = 0.0
		return
	spot = Walking.step(spot, off.normalized(), minf(seconds, off.length() / SLIDE_SPEED), blocked(), SLIDE_SPEED)


# One more shape for whoever's waiting for theirs, and them dressed once they're all made.
func _dress_one() -> void:
	if _dressing.is_empty():
		return
	var player: String = _dressing.keys()[0]
	if not Session.state.get("people", {}).has(player):
		_dressing.erase(player)
		return
	var look: Dictionary = _dressing[player]
	if not PersonLook.is_ready(look):
		PersonLook.make_one(look)
	if PersonLook.is_ready(look):
		_dressing.erase(player)
		change(player)


# How fast I go with the keys. direction is on the map, and facing is where I look.
static func walking_speed(is_strolling: bool, is_working: bool, direction: Vector2, facing: float) -> float:
	if not is_working:
		return Walking.STROLL if is_strolling else Walking.SPEED
	var ahead := direction.normalized().dot(Vector2.from_angle(facing))
	return Walking.STROLL * lerpf(WORKS_ASIDE, 1.0, maxf(ahead, 0.0))


func _remove(player: String) -> void:
	_people[player].queue_free()
	_has_removed = true
	for list in [_people, _walks, _looks, _sliding, _bedding, _lay, _up_for_bed, _flights]:
		list.erase(player)


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
