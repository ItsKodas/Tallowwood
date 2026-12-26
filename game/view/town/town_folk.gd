class_name TownFolk
extends Node3D

# Tallowwood's own people, the same on every PC and never in the save: Lorna, Bert, Ray, Col and Dot behind their counters, and
# the eight townsfolk out on the street. They're figures in fixed looks, drawn as everyone is. A keeper says hello once a visit,
# when I first come within HELLO_WITHIN of them while their shop is open. Ray, Col and Dot's hello is what they remember, the
# first time I'm there to hear it (hello_for).
#
# The townsfolk are drawn just where Townsfolk says they are by the shared clock, never nudged by anything here, and only while
# I'm in town.
#
# Their wares too: what's on each display, drawn by TownThingsLook on top of it, with a price tag over it ("$45", or "Sold"
# on one of Bert's that's gone), which Overlay draws for the shop I'm in.

const LORNA := "town:lorna"
const BERT := "town:bert"
const RAY := "town:ray"
const COL := "town:col"
const DOT := "town:dot"
const HELLO_WITHIN := 4.0
# Once the shops shut, each of them goes home while I'm at least this far off, so nobody's seen to vanish, but on the map, where
# they're a few dots each. So do the townsfolk, once they're out the back for the night.
const GOES_UNSEEN := 18.0
# A keeper breathes and shifts about while I'm in their shop or this near them. From further off there's only seeing one through
# an open door, or on the map, from too high up to tell.
const MOVES_WITHIN := 6.0
# A townsperson who's moved further than this in one frame is put down there, and it isn't counted as walking.
const SNAP := 1.0
# In game hours. The clock going back by less than this is a friend's PC a little ahead of the host as its change arrives, so
# theirs holds still until it catches up. Any bigger step, back or on, is a jump.
const JUMPS := 2.0 / Day.SECONDS_AN_HOUR
# Strangers' soft shades, so they never look like one of us.
const LOOKS := {
	LORNA: {"gender": "female", "skin": "honey", "build": "regular", "height": "middle", "hair": "bun", "hair_color": "grey",
		"top": "cardigan", "color": "rose", "pants": "jeans", "pants_color": "navy", "glasses": "plain", "eyes": "round"},
	BERT: {"gender": "male", "skin": "sand", "build": "larger", "height": "tall", "hair": "thinning", "hair_color": "white",
		"beard": "mustache", "top": "button", "color": "stone", "pants": "cargo", "pants_color": "khaki", "nose": "broad"},
	RAY: {"gender": "male", "skin": "ivory", "build": "regular", "height": "short", "hair": "thinning", "hair_color": "grey",
		"glasses": "plain", "top": "cardigan", "color": "stone", "pants": "jeans", "pants_color": "charcoal"},
	COL: {"gender": "male", "skin": "bronze", "build": "larger", "height": "tall", "hair": "short", "hair_color": "black",
		"beard": "mustache", "hat": "cap", "top": "button", "color": "sage", "pants": "shorts", "pants_color": "khaki"},
	DOT: {"gender": "female", "skin": "brown", "build": "larger", "height": "short", "hair": "short", "hair_color": "grey",
		"hat": "widebrim", "top": "tee", "color": "rose", "pants": "shorts", "pants_color": "olive"},
}
const KEEPERS := {LORNA: "lornas", BERT: "berts", RAY: "rays", COL: "cols", DOT: "dots"}
const SOLD := "Sold"
const TO_COME := "Not in yet"
const AT_CHRISTMAS := "At Christmas"
# A ware's no bigger than this on a shelf or a table, across, from front to back and high: a bowser's shrunk to sit on one.
# On a floor spot it stands full size.
const WARE_MOST := Vector3(1.84, 1.1, 0.9)
# A price tag's this far over the top of what it's for.
const TAG_UP := 0.18

# The keepers.
var _people := {}
# Where each one is, and the way they face: fixed.
var _places := {}
# {who: Person} for each of the townsfolk who's dressed, drawn now or not.
var _townsfolk := {}
var _hats_on := false
# {who: {day, weather, legs}}: the day_of each of them who's nobody's follower, and the weather it was for, as [the save's number,
# what the host set]. A follower goes by their leader's.
var _plans := {}
# {who: {pose, facing}} for each of the townsfolk drawn now, as they were last put. Anyone who isn't in it is put down afresh.
var _drawn := {}
# The clock they were last drawn by, as Pages.now has it.
var _now := 0.0
# {Person: real seconds} for whoever's keeping still far off, since they were last posed. See _pose.
var _unposed := {}
var _frame := 0
# The shops whose keeper has said hello this visit.
var _greeted := {}
# Which keepers have gone home. They're back when the shops open.
var _gone := {}
# Each memory I've heard a keeper say, [shop, by, item, day], so it's said to me once. This PC's own, for the session: never
# saved or sent.
var _heard := []
# And each hello, as {its Said.key_of: when}.
var _hellos := {}
var _luck := RandomNumberGenerator.new()
# What's drawn on each display: {id: {item, node, tag_at}}. node is null on one that's sold.
var _wares := {}


func _init() -> void:
	visible = false
	_luck.randomize()


# Into town: everyone in place, and the keepers ready to say hello again. Each comes into view once their shape's made, one
# shape a frame (see step), as Folks dresses a stranger.
func arrive() -> void:
	visible = true
	_greeted.clear()
	_gone.clear()
	_put_away()
	if not Town.is_open(Session.state.get("hour", 12.0)):
		go_home()
	show_wares(Session.state, Session.state.get("hour", 12.0))
	if not _places.is_empty():
		return
	var builds: Dictionary = Town.layout().builds
	for id in KEEPERS:
		var shop: String = KEEPERS[id]
		var counter: Dictionary = builds[Town.counter(shop)]
		var way := Vector2(Plot.side_way("front", counter.turn))
		_places[id] = {"at": Town.keeper_spot(shop), "facing": way.angle()}


# Dresses the next of them still waiting, the keepers first: one shape if may_make, or puts them in place once their shapes are
# all made.
func _dress_one(may_make: bool) -> void:
	for id in LOOKS:
		if not _people.has(id):
			var person := _dressed(_look_now(id), may_make)
			if person != null:
				_people[id] = person
				person.stand_at(_places[id].at, _places[id].facing, 0.0)
			return
	for who in Townsfolk.HOW_MANY:
		if not _townsfolk.has(who):
			var person := _dressed(_look_now(who), may_make)
			if person != null:
				_townsfolk[who] = person
				person.walk_style = WalkStyle.of(Townsfolk.id_of(who), Townsfolk.kind_of(who))
			return


# How a keeper or one of the townsfolk is dressed today. At Christmas the keepers all have Santa hats on, and two in three of the rest.
func _look_now(who: Variant) -> Dictionary:
	var look := Looks.filled(LOOKS[who] if who is String else Townsfolk.look_of(who))
	return look.merged({"hat": "santa"}, true) if _hats_on and (who is String or who % 3 != 2) else look


# Hats on or off, once Christmas starts or it's over: one of them a frame, and a new shape only if may_make.
func _change_hats(may_make: bool) -> void:
	for all: Dictionary in [_people, _townsfolk]:
		for who in all:
			var person: Person = all[who]
			if person.get_meta("hats_on", false) == _hats_on:
				continue
			var look := _look_now(who)
			if PersonLook.is_ready(look):
				person.wear(look)
				person.set_meta("hats_on", _hats_on)
			elif may_make:
				PersonLook.make_one(look)
			return


# Someone new in this look, or null while its shapes are still being made.
func _dressed(look: Dictionary, may_make: bool) -> Person:
	if not PersonLook.is_ready(look):
		if may_make:
			PersonLook.make_one(look)
		return null
	var person := Person.new()
	person.wear(look)
	person.set_meta("hats_on", _hats_on)
	add_child(person)
	return person


# The keepers, all at once, and any of the townsfolk who are done for the day.
func go_home() -> void:
	for id in LOOKS:
		_gone[id] = true
	_put_away()


func leave() -> void:
	visible = false
	_put_away()


# None of the townsfolk is drawn until the next step, which puts down whoever's out where they are by then.
func _put_away() -> void:
	_drawn.clear()
	for person: Person in _townsfolk.values():
		person.visible = false


func keepers() -> Array:
	return KEEPERS.keys().filter(func(id): return _people.has(id)).map(func(id): return _people[id])


# The townsfolk drawn now.
func townsfolk() -> Array:
	return _drawn.keys().map(func(who): return _townsfolk[who])


# Where one of the townsfolk is drawn, or null while they aren't.
func drawn_at(who: int) -> Variant:
	return _drawn[who].pose.at if _drawn.has(who) else null


# {who: where they are}, for the grass they walk on.
func walkers() -> Dictionary:
	var out := {}
	for who in _drawn:
		out[who] = _drawn[who].pose.at
	return out


# Where all of those drawn now are. Doors open for them.
func spots() -> Array:
	return _drawn.values().map(func(one): return one.pose.at)


# Once a frame, with where I am and the clock, as Pages.now has it: any keeper near me breathes and shifts as anyone standing does, and
# the townsfolk go about their day. may_make is whether a shape may be made this frame, when nobody else has. Gives
# [[who, words]] for each keeper who says hello now.
func step(seconds: float, me: Vector2, now: float, may_make := true) -> Array:
	var out := []
	if not visible:
		return out
	if absf(now - _now) >= JUMPS:
		_put_away()
	else:
		now = maxf(now, _now)
	_now = now
	_frame += 1
	var hour := fposmod(now, 24.0)
	show_wares(Session.state, hour)
	_hats_on = Christmas.is_on(Session.state)
	_dress_one(may_make)
	_change_hats(may_make)
	var day := floori(now / 24.0)
	_plan_one(day)
	for who: int in _townsfolk:
		_step_one(who, day, hour, seconds, me)
	if Town.is_open(hour):
		_gone.clear()
	for id in _people:
		_keep_shop(id, hour, seconds, me)
	if not Town.is_open(hour):
		return out
	for id in KEEPERS:
		var shop: String = KEEPERS[id]
		if _greeted.has(shop) or not _people.has(id) or not _people[id].visible:
			continue
		if me.distance_to(_places[id].at) <= HELLO_WITHIN and Town.shop_at(me) == shop:
			_greeted[shop] = true
			out.append([id, hello_for(Session.state, shop, Session.me, _luck, _heard, _hellos)])
	return out


# One of the keepers. Away from me they're left standing as they were, and carry on from there when I'm back: given all the time
# they'd missed at once, they'd jump straight into a stretch. They finish what they're at first, so nobody's left with a hand in
# the air or their eyes shut.
func _keep_shop(id: String, hour: float, seconds: float, me: Vector2) -> void:
	var person: Person = _people[id]
	var at: Vector2 = _places[id].at
	if not Town.is_open(hour) and me.distance_to(at) >= GOES_UNSEEN:
		_gone[id] = true
	if _gone.has(id):
		person.visible = false
		return
	var manner := person.manner
	var is_busy := manner.idle != "" or manner.is_blinking() or manner.face() != "plain"
	if is_busy or Town.shop_at(me) == KEEPERS[id] or me.distance_to(at) <= MOVES_WITHIN:
		_pose(person, at, _places[id].facing, seconds, me)
	person.visible = true


# Works out one more of their days, if any's still to do, or to do again as the host's changed the weather.
func _plan_one(day: int) -> void:
	# After midnight, what the host set is still for the day before.
	var forced: Variant = Weather.forced_in(Session.state) if Session.state.day == day else null
	var began := Seasons.began(Session.state)
	var weather := [Session.state.number, forced, began]
	for who in Townsfolk.HOW_MANY:
		var plan: Dictionary = _plans.get(who, {})
		if Townsfolk.lead_of(who) == who and (plan.get("day", -1) != day or plan.weather != weather):
			_plans[who] = {"day": day, "weather": weather.duplicate(true), "legs": Townsfolk.day_of(who, day, Session.state.number, forced, began)}
			return


# One of the townsfolk, at their pose. Anyone away for the night goes from sight once I'm GOES_UNSEEN off, or at once if they'd
# only just be put down, and they're back when their day starts.
func _step_one(who: int, day: int, hour: float, seconds: float, me: Vector2) -> void:
	var person: Person = _townsfolk[who]
	var was: Dictionary = _drawn.get(who, {})
	var plan: Dictionary = _plans.get(Townsfolk.lead_of(who), {})
	var pose := {}
	if plan.get("day", -1) == day:
		pose = Townsfolk.pose(who, plan.legs, hour)
	elif not was.is_empty():
		# Just past midnight, they stay put for the few frames until today's is worked out.
		pose = was.pose
	if pose.is_empty() or pose.is_away and (was.is_empty() or me.distance_to(pose.at) >= GOES_UNSEEN):
		_drawn.erase(who)
		person.visible = false
		return
	var is_put_down: bool = was.is_empty() or was.pose.at.distance_to(pose.at) > SNAP
	var facing: float = pose.facing if is_put_down else lerp_angle(was.facing, pose.facing, 1.0 - exp(-Folks.TURN_SPEED * seconds))
	if is_put_down or was.pose.high != pose.high:
		person.sit(pose.high)
	if is_put_down:
		# Person counts no walk for someone who's only now come into view.
		person.visible = false
		person.stand_at(pose.at, facing, 0.0)
	else:
		_pose(person, pose.at, facing, seconds, me)
	_drawn[who] = {"pose": pose, "facing": facing}


# Anyone keeping still further from me than Highway.FAR is posed only every other frame, as strangers at the stop are: nobody can
# tell from there. Anyone moving is posed every frame, so they're always just where they should be.
func _pose(person: Person, at: Vector2, facing: float, seconds: float, me: Vector2) -> void:
	seconds += _unposed.get(person, 0.0)
	var is_still := person.visible and Vector2(person.position.x, person.position.z) == at
	if is_still and me.distance_to(at) > Highway.FAR and (_frame + person.get_index()) % 2 == 0:
		_unposed[person] = seconds
		return
	_unposed.erase(person)
	person.stand_at(at, facing, seconds)


# A keeper's hello to me, a player's name: what they remember, if I've not heard it yet (and now I have), or else one of their
# hellos that's true now. said is which they've said to me and when, as Said has it.
static func hello_for(in_state: Dictionary, shop: String, me: String, luck: RandomNumberGenerator, heard: Array, said := {}) -> String:
	var words := TownWords.remembers(in_state, shop, me)
	if words != "":
		var one: Dictionary = in_state.town.remembers[shop]
		var memory := [shop, one.by, one.item, one.day]
		if not memory in heard:
			heard.append(memory)
			return words
	var line: String = Said.choose(said, Said.now(in_state), TownTalk.HELLOS[shop], [TrueNow.facts(in_state, Town.keeper_spot(shop), [], Town.IN_TOWN)], luck)
	said[Said.key_of(line)] = Said.now(in_state)
	return line


# What's on a display to buy, or "" for none: one of Bert's that's sold, or a find someone's found.
static func ware_of(in_state: Dictionary, display: int) -> String:
	var item := TownTrade.on_display(in_state, display)
	if TownStock.is_find(item) and in_state.get("town", {}).get("found", {}).has(item):
		return ""
	return item


# A display's price tag: "$45", "Sold", "Not in yet" or "At Christmas".
static func tag_of(in_state: Dictionary, display: int) -> String:
	var item := ware_of(in_state, display)
	if item != "":
		return "$%d" % TownTrade.price(in_state, item)
	if not TownTrade.is_to_come(in_state, display):
		return SOLD
	return AT_CHRISTMAS if Town.layout().builds[display].shows in TownStock.CHRISTMAS else TO_COME


# Each display's ware, put up afresh when what's on it changes. Lorna's neon is lit while she's open.
func show_wares(in_state: Dictionary, hour: float) -> void:
	var builds: Dictionary = Town.layout().builds
	if _wares.is_empty():
		for shop in KEEPERS.values():
			for id in Town.displays(shop):
				_wares[id] = {}
	for id in _wares:
		var item := ware_of(in_state, id)
		var one: Dictionary = _wares[id]
		if one.is_empty() or one.item != item:
			if one.get("node") != null:
				one.node.queue_free()
			one = _ware(builds[id], item)
			_wares[id] = one
		var lit: Node = one.node.get_node_or_null("Lit") if one.node != null else null
		if lit != null:
			lit.visible = Town.is_open(hour)


# A display's ware, drawn on top of it and turned as it is, and where its tag goes. Off the floor, it's shrunk if it's too big.
func _ware(build: Dictionary, item: String) -> Dictionary:
	var top: float = TownThingsLook.TOPS[build.what]
	var middle := Rect2(Town.area_of(build)).get_center()
	if item == "":
		return {"item": item, "node": null, "tag_at": Vector3(middle.x, top + TAG_UP, middle.y)}
	var node := TownThingsLook.make(item)
	var size := TownThingsLook.mesh(item).get_aabb()
	var fit := 1.0
	if build.what != "town_floor":
		fit = minf(1.0, minf(WARE_MOST.x / size.size.x, minf(WARE_MOST.y / size.end.y, WARE_MOST.z / size.size.z)))
	node.scale = Vector3.ONE * fit
	node.position = Vector3(middle.x, top, middle.y)
	node.rotation.y = -Plot.angle_of(build)
	add_child(node)
	return {"item": item, "node": node, "tag_at": Vector3(middle.x, top + size.end.y * fit + TAG_UP, middle.y)}


# The price tags to draw while I'm in shop: [{at, words, is_sold, cell}], at over each ware and cell its display's middle, in
# the town's own cells.
func tags_in(shop: String) -> Array:
	var out := []
	if not visible or shop == "":
		return out
	for id in Town.displays(shop):
		if _wares.has(id):
			var cell := Rect2(Town.area_of(Town.layout().builds[id])).get_center()
			# Worked out afresh, as a mould's price can change with the same one still up.
			var words := tag_of(Session.state, id)
			out.append({"at": _wares[id].tag_at, "words": words, "is_sold": words == SOLD, "cell": cell})
	return out


# Where to write over one of them, or null for anyone else.
func above(id: String) -> Variant:
	for who: int in _drawn:
		if id == Voices.FOLK % who:
			return _townsfolk[who].above_head()
	return _people[id].above_head() if _people.has(id) else null
