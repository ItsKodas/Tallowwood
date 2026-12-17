extends "res://tests/helper.gd"

# Strangers are kinds of people: what they drive says which kinds they could be, and their number says which they are.


# How many of these ids are of each kind, coming in this.
func _count(vehicle_kind: String, ids: Array) -> Dictionary:
	var out := {}
	for id in ids:
		var kind := Kinds.of(id, vehicle_kind)
		out[kind] = out.get(kind, 0) + 1
	return out


func test_semi_brings_a_trucker(t):
	t.eq(_count("semi", range(1, 201)), {"trucker": 200}, "always a trucker")


func test_caravan_brings_a_traveller(t):
	t.eq(_count("caravan", range(1, 201)), {"traveller": 200}, "always a traveller")


func test_ute_brings_farmers_and_tradies(t):
	var kinds := _count("ute", range(1, 2001))
	t.eq(kinds.keys().size(), 2, "only two kinds: %s" % kinds)
	t.ok(kinds.get("farmer", 0) >= 900 and kinds.get("farmer", 0) <= 1100, "farmers: %s" % kinds)
	t.ok(kinds.get("tradie", 0) >= 900 and kinds.get("tradie", 0) <= 1100, "tradies: %s" % kinds)


func test_car_mix(t):
	var kinds := _count("car", range(1, 4001))
	t.eq(kinds.keys().size(), 4, "four kinds: %s" % kinds)
	t.ok(kinds.get("local", 0) >= 1440 and kinds.get("local", 0) <= 1760, "locals: %s" % kinds)
	t.ok(kinds.get("traveller", 0) >= 1040 and kinds.get("traveller", 0) <= 1360, "travellers: %s" % kinds)
	for kind in ["farmer", "tradie"]:
		t.ok(kinds.get(kind, 0) >= 480 and kinds.get(kind, 0) <= 720, "%s: %s" % [kind, kinds])


func test_at_work_is_local(t):
	for vehicle_kind in ["truck", "ambulance", ""]:
		t.eq(Kinds.of(5, vehicle_kind), "local", vehicle_kind)


func test_same_number_same_kind(t):
	for id in [1, 77, 501, 123457]:
		t.eq(Kinds.of(id, "car"), Kinds.of(id, "car"), "id %d" % id)


func test_every_kind_has_both_genders_and_ages(t):
	var seen := {}
	for id in range(1, 4001):
		var kind := Kinds.of(id, "car")
		seen.get_or_add(kind, {})[[RestTalk.look_of(id).gender, Kinds.is_old(id, kind)]] = true
	for id in range(1, 1001):
		seen.get_or_add(Kinds.of(id, "ute"), {})[[RestTalk.look_of(id).gender, Kinds.is_old(id, Kinds.of(id, "ute"))]] = true
		seen.get_or_add("trucker", {})[[RestTalk.look_of(id).gender, Kinds.is_old(id, "trucker")]] = true
	for kind in Kinds.ALL:
		t.eq(seen.get(kind, {}).size(), 4, "%s: male and female, older and not" % kind)


func test_old_walks(t):
	var walks := {}
	var old := 0
	var id := 0
	while old < 3000:
		id += 1
		if Kinds.is_old(id, "local"):
			old += 1
			var walk := Kinds.old_walk(id)
			walks[walk] = walks.get(walk, 0) + 1
	t.ok(walks.get("slow", 0) >= 1350 and walks.get("slow", 0) <= 1650, "slow: %s" % walks)
	t.ok(walks.get("stoop", 0) >= 900 and walks.get("stoop", 0) <= 1200, "stoop: %s" % walks)
	t.ok(walks.get("brisk", 0) >= 300 and walks.get("brisk", 0) <= 600, "brisk: %s" % walks)


func test_how_many_are_older(t):
	for kind in Kinds.ALL:
		var old := 0
		for id in range(1, 4001):
			old += 1 if Kinds.is_old(id, kind) else 0
		t.ok(absf(old / 4000.0 - Kinds.ALL[kind].old) < 0.03, "%s: %d of 4000" % [kind, old])


# Dressed by their kind, in softer shades than ours.

const PINNED_NAMES := {1: "Mel", 2: "Darren", 77: "Narelle", 500: "Luke", 501: "Bev", 123457: "Lin", 1499999: "Raj"}


func test_names_never_change(t):
	for id in PINNED_NAMES:
		t.eq(RestTalk.name_of(id), PINNED_NAMES[id], "id %d" % id)


func test_gender_is_todays(t):
	for id in range(1, 3001):
		var gender: String = RestTalk.look_of(id).gender
		for kind in Kinds.ALL:
			if Kinds.look_of(id, kind).gender != gender:
				t.ok(false, "id %d as a %s" % [id, kind])
				return
	t.ok(true, "all the same")


func test_no_stranger_wears_a_player_colour(t):
	for id in range(1, 3001):
		for kind in Kinds.ALL:
			var look := Kinds.look_of(id, kind)
			if look.color in Looks.CHOICES.color or not PlainLook.PEOPLE.has(look.color):
				t.ok(false, "id %d as a %s wears %s" % [id, kind, look.color])
				return
	t.ok(true, "none do")


func test_soft_shades_stand_apart(t):
	t.eq(Kinds.SOFT.keys(), Looks.CHOICES.color, "one for each of ours")
	for soft: String in Kinds.SOFT.values():
		var shade: Color = PlainLook.PEOPLE[soft]
		for ours: String in Looks.CHOICES.color:
			var colour: Color = PlainLook.PEOPLE[ours]
			var apart := Vector3(shade.r - colour.r, shade.g - colour.g, shade.b - colour.b).length()
			t.ok(apart >= 0.15, "%s from %s: %.3f" % [soft, ours, apart])


func test_signature_pieces_show(t):
	for kind: String in Kinds.SIGNATURE:
		for field: String in Kinds.SIGNATURE[kind]:
			var wears := 0
			for id in range(1, 2001):
				wears += 1 if Kinds.look_of(id, kind)[field] in Kinds.SIGNATURE[kind][field] else 0
			t.ok(wears >= 1400, "%s %s: %d of 2000" % [kind, field, wears])


func test_no_stranger_hivis(t):
	for id in range(1, 3001):
		for kind in Kinds.ALL:
			if Kinds.look_of(id, kind).top == "hivis":
				t.ok(false, "id %d as a %s" % [id, kind])
				return
	t.ok(true, "none")


func test_female_strangers_have_no_beard(t):
	for id in range(1, 3001):
		for kind in Kinds.ALL:
			var look := Kinds.look_of(id, kind)
			if look.gender == "female" and look.beard != "none":
				t.ok(false, "id %d as a %s" % [id, kind])
				return
	t.ok(true, "none")


func test_older_go_grey(t):
	var old := 0
	var grey := 0
	for id in range(1, 6001):
		if Kinds.is_old(id, "local"):
			old += 1
			grey += 1 if Kinds.look_of(id, "local").hair_color == "grey" else 0
	t.ok(grey >= old * 0.65, "%d of %d" % [grey, old])


func test_rest_is_todays(t):
	for kind: String in Kinds.ALL:
		var keeps: Array = Looks.CHOICES.keys().filter(func(field): return not field in Kinds.SIGNATURE.get(kind, {}) and not field in ["color", "top", "beard", "hair_color"])
		for id in range(1, 1001):
			var look := Kinds.look_of(id, kind)
			var today := RestTalk.look_of(id)
			for field in keeps:
				if look[field] != today[field]:
					t.ok(false, "id %d as a %s: %s" % [id, kind, field])
					return
			if not Kinds.is_old(id, kind) and look.hair_color != today.hair_color:
				t.ok(false, "id %d as a %s: hair colour" % [id, kind])
				return
	t.ok(true, "the same")


func test_same_number_same_look(t):
	for id in [1, 77, 501]:
		t.eq(Kinds.look_of(id, "farmer"), Kinds.look_of(id, "farmer"), "id %d" % id)
