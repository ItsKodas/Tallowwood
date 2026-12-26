class_name Builder
extends RefCounted

# My character doing the jobs on my list: walking to a spot in reach of the first one it can do, then swinging the hammer,
# and asking the host as each blow lands. Whether a job's done is read from the land. An answer only says why it can't be.
# Only my own PC has one. In build mode it does the whole list. Out of it, only what's in the budget set as I left.

# Every so often, jobs that are held up try again, wherever they are, waiting twice as long after each time, up to the most,
# till a job's done. One the host's turned down waits its own while (Jobs.turned_down). What's seen from here is looked at
# every time.
const RETRY_SECONDS := 3.0
const RETRY_MOST := 24.0
# A car's still backing out as its space is given up, so what it was in the way of tries again this many times after.
const CAR_RETRIES := 3
# Whether a job with cars parked in the way of it has its try at squeezing past them to come, or has had it.
const TRYING := "trying"
const TRIED := "tried"
# How long planning a way may take out of one frame, in millionths of a second. A long one goes on over the next few.
const PLANNING_USEC := 4000
# How many jobs on the list are looked at in one frame to find one that can be done. The rest wait for the next.
const LOOKS := 8
# A job done in one blow waits this long for its answer before swinging again, in case the answer was lost.
const ANSWER_SECONDS := 1.5
# With nobody at the keyboard this long, my character stops, and the list waits. The last part of it counts down.
const IDLE_STOP := 300.0
const COUNTDOWN_SECONDS := 30.0
# What I've just put down goes on the list as it arrives from the host, all of one drag together. Whatever hasn't
# arrived by now never will.
const EXPECT_SECONDS := 5.0
# How quickly my character turns to face the job.
const TURN_SPEED := 12.0
# Jobs done with one blow. Finishing a build takes as many as it has left, and so does working at a planned move.
const _ONE_BLOW := [Jobs.PIECE, Jobs.WANT, Jobs.TAKE_DOWN, Jobs.TAKE_PIECE, Jobs.CLEAR_SOIL]
# The news that can mean a job's done. The rest never has the whole list looked over.
const _ENDS := ["build", "wanted", "piece", "plans", "soil", "garden", "move_plan", "moved"]

const _EVERYWHERE := Rect2i(0, -Plot.VERGE, Plot.SIZE.x, Plot.SIZE.y + Plot.VERGE)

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
# The way there, while it's still being worked out.
var _planning: Route.Planning = null
# Whether it's planning a second time, as the land changed during the first.
var _is_second_look := false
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
var _until_look := RETRY_SECONDS
var _until_retry := RETRY_SECONDS
var _retry_every := RETRY_SECONDS
# {tiles: how many more tries} for the spaces cars have just left.
var _leaving := {}
# {id: tiles} for everything built and planned, as news of something going doesn't say where it was. null till it's wanted.
var _tiles: Variant = null
# Where everyone else is standing. Main sets it.
var others := func() -> Array: return []
# What's in the way with the parked cars in it too (_around), and what it was made from. null once a car's come or gone.
var _with_cars: Obstacles = null
var _without_cars: Obstacles = null
# What I was carrying when jobs short of something last tried again.
var _carried := 0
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
# Plans I've asked for in build mode and am waiting to see arrive, one for each drag or click:
# {pending: {match: job}, ready: [job], from, left: seconds}. A job here is {kind, place}.
var _batches: Array[Dictionary] = []
# Whether my own plans from before I joined have gone on the list (take_up).
var _has_taken_up := false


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
	if _tiles == null:
		_tiles = {}
		for all in [state.get("builds", {}), state.get("wanted", {})]:
			for id: int in all:
				_tiles[id] = Plot.area(all[id])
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
	_until_look -= seconds
	if _until_look <= 0.0:
		_until_look = RETRY_SECONDS
		jobs.wake(state, "look", null, in_build)
		if in_build:
			jobs.pass_time(RETRY_SECONDS)
		for tiles: Rect2i in _leaving.keys():
			jobs.wake(state, "land", tiles, in_build, _body.spot)
			_leaving[tiles] -= 1
			if _leaving[tiles] <= 0:
				_leaving.erase(tiles)
	_until_retry -= seconds
	if _until_retry <= 0.0:
		_retry_every = minf(_retry_every * 2.0, RETRY_MOST)
		_until_retry = _retry_every
		jobs.wake(state, "land", null, in_build)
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
		return
	if why in [Homestead.TOO_FAR, Homestead.BEHIND_WALL] and not _closer.has(serial):
		_closer[serial] = true
		if serial == _serial:
			_walk_closer(state, job, why)
		return
	var is_news: bool = job.why == ""
	job.why = Jobs.reason(state, _session.me, job, why)
	if is_news:
		Jobs.turned_down(job)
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


# The first time I open build mode after joining: what I put down before and nobody's finished goes back on my list, as the list
# isn't saved. Only that once, so what I drop from the list stays off it.
func take_up() -> void:
	if _has_taken_up:
		return
	_has_taken_up = true
	var state: Dictionary = _session.state
	var is_mine := func(one: Dictionary) -> bool: return one.get("by", "") is String and one.get("by", "") == _session.me
	var left := []
	for at in state.get("plans", {}):
		if is_mine.call(state.plans[at]):
			left.append({"kind": Jobs.PIECE, "place": {"at": at}})
	for id in state.get("wanted", {}):
		if is_mine.call(state.wanted[id]):
			left.append({"kind": Jobs.WANT, "place": Jobs.place_of(state.wanted[id])})
	for id in state.get("builds", {}):
		if state.builds[id].get("left", 0) > 0 and is_mine.call(state.builds[id]):
			left.append({"kind": Jobs.FINISH, "place": Jobs.place_of(state.builds[id])})
	for id in state.get("moves", {}):
		if is_mine.call(state.moves[id]):
			left.append({"kind": Jobs.SHIFT, "place": {"move": id}})
	jobs.add_batch(state, left, _body.spot)


# Something already there, clicked in build mode: straight onto the list.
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
# arriving goes on the list.
func heard(change: Dictionary, in_build: bool) -> void:
	var state: Dictionary = _session.state
	match change.get("do", ""):
		"plans":
			if change.what != "" and change.by == _session.me:
				for at in change.list:
					_arrived({"kind": Jobs.PIECE, "place": {"at": at}})
		"wanted":
			if change.want != null and change.want.get("by", "") == _session.me:
				_arrived({"kind": Jobs.WANT, "place": Jobs.place_of(change.want)})
		# A move I've just planned in Build goes on my jobs. Only its planning is new: every swing at it is news too.
		"move_plan":
			if change.move != null and change.get("new", false) and change.move.by == _session.me and in_build:
				add(Jobs.SHIFT, {"move": change.id}, _body.spot)
		# Something up on a top or a ledge is never planned (Carpentry.want), so it's down already, but still to be finished.
		"placed":
			var up: Dictionary = state.builds.get(change.id, {})
			if in_build and change.get("is_new", false) and change.by == _session.me and Tops.is_up(up) and up.left > 0:
				add(Jobs.FINISH, Jobs.place_of(up), _body.spot)
		# What's moved has gone from where it was, and something else may have moved in there.
		"moved":
			jobs.drop_moved(state, change)
	_settle()
	if change.get("do", "") in _ENDS:
		var before := jobs.list.size()
		jobs.prune(state)
		if jobs.list.size() < before:
			_retry_soon()
	# All packed up: on to where it's going.
	var job := _job(_serial)
	if change.get("do", "") == "move_plan" and not job.is_empty() and job.kind == Jobs.SHIFT and job.place.move == change.id and Jobs.end_of(state, job) != _end:
		_swing = 0.0
		_closer.erase(_serial)
		_find_way(state, job, _goals(state, job))
	for tiles in _changed_tiles(change):
		jobs.wake(state, "land", tiles, in_build, _body.spot)
	match change.get("do", ""):
		"build":
			if change.build != null and change.build.has("slots"):
				jobs.wake(state, "goods", change.id, in_build, _body.spot, _session.me)
		"in_space":
			_with_cars = null
			if change.car.is_empty():
				var tiles: Rect2i = _EVERYWHERE if change.space == 0 or _tiles == null else _tiles.get(change.space, Rect2i()).grow(Jobs.NEAR)
				for one in jobs.list:
					if Jobs.is_near(state, one, tiles):
						one.erase("squeeze")
				jobs.wake(state, "land", tiles, in_build, _body.spot)
				_leaving[tiles] = CAR_RETRIES
		"person":
			if change.name == _session.me:
				var person: Dictionary = change.get("person", {})
				var carried := [person.get("bar"), person.get("pack")].hash()
				if carried != _carried:
					_carried = carried
					jobs.wake(state, "goods", null, in_build, _body.spot, _session.me)
		# Someone's swung at it: whatever it was waiting for, my job at it tries again.
		"move_plan":
			if change.move == null:
				_retry_soon()
			if in_build:
				for one in jobs.list:
					if one.kind == Jobs.SHIFT and one.place.move == change.id:
						one.why = ""
						for field in ["later", "wait", "left"]:
							one.erase(field)


# I've taken over: stop at once, and keep the list for when I'm back in build mode.
func take_over() -> void:
	_stop()
	_is_held = true


func forget() -> void:
	_has_taken_up = false
	_with_cars = null
	_leaving.clear()
	_tiles = null
	_carried = 0
	jobs.clear()
	_batches.clear()
	_closer.clear()
	_stop()


func touched() -> void:
	idle = 0.0


func is_working() -> bool:
	return _serial >= 0


# {serial: words} for the job my character's on, for the job sheet.
func doing() -> Dictionary:
	return {_serial: _doing} if _serial >= 0 and _doing != "" else {}


# The tiles near what's changed, where something held up may be able to go on: near where it was and near where it is now.
# When only what's in a build changed, that's just the build itself.
func _changed_tiles(change: Dictionary) -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	match change.get("do", ""):
		"build", "wanted":
			if _tiles == null:
				return out
			var now: Variant = change.build if change.do == "build" else change.want
			var was: Rect2i = _tiles.get(change.id, Rect2i())
			var tiles := Rect2i() if now == null else Plot.area(now)
			if tiles == was:
				return [was] as Array[Rect2i]
			if now == null:
				_tiles.erase(change.id)
			else:
				_tiles[change.id] = tiles
			for one in [was, tiles]:
				if one.has_area():
					out.append(one.grow(Jobs.NEAR))
		"piece", "door":
			out.append(Jobs.tiles_of(change.at).grow(Jobs.NEAR))
		"plans":
			out.append(_all_round(change.list.map(Jobs.tiles_of)))
		"wild", "soil":
			out.append(Rect2i(change.cell, Vector2i.ONE).grow(Jobs.NEAR))
		"garden":
			out.append(_all_round(change.soil.keys().map(func(cell): return Rect2i(cell, Vector2i.ONE))))
		"roof", "unroof":
			out.append(_all_round(change.cells.map(func(cell): return Rect2i(cell, Vector2i.ONE))))
	return out


static func _all_round(some: Array) -> Rect2i:
	return Rect2i() if some.is_empty() else some.reduce(func(all, one): return all.merge(one)).grow(Jobs.NEAR)


func _retry_soon() -> void:
	_retry_every = RETRY_SECONDS
	_until_retry = minf(_until_retry, RETRY_SECONDS)


# What's in the way of where I stand and how I get there: what's built and grown, and the cars parked in spaces.
func _around() -> Obstacles:
	var blocked: Obstacles = _blocked.call()
	var state: Dictionary = _session.state
	if state.get("in_spaces", {}).is_empty():
		return blocked
	if _with_cars == null or _without_cars != blocked:
		_without_cars = blocked
		var cars := {}
		for space: int in state.in_spaces:
			var car := Homestead.car_in(state, space)
			if car != null:
				cars[space] = car
		_with_cars = blocked.with_cars(cars)
	return _with_cars


# What's in the way of getting to this job. With a car parked right by me I may have to squeeze out past it, so then the
# cars don't count.
func _around_for(job: Dictionary) -> Obstacles:
	var around := _around()
	var is_tight: bool = job.get("squeeze", "") == TRYING or around.car_covered.has(Vector2i(_body.spot.floor()))
	return _blocked.call() if is_tight else around


# No way there. With cars parked about, there may still be room to squeeze between them, so that's tried once everything
# else is done, and only once till a car's gone.
func _no_way(job: Dictionary) -> void:
	if not job.has("squeeze") and not _session.state.get("in_spaces", {}).is_empty():
		job.squeeze = TRYING
		job.later = true
		_let_go()
		return
	if job.has("squeeze"):
		job.squeeze = TRIED
	_cant(job, Jobs.CANT_GET_THERE)


# The first job it can do now. One short of something, or that the land won't have yet, is marked as waiting without
# walking there or asking the host.
func _pick(state: Dictionary, me: String, in_build: bool) -> Dictionary:
	# One try at a fetch each time, however many jobs are short.
	var has_tried := false
	for look in LOOKS:
		var i := jobs.next(state, me, not in_build, _serial)
		if i < 0:
			return {}
		var job: Dictionary = jobs.list[i]
		var why := Jobs.local_why(state, me, job)
		if why == "" and job.serial != _serial:
			why = Jobs.land_why(state, me, job, others.call())
		if why == "":
			return job
		job.why = Jobs.reason(state, me, job, why)
		if job.serial == _serial:
			_let_go()
		if not has_tried and job.why.ends_with(Jobs.FAR_STORAGE.trim_prefix("%s")):
			has_tried = true
			if _start_fetch(state, me, job, in_build):
				return {}
	# Still looking, so carry on with the one I'm on.
	var now := _job(_serial)
	return now if not now.is_empty() and now.why == "" and (in_build or now.in_budget) else {}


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
		_planning = Route.Planning.new(_body.spot, errand.goals, _blocked.call())
	return true


func _step_fetch(state: Dictionary, me: String, seconds: float) -> void:
	var build: Dictionary = state.builds.get(_fetch.id, {})
	if build.is_empty() or Bag.count(build.get("slots", []), _fetch.item) == 0:
		_end_fetch()
		return
	if not _is_there:
		_body.work = ""
		var blocked: Obstacles = _blocked.call()
		if _planning != null:
			if not _planning.look(Time.get_ticks_usec() + PLANNING_USEC):
				return
			_route = _planning.route
			_planning = null
			if _route == null:
				_end_fetch()
				return
		_body.spot = _route.step(_body.spot, seconds, blocked)
		_body.facing = _route.facing
		if _route.is_there():
			_route = null
			_is_there = true
		elif _route.is_stuck():
			_planning = Route.Planning.new(_body.spot, _fetch.goals, blocked)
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
	_serial = job.serial
	_find_way(state, job, _goals(state, job))
	# Otherwise it's told once there's a way there.
	if _planning == null:
		_head_for(state, job)


func _goals(state: Dictionary, job: Dictionary) -> Dictionary:
	if job.kind == Jobs.SHIFT:
		_end = Jobs.end_of(state, job)
	return Jobs.goals(state, job, _blocked.call() if job.get("squeeze", "") == TRYING else _around())


func _find_way(state: Dictionary, job: Dictionary, goals: Dictionary) -> void:
	_route = null
	_planning = null
	_is_second_look = false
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
	_planning = Route.Planning.new(_body.spot, goals, _around_for(job))


# Goes on planning the way there, and gives whether there is one to walk yet.
func _has_way(state: Dictionary, job: Dictionary) -> bool:
	if _planning == null:
		return true
	if not _planning.look(Time.get_ticks_usec() + PLANNING_USEC):
		return false
	var found := _planning
	_planning = null
	_route = found.route
	if _route != null:
		_head_for(state, job)
		return true
	# Something may have opened up while it was looking. Only once, or a friend building away would have it look for ever.
	if found.blocked != _around_for(job) and not _is_second_look:
		_find_way(state, job, _goals(state, job))
		_is_second_look = true
	else:
		_no_way(job)
	return false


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
		Jobs.turned_down(job)
		return
	_swing = 0.0
	_body.work = ""
	_find_way(state, job, goals)


func _walk(state: Dictionary, job: Dictionary, seconds: float) -> void:
	_doing = Jobs.WALKING
	_body.work = ""
	if not _has_way(state, job):
		return
	var blocked: Obstacles = _blocked.call()
	_body.spot = _route.step(_body.spot, seconds, blocked)
	_body.facing = _route.facing
	if _route.is_there():
		_route = null
		_is_there = true
	elif _route.is_stuck():
		_stuck += 1
		if _stuck >= 2:
			_no_way(job)
			return
		_find_way(state, job, _goals(state, job))


func _work(state: Dictionary, job: Dictionary, seconds: float) -> void:
	_doing = Jobs.BUILDING
	_awaiting -= seconds
	var pace := Homestead.swing_seconds(state, _session.me)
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
			_session.ask("take_down", {"id": Jobs.id_of(state, job), "what": place.what}, tag)
		Jobs.SHIFT:
			_session.ask("work_move", {"id": place.move}, tag)
		Jobs.CLEAR_SOIL:
			_session.ask("clear_soil", {"cell": place.cell, "what": place.what}, tag)


# Friends see where I'm going: the piece, the build or the soil.
func _head_for(state: Dictionary, job: Dictionary) -> void:
	var place: Dictionary = job.place
	match job.kind:
		Jobs.PIECE, Jobs.TAKE_PIECE:
			_head({"at": place.at})
		Jobs.CLEAR_SOIL:
			_head({"cell": place.cell})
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
	_planning = null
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
