extends "res://tests/build_main.gd"

# The ride you can see: the cab drives off up the highway with you in it, the view fades to black and back, and it pulls up in
# the middle of town, where it stays while anyone's there. Home is the same the other way round. Friends who stay see the cab
# come and go, at road speed, with no fade.

const SECOND := 1.0 / Day.SECONDS_AN_HOUR
const DAY := 3 * 24.0
const BY_THE_CAB := Vector2(0.3, -0.45)
const ROOM := UiSize.LEAST_ROOM - Vector2.ONE * Hud.MARGIN * 2.0
# Ten players with the longest names there can be, in the widest letters.
const LONG := ["WWWWWWWWWWWWWWWA", "WWWWWWWWWWWWWWWB", "WWWWWWWWWWWWWWWC", "WWWWWWWWWWWWWWWD", "WWWWWWWWWWWWWWWE",
	"WWWWWWWWWWWWWWWF", "WWWWWWWWWWWWWWWG", "WWWWWWWWWWWWWWWH", "WWWWWWWWWWWWWWWI", "WWWWWWWWWWWWWWWJ"]

var _window := []
var _session_was := []


# A day with Sam and Jo at the stop, in now units, for the static checks.
static func a_day(hour: float, taxi := {}) -> Dictionary:
	var state := {"day": 3, "hour": hour, "money": 100, "people": {SAM: {"here": true}, JO: {"here": true}}, "taxi": Taxi.none()}
	state.taxi.merge(taxi, true)
	return state


static func cab(doing: String, at: float, until: float, more := {}) -> Dictionary:
	return {"by": SAM, "doing": doing, "at": at, "until": until, "warned": false, "riders": [], "holds": {}}.merged(more, true)


# Sam on the road in a cab: out to town, or home or last back to the stop. It left at left_at.
static func riding(key: String, left_at: float) -> Dictionary:
	var state := a_day(9.0)
	state.people[SAM].where = Town.RIDING
	state.taxi[key] = cab("going", left_at + Taxi.RIDE, left_at, {"riders": [SAM]})
	return state


static func of_key(poses: Array, key: String) -> Array:
	return poses.filter(func(pose: Dictionary) -> bool: return pose.key == key)


func test_the_ride_goes_off_dark_and_pulls_in(t):
	t.eq(RideView.phase(0.5, 9.5), "off")
	t.eq(RideView.phase(3.4, 6.6), "fading_out")
	t.eq(RideView.phase(5.0, 5.0), "dark")
	t.eq(RideView.phase(6.6, 3.4), "fading_in")
	t.eq(RideView.phase(8.0, 2.0), "pulling_in")
	t.eq(RideView.darkness(5.0, 5.0), 1.0)
	t.eq(RideView.darkness(1.0, 9.0), 0.0)
	t.eq(RideView.darkness(9.0, 1.0), 0.0, "pulling in")
	t.near(RideView.DRIVES_OFF + RideView.FADES * 2.0 + RideView.PULLS_IN + 2.4, Taxi.RIDE * Day.SECONDS_AN_HOUR, "the dark between is 2.4 s")
	# Eased between, and always on the way: darker going, lighter coming.
	var was := 0.0
	for tenth in range(30, 39):
		var dark := RideView.darkness(tenth / 10.0, 10.0 - tenth / 10.0)
		t.ok(dark >= was and dark <= 1.0, "darker at %s: %s" % [tenth / 10.0, dark])
		was = dark
	t.ok(RideView.darkness(3.4, 6.6) > 0.0 and RideView.darkness(3.4, 6.6) < 1.0, "between")
	t.ok(RideView.darkness(6.6, 3.4) > 0.0 and RideView.darkness(6.6, 3.4) < 1.0, "between")
	t.ok(RideView.darkness(6.3, 3.7) > RideView.darkness(6.6, 3.4), "lighter as it comes in")


func test_the_black_says_where_and_who(t):
	t.eq(RideView.words([SAM, JO], Town.IN_TOWN), ["Wal's Cabs. Next stop: Tallowwood.", "In the cab: Sam and Jo"] as Array[String])
	t.eq(RideView.words([SAM], Mine.IN_MINE), ["Wal's Cabs. Next stop: Hollow Hill.", "In the cab: Sam"] as Array[String])
	t.eq(RideView.words([SAM], Town.STOP), ["Wal's Cabs. Back to the stop.", "In the cab: Sam"] as Array[String])
	var now := DAY + 9.0
	var state := a_day(9.0, {"out": cab("waiting", now, now + 0.3, {"riders": [SAM]})})
	state.people[SAM].where = Town.RIDING
	t.eq(RideView.cab_of(state, SAM), "", "not while it waits")
	state.taxi.out.merge({"doing": "going", "at": now + Taxi.RIDE, "until": now}, true)
	t.eq(RideView.cab_of(state, SAM), "out")
	t.eq(RideView.cab_of(state, JO), "", "Jo stayed")
	state.people[SAM].where = Town.IN_TOWN
	t.eq(RideView.cab_of(state, SAM), "", "over in town")


func test_a_joiners_cab_moves_between_clock_changes(t):
	# A joiner's Main, no clock change for 0.5 s: the pulling-in cab's x still moves.
	var at := DAY + 9.0
	var state := riding("out", at - Taxi.RIDE)
	state.hour = 9.0 - 3.5 * SECOND
	t.ok(CabLook.view_now(state, 0.5) > CabLook.view_now(state, 0.0), "")
	t.near(CabLook.view_now(state, 0.5) - CabLook.view_now(state, 0.0), 0.5 * SECOND, "")
	t.near(CabLook.view_now(state, 30.0), CabLook.view_now(state, 2.0 * Homestead.CLOCK_SECONDS), "no further than two clock changes")
	var was: Array = of_key(CabLook.poses(state, CabLook.view_now(state, 0.0), Town.IN_TOWN), "out")
	var now: Array = of_key(CabLook.poses(state, CabLook.view_now(state, 0.5), Town.IN_TOWN), "out")
	t.eq([was.size(), now.size()], [1, 1], "pulling in")
	if was.size() == 1 and now.size() == 1:
		t.ok(absf(now[0].at.x - was[0].at.x) > 1.0, "moved on: %s, %s" % [was[0].at, now[0].at])


func test_the_cab_stays_in_sight_through_the_fades(t):
	var left_at := DAY + 9.0
	var out := riding("out", left_at)
	for since in [0.1, 1.0, 3.5, RideView.DRIVES_OFF + RideView.FADES - 0.01]:
		t.eq(of_key(CabLook.poses(out, left_at + since * SECOND, Town.STOP), "out").size(), 1, "the cab to town in sight at the stop, %s s on" % since)
	for left in [3.5, RideView.PULLS_IN + RideView.FADES - 0.01, 1.0]:
		t.eq(of_key(CabLook.poses(out, left_at + Taxi.RIDE - left * SECOND, Town.IN_TOWN), "out").size(), 1, "and in town, %s s to go" % left)
	var home := riding("home", left_at)
	for since in [0.1, 3.5, RideView.DRIVES_OFF + RideView.FADES - 0.01]:
		t.eq(of_key(CabLook.poses(home, left_at + since * SECOND, Town.IN_TOWN), "home").size(), 1, "the cab home in sight in town, %s s on" % since)
	for left in [3.5, RideView.PULLS_IN + RideView.FADES - 0.01, 1.0]:
		t.eq(of_key(CabLook.poses(home, left_at + Taxi.RIDE - left * SECOND, Town.STOP), "home").size(), 1, "and at the stop, %s s to go" % left)
	# Out of sight in the dark between.
	t.eq(of_key(CabLook.poses(out, left_at + 7.0 * SECOND, Town.STOP), "out"), [], "gone up the highway")
	t.eq(of_key(CabLook.poses(out, left_at + 3.5 * SECOND, Town.IN_TOWN), "out"), [], "not in town yet")


# Sampled every tenth of a second, from the ring to the cab driving on: never faster than the road's traffic.
func test_the_cab_drives_at_road_speed(t):
	var rung := DAY + 9.0
	var state := a_day(9.0, {"out": cab("coming", rung + Taxi.COMES, rung + Taxi.COMES)})
	state.people[JO].where = Town.IN_TOWN
	var seen := {Town.STOP: {}, Town.IN_TOWN: {}}
	var was := {}
	var check := func(now: float) -> void:
		for place in [Town.STOP, Town.IN_TOWN]:
			for pose: Dictionary in CabLook.poses(state, now, place, seen[place]):
				var id: String = "%s %s" % [place, pose.key]
				if was.has(id) and was[id].now > now - 0.15 * SECOND and was[id].now < now:
					var speed: float = was[id].at.distance_to(pose.at) / ((now - was[id].now) / SECOND)
					t.ok(speed <= Traffic.CRUISE * 1.05, "%s at %s: %s" % [id, snappedf((now - rung) / SECOND, 0.1), speed])
				was[id] = {"at": pose.at, "now": now}
	for tenth in 50:
		check.call(rung + tenth / 10.0 * SECOND)
	# It waits, Sam gets in and it goes: off up the highway, and the cab at the rank pulls away for it.
	var left_at := rung + 20.0 * SECOND
	state.taxi.out = cab("going", left_at + Taxi.RIDE, left_at, {"riders": [SAM]})
	state.people[SAM].where = Town.RIDING
	for tenth in 101:
		check.call(left_at + tenth / 10.0 * SECOND)
	# Sam steps out, hops into the cab home with Jo, and back they go.
	state.taxi.out = {}
	state.people[SAM].where = Town.RIDING
	state.people[JO].where = Town.RIDING
	var home_at := left_at + 40.0 * SECOND
	state.taxi.home = cab("going", home_at + Taxi.RIDE, home_at, {"riders": [SAM, JO]})
	for tenth in 101:
		check.call(home_at + tenth / 10.0 * SECOND)
	state.people[SAM].where = Town.STOP
	state.people[JO].where = Town.STOP
	var landed := home_at + Taxi.RIDE
	state.taxi.home = cab("going", landed, landed + Taxi.DROPS_OFF)
	for tenth in 80:
		check.call(landed + tenth / 10.0 * SECOND)
	t.ok(was.has("%s out" % Town.STOP) and was.has("%s out" % Town.IN_TOWN) and was.has("%s home" % Town.STOP) and was.has("%s home" % Town.IN_TOWN), "every leg seen: %s" % [was.keys()])


func test_the_cab_pulls_in_to_the_middle_of_town(t):
	var left_at := DAY + 9.0
	var state := riding("out", left_at)
	var coming: Array = of_key(CabLook.poses(state, left_at + Taxi.RIDE - 2.0 * SECOND, Town.IN_TOWN), "out")
	t.eq(coming.size(), 1, "")
	if coming.size() == 1:
		t.ok(coming[0].at.y > Town.RANK.y - 0.1 and coming[0].at.y <= Town.CAB_LANE, "on the street: %s" % [coming[0]])
		t.ok(coming[0].at.x < Town.RANK.x, "west of the rank")
		t.ok(absf(coming[0].facing) < deg_to_rad(30.0), "nose first, along +x")
	var first: Array = of_key(CabLook.poses(state, left_at + Taxi.RIDE - (CabLook.IN_SIGHT - 0.001) * SECOND, Town.IN_TOWN), "out")
	t.ok(first.size() == 1 and first[0].at.x < Town.RANK.x - 20.0 and absf(first[0].at.y - Town.CAB_LANE) < 0.001, "along its lane, from well back: %s" % [first])
	var there: Array = of_key(CabLook.poses(state, left_at + Taxi.RIDE, Town.IN_TOWN), "out")
	t.ok(there.size() == 1 and there[0].at.distance_to(Town.RANK) < 0.001, "at the rank: %s" % [there])


func test_one_cab_at_the_rank_at_a_time(t):
	# Jo's in town, so the cab waits at the rank. Sam's on the way in.
	var left_at := DAY + 9.0
	var state := riding("out", left_at)
	state.people[JO].where = Town.IN_TOWN
	t.eq(CabLook.poses(state, left_at - SECOND, Town.IN_TOWN).map(func(pose): return [pose.key, pose.at]), [["parked", Town.RANK]], "parked at the rank")
	# The rank's never empty: the parked cab stays until Sam's comes into sight, then drives off ahead of it.
	var seen := {}
	for tenth in 101:
		var now := left_at + tenth / 10.0 * SECOND
		var poses := CabLook.poses(state, now, Town.IN_TOWN, seen)
		for i in poses.size():
			for j in range(i + 1, poses.size()):
				t.ok(not CabLook.overlaps(poses[i], poses[j]), "apart at %s: %s" % [tenth / 10.0, poses])
		if now < state.taxi.out.at - CabLook.IN_SIGHT * SECOND:
			t.ok(poses.any(func(pose: Dictionary) -> bool: return pose.at.distance_to(Town.RANK) < 0.001), "a cab at the rank %s s on: %s" % [tenth / 10.0, poses])
		else:
			t.ok(of_key(poses, "parked").all(func(pose: Dictionary) -> bool: return pose.at.x >= Town.RANK.x), "the parked one drives off ahead, %s s on" % (tenth / 10.0))
	# Sam's stepped out: the cab that brought him stays.
	state.taxi.out = {}
	state.people[SAM].where = Town.IN_TOWN
	var after := CabLook.poses(state, left_at + Taxi.RIDE + SECOND, Town.IN_TOWN, seen)
	t.eq(after.filter(func(pose): return pose.at.x < Town.RANK.x + 16.0).map(func(pose): return pose.at), [Town.RANK], "one at the rank: %s" % [after])
	t.ok(after.all(func(pose): return pose.at == Town.RANK or pose.id == "after parked"), "and the one that gave way, still driving off: %s" % [after])
	after = CabLook.poses(state, left_at + Taxi.RIDE + 3.0 * SECOND, Town.IN_TOWN, seen)
	t.eq(after.map(func(pose): return pose.at), [Town.RANK], "then only the one at the rank: %s" % [after])
	# A cab home waits at the rank with Jo in it while Sam's cab comes in: Sam's stops one length behind.
	state = riding("out", left_at)
	state.people[JO].where = Town.RIDING
	state.taxi.home = cab("waiting", left_at, left_at + 0.5, {"by": JO, "riders": [JO]})
	seen = {}
	var behind := []
	for tenth in 101:
		var now := left_at + tenth / 10.0 * SECOND
		behind = of_key(CabLook.poses(state, now, Town.IN_TOWN, seen), "out")
	t.ok(behind.size() == 1 and behind[0].at.distance_to(Town.RANK - Vector2(CabLook.TOWN_BEHIND, 0.0)) < 0.001, "behind the waiting cab: %s" % [behind])
	t.eq(of_key(CabLook.poses(state, left_at + Taxi.RIDE, Town.IN_TOWN, seen), "home").map(func(pose): return pose.at), [Town.RANK], "")


# The cab riders are watching is drawn all the way in, whatever else comes to the rank or the stand.
func test_the_riders_cab_is_drawn_all_the_way_in(t):
	# In town: Jo hops in at the rank while Sam's cab pulls in. Sam's becomes the cab at the rank.
	var left_at := DAY + 9.0
	var state := riding("out", left_at)
	state.people[JO].where = Town.IN_TOWN
	var arrives: float = state.taxi.out.at
	var seen := {}
	for tenth in range(roundi(CabLook.IN_SIGHT * 10.0) - 1, 0, -1):
		var now := arrives - tenth / 10.0 * SECOND
		if tenth == 20:
			state.people[JO].where = Town.RIDING
			state.taxi.home = cab("waiting", now, now + 0.5, {"by": JO, "riders": [JO]})
		var mine := of_key(CabLook.poses(state, now, Town.IN_TOWN, seen), "out")
		t.eq(mine.size(), 1, "Sam's cab %s s out: %s" % [tenth / 10.0, mine])
	state.taxi.out = {}
	state.people[SAM].where = Town.IN_TOWN
	var then := CabLook.poses(state, arrives + 4.0 * SECOND, Town.IN_TOWN, seen)
	t.eq(then.map(func(pose: Dictionary) -> Array: return [pose.key, pose.at]), [["home", Town.RANK]], "and it's Jo's cab at the rank")
	# At the stop: Jo rings Wal, and that cab gets to the stand a second before Sam's cab home. Sam's stops behind it.
	state = riding("home", left_at)
	var home_at: float = state.taxi.home.at
	state.taxi.out = cab("coming", home_at - SECOND, home_at - SECOND, {"by": JO})
	seen = {}
	var mine := []
	for tenth in range(roundi(CabLook.IN_SIGHT * 10.0) - 1, -1, -1):
		var now := home_at - tenth / 10.0 * SECOND
		if now >= state.taxi.out.at:
			state.taxi.out.doing = "waiting"
		var poses := CabLook.poses(state, now, Town.STOP, seen)
		mine = of_key(poses, "home")
		t.eq(mine.size(), 1, "Sam's cab home %s s out: %s" % [tenth / 10.0, poses])
	t.ok(mine.size() == 1 and mine[0].at.distance_to(Taxi.STAND + Vector2(CabLook.BEHIND, 0.0)) < 0.001, "behind the cab to town: %s" % [mine])


# In town, a cab that stopped behind one waiting at the rank, when that one stays parked: it swings out past it, and neither's
# ever drawn over the other or hidden.
func test_a_cab_swings_out_past_the_parked_one(t):
	var left_at := DAY + 9.0
	var state := riding("out", left_at)
	state.people[JO].where = Town.RIDING
	state.taxi.home = cab("waiting", left_at, left_at + 0.5, {"by": JO, "riders": [JO]})
	var arrives: float = state.taxi.out.at
	var seen := {}
	for tenth in range(roundi(CabLook.IN_SIGHT * 10.0), -1, -1):
		CabLook.poses(state, arrives - tenth / 10.0 * SECOND, Town.IN_TOWN, seen)
	# Jo hops out again, so that cab stays parked, and Sam's out of his.
	state.taxi.home = {}
	state.taxi.out = {}
	state.people[JO].where = Town.IN_TOWN
	state.people[SAM].where = Town.IN_TOWN
	var swung := false
	for tenth in 60:
		var poses := CabLook.poses(state, arrives + (1.0 + tenth / 10.0) * SECOND, Town.IN_TOWN, seen)
		t.eq(of_key(poses, "parked").map(func(pose: Dictionary) -> Vector2: return pose.at), [Town.RANK], "parked, %s s on: %s" % [tenth / 10.0, poses])
		var behind := of_key(poses, "out")
		swung = swung or not behind.is_empty() and behind[0].at.x > Town.RANK.x
		if tenth < 30:
			t.eq(behind.size(), 1, "the one behind, %s s on: %s" % [tenth / 10.0, poses])
		for i in poses.size():
			for j in range(i + 1, poses.size()):
				t.ok(not CabLook.overlaps(poses[i], poses[j]), "never over it, %s s on: %s" % [tenth / 10.0, poses])
	t.ok(swung, "and it's gone on past")


# At the stop: the cab home pulling up behind the cab to town waiting at the stand.
func test_the_cab_home_waits_behind_at_the_stand(t):
	var left_at := DAY + 9.0
	var state := riding("home", left_at)
	state.taxi.out = cab("waiting", left_at, left_at + 0.5, {"by": JO})
	var seen := {}
	var home := []
	for tenth in 101:
		home = of_key(CabLook.poses(state, left_at + tenth / 10.0 * SECOND, Town.STOP, seen), "home")
	t.ok(home.size() == 1 and home[0].at.distance_to(Taxi.STAND + Vector2(CabLook.BEHIND, 0.0)) < 0.001, "one length behind: %s" % [home])
	# Dropped off, it waits behind until the cab to town has gone.
	var landed := left_at + Taxi.RIDE
	state.people[SAM].where = Town.STOP
	state.taxi.home = cab("going", landed, landed + Taxi.DROPS_OFF)
	for tenth in 30:
		var dropping: Array = of_key(CabLook.poses(state, landed + tenth / 10.0 * SECOND, Town.STOP, seen), "home")
		t.ok(dropping.size() == 1 and dropping[0].at.distance_to(Taxi.STAND + Vector2(CabLook.BEHIND, 0.0)) < 0.001, "dropping off behind: %s" % [dropping])
	var later := landed + 10.0 * SECOND
	state.taxi.home = {}
	t.eq(of_key(CabLook.poses(state, later, Town.STOP, seen), "home").map(func(pose): return pose.at), [Taxi.STAND + Vector2(CabLook.BEHIND, 0.0)], "still behind it")
	state.taxi.out = cab("going", later + Taxi.RIDE, later, {"by": JO, "riders": [JO]})
	var on: Array = of_key(CabLook.poses(state, later + 2.0 * SECOND, Town.STOP, seen), "home")
	t.ok(on.size() == 1 and on[0].at.x < Taxi.STAND.x + CabLook.BEHIND - 1.0, "and drives on after it: %s" % [on])
	var both := CabLook.poses(state, later + 2.0 * SECOND, Town.STOP, seen)
	t.eq(both.size(), 2, "")
	if both.size() == 2:
		t.ok(not CabLook.overlaps(both[0], both[1]), "never on top of each other: %s" % [both])


func test_riders_hear_the_road(t):
	var was := Session.state
	var left_at := DAY + 9.0
	for key in ["out", "home", "last"]:
		Session.state = riding(key, left_at)
		t.ok(Session._hears_the_road(SAM), "riding in the %s cab" % key)
		t.ok(Session._hears_the_road(JO), "at the stop")
	Session.state = riding("out", left_at)
	Session.state.taxi.out.doing = "waiting"
	t.ok(Session._hears_the_road(SAM), "in the cab waiting at the stand")
	Session.state = a_day(9.0, {"home": cab("waiting", left_at, left_at + 0.5, {"riders": [SAM]})})
	Session.state.people[SAM].where = Town.RIDING
	t.ok(not Session._hears_the_road(SAM), "not in the cab waiting at the rank")
	Session.state.people[JO].where = Town.IN_TOWN
	t.ok(not Session._hears_the_road(JO), "nor in town")
	Session.state = was


# A real window, the smallest there is, with a unit to each pixel, so words are as big as they would be.
func in_small_window(names: Array) -> void:
	var root: Window = Engine.get_main_loop().root
	await Engine.get_main_loop().process_frame
	_window = [root.size, root.content_scale_size]
	root.size = Vector2i(UiSize.LEAST_ROOM)
	root.content_scale_size = Vector2i(UiSize.LEAST_ROOM)
	start(names)
	_session_was = [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = names[0]
	Session.world = land


func leave_small_window() -> void:
	var root: Window = Engine.get_main_loop().root
	root.size = _window[0]
	root.content_scale_size = _window[1]
	Session.state = _session_was[0]
	Session.me = _session_was[1]
	Session.world = _session_was[2]


func test_the_ride_words_fit(t):
	# Ten 16-letter names: the black's words fit at 1090×617.
	await in_small_window(LONG)
	var tree: SceneTree = Engine.get_main_loop()
	var view := RideView.new()
	tree.root.add_child(view)
	view.show_ride("out", LONG, 1.0, Town.IN_TOWN)
	await tree.process_frame
	t.ok(view.visible, "")
	t.eq(view.lines().size(), 2, "")
	for line in view.lines():
		t.ok(Brush.words_size(line.text, -1.0, line["size"]).x <= ROOM.x, "the line fits: %s" % line.text)
	view.free()
	leave_small_window()


# The whole trip on one PC: off up the highway, the town drawn under the black, the cab pulling in, and home again.
func test_the_rider_sees_the_town_before_stepping_out(t):
	await open_main()
	land.traffic._until_next = [1e9, 1e9]
	land.state.hour = 9.0
	land.change({"do": "money", "money": 100})
	tell()
	t.eq(land.request(SAM, "ring_taxi", {}), "")
	await run_for(6.0)
	land.stand(SAM, by_the_cab())
	main.folks.spot = by_the_cab()
	t.eq(land.request(SAM, "taxi_hop_in", {}), "")
	t.eq(land.request(SAM, "taxi_go", {}), "")
	tell()
	await run_for(1.5)
	# Off up the highway: my eye's on the cab, and there's no black yet.
	t.eq(Homestead.where_of(land.state, SAM), Town.RIDING, "")
	t.eq(main.folks.place, Town.STOP, "")
	t.ok(main.cab_look.visible and main.cab_look.position.x < Taxi.stand_of(land.state).x - 1.0, "the cab's off: %s" % main.cab_look.position)
	t.ok(main._middle().distance_to(Vector2(main.cab_look.position.x, main.cab_look.position.z)) < 0.01, "the camera's on it: %s" % main._middle())
	t.ok(not main.ride_view.visible, "")
	t.ok(main._radios.music.cab_level >= 0.0, "the cab's radio")
	await run_for(3.5)
	# In the dark: the town's drawn while I'm still riding.
	t.eq(Homestead.where_of(land.state, SAM), Town.RIDING, "still in the cab")
	t.eq(main.folks.place, Town.IN_TOWN, "the town's ahead")
	t.ok(main.ride_view.visible and main.ride_view.dark > 0.99, "black: %s" % main.ride_view.dark)
	t.eq(main.ride_view.lines().map(func(line): return line.text), ["Wal's Cabs. Next stop: Tallowwood.", "In the cab: Sam"], "")
	var drawn := main.places_shown
	await run_for(3.0)
	t.ok(main.cab_look.visible and main.cab_look.position.x < Town.RANK.x, "pulling in along the street: %s" % main.cab_look.position)
	t.ok(main._middle().distance_to(Vector2(main.cab_look.position.x, main.cab_look.position.z)) < 0.01, "the camera's on it")
	await run_for(3.0)
	t.eq(Homestead.where_of(land.state, SAM), Town.IN_TOWN, "stepped out")
	t.eq(main.places_shown, drawn, "nothing drawn again")
	t.ok(main.cab_look.visible, "")
	near_spot(t, Vector2(main.cab_look.position.x, main.cab_look.position.z), Town.RANK, "the cab at the rank")
	t.ok(main.folks.spot.distance_to(Town.RANK) < 2.5, "beside it: %s" % main.folks.spot)
	t.ok(not main.ride_view.visible, "")
	t.eq(main._radios.music.cab_level, -1.0, "the music's its own again")
	# And home.
	land.stand(SAM, Town.to_sim(Town.RANK + Vector2(0.0, -1.4)))
	main.folks.spot = Town.RANK + Vector2(0.0, -1.4)
	t.eq(land.request(SAM, "taxi_hop_in", {}), "")
	t.eq(land.request(SAM, "taxi_go", {}), "")
	tell()
	await run_for(1.5)
	t.ok(main.cab_look.visible and main.cab_look.position.x > Town.RANK.x + 1.0, "off along the street: %s" % main.cab_look.position)
	await run_for(3.5)
	t.eq(main.folks.place, Town.STOP, "the stop's ahead")
	drawn = main.places_shown
	await run_for(6.0)
	t.eq(Homestead.where_of(land.state, SAM), Town.STOP, "home")
	t.eq(main.places_shown, drawn, "nothing drawn again")
	t.ok(main.cab_look.visible, "the cab at the stand")
	close_main()


func test_friends_at_the_stop_see_no_fade(t):
	await open_main()
	land.traffic._until_next = [1e9, 1e9]
	land.arrive(JO, Looks.clean({"name": JO}))
	land.stand(JO, Plot.START_SPOTS[1])
	land.state.hour = 9.0
	land.change({"do": "money", "money": 100})
	tell()
	t.eq(land.request(JO, "ring_taxi", {}), "")
	await run_for(6.0)
	land.stand(JO, by_the_cab())
	t.eq(land.request(JO, "taxi_hop_in", {}), "")
	t.eq(land.request(JO, "taxi_go", {}), "")
	tell()
	# Sam's not coming, so it leaves once the warning's run out.
	var xs := []
	for i in roundi((Taxi.WARNS + Taxi.RIDE) * Day.SECONDS_AN_HOUR * 10.0):
		land.tick(0.1)
		tell()
		await frames(1)
		t.ok(not main.ride_view.visible, "no black for me at %s" % i)
		if main.cab_look.visible:
			xs.append(main.cab_look.position.x)
	t.eq(main.folks.place, Town.STOP, "")
	t.ok(xs.size() >= 20, "I saw it go: %s" % [xs])
	t.ok(xs.size() >= 2 and xs[-1] < xs[0] - 10.0, "off up the highway: %s" % [xs])
	close_main()


func near_spot(t, a: Vector2, b: Vector2, note := "") -> void:
	t.ok(a.distance_to(b) < 0.001, "%s: %s, not %s" % [note, b, a])


func tell() -> void:
	for change in land.take_changes():
		Session.changed.emit(change)


# The host's clock and Main's frames together, for this many game seconds.
func run_for(seconds: float) -> void:
	for i in roundi(seconds / 0.1):
		land.tick(0.1)
		tell()
		if i % 5 == 0:
			await frames(1)
	await frames()


# The cabs drawn there for a viewer riding in mine, checking the last guard hides none of them.
static func drawn(t, state: Dictionary, now: float, place: String, seen: Dictionary, mine: String, note: String) -> Array:
	var all := CabLook.found(state, now, place, seen.duplicate(true))
	var shown := CabLook.poses(state, now, place, seen, [], mine)
	t.eq(shown.size(), all.size(), "none hidden, %s: %s" % [note, all])
	return shown


# Each cab drawn before goes on: by the same id, never jumping, or replaced by another drawn just where it was, unless it was
# about out of sight.
static func goes_on(t, was: Array, poses: Array, place: String, note: String) -> void:
	for old: Dictionary in was:
		var same := poses.filter(func(pose: Dictionary) -> bool: return pose.id == old.id)
		if not same.is_empty():
			t.ok(same[0].at.distance_to(old.at) < 1.5, "%s never jumps, %s: %s then %s" % [old.id, note, old.at, same[0].at])
			continue
		var is_replaced := poses.any(func(pose: Dictionary) -> bool: return pose.at.distance_to(old.at) < 0.5)
		var is_out_of_sight: bool = old.at.x > Town.RANK.x + CabLook.GONE_ALONG - 1.5 if place == Town.IN_TOWN else old.at.x < CabLook.GONE_WEST + 1.5
		t.ok(is_replaced or is_out_of_sight, "%s goes on, %s: %s then %s" % [old.id, note, was, poses])


# At the stop: Sam gets home, and Jo rings Wal at rung real seconds from Sam's cab getting there. Gives what the cab to town
# did, and checks every cab's drawn on every frame and goes on smoothly. With at_stand, the cab to town's made to pull up at the
# stand whatever: closest is then how near the two cabs come, from middle to middle, and touches whether they ever do.
func stop_run(t, rung: float, at_stand := false) -> Dictionary:
	var left_at := DAY + 9.0
	var state := riding("home", left_at)
	var home_at: float = state.taxi.home.at
	var rings: float = home_at + rung * SECOND
	var arrives: float = rings + Taxi.COMES
	var seen := {}
	if at_stand:
		seen["to:out@%s" % arrives] = Taxi.STAND
	var was := []
	var closest := INF
	var touches := false
	for tenth in range(-roundi(CabLook.IN_SIGHT * 10.0) + 1, 200):
		var now := home_at + tenth / 10.0 * SECOND
		if now >= home_at + Taxi.DROPS_OFF:
			state.taxi.home = {}
		elif now >= home_at:
			state.people[SAM].where = Town.STOP
			state.taxi.home = cab("going", home_at, home_at + Taxi.DROPS_OFF, {"riders": [SAM]})
		if now >= rings:
			state.taxi.out = cab("waiting" if now >= arrives else "coming", arrives, arrives + Taxi.WAITS, {"by": JO})
		var note := "rung at %s s, %s s on" % [rung, tenth / 10.0]
		if at_stand:
			var all := CabLook.found(state, now, Town.STOP, seen)
			for one: Dictionary in of_key(all, "out"):
				for other: Dictionary in of_key(all, "home"):
					closest = minf(closest, one.at.distance_to(other.at))
					touches = touches or CabLook.overlaps(one, other)
			continue
		var poses := drawn(t, state, now, Town.STOP, seen, "home" if now < home_at else "", note)
		# The cab home's drawn from coming into sight until it's well on its way, and the cab to town once it's in sight.
		if tenth <= roundi((CabLook.STANDS + 2.0) * 10.0):
			t.eq(of_key(poses, "home").size(), 1, "the cab home, %s" % note)
		if now >= arrives - (CabLook.IN_SIGHT - 0.05) * SECOND:
			t.eq(of_key(poses, "out").size(), 1, "the cab to town, %s" % note)
		goes_on(t, was, poses, Town.STOP, note)
		was = poses
	var out := of_key(was, "out")
	return {"behind": seen.get("to:out@%s" % arrives) != Taxi.STAND, "closest": closest, "touches": touches, "ends": out[0].at if out.size() == 1 else null}


# At the stop: Sam gets home, and Jo rings Wal from 5 s before Sam's there to 4 s after. The cab to town stops behind the cab
# home only when it must, as it'd come within a cab's length of it at the stand, eases up once it's gone, and neither's ever
# hidden.
func test_a_cab_rung_as_friends_get_home_stops_behind(t):
	var behinds := 0
	for step in range(-50, 41):
		var rung := step / 10.0
		var run := stop_run(t, rung)
		t.ok(run.ends is Vector2 and run.ends.distance_to(Taxi.STAND) < 0.001, "rung at %s s: at the stand in the end: %s" % [rung, run.ends])
		var at_stand := stop_run(t, rung, true)
		# Behind only when at the stand it'd have come near touching, within what CLEARS_MARGIN gives; at the stand, never
		# touching (drawn() checks the guard never fires).
		if run.behind:
			behinds += 1
			t.ok(at_stand.closest < Taxi.SIZE.x + 1.5, "rung at %s s: behind, as at the stand they'd come %s apart" % [rung, at_stand.closest])
		else:
			t.ok(not at_stand.touches, "rung at %s s: at the stand, %s apart" % [rung, at_stand.closest])
	t.ok(behinds > 0 and behinds < 91, "some behind, some not: %s" % behinds)
	t.ok(CabLook.clears() > 2.0 and CabLook.clears() < 2.6, "clears: %s" % CabLook.clears())


# In town: Sam's cab pulls in, Jo hops in at the rank as it does and says let's go. Sam's cab is the one Jo's in: it gets there,
# then drives off with Jo. Each sees their own cab all the way, and neither's ever hidden.
func test_hopping_in_as_a_cab_pulls_in_rides_off_in_it(t):
	var left_at := DAY + 9.0
	var state := riding("out", left_at)
	state.people[JO].where = Town.IN_TOWN
	var arrives: float = state.taxi.out.at
	var sams := {}
	var jos := {}
	var jos_was := Vector2.INF
	var sam_saw := []
	var jo_saw := []
	for tenth in range(-roundi(CabLook.IN_SIGHT * 10.0) + 1, 80):
		var now := arrives + tenth / 10.0 * SECOND
		if tenth == -20:
			state.people[JO].where = Town.RIDING
			state.taxi.home = cab("waiting", now, now + Taxi.WAITS, {"by": JO, "riders": [JO]})
		if tenth == -10:
			state.taxi.home = cab("going", now + Taxi.RIDE, now, {"by": JO, "riders": [JO]})
		if tenth == 0:
			# As the host has it, the cab to town's done once it's there.
			state.people[SAM].where = Town.IN_TOWN
			state.taxi.out = {}
		var note := "%s s from Sam's getting there" % (tenth / 10.0)
		var sam_mine := "out" if tenth < 0 else ""
		var sam_sees := drawn(t, state, now, Town.IN_TOWN, sams, sam_mine, "Sam's, " + note)
		goes_on(t, sam_saw, sam_sees, Town.IN_TOWN, "Sam's, " + note)
		sam_saw = sam_sees
		if sam_mine != "":
			t.eq(sam_sees.filter(func(pose: Dictionary) -> bool: return CabLook.is_mine(pose, sam_mine)).size(), 1, "Sam's own cab, " + note)
		var jo_mine := "home" if tenth >= -10 else ""
		var jo_sees := drawn(t, state, now, Town.IN_TOWN, jos, jo_mine, "Jo's, " + note)
		goes_on(t, jo_saw, jo_sees, Town.IN_TOWN, "Jo's, " + note)
		jo_saw = jo_sees
		if jo_mine != "" and tenth < roundi(CabLook.SEEN_GOING * 10.0):
			var mine := jo_sees.filter(func(pose: Dictionary) -> bool: return CabLook.is_mine(pose, jo_mine))
			t.eq(mine.size(), 1, "Jo's own cab, " + note)
			if mine.size() == 1:
				if jos_was.is_finite():
					t.ok(mine[0].at.distance_to(jos_was) < 1.5 and mine[0].at.x >= jos_was.x - 0.001, "Jo's cab goes on smoothly, %s: %s then %s" % [note, jos_was, mine[0].at])
				jos_was = mine[0].at
	t.near(CabLook.departs_at(state, "home", jos, Town.IN_TOWN), arrives, "Jo's cab drives off once it's there")


# In town: the cab parked at the rank never starts pulling in from a cab home's last ride when the cab to town will come into
# sight before it's there, so it never vanishes mid-street.
func test_the_parked_cab_never_pulls_in_only_to_give_way(t):
	var landed := DAY + 9.0
	var state := a_day(9.0)
	state.people[JO].where = Town.IN_TOWN
	state.taxi.home = cab("going", landed, landed + Taxi.DROPS_OFF)
	state.taxi.out = cab("going", landed + 5.0 * SECOND, landed - 5.0 * SECOND)
	var seen := {}
	for tenth in 80:
		var now := landed + tenth / 10.0 * SECOND
		if now >= landed + Taxi.DROPS_OFF:
			state.taxi.home = {}
		var parked := of_key(CabLook.poses(state, now, Town.IN_TOWN, seen), "parked")
		t.ok(parked.all(func(pose: Dictionary) -> bool: return pose.at.x >= Town.RANK.x - 0.001), "never pulling in, %s s on: %s" % [tenth / 10.0, parked])


# The cab parked at the rank gives way the moment it's settled where the cab to town stops, worked out once: at no moment are both or
# neither of them where they shouldn't be.
func test_the_rank_hands_over_in_one_moment(t):
	var left_at := DAY + 9.0
	var state := riding("out", left_at)
	state.people[JO].where = Town.IN_TOWN
	var gives_way: float = state.taxi.out.at - CabLook.IN_SIGHT * SECOND
	for step in range(-20, 21):
		var now := gives_way + step * 0.0005 * SECOND
		var poses := CabLook.poses(state, now, Town.IN_TOWN)
		t.eq(of_key(poses, "parked").size(), 1, "the parked one, %s" % step)
		t.eq(of_key(poses, "out").size(), 1, "Sam's, %s" % step)


# In town: Sam's cab stops behind Jo's waiting at the rank. Jo goes, and once Sam's out, Sam's cab eases up to the rank and is
# the cab parked there.
func test_the_cab_behind_eases_up_to_the_rank(t):
	var left_at := DAY + 9.0
	var state := riding("out", left_at)
	state.people[JO].where = Town.RIDING
	state.taxi.home = cab("waiting", left_at, left_at + Taxi.WAITS, {"by": JO, "riders": [JO]})
	var arrives: float = state.taxi.out.at
	# Jo's cab gets home a frame late, as the host's tick has it, then drops Jo off.
	var jo_home := arrives + Taxi.RIDE + 0.05 * SECOND
	var seen := {}
	var was := Vector2.INF
	var saw := []
	for tenth in range(-roundi(CabLook.IN_SIGHT * 10.0) + 1, 100 + roundi(Taxi.DROPS_OFF * Day.SECONDS_AN_HOUR * 10.0) + 30):
		var now := arrives + tenth / 10.0 * SECOND
		if tenth == 0:
			state.people[SAM].where = Town.IN_TOWN
			state.taxi.out = {}
			state.taxi.home = cab("going", now + Taxi.RIDE, now, {"by": JO, "riders": [JO]})
		if now >= jo_home + Taxi.DROPS_OFF:
			state.taxi.home = {}
		elif now >= jo_home:
			state.people[JO].where = Town.STOP
			state.taxi.home = cab("going", jo_home, jo_home + Taxi.DROPS_OFF, {"by": JO})
		var note := "%s s from Sam's getting there" % (tenth / 10.0)
		var poses := drawn(t, state, now, Town.IN_TOWN, seen, "out" if tenth < 0 else "", note)
		goes_on(t, saw, poses, Town.IN_TOWN, note)
		saw = poses
		var sams := poses.filter(func(pose: Dictionary) -> bool: return pose.key in ["out", "parked"])
		t.eq(sams.size(), 1, "Sam's cab, %s: %s" % [note, poses])
		if sams.size() == 1:
			if was.is_finite():
				t.ok(sams[0].at.distance_to(was) < 1.5 and sams[0].at.x >= was.x - 0.001, "on smoothly, %s: %s then %s" % [note, was, sams[0].at])
			was = sams[0].at
	t.ok(was.distance_to(Town.RANK) < 0.001, "at the rank in the end: %s" % was)
	# Later Sam rides home in it, seen only once it's gone, by a friend in town: it's the one driving off, with no other left at
	# the rank.
	var later := arrives + 30.0 * SECOND
	state.people[JO].where = Town.IN_TOWN
	state.people[SAM].where = Town.RIDING
	state.taxi.home = cab("going", later + Taxi.RIDE, later, {"by": SAM, "riders": [SAM]})
	var poses := CabLook.found(state, later + 1.0 * SECOND, Town.IN_TOWN, seen)
	t.eq(of_key(poses, "parked").size(), 0, "none parked as Sam's drives off: %s" % [poses])
	t.eq(of_key(poses, "home").size(), 1, "Sam's drives off: %s" % [poses])


# A ride that set off late, as one waiting for the cab pulling in to the rank, is seen driving off for less, so the fades and
# the pull-in still fit, and never goes back to driving off once it's faded.
func test_a_late_start_drives_off_for_less(t):
	var ride: float = Taxi.RIDE * Day.SECONDS_AN_HOUR
	var needs := 2.0 * RideView.FADES + RideView.DARK_AT_LEAST + RideView.PULLS_IN
	for late in [0.0, 2.2, 2.4, 3.0, 4.0, 4.5, 4.7, 5.0, 6.0]:
		var was := ""
		var phases := []
		var dark := 0
		for tenth in roundi((ride - late) * 10.0):
			var since := tenth / 10.0
			var phase := RideView.phase(since, ride - late - since)
			if phase == "dark":
				dark += 1
			if phase != was:
				phases.append(phase)
				was = phase
		if ride - late >= needs:
			t.ok(dark >= roundi(RideView.DARK_AT_LEAST * 10.0) - 1, "late %s: the black lasts %s tenths" % [late, dark])
		var all := ["off", "fading_out", "dark", "fading_in", "pulling_in"]
		t.ok(phases.all(func(one: String) -> bool: return one in all), "late %s: %s" % [late, phases])
		t.eq(phases.slice(-2), ["fading_in", "pulling_in"], "late %s ends pulling in: %s" % [late, phases])
		t.eq(phases.count("off"), 1 if ride - late > needs else 0, "late %s drives off once at most: %s" % [late, phases])


# In town, with three: Sam's cab pulls in as Jo and Kim wait, and the parked cab gives way. Jo then hops in and goes, and Kim
# walks off out of town: the parked cab drives on out of sight all the same, and no cab vanishes mid-street.
func test_the_parked_cab_giving_way_drives_on_out_of_sight(t):
	for hops_in in [-30, -20, -5]:
		var left_at := DAY + 9.0
		var state := riding("out", left_at)
		state.people[JO].where = Town.IN_TOWN
		state.people["Kim"] = {"here": true, "where": Town.IN_TOWN}
		var arrives: float = state.taxi.out.at
		var seen := {}
		var saw := []
		var gave_way := false
		for tenth in range(-roundi(CabLook.IN_SIGHT * 10.0) - 5, 80):
			var now := arrives + tenth / 10.0 * SECOND
			if tenth == hops_in:
				state.people[JO].where = Town.RIDING
				state.people["Kim"].where = Town.STOP
				state.taxi.home = cab("waiting", now, now + Taxi.WAITS, {"by": JO, "riders": [JO]})
			if tenth == hops_in + 5:
				state.taxi.home = cab("going", now + Taxi.RIDE, now, {"by": JO, "riders": [JO]})
			if tenth == 0:
				state.people[SAM].where = Town.IN_TOWN
				state.taxi.out = {}
			var note := "Jo in at %s, %s s from Sam's getting there" % [hops_in / 10.0, tenth / 10.0]
			var poses := drawn(t, state, now, Town.IN_TOWN, seen, "", note)
			goes_on(t, saw, poses, Town.IN_TOWN, note)
			saw = poses
			gave_way = gave_way or poses.any(func(pose: Dictionary) -> bool: return pose.id == "after parked")
		t.ok(gave_way, "Jo in at %s: the parked cab gave way" % (hops_in / 10.0))


# At the stop, where the last cab to town stopped is forgotten once it's gone: a rider who didn't see the next one come into
# sight, as their view was in town, sees it at the stand.
func test_where_the_last_cab_stopped_is_forgotten(t):
	var state := a_day(9.0)
	var seen := {"to:%s:out" % Town.STOP: Taxi.STAND + Vector2(CabLook.BEHIND, 0.0), "clears:%s:out" % Town.STOP: INF, "gets there:%s:out" % Town.STOP: DAY + 9.0}
	CabLook.poses(state, DAY + 9.1, Town.STOP, seen)
	t.ok(not seen.has("to:%s:out" % Town.STOP) and not seen.has("clears:%s:out" % Town.STOP), "forgotten: %s" % [seen])
	var now := DAY + 9.2
	state.taxi.out = cab("waiting", now - SECOND, now + Taxi.WAITS)
	var poses := of_key(CabLook.poses(state, now, Town.STOP, seen), "out")
	t.eq(poses.map(func(pose): return pose.at), [Taxi.STAND], "at the stand")


# What I'd seen of the stop's cabs before I left is forgotten as I get back, and the town's as I get there: a cab rung while
# I was away is never drawn where an old one stopped. What's kept by a cab and a time stays.
func test_stale_cab_memory_goes_with_the_place(t):
	var seen := {"to:stop:out": Taxi.STAND + Vector2(CabLook.BEHIND, 0.0), "clears:stop:out": INF, "gets there:stop:out": DAY + 9.0,
		"arrived:stop:home": {"at": DAY + 9.0, "to": Taxi.STAND}, "rank filled:town:": DAY + 9.0, "to:town:out": Town.RANK,
		"arrived:town:out": {"at": DAY + 9.0, "to": Town.RANK}, "departs:town:home@75.5": 75.6, "to:home@75.7": Taxi.STAND,
		"comes:out@75.1": [3.8, 0.0]}
	var at_stop := seen.duplicate(true)
	Main.forget_cabs_at(at_stop, Town.STOP)
	t.eq(at_stop.keys(), ["rank filled:town:", "to:town:out", "arrived:town:out", "departs:town:home@75.5", "to:home@75.7", "comes:out@75.1"], "")
	var in_town := seen.duplicate(true)
	Main.forget_cabs_at(in_town, Town.IN_TOWN)
	t.eq(in_town.keys(), ["to:stop:out", "clears:stop:out", "gets there:stop:out", "arrived:stop:home", "departs:town:home@75.5", "to:home@75.7", "comes:out@75.1"], "")
	# On screen: back home from town, a cab that waits now is at the stand, whatever was seen there before.
	await open_main()
	land.traffic._until_next = [1e9, 1e9]
	land.state.hour = 9.0
	land.send_to(SAM, Town.IN_TOWN, Town.to_sim(Town.ARRIVES[0]))
	tell()
	await frames()
	main._cabs_seen["to:stop:out"] = Taxi.STAND + Vector2(CabLook.BEHIND, 0.0)
	main._cabs_seen["clears:stop:out"] = INF
	var now := Pages.now(land.state)
	land.change({"do": "taxi_cab", "cab": "out", "taxi": cab("waiting", now, now + Taxi.WAITS, {"by": JO})})
	land.send_to(SAM, Town.STOP, Plot.START)
	tell()
	await frames(3)
	t.eq(main.folks.place, Town.STOP, "")
	t.ok(not main._cabs_seen.has("to:stop:out"), "")
	near_spot(t, Vector2(main.cab_look.position.x, main.cab_look.position.z), Taxi.STAND, "the cab that waits is at the stand")
	close_main()


# A Q or E turn that's still going as the place changes under the black ends where it was meant to: the stop's turn I keep is
# one more round, and the town's shown half a turn from it.
func test_a_turn_across_a_place_change(t):
	await open_main()
	land.traffic._until_next = [1e9, 1e9]
	land.state.hour = 9.0
	var kept: int = main._wanted_turn
	main.turn_camera(1)
	await frames(2)
	t.ok(main._is_turning, "turning")
	land.send_to(SAM, Town.IN_TOWN, Town.to_sim(Town.ARRIVES[0]))
	tell()
	await frames(2)
	await Engine.get_main_loop().create_timer(Main.TURN_SECONDS + 0.2).timeout
	await frames(2)
	t.ok(not main._is_turning, "")
	var step := 2 if main.screen.is_square() else 1
	t.eq(main._wanted_turn, posmod(kept + step, Iso.TURNS), "the stop's turn, one more round")
	t.eq(Iso.turn, posmod(kept + step + Main.TOWN_TURN, Iso.TURNS), "the town's, half a turn from it")
	t.eq(ViewSettings.load_turn(main.settings_path), main._wanted_turn, "and that's what's kept")
	# And a turn in town, then home: the stop's as I left it, plus that turn.
	main.turn_camera(1)
	await Engine.get_main_loop().create_timer(Main.TURN_SECONDS + 0.2).timeout
	await frames(2)
	t.eq(main._wanted_turn, posmod(kept + step * 2, Iso.TURNS), "")
	land.send_to(SAM, Town.STOP, Plot.START)
	tell()
	await frames(2)
	t.eq(Iso.turn, main._wanted_turn, "home, at the stop's turn")
	close_main()


# A cab rung away along the road comes, waits and goes the same way there as at the land's west end, moved along with it,
# and picks how it comes by the cars there.
func test_a_cab_away_along_the_road_is_drawn_there(t):
	var along := Vector2(66.5, 0.0)
	var now := DAY + 9.2
	var at_end := a_day(9.0)
	at_end.taxi.out = cab("waiting", now - SECOND, now + Taxi.WAITS)
	var by_me := a_day(9.0)
	by_me.taxi.out = at_end.taxi.out.duplicate(true)
	by_me.taxi.stand = Taxi.STAND.x + along.x
	t.eq(of_key(CabLook.poses(by_me, now, Town.STOP, {}), "out").map(func(pose): return pose.at), [Taxi.STAND + along], "waiting there")
	for left in [CabLook.IN_SIGHT - 0.5, 2.0, 0.5]:
		var coming: float = now + left / Day.SECONDS_AN_HOUR
		at_end.taxi.out = cab("coming", coming, coming)
		by_me.taxi.out = at_end.taxi.out.duplicate(true)
		var here := of_key(CabLook.poses(at_end, now, Town.STOP, {}), "out")
		var there := of_key(CabLook.poses(by_me, now, Town.STOP, {}), "out")
		t.eq([here.size(), there.size()], [1, 1], "coming, %s s off" % left)
		if here.size() == 1 and there.size() == 1:
			t.ok(there[0].at.distance_to(here[0].at + along) < 0.001, "the same way, %s s off: %s, %s" % [left, here, there])
	# In the lane, right where it'd be.
	var car := Vector2(CabDrive.still_to_go(CabLook.IN_SIGHT - 0.5), Plot.NEAR_LANE - Taxi.STAND.y)
	var soon := now + (CabLook.IN_SIGHT - 0.5) / Day.SECONDS_AN_HOUR
	by_me.taxi.out = cab("coming", soon, soon)
	var seen := {}
	CabLook.poses(by_me, now, Town.STOP, seen, [{"at": Taxi.STAND + along + car, "kind": "car"}])
	t.ok(not seen.values().has(CabLook.COMES[0]), "it comes another way for a car in the lane by it: %s" % [seen])
	seen = {}
	CabLook.poses(by_me, now, Town.STOP, seen, [{"at": Taxi.STAND + car, "kind": "car"}])
	t.ok(seen.values().has(CabLook.COMES[0]), "but not one by the land's west end: %s" % [seen])


# Beside the waiting cab, at its back, where facing west is facing it.
func by_the_cab() -> Vector2:
	return Taxi.stand_of(land.state) + Vector2(2.2, 0.0)
