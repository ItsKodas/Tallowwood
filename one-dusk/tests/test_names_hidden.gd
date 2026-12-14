# On evening 1 the game never says who did what, whatever people get up to.

# Where a name says who's who and not who did what: whose hands something is in, and who has heard the radio.
const WHO_IS_WHO := ["players", "where", "heard_by"]
const CREW := {"Bartholomew": "cook+yard_boss", "Clementine": "grower", "Wilhelmina": "fire+builder"}


func names_in(value: Variant, path := "") -> Array:
	var found := []
	if value is Dictionary:
		for key in value:
			if not key is String or not key in WHO_IS_WHO:
				found.append_array(names_in(key, path + "/key"))
				found.append_array(names_in(value[key], "%s/%s" % [path, key]))
	elif value is Array:
		for item in value:
			found.append_array(names_in(item, path + "/*"))
	elif CREW.keys().any(func(player): return str(value).contains(player)):
		found.append(path)
	return found

func test_the_search_finds_names(t):
	t.eq(names_in({"players": {"Clementine": 1}, "tonight": {"plates": [{"parts_by": ["Clementine"], "says": "Ta, Wilhelmina."}]}}),
		["/tonight/plates/*/parts_by/*", "/tonight/plates/*/says"], "in lists and in sentences")

func play(t, world: World, looks: int, seen: Dictionary) -> void:
	var bots := {}
	for player in CREW:
		bots[player] = Bot.new()
	for look in looks:
		var view := world.view_for_players()
		for path in names_in(view):
			seen.names["view " + path] = true
		for e in world.take_events():
			if str(e).contains("parts_by") or e.has("by"):
				seen.credited += 1
			for path in names_in(world.event_for_players(e)):
				seen.names["event %s %s" % [e.type, path]] = true
		seen.plates = maxi(seen.plates, view.last_night.get("plates", []).size())
		if world.state.over:
			return
		for player in CREW:
			bots[player].act(view, player, CREW[player], func(action, args): return world.request(player, action, args))
		world.tick(0.5)

func test_no_credit_is_shown(t):
	var seen := {"names": {}, "credited": 0, "plates": 0}
	play(t, World.start_practice(CREW), 700, seen)
	var world := World.start(1, CREW)
	play(t, world, 4000, seen)
	t.eq([world.state.day, world.state.over], [4, true], "three days")
	world.add_a_day()
	play(t, world, 2000, seen)
	t.eq([world.state.day, world.state.over], [5, true], "and the extra one")
	t.eq(seen.names.keys(), [], "names shown")
	t.ok(seen.credited > 10 and seen.plates > 3, "there was plenty to hide: %d events, %d receipts in a pause" % [seen.credited, seen.plates])
