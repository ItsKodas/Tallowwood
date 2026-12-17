extends "roof.gd"
# Store screenshots for Steam, 1920x1080: a busy plot through the day, the map, build mode, the wild bush and night.
const O := Vector2i(22, 0)
func piece(what, at): Session.world.change({"do": "piece", "at": at, "piece": {"what": what, "drew": "Koda", "built": "Koda"}})
func c(x, y): return Vector2i(x, y) + O
func refresh():
	main._houses.show_all(Session.state)
	if "_builds" in main: main._builds.show_all(Session.state.builds)
	main.folks.ground_changed()
func hour(h):
	Session.state.hour = float(h); main._sky.clear(); await secs(1.5)
func go(t):
	await begin(t, Vector2i(1920, 1080)); main.around.port = 24873; await fresh(31); clear(Rect2i(Vector2i(6, 0) + O, Vector2i(34, 20)))
	main._music_button.modulate = Color(1, 1, 1, 0)
	main._guide.modulate = Color(1, 1, 1, 0)
	await mouse(Vector2(1500, 140))
	# The hut, with a roof: floor 25..28 by 5..7, door on the road side.
	lay([Rect2i(c(25, 5), Vector2i(4, 3))], Edges.between(c(26, 4), c(26, 5)), [Edges.between(c(25, 7), c(25, 8)), Edges.between(c(28, 6), c(29, 6))])
	piece("serving_window", Edges.between(c(27, 4), c(27, 5)))
	for cell in Plot.cells(Rect2i(c(25, 5), Vector2i(4, 3))): Session.state.roofs.set(cell, {"what": "gable", "of": "planks", "turn": 0, "by": "Koda"})
	put("counter", c(27, 5), 0)
	put("fridge", c(25, 7), 2)
	for p in [c(26, 4), c(26, 3), c(26, 2), c(26, 1), c(26, 0), c(25, 0), c(24, 0), c(27, 0), c(28, 0)]: put("gravel_path", p)
	put("sign", c(21, 0))
	put("crate", c(30, 6)); put("wood_rack", c(30, 8), 1)
	put("workbench", c(33, 4), 0)
	put("campfire", c(19, 7))
	put("bbq", c(17, 3))
	for one in [Plot.anywhere("bench", Vector2(c(19, 9)) + Vector2(0.6, 0.2), 30), Plot.anywhere("picnic_table", Vector2(c(15, 6)), -20)]:
		var id = Session.state.next_id
		Session.world.change({"do": "build", "id": id, "build": one.merged({"left": 0})})
	for x in 5: for y in 3:
		Session.world.change({"do": "soil", "cell": c(9 + x, 12 + y), "soil": Garden.plant("radishes", 3) if x < 3 else Garden.BARE})
	# A second room planned beside the hut.
	var e = Edges.of_cell(c(31, 11)); var f = Edges.of_cell(c(34, 14))
	for k in ["timber_floor", "timber_wall"]:
		Session.world.change({"do": "plans", "what": k, "by": "Koda", "list": Pieces.laid(k, e, f, true)})
	Session.world.arrive("Jo", Looks.clean({"name": "Jo", "color": "blue"})); Session.world.stand("Jo", Vector2(c(30, 10)) + Vector2(0.5, 0.5))
	Session.world.arrive("Sam", Looks.clean({"name": "Sam", "color": "green", "gender": "female"})); Session.world.stand("Sam", Vector2(c(14, 11)) + Vector2(0.5, 0.5))
	main.folks.spot = Vector2(c(23, 3)) + Vector2(0.5, 0.5); Session.world.stand(Session.me, main.folks.spot)
	for i in 30:
		Session.player_moved.emit("Jo", {"position": Vector2(c(30, 10)) + Vector2(0.5, 0.5), "facing": 0.6, "held": "axe", "work": ""})
		Session.player_moved.emit("Sam", {"position": Vector2(c(14, 11)) + Vector2(0.5, 0.5), "facing": 2.0, "held": "hoe", "work": ""})
		await wait(1)
	refresh()
	await hour(15.5); await secs(6.0); await snap("steam_shot_1_afternoon")
	await hour(18.2); await secs(8.0); await snap("steam_shot_2_dusk")
	await hour(15.5)
	await key(KEY_M); await secs(0.8)
	var hut = main.map.to_window(Vector2(c(26, 8))) / Brush.screen_scale()
	for i in 2:
		await mouse(hut, MOUSE_BUTTON_WHEEL_UP, true); await mouse(hut, MOUSE_BUTTON_WHEEL_UP, false); await secs(0.3)
	await mouse(Vector2(1500, 140)); await secs(0.5); await snap("steam_shot_3_map"); await key(KEY_M); await secs(0.4)
	await key(KEY_B); await secs(1.0); await snap("steam_shot_4_build")
	await key(KEY_V); await secs(2.5); await snap("steam_shot_5_build_above")
	await key(KEY_V); await secs(2.0); await key(KEY_B); await secs(0.8)
	await hour(21.0); main.folks.spot = Vector2(c(21, 4)) + Vector2(0.5, 0.5); await secs(2.0); await snap("steam_shot_6_night")
	# The wild bush, first thing in the morning.
	main.folks.spot = Vector2(c(30, 26)) + Vector2(0.5, 0.5); Session.world.stand(Session.me, main.folks.spot)
	await hour(8.0); await secs(3.0); await snap("steam_shot_7_bush")
	await done()
