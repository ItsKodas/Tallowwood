extends "res://tests/kitchen_land.gd"

# The phone's rules on the host: swapping numbers, ringing people back and offering them work.


func drive_all(seconds: float) -> void:
	for i in int(seconds / 0.05):
		land.traffic.step(0.05)
		land.kitchen.step(0.05)
		land.staff.step(0.05)


# A kitchen (with its road sign) and a bench, and someone sitting on it. Sam and Jo are both beside them.
func sat_visitor() -> Dictionary:
	kitchen([SAM, JO])
	land.state.hour = 21.0
	land._spots[SAM] = Plot.START_SPOTS[0] + PLAYS_AT
	build(SAM, "bench", Vector2i(22, 6))
	build(SAM, "campfire", Vector2i(22, 8))
	land.traffic.add(true, "car").rests = true
	for i in 200:
		drive(0.5)
		if land.traffic.shoppers.any(func(one): return one.doing == "sitting"):
			break
	var one: Dictionary = land.traffic.shoppers.filter(func(one): return one.doing == "sitting")[0]
	land._spots[SAM] = one.at + Vector2(1.0, 0.5)
	land._spots[JO] = one.at + Vector2(-1.0, 0.5)
	return one


func last_chat() -> Dictionary:
	return land._changes.filter(func(change): return change.do == "chat").back()


func offers_swap(chat: Dictionary) -> bool:
	return chat.lines.back().get("choices", []).any(func(choice): return choice.get("does", "") == "swap")


# A traveller nobody has talked to, in the book of name.
func fill_book(name: String, many: int) -> void:
	for i in many:
		land.phone.add_contact(name, 1000 + i, "car", false)


func test_a_chat_ends_with_a_swap(t):
	var one := sat_visitor()
	land._changes.clear()
	t.eq(land.request(SAM, "chat", {"id": one.id}), "", "")
	t.ok(offers_swap(last_chat()), "the last thing I can say is to ask for a number")
	t.eq(land.request(SAM, "swap_numbers", {"id": one.id}), "", "")
	t.eq(land.state.contacts[SAM], {one.id: {"kind": land.traffic._car_of(one).kind, "day": land.state.day}}, "in my phone, with what they drive")


func test_only_the_chatter_gets_it(t):
	var one := sat_visitor()
	land.request(SAM, "chat", {"id": one.id})
	t.eq(land.request(JO, "swap_numbers", {"id": one.id}), Phone.NOT_TALKING, "Jo was only listening")
	land.request(SAM, "swap_numbers", {"id": one.id})
	t.eq(land.state.contacts.get(JO, {}), {}, "")


func test_one_new_number_a_day(t):
	var one := sat_visitor()
	land.request(SAM, "chat", {"id": one.id})
	land.request(SAM, "swap_numbers", {"id": one.id})
	land.request(SAM, "chat_over", {"id": one.id})
	land.state.contacts[SAM].erase(one.id)
	land._changes.clear()
	land.request(SAM, "chat", {"id": one.id})
	t.ok(not offers_swap(last_chat()), "no swap the second time today")
	t.eq(land.request(SAM, "swap_numbers", {"id": one.id}), Phone.ONE_A_DAY, "")
	t.ok(Phone.can_swap(land.state, JO, one.id), "Jo still can")


func test_twelve_at_most(t):
	var one := sat_visitor()
	fill_book(SAM, Phone.MOST_CONTACTS)
	land._changes.clear()
	land.request(SAM, "chat", {"id": one.id})
	t.ok(not offers_swap(last_chat()), "")
	t.eq(land.request(SAM, "swap_numbers", {"id": one.id}), Phone.FULL, "")
	t.eq(Phone.MOST_CONTACTS, 12, "")


func test_a_new_day_clears_the_limits(t):
	var one := sat_visitor()
	land.request(SAM, "chat", {"id": one.id})
	land.request(SAM, "swap_numbers", {"id": one.id})
	land.state.contacts[SAM].erase(one.id)
	land.state.day += 1
	t.ok(Phone.can_swap(land.state, SAM, one.id), "")
	t.eq(land.request(SAM, "swap_numbers", {"id": one.id}), "", "still talking, a new day")


func applicant() -> Dictionary:
	land.staff._until_applicant = 0.0
	for i in 600:
		drive_all(0.5)
		if not land.state.get("applicant", {}).is_empty():
			return land.state.applicant
	return {}


func test_hiring_adds_a_contact(t):
	var one := sat_visitor()
	land.request(SAM, "chat", {"id": one.id})
	land.request(SAM, "swap_numbers", {"id": one.id})
	land.request(SAM, "chat_over", {"id": one.id})
	land.state.hour = 12.0
	put("help_wanted", Vector2i(18, 7))
	var app := applicant()
	land._spots[SAM] = land.traffic.shopper(app.id).at
	t.eq(land.request(SAM, "hire", {"id": app.id}), "", "")
	t.ok(land.state.contacts[SAM].has(app.id), "whoever I hire is in my phone, as well as today's number")
	t.eq(land.state.contacts.get(JO, {}), {}, "not in Jo's")


func test_dropping_a_contact(t):
	start()
	fill_book(SAM, 2)
	t.eq(land.request(SAM, "drop_contact", {"id": 1000}), "", "")
	t.eq(land.state.contacts[SAM].keys(), [1001], "")
	t.eq(land.request(SAM, "drop_contact", {"id": 5}), Phone.NOT_A_CONTACT, "")


func test_old_and_bad_saves_load(t):
	var old := Homestead.start(7).state
	old.erase("contacts")
	old.erase("phone")
	var land_back := Homestead.new(old, {})
	t.eq([land_back.state.contacts, Phone.today(land_back.state).rang], [{}, {}], "an old save starts with empty phones")
	var bad := Homestead.start(7).state
	bad.contacts = {SAM: {"x": {"kind": "car", "day": 1}, 4: {"day": 1}, 5: {"kind": "car", "day": 2}}, JO: "junk", 3: {}}
	bad.phone = "junk"
	land_back = Homestead.new(bad, {})
	t.eq(land_back.state.contacts, {SAM: {5: {"kind": "car", "day": 2}}}, "only good ones are kept")
	t.eq(Phone.today(land_back.state).swapped, {}, "")


# Ringing back and offering work.

const DEB := 500
const COL := 501


# Daytime, with Deb and Col in Sam's phone and Deb in Jo's too.
func with_numbers() -> void:
	kitchen([SAM, JO])
	land.state.hour = 10.0
	land.phone.add_contact(SAM, DEB, "ute", false)
	land.phone.add_contact(SAM, COL, "car", false)
	land.phone.add_contact(JO, DEB, "ute", false)
	land._changes.clear()


func on_road(id: int) -> Array:
	return land.traffic.vehicles.filter(func(one): return one.id == id)


func step_phone(hours: float) -> void:
	for i in int(hours * 60.0):
		land.state.hour += 1.0 / 60.0
		land.phone.step(1.0)


func calls() -> Array:
	return land._changes.filter(func(change): return change.do == "call")


# Every line in one of the lists people speak from, whatever has to be true for it.
func every(lines: Variant) -> Array:
	return Said._with_when(lines).map(func(one): return one[1])


# Whether they gave this answer.
func says(call: Dictionary, answer: String) -> bool:
	return call.lines.size() == 2 and call.lines[1].says in every(PhoneLines.ANSWERS[answer])


func test_ringing_brings_them_back(t):
	with_numbers()
	land.phone.says_yes = 1.0
	t.eq(land.request(SAM, "ring", {"id": DEB}), "", "")
	t.eq(calls().size(), 1, "a call")
	t.eq([calls()[0].by, calls()[0].id], [SAM, DEB], "between Sam and Deb")
	t.ok(says(calls()[0], "yes"), "and a yes")
	t.ok(land.state.phone.coming.has(DEB), "on the way")
	t.eq(on_road(DEB), [], "not straight away")
	step_phone(Phone.COMES_WITHIN.y)
	t.eq(on_road(DEB).size(), 1, "here within two hours")
	t.eq([on_road(DEB)[0].kind, on_road(DEB)[0].get("rung", false), on_road(DEB)[0].wants.is_empty()], ["ute", true, false], "in the ute, after something")
	t.ok(not land.state.phone.coming.has(DEB), "and not still coming")


func test_a_no_uses_the_call(t):
	with_numbers()
	land.phone.says_yes = 0.0
	t.eq(land.request(SAM, "ring", {"id": DEB}), "", "")
	t.ok(says(calls()[0], "no"), "")
	t.ok(not land.state.phone.coming.has(DEB), "")
	t.eq(land.request(SAM, "ring", {"id": COL}), Phone.RANG, "")


func test_one_ring_a_day(t):
	with_numbers()
	land.phone.says_yes = 1.0
	land.request(SAM, "ring", {"id": DEB})
	t.eq(land.request(SAM, "ring", {"id": COL}), Phone.RANG, "")
	land.state.day += 1
	t.eq(land.request(SAM, "ring", {"id": COL}), "", "the next day")


func test_one_local_one_answer_a_day(t):
	with_numbers()
	land.phone.says_yes = 1.0
	land.request(SAM, "ring", {"id": DEB})
	t.eq(land.request(JO, "ring", {"id": DEB}), Phone.ON_THE_WAY, "")
	put("help_wanted", Vector2i(18, 7))
	t.eq(land.request(JO, "offer_work", {"id": DEB}), Phone.ON_THE_WAY, "")
	t.eq(calls().size(), 1, "one call")
	land.state.day += 1
	land.state.phone.coming.clear()
	land.phone.says_yes = 0.0
	land.request(SAM, "ring", {"id": DEB})
	t.eq(land.request(JO, "ring", {"id": DEB}), Phone.SAID_NO, "")
	t.eq(land.request(JO, "ring", {"id": 77}), Phone.NOT_A_CONTACT, "")


func test_what_uses_nothing_up(t):
	with_numbers()
	land.state.hour = 22.0
	t.eq(land.request(SAM, "ring", {"id": DEB}), Phone.NOBODY_PICKS_UP, "")
	land.state.hour = 6.5
	t.eq(land.request(SAM, "ring", {"id": DEB}), Phone.NOBODY_PICKS_UP, "")
	land.state.hour = 10.0
	land.state.is_closed = true
	t.eq(land.request(SAM, "ring", {"id": DEB}), Phone.CLOSED, "")
	land.state.is_closed = false
	t.eq(calls(), [], "no calls")
	t.eq(land.request(SAM, "ring", {"id": DEB}), "", "and the day's call is still there")


func test_no_ringing_someone_already_here(t):
	with_numbers()
	land.traffic.add(true, "ute").id = DEB
	t.eq(land.request(SAM, "ring", {"id": DEB}), Phone.HERE, "")
	put("help_wanted", Vector2i(18, 7))
	t.eq(land.request(SAM, "offer_work", {"id": DEB}), Phone.HERE, "")


func test_coming_survives_the_night(t):
	with_numbers()
	land.phone.says_yes = 1.0
	land.state.hour = 20.9
	land.request(SAM, "ring", {"id": DEB})
	land.state.phone.coming[DEB] = Pages.now(land.state) + 2.0
	land.state.day += 1
	land.state.hour = 7.0
	land.phone.step(1.0)
	t.eq(on_road(DEB).size(), 1, "they come in the morning")


func test_offering_work(t):
	with_numbers()
	t.eq(land.request(SAM, "offer_work", {"id": DEB}), Phone.NO_SIGN, "")
	var sign := put("help_wanted", Vector2i(18, 7))
	t.eq(land.request(SAM, "offer_work", {"id": DEB}), "", "")
	t.ok(says(calls()[0], "work"), "")
	t.eq([on_road(DEB).size(), on_road(DEB)[0].get("applying", 0), on_road(DEB)[0].kind], [1, sign, "ute"], "on the way to the sign")
	t.eq(land.request(SAM, "ring", {"id": COL}), "", "it doesn't use up the day's call")
	for i in 600:
		drive_all(0.5)
		if not land.state.get("applicant", {}).is_empty():
			break
	t.eq(land.state.applicant.get("id", 0), DEB, "waiting at the sign")
	land._spots[SAM] = land.traffic.shopper(DEB).at
	t.eq(land.request(SAM, "hire", {"id": DEB}), "", "and hired as now")


func test_offering_work_waits_its_turn(t):
	with_numbers()
	put("help_wanted", Vector2i(18, 7))
	land.staff.send_applicant(land.staff._sign())
	t.eq(land.request(SAM, "offer_work", {"id": DEB}), Phone.AT_THE_SIGN, "")
	land.state.staff = {"A": {}, "B": {}, "C": {}, "D": {}}
	t.eq(land.request(SAM, "offer_work", {"id": DEB}), Staff.FULL, "")


func test_takings_today(t):
	start()
	land.change({"do": "sale", "item": "radishes", "many": 1, "paid": 5, "at": Vector2.ZERO})
	land.change({"do": "sale", "item": "radishes", "many": 2, "paid": 10, "at": Vector2.ZERO})
	t.eq(land.state.takings, {"day": land.state.day, "paid": 15}, "")
	land.state.day += 1
	land.change({"do": "sale", "item": "radishes", "many": 1, "paid": 5, "at": Vector2.ZERO})
	t.eq(land.state.takings, {"day": land.state.day, "paid": 5}, "a new day starts again")


# Someone we rang stops for a seat even with nothing on the sign for them.
func test_a_yes_pulls_in_with_nothing_wanted(t):
	sat_visitor()
	build(SAM, "bench", Vector2i(24, 5))
	land.phone.add_contact(SAM, DEB, "ute", false)
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": "sign", "cell": Vector2i(20, 0), "turn": 0, "left": 0}})
	var car := land.traffic.call_in(DEB, "ute")
	car.wants = ["strawberries"]
	var came := false
	for i in 2400:
		drive(0.05)
		if land.traffic.shoppers.any(func(one): return one.id == DEB and one.doing in ["to_seat", "sitting"]):
			came = true
			break
	t.ok(came, "stops for a seat even though nothing on the sign is wanted")


func test_no_ringing_your_own_staff(t):
	with_numbers()
	land.state.staff = {"Deb": {"look": DEB, "job": "counter", "post": 0, "start": 9, "end": 17, "worked": 0.0}}
	land.phone.says_yes = 1.0
	t.eq(land.request(SAM, "ring", {"id": DEB}), Phone.WORKS_HERE, "")
	t.eq(calls(), [], "no call")


func test_no_they_or_them(t):
	with_numbers()
	var said := [Phone.FULL, Phone.ONE_A_DAY, Phone.NOT_TALKING, Phone.NOT_A_CONTACT, Phone.NOBODY_PICKS_UP, Phone.CLOSED, Phone.HERE, Phone.ON_THE_WAY,
		Phone.SAID_NO, Phone.RANG, Phone.DROVE_BY, Phone.DROVE_BY_PARK, Phone.NO_SIGN, Phone.AT_THE_SIGN, Phone.WORKS_HERE, Phone.ASK, Phone.GIVES, Phone.BYE, ContactsApp.EMPTY, ContactsApp.ABOUT,
		StaffTab.NOBODY, StaffTab.WAGES]
	for answer in ["yes", "later", "no", "work"]:
		said.append_array(every(PhoneLines.ANSWERS[answer]))
	said.append_array(every(PhoneLines.ASKS) + PhoneLines.WORK)
	var bad := RegEx.create_from_string("(?i)\\b(he|she|him|her|his|hers|they|them|their|theirs|they're|they'll|they've)\\b")
	for words in said:
		t.ok(bad.search(words) == null, "no he, she, they or them in: " + words)


# The dusk rush is for travellers. Someone rung then comes after it, and says so.
func test_a_yes_comes_after_the_rush(t):
	var spread := []
	for i in 20:
		with_numbers()
		land.state.hour = 17.0
		land.phone.says_yes = 1.0
		land.phone._luck.seed = i
		t.eq(land.request(SAM, "ring", {"id": DEB}), "", "")
		var due: float = land.state.phone.coming[DEB]
		spread.append(fposmod(due, 24.0))
		t.ok(due >= Pages.now(land.state) and fposmod(due, 24.0) >= Traffic.BUSY.y, "after the rush: %s" % fposmod(due, 24.0))
		t.ok(says(calls()[0], "later"), "and says so")
	t.ok(spread.max() - spread.min() > 1.0, "spread out, not a new rush at eight: %s to %s" % [spread.min(), spread.max()])
	with_numbers()
	land.state.hour = 10.0
	land.phone.says_yes = 1.0
	land.request(SAM, "ring", {"id": DEB})
	t.ok(fposmod(land.state.phone.coming[DEB], 24.0) < 12.0, "in the morning, within two hours as before")
	with_numbers()
	land.state.hour = 19.9
	land.phone.says_yes = 1.0
	land.phone._luck.seed = 3
	land.request(SAM, "ring", {"id": DEB})
	if fposmod(land.state.phone.coming[DEB], 24.0) >= Traffic.BUSY.y:
		t.ok(says(calls().back(), "yes"), "after eight anyway, so a plain yes")


# Someone rung only sits down if there's still a good seat left for a traveller.
func test_rung_leave_a_seat_free(t):
	sat_visitor()
	build(SAM, "bench", Vector2i(24, 5))
	var free: Array = land.traffic._free_good_seats()
	t.ok(free.size() >= 2, "room to try: %d" % free.size())
	for seat in free.slice(0, free.size() - 1):
		land.traffic.shoppers.append({"id": -1, "seat": seat, "doing": "sitting"})
	t.eq(land.traffic._free_good_seats().size(), 1, "one left")
	var near := Vector2(26.5, 3.5)
	var rung := {"id": 9001, "at": near, "rung": true, "seat": {}, "way": [], "doing": "shopping"}
	var passing := {"id": 9002, "at": near, "seat": {}, "way": [], "doing": "shopping"}
	t.ok(not land.traffic._find_seat(rung), "not the last seat for someone rung")
	t.ok(land.traffic._find_seat(passing), "but a traveller can have it")
	# Sitting down yourself doesn't keep someone you rang from sitting by you.
	var traveller: Dictionary = land.traffic.shoppers.filter(func(one): return one.id == -1)[0]
	land.state.people[SAM].seat = traveller.seat
	traveller.seat = {}
	rung.seat = {}
	t.ok(land.traffic._find_seat(rung), "not when one of us has the other seat")


# Sam rang Deb today, and Deb said yes.
func rang_deb() -> void:
	land.state.hour = 10.0
	land.phone.says_yes = 1.0
	land.request(SAM, "ring", {"id": DEB})
	land._changes.clear()


func drove_by() -> Array:
	return land._changes.filter(func(change): return change.do == "drove_by")


# With nothing to buy and nowhere to sit, there's no point stopping.
func test_no_seat_and_nothing_wanted_drives_on(t):
	with_numbers()
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": "sign", "cell": Vector2i(20, 0), "turn": 0, "left": 0}})
	rang_deb()
	var car := land.traffic.call_in(DEB, "ute", SAM)
	car.wants = ["strawberries"]
	var stopped := false
	for i in 1200:
		drive(0.05)
		stopped = stopped or car.doing != Traffic.DRIVING or land.traffic.shoppers.any(func(one): return one.id == DEB)
	t.ok(not stopped and car.x < 20.0, "drove on by: %s" % car.x)
	t.eq(drove_by(), [{"do": "drove_by", "by": SAM, "id": DEB}], "and Sam hears about it, once")


# Seats taken while they were parking are no reason to get out either.
func test_no_getting_out_when_the_seats_went(t):
	sat_visitor()
	build(SAM, "bench", Vector2i(24, 5))
	t.ok(land.traffic._rung_may_sit(), "seats enough at the sign")
	for seat in land.traffic._free_good_seats():
		land.traffic.shoppers.append({"id": -1, "seat": seat, "doing": "sitting"})
	land.phone.add_contact(SAM, DEB, "ute", false)
	rang_deb()
	var car := land.traffic.call_in(DEB, "ute", SAM)
	car.wants = []
	car.merge({"doing": Traffic.PARKED, "spot": 24.0}, true)
	land.traffic._send_in(car)
	t.ok(not land.traffic.shoppers.any(func(one): return one.id == DEB), "nobody gets out")
	t.eq(car.doing, Traffic.LEAVING, "and off they go")
	t.eq(drove_by(), [{"do": "drove_by", "by": SAM, "id": DEB}], "and Sam hears about it")


# Rung late, here after the night, and still the one who rang hears about it.
func test_drove_by_after_the_night(t):
	with_numbers()
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": "sign", "cell": Vector2i(20, 0), "turn": 0, "left": 0}})
	land.phone.says_yes = 1.0
	land.state.hour = 20.9
	land.request(SAM, "ring", {"id": DEB})
	land.state.day += 1
	land.state.hour = 7.0
	land._changes.clear()
	land.phone.step(1.0)
	var car: Dictionary = on_road(DEB)[0]
	car.wants = ["strawberries"]
	for i in 1200:
		drive(0.05)
	t.eq(drove_by(), [{"do": "drove_by", "by": SAM, "id": DEB}], "")
	var stranger := land.traffic.add(true, "car", ["strawberries"])
	stranger.rung = true
	land._changes.clear()
	for i in 1200:
		drive(0.05)
	t.eq(drove_by(), [], "nobody to tell about someone nobody rang")


# A till listing wood with wood to sell, one parking bay with a car in it, and something built behind the whole strip, so there's
# nowhere left to park.
func nowhere_to_park() -> void:
	with_numbers()
	var bay: int = land.state.next_id
	land.change({"do": "build", "id": bay, "build": {"what": "parking_bay", "cell": Vector2i(30, -2), "turn": 1, "left": 0}})
	land.traffic.vehicles.append({"id": 77, "kind": "car", "x": 31.0, "y": Plot.LAYBY, "way": -1, "speed": 0.0, "cruise": 0.0,
		"doing": Traffic.PARKED, "spot": 31.0, "bay": bay, "wants": [], "many": 1})
	for x in range(0, Plot.SIZE.x):
		var crate := put("crate", Vector2i(x, 1))
		if x >= 18 and x <= 23:
			land.set_build(crate, {"slots": [{"item": "wood", "count": 20}, null, null, null]})
	put("sign", Vector2i(20, 0))
	till_selling(["wood"], Vector2i(21, 2))


func test_rung_hears_theres_nowhere_to_park(t):
	nowhere_to_park()
	t.ok(Homestead.on_offer(land.state).has("wood"), "wood on a till's list")
	rang_deb()
	var car := land.traffic.call_in(DEB, "ute", SAM)
	car.wants = ["wood"]
	for i in 1200:
		drive(0.05)
	t.eq(car.doing, Traffic.DRIVING, "drove on by")
	t.ok(not land.traffic.shoppers.any(func(one): return one.id == DEB), "nobody got out")
	t.eq(drove_by(), [{"do": "drove_by", "by": SAM, "id": DEB, "why": "park"}], "and Sam hears there was nowhere to park, once")


func test_offered_work_and_nowhere_to_park(t):
	nowhere_to_park()
	put("help_wanted", Vector2i(18, 7))
	t.eq(land.request(SAM, "offer_work", {"id": DEB}), "", "")
	land._changes.clear()
	for i in 1200:
		drive(0.05)
	t.eq(land.state.get("applicant", {}), {}, "never got to the sign")
	t.eq(drove_by(), [{"do": "drove_by", "by": SAM, "id": DEB, "why": "park"}], "and Sam hears there was nowhere to park")
