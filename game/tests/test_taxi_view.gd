extends "res://tests/build_main.gd"

# Wal's Cabs on screen: the Taxi app, the strip over the hotbar, the cab drawn at the stand and the rank, and F to hop in at
# both. The ride itself, off up the highway and into town, is test_ride_view's.

const ROOM := UiSize.LEAST_ROOM - Vector2.ONE * Hud.MARGIN * 2.0
const BY_THE_CAB := Vector2(0.3, -0.45)
const WEST := PI
# Ten players with the longest names there can be, in the widest letters.
const LONG := ["WWWWWWWWWWWWWWWA", "WWWWWWWWWWWWWWWB", "WWWWWWWWWWWWWWWC", "WWWWWWWWWWWWWWWD", "WWWWWWWWWWWWWWWE",
	"WWWWWWWWWWWWWWWF", "WWWWWWWWWWWWWWWG", "WWWWWWWWWWWWWWWH", "WWWWWWWWWWWWWWWI", "WWWWWWWWWWWWWWWJ"]

var _window := []
var _session_was := []


# A day with a cab, in now units, for the static checks.
static func a_day(hour: float, taxi := {}) -> Dictionary:
	var state := {"day": 3, "hour": hour, "money": 100, "people": {SAM: {"here": true}, JO: {"here": true}}, "taxi": Taxi.none()}
	state.taxi.merge(taxi, true)
	return state


static func cab(doing: String, at: float, until: float, more := {}) -> Dictionary:
	return {"by": SAM, "doing": doing, "at": at, "until": until, "warned": false, "riders": [], "holds": {}}.merged(more, true)


# The first cab drawn in a place at now, or {}, with cars on the road as they're drawn.
static func pose(in_state: Dictionary, now: float, place: String, cars := []) -> Dictionary:
	var all := CabLook.poses(in_state, now, place, null, cars)
	return all[0] if not all.is_empty() else {}


func test_app_says_whats_happening(t):
	var day := 3
	var state := {"day": day, "hour": 9.0 + 8.0 / 60.0, "taxi": {"out": {"doing": "waiting", "until": day * 24 + 9.5}, "home": {}, "last": {}}}
	t.eq(TaxiApp.status(state), "Waiting by the road: 0:22")
	t.eq(TaxiApp.in_town_line(["Sam", "Jo"]), "In town: Sam and Jo")
	t.eq(TaxiApp.in_town_line([]), "Nobody's in town.")
	state.taxi.out = {"doing": "coming", "at": day * 24 + 9.2, "until": day * 24 + 9.2}
	t.eq(TaxiApp.status(state), "On its way")
	state.taxi.out = {"doing": "going", "at": day * 24 + 9.3, "until": day * 24 + 9.1}
	t.eq(TaxiApp.status(state), "On the road to town")
	state.taxi.out = {}
	t.eq(TaxiApp.status(state), "")


func test_late_ring_says_how_long_in_town(t):
	t.eq(TaxiApp.late_line(a_day(15.0 + 35.0 / 60.0), SAM), "You'd have about 40 minutes in town.", "a ring at 3:35 pm")
	t.eq(TaxiApp.late_line(a_day(15.0), SAM), "You'd have about 75 minutes in town.", "at 3 on the dot")
	t.eq(TaxiApp.late_line(a_day(15.0 + 37.0 / 60.0), SAM), "You'd have about 35 minutes in town.", "rounded down to 5")
	t.eq(TaxiApp.late_line(a_day(14.9), SAM), "", "only after 3 pm")
	t.eq(TaxiApp.late_line(a_day(16.0), SAM), "", "nor once Wal's stopped running to town")
	t.eq(TaxiApp.late_line(a_day(15.5, {"out": cab("coming", 3 * 24 + 15.6, 3 * 24 + 15.6)}), SAM), "", "nor once one's coming")
	# Only while I could ring: not from town, nor short of the fare.
	var away := a_day(15.5)
	away.people[SAM].where = Town.IN_TOWN
	t.eq(TaxiApp.late_line(away, SAM), "", "not from town")
	var poor := a_day(15.5)
	poor.money = 9
	t.eq(TaxiApp.late_line(poor, SAM), "", "nor when the fare's too dear")


func test_ring_is_greyed_with_the_reason(t):
	t.eq(TaxiApp.why_not(a_day(9.0), SAM), "")
	t.eq(TaxiApp.why_not(a_day(8.0), SAM), Taxi.NOT_RUNNING)
	t.eq(TaxiApp.why_not(a_day(9.0, {"out": cab("waiting", 3 * 24 + 9.0, 3 * 24 + 9.4)}), SAM), Taxi.WAITING)
	var poor := a_day(9.0)
	poor.money = 9
	t.eq(TaxiApp.why_not(poor, SAM), Orders.TOO_DEAR)
	var away := a_day(9.0)
	away.people[SAM].where = Town.IN_TOWN
	t.eq(TaxiApp.why_not(away, SAM), Homestead.AWAY)
	# The same words the host gives.
	start([SAM])
	land.state.hour = 8.0
	t.eq(land.request(SAM, "ring_taxi", {}), TaxiApp.why_not(land.state, SAM))


func test_countdowns_round_up_to_whole_seconds(t):
	t.eq(CabStrip.countdown(99.0, 98.9), "0:06")
	t.eq(CabStrip.countdown(10.0, 10.0 - 61.2 / 60.0), "1:02")
	t.eq(CabStrip.countdown(10.0, 10.0 - 59.0004 / 60.0), "0:59", "a hair over a second rounds away")
	t.eq(CabStrip.countdown(10.0, 10.5), "0:00", "never below nothing")


func test_only_by_sees_lets_go(t):
	t.ok(CabStrip.shows_go({"by": "Sam", "riders": ["Sam", "Jo"]}, "Sam"))
	t.ok(not CabStrip.shows_go({"by": "Sam", "riders": ["Sam", "Jo"]}, "Jo"))
	t.ok(not CabStrip.shows_go({"by": "Sam", "riders": []}, "Sam"), "only once they're in")
	t.ok(not CabStrip.shows_go({"by": "Sam", "riders": ["Sam"], "warned": true}, "Sam"), "not once it's said")


func test_strip_names_whos_coming(t):
	t.eq(CabStrip.line({"by": "Sam", "riders": ["Sam"], "holds": {"Jo": 99.0}, "until": 99.0, "warned": false}, "Sam", 98.9 + 0.0), "In Wal's cab: Sam. Jo's coming. 0:06")
	t.eq(CabStrip.line({"by": "Sam", "riders": ["Sam", "Jo"], "holds": {"Kim": 99.0, "Al": 99.0}, "until": 99.0, "warned": false}, "Jo", 98.9), "In Wal's cab: Sam and Jo. Kim and Al are coming. 0:06")
	t.eq(CabStrip.line({"by": "Sam", "riders": ["Sam"], "holds": {}, "until": 99.0, "warned": false}, "Jo", 98.9), "Wal's cab is here for town. 0:06")
	t.eq(CabStrip.line({"by": "Sam", "riders": ["Sam"], "holds": {"Jo": 99.0}, "until": 99.0, "warned": false}, "Jo", 98.9), "You're coming. 0:06")
	t.eq(CabStrip.line({"by": "Sam", "riders": ["Sam"], "holds": {}, "until": 99.0, "warned": true}, "Sam", 98.9), "Leaving in 0:06…")
	t.eq(CabStrip.line({"by": "Sam", "riders": ["Sam"], "holds": {}, "until": 99.0, "warned": false}, "Jo", 98.9, "home"), "Wal's cab home is at the rank. 0:06")


func test_coming_shows_while_it_would_buy_time(t):
	var at := 3 * 24 + 9.0
	var second := 1.0 / Day.SECONDS_AN_HOUR
	var cap := at + 7.0
	var fresh := cab("waiting", at, at + Taxi.WAITS)
	t.ok(CabStrip.shows_coming(fresh, JO, at, cap), "not held yet: saying I'm coming is worth it")
	# Pressed as it pulled up: the hold ends before the cab would go anyway, so pressing again buys nothing.
	var held := cab("waiting", at, at + Taxi.WAITS, {"holds": {JO: at + Taxi.HOLDS}})
	t.ok(not CabStrip.shows_coming(held, JO, at + 2.0 * second, cap), "a press now adds nothing")
	# Later on, a press would hold it past when it goes: Coming! is back.
	var later := at + Taxi.WAITS - 1.0 * second
	t.ok(CabStrip.shows_coming(held, JO, later, cap), "a press now holds it longer")
	var still := at + 20.0 * second
	t.ok(CabStrip.shows_coming(held, JO, still, cap), "while my hold's still on, a press now holds it longer")
	t.ok(not CabStrip.shows_coming(held, JO, still, at + Taxi.WAITS + 2.0 * second), "but not when the day's last cab can't wait")
	var most := cab("waiting", at, at + Taxi.HOLDS_AT_MOST, {"holds": {JO: at + Taxi.HOLDS_AT_MOST}})
	t.ok(not CabStrip.shows_coming(most, JO, at + Taxi.HOLDS_AT_MOST - 1.0 * second, cap), "nor past how long Wal waits at most")
	# A hold that's run out is as good as none.
	var gone := cab("waiting", at, at + Taxi.HOLDS_AT_MOST, {"holds": {JO: at + Taxi.HOLDS}})
	t.ok(CabStrip.shows_coming(gone, JO, at + Taxi.HOLDS + second, cap), "my hold's run out")
	t.eq(CabStrip.line(gone, JO, at + Taxi.HOLDS + second), "Wal's cab is here for town. %s" % CabStrip.countdown(gone.until, at + Taxi.HOLDS + second), "not coming any more")
	gone.riders = [SAM]
	t.eq(CabStrip.line(gone, SAM, at + Taxi.HOLDS + second), "In Wal's cab: Sam. %s" % CabStrip.countdown(gone.until, at + Taxi.HOLDS + second), "nobody's said they're coming lately")
	# And it matches what the host does with a press.
	start([SAM, JO])
	land.state.hour = 9.0
	land.state.money = 100
	t.eq(land.request(SAM, "ring_taxi", {}), "")
	land.state.taxi.out.merge({"doing": "waiting", "at": Pages.now(land.state), "until": Pages.now(land.state) + Taxi.WAITS}, true)
	t.eq(land.request(JO, "taxi_coming", {}), "")
	var now := Pages.now(land.state)
	t.ok(not CabStrip.shows_coming(land.state.taxi.out, JO, now, Taxi.today_at(land.state, Taxi.LEAVES_BY)), "pressed")
	var until: float = land.state.taxi.out.until
	land.state.hour += Taxi.WAITS - 1.0 * second
	t.ok(CabStrip.shows_coming(land.state.taxi.out, JO, Pages.now(land.state), Taxi.today_at(land.state, Taxi.LEAVES_BY)), "later")
	t.eq(land.request(JO, "taxi_coming", {}), "")
	t.ok(land.state.taxi.out.until > until + 3.0 * second, "and pressing then did hold it longer")


func test_strip_only_where_the_cab_is(t):
	# Out cab waiting: the strip shows at the stop, not in town. Home cab waiting: in town, not at the stop.
	var now := 3 * 24 + 9.0
	var state := a_day(9.0, {"out": cab("waiting", now, now + 0.3, {"riders": [JO]})})
	state.people[JO].where = Town.RIDING
	t.eq(CabStrip.cab_for(state, SAM), "out", "at the stop")
	t.eq(CabStrip.cab_for(state, JO), "out", "in it")
	state.people[SAM].where = Town.IN_TOWN
	t.eq(CabStrip.cab_for(state, SAM), "", "not in town")
	state.taxi.out = {}
	state.taxi.home = cab("waiting", now, now + 0.3, {"riders": [JO]})
	t.eq(CabStrip.cab_for(state, SAM), "home", "in town")
	t.eq(CabStrip.cab_for(state, JO), "home", "in it")
	state.people[SAM].erase("where")
	t.eq(CabStrip.cab_for(state, SAM), "", "not at the stop")
	state.taxi.home.doing = "going"
	state.people[SAM].where = Town.IN_TOWN
	t.eq(CabStrip.cab_for(state, SAM), "", "nor once it's gone")


func test_the_cab_rolls_in_waits_and_rolls_on(t):
	var day := 3 * 24.0
	var at := day + 9.0
	var state := a_day(9.0, {"out": cab("coming", at, at)})
	var second := 1.0 / Day.SECONDS_AN_HOUR
	t.eq(pose(state, at - (CabLook.IN_SIGHT + 1.0) * second, Town.STOP), {}, "not yet in sight")
	# It comes with the traffic, nose first: along the near lane from the east, then eases off onto the verge at the stand.
	var first: Dictionary = pose(state, at - (CabLook.IN_SIGHT - 0.001) * second, Town.STOP)
	t.near(first.at.y, Plot.NEAR_LANE, "in the near lane: %s" % [first])
	t.ok(first.at.x > CabLook.PULLS_OFF, "east of where it pulls off")
	var was: Dictionary = first
	var on_the_verge := false
	for tenth in range(roundi(CabLook.IN_SIGHT * 10.0) - 1, -1, -1):
		var now: Dictionary = pose(state, at - tenth / 10.0 * second, Town.STOP)
		t.near(now.facing, PI, "facing -x all the way")
		t.ok(now.at.x < was.at.x, "always on, never back: %s then %s" % [was, now])
		t.ok(now.at.y >= was.at.y - 0.0001, "only ever towards the verge")
		if now.at.x > CabLook.PULLS_OFF:
			t.near(now.at.y, Plot.NEAR_LANE, "in the lane till it pulls off")
		on_the_verge = on_the_verge or absf(now.at.y - Taxi.STAND.y) < 0.01 and now.at.x > Taxi.STAND.x + 0.01
		was = now
	t.ok(on_the_verge, "on the verge before it stops")
	near_spot(t, pose(state, at, Town.STOP).at, Taxi.STAND)
	# Its wheels roll forwards.
	var look := CabLook.new()
	look.show_pose(pose(state, at - 1.0 * second, Town.STOP))
	look.show_pose(pose(state, at - 0.9 * second, Town.STOP))
	t.ok(look._rolled > 0.0, "wheels roll forwards: %s" % look._rolled)
	look.free()
	state.taxi.out = cab("waiting", at, at + 0.5)
	var waiting: Dictionary = pose(state, at + 0.1, Town.STOP)
	near_spot(t, waiting.at, Taxi.STAND)
	t.near(waiting.facing, PI, "facing -x")
	t.eq(pose(state, at + 0.1, Town.IN_TOWN), {}, "nobody's in town, so there's none at the rank")
	state.people[JO].where = Town.IN_TOWN
	near_spot(t, pose(state, at + 0.1, Town.IN_TOWN).at, Town.RANK, "with Jo there, one's parked at the rank")
	state.people[JO].erase("where")
	state.taxi.out = cab("going", at + 0.7, at + 0.5)
	var going: Dictionary = pose(state, at + 0.5 + 1.0 * second, Town.STOP)
	t.ok(going.at.x < Taxi.STAND.x, "rolling on west: %s" % [going])
	t.eq(pose(state, at + 0.5 + 4.0 * second, Town.STOP), {}, "and out of sight")


func test_with_no_traffic_it_comes_in_the_lane_from_just_past_the_land(t):
	var at := 3 * 24.0 + 9.0
	var second := 1.0 / Day.SECONDS_AN_HOUR
	var state := a_day(9.0, {"out": cab("coming", at, at)})
	t.ok(CabLook.lane_is_clear([]), "nothing on the road")
	var first: Dictionary = pose(state, at - (CabLook.IN_SIGHT - 0.001) * second, Town.STOP)
	t.ok(absf(first.at.x - 9.5) <= 0.5, "from about x 9.5, at the road's speed: %s" % [first])
	t.near(first.at.y, Plot.NEAR_LANE, "in the near lane")
	t.near(first.facing, PI, "nose first")
	# Cars that aren't in its way leave the lane clear.
	t.ok(CabLook.lane_is_clear([{"at": Vector2(3.0, Plot.FAR_LANE)}]), "one in the far lane")
	t.ok(CabLook.lane_is_clear([{"at": Vector2(CabLook.FROM_X + CabLook.CLEAR_BEHIND + 2.0, Plot.NEAR_LANE)}]), "one well back")
	t.ok(CabLook.lane_is_clear([{"at": Vector2(Taxi.STAND.x - 6.0, Plot.NEAR_LANE)}]), "one gone on past")


func test_a_car_in_the_lane_keeps_the_cab_off_it(t):
	var at := 3 * 24.0 + 9.0
	var second := 1.0 / Day.SECONDS_AN_HOUR
	var state := a_day(9.0, {"out": cab("coming", at, at)})
	var behind := [{"at": Vector2(CabLook.FROM_X + 4.0, Plot.NEAR_LANE)}]
	t.ok(not CabLook.lane_is_clear(behind), "a car a few tiles east")
	t.ok(not CabLook.lane_is_clear([{"at": Vector2(-3.0, Plot.NEAR_LANE + 0.3)}]), "a car over its path")
	# A semi's nose is well ahead of where it's drawn from.
	var semi_at := CabLook.FROM_X + CabLook.CLEAR_BEHIND + 2.0
	t.ok(CabLook.lane_is_clear([{"at": Vector2(semi_at, Plot.NEAR_LANE), "kind": "car"}]), "a car's nose there is clear")
	t.ok(not CabLook.lane_is_clear([{"at": Vector2(semi_at, Plot.NEAR_LANE), "kind": "semi"}]), "a semi's nose isn't")
	t.ok(not CabLook.lane_is_clear([{"at": Vector2(Taxi.STAND.x - CabLook.CLEAR_AHEAD - 2.0, Plot.NEAR_LANE), "kind": "semi"}]), "nor its trailer still over the path")
	# Setting off from the stand, only a car close behind can catch it up, so that car a few tiles east lets it into the lane.
	t.ok(CabLook.lane_is_clear(behind, CabLook.SETS_OFF_FROM), "setting off, that car's far enough back")
	t.ok(not CabLook.lane_is_clear([{"at": Vector2(CabLook.SETS_OFF_FROM + 4.0, Plot.NEAR_LANE)}], CabLook.SETS_OFF_FROM), "but not one close behind")
	var leaving := a_day(9.0, {"out": cab("going", at + Taxi.RIDE, at)})
	var off: Dictionary = pose(leaving, at + 2.4 * second, Town.STOP, behind)
	t.ok(absf(off.at.y - Plot.TURNS_FROM) < 0.1, "off up the land side of the lane ahead of it, as a car keeps left coming out: %s" % [off])
	var was := {}
	for tenth in range(roundi(CabLook.IN_SIGHT * 10.0), -1, -1):
		var now: Dictionary = pose(state, at - (tenth / 10.0 - 0.0001) * second, Town.STOP, behind)
		t.ok(now.at.y > Plot.NEAR_LANE + CabLook.LANE_HALF, "never in the lane: %s" % [now])
		t.near(now.facing, PI, "nose first")
		if not was.is_empty():
			t.ok(now.at.x < was.at.x and now.at.y >= was.at.y - 0.0001, "on towards the stand: %s then %s" % [was, now])
		was = now
	near_spot(t, pose(state, at, Town.STOP, behind).at, Taxi.STAND, "at the stand")
	# The drawn cab decides as it comes into sight, and keeps to it once the car's gone by.
	var look := CabLook.new()
	var seen := {}
	CabLook.follow_all([look], state, at - (CabLook.IN_SIGHT - 0.01) * second, Town.STOP, behind, seen)
	t.ok(look.visible and look.position.z > Plot.NEAR_LANE + CabLook.LANE_HALF, "on the verge from the start: %s" % look.position)
	CabLook.follow_all([look], state, at - 1.0 * second, Town.STOP, [], seen)
	t.ok(look.position.z > Plot.NEAR_LANE + CabLook.LANE_HALF, "still: %s" % look.position)
	# The next one, with the road clear, comes in the lane. And a cab home pulling up goes by the same rule.
	state.taxi.out = {}
	state.taxi.home = cab("going", at + 1.0, at + 1.0 - Taxi.RIDE)
	CabLook.follow_all([look], state, at + 1.0 - (CabLook.IN_SIGHT - 0.01) * second, Town.STOP, [], seen)
	t.near(look.position.z, Plot.NEAR_LANE, "the cab home in the lane")
	state.taxi.home = cab("going", at + 2.0, at + 2.0 - Taxi.RIDE)
	CabLook.follow_all([look], state, at + 2.0 - (CabLook.IN_SIGHT - 0.01) * second, Town.STOP, behind, seen)
	t.ok(look.position.z > Plot.NEAR_LANE + CabLook.LANE_HALF, "the cab home kept off it: %s" % look.position)
	look.free()


func test_the_dropping_off_cab_gives_way(t):
	var at := 3 * 24.0 + 9.0
	var second := 1.0 / Day.SECONDS_AN_HOUR
	var state := a_day(9.0, {"home": cab("going", at, at + Taxi.DROPS_OFF)})
	t.ok(Taxi.is_dropping_off(state.taxi.home), "")
	near_spot(t, pose(state, at + second, Town.STOP).at, Taxi.STAND, "dropping friends off")
	t.eq(pose(state, at + second, Town.STOP).get("key"), "home")
	state.taxi.out = cab("coming", at + 0.5, at + 0.5)
	t.eq(pose(state, at + second, Town.STOP).get("key", ""), "home", "the cab to town isn't in sight yet: the one dropping off stays")
	state.taxi.out = cab("coming", at + 2.0 * second, at + 2.0 * second)
	t.eq(pose(state, at + second, Town.STOP).get("key", ""), "out", "the cab to town is in sight: the one dropping off isn't drawn")
	state.taxi.out = cab("waiting", at, at + 0.5)
	t.eq(pose(state, at + second, Town.STOP).get("key"), "out", "only one at the stand")
	# On the road home, it pulls up at the stop over its last seconds.
	state.taxi.out = {}
	state.taxi.home = cab("going", at, at - Taxi.RIDE)
	t.eq(pose(state, at - (CabLook.IN_SIGHT + 1.0) * second, Town.STOP), {}, "")
	var pulling: Dictionary = pose(state, at - 1.0 * second, Town.STOP)
	t.ok(pulling.at.x > Taxi.STAND.x and pulling.facing == PI, "pulling up nose first, from the east: %s" % [pulling])


func test_a_cab_waits_at_the_rank(t):
	var at := 3 * 24.0 + 9.0
	var second := 1.0 / Day.SECONDS_AN_HOUR
	var state := a_day(9.0)
	t.eq(pose(state, at, Town.IN_TOWN), {}, "none while nobody's in town")
	state.people[SAM].where = Town.IN_TOWN
	state.people[JO].where = Town.IN_TOWN
	near_spot(t, pose(state, at, Town.IN_TOWN).at, Town.RANK, "one there while anyone is")
	t.eq(pose(state, at, Town.IN_TOWN).key, "parked", "")
	t.near(pose(state, at, Town.IN_TOWN).facing, 0.0, "facing along +x")
	t.eq(pose(state, at, Town.STOP), {}, "and none at the stop")
	# Jo hops in: it's Jo's cab home waiting there, and only that one.
	state.people[JO].where = Town.RIDING
	state.taxi.home = cab("waiting", at, at + 0.5, {"riders": [JO]})
	t.eq(CabLook.poses(state, at, Town.IN_TOWN).map(func(one): return [one.key, one.at]), [["home", Town.RANK]], "")
	state.taxi.home = cab("going", at + Taxi.RIDE, at, {"riders": [JO]})
	t.ok(pose(state, at + second, Town.IN_TOWN).at.x > Town.RANK.x, "rolling off")
	t.eq(CabLook.poses(state, at + second, Town.IN_TOWN).size(), 1, "and none parked while it's on the road")
	t.eq(pose(state, at + 5.0 * second, Town.IN_TOWN), {}, "gone home")
	state.people[JO].erase("where")
	state.taxi.home = cab("going", at, at + Taxi.DROPS_OFF)
	t.ok(pose(state, at + second, Town.IN_TOWN).at.x < Town.RANK.x, "the next one pulls up for Sam")
	near_spot(t, pose(state, at + 3.0 * second, Town.IN_TOWN).at, Town.RANK)


func test_f_at_the_stand_faces_west(t):
	var at := 3 * 24.0 + 9.0
	var state := a_day(9.0, {"out": cab("waiting", at, at + 0.5)})
	t.ok(Hands.faces_the_cab(state, SAM, BY_THE_CAB, WEST), "")
	t.ok(Hands.faces_the_cab(state, SAM, BY_THE_CAB, WEST + deg_to_rad(55.0)), "near enough west")
	t.ok(not Hands.faces_the_cab(state, SAM, BY_THE_CAB, WEST + deg_to_rad(65.0)), "")
	t.ok(not Hands.faces_the_cab(state, SAM, BY_THE_CAB, 0.0), "facing the land")
	t.ok(not Hands.faces_the_cab(state, SAM, Vector2(3.0, -0.45), WEST), "too far along")
	state.taxi.out.doing = "coming"
	t.ok(not Hands.faces_the_cab(state, SAM, BY_THE_CAB, WEST), "not till it's waiting")
	state.taxi.out.doing = "waiting"
	state.people[SAM].where = Town.RIDING
	t.ok(not Hands.faces_the_cab(state, SAM, BY_THE_CAB, WEST), "not from in it")


func test_f_at_the_rank(t):
	var at := 3 * 24.0 + 9.0
	var state := a_day(9.0)
	state.people[SAM].where = Town.IN_TOWN
	var by_the_rank := Town.RANK + Vector2(0.0, -1.4)
	t.ok(TownHands.by_the_rank(state, SAM, by_the_rank), "")
	t.ok(not TownHands.by_the_rank(state, SAM, Town.RANK + Vector2(8.0, -1.4)), "too far")
	state.taxi.home = cab("going", at + Taxi.RIDE, at)
	t.ok(not TownHands.by_the_rank(state, SAM, by_the_rank), "it's on the road")
	state.taxi.home = cab("going", at, at + Taxi.DROPS_OFF)
	t.ok(TownHands.by_the_rank(state, SAM, by_the_rank), "a new one's there")
	state.people[SAM].erase("where")
	t.ok(not TownHands.by_the_rank(state, SAM, by_the_rank), "not from the stop")


# A real window, the smallest there is, with a unit to each pixel, so words are as big as they would be. After a frame: the
# first frame a headless run draws shrinks the window, and it would undo this.
func in_small_window(names: Array) -> void:
	var root: Window = Engine.get_main_loop().root
	await Engine.get_main_loop().process_frame
	_window = [root.size, root.content_scale_size]
	root.size = Vector2i(UiSize.LEAST_ROOM)
	root.content_scale_size = Vector2i(UiSize.LEAST_ROOM)
	start(names)
	land.state.hour = 15.5
	land.state.money = 5000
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


func test_ten_long_names_fit(t):
	# Ten 16-letter names: the strip and the app each fit at 1090×617. The ride's black is test_ride_view's.
	await in_small_window(LONG)
	var tree: SceneTree = Engine.get_main_loop()
	var now := Pages.now(land.state)
	var me: String = LONG[9]
	land.state.taxi.out = cab("waiting", now, now + 0.4, {"by": LONG[0], "riders": LONG.slice(0, 5), "holds": {LONG[5]: now + 0.3, LONG[6]: now + 0.3, me: now + 0.3}})
	var strip := CabStrip.new()
	tree.root.add_child(strip)
	for who in [LONG[0], me]:
		strip.show_for(land.state, who)
		await tree.process_frame
		await tree.process_frame
		var wide := strip.get_combined_minimum_size()
		t.ok(wide.x <= ROOM.x and wide.y <= ROOM.y / 3.0, "the strip for %s fits: %s" % [who, wide])
	strip.free()
	for name in LONG.slice(0, 8):
		land.state.people[name].where = Town.IN_TOWN
	land.state.taxi.out = {}
	land.state.hour = 15.0
	var phone := PhonePanel.new(PhonePanel.TAXI)
	tree.root.add_child(phone)
	for frame in 3:
		phone.fit(ROOM)
		await tree.process_frame
	var size := phone.get_combined_minimum_size()
	t.ok(size.x <= ROOM.x and size.y <= ROOM.y, "the Taxi app fits: %s" % size)
	t.ok(phone.screen_width() <= PhonePanel.SCREEN_WIDTH + 0.5, "no wider than the screen: %s" % phone.screen_width())
	t.ok(phone.taxi() != null, "")
	phone.free()
	leave_small_window()


func test_the_app_rings_wal(t):
	await in_small_window([SAM])
	land.state.hour = 9.0
	var tree: SceneTree = Engine.get_main_loop()
	var phone := PhonePanel.new(PhonePanel.TAXI)
	tree.root.add_child(phone)
	await tree.process_frame
	var app := phone.taxi()
	t.ok(not app.ring_button.disabled, "")
	app.ring_button.pressed.emit()
	t.eq(land.state.taxi.out.get("doing", ""), "coming", "Ring Wal asks the host")
	phone.refresh()
	t.ok(app.ring_button.disabled, "greyed now")
	t.eq(app.why.text, Taxi.ON_ITS_WAY, "with the reason")
	t.eq(app.status_words.text, "On its way", "")
	phone.free()
	leave_small_window()


func test_the_phone_lists_taxi(t):
	t.eq(PhonePanel.APPS[PhonePanel.TAXI], {"name": "Taxi", "icon": "taxi"})
	t.ok(not PhonePanel.APPS.values().any(func(one): return one.name == "Business"), "no Business app")


# The whole trip on one PC: ring, F at the stand, Let's go, the ride, the town, F at the rank, and home.
func test_the_whole_trip_on_screen(t):
	await open_main()
	land.traffic._until_next = [1e9, 1e9]
	land.state.hour = 9.0
	land.change({"do": "money", "money": 100})
	tell()
	land.stand(SAM, BY_THE_CAB)
	t.eq(land.request(SAM, "ring_taxi", {}), "")
	await run_for(6.0)
	t.eq(land.state.taxi.out.doing, "waiting", "")
	t.ok(main.cab_look.visible, "the cab's drawn")
	near_spot(t, Vector2(main.cab_look.position.x, main.cab_look.position.z), Taxi.stand_of(land.state), "at the stand")
	t.ok(main.cab_strip.visible, "the strip shows at the stop")
	# Walked over to it, facing the other way: F is something else.
	land.stand(SAM, by_the_cab())
	main.folks.spot = by_the_cab()
	main.folks.facing = 0.0
	t.ok(not main.hands.can_hop_in(), "")
	main.folks.facing = WEST
	t.ok(main.hands.can_hop_in(), "")
	t.eq(main._what_now(), [Keys.part("use_facing"), {"words": "Hop in"}], "the hint")
	press(KEY_F)
	tell()
	await frames()
	t.eq(Homestead.where_of(land.state, SAM), Town.RIDING, "in the cab")
	t.ok(main.cab_strip.visible and main.cab_strip.go_button.visible, "Let's go for whoever's in first")
	main.cab_strip.go_button.pressed.emit()
	tell()
	await frames()
	t.eq(land.state.taxi.out.doing, "going", "alone, it goes at once")
	t.ok(main._radios.music.cab_level >= 0.0, "the cab's radio")
	t.ok(not main.cab_strip.visible, "")
	await run_for(11.0)
	t.eq(Homestead.where_of(land.state, SAM), Town.IN_TOWN, "")
	t.eq(main.folks.place, Town.IN_TOWN, "on the main street")
	await frames()
	t.ok(not main.ride_view.visible, "no black once I'm out")
	t.ok(main.cab_look.visible, "a cab at the rank")
	near_spot(t, Vector2(main.cab_look.position.x, main.cab_look.position.z), Town.RANK, "")
	land.stand(SAM, Town.to_sim(Town.RANK + Vector2(0.0, -1.4)))
	main.folks.spot = Town.RANK + Vector2(0.0, -1.4)
	t.eq(main._what_now(), [Keys.part("use_facing"), {"words": "Hop in"}], "the rank's hint")
	press(KEY_F)
	tell()
	await frames()
	t.eq(Homestead.where_of(land.state, SAM), Town.RIDING, "in the cab home")
	main.cab_strip.go_button.pressed.emit()
	tell()
	await run_for(11.0)
	t.eq(Homestead.where_of(land.state, SAM), Town.STOP, "home")
	t.eq(main.folks.place, Town.STOP, "")
	t.ok(main.cab_look.visible, "the cab drops me at the stand")
	close_main()


# A friend's trip, as I hear it at the stop: who rang, Wal leaving, who went to town, and what they came back with. A town pallet
# says who it's from.
func test_a_friends_trip_in_the_news(t):
	await open_main()
	land.traffic._until_next = [1e9, 1e9]
	land.arrive(JO, Looks.clean({"name": JO}))
	land.stand(JO, Plot.START_SPOTS[1])
	land.state.hour = 9.0
	land.change({"do": "money", "money": 100})
	tell()
	var news: News = main.around.news
	land.stand(JO, BY_THE_CAB)
	t.eq(land.request(JO, "ring_taxi", {}), "")
	tell()
	t.ok("Jo rang Wal's Cabs. The cab's on its way." in news.showing(), "%s" % [news.showing()])
	await run_for(6.0)
	land.stand(JO, by_the_cab())
	t.eq(land.request(JO, "taxi_hop_in", {}), "")
	t.eq(land.request(JO, "taxi_go", {}), "")
	tell()
	t.ok("Wal's leaving for town in 10 seconds." in news.showing(), "I'm not in it: %s" % [news.showing()])
	await run_for(11.0)
	t.ok("Jo went to town." in news.showing(), "%s" % [news.showing()])
	await run_for(11.0)
	t.eq(Homestead.where_of(land.state, JO), Town.IN_TOWN, "")
	# What Jo bought: a star in the bag, the bowser on tomorrow's pallet.
	var town: Dictionary = land.state.town.duplicate(true)
	town.trips[JO] = {"carried": {"neon_star": 1}, "coming": {"find_bowser": 1}}
	land.change({"do": "town", "town": town})
	land.stand(JO, Town.to_sim(Town.RANK + Vector2(0.0, -1.4)))
	var before := news.showing()
	t.eq(land.request(JO, "taxi_hop_in", {}), "")
	t.eq(land.request(JO, "taxi_go", {}), "")
	tell()
	t.eq(news.showing().filter(func(line): return not line in before), [], "the cab home leaves quietly")
	await run_for(11.0)
	t.eq(Homestead.where_of(land.state, JO), Town.STOP, "home")
	t.ok("Jo's back from town with a neon star. An old bowser's coming tomorrow." in news.showing(), "%s" % [news.showing()])
	# A second trip the same day names only what came back from it.
	t.eq(main.this_trip(JO), {"carried": {"neon_star": 1}, "coming": {"find_bowser": 1}}, "")
	main._trip_from[JO] = {"carried": {"neon_star": 1}, "coming": {"find_bowser": 1}}
	t.eq(main.this_trip(JO), {"carried": {}, "coming": {}}, "")
	Session.changed.emit({"do": "delivered", "from": TownTrade.FROM, "by": JO, "id": 0, "buyers": [SAM, JO]})
	t.ok("The things from town for Sam and Jo are here. Click the pallet by the road to unpack it" in news.showing(), "%s" % [news.showing()])
	close_main()


# A friend's trip in counts: getting home names only what they bought since they last got to town, seeds and all, and a trip
# reset overnight, or one I never saw start, is named whole.
func test_a_friends_trip_with_counts(t):
	await open_main()
	land.traffic._until_next = [1e9, 1e9]
	land.arrive(JO, Looks.clean({"name": JO}))
	land.stand(JO, Plot.START_SPOTS[1])
	land.state.hour = 9.0
	land.change({"do": "money", "money": 100})
	tell()
	var news: News = main.around.news
	land.stand(JO, BY_THE_CAB)
	t.eq(land.request(JO, "ring_taxi", {}), "")
	tell()
	await run_for(6.0)
	land.stand(JO, by_the_cab())
	t.eq(land.request(JO, "taxi_hop_in", {}), "")
	t.eq(land.request(JO, "taxi_go", {}), "")
	# What Jo bought on an earlier trip today.
	var town: Dictionary = land.state.town.duplicate(true)
	town.trips[JO] = {"carried": {"radish_seeds": 3}, "coming": {}}
	land.change({"do": "town", "town": town})
	tell()
	await run_for(22.0)
	t.eq(Homestead.where_of(land.state, JO), Town.IN_TOWN, "")
	t.eq(main._trip_from.get(JO), {"carried": {"radish_seeds": 3}, "coming": {}}, "a copy of the trip so far")
	# Five more radish seeds and a radio.
	town = land.state.town.duplicate(true)
	town.trips[JO] = {"carried": {"radish_seeds": 8, "wireless": 1}, "coming": {}}
	land.change({"do": "town", "town": town})
	tell()
	t.eq(main._trip_from.get(JO), {"carried": {"radish_seeds": 3}, "coming": {}}, "a copy, not the trip itself")
	t.eq(main.this_trip(JO), {"carried": {"radish_seeds": 5, "wireless": 1}, "coming": {}}, "")
	land.stand(JO, Town.to_sim(Town.RANK + Vector2(0.0, -1.4)))
	t.eq(land.request(JO, "taxi_hop_in", {}), "")
	t.eq(land.request(JO, "taxi_go", {}), "")
	tell()
	await run_for(11.0)
	t.eq(Homestead.where_of(land.state, JO), Town.STOP, "home")
	t.ok("Jo's back from town with some radish seeds and a radio." in news.showing(), "%s" % [news.showing()])
	# After the overnight reset: fewer than _trip_from held, so the whole trip.
	main._trip_from[JO] = {"carried": {"radish_seeds": 3}, "coming": {}}
	town = land.state.town.duplicate(true)
	town.trips[JO] = {"carried": {"radish_seeds": 2}, "coming": {}}
	land.change({"do": "town", "town": town})
	tell()
	t.eq(main.this_trip(JO), {"carried": {"radish_seeds": 2}, "coming": {}}, "")
	main._trip_from.erase(JO)
	t.eq(main.this_trip(JO), {"carried": {"radish_seeds": 2}, "coming": {}}, "never saw Jo get there")
	t.eq(main._trip_of("Kim"), {"carried": {}, "coming": {}}, "no trip")
	t.eq(main.this_trip("Kim"), {"carried": {}, "coming": {}}, "")
	close_main()


# At a quarter to five, whoever's still in town hears the last cab's coming, on screen.
func test_the_last_warning_shows_in_town(t):
	await open_main()
	land.traffic._until_next = [1e9, 1e9]
	land.arrive(JO, Looks.clean({"name": JO}))
	land.stand(JO, Plot.START_SPOTS[1])
	land.state.hour = Taxi.LAST_WARNING - 2.0 / 60.0
	land.send_to(SAM, Town.IN_TOWN, Town.to_sim(Town.ARRIVES[0]))
	tell()
	await frames()
	t.eq(main.folks.place, Town.IN_TOWN, "")
	var news: News = main.around.news
	t.ok(not TownWords.LAST_WARNING in news.showing(), "")
	await run_for(3.0)
	t.ok(TownWords.LAST_WARNING in news.showing(), "said to me in town: %s" % [news.showing()])
	t.ok(news.is_visible_in_tree(), "and on screen")
	await run_for(Taxi.LAST_HOME * 60.0 - land.state.hour * 60.0 + 0.5)
	t.ok(TownWords.LAST in news.showing(), "the last cab: %s" % [news.showing()])
	await frames()
	t.ok(main.folks.is_riding(), "riding home")
	t.near(news.over, main.hud.top_of_bar(), "the news sits over the hotbar, as ever")
	close_main()


# The cab's strip, its hint and its card when something else is going on: holding something to set down, a chat, and the
# host going away mid-ride.
func test_the_cab_at_odd_moments(t):
	await open_main()
	var tree: SceneTree = Engine.get_main_loop()
	land.traffic._until_next = [1e9, 1e9]
	land.state.hour = 9.0
	land.change({"do": "money", "money": 100})
	tell()
	land.stand(SAM, BY_THE_CAB)
	t.eq(land.request(SAM, "ring_taxi", {}), "")
	await run_for(6.0)
	land.stand(SAM, by_the_cab())
	main.folks.spot = by_the_cab()
	main.folks.facing = WEST
	# A bell in my hand, its outline out: F still hops in, and the hint says so.
	var bar := Bag.empty(Things.BAR)
	Bag.put(bar, "bell", 1)
	land.set_person(SAM, {"bar": bar})
	tell()
	main.hands.pick_slot(0)
	await frames()
	main._pointer = main.screen.on_screen(Vector3(by_the_cab().x + 2.0, 0.0, by_the_cab().y + 2.0))
	main.hands.step(0.016, main._pointer, true)
	t.ok(main.hands.is_setting_down(), "the bell's outline follows the pointer")
	t.eq(main._what_now(), [Keys.part("use_facing"), {"words": "Hop in"}], "F and the hint agree")
	# A chat with a friend: the strip still shows the cab's waiting.
	main.start_talk(Chats.BY_MOOD.values()[0])
	# Once the chat's risen into place.
	await tree.create_timer(1.0).timeout
	await frames(2)
	t.ok(not main.hud.visible, "the hotbar's put away for the chat")
	t.ok(main.cab_strip.visible, "but the strip stays")
	t.ok(main.cab_strip.get_rect().end.y <= main.talk.top_of_board(), "over the chat's board, not under it")
	main.end_talk()
	# In it and away, then the host goes: nothing of the cab's left, and the music's its own again.
	press(KEY_F)
	tell()
	await frames()
	main.cab_strip.go_button.pressed.emit()
	tell()
	await frames(2)
	t.ok(main.folks.is_riding(), "riding")
	t.ok(main._radios.music.cab_level >= 0.0, "the cab's radio")
	await run_for(5.0)
	t.ok(main.ride_view.visible, "in the dark")
	Session.lost_host.emit(false)
	t.ok(not main.ride_view.visible and not main.cab_strip.visible, "the black's gone at once")
	t.ok(not main.cab_look.visible and not main.other_cab.visible, "and the cab")
	t.eq(main._radios.music.cab_level, -1.0, "the notice's music isn't the cab's")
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


# Where a news line is drawn, on the screen.
static func news_rects(news: News) -> Array:
	var out := []
	for line: Dictionary in news._lines:
		var box := news._size_of(line)
		out.append(Rect2(news.global_position + Vector2(news.left_of(box), news.over - line.up - box.y + News.bounce(line.age)), box))
	return out


# With the cab's strip up, news goes over it, never across it: over the hotbar, and over a chat's board.
func test_news_never_covers_the_cab_strip(t):
	await open_main()
	var tree: SceneTree = Engine.get_main_loop()
	land.traffic._until_next = [1e9, 1e9]
	land.state.hour = 9.0
	land.change({"do": "money", "money": 100})
	tell()
	t.eq(land.request(SAM, "ring_taxi", {}), "")
	await run_for(6.0)
	t.ok(main.cab_strip.visible, "the strip's up")
	# The smallest window, at the biggest UI size, where room's shortest.
	var window := main.get_window()
	var was := [window.content_scale_mode, window.content_scale_factor, window.size]
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	window.size = Vector2i(UiSize.LEAST_ROOM)
	window.content_scale_factor = UiSize.pixels(UiSize.LEAST_ROOM, 8)
	await frames(3)
	var news: News = main.around.news
	news.clear()
	news.say("Jo's back from town.")
	news.say("Jo's back from town with a neon star. An old bowser's coming tomorrow.")
	await tree.create_timer(1.5).timeout
	await frames(2)
	var strip := main.cab_strip.get_global_rect()
	t.eq(news_rects(news).size(), 2, "")
	for rect: Rect2 in news_rects(news):
		t.ok(not rect.intersects(strip), "over the hotbar: %s clear of %s" % [rect, strip])
	main.start_talk(Chats.BY_MOOD.values()[0])
	await tree.create_timer(1.0).timeout
	await frames(2)
	strip = main.cab_strip.get_global_rect()
	t.ok(main.cab_strip.visible, "")
	for rect: Rect2 in news_rects(news):
		t.ok(not rect.intersects(strip), "in a chat: %s clear of %s" % [rect, strip])
	main.end_talk()
	await frames(3)
	# In build mode the tray's over the hotbar's place: the strip's over the tray, where Coming! can be seen and pressed, and
	# the news over the strip.
	main.build_mode.toggle()
	await tree.create_timer(0.5).timeout
	await frames(3)
	t.ok(main.build_mode.is_on and main.tray.visible, "building")
	strip = main.cab_strip.get_global_rect()
	t.ok(main.cab_strip.visible, "the strip's still up")
	t.ok(strip.end.y <= main.tray.top(), "over the tray: %s, tray from %s" % [strip, main.tray.top()])
	t.ok(strip.position.y >= 0.0, "")
	news.say("Jo's back from town.")
	await tree.create_timer(1.5).timeout
	await frames(2)
	for rect: Rect2 in news_rects(news):
		t.ok(not rect.intersects(strip), "building: %s clear of %s" % [rect, strip])
	main.build_mode.toggle()
	window.content_scale_mode = was[0]
	window.content_scale_factor = was[1]
	window.size = was[2]
	close_main()


# Leaving a game forgets the trips I'd heard of and the cabs' own clock, so a new game with the same names starts afresh.
func test_leaving_forgets_trips(t):
	await open_main()
	main._trip_from[JO] = {"carried": {"neon_star": 2}, "coming": {"find_bowser": 1}}
	main._since_clock = 3.0
	main.empty()
	t.eq(main._trip_from, {}, "")
	t.eq(main._since_clock, 0.0, "")
	close_main()


# Beside the waiting cab, at its back, where facing west is facing it.
func by_the_cab() -> Vector2:
	return Taxi.stand_of(land.state) + Vector2(2.2, 0.0)
