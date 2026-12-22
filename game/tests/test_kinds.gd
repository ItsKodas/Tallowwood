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
		t.eq(RestTalk.old_name_of(id), PINNED_NAMES[id], "id %d" % id)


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
			grey += 1 if Kinds.look_of(id, "local").hair_color in ["grey", "white"] else 0
	t.ok(grey >= old * 0.65, "%d of %d" % [grey, old])


func test_wardrobe_follows_the_number(t):
	for kind: String in Kinds.ALL:
		for id in range(1, 301):
			var look := Kinds.look_of(id, kind)
			if look != Kinds.look_of(id, kind) or look.gender != RestTalk.look_of(id).gender:
				t.ok(false, "id %d as a %s" % [id, kind])
				return
	t.ok(true, "the same")


# Everyone, every kind, over 3000 numbers.
func _everyone(count := 3000) -> Array:
	var out := []
	for id in range(1, count + 1):
		for kind: String in Kinds.ALL:
			out.append({"id": id, "kind": kind, "look": Kinds.look_of(id, kind), "old": Kinds.is_old(id, kind)})
	return out


func test_only_tradies_wear_fluoro(t):
	for one: Dictionary in _everyone():
		var is_hivis: bool = one.look.top in Looks.HIVIS
		if is_hivis and one.kind != "tradie" or is_hivis != (one.look.color == "fluoro"):
			t.ok(false, "id %d as a %s: %s in %s" % [one.id, one.kind, one.look.top, one.look.color])
			return
	t.ok(true, "only tradies")


func test_tradies_wear_hivis(t):
	var wears := 0
	for id in range(1, 2001):
		wears += 1 if Kinds.look_of(id, "tradie").top in Looks.HIVIS else 0
	t.ok(wears >= 1400, "%d of 2000" % wears)


func test_new_pieces_turn_up(t):
	var seen := {}
	for one: Dictionary in _everyone():
		for field: String in one.look:
			seen["%s %s" % [field, one.look[field]]] = true
	for field: String in Looks.CHOICES:
		if field == "color":
			continue
		for value: String in Looks.CHOICES[field]:
			t.ok(seen.has("%s %s" % [field, value]), "%s %s" % [field, value])
	for value: String in Kinds.SOFT.values() + ["fluoro"]:
		t.ok(seen.has("color %s" % value), value)
	t.ok(Looks.CHOICES.color.all(func(color): return not seen.has("color %s" % color)), "no player colours")


func test_builds_and_heights_spread(t):
	var seen := {}
	for one: Dictionary in _everyone():
		seen["%s %s %s %s" % [one.kind, one.look.gender, one.old, one.look.build]] = true
		seen["%s %s %s %s" % [one.kind, one.look.gender, one.old, one.look.height]] = true
	for kind: String in Kinds.ALL:
		for gender: String in ["male", "female"]:
			for old in [false, true]:
				for value: String in Looks.CHOICES.build + Looks.CHOICES.height:
					t.ok(seen.has("%s %s %s %s" % [kind, gender, old, value]), "%s %s %s %s" % [kind, gender, "old" if old else "young", value])


func test_grey_means_older(t):
	for one: Dictionary in _everyone():
		if not one.old and (one.look.hair_color in Kinds.OLD_ONLY.hair_color or one.look.hair in Kinds.OLD_ONLY.hair):
			t.ok(false, "id %d as a %s: %s %s" % [one.id, one.kind, one.look.hair, one.look.hair_color])
			return
	t.ok(true, "only the old")


func test_older_people_read_older(t):
	for kind: String in Kinds.ALL:
		var old := 0
		var shows := 0
		var id := 0
		while old < 1000:
			id += 1
			if not Kinds.is_old(id, kind):
				continue
			old += 1
			var look := Kinds.look_of(id, kind)
			var hair_shows: bool = look.hat in ["none", "cap"]
			var grey: bool = look.hair_color in ["grey", "white"] and look.hair != "none"
			if hair_shows and (grey or look.hair == "thinning") or look.glasses == "plain":
				shows += 1
		t.ok(shows >= old * 0.75, "%s: %d of %d" % [kind, shows, old])


func test_sunnies_are_rare(t):
	var travellers := [0, 0]
	var others := [0, 0]
	for one: Dictionary in _everyone():
		var sunnies := 1 if one.look.glasses == "sunnies" else 0
		if one.kind == "traveller":
			travellers[0] += sunnies
			travellers[1] += 1
		elif not one.old:
			others[0] += sunnies
			others[1] += 1
	var share := func(pair: Array) -> float: return float(pair[0]) / pair[1]
	t.ok(share.call(travellers) >= 0.25 and share.call(travellers) <= 0.45, "travellers %.3f" % share.call(travellers))
	t.ok(share.call(others) >= 0.03 and share.call(others) <= 0.07, "everyone else %.3f" % share.call(others))


func test_female_strangers_never_thin(t):
	for one: Dictionary in _everyone():
		if one.look.gender == "female" and (one.look.hair == "thinning" or one.look.beard != "none"):
			t.ok(false, "id %d as a %s" % [one.id, one.kind])
			return
	t.ok(true, "none")


func test_same_number_same_look(t):
	for id in [1, 77, 501]:
		t.eq(Kinds.look_of(id, "farmer"), Kinds.look_of(id, "farmer"), "id %d" % id)
