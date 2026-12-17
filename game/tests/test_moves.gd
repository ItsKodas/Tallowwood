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
		t.ok(word in ["", Messages.THINKS] or Moves.SWINGS.has(word), word)


# A foot on the ground stays there while they go over it, and never goes under it.
func test_feet_stay_put(t):
	for speed in [1.2, 2.4, 3.6]:
		var long := Gait.long(speed)
		var down := Gait.down_for(speed)
		var last := Gait.foot(0.0, speed)
		for i in range(1, 400):
			var phase := i / 400.0
			var now := Gait.foot(phase, speed)
			t.ok(now.y >= 0.0 and absf(now.z - last.z) < 0.02 and absf(now.toes - last.toes) < 0.05, "no jumps at %s, %s" % [speed, phase])
			if phase < down:
				t.ok(is_equal_approx(now.z + phase * long, Gait.foot(0.0, speed).z), "it slid at %s" % phase)
			last = now


func test_a_step_is_heard_as_it_lands(t):
	var one := Person.new()
	one.wear(Looks.clean({}))
	var x := 0.0
	var last := 0
	for i in 240:
		x += Walking.SPEED / 60.0
		one.stand_at(Vector2(x, 0.0), 0.0, 1.0 / 60.0)
		if one.steps() != last:
			t.eq(one.steps(), last + 1, "")
			t.ok(minf(fposmod(one._phase, 0.5), 0.5) < 0.05, "just landed")
			last = one.steps()
	t.ok(last >= 16 and last <= 20, "about four and a half a second, not %d in four" % last)
	one.free()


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


# The lowest and highest the tool reaches as drawn, in the world.
func _tool_reach(one: Person) -> Vector2:
	var low := INF
	var high := -INF
	var place: Transform3D = one._tool.transform
	var parent: Node = one._tool.get_parent()
	while parent is Node3D:
		place = (parent as Node3D).transform * place
		parent = parent.get_parent()
	for corner in one._tool.mesh.get_faces():
		var y: float = (place * corner).y
		low = minf(low, y)
		high = maxf(high, y)
	return Vector2(low, high)


# Mowing, the long blade skims the grass right across the sweep, never under the ground; carried, it stands up above
# their head. It's nothing like the hoe.
func test_the_scythe_skims_the_grass(t):
	var one := Person.new()
	one.wear(Looks.clean({}))
	one.carry("scythe")
	for i in 60:
		one.stand_at(Vector2.ZERO, 0.0, 1.0 / 60.0)
	var carried := _tool_reach(one)
	t.ok(carried.y > 1.3, "carried, the blade's above their head: %.2f" % carried.y)
	t.ok(carried.x > -0.02, "and the shaft's off the ground: %.2f" % carried.x)
	one.work("scythe")
	var lows := []
	for i in 240:
		one.stand_at(Vector2.ZERO, 0.0, 1.0 / 60.0)
		if one._swing > 0.3 and one._swing < 0.62:
			lows.append(_tool_reach(one).x)
	t.ok(lows.size() > 10, "it swung")
	t.ok(lows.all(func(low): return low > -0.01), "never under the ground: %.2f" % lows.min())
	t.ok(lows.all(func(low): return low < 0.12), "skimming the grass the whole cut: %.2f" % lows.max())
	var size := func(what: String) -> Vector3: return PersonLook.tool(what).get_aabb().size * PersonLook.TOOLS[what]
	t.ok(size.call("scythe").y > size.call("hoe").y * 1.5, "far longer than the hoe")
	t.ok(size.call("scythe").z > 0.45, "with a long blade: %.2f" % size.call("scythe").z)
	one.free()


# Where a hand is, along the held tool from its butt.
func _up_the_tool(one: Person, arm: int) -> Vector3:
	var lower: MeshInstance3D = one._arms[arm].lower
	var hand: Vector3 = lower.transform.origin - lower.transform.basis.y * one._arms[arm]._lower_long
	return one._tool.transform.affine_inverse() * hand


# Mowing, each hand is on its own handle the whole swing, and walking with it the scythe stays off the ground.
func test_the_scythe_is_held_by_its_handles(t):
	var one := Person.new()
	one.wear(Looks.clean({}))
	one.carry("scythe")
	var spot := Vector2.ZERO
	var lowest := INF
	for i in 240:
		spot.x += 0.04
		one.stand_at(spot, 0.0, 1.0 / 60.0)
		lowest = minf(lowest, _tool_reach(one).x)
	t.ok(lowest > 0.0, "walking, it's off the ground: %.2f" % lowest)
	one.work("scythe")
	var wrong := []
	for i in 240:
		one.stand_at(spot, 0.0, 1.0 / 60.0)
		if i < 60:
			continue
		var left := _up_the_tool(one, 1)
		var right := _up_the_tool(one, 0)
		if absf(left.y - Moves.BUTT) > 0.03 or Vector2(left.x, left.z).length() > 0.12:
			wrong.append("left at %.2f: %s" % [one._swing, left])
		if absf(right.y - Moves.SCYTHE_HAND) > 0.03 or Vector2(right.x, right.z).length() > 0.12:
			wrong.append("right at %.2f: %s" % [one._swing, right])
	t.eq(wrong.slice(0, 4), [], "on the handles: %d frames off" % wrong.size())
	one.free()


# Walking while working, the swing goes on over the walking legs: arms, tool and chest just as standing, as anyone sees it.
func test_a_swing_goes_on_while_walking(t):
	for work in ["axe", "pickaxe", "hammer", "hoe", "scythe"]:
		var standing := Person.new()
		var walking := Person.new()
		var spot := Vector2.ZERO
		for one in [standing, walking]:
			one.wear(Looks.clean({}))
			one.carry(work)
			one.work(work)
		var off := 0.0
		for i in 180:
			spot.x += Walking.SPEED / 60.0
			standing.stand_at(Vector2.ZERO, 0.0, 1.0 / 60.0)
			walking.stand_at(spot, 0.0, 1.0 / 60.0)
			if i >= 60:
				off = maxf(off, walking._tool.transform.origin.distance_to(standing._tool.transform.origin))
				off = maxf(off, walking._arms[0].lower.transform.origin.distance_to(standing._arms[0].lower.transform.origin))
				off = maxf(off, absf(walking._chest.rotation.x - standing._chest.rotation.x))
		t.eq(walking._walking, 1.0, "%s: walking" % work)
		t.ok(off < 0.03, "%s: the swing's as it is standing, off by %.3f" % [work, off])
		standing.free()
		walking.free()
