extends SceneTree

# A check against the real Steam, which tests never touch. Run it with Steam open:
#   godot --headless --path . -s tools/steam_check.gd
# It says PASS or FAIL for each thing, then quits. It changes what Steam shows you doing for a moment, then clears it.

const BIG_BYTES := 1200000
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
	await _pair(api, app)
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


# Two routes on a pair of connections inside this PC, through Steam's own code: a welcome-sized message in parts, and a
# latest-only one.
func _pair(api: Object, app: SteamApp) -> void:
	if not api.has_method("createSocketPair"):
		_say(false, "the add-on has createSocketPair")
		return
	var pair: Dictionary = api.createSocketPair(false, app.my_id(), app.my_id())
	_say(pair.get("success", false), "a pair of connections")
	if not pair.get("success", false):
		return
	var one := _route_on(app, pair.connection1)
	var two := _route_on(app, pair.connection2)
	var big := PackedByteArray()
	big.resize(BIG_BYTES)
	for i in BIG_BYTES:
		big[i] = randi() % 256
	var places := Messages.pack("places", {"places": PackedFloat32Array([1.0, 2.0, 3.0, 4.0])})
	one.send(pair.connection1, big, false)
	one.send(pair.connection1, places, true)
	one.flush()
	var got := []
	var started := Time.get_ticks_msec()
	while got.size() < 2 and Time.get_ticks_msec() - started < WAIT_MSEC:
		await process_frame
		for event in two.poll():
			if event[0] == "arrived":
				got.append(event[2])
	_say(got.has(big), "%d bytes arrived whole, in %d ms" % [BIG_BYTES, Time.get_ticks_msec() - started])
	_say(got.has(places), "a places message arrived")
	one.close()
	two.close()


func _route_on(app: SteamApp, conn: int) -> SteamRoute:
	var out := SteamRoute.new()
	out._app = app
	out._conns[conn] = {"id": app.my_id(), "is_open": true, "joined": PackedByteArray()}
	return out


func _say(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
	print("%s %s" % ["PASS" if ok else "FAIL", what])
