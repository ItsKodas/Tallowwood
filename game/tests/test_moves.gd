extends RefCounted

const STEPS := 48
# Further than this in one step of a swing and it'd look like a jump.
const FURTHEST := 0.35


func test_swings_go_round_without_a_jump(t):
	for work in Moves.SWINGS:
		var last := Moves.swinging(work, (STEPS - 1.0) / STEPS)
		for i in STEPS:
			var now := Moves.swinging(work, float(i) / STEPS)
			t.ok(now.at.distance_to(last.at) < FURTHEST and absf(now.lean - last.lean) < FURTHEST, "%s at %d" % [work, i])
			last = now


func test_every_tool_has_its_moves(t):
	for tool in Things.TOOLS + [Things.HAMMER]:
		t.ok(Moves.SWINGS.has(tool) and Moves.AT_REST.has(tool), tool)
		t.ok(Moves.SWINGS[tool].has(Moves.LANDS), "%s lands when the work's done" % tool)
	for word in Messages.WORK:
		t.ok(word == "" or Moves.SWINGS.has(word), word)


# Hands reach what they hold, and feet stay near the ground, whatever's going on.
func test_limbs_stay_whole(t):
	var one := Person.new()
	one.wear(Looks.clean({}))
	var spot := Vector2.ZERO
	for doing in [["", ""], ["axe", ""], ["wood", ""], ["axe", "axe"], ["pickaxe", "pickaxe"], ["scythe", "scythe"], ["hammer", "hammer"], ["", "hammer"]]:
		one.carry(doing[0])
		one.work(doing[1])
		for i in 60:
			spot.x += 0.06 if i < 30 else 0.0
			one.stand_at(spot, 0.3, 1.0 / 60.0)
			for limb in one._arms + one._legs:
				var basis: Basis = limb.lower.transform.basis
				t.ok(basis.is_finite() and basis.determinant() > 0.5 and basis.y.length() <= Limb.STRETCH + 0.01, str(doing))
	one.craft("saw", 0.5)
	one.work("")
	t.eq(one._work, "saw", "what comes in about them doesn't stop them")
	for i in 40:
		one.stand_at(spot, 0.3, 1.0 / 60.0)
	t.eq(one._work, "", "")
	one.lie(0.4)
	for i in 60:
		one.stand_at(spot, 0.3, 1.0 / 60.0)
	t.eq([one._lying, one._tool.visible], [1.0, false], "")
	one.free()
