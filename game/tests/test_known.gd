extends "res://tests/kitchen_land.gd"

# Someone you've met keeps their kind and their look for good: on every PC, after a reload, and after the update that brought
# kinds in.


func drive_all(seconds: float) -> void:
	for i in int(seconds / 0.05):
		land.traffic.step(0.05)
		land.kitchen.step(0.05)
		land.staff.step(0.05)


# The first id from 1 that's this kind, coming in this.
func _first(vehicle_kind: String, kind: String, from := 1) -> int:
	var id := from
	while Kinds.of(id, vehicle_kind) != kind:
		id += 1
	return id


# The name they go by before anyone's met them.
func _name_of(id: int) -> String:
	return Names.made(id, RestTalk.look_of(id).gender)


func test_a_contact_is_remembered(t):
	start()
	var id := _first("ute", "farmer", 5000)
	land.phone.add_contact(SAM, id, "ute", false)
	t.eq(land.state.known.get(id), {"kind": "farmer", "look": Kinds.look_of(id, "farmer"), "name": _name_of(id)}, "")


func test_remembered_once(t):
	start()
	var id := _first("ute", "farmer", 5000)
	land.phone.add_contact(SAM, id, "ute", false)
	land.state.known[id].look.top = "tee"
	land.phone.add_contact(JO, id, "car", false)
	t.eq(land.state.known[id].look.top, "tee", "nobody's met twice")


# Hired off a semi: a trucker for good.
func _hire_off_a_semi() -> String:
	kitchen()
	put("help_wanted", Vector2i(18, 7))
	land.staff._until_applicant = 0.0
	for i in 600:
		drive_all(0.5)
		if not land.state.get("applicant", {}).is_empty():
			break
	var app: Dictionary = land.state.get("applicant", {})
	if app.is_empty():
		return ""
	land.traffic._car_of(land.traffic.shopper(app.id)).kind = "semi"
	land._spots[SAM] = land.traffic.shopper(app.id).at
	land.request(SAM, "hire", {"id": app.id})
	return land.state.get("staff", {}).keys()[0] if not land.state.get("staff", {}).is_empty() else ""


func test_hiring_remembers(t):
	var name := _hire_off_a_semi()
	t.ok(name != "", "hired")
	var id: int = land.state.staff[name].look
	t.eq(land.state.known[id].kind, "trucker", "")
	t.eq(land.state.known[id].look, Kinds.look_of(id, "trucker"), "")


func test_staff_keep_their_kind_by_car(t):
	var name := _hire_off_a_semi()
	var id: int = land.state.staff[name].look
	t.eq(Known.kind_of(land.state, id, "car"), "trucker", "")
	t.eq(Known.look_of(land.state, id, "car"), Kinds.look_of(id, "trucker"), "")
	t.eq(land.traffic.kind_of({"id": id}), "trucker", "")
	var was := Session.state
	Session.state = land.state
	var highway := Highway.new()
	PersonLook.body(Kinds.look_of(id, "trucker"))
	var door := Traffic._door_of({"spot": 20.0, "kind": "car"})
	highway.hear({"vehicles": PackedFloat32Array([id, 0, 20.0, Plot.LAYBY, 0.0, -1, Traffic.PARKED, 20.0, 0.0, 0.0, -1.0, 0.0]), "people": PackedFloat32Array([id, door.x, door.y, 0.0, -1, -1.0])})
	t.eq(highway._shoppers[id].person.walk_style.stride, WalkStyle.of(id, "trucker").stride, "walks like a trucker")
	t.eq(highway._shoppers[id].person._look, Kinds.look_of(id, "trucker"), "and looks like one")
	highway.free()
	Session.state = was


func test_known_is_a_copy(t):
	start()
	var id := _first("ute", "farmer", 5000)
	land.phone.add_contact(SAM, id, "ute", false)
	Known.look_of(land.state, id, "ute").top = "nothing"
	t.ok(land.state.known[id].look.top != "nothing", "")


func test_a_regular_is_remembered(t):
	kitchen()
	land.traffic._luck.seed = 3
	var id := 0
	for i in 400:
		var car := land.traffic.add(true, "ute")
		car.merge({"doing": Traffic.PARKED, "spot": 20.0}, true)
		var shopper := {"id": car.id, "at": Vector2(20.5, 5.5), "facing": 0.0, "doing": "sitting", "seat": {}, "wait": 10.0, "carries": "", "way": [], "chatting": ""}
		land.traffic.shoppers.append(shopper)
		land._spots[SAM] = shopper.at
		land.request(SAM, "chat", {"id": car.id})
		if land.state.get("regulars", {}).has(car.id):
			id = car.id
			break
		land.traffic.shoppers.clear()
		land.traffic.vehicles.clear()
	t.ok(id != 0, "someone became a regular")
	t.eq(land.state.known.get(id), {"kind": Kinds.of(id, "ute"), "look": Kinds.look_of(id, Kinds.of(id, "ute")), "name": _name_of(id)}, "remembered")
	land.traffic.shoppers.clear()
	land.traffic.vehicles.clear()
	# Long enough for whatever they've got to tell next.
	land.state.day += 10
	var back := {"id": -1, "kind": "car"}
	land.traffic._bring_back(back)
	t.eq(back.id, id, "back again")
	t.eq(Known.look_of(land.state, back.id, back.kind), land.state.known[id].look, "the same look")


func test_known_reaches_every_pc(t):
	start()
	var id := _first("ute", "farmer", 5000)
	land.phone.add_contact(SAM, id, "ute", false)
	var know: Dictionary = land._changes.filter(func(one): return one.do == "know").back()
	var friends := {}
	Homestead.apply(friends, know)
	t.eq(friends.known[id], land.state.known[id], "")


func test_known_survives_a_reload(t):
	start()
	var id := _first("ute", "farmer", 5000)
	land.phone.add_contact(SAM, id, "ute", false)
	var entry: Dictionary = land.state.known[id].duplicate(true)
	var save := land.saved()
	land = Homestead.new(save.state, save.today)
	t.eq(land.state.known[id], entry, "")


func test_old_save_keeps_faces(t):
	start()
	var contact := _first("ute", "tradie", 5000)
	var worker := 6001
	var regular := _first("semi", "trucker", 7000)
	land.state.contacts = {SAM: {contact: {"kind": "ute", "day": 0}}}
	land.state.staff = {"Kim": {"look": worker, "job": "counter", "post": 0, "start": 6, "end": 14, "worked": 0.0}}
	land.state.regulars = {regular: {"topic": "x", "day": 0, "kind": "semi", "heard_by": [SAM]}}
	land.state.erase("known")
	var save := land.saved()
	land = Homestead.new(save.state, save.today)
	for id in [contact, worker, regular]:
		t.eq(Known.look_of(land.state, id, "car"), RestTalk.look_of(id), "id %d looks as before" % id)
	t.eq(Known.kind_of(land.state, contact, "car"), Kinds.of(contact, "ute"), "the contact's kind from the ute")
	t.eq(Known.kind_of(land.state, worker, "semi"), Kinds.of(worker, "car"), "staff by car")
	t.eq(Known.kind_of(land.state, regular, "car"), "trucker", "the regular's from the semi")


func test_forgotten_strangers_go(t):
	start()
	land.state.contacts = {SAM: {5: {"kind": "car", "day": 0}}}
	land.state.known = {5: Known.entry(5, "car"), 6: Known.entry(6, "car")}
	var save := land.saved()
	land = Homestead.new(save.state, save.today)
	t.eq(land.state.known.keys(), [5, Nadine.ID], "")


# Someone met before the newer choices keeps every one of the old ones, and gets the first of each new one.
func test_known_keeps_old_entries(t):
	start()
	land.state.contacts = {SAM: {5: {"kind": "car", "day": 0}, 6: {"kind": "car", "day": 0}}}
	var old: Dictionary = RestTalk.TODAY.keys().reduce(func(out, field): out[field] = RestTalk.look_of(5)[field]; return out, {})
	old.hair = "curly"
	old.hat = "beanie"
	old.color = "mustard"
	var fluoro: Dictionary = Kinds.look_of(6, "tradie").merged({"color": "fluoro", "top": "hivis"}, true)
	land.state.known = {5: {"kind": "local", "look": old}, 6: {"kind": "tradie", "look": fluoro}}
	var save := land.saved()
	land = Homestead.new(save.state, save.today)
	var kept: Dictionary = land.state.known[5].look
	for field: String in old:
		t.eq(kept[field], old[field], field)
	for field: String in Looks.CHOICES:
		if not old.has(field):
			t.eq(kept[field], Looks.CHOICES[field][0], "%s: the first choice" % field)
	t.eq(land.state.known[6].look.color, "fluoro", "fluoro stays")


func test_bad_known_is_mended(t):
	start()
	land.state.contacts = {SAM: {5: {"kind": "car", "day": 0}, 6: {"kind": "car", "day": 0}, 7: {"kind": "car", "day": 0}}}
	var odd: Dictionary = Kinds.look_of(5, "farmer")
	odd.hair_color = "tartan"
	odd.erase("pants")
	land.state.known = {5: {"kind": "astronaut", "look": odd}, 6: {"kind": "farmer"}, 7: "nonsense"}
	var save := land.saved()
	land = Homestead.new(save.state, save.today)
	t.eq(land.state.known[5].kind, Kinds.of(5, "car"), "an unknown kind")
	t.eq(land.state.known[5].look.hair_color, RestTalk.look_of(5).hair_color, "an unknown hair colour")
	t.eq(land.state.known[5].look.pants, RestTalk.look_of(5).pants, "a missing field")
	t.eq(land.state.known[5].look.color, odd.color, "a soft shade stays")
	for id in [6, 7]:
		t.eq(land.state.known[id], {"kind": Kinds.of(id, "car"), "look": RestTalk.look_of(id), "name": RestTalk.old_name_of(id)}, "%d: as before kinds" % id)
	var save_again := land.saved()
	save_again.state.known = "nonsense"
	land = Homestead.new(save_again.state, save_again.today)
	t.eq(land.state.known.size(), 4, "a known that isn't a book is filled again")


func test_chat_portrait_matches_the_body(t):
	start()
	var id := _first("ute", "farmer", 5000)
	var was := Session.state
	Session.state = {}
	var highway := Highway.new()
	var door := Traffic._door_of({"spot": 20.0, "kind": "ute"})
	PersonLook.body(Kinds.look_of(id, "farmer"))
	highway.hear({"vehicles": PackedFloat32Array([id, Traffic.LENGTHS.keys().find("ute"), 20.0, Plot.LAYBY, 0.0, -1, Traffic.PARKED, 20.0, 0.0, 0.0, -1.0, 0.0]), "people": PackedFloat32Array([id, door.x, door.y, 0.0, -1, -1.0])})
	t.eq(highway.vehicle_kind(id), "ute", "")
	t.eq(highway.look_of(id), highway._shoppers[id].person._look, "the face in the chat is who's sitting there")
	t.eq(highway.look_of(id), Kinds.look_of(id, "farmer"), "a farmer")
	highway.free()
	Session.state = was


func test_strangers_are_dressed_by_kind(t):
	for id in [11, 12, 13]:
		t.eq(Known.look_of({}, id, "ute"), Kinds.look_of(id, Kinds.of(id, "ute")), "")
		t.eq(Known.kind_of({}, id, "ute"), Kinds.of(id, "ute"), "")
