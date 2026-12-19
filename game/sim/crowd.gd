class_name Crowd
extends RefCounted

# Strangers and staff stepping round each other on the host. Each keeps to their own left, as on a footpath, and makes way for
# us. Nobody waits for good: whoever's held up by someone who isn't going anywhere walks through after a while, as everyone
# used to, and whoever's held up by someone walking asks for another way round.
#
# A walker's way goes from the middle of one cell to the middle of the next. aside is how far they've stepped off it, so the
# way is followed at at - aside.

# Two people's widths, from middle to middle.
const APART := 0.56
# How much room is left for one of us.
const PLAYER_ROOM := 0.9
# Before a player's name, for who someone's held up by or walking through.
const PLAYER := "player "
# How far ahead they look for someone in the way.
const LOOKS_AHEAD := 0.9
# How far they step aside for someone who steps aside too. For someone who doesn't, as far as it takes, up to their room.
const SIDESTEP := 0.3
# Held up by someone walking this long, they look for another way round. By anyone this long, they walk through.
const BACKS_OFF_AFTER := 1.0
const PASSES_AFTER := 2.0
# The host only hears where we are now and then, so it guesses this many seconds on.
const GUESSES_AHEAD := 0.35
# How quickly they step aside and back, in cells a second.
const STEPS_ASIDE := 2.5
# Never this close to a vehicle by stepping aside.
const CLEAR_OF_VEHICLES := 0.5
# Vehicles' bodies are kept by the squares of this many tiles a side that anyone this close to them is in.
const BOX_SQUARES := 8.0
const NO_BOXES := []
# Getting no further than this from where they were in a frame, anything moving within an elbow of where they get to is
# within CLEAR_OF_VEHICLES of where they were.
const NEAR_ENOUGH := CLEAR_OF_VEHICLES - Walking.ELBOW - 0.01
# Held up by someone walking for this long, they walk through too, so nobody's ever stuck.
const GIVES_UP_AFTER := 4.0
# How far from the middle of a cell they start curving into a turn there, and come out of it. Under half a cell, so the curve
# stays in that cell.
const ROUNDS := 0.4

# {name: {at, heading, changed}} for us, at the stop.
var _players := {}
var _time := 0.0
# Who's asked for another way round, first first, and whether one's been given this frame.
var _asked: Array = []
var _given := false
# Everyone about and every vehicle's box, worked out once a frame rather than once for each walker. Each of everyone has the
# one it's of, so where they are is always where they are now.
var _everyone: Variant = null
var _everyone_from := 0
var _boxes: Variant = null
# Of those, the cars moving in a car park, turning in or backing out, by square as the rest: {square: [Box, ...]}.
var _moving := {}


func new_frame(seconds := 1.0 / 60.0) -> void:
	_time += seconds
	_given = false
	_everyone = null
	_boxes = null


# A player's new name, here and with whoever's held up by them or walking through them. walkers are everyone who steps round
# each other.
func rename(from: String, to: String, walkers: Array) -> void:
	People.rekey(_players, from, to)
	_everyone = null
	for walker: Dictionary in walkers:
		for field in ["held_by", "through"]:
			if walker.get(field, "") == PLAYER + from:
				walker[field] = PLAYER + to


# Where each of us is now: {name: spot}. Which way we're going is guessed from how far we've come since we were last heard of
# somewhere else.
func players_at(spots: Dictionary) -> void:
	for name in _players.keys():
		if not spots.has(name):
			_players.erase(name)
	for name in spots:
		var spot: Vector2 = spots[name]
		var was: Dictionary = _players.get(name, {})
		if was.is_empty():
			_players[name] = {"at": spot, "heading": Vector2.ZERO, "changed": _time}
		elif spot != was.at:
			was.heading = (spot - was.at) / maxf(_time - was.changed, 1.0 / 60.0)
			was.at = spot
			was.changed = _time


func ask_reroute(id: int) -> void:
	if not id in _asked:
		_asked.append(id)


# Whoever's next for another way round, or null. One a frame, for everyone.
func reroute_next() -> Variant:
	if _given or _asked.is_empty():
		return null
	_given = true
	return _asked.pop_front()


# Where someone walking moves to this frame, on their way to to, the middle of their next cell. others is everyone else at the
# stop who stands somewhere: strangers and staff, walking or not. Keeps their held and aside up to date.
func next_spot(me: Dictionary, to: Vector2, speed: float, seconds: float, others: Array, blocked: Obstacles, vehicles: Array) -> Vector2:
	var aside: Vector2 = me.get("aside", Vector2.ZERO)
	var on_way: Vector2 = me.at - aside
	var along := to - on_way
	var ahead := along.normalized() if along.length() > 0.001 else Vector2.from_angle(me.get("facing", 0.0))
	# Straight on, for working out who's in the way, or along the corner they're going round.
	var next_on_way := on_way.move_toward(to, speed * seconds)
	var corner := _corner_now(me, on_way, to)
	if not corner.is_empty():
		ahead = _heading(corner, corner.s).normalized()
		next_on_way = _bend(corner, minf(corner.s + speed * seconds / corner.long, 1.0))
	var left := Vector2(ahead.y, -ahead.x)
	if _boxes == null:
		_moving = {}
		_boxes = _boxes_of(vehicles, _moving)
	var boxes: Dictionary = _boxes
	var other := _in_the_way(me, ahead, left, others)
	var wanted := Vector2.ZERO
	var is_held := false
	if not other.is_empty():
		var goes_first := _goes_first(me, other, on_way, ahead, blocked, boxes)
		# Whoever waits steps aside where they are. Whoever goes on steps aside a little further along, if there's room.
		var from := next_on_way if goes_first else on_way
		var far: float = other.room
		wanted = _aside_for(me.at, aside, other, left, far, from, ahead, blocked, boxes)
		if not goes_first and other.forward > 0.0:
			var then := next_on_way + aside.move_toward(wanted, STEPS_ASIDE * seconds)
			is_held = then.distance_to(other.at) < minf(other.room, APART) + 0.02 and then.distance_to(other.at) < me.at.distance_to(other.at) + 0.001
	me.held = me.get("held", 0.0) + seconds if is_held else 0.0
	if is_held:
		me.held_by = other.key
		me.held_at = other.at
		if other.is_walking and me.held >= BACKS_OFF_AFTER:
			ask_reroute(me.id)
		if me.held >= (GIVES_UP_AFTER if other.is_walking else PASSES_AFTER):
			# Through they go, as everyone used to, until they're past.
			me.through = other.key
			me.held = 0.0
	elif other.is_empty():
		me.erase("held_by")
	var walks := 0.0 if is_held else speed * seconds
	# Into a car turning in or backing out, they only go on as far as they can slide round it, and then step aside the rest.
	# Their way doesn't go on into it either, so they're never stepped aside far from it: they wait for the car to go.
	var is_pinned := false
	if walks > 0.0 and not _moving.is_empty():
		var probe := next_on_way + aside.move_toward(wanted, STEPS_ASIDE * seconds)
		if _is_moving_near(probe, me.at):
			var slid := _off_moving(probe, me.at, blocked)
			if slid != probe:
				walks = clampf((slid - me.at).dot(ahead), 0.0, walks)
		var next := on_way.move_toward(to, walks)
		if walks > 0.0 and _is_moving_near(next, on_way) and _is_into_moving(next, on_way):
			walks = 0.0
		is_pinned = walks <= 0.0
	# Held up by a car like that, they're as good as standing still, so it can ask them to step aside.
	if is_pinned:
		me.pinned = true
	else:
		me.erase("pinned")
	next_on_way = _along_way(me, on_way, to, walks)
	var new_aside := aside.move_toward(wanted, STEPS_ASIDE * seconds)
	if not _is_clear(next_on_way + new_aside, next_on_way, blocked, boxes):
		new_aside = aside if _is_clear(next_on_way + aside, next_on_way, blocked, boxes) else Vector2.ZERO
	var spot := next_on_way + new_aside
	if _is_moving_near(spot, me.at):
		spot = _off_moving(spot, me.at, blocked)
		new_aside = spot - next_on_way
	me.aside = new_aside
	return spot


# Whether a car turning in or backing out could be within an elbow of spot, going from from. Most walkers have none in
# their square, and with none there, there's none within CLEAR_OF_VEHICLES of them, so none near anywhere they get to
# close by.
func _is_moving_near(spot: Vector2, from: Vector2) -> bool:
	if _moving.is_empty():
		return false
	return _moving.has(Vector2i((from / BOX_SQUARES).floor())) or spot.distance_squared_to(from) > NEAR_ENOUGH * NEAR_ENOUGH


# Whether spot's inside a car turning into a space or backing out, and from isn't.
func _is_into_moving(spot: Vector2, from: Vector2) -> bool:
	for box: Box in _moving.get(Vector2i((spot / BOX_SQUARES).floor()), NO_BOXES):
		# Further from its middle than its corners, it's outside it.
		if box.middle.distance_squared_to(spot) > box.half.length_squared():
			continue
		if box.far_from(spot) <= 0.0 and box.far_from(from) > 0.0:
			return true
	return false


# Never into a car turning into a space or backing out: going nearer one than an elbow, they slide straight away from its
# side to an elbow from it, so they go round it. If that's not open ground, or they'd be inside it, they stay where they
# are. A car coming at them is left to stop for them.
func _off_moving(spot: Vector2, from: Vector2, blocked: Obstacles) -> Vector2:
	var is_slid := false
	for again in 3:
		var is_clear := true
		for box: Box in _moving.get(Vector2i((spot / BOX_SQUARES).floor()), NO_BOXES):
			# Further than an elbow past its corners from its middle, it's more than an elbow from it.
			var reach := box.half.length() + Walking.ELBOW
			if box.middle.distance_squared_to(spot) > reach * reach:
				continue
			var nearest := box.nearest(spot)
			var far := spot.distance_to(nearest)
			if far >= Walking.ELBOW or far >= box.far_from(from):
				continue
			if far <= 0.0:
				return from
			spot = nearest + (spot - nearest) / far * (Walking.ELBOW + Walking.CLOSE)
			is_clear = false
			is_slid = true
		if is_clear:
			break
	return spot if not is_slid or Walking.is_free(spot, blocked) else from


# Along their way by far, curving round a corner rather than turning on the spot. Where they get to on the way. Once round,
# the corner's cell is done with.
func _along_way(me: Dictionary, on_way: Vector2, to: Vector2, far: float) -> Vector2:
	var corner := _corner_now(me, on_way, to)
	if corner.is_empty() and far > 0.0 and me.get("way", []).size() >= 2:
		var next: Vector2 = Vector2(me.way[1]) + Vector2.ONE * 0.5
		var near := on_way.distance_to(to)
		var into := (to - on_way).normalized()
		var out := (next - to).normalized()
		if near <= ROUNDS and near > 0.02 and absf(into.angle_to(out)) > 0.05:
			corner = {"a": on_way, "c": to, "b": to + out * near, "s": 0.0}
			corner.long = _bend(corner, 0.25).distance_to(on_way) + _bend(corner, 0.5).distance_to(_bend(corner, 0.25)) \
				+ _bend(corner, 0.75).distance_to(_bend(corner, 0.5)) + corner.b.distance_to(_bend(corner, 0.75))
			me.corner = corner
	if corner.is_empty():
		return on_way.move_toward(to, far)
	corner.s = minf(corner.s + far / corner.long, 1.0)
	var spot := _bend(corner, corner.s)
	me.facing = _heading(corner, corner.s).angle()
	if corner.s >= 1.0:
		me.erase("corner")
		me.way.pop_front()
	return spot


# The corner they're partway round, or nothing. Gone somewhere else since, or put somewhere, it's straight on from here.
static func _corner_now(me: Dictionary, on_way: Vector2, to: Vector2) -> Dictionary:
	var corner: Dictionary = me.get("corner", {})
	if not corner.is_empty() and (corner.c != to or _bend(corner, corner.s).distance_to(on_way) > 0.05):
		me.erase("corner")
		return {}
	return corner


# Which way they're going partway round a corner. Never nothing: the corner always turns.
static func _heading(corner: Dictionary, s: float) -> Vector2:
	return 2.0 * (1.0 - s) * (corner.c - corner.a) + 2.0 * s * (corner.b - corner.c)


# Partway round a corner, from 0 to 1: in towards its middle and out again.
static func _bend(corner: Dictionary, s: float) -> Vector2:
	return (1.0 - s) * (1.0 - s) * corner.a + 2.0 * (1.0 - s) * s * corner.c + s * s * corner.b


# At the end of their way, they're back in the middle of it: they've eased back as they slowed.
static func arrived(one: Dictionary) -> void:
	if one.way.is_empty() and one.has("aside"):
		one.at -= one.aside
		one.aside = Vector2.ZERO


# The nearest of anyone ahead in the way, as {key, at, room, is_walking, steps_aside, is_player, is_staff, id}, or {}.
func _in_the_way(me: Dictionary, ahead: Vector2, left: Vector2, others: Array) -> Dictionary:
	var nearest := {}
	var through: Variant = me.get("through")
	var still_through := false
	var my_line := _line_of(me)
	var is_straight: bool = me.get("aside", Vector2.ZERO).length() < 0.001
	var reach := LOOKS_AHEAD + PLAYER_ROOM
	for one in _everyone_of(others):
		if one.id == me.id and not one.is_player:
			continue
		var at: Vector2 = one.of.at if one.of != null else one.at
		var to: Vector2 = at - me.at
		# Too far off to matter, which is most of them.
		if absf(to.x) > reach or absf(to.y) > reach:
			continue
		var forward := to.dot(ahead)
		var across := to.dot(left)
		if one.key == through and to.length() < LOOKS_AHEAD + one.room:
			still_through = true
			continue
		# In the same queue, they're moving up, not in the way.
		if my_line != 0 and one.line == my_line:
			continue
		# Ahead, or still beside them: they stay stepped aside until they're past. Someone just behind who they aren't
		# stepping round is following them, which round a corner can look like beside.
		if forward <= -one.room or forward > LOOKS_AHEAD + one.room or absf(across) >= one.room:
			continue
		if forward < 0.0 and is_straight:
			continue
		if nearest.is_empty() or forward < nearest.forward:
			nearest = one.merged({"forward": forward, "across": across, "at": at, "narrow": one.of.get("narrow", false) if one.of != null else false})
	if not still_through:
		me.erase("through")
	return nearest


func _everyone_of(others: Array) -> Array:
	if _everyone != null and _everyone_from == others.size():
		return _everyone
	var out := []
	for name in _players:
		var one: Dictionary = _players[name]
		# Not heard of anywhere new for a while, they've stopped.
		var heading: Vector2 = Vector2.ZERO if _time - one.changed > 0.5 else one.heading
		out.append({"key": PLAYER + name, "of": null, "at": one.at + heading * GUESSES_AHEAD, "room": PLAYER_ROOM, "is_walking": heading != Vector2.ZERO, "steps_aside": false, "is_player": true, "is_staff": false, "id": -1, "line": 0})
	for one in others:
		if not one.has("at"):
			continue
		var is_walking: bool = not one.get("way", []).is_empty() and one.get("wait", 0.0) <= 0.0 and one.get("doing", "") != "sitting"
		out.append({"key": str(one.id), "of": one, "room": APART, "is_walking": is_walking, "steps_aside": is_walking, "is_player": false, "is_staff": one.has("name"), "id": one.id, "line": _line_of(one)})
	_everyone = out
	_everyone_from = others.size()
	return out


static func _line_of(one: Dictionary) -> int:
	return one.get("counter", 0) if one.get("doing", "") in ["to_queue", "queued"] else 0


# Whether I go on while they wait. Players always go first, then staff, then whoever's somewhere they can't step aside, then
# the lower number. Nobody goes first past someone who isn't walking: they wait, and walk through after a while.
func _goes_first(me: Dictionary, other: Dictionary, on_way: Vector2, ahead: Vector2, blocked: Obstacles, boxes: Dictionary) -> bool:
	var left := Vector2(ahead.y, -ahead.x)
	var is_narrow := not _is_clear(on_way + left * SIDESTEP, on_way, blocked, boxes) and not _is_clear(on_way - left * SIDESTEP, on_way, blocked, boxes)
	me.narrow = is_narrow
	if other.is_player or not other.is_walking:
		return false
	var is_staff: bool = me.has("name")
	if is_staff != other.is_staff:
		return is_staff
	if is_narrow != other.narrow:
		return is_narrow
	return me.id < other.id


# Where to step aside to: to their own left, or to the right if they're already on the left, or if that's blocked, or nowhere.
func _aside_for(at: Vector2, aside: Vector2, other: Dictionary, left: Vector2, far: float, from: Vector2, ahead: Vector2, blocked: Obstacles, boxes: Dictionary) -> Vector2:
	var across: float = (other.at - at).dot(left)
	var now := aside.dot(left)
	var sides := [1.0, -1.0] if across <= 0.05 else [-1.0, 1.0]
	for side in sides:
		# Both stepping aside, each goes their own way, half each. Otherwise far enough across that they're room apart, as
		# far as they'll go.
		var wanted: float = side * SIDESTEP if other.steps_aside else clampf(now + across + side * other.room, -far, far)
		var spot := left * wanted
		if signf(wanted) != side:
			continue
		# Room there, and a little further on.
		if _is_clear(from + spot, from, blocked, boxes) and _is_clear(from + ahead * 0.5 + spot, from + ahead * 0.5, blocked, boxes):
			return spot
	return Vector2.ZERO


# Whether someone can stand at spot, stepped aside from on_way: on open ground, and no nearer any vehicle than they'd be anyway.
static func _is_clear(spot: Vector2, on_way: Vector2, blocked: Obstacles, boxes: Dictionary) -> bool:
	if spot.is_equal_approx(on_way):
		return true
	if not Walking.is_free(spot, blocked) and Walking.is_free(on_way, blocked):
		return false
	for box: Box in boxes.get(Vector2i((spot / BOX_SQUARES).floor()), NO_BOXES):
		var far := box.far_from(spot)
		if far < CLEAR_OF_VEHICLES and far < box.far_from(on_way):
			return false
	return true


# The vehicles' bodies, turned the way they face, by the squares that anyone within CLEAR_OF_VEHICLES of them is in:
# {square: [Box, ...]}. Cars in spaces are left out: they're in the way already (Obstacles' cars). Those of cars turning
# into a space or backing out go in moving too, by the same squares.
static func _boxes_of(vehicles: Array, moving := {}) -> Dictionary:
	var out := {}
	for one in vehicles:
		if one.has("x") and one.has("y") and one.get("doing", -1) != Traffic.IN_SPACE:
			var box := Box.of(Vector2(one.x, one.y), Vector2(Traffic.LENGTHS.get(one.kind, 3.0), Traffic.HALF_WIDE * 2.0), one.get("facing", 0.0))
			var reach := Vector2.ONE * (box.half.x + box.half.y + CLEAR_OF_VEHICLES)
			var from := Vector2i(((box.middle - reach) / BOX_SQUARES).floor())
			var to := Vector2i(((box.middle + reach) / BOX_SQUARES).floor())
			var is_moving: bool = one.get("doing", -1) in [Traffic.TURNING_IN, Traffic.BACKING_OUT]
			for y in range(from.y, to.y + 1):
				for x in range(from.x, to.x + 1):
					out.get_or_add(Vector2i(x, y), []).append(box)
					if is_moving:
						moving.get_or_add(Vector2i(x, y), []).append(box)
	return out
