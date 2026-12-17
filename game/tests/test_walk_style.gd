extends RefCounted

# Every stranger walks their own way: longer or shorter strides, more or less bounce and swing, a little lean. Players walk as
# they always have.

const FRAME := 1.0 / 60.0
# How many steps 20 cells at 2.1 took before anyone had a walk of their own, counted on main.
const TODAYS_STEPS := 35


func _walked(style: WalkStyle, speed := 2.1, cells := 20.0) -> Person:
	var one := Person.new()
	one.wear(Looks.clean({}))
	one.walk_style = style
	var x := 0.0
	for i in ceili(cells / speed / FRAME):
		x += speed * FRAME
		one.stand_at(Vector2(x, 0.0), 0.0, FRAME)
	return one


func _with(stride: float, jog_look := 1.0) -> WalkStyle:
	var out := WalkStyle.new()
	out.stride = stride
	out.jog_look = jog_look
	return out


func test_same_id_same_walk(t):
	var one := WalkStyle.of(4242)
	var again := WalkStyle.of(4242)
	for field in ["stride", "bounce", "swing", "lean", "jog_look"]:
		t.eq(one.get(field), again.get(field), field)


# The foot that's down stays where it was put, however long their stride.
func test_feet_stay_put(t):
	var one := Person.new()
	one.wear(Looks.clean({}))
	one.walk_style = _with(1.12, 0.5)
	var x := 0.0
	var put := [null, null]
	var checked := 0
	for i in ceili(20.0 / 2.1 / FRAME):
		x += 2.1 * FRAME
		one.stand_at(Vector2(x, 0.0), 0.0, FRAME)
		# Once they're well under way.
		if i < 90:
			continue
		var looked := one.walk_style.looked(one._speed)
		for foot in 2:
			var phase := fposmod(one._phase + 0.5 * foot, 1.0)
			var sole := Gait.foot(phase, looked, one.walk_style.stride)
			# Facing along x, the sole's z is along x too.
			var ground: float = x + sole.z
			if phase < Gait.down_for(looked) - 0.02:
				if put[foot] == null:
					put[foot] = ground
				t.ok(absf(ground - put[foot]) < 0.01, "foot %d slid %.3f" % [foot, ground - put[foot]])
				checked += 1
			else:
				put[foot] = null
	t.ok(checked > 100, "looked at the feet down %d times" % checked)
	one.free()


# However tall they are, the boot that's down moves on the ground just as a middle-height one's does: their own heel-to-toe
# roll, and nothing more. Read from the boots themselves, everyone walking the same way side by side.
func test_tall_feet_stay_put(t):
	await (Engine.get_main_loop() as SceneTree).process_frame
	var heights := ["middle", "tall", "short"]
	var people := []
	for height in heights:
		var one := Person.new()
		(Engine.get_main_loop() as SceneTree).root.add_child(one)
		one.wear(Looks.clean({"height": height}))
		one.walk_style = _with(1.12, 0.5)
		people.append(one)
	var x := 0.0
	var put := {}
	var slid := {}
	for i in ceili(20.0 / 2.1 / FRAME):
		x += 2.1 * FRAME
		for one: Person in people:
			one.stand_at(Vector2(x, 0.0), 0.0, FRAME)
		if i < 90:
			continue
		var middle: Person = people[0]
		var looked := middle.walk_style.looked(middle._speed)
		for foot in 2:
			var phase := fposmod(middle._phase + 0.5 * foot, 1.0)
			for n in people.size():
				var key := "%d %d" % [n, foot]
				var ground: float = people[n]._boots[foot].global_position.x
				if phase < Gait.down_for(looked) - 0.02:
					if not put.has(key):
						put[key] = ground
					slid[key] = maxf(slid.get(key, 0.0), absf(ground - put[key]))
				else:
					put.erase(key)
	for n in [1, 2]:
		for foot in 2:
			var more: float = slid["%d %d" % [n, foot]] - slid["0 %d" % foot]
			t.ok(absf(more) < 0.01, "%s, foot %d: %.3f more than at middle height" % [heights[n], foot, more])
	for one in people:
		one.free()


func test_larger_feet_further_apart(t):
	await (Engine.get_main_loop() as SceneTree).process_frame
	var apart := []
	for build in ["regular", "larger"]:
		var one := Person.new()
		(Engine.get_main_loop() as SceneTree).root.add_child(one)
		one.wear(Looks.clean({"build": build}))
		for i in 3:
			one.stand_at(Vector2(4.0, 4.0), 0.0, FRAME)
		apart.append(one._boots[0].global_position.distance_to(one._boots[1].global_position))
		one.free()
	t.ok(apart[1] > apart[0] + 0.005, "regular %.3f, larger %.3f" % apart)


func test_walks_stay_in_range(t):
	for id in range(1, 501):
		var style := WalkStyle.of(id)
		t.ok(style.stride >= 0.88 and style.stride <= 1.12, "stride %s" % style.stride)
		t.ok(style.bounce >= 0.6 and style.bounce <= 1.4, "bounce %s" % style.bounce)
		t.ok(style.swing >= 0.5 and style.swing <= 1.3, "swing %s" % style.swing)
		t.ok(style.lean >= -0.02 and style.lean <= 0.05, "lean %s" % style.lean)
		t.ok(style.jog_look >= 0.45 and style.jog_look <= 0.6, "jog_look %s" % style.jog_look)


func test_people_walk_differently(t):
	var strides := {}
	var bounces := {}
	for id in range(1, 51):
		var style := WalkStyle.of(id)
		strides[snappedf(style.stride, 0.001)] = true
		bounces[snappedf(style.bounce, 0.001)] = true
	t.ok(strides.size() >= 45, "%d strides" % strides.size())
	t.ok(bounces.size() >= 45, "%d bounces" % bounces.size())


func test_plain_is_todays_walk(t):
	var one := _walked(WalkStyle.PLAIN)
	t.eq(one.steps(), TODAYS_STEPS)
	one.free()


func test_long_strides_take_fewer_steps(t):
	var long := _walked(_with(1.12))
	var short := _walked(_with(0.88))
	t.ok(long.steps() < short.steps(), "%d long, %d short" % [long.steps(), short.steps()])
	long.free()
	short.free()


# Even the briskest stranger has a foot down for half of every step, so it never reads as a jog.
func test_brisk_is_still_a_walk(t):
	var style := _with(1.0, 0.6)
	t.ok(Gait.down_for(style.looked(2.4)) >= 0.5, "down for %s" % Gait.down_for(style.looked(2.4)))
	var one := _walked(style, 2.4)
	t.ok(Gait.down_for(style.looked(one._speed)) >= 0.5, "down for %s" % Gait.down_for(style.looked(one._speed)))
	one.free()


# The first id from 1 whose number makes them an older person who walks this way, as this kind.
func _old_one(kind: String, walk: String) -> int:
	var id := 1
	while not (Kinds.is_old(id, kind) and Kinds.old_walk(id) == walk):
		id += 1
	return id


# A local leans like anyone, so how much more an older one leans is their stoop.
func test_stoop_leans(t):
	var stoops := _old_one("local", "stoop")
	t.near(WalkStyle.of(stoops, "local").lean - WalkStyle.of(stoops).lean, 0.06, "0.06 further forward")
	var slow := _old_one("local", "slow")
	t.near(WalkStyle.of(slow, "local").lean - WalkStyle.of(slow).lean, 0.0, "no stoop when they're slow instead")


func test_truckers_start_stiff(t):
	t.ok(WalkStyle.of(5, "trucker").stiff > 0.0, "truckers are stiff")
	for kind in ["local", "farmer", "tradie", "traveller", ""]:
		t.eq(WalkStyle.of(5, kind).stiff, 0.0, kind)
	var one := Person.new()
	one.wear(Looks.clean({}))
	one.walk_style = WalkStyle.of(5, "trucker")
	var x := 0.0
	var swings := []
	for i in 60 * 10:
		x += 2.1 * FRAME
		one.stand_at(Vector2(x, 0.0), 0.0, FRAME)
		if i == 30 or i == 60 * 10 - 1:
			swings.append(one._swing_now())
	t.ok(swings[0] < swings[1] * 0.7, "less swing at first: %s" % [swings])
	one.free()


func test_kinds_narrow_the_walk(t):
	for id in range(1, 301):
		var local := WalkStyle.of(id, "local")
		var tradie := WalkStyle.of(id, "tradie")
		t.ok(local.swing <= 0.9 and tradie.swing >= 0.9, "a tradie swings more")
		t.ok(tradie.stride >= 1.0 and local.stride <= 1.05, "and strides out")


func test_no_kind_is_todays_walk(t):
	for id in [1, 4242, 99]:
		var old := WalkStyle.of(id)
		var luck := RandomNumberGenerator.new()
		luck.seed = hash([id, "walk"])
		t.eq([old.stride, old.bounce, old.swing, old.lean, old.jog_look], [luck.randf_range(0.88, 1.12), luck.randf_range(0.6, 1.4), luck.randf_range(0.5, 1.3), luck.randf_range(-0.02, 0.05), luck.randf_range(0.45, 0.6)], "id %d" % id)
