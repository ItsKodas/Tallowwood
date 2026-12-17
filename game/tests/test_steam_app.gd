extends "res://tests/helper.gd"

# Steam: the one place the game talks to GodotSteam.

const FAKE := preload("res://tests/fake_steam.gd")


func _app(api: Variant) -> SteamApp:
	var app := SteamApp.new()
	app.start(api)
	return app


func test_off_without_steam(t) -> void:
	var app := SteamApp.new()
	t.eq(app.start(null), false, "tests never start the real Steam")
	t.eq(app.is_on(), false)
	t.eq(app.my_id(), 0)
	app.free()


func test_off_when_init_fails(t) -> void:
	var api := FAKE.new()
	api.init_status = 2
	var app := SteamApp.new()
	t.eq(app.start(api), false)
	t.eq([app.is_on(), app.my_id()], [false, 0])
	app.free()


func test_on_with_a_working_steam(t) -> void:
	var api := FAKE.new()
	var app := SteamApp.new()
	t.eq(app.start(api), true)
	t.eq(app.is_on(), true)
	t.eq(app.my_id(), 76561198000000001)
	t.eq(api.calls[0], ["steamInitEx", 5902640, false])
	app.free()


func _presence(day: String) -> Dictionary:
	var out := SteamWire.presence_for({"where": "solo", "day": 1})
	out.day = day
	return out


func test_presence_sends_only_changes(t) -> void:
	var api := FAKE.new()
	var app := _app(api)
	app.show_now(_presence("1"))
	t.eq(api.calls_to("setRichPresence").size(), 6, "everything the first time")
	app.show_now(_presence("1"))
	t.eq(api.calls_to("setRichPresence").size(), 6, "nothing that hasn't changed")
	app.show_now(_presence("2"))
	t.eq(api.calls_to("setRichPresence").slice(6), [["setRichPresence", "day", "2"]])
	app.free()


func test_presence_off_does_nothing(t) -> void:
	var app := SteamApp.new()
	app.show_now(_presence("1"))
	app.invite("x")
	t.eq([app.is_friend(5), app.launch_connect()], [false, ""])
	app.free()


func test_friends(t) -> void:
	var api := FAKE.new()
	api.relations = {766: 3, 767: 0, 768: 1}
	var app := _app(api)
	t.eq([app.is_friend(766), app.is_friend(767), app.is_friend(768)], [true, false, false])
	app.free()


func test_join_request_becomes_join_asked(t) -> void:
	var api := FAKE.new()
	var app := _app(api)
	var heard := []
	app.join_asked.connect(func(connect): heard.append(connect))
	api.join_game_requested.emit(766, "+tallowwood_join 765:0123456789abcdef")
	t.eq(heard, ["+tallowwood_join 765:0123456789abcdef"])
	app.free()


func test_invite_opens_the_dialog(t) -> void:
	var api := FAKE.new()
	var app := _app(api)
	app.invite("x")
	t.eq(api.calls_to("activateGameOverlayInviteDialogConnectString"), [["activateGameOverlayInviteDialogConnectString", "x"]])
	app.free()
