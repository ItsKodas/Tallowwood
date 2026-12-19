extends RefCounted

# Demo for the hands-on prep: hosts a game in its own folder (user://prep_demo/), names the place, starts the day, and puts
# a prep table, two fridges, a crate of fruit and a hotbar of produce beside you. With "watch" it makes every dish itself
# and takes pictures; without, it's yours to play.

const SHOTS := "C:/Users/koda/AppData/Local/Temp/claude/s/528400524746/scratchpad/shots/"
var watch := false
# Watch it work with clicks alone, no drags.
var clicks := false
var _shouted := false
var main: Main
var tree: SceneTree
var root: Window


func _shot(name: String) -> void:
	await tree.process_frame
	await tree.process_frame
	root.get_texture().get_image().save_png(SHOTS + name + ".png")


func _wait(seconds: float) -> void:
	await tree.create_timer(seconds).timeout


func _frames(many: int) -> void:
	for i in many:
		await tree.process_frame


func run(on: SceneTree, watches: bool) -> void:
	tree = on
	root = on.root
	watch = watches
	Session.folder = "user://prep_demo/"
	DirAccess.make_dir_recursive_absolute(Session.folder)
	main = load("res://view/main.tscn").instantiate()
	main.reads_command_line = false
	main.uses_router = false
	main.uses_discord = false
	main.settings_path = "user://prep_demo/view.cfg"
	root.add_child(main)
	await _frames(5)
	main.around.arrives = false
	main.around.host(Looks.clean({"name": "Koda"}), {}, false)
	await _frames(10)
	var land: Homestead = Session.world
	land.state.place_name = "Fair Enough"
	land.request(Session.me, "start_day", {})
	var at: Vector2 = land.spot_of(Session.me)
	var cell := Vector2i(at.floor())
	for wild in land.state.wild.keys():
		if Vector2(wild).distance_to(at) < 6.0:
			land.change({"do": "wild", "cell": wild, "what": ""})
	var table := _put(land, "prep_table", cell + Vector2i(1, -1))
	_put(land, "fridge", cell + Vector2i(2, -1))
	_put(land, "fridge", cell + Vector2i(3, -1))
	# A little in the hotbar, and the rest in crates beside the table, which the strip counts too.
	var bar := Bag.empty(Things.BAR)
	for item in ["lettuces", "tomatoes", "radishes", "loaves", "wraps", "pumpkins"]:
		Bag.put(bar, item, Things.STACK)
	land.set_person(Session.me, {"bar": bar})
	var stock := [["lettuces", "lettuces", "tomatoes", "tomatoes"], ["radishes", "loaves", "wraps", "pumpkins"],
			["strawberries", "strawberries", "strawberries", "pineapples"]]
	for i in stock.size():
		var crate := _put(land, "crate", cell + [Vector2i(0, -2), Vector2i(-1, -2), Vector2i(-1, -1)][i])
		land.set_build(crate, {"slots": stock[i].map(func(item): return {"item": item, "count": Things.STACK})})
	await _frames(20)
	if not watch:
		print("PREP DEMO READY: walk up to the prep table and press F")
		return
	main.open_build(table)
	await _shot("0-open")
	for dish in ["garden_salad", "salad_sandwich", "pumpkin_wrap", "fruit_cup"]:
		var strip: PrepStrip = main.panel
		if strip.steps != null:
			strip.stop()
			await _frames(3)
		strip.pick(dish)
		await _frames(3)
		var board := strip.board
		var steps := board.steps
		if CookTrial.is_on():
			board.measure_food()
		for i in steps.foods.size():
			for j in PrepSteps.CUTS:
				# On each food's marks (the cook trial), with a few off on purpose on the first dish.
				var spot := Vector2(steps.marks_of(i)[j], 0.5)
				if dish == Dishes.ALL[0] and j == 1:
					spot.x += (steps.marks_of(i)[1] - steps.marks_of(i)[0]) * (0.4 if i == 0 else -0.8)
				board.feed_drag(spot)
				if i == steps.foods.size() - 1 and j == 1:
					# The knife back up, over the mark it's about to cut.
					await _wait(PrepBoard.KNIFE_DOWN + 0.05)
					await _shot("%s-1-chop" % dish)
				board.feed_press(spot)
				board.feed_release(spot)
				if i == steps.foods.size() - 1 and j == 1:
					await _frames(4)
					await _shot("%s-1-rated" % dish)
				if strip.cook != null and strip.cook._shout > 0.0 and not _shouted:
					_shouted = true
					await _frames(2)
					await _shot("%s-1-level-up" % dish)
				await _frames(4)
		for k in steps.plates:
			var needs: Array = PrepSteps.NEEDS[dish]
			if clicks and k == 0 and dish == "salad_sandwich":
				# The filling first: the bowl won't take it, and its pile shakes.
				var tomato := Vector2(steps.food_x(steps.foods.find("tomatoes")), 0.5)
				board.feed_press(tomato)
				board.feed_release(tomato)
				await _frames(2)
				await _shot("%s-2-refused" % dish)
			for n in needs.size():
				var from := Vector2(steps.food_x(steps.foods.find(needs[n])), 0.5)
				if clicks:
					board.feed_drag(from)
					board.feed_press(from)
					board.feed_release(from)
					if k == 0 and n == 0:
						# Mid-hop into the bowl.
						await _wait(PrepBoard.GLIDE * 0.4)
						await _shot("%s-2-hop" % dish)
					await _wait(PrepBoard.GLIDE + PrepBoard.LAND + 0.05)
					if k == 0 and n == needs.size() - 2:
						await _shot("%s-2-together" % dish)
					continue
				board.feed_press(from)
				for f in 6:
					board.feed_drag(from.lerp(PrepSteps.BOWL, (f + 1) / 6.0))
					await _frames(1)
				if k == 0 and n == needs.size() - 1:
					await _shot("%s-2-carry" % dish)
				board.feed_release(PrepSteps.BOWL)
				await _frames(3)
				if k == 0 and n == needs.size() - 2:
					await _shot("%s-2-together" % dish)
			if dish == "pumpkin_wrap" and clicks:
				for f in PrepSteps.ROLL_CLICKS:
					board.feed_press(PrepSteps.BOWL)
					board.feed_release(PrepSteps.BOWL)
					if k == 0:
						# Each roll once it's caught up, and the last one just before the bag goes on.
						await _wait(0.4 if f < PrepSteps.ROLL_CLICKS - 1 else PrepBoard.ROLL_TIME / PrepSteps.ROLL_CLICKS * 0.8)
						await _shot("%s-2-roll-%d" % [dish, f + 1])
					await _wait(0.3)
			elif dish == "pumpkin_wrap":
				var left := PrepSteps.BOWL - Vector2(PrepSteps.ROLL_SPAN * 0.5, 0.0)
				board.feed_press(left)
				for f in 8:
					board.feed_drag(left + Vector2(PrepSteps.ROLL_SPAN * (f + 1) / 8.0, 0.0))
					if k == 0 and f == 4:
						await _shot("%s-2-roll" % dish)
					await _frames(1)
				board.feed_release(left + Vector2(PrepSteps.ROLL_SPAN, 0.0))
			if clicks:
				if k == steps.plates - 2:
					await _shot("%s-3-stack" % dish)
				board.feed_press(PrepSteps.BOWL)
				board.feed_release(PrepSteps.BOWL)
				if k == 0 or k == steps.plates - 1:
					await _wait(PrepBoard.GLIDE * 0.5)
					await _shot("%s-3-hop%s" % [dish, "-last" if k > 0 else ""])
				await _wait(PrepBoard.GLIDE + PrepBoard.LAND + 0.05)
				continue
			board.feed_press(PrepSteps.BOWL)
			for f in 6:
				board.feed_drag(PrepSteps.BOWL.lerp(Vector2(0.92, 0.5), (f + 1) / 6.0))
				await _frames(1)
			if k == steps.plates - 2:
				await _shot("%s-3-stack" % dish)
			board.feed_release(Vector2(0.92, 0.5))
			await _frames(3)
		await _wait(0.1)
		await _shot("%s-4-done" % dish)
		for f in 100:
			if not strip.flights.is_empty():
				break
			await _wait(0.1)
		await _wait(0.2)
		await _shot("%s-5-flying" % dish)
		await _wait(0.6)
		await _shot("%s-6-in" % dish)
		await _wait(1.5)
	print("TRY-OUT DONE fps=", Engine.get_frames_per_second(), " fridge=", Session.state.builds.values().filter(func(b): return b.what == "fridge").map(func(b): return b.get("slots")))
	tree.quit()


func _put(land: Homestead, what: String, cell: Vector2i) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": what, "cell": cell, "turn": 0, "left": 0, "by": Session.me}})
	if Things.BUILDS[what].has("slots"):
		land.set_build(id, {"slots": Bag.empty(Things.BUILDS[what].slots)})
	return id
