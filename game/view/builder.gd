class_name Builder
extends RefCounted

# My character doing the jobs on my list: walking to a spot in reach of the first one it can do, then swinging the hammer,
# and asking the host as each blow lands. Whether a job's done is read from the land. An answer only says why it can't be.
# Only my own PC has one. In build mode it does the whole list. Out of it, only what's in the budget set as I left.

# Every so often, jobs waiting on something in the way try again.
const RETRY_SECONDS := 3.0
# A job done in one blow waits this long for its answer before swinging again, in case the answer was lost.
const ANSWER_SECONDS := 1.5
# Clearing a friend's plans: their planned builds are cleared this many a second.
const UNWANTS_A_SECOND := 5.0
# With nobody at the keyboard this long, my character stops, and the list waits. The last part of it counts down.
const IDLE_STOP := 300.0
const COUNTDOWN_SECONDS := 30.0
# What I've just planned in Build goes on the list as it arrives from the host, all of one drag together. Whatever hasn't
# arrived by now never will.
const EXPECT_SECONDS := 5.0
# How quickly my character turns to face the job.
const TURN_SPEED := 12.0
# Jobs done with one blow. Finishing a build takes as many as it has left, and so does working at a planned move.
const _ONE_BLOW := [Jobs.PIECE, Jobs.WANT, Jobs.TAKE_DOWN, Jobs.TAKE_PIECE, Jobs.CLEAR_SOIL, Jobs.UNPLAN]

# How long my character reaches into storage before taking from it, and how long the host's given to say it's come.
const FETCH_REACH := 0.4
const FETCH_LANDS := 3.0
# How long something that came to nothing isn't fetched again, unless what I carry of it changes first. Then the jobs
# waiting on it try again: room may have been made, or the storage filled.
const FETCH_RETRY := 20.0

var jobs := Jobs.new()
# How long since I last touched anything.
var idle := 0.0
# What the job sheet says under its title: the countdown, that it's stopped, or nothing.
var top_line := ""
# What my character's doing about the job it's on: walking or building.
var _doing := ""

var _session: Object
var _body: Object
var _blocked: Callable
# The job I'm on, by its serial, or -1.
var _serial := -1
var _route: Route = null
var _is_there := false
# How many times the walk's got stuck on this job.
var _stuck := 0
# Jobs that were too far, or behind a wall, and have had their one try from closer: {serial: true}.
var _closer := {}
# 1 as a swing starts, down to 0 as it ends, or 0 when not swinging.
var _swing := 0.0
var _has_hit := false
# Since the last blow landed. The host throws away one that comes sooner than a swing after the last, so the next swing
# waits for the hammer to be ready.
var _since_blow := 1000.0
# Waiting this long for a one-blow job's answer.
var _awaiting := 0.0
# The last heading I asked for, so it's never sent twice. null before the first.
var _heading: Variant = null
var _until_retry := RETRY_SECONDS
# A friend's planned builds to clear, and how long till the next.
var _unwants: Array = []
var _until_unwant := 0.0
# Taken over: nothing happens until I'm back in build mode.
var _is_held := false
# Asked to put back what I was carrying, once, till it's down.
var _putting_back := false
# Asked to pause for this step: I'm walking my character myself in Build.
var _is_paused := false
# Fetching what the job I'm on is short of, from storage too far from it (Jobs.fetch_for): {id, item, many, goals}, or {}.
var _fetch := {}
# What I was carrying of something when fetching it brought nothing, and how long till it's tried again: {item: [count,
# left]}. Till then, unless that count changes, it isn't fetched, so with no room my character doesn't walk back and forth.
var _no_fetch := {}
# A fetch asked for and not yet seen: {item, had, left}, had what I carried of it, left how long it's given.
var _landing := {}
# For a planned move, the end my character's way was found for: 0 where it is, 1 where it's going.
var _end := -1
# Plans I've asked for in Build and am waiting to see arrive, one for each drag or click:
# {pending: {match: job}, ready: [job], from, left: seconds}. A job here is {kind, place}.
var _batches: Array[Dictionary] = []


# session: anything with state, me and ask(action, args, tag). body: anything with spot, facing, held, held_count, work and
# pace. blocked gives the Obstacles to walk round.
func _init(session: Object, body: Object, blocked: Callable) -> void:
	_session = session
	_body = body
	_blocked = blocked


# While the day waits at dawn, there's no work, but whatever I'm carrying still goes back.
func step(seconds: float, in_build: bool, is_waiting := false) -> void:
	if not is_waiting:
		_step_jobs(seconds, in_build)
	_keep_or_put_back()


# Whatever I'm carrying goes back where it was: nothing on my jobs carries anything now, but a save from before may have
# my character holding something.
func _keep_or_put_back() -> void:
	var carried: int = _session.state.get("carrying", {}).get(_session.me, 0)
	if carried == 0:
		_putting_back = false
		return
	if not _putting_back:
		_putting_back = true
		_session.ask("carry", {"id": 0}, "carry")


# Called every frame while I'm walking my character myself in Build: it stops where it is and goes to no job, and carries on
# down the list once this isn't called.
func pause() -> void:
	_is_paused = true


func _step_jobs(seconds: float, in_build: bool) -> void:
	_step_batches(seconds)
	var is_paused := _is_paused
	_is_paused = false
	var state: Dictionary = _session.state
	var me: String = _session.me
	var person: Dictionary = state.get("people", {}).get(me, {})
	if person.is_empty() or person.get("asleep", false) or Rescue.is_out(person):
		_stop()
		top_line = ""
		return
	idle += seconds
	_since_blow += seconds
	var has_jobs := not jobs.list.is_empty()
	if idle >= IDLE_STOP:
		_stop()
		top_line = Jobs.STOPPED if has_jobs else ""
		return
	top_line = Jobs.COUNTDOWN % ceili(IDLE_STOP - idle) if has_jobs and idle >= IDLE_STOP - COUNTDOWN_SECONDS else ""
	if in_build:
		_is_held = false
	if _is_held:
		return
	if is_paused:
		_stop()
		return
	_until_retry -= seconds
	if _until_retry <= 0.0:
		_until_retry = RETRY_SECONDS
		jobs.wake(state, "timer", null, in_build)
	_step_unwants(seconds)
	_step_landing(state, me, seconds, in_build)
	if not _fetch.is_empty():
		_step_fetch(state, me, seconds)
		return
	var job := _pick(state, me, in_build)
	if not _fetch.is_empty():
		return
	if job.is_empty():
		_stop()
		return
	if job.serial != _serial:
		_start(state, job)
		if job.why != "":
			return
	if not _is_there:
		_walk(state, job, seconds)
		return
	_work(state, job, seconds)


# Answers from the host, by the tag each was asked with. Only an answer saying why not changes anything.
func hear(tag: String, why: String) -> void:
	if not tag.begins_with("job:"):
		return
	var serial := tag.trim_prefix("job:").to_int()
	var job := _job(serial)
	if job.is_empty():
		return
	if serial == _serial:
		_awaiting = 0.0
	var state: Dictionary = _session.state
	# The morning came while it was on its way. It's tried again once the day starts.
	if why == Homestead.NOT_STARTED:
		return
	if why == "":
		# Clearing plans only reaches so far from one spot: if some are left, my character walks on to them.
		if serial == _serial and job.kind == Jobs.UNPLAN and not Jobs.is_done(state, job):
			_find_way(state, job, _goals(state, job))
			_head_for(state, job)
		return
	if why in [Homestead.TOO_FAR, Homestead.BEHIND_WALL] and not _closer.has(serial):
		_closer[serial] = true
		if serial == _serial:
			_walk_closer(state, job, why)
		return
	job.why = Jobs.reason(state, _session.me, job, why)
	if serial == _serial:
		_let_go()


# Before planning in Build: these places are about to be planned, and become jobs once they're there, along with held,
# jobs for plans that are already there. All of them go on the list together, so a drag's floors still go before its walls.
func expect(kind: String, places: Array, from: Vector2, held := []) -> void:
	var batch := {"pending": {}, "ready": held.duplicate(), "from": from, "left": EXPECT_SECONDS}
	for place in places:
		var job := {"kind": kind, "place": place}
		batch.pending[_match(job)] = job
	_batches.append(batch)
	_settle()


# Something already there, clicked in Build: straight onto the list.
func add(kind: String, place: Dictionary, from: Vector2) -> void:
	jobs.add_batch(_session.state, [{"kind": kind, "place": place}], from)


# A planned build is known by what and where, which the host keeps as it was asked.
static func _match(job: Dictionary) -> String:
	if job.kind == Jobs.WANT:
		return "%s %s %s %s" % [job.kind, job.place.what, job.place.get("cell"), job.place.get("at")]
	return Jobs.key_of(job)


func _arrived(job: Dictionary) -> void:
	var key := _match(job)
	for batch in _batches:
		if batch.pending.has(key):
			batch.ready.append(batch.pending[key])
			batch.pending.erase(key)
			return


func _step_batches(seconds: float) -> void:
	for batch in _batches:
		batch.left -= seconds
	_settle()


# Each batch goes on the list once everything in it has arrived, or it's waited long enough.
func _settle() -> void:
	var left: Array[Dictionary] = []
	for batch in _batches:
		if batch.pending.is_empty() or batch.left <= 0.0:
			if not batch.ready.is_empty():
				jobs.add_batch(_session.state, batch.ready, batch.from)
		else:
			left.append(batch)
	_batches = left


# News from the host: what's done drops off the list, and what's waiting may be able to go on. What I planned in Build
# arriving goes on the list. on_build_side: in build mode, I'm on the Build side, not Plan, where a move is left for whoever
# does it.
func heard(change: Dictionary, in_build: bool, on_build_side := true) -> void:
	var state: Dictionary = _session.state
	match change.get("do", ""):
		# Before the list is pruned, or clearing their plans would look done.
		"renamed":
			jobs.renamed(change.from, change.to)
		"plans":
			if change.what != "" and change.by == _session.me:
				for at in change.list:
					_arrived({"kind": Jobs.PIECE, "place": {"at": at}})
		"wanted":
			if change.want != null and change.want.get("by", "") == _session.me:
				_arrived({"kind": Jobs.WANT, "place": Jobs.place_of(change.want)})
		# A move I've just planned in Build goes on my jobs. Only its planning is new: every swing at it is news too.
		"move_plan":
			if change.move != null and change.get("new", false) and change.move.by == _session.me and in_build and on_build_side:
				add(Jobs.SHIFT, {"move": change.id}, _body.spot)
		# What's moved has gone from where it was, and something else may have moved in there.
		"moved":
			jobs.drop_moved(state, change)
	_settle()
	jobs.prune(state)
	# All packed up: on to where it's going.
	var job := _job(_serial)
	if change.get("do", "") == "move_plan" and not job.is_empty() and job.kind == Jobs.SHIFT and job.place.move == change.id and Jobs.end_of(state, job) != _end:
		_swing = 0.0
		_closer.erase(_serial)
		_find_way(state, job, _goals(state, job))
	match change.get("do", ""):
		"piece", "wild", "plans", "roof", "unroof", "door", "soil", "garden", "wanted":
			jobs.wake(state, "land", null, in_build)
		"build":
			jobs.wake(state, "land", null, in_build)
			if change.build != null and change.build.has("slots"):
				jobs.wake(state, "goods", change.id, in_build)
		"person":
			if change.name == _session.me:
				jobs.wake(state, "goods", null, in_build)
		# Someone's swung at it: whatever it was waiting for, my job at it tries again.
		"move_plan":
			if in_build:
				for one in jobs.list:
					if one.kind == Jobs.SHIFT and one.place.move == change.id:
						one.why = ""
						one.erase("later")


# I've taken over: stop at once, and keep the list for when I'm back in build mode.
func take_over() -> void:
	_stop()
	_is_held = true


func forget() -> void:
	jobs.clear()
	_batches.clear()
	_closer.clear()
	_unwants.clear()
	_stop()


func touched() -> void:
	idle = 0.0


func is_working() -> bool:
	return _serial >= 0


# {serial: words} for the job my character's on, for the job sheet.
func doing() -> Dictionary:
	return {_serial: _doing} if _serial >= 0 and _doing != "" else {}


# The first job it can do now. One short of something is marked as waiting without asking the host.
func _pick(state: Dictionary, me: String, in_build: bool) -> Dictionary:
	# One try at a fetch each time, however many jobs are short.
	var has_tried := false
	while true:
		var i := jobs.next(state, me, not in_build, _serial)
		if i < 0:
			return {}
		var job: Dictionary = jobs.list[i]
		var why := Jobs.local_why(state, me, job)
		if why == "":
			return job
		job.why = Jobs.reason(state, me, job, why)
		if job.serial == _serial:
			_let_go()
		if not has_tried and job.why.ends_with(Jobs.FAR_STORAGE.trim_prefix("%s")):
			has_tried = true
			if _start_fetch(state, me, job, in_build):
				return {}
	return {}


# Off to storage for what the job's short of, if it's somewhere my character can get to and hasn't just been fetched.
func _start_fetch(state: Dictionary, me: String, job: Dictionary, in_build: bool) -> bool:
	if not _landing.is_empty():
		return false
	var skip := {}
	for item in _no_fetch:
		if _no_fetch[item][0] == Carry.count(state.people[me], item):
			skip[item] = true
	var errand := Jobs.fetch_for(state, me, job, jobs.list, _body.spot, _blocked.call(), in_build, skip)
	if errand.is_empty():
		return false
	errand.wait = FETCH_REACH
	_let_go()
	_fetch = errand
	_serial = job.serial
	_doing = Jobs.FETCHING % Things.ITEMS[errand.item].name.to_lower()
	_is_there = errand.goals.has(Vector2i(_body.spot.floor()))
	if not _is_there:
		_route = Route.find(_body.spot, errand.goals, _blocked.call())
		if _route == null:
			_fetch = {}
			_let_go()
			return false
	return true


func _step_fetch(state: Dictionary, me: String, seconds: float) -> void:
	var build: Dictionary = state.builds.get(_fetch.id, {})
	if build.is_empty() or Bag.count(build.get("slots", []), _fetch.item) == 0:
		_end_fetch()
		return
	if not _is_there:
		_body.work = ""
		var blocked: Obstacles = _blocked.call()
		_body.spot = _route.step(_body.spot, seconds, blocked)
		_body.facing = _route.facing
		if _route.is_there():
			_route = null
			_is_there = true
		elif _route.is_stuck():
			_route = Route.find(_body.spot, _fetch.goals, blocked)
			if _route == null:
				_end_fetch()
		return
	var middle := Plot.middle_of(build)
	_body.facing = (middle - _body.spot).angle()
	# A moment reaching in, so the host has heard where I'm standing.
	_fetch.wait -= seconds
	if _fetch.wait > 0.0:
		return
	# Out of every stack of it, till there's as many as the jobs want: as much as fits comes.
	_landing = {"item": _fetch.item, "had": Carry.count(state.people[me], _fetch.item), "left": FETCH_LANDS}
	var left: int = _fetch.many
	for slot in build.slots.size():
		var one: Variant = build.slots[slot]
		if left <= 0:
			break
		if one != null and one.item == _fetch.item:
			_session.ask("fetch", {"id": _fetch.id, "slot": slot, "many": mini(left, one.count)}, "fetch")
			left -= one.count
	_end_fetch()


# Whether a fetch has come. One that brings nothing stops fetching that till what I carry of it changes.
func _step_landing(state: Dictionary, me: String, seconds: float, in_build: bool) -> void:
	for item in _no_fetch.keys():
		_no_fetch[item][1] -= seconds
		if _no_fetch[item][1] <= 0.0:
			_no_fetch.erase(item)
			jobs.wake(state, "goods", null, in_build)
	if _landing.is_empty():
		return
	var now: int = Carry.count(state.people[me], _landing.item)
	if now > _landing.had:
		_no_fetch.erase(_landing.item)
		_landing = {}
		return
	_landing.left -= seconds
	if _landing.left <= 0.0:
		_no_fetch[_landing.item] = [now, FETCH_RETRY]
		_landing = {}


func _end_fetch() -> void:
	_fetch = {}
	_let_go()


func _start(state: Dictionary, job: Dictionary) -> void:
	_let_go()
	job.erase("later")
	_serial = job.serial
	_find_way(state, job, _goals(state, job))
	_head_for(state, job)


func _goals(state: Dictionary, job: Dictionary) -> Dictionary:
	if job.kind == Jobs.SHIFT:
		_end = Jobs.end_of(state, job)
	return Jobs.goals(state, job, _blocked.call(), _body.spot)


func _find_way(state: Dictionary, job: Dictionary, goals: Dictionary) -> void:
	_route = null
	var cell := Vector2i(_body.spot.floor())
	_is_there = goals.has(cell)
	# At a planned move, somewhere in the tile isn't enough: right by where it lands, my character's in its way.
	if _is_there and job.kind == Jobs.SHIFT and not Jobs.is_clear_of_move(state, job, _body.spot):
		_is_there = false
		var way: Array[Vector2] = [_body.spot, Vector2(cell) + Vector2.ONE * 0.5]
		_route = Route.new(way)
		return
	if _is_there:
		return
	_route = Route.find(_body.spot, goals, _blocked.call())
	if _route == null:
		_cant(job, Jobs.CANT_GET_THERE)


# Too far, or there's a wall in the way, from where it's standing: once, it tries from somewhere closer.
func _walk_closer(state: Dictionary, job: Dictionary, why: String) -> void:
	var middle := Jobs.middle(state, job)
	var now: float = _body.spot.distance_to(middle)
	var goals := _goals(state, job)
	for cell in goals.keys():
		if (Vector2(cell) + Vector2.ONE * 0.5).distance_to(middle) >= now - 0.5:
			goals.erase(cell)
	if goals.is_empty():
		_cant(job, Jobs.reason(state, _session.me, job, why))
		return
	_swing = 0.0
	_body.work = ""
	_find_way(state, job, goals)


func _walk(state: Dictionary, job: Dictionary, seconds: float) -> void:
	_doing = Jobs.WALKING
	_body.work = ""
	var blocked: Obstacles = _blocked.call()
	_body.spot = _route.step(_body.spot, seconds, blocked)
	_body.facing = _route.facing
	if _route.is_there():
		_route = null
		_is_there = true
	elif _route.is_stuck():
		_stuck += 1
		if _stuck >= 2:
			_cant(job, Jobs.CANT_GET_THERE)
			return
		_find_way(state, job, _goals(state, job))


func _work(state: Dictionary, job: Dictionary, seconds: float) -> void:
	_doing = Jobs.BUILDING
	_awaiting -= seconds
	var person: Dictionary = state.people[_session.me]
	var pace := Homestead.swing_seconds(person, state.hour)
	if _swing <= 0.0:
		# Landing at LANDS through the swing, a full swing after the last blow.
		if _awaiting > 0.0 or Jobs.is_done(state, job) or _since_blow < pace * (1.0 - Moves.LANDS):
			_body.work = ""
			return
		_swing = 1.0
		_has_hit = false
	_body.work = "hammer"
	_body.held = Things.HAMMER
	_body.held_count = 1
	_body.pace = pace
	var middle := Jobs.middle(state, job)
	if middle.distance_to(_body.spot) > 0.05:
		_body.facing = lerp_angle(_body.facing, (middle - _body.spot).angle(), 1.0 - exp(-TURN_SPEED * seconds))
	_swing -= seconds / _body.pace
	if not _has_hit and _swing <= 1.0 - Moves.LANDS:
		_has_hit = true
		_since_blow = 0.0
		if _body.has_method("land_mine"):
			_body.land_mine()
		_ask(state, job)
		if job.kind in _ONE_BLOW:
			_awaiting = ANSWER_SECONDS
	_swing = maxf(_swing, 0.0)


func _ask(state: Dictionary, job: Dictionary) -> void:
	var tag := "job:%d" % job.serial
	var place: Dictionary = job.place
	match job.kind:
		Jobs.PIECE:
			_session.ask("build_piece", {"at": place.at}, tag)
		Jobs.TAKE_PIECE:
			_session.ask("take_piece", {"at": place.at}, tag)
		Jobs.WANT:
			_session.ask("start", {"id": Jobs.id_of(state, job)}, tag)
		Jobs.FINISH:
			_session.ask("hammer", {"id": Jobs.id_of(state, job)}, tag)
		Jobs.TAKE_DOWN:
			_session.ask("take_down", {"id": Jobs.id_of(state, job)}, tag)
		Jobs.SHIFT:
			_session.ask("work_move", {"id": place.move}, tag)
		Jobs.CLEAR_SOIL:
			_session.ask("clear_soil", {"cell": place.cell, "what": place.what}, tag)
		Jobs.UNPLAN:
			var rect: Rect2i = place.rect
			_session.ask("unplan", {"from": rect.position, "to": rect.end - Vector2i.ONE, "who": place.who}, tag)
			for id in Jobs._friends_wants_in(state, place):
				if Plot.far_from(_body.spot, Plot.area(state.wanted[id])) <= Homestead.BUILD_REACH and not id in _unwants:
					_unwants.append(id)


func _step_unwants(seconds: float) -> void:
	_until_unwant -= seconds
	if _unwants.is_empty() or _until_unwant > 0.0:
		return
	_until_unwant = 1.0 / UNWANTS_A_SECOND
	_session.ask("unwant", {"id": _unwants.pop_front()}, "unwant")


# Friends see where I'm going: the piece, the build or the soil.
func _head_for(state: Dictionary, job: Dictionary) -> void:
	var place: Dictionary = job.place
	match job.kind:
		Jobs.PIECE, Jobs.TAKE_PIECE:
			_head({"at": place.at})
		Jobs.CLEAR_SOIL:
			_head({"cell": place.cell})
		Jobs.UNPLAN:
			var middle := Jobs.middle(state, job)
			var best := {}
			var far := INF
			for at in Jobs._friends_plans_in(state, place):
				if Edges.middle(at).distance_to(middle) < far:
					far = Edges.middle(at).distance_to(middle)
					best = {"at": at}
			if best.is_empty():
				for id in Jobs._friends_wants_in(state, place):
					best = {"id": id}
			_head(best)
		_:
			var id := Jobs.id_of(state, job)
			_head({"id": id} if id != 0 else {})


func _head(to: Dictionary) -> void:
	if _heading != null and _heading == to:
		return
	if _heading == null and to.is_empty():
		_heading = to
		return
	_heading = to
	_session.ask("heading", to, "heading")


func _cant(job: Dictionary, why: String) -> void:
	job.why = why
	_let_go()


# Off this job, onto whatever's next. Only a job's own swing stops: with none on, what I'm swinging myself is mine.
func _let_go() -> void:
	if _serial >= 0:
		_body.work = ""
	_serial = -1
	_route = null
	_is_there = false
	_stuck = 0
	_swing = 0.0
	_awaiting = 0.0
	_doing = ""
	_end = -1


func _stop() -> void:
	_fetch = {}
	_let_go()
	_head({})


func _job(serial: int) -> Dictionary:
	for job in jobs.list:
		if job.serial == serial:
			return job
	return {}
