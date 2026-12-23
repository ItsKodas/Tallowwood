class_name TownFolk
extends Node3D

# Tallowwood's own people, the same on every PC and never in the save: Lorna, Bert, Ray, Col and Dot behind their counters,
# two locals on the benches and one looking in Ray's window. They're figures in fixed looks, drawn as everyone is. A keeper says
# hello once a visit, when I first come within HELLO_WITHIN of them while their shop is open. Ray, Col and Dot's hello is what
# they remember, the first time I'm there to hear it (hello_for).
#
# Their wares too: what's on each display, drawn by TownThingsLook on top of it, with a price tag over it ("$45", or "Sold"
# on one of Bert's that's gone), which Overlay draws for the shop I'm in.

const LORNA := "town:lorna"
const BERT := "town:bert"
const RAY := "town:ray"
const COL := "town:col"
const DOT := "town:dot"
const HELLO_WITHIN := 4.0
# Once the shops shut, each of them goes home while I'm at least this far off, so nobody's seen to vanish.
const GOES_UNSEEN := 18.0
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
	"town:local 0": {"gender": "male", "skin": "brown", "build": "regular", "height": "short", "hair": "short", "hair_color": "grey",
		"hat": "widebrim", "top": "flannel", "color": "brick", "pants": "jeans", "pants_color": "charcoal"},
	"town:local 1": {"gender": "female", "skin": "ivory", "build": "regular", "height": "middle", "hair": "long", "hair_color": "red",
		"top": "tee", "color": "sage", "pants": "shorts", "pants_color": "olive", "glasses": "sunnies"},
	"town:local 2": {"gender": "male", "skin": "bronze", "build": "larger", "height": "middle", "hair": "buzz", "hair_color": "black",
		"hat": "cap", "top": "polo", "color": "denim", "pants": "track", "pants_color": "navy"},
}
const KEEPERS := {LORNA: "lornas", BERT: "berts", RAY: "rays", COL: "cols", DOT: "dots"}
const SOLD := "Sold"
const TO_COME := "Not in yet"
# A ware's no bigger than this on a shelf or a table, across, from front to back and high: a bowser's shrunk to sit on one.
# On a floor spot it stands full size.
const WARE_MOST := Vector3(1.84, 1.1, 0.9)
# A price tag's this far over the top of what it's for.
const TAG_UP := 0.18
# Where the locals are: on a bench, by its index in Town.BENCHES, or standing, facing Ray's window.
const LOCALS := [
	{"id": "town:local 0", "bench": 0},
	{"id": "town:local 1", "bench": 1},
	{"id": "town:local 2", "at": Vector2(43.5, 16.6), "facing": -PI / 2.0},
]

var _people := {}
# Where each one is, and the way they face: fixed.
var _places := {}
# The shops whose keeper has said hello this visit.
var _greeted := {}
# Who's gone home for the night.
var _gone := {}
# Each memory I've heard a keeper say, [shop, by, item, day], so it's said to me once. This PC's own, for the session: never
# saved or sent.
var _heard := []
# What's drawn on each display: {id: {item, node, tag_at}}. node is null on one that's sold.
var _wares := {}


func _init() -> void:
	visible = false


# Into town: everyone in place, and the keepers ready to say hello again. Each comes into view once their shape's made, one
# shape a frame (see step), as Folks dresses a stranger.
func arrive() -> void:
	visible = true
	_greeted.clear()
	_gone.clear()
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
		_places[id] = {"at": Town.keeper_spot(shop), "facing": way.angle(), "high": -1.0}
	for one in LOCALS:
		if one.has("bench"):
			var bench := _bench(builds, Town.BENCHES[one.bench])
			var seat := Plot.seat(bench, 0, false)
			var sits: Array = Rest.SITS["bench"]
			_places[one.id] = {"at": seat.at + Vector2.from_angle(seat.facing) * sits[1], "facing": seat.facing, "high": sits[0]}
		else:
			_places[one.id] = {"at": one.at, "facing": one.facing, "high": -1.0}


# Dresses the next of them still waiting: one shape if may_make, or puts them in place once their shapes are all made.
func _dress_one(may_make: bool) -> void:
	for id in LOOKS:
		if _people.has(id):
			continue
		var look: Dictionary = Looks.filled(LOOKS[id])
		if not PersonLook.is_ready(look):
			if may_make:
				PersonLook.make_one(look)
			return
		var person := Person.new()
		person.wear(look)
		person.sit(_places[id].high)
		add_child(person)
		_people[id] = person
		person.stand_at(_places[id].at, _places[id].facing, 0.0)


# All of them, at once.
func go_home() -> void:
	for id in LOOKS:
		_gone[id] = true


func leave() -> void:
	visible = false


func keepers() -> Array:
	return KEEPERS.keys().filter(func(id): return _people.has(id)).map(func(id): return _people[id])


func locals() -> Array:
	return LOCALS.filter(func(one): return _people.has(one.id)).map(func(one): return _people[one.id])


# Once a frame, with where I am and the hour: they breathe and shift as anyone standing does. may_make is whether a shape
# may be made this frame, when nobody else has. Gives [[who, words]] for each keeper who says hello now.
func step(seconds: float, me: Vector2, hour: float, may_make := true) -> Array:
	var out := []
	if not visible:
		return out
	show_wares(Session.state, hour)
	_dress_one(may_make)
	for id in _people:
		_people[id].stand_at(_places[id].at, _places[id].facing, seconds)
		if not Town.is_open(hour) and me.distance_to(_places[id].at) >= GOES_UNSEEN:
			_gone[id] = true
		_people[id].visible = not _gone.has(id)
	if not Town.is_open(hour):
		return out
	for id in KEEPERS:
		var shop: String = KEEPERS[id]
		if not _greeted.has(shop) and _people.has(id) and me.distance_to(_places[id].at) <= HELLO_WITHIN and Town.shop_at(me) == shop:
			_greeted[shop] = true
			out.append([id, hello_for(Session.state, shop, Session.me, randi(), _heard)])
	return out


# A keeper's hello to me, a player's name: what they remember, if I've not heard it yet (and now I have), or else one of their
# hellos, by pick.
static func hello_for(in_state: Dictionary, shop: String, me: String, pick: int, heard: Array) -> String:
	var words := TownWords.remembers(in_state, shop, me)
	if words != "":
		var one: Dictionary = in_state.town.remembers[shop]
		var memory := [shop, one.by, one.item, one.day]
		if not memory in heard:
			heard.append(memory)
			return words
	var hellos: Array = Town.SHOPS[shop].hellos
	return hellos[pick % hellos.size()]


# What's on a display to buy, or "" for none: one of Bert's that's sold, or a find someone's found.
static func ware_of(in_state: Dictionary, display: int) -> String:
	var item := TownTrade.on_display(in_state, display)
	if TownStock.is_find(item) and in_state.get("town", {}).get("found", {}).has(item):
		return ""
	return item


# A display's price tag: "$45", "Sold", or "Not in yet".
static func tag_of(in_state: Dictionary, display: int) -> String:
	var item := ware_of(in_state, display)
	if item != "":
		return "$%d" % TownTrade.price(in_state, item)
	return TO_COME if TownTrade.is_to_come(in_state, display) else SOLD


# Each display's ware, put up afresh when what's on it changes. Lorna's neon is lit while she's open.
func show_wares(in_state: Dictionary, hour: float) -> void:
	var builds: Dictionary = Town.layout().builds
	for shop in KEEPERS.values():
		for id in Town.displays(shop):
			var item := ware_of(in_state, id)
			var one: Dictionary = _wares.get(id, {})
			if one.is_empty() or one.item != item:
				if one.get("node") != null:
					one.node.queue_free()
				one = _ware(builds[id], item)
				_wares[id] = one
			# A mould's price can change with the same one still up.
			one.tag = tag_of(in_state, id)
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
			var item: String = _wares[id].item
			var cell := Rect2(Town.area_of(Town.layout().builds[id])).get_center()
			out.append({"at": _wares[id].tag_at, "words": _wares[id].tag, "is_sold": _wares[id].tag == SOLD, "cell": cell})
	return out


# Where to write over one of them, or null for anyone else.
func above(id: String) -> Variant:
	return _people[id].above_head() if _people.has(id) else null


func _bench(builds: Dictionary, cell: Vector2i) -> Dictionary:
	for id in builds:
		if builds[id].what == "bench" and builds[id].cell == cell:
			return builds[id]
	return {"what": "bench", "cell": cell, "turn": 0}
