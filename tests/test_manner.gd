extends RefCounted

const FRAME := 1.0 / 60.0


func test_every_face_has_all_its_parts(t):
	for name in FarFace.FACES:
		var how: Dictionary = FarFace.FACES[name]
		for list in [FarFace.BROWS[how.brows], FarFace.EYES[how.eyes], FarFace.MOUTHS[how.mouth]]:
			t.eq(list.size(), 4, name)
		for is_shut in [false, true]:
			t.ok(FarFace.of(Looks.clean({}), PersonLook.HEAD, name, is_shut).get_surface_count() == 1, name)
	for pair in FarFace.BROWS.values() + FarFace.EYES.values():
		for rows in pair:
			for row in rows:
				var sides: PackedStringArray = row.split(" ")
				t.ok(sides.size() == 2 and sides[0].length() == sides[1].length(), str(rows))


func _go(one: Manner, seconds: float, doing := "", hands := "") -> Array:
	var faces := []
	for i in roundi(seconds / FRAME):
		one.step(FRAME, doing, fposmod(i * FRAME / 0.42, 1.0), doing == "", hands, false)
		faces.append([one.face(), one.is_blinking()])
	return faces


func test_hard_work_wears_them_out_and_a_rest_fixes_it(t):
	var one := Manner.new()
	_go(one, 2.0, "axe")
	t.ok(not one.is_spent and one.puff < Manner.SHOWS_FROM, "one tree's nothing")
	var faces := _go(one, 16.0, "axe").map(func(face): return face[0])
	t.ok("effort" in faces and "puffed" in faces, "")
	_go(one, 0.5)
	t.ok(one.is_spent, "leaning on their knees")
	one.step(FRAME, "", 0.0, false, "", false)
	t.ok(not one.is_spent, "they can walk off whenever they like")
	_go(one, 10.0)
	t.ok(one.puff == 0.0 and not one.is_spent, "")


func test_faces_change_behind_a_blink(t):
	var one := Manner.new()
	_go(one, 1.0)
	one.is_thinking = true
	var last := one.face()
	for face in _go(one, 2.0):
		t.ok(face[0] == last or face[1], "from %s to %s with their eyes open" % [last, face[0]])
		last = face[0]
	t.eq(last, "think", "")


func test_idles_suit_what_they_hold(t):
	for hands in ["", "tool", "goods"]:
		var one := Manner.new()
		for i in 4000:
			one.step(0.05, "", 0.0, true, hands, false)
			t.ok(one.idle == "" or Idles.suits(one.idle, hands), "%s with %s" % [one.idle, hands])
	for idle in Idles.ALL:
		for part in 20:
			var face := Idles.face(idle, part / 20.0)
			t.ok(face == "" or FarFace.FACES.has(face), face)


# After a long drive, hands to the small of the back and a lean back.
func test_back_stretch_pose(t):
	var out := Moves.resting("").merged({"look": 0.0, "nod": 0.0, "tilt": 0.0, "sway": 0.0, "lean": 0.0, "at": Vector3(-0.2, 0.3, 0.0), "left": Vector3(0.2, 0.3, 0.0), "elbows": [Vector3.ZERO, Vector3.ZERO], "twist": 0.0}, true)
	Idles.pose(out, "stretch_back", 0.5, 0.0, false)
	t.ok(out.at.z < 0.0 and out.left.z < 0.0, "both hands behind: %s %s" % [out.at, out.left])
	t.ok(out.at.x < 0.0 and out.left.x > 0.0, "either side")
	t.ok(out.lean <= -0.1, "leaning back: %s" % out.lean)
	for i in 200:
		t.ok(Manner.new()._pick("") != "stretch_back", "never picked by itself")
