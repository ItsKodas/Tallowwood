func packed(body: Variant, kind := "request") -> PackedByteArray:
	var bytes := PackedByteArray([Messages.KINDS.keys().find(kind)])
	bytes.append_array(var_to_bytes(body))
	return bytes

func nested(depth: int) -> Array:
	var out := []
	for i in depth:
		out = [out]
	return out

func test_messages_come_back_the_same(t):
	var request := {"action": "build", "args": {"what": "bench", "cell": Vector2i(8, 9), "splash": null, "on": true, "list": [1, "two"]}}
	t.eq(Messages.open(Messages.pack("request", request), Messages.FROM_PLAYER), request, "request")
	var world := World.start(1, {"Sam": "cook", "Alex": "fire"})
	var view := {"view": world.view_for_players()}
	var bytes := Messages.pack("view", view)
	t.eq(Messages.open(bytes, Messages.FROM_HOST), view, "view")
	t.ok(bytes.size() * 2 < var_to_bytes(view).size(), "views are squeezed")

func test_malformed_messages_are_refused(t):
	var good := {"action": "take", "args": {"crate": 1}}
	t.eq(Messages.open(packed(good), Messages.FROM_PLAYER), good, "the good one")
	var typed: Dictionary[int, int] = {1: 2}
	var bad := {
		"no args": {"action": "take"}, "action isn't text": {"action": 5, "args": {}}, "args isn't a dictionary": {"action": "take", "args": []},
		"not a dictionary": [1, 2], "nothing": null, "only numbers for keys": typed, "typed args": {"action": "take", "args": typed},
		"an object": {"action": "take", "args": {"crate": RefCounted.new()}},
		"a callable": {"action": "take", "args": {"crate": test_malformed_messages_are_refused}},
		"too deep": {"action": "take", "args": {"crate": nested(20)}},
	}
	for note in bad:
		t.eq(Messages.open(packed(bad[note]), Messages.FROM_PLAYER), null, note)

func test_messages_have_size_limits(t):
	var long := {"action": "lay_fire", "args": {"logs": [], "label": "x".repeat(5000)}}
	t.eq(Messages.open(packed(long), Messages.FROM_PLAYER), null, "too long")
	t.ok(not Messages.fits("request", long), "the sender can tell")
	t.ok(Messages.fits("request", {"action": "take", "args": {"crate": 1}}), "a normal one fits")

func test_players_cannot_send_what_only_the_host_sends(t):
	for kind in ["welcome", "refused", "looks", "view", "events", "answer", "places", "conditions"]:
		t.eq(Messages.kind_of(PackedByteArray([Messages.KINDS.keys().find(kind)]), Messages.FROM_PLAYER), "", kind)
	for kind in ["hello", "look", "request", "place", "heard"]:
		t.eq(Messages.kind_of(PackedByteArray([Messages.KINDS.keys().find(kind)]), Messages.FROM_HOST), "", kind)
	t.eq(Messages.kind_of(PackedByteArray(), Messages.FROM_PLAYER), "", "empty")
	t.eq(Messages.kind_of(PackedByteArray([250]), Messages.FROM_PLAYER), "", "unknown")

func test_everything_a_player_sends_has_a_rate(t):
	for kind in Messages.KINDS:
		t.ok(Messages.KINDS[kind].most_bytes > 0, kind + " size")
		if Messages.FROM_PLAYER in Messages.KINDS[kind].from:
			t.ok(Messages.KINDS[kind].per_second > 0, kind + " rate")

func test_a_view_that_unpacks_too_big_is_refused(t):
	var bomb := PackedByteArray()
	bomb.resize(Messages.MOST_UNSQUEEZED_BYTES + 100)
	t.eq(Messages.open(Messages.pack("view", {"view": {"x": bomb}}), Messages.FROM_HOST), null, "bomb")

func test_the_longest_conditions_fit(t):
	var conditions := {}
	for i in Session.MOST_PLAYERS + Attendance.MOST_GONE:
		conditions["\U01F600".repeat(Looks.NAME_LETTERS - 2) + "%02d" % i] = {"delay": 99999, "fps": 999, "seconds": 99999, "drops": 999, "here": true}
	t.ok(Messages.fits("conditions", {"at": 99999999, "conditions": conditions}), "%d bytes" % Messages.pack("conditions", {"at": 99999999, "conditions": conditions}).size())
