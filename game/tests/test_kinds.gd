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
