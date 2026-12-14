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

# One of everything a player can ask for, as the view would send it.
func test_every_action_gets_through(t):
	var asks := {
		"ready": {"phase": "pause"}, "pick": {"bed": "creek"}, "take": {"crate": 999999}, "put": {"spot": "ground"}, "chop": {"style": "chunky"},
		"load_pot": {"pot": "sauce"}, "pull_pot": {"pot": "sauce"}, "lid": {"pot": "sauce", "on": false}, "stir": {"pot": "sauce"},
		"lay_fire": {"logs": ["green_gum", "green_gum", "dry_pine", "dry_pine"], "label": "\U01F600".repeat(Tuning.LABEL_LETTERS)},
		"light": {"pot": "sauce", "fire": 999999}, "feed": {"pot": "sauce", "log": "green_gum"}, "set_board": {"dishes": ["parmy", "salad"]},
		"open_crock": {}, "buy": {"item": "planks"}, "plate": {"dish": "parmy", "crates": [999997, 999998, 999999], "splash": 999996},
		"taste": {"plate": 999999}, "leave_plate": {}, "take_plate": {"plate": 999999}, "scrap_plate": {"plate": 999999},
		"answer_radio": {}, "set_sign": {"line": "HEARTY FEEDS"}, "park": {"vehicle": 999999, "square": 20}, "take_order": {"diner": 999999},
		"bell": {}, "serve": {"diner": 999999}, "build": {"what": "parking", "cell": Vector2i(22, 14)}, "patch": {"vehicle": 999999},
	}
	var known := {}
	for table in [World._actions(), Kitchen.actions(), Yard.actions(), Building.actions()]:
		known.merge(table)
	var names := asks.keys()
	names.sort()
	var all := known.keys()
	all.sort()
	t.eq(names, all, "one of each")
	for action in asks:
		var request := {"action": action, "args": asks[action]}
		t.ok(Messages.fits("request", request), action + " fits")
		t.eq(Messages.open(Messages.pack("request", request), Messages.FROM_PLAYER), request, action + " arrives whole")
		for name in known[action].needs:
			t.eq(typeof(asks[action].get(name)), known[action].needs[name], "%s %s" % [action, name])
			for junk in [nested(20), RefCounted.new(), test_every_action_gets_through]:
				var bad := {"action": action, "args": asks[action].merged({name: junk}, true)}
				t.eq(Messages.fits("request", bad), false, "%s with a bad %s" % [action, name])
				t.eq(Messages.open(packed(bad), Messages.FROM_PLAYER), null, "%s with a bad %s, sent anyway" % [action, name])

# Six people with the longest names, through evening 2 and the bonus day, when who made what is sent too.
func test_the_busiest_view_fits(t):
	var crew := {}
	for badge in Tuning.BADGES_BY_CREW[6]:
		crew["\U01F600".repeat(Looks.NAME_LETTERS - 1) + str(crew.size())] = badge
	var world := World.start(Tuning.BONUS_EVENING, crew)
	var bots := {}
	for player in crew:
		bots[player] = Bot.new()
	var most := {"view": 0, "unsqueezed": 0, "events": 0}
	for day in Tuning.BONUS_DAY:
		if world.state.over:
			world.state.merge({"over": false, "last_day": Tuning.BONUS_DAY}, true)
		BotEvening._play_day(world, crew, bots, func(w):
			var view := {"view": w.view_for_players()}
			most.view = maxi(most.view, Messages.pack("view", view).size())
			most.unsqueezed = maxi(most.unsqueezed, var_to_bytes(view).size())
			most.events = maxi(most.events, Messages.pack("events", {"events": w.take_events().map(w.event_for_players)}).size()))
	t.eq(world.state.day, Tuning.BONUS_DAY + 1, "played the bonus day")
	t.ok(most.view > 1000 and most.view * 4 < Messages.KINDS.view.most_bytes, "views up to %d bytes" % most.view)
	t.ok(most.unsqueezed * 4 < Messages.MOST_UNSQUEEZED_BYTES, "up to %d bytes unsqueezed" % most.unsqueezed)
	t.ok(most.events * 4 < Messages.KINDS.events.most_bytes, "events up to %d bytes" % most.events)

func test_messages_have_size_limits(t):
	var long := {"action": "lay_fire", "args": {"logs": [], "label": "x".repeat(5000)}}
	t.eq(Messages.open(packed(long), Messages.FROM_PLAYER), null, "too long")
	t.ok(not Messages.fits("request", long), "the sender can tell")
	t.ok(Messages.fits("request", {"action": "take", "args": {"crate": 1}}), "a normal one fits")

func test_the_busiest_places_fit(t):
	var longest: String = Messages.BUSY.reduce(func(a, b): return a if a.length() >= b.length() else b)
	var mine := {"position": Vector2.ONE, "facing": 1.5, "busy": longest, "ticket": 99999}
	t.ok(Messages.fits("place", mine), "mine")
	t.eq(Messages.open(Messages.pack("place", mine), Messages.FROM_PLAYER), mine, "arrives whole")
	var all := {"places": {}, "busy": {}, "tickets": {}}
	for i in Session.MOST_PLAYERS:
		all.places["\U01F600".repeat(Looks.NAME_LETTERS - 1) + str(i)] = Vector3.ONE
		all.busy["\U01F600".repeat(Looks.NAME_LETTERS - 1) + str(i)] = longest
		all.tickets["\U01F600".repeat(Looks.NAME_LETTERS - 1) + str(i)] = 99999
	t.eq(Messages.open(Messages.pack("places", all), Messages.FROM_HOST), all, "everyone's, at %d bytes" % Messages.pack("places", all).size())

func test_a_place_needs_a_word_for_busy(t):
	for busy in [null, 5, ["chop"], {"chop": 1}]:
		t.eq(Messages.open(packed({"position": Vector2.ONE, "facing": 0.0, "busy": busy, "ticket": 0}, "place"), Messages.FROM_PLAYER), null, str(busy))
	t.eq(Messages.open(packed({"position": Vector2.ONE, "facing": 0.0, "ticket": 0}, "place"), Messages.FROM_PLAYER), null, "missing")

func test_a_place_needs_a_number_for_the_ticket(t):
	for ticket in [null, "5", 5.0, [5]]:
		t.eq(Messages.open(packed({"position": Vector2.ONE, "facing": 0.0, "busy": "", "ticket": ticket}, "place"), Messages.FROM_PLAYER), null, str(ticket))
	t.eq(Messages.open(packed({"position": Vector2.ONE, "facing": 0.0, "busy": ""}, "place"), Messages.FROM_PLAYER), null, "missing")

func test_players_cannot_send_what_only_the_host_sends(t):
	for kind in ["welcome", "refused", "looks", "view", "events", "answer", "places", "conditions", "asked", "vote_ended"]:
		t.eq(Messages.kind_of(PackedByteArray([Messages.KINDS.keys().find(kind)]), Messages.FROM_PLAYER), "", kind)
	for kind in ["hello", "look", "request", "place", "heard", "another_day", "answers"]:
		t.eq(Messages.kind_of(PackedByteArray([Messages.KINDS.keys().find(kind)]), Messages.FROM_HOST), "", kind)
	t.eq(Messages.kind_of(PackedByteArray(), Messages.FROM_PLAYER), "", "empty")
	t.eq(Messages.kind_of(PackedByteArray([250]), Messages.FROM_PLAYER), "", "unknown")

func test_everything_a_player_sends_has_a_rate(t):
	for kind in Messages.KINDS:
		t.ok(Messages.KINDS[kind].most_bytes > 0, kind + " size")
		if Messages.FROM_PLAYER in Messages.KINDS[kind].from:
			t.ok(Messages.KINDS[kind].per_second > 0, kind + " rate")

func test_the_longest_answers_fit(t):
	var long := "\U01F600".repeat(PrivateAnswers.MOST_LETTERS + 50)
	var friend := "\U01F600".repeat(Looks.NAME_LETTERS)
	var answers := PrivateAnswers.clean({"remember": long, "depended_on": friend, "what_they_did": long, "nothing_to_do": "a bit"}, "Sam", ["Sam", friend])
	t.ok(Messages.fits("answers", {"answers": answers}), "%d bytes" % Messages.pack("answers", {"answers": answers}).size())

func test_a_view_that_unpacks_too_big_is_refused(t):
	var bomb := PackedByteArray()
	bomb.resize(Messages.MOST_UNSQUEEZED_BYTES + 100)
	t.eq(Messages.open(Messages.pack("view", {"view": {"x": bomb}}), Messages.FROM_HOST), null, "bomb")

func test_the_longest_conditions_fit(t):
	var conditions := {}
	for i in Session.MOST_PLAYERS + Attendance.MOST_GONE:
		conditions["\U01F600".repeat(Looks.NAME_LETTERS - 2) + "%02d" % i] = {"delay": 99999, "fps": 999, "seconds": 99999, "drops": 999, "here": true}
	t.ok(Messages.fits("conditions", {"at": 99999999, "conditions": conditions}), "%d bytes" % Messages.pack("conditions", {"at": 99999999, "conditions": conditions}).size())
