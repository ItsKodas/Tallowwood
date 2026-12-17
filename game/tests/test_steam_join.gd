extends "res://tests/helper.gd"

# Steam: what the game tells it, and Join from it.

const FAKE := preload("res://tests/fake_steam.gd")


const PARTY := "0123456789abcdef"


func _connect(host := 765) -> String:
	return SteamWire.connect_for(str(host), PARTY)


func _steam(main: Main) -> Array:
	var api := FAKE.new()
	var app := SteamApp.new()
	app.start(api)
	main.steam = app
	main.add_child(app)
	return [app, api]

func _begin(tree: SceneTree) -> Array:
	var land := Homestead.start(7)
	land.arrive(SAM, Looks.clean({"name": SAM}))
	land.stand(SAM, Plot.START)
	for id in land.state.builds.keys():
		land.change({"do": "build", "id": id, "build": null})
	land.state.wanted.clear()
	for cell in land.state.wild.keys():
		if Vector2(cell).distance_to(Plot.START) < 8.0:
			land.change({"do": "wild", "cell": cell, "what": ""})
	land.set_person(SAM, {"bar": [{"item": "wood", "count": 12}, {"item": "stone", "count": 4}] + Bag.empty(Things.BAR - 2), "pack": [{"item": "gravel", "count": 3}, {"item": "day_pack", "count": 1}] + Bag.empty(6)})
	land.take_changes()
	var was := [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = SAM
	Session.world = land
	var main: Main = load("res://view/main.tscn").instantiate()
	main.reads_command_line = false
	main.uses_router = false
	main.uses_discord = false
	main.uses_steam = false
	main.moves_mouse = false
	main.settings_path = "user://test_view.cfg"
	await tree.process_frame
	tree.root.add_child(main)
	main.around.arrives = false
	main._on_joined(Plot.START, 0.0)
	main.get_window().size = Vector2i(1280, 720)
	await tree.process_frame
	await tree.process_frame
	return [land, main, was]


func _end(tree: SceneTree, main: Main, was: Array) -> void:
	main.close_panel()
	main.queue_free()
	await tree.process_frame
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]


func _tell(land: Homestead) -> void:
	for change in land.take_changes():
		Session.changed.emit(change)




func test_the_game_tells_steam_what_im_doing(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var main: Main = started[1]
	var api = _steam(main)[1]
	await tree.create_timer(Around.DISCORD_SECONDS * 1.5).timeout
	var shown := {}
	for call in api.calls_to("setRichPresence"):
		shown[call[1]] = call[2]
	t.eq([shown.get("steam_display"), shown.get("connect")], ["#Solo", ""], "playing alone, nobody can join")
	var now := main.around.steam_now()
	var discord := main.around.discord_now()
	t.eq(now.steam_host, Session.steam_host())
	now.erase("steam_host")
	t.eq(now, discord, "the same states as Discord")
	await _end(tree, main, started[2])
