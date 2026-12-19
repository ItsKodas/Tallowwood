extends "res://tests/helper.gd"

# Lying down and getting up: on the ground they crouch, sit and lie back, into bed they sit, swing their legs up and lie
# back, and getting up is the same backwards. Knocked flat by a car is still the quick fall. See Lying.

const STEP := 0.05


func someone() -> Person:
	var person := Person.new()
	person.wear(Looks.clean({"name": "Sam", "gender": "male"}))
	person.stand_at(Vector2(3.0, 3.0), 0.0, STEP)
	return person


func step(person: Person) -> void:
	person.stand_at(Vector2(3.0, 3.0), 0.0, STEP)


# How high off the ground their hips and head are.
# Worked out by hand, as they're not in the tree.
func hips_of(person: Person) -> float:
	return (person.transform * person._body.transform * person._chest.transform).origin.y


func head_of(person: Person) -> float:
	return (person.transform * person._body.transform * person._chest.transform * person._neck.transform * person._head.transform).origin.y


func limbs_whole(person: Person) -> bool:
	return (person._arms + person._legs).all(func(limb):
		var basis: Basis = limb.lower.transform.basis
		return basis.is_finite() and basis.determinant() > 0.5 and basis.y.length() <= Limb.STRETCH + 0.01)


func test_ground_down_and_up(t):
	var person := someone()
	person.lie(0.0)
	var seconds := 0.0
	var has_sat := false
	var was := person.aim()
	while person.lying() < 1.0 and seconds < 3.0:
		step(person)
		seconds += STEP
		t.eq(person._body.rotation.x, 0.0, "never turned over as one piece, at %.2f s" % seconds)
		if hips_of(person) < 0.2 and head_of(person) > 0.5:
			has_sat = true
	t.ok(seconds > 1.5 and seconds < 1.7, "down in about 1.6 s: %.2f" % seconds)
	t.ok(has_sat, "sat down before lying back")
	for i in 10:
		step(person)
	t.ok(head_of(person) < 0.4, "head down near the ground: %.2f" % head_of(person))
	t.ok(hips_of(person) < 0.2, "flat out: %.2f" % hips_of(person))
	t.near(person.aim(), was, "facing the same way")
	person.lie(-1.0)
	seconds = 0.0
	while person.lying() > 0.0 and seconds < 3.0:
		step(person)
		seconds += STEP
	t.ok(seconds > 1.2 and seconds < 1.4, "up in about 1.3 s: %.2f" % seconds)
	for i in 20:
		step(person)
	t.ok(head_of(person) > 1.0, "standing again: %.2f" % head_of(person))
	person.free()


# Getting up out of bed, they sit up on the mattress and swing out: never sinking through it.
func test_bed_stays_on_the_mattress(t):
	var person := someone()
	person.sit(0.42)
	for i in 10:
		step(person)
	person.lie(0.42, true, "bed")
	var seconds := 0.0
	while person.lying() < 1.0 and seconds < 3.0:
		step(person)
		seconds += STEP
		t.ok(hips_of(person) >= 0.42, "on the mattress going down, %.2f s: %.2f" % [seconds, hips_of(person)])
		t.ok(limbs_whole(person), "arms and legs whole going down, %.2f s" % seconds)
	t.ok(seconds > 1.2 and seconds < 1.4, "lies back in about 1.3 s: %.2f" % seconds)
	person.lie(-1.0, true, "bed")
	seconds = 0.0
	while person.lying() > 0.0 and seconds < 3.0:
		step(person)
		seconds += STEP
		t.ok(hips_of(person) >= 0.42, "on the mattress getting up, %.2f s: %.2f" % [seconds, hips_of(person)])
		t.ok(head_of(person) >= 0.42, "head above the mattress, %.2f s: %.2f" % [seconds, head_of(person)])
		t.ok(limbs_whole(person), "arms and legs whole getting up, %.2f s" % seconds)
	t.ok(seconds > 1.0 and seconds < 1.2, "sits up in about 1.1 s: %.2f" % seconds)
	person.free()


func test_fall_is_the_old_quick_fall(t):
	var person := someone()
	person.lie(0.0, false, "fall")
	for i in roundi(Person.LIES_DOWN_IN / STEP) + 1:
		step(person)
	t.eq(person.lying(), 1.0, "flat at once")
	t.near(person._body.rotation.x, -PI / 2.0, "over in one piece")
	person.free()


func test_seen_already_lying(t):
	var person := Person.new()
	person.wear(Looks.clean({"name": "Jo", "gender": "female"}))
	person.lie(0.42, false, "bed")
	t.eq(person.lying(), 1.0, "asleep before I saw them: lying down already")
	person.free()


func test_poses_are_sound(t):
	var body := {"shoulders": Vector2(0.15, 0.4), "arm_long": 0.5, "breath": 0.3}
	for how in ["ground", "bed"]:
		for i in 21:
			var pose := Lying.pose(how, i / 20.0, 0.42 if how == "bed" else 0.0, body)
			for field in pose:
				var value: Variant = pose[field]
				var values: Array = value if value is Array else [value]
				for one in values:
					var is_sound: bool = one.is_finite() if one is Vector3 else is_finite(one) if one is float else true
					t.ok(is_sound, "%s at %.2f: %s is %s" % [how, i / 20.0, field, one])
	var standing := Lying.pose("ground", 0.0, 0.0, body)
	t.near(standing.drop, 0.0, "standing at the start")
	t.near(standing.lean, 0.0, "upright at the start")
	t.near(Lying.pose("ground", 1.0, 0.0, body).lean, -PI / 2.0 + 0.06 + sin(0.3) * 0.012, "flat on their back at the end")
	t.eq(Lying.swung(0.0), 0.0, "on the edge")
	t.eq(Lying.swung(Lying.SWUNG_BY), 1.0, "swung round and in")
