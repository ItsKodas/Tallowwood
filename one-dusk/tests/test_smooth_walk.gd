const FRAME := 1.0 / 60.0
const SEND := 0.05
const SPEED := 5.0

func test_stands_where_they_were_last_heard(t):
	var walk := SmoothWalk.new()
	t.ok(not walk.is_known(), "not heard of yet")
	walk.hear(0.0, Vector2(3.0, 4.0), 1.0)
	t.ok(walk.is_known(), "known")
	t.eq(walk.step(0.0, FRAME), {"position": Vector2(3.0, 4.0), "facing": 1.0}, "straight away, not sliding in from a corner")
	for i in 60:
		walk.step(i * FRAME, FRAME)
	t.eq(walk.step(1.0, FRAME).position, Vector2(3.0, 4.0), "still there")

func test_turns_the_short_way(t):
	var walk := SmoothWalk.new()
	walk.hear(0.0, Vector2.ZERO, PI - 0.1)
	walk.step(0.0, FRAME)
	walk.hear(0.05, Vector2.ZERO, -PI + 0.1)
	for i in range(1, 60):
		var facing: float = walk.step(i * FRAME, FRAME).facing
		t.ok(absf(angle_difference(facing, PI)) <= 0.11, "never turns through 0: %s" % facing)

# A steady walk, 150 ms away each way, arriving unevenly and passed on by the host at its own pace.
func test_a_steady_walk_looks_steady(t):
	seed(1)
	var walk := SmoothWalk.new()
	var to_host := []
	var to_me := []
	for i in 80:
		to_host.append([i * SEND + 0.15 + randf_range(-0.02, 0.02), Vector2(i * SEND * SPEED, 0.0)])
	for i in 80:
		var now := i * 0.0503
		var heard := to_host.filter(func(m): return m[0] <= now)
		if not heard.is_empty():
			to_me.append([now + 0.15 + randf_range(-0.02, 0.02), heard.back()[1]])
	var steps := []
	var before := 0.0
	for frame in 210:
		var now := frame * FRAME
		while not to_me.is_empty() and to_me[0][0] <= now:
			walk.hear(to_me[0][0], to_me.pop_front()[1], 0.0)
		if not walk.is_known():
			continue
		var x: float = walk.step(now, FRAME).position.x
		if now > 1.0:
			steps.append((x - before) / (SPEED * FRAME))
		before = x
	t.ok(steps.size() > 100, "measured plenty")
	t.ok(steps.min() > 0.4 and steps.max() < 1.6, "from %.2f to %.2f of walking speed" % [steps.min(), steps.max()])
