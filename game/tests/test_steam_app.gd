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
