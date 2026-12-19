extends SceneTree

# A check against the real Steam, which tests never touch. Run it with Steam open:
#   godot --headless --path . -s tools/steam_check.gd
# It says PASS or FAIL for each thing, then quits. It changes what Steam shows you doing for a moment, then clears it.

# Random, so it doesn't squeeze: well past one Steam message (512 KB), and under a welcome's most (1 MB).
const BIG_BYTES := 900000
const WAIT_MSEC := 15000

var _failed := 0


func _initialize() -> void:
	_check.call_deferred()


func _check() -> void:
	if not Engine.has_singleton("Steam"):
		_say(false, "the GodotSteam add-on loads")
		quit(1)
		return
	var api: Object = Engine.get_singleton("Steam")
	var app := SteamApp.new()
	root.add_child(app)
	_say(app.start(api), "Steam starts, as app %d" % SteamApp.APP_ID)
	if not app.is_on():
		quit(1)
		return
	_say(app.my_id() > 0, "it knows who I am")
	_presence(api)
	await _join(api, app)
	api.clearRichPresence()
	app.queue_free()
	print("%s: %d failed" % ["PASS" if _failed == 0 else "FAIL", _failed])
	quit(0 if _failed == 0 else 1)


# Steam won't read my own presence back to me, so this checks Steam took every key, for each state.
func _presence(api: Object) -> void:
	var states := {
		"title": {"where": DiscordWire.TITLE},
		"solo": {"where": DiscordWire.SOLO, "day": 3},
		"friends": {"where": DiscordWire.FRIENDS, "day": 3, "here": 2, "party": "0123456789abcdef", "steam_host": "76561198000000001"},
	}
	for state in states:
		var presence := SteamWire.presence_for(states[state])
		var took := presence.keys().all(func(key): return api.setRichPresence(key, presence[key]))
		_say(took, "presence for %s: %s" % [state, presence])


# The way a friend comes in, through Steam's own code: a host's Link lets Steam in, and another joins it. Steam lets an
# account join itself, inside this PC, so it's the same as a friend's but for the relays. Then a welcome-sized message
# in parts, and a latest-only one.
func _join(api: Object, app: SteamApp) -> void:
	var joining_app := SteamApp.new()
	root.add_child(joining_app)
	joining_app.start(api)
	var host := Link.new()
	var friend := Link.new()
	var heard := {"host": [], "friend": []}
	host.opened.connect(func(peer): heard.host.append(["opened", peer]))
	friend.opened.connect(func(peer): heard.friend.append(["opened", peer]))
	host.arrived.connect(func(peer, kind, body): heard.host.append([kind, body]))
	friend.arrived.connect(func(peer, kind, body): heard.friend.append([kind, body]))
	host.closed.connect(func(peer, on_purpose): heard.host.append(["closed", peer, on_purpose]))
	friend.closed.connect(func(peer, on_purpose): heard.friend.append(["closed", peer, on_purpose]))
	_say(host.host_steam(app) == OK, "the host listens")
	_say(friend.join_steam(joining_app, app.my_id()) == OK, "a friend asks to join")
	await _until(func(): return heard.host.has(["opened", 2]) and heard.friend.has(["opened", Link.HOST]), [host, friend])
	_say(heard.host.has(["opened", 2]) and heard.friend.has(["opened", Link.HOST]), "Steam let them in: %s" % [heard])
	_say(host.steam_id_of(2) == app.my_id(), "the host knows who it is: %d" % host.steam_id_of(2))
	var land := PackedByteArray()
	land.resize(BIG_BYTES)
	for i in BIG_BYTES:
		land[i] = randi() % 256
	var welcome := {"player": "Sam", "position": Vector2.ZERO, "facing": 0.0, "state": {"bytes": land}, "party": "", "steam_host": "", "is_new": false}
	var started := Time.get_ticks_msec()
	host.send([2], "welcome", welcome)
	host.send([2], "places", {"places": PackedFloat32Array([1.0, 2.0, 3.0, 4.0])})
	var arrived := func(kind): return heard.friend.filter(func(line): return line[0] == kind)
	await _until(func(): return not arrived.call("welcome").is_empty() and not arrived.call("places").is_empty(), [host, friend])
	var welcomes: Array = arrived.call("welcome")
	_say(welcomes.size() == 1 and welcomes[0][1].state.bytes == land, "a %d-byte welcome arrived whole, in %d ms" % [Messages.pack("welcome", welcome).size(), Time.get_ticks_msec() - started])
	_say(not arrived.call("places").is_empty(), "a places message arrived")
	_say(arrived.call("closed").is_empty() and heard.host.filter(func(line): return line[0] == "closed").is_empty(), "nobody was let go")
	friend.close()
	host.close()
	joining_app.queue_free()


func _until(done: Callable, links: Array) -> void:
	var started := Time.get_ticks_msec()
	while not done.call() and Time.get_ticks_msec() - started < WAIT_MSEC:
		await process_frame
		for link in links:
			link.step(0.016)


func _say(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
	print("%s %s" % ["PASS" if ok else "FAIL", what])
