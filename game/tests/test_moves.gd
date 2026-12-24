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
	# Milling's seen by the mill's stone turning.
	for word in Messages.WORK:
		t.ok(word in ["", Messages.THINKS] + Messages.MILLING or Moves.SWINGS.has(word), word)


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
	# Lying down takes a little longer than a second: see Lying.TAKES.
	for i in 100:
		one.stand_at(spot, 0.3, 1.0 / 60.0)
		for limb in one._arms + one._legs:
			var basis: Basis = limb.lower.transform.basis
			t.ok(basis.is_finite() and basis.determinant() > 0.5 and basis.y.length() <= Limb.STRETCH + 0.01, "lying down")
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


# Where each sole flat on the ground is in the world, or null for one that's up.
func _soles_down(one: Person) -> Array:
	var pose := one._with_steps(one._pose)
	return pose.soles.map(func(sole): return one.transform * one._body.transform * Vector3(sole.x, 0.0, sole.z) if sole.y == 0.0 else null)


# Facing what they're working at while going another way, they step the way they're going: sideways or backwards, a foot
# on the ground stays put, as it does walking forwards.
func test_they_step_the_way_they_go(t):
	for way in [0.0, PI / 2.0, -PI / 2.0, PI, PI / 4.0]:
		var one := Person.new()
		one.wear(Looks.clean({}))
		one.carry("axe")
		one.work("axe")
		var facing := 1.0
		var spot := Vector2.ZERO
		var went := Vector2.from_angle(facing + way) * Walking.SPEED / 60.0
		var last := [null, null]
		var slid := 0.0
		for i in 240:
			spot += went
			one.stand_at(spot, facing, 1.0 / 60.0)
			var now := _soles_down(one)
			for foot in 2:
				if i >= 60 and now[foot] != null and last[foot] != null:
					slid = maxf(slid, Vector2(now[foot].x - last[foot].x, now[foot].z - last[foot].z).length())
			last = now
		t.ok(slid < went.length() * 0.2, "%.2f round from facing: a foot down slid %.3f in a frame, going %.3f" % [way, slid, went.length()])
		one.free()


# Going one way and straight back without stopping, they soon step backwards, not slide.
func test_turning_right_round_they_step_back(t):
	var one := Person.new()
	one.wear(Looks.clean({}))
	one.carry("axe")
	one.work("axe")
	var spot := Vector2.ZERO
	var last := [null, null]
	var slid := 0.0
	for i in 120:
		spot.x += (1.0 if i < 60 else -1.0) * Walking.SPEED / 60.0
		one.stand_at(spot, 0.0, 1.0 / 60.0)
		var now := _soles_down(one)
		for foot in 2:
			if i >= 80 and now[foot] != null and last[foot] != null:
				slid = maxf(slid, Vector2(now[foot].x - last[foot].x, now[foot].z - last[foot].z).length())
		last = now
	t.ok(slid < Walking.SPEED / 60.0 * 0.2, "a foot down slid %.3f in a frame" % slid)
	one.free()


# Going sideways, at a stroll or as quick as they go, one foot never goes through the other.
func test_side_steps_keep_the_feet_apart(t):
	for speed in [Walking.STROLL, Walking.SPEED]:
		var one := Person.new()
		one.wear(Looks.clean({}))
		var spot := Vector2.ZERO
		var closest := INF
		for i in 240:
			spot.y += speed / 60.0
			one.stand_at(spot, 0.0, 1.0 / 60.0)
			if i >= 60:
				var soles: Array = one._with_steps(one._pose).soles
				# Their hips go partly the way they're going, so one foot may pass in front of the other, but never through it.
				closest = minf(closest, Vector2(soles[1].x - soles[0].x, soles[1].z - soles[0].z).length())
		t.ok(closest > 0.1, "at %.1f the feet came within %.3f" % [speed, closest])
		one.free()


# An ordinary walk round a corner, facing coming round after the way they go as it does from the keys, keeps its stride.
func test_turning_a_corner_keeps_the_stride(t):
	var one := Person.new()
	one.wear(Looks.clean({}))
	var spot := Vector2.ZERO
	var facing := 0.0
	var shortest := INF
	for i in 120:
		var way := 0.0 if i < 60 else PI / 2.0
		spot += Vector2.from_angle(way) * Walking.SPEED / 60.0
		facing = lerp_angle(facing, way, 1.0 - exp(-Folks.TURN_SPEED / 60.0))
		one.stand_at(spot, facing, 1.0 / 60.0)
		shortest = minf(shortest, one._stride() / one.walk_style.stride)
	t.ok(shortest > 0.9, "the stride went down to %.2f" % shortest)
	one.free()


# Swinging, they only stroll, and slower again going sideways or back, so their steps never turn into a scramble.
func test_swinging_they_take_it_easy(t):
	t.eq(Folks.walking_speed(false, false, Vector2.RIGHT, 0.0), Walking.SPEED, "not swinging, as quick as ever")
	t.eq(Folks.walking_speed(true, false, Vector2.RIGHT, 0.0), Walking.STROLL, "strolling as ever")
	t.eq(Folks.walking_speed(false, true, Vector2.RIGHT, 0.0), Walking.STROLL, "swinging, ahead")
	t.near(Folks.walking_speed(false, true, Vector2.from_angle(1.0), 1.0), Walking.STROLL, "ahead, facing anywhere")
	t.near(Folks.walking_speed(false, true, Vector2.from_angle(1.0 + PI / 2.0), 1.0), Walking.STROLL * Folks.WORKS_ASIDE, "sideways, facing anywhere")
	var half_round := Folks.walking_speed(false, true, Vector2.from_angle(PI / 4.0), 0.0)
	t.ok(half_round > Walking.STROLL * Folks.WORKS_ASIDE and half_round < Walking.STROLL, "half way round, in between: %.2f" % half_round)
	for way in [PI / 2.0, -PI / 2.0, PI, 3.0 * PI / 4.0]:
		var speed := Folks.walking_speed(false, true, Vector2.from_angle(way), 0.0)
		t.ok(speed >= 1.0 and speed < Walking.STROLL, "%.2f round: %.2f" % [way, speed])
		var one := Person.new()
		one.wear(Looks.clean({}))
		one.carry("axe")
		one.work("axe")
		var spot := Vector2.ZERO
		for i in 300:
			spot += Vector2.from_angle(way) * speed / 60.0
			one.stand_at(spot, 0.0, 1.0 / 60.0)
		t.ok(one.steps() <= 5.5 * 5.0, "%.2f round: %d steps in 5 s" % [way, one.steps()])
		one.free()
