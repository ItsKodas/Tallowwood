extends "res://tests/build_main.gd"

# The job sheet on its clipboard, top right in build mode: my character's jobs in the order it'll do them.


func make_sheet() -> JobSheet:
	var sheet := JobSheet.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(sheet)
	return sheet


# The longest name any job can have, and the longest few words for why one waits.
func longest_name() -> String:
	var names := []
	for kind in Things.BUILDS.values() + Things.PIECES.values():
		names.append(JobSheet.TAKE_DOWN % kind.name)
	return _widest(names)


func longest_words() -> String:
	var words: Array = Jobs._SHORT.values() + [Jobs.WALKING, Jobs.BUILDING]
	for item in Things.ITEMS:
		words.append(Jobs.short_words(Jobs.FAR_STORAGE % Things.ITEMS[item].name))
		words.append(Jobs.short_words("Needs 99 more %s." % Things.ITEMS[item].name.to_lower()))
	return _widest(words)


func _widest(texts: Array) -> String:
	var best := ""
	for text: String in texts:
		if Brush.words_size(text, -1.0, JobSheet.WORDS).x > Brush.words_size(best, -1.0, JobSheet.WORDS).x:
			best = text
	return best


# Every other job waits for a different reason, so no two lines stack.
func apart(jobs: Jobs) -> void:
	for i in jobs.list.size():
		jobs.list[i].why = Homestead.SOMEONE_THERE if i % 2 == 0 else Homestead.CARRIED


# A list of jobs taking down the build with the longest name, each waiting for the longest reason.
func long_list(many: int) -> Array:
	var state := {"plans": {}, "builds": {}, "wanted": {}, "people": {}}
	var jobs := Jobs.new()
	var name := longest_name()
	var what := ""
	for kind in Things.BUILDS:
		if JobSheet.TAKE_DOWN % Things.BUILDS[kind].name == name:
			what = kind
	for kind in Things.PIECES:
		if JobSheet.TAKE_DOWN % Things.PIECES[kind].name == name:
			what = kind
	var batch := []
	for i in many:
		if Things.BUILDS.has(what):
			batch.append({"kind": Jobs.TAKE_DOWN, "place": {"what": what, "cell": Vector2i(i, 0), "turn": 0}})
		else:
			batch.append({"kind": Jobs.TAKE_PIECE, "place": {"what": what, "at": Edges.between(Vector2i(i, 0), Vector2i(i, 1))}})
	jobs.add_batch(state, batch, Vector2.ZERO)
	return [jobs, state]


# Review Focus 3. Six lines of the longest names and words fit on the sheet, and the sheet fits top right at every UI size,
# clear of the tray.
func test_sheet_fits(t):
	var tree: SceneTree = Engine.get_main_loop()
	var window := tree.root
	var was := [window.content_scale_mode, window.content_scale_factor, window.size]
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	window.size = Vector2i(UiSize.LEAST_ROOM)
	var made := long_list(9)
	var jobs: Jobs = made[0]
	var words := longest_words()
	apart(jobs)
	for steps in range(-4, 9):
		var scale := UiSize.pixels(UiSize.LEAST_ROOM, steps)
		window.content_scale_factor = scale
		var room := UiSize.LEAST_ROOM / scale
		var sheet := make_sheet()
		var doing := {}
		for job in jobs.list:
			doing[job.serial] = words
		sheet.show_jobs(jobs, made[1], Jobs.COUNTDOWN % 30, doing)
		await tree.process_frame
		await tree.process_frame
		var rect := sheet.get_global_rect()
		t.eq(sheet.lines().size(), JobSheet.SHOWN, "")
		t.ok(sheet.words_fit(), "every line fits on the sheet at %s" % scale)
		t.ok(rect.end.x <= room.x - Hud.MARGIN + 0.5 and rect.position.y >= Hud.MARGIN - 0.5, "top right at %s: %s in %s" % [scale, rect, room])
		t.ok(rect.position.x >= room.x * 0.45, "no wider than half the screen at %s: %s" % [scale, rect])
		t.ok(rect.end.y <= room.y * 0.6 - Hud.MARGIN, "clear of the tray at %s: %s" % [scale, rect])
		sheet.free()
	window.content_scale_mode = was[0]
	window.content_scale_factor = was[1]
	window.size = was[2]
	await tree.process_frame


func test_sheet_shows_six_then_more(t):
	var made := long_list(9)
	apart(made[0])
	var sheet := make_sheet()
	sheet.show_jobs(made[0], made[1], "")
	t.eq(sheet.title(), "Your jobs (9)", "")
	t.eq(sheet.lines().size(), 6, "")
	t.eq(sheet.more(), "and 3 more", "")
	var six: Jobs = long_list(6)[0]
	apart(six)
	sheet.show_jobs(six, made[1], "")
	t.eq(sheet.more(), "", "nothing more when it all shows")
	sheet.free()


func test_sheet_matches_the_order(t):
	begin_land()
	draw_floor(Vector2i(14, 8))
	draw_floor(Vector2i(10, 8))
	var jobs := Jobs.new()
	jobs.add_batch(land.state, land.state.plans.keys().map(func(at): return {"kind": Jobs.PIECE, "place": {"at": at}}), Vector2(15.5, 8.5))
	jobs.list[1].why = Homestead.SOMEONE_THERE
	var sheet := make_sheet()
	sheet.show_jobs(jobs, land.state, "", {jobs.list[0].serial: Jobs.WALKING})
	var lines := sheet.lines()
	t.eq(lines[0].name, "Timber floor", "")
	t.eq(lines[0].words, Jobs.WALKING, "the job being walked to is first")
	t.eq(lines[1].words, Jobs.short_words(Homestead.SOMEONE_THERE), "")
	t.eq(lines[1].why, Homestead.SOMEONE_THERE, "the whole reason, for pointing at it")
	sheet.show_jobs(jobs, land.state, Jobs.STOPPED)
	t.eq(sheet.top_line(), Jobs.STOPPED, "under the title")
	sheet.free()


func test_clicking_a_line_drops_it(t):
	var made := long_list(3)
	apart(made[0])
	var sheet := make_sheet()
	var dropped := []
	sheet.dropped.connect(func(from, many): dropped.append([from, many]))
	sheet.show_jobs(made[0], made[1], "")
	await frames()
	var middle: Vector2 = sheet.line_rect(1).get_center()
	t.eq(sheet.line_at(middle), 1, "")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = middle
	sheet._gui_input(click)
	t.eq(dropped, [[1, 1]], "")
	t.ok(sheet.covers(sheet.get_global_rect().get_center()), "")
	sheet.free()


func begin_land() -> void:
	land = Homestead.start(7)
	land.arrive(SAM, Looks.clean({"name": SAM}))
	for cell in land.state.wild.keys():
		land.change({"do": "wild", "cell": cell, "what": ""})
	land.take_changes()


func draw_floor(cell: Vector2i) -> void:
	land.stand(SAM, Vector2(cell) + Vector2(0.5, 2.5))
	var why := land.request(SAM, "plan", {"what": "timber_floor", "from": Edges.of_cell(cell), "to": Edges.of_cell(cell), "is_area": false})
	assert(why == "", why)


# The same job, one after another, is one line with how many there are.
func test_the_same_jobs_stack(t):
	var made := long_list(14)
	var jobs: Jobs = made[0]
	var sheet := make_sheet()
	sheet.show_jobs(jobs, made[1], "")
	t.eq(sheet.title(), "Your jobs (14)", "every job counted")
	t.eq(sheet.lines().size(), 1, "one line")
	t.eq(sheet.lines()[0].count, 14, "")
	t.ok(sheet._name_shown(sheet.lines()[0]).ends_with(" x14"), "the count shows, even with a long name: %s" % sheet._name_shown(sheet.lines()[0]))
	t.ok(sheet.words_fit(), "")
	# The one being done is on its own line; the rest stack after it.
	sheet.show_jobs(jobs, made[1], "", {jobs.list[0].serial: Jobs.WALKING})
	t.eq(sheet.lines().map(func(line): return [line.count, line.words]), [[1, Jobs.WALKING], [13, ""]], "")
	# A stack waiting for something else is its own line.
	for i in range(5, 14):
		jobs.list[i].why = Homestead.SOMEONE_THERE
	sheet.show_jobs(jobs, made[1], "", {jobs.list[0].serial: Jobs.WALKING})
	t.eq(sheet.lines().map(func(line): return line.count), [1, 4, 9], "")
	t.eq(sheet.more(), "", "")
	sheet.free()


func test_more_counts_jobs_not_lines(t):
	var made := long_list(20)
	var jobs: Jobs = made[0]
	for i in 7:
		jobs.list[i].why = Homestead.SOMEONE_THERE if i % 2 == 0 else Homestead.CARRIED
	var sheet := make_sheet()
	sheet.show_jobs(jobs, made[1], "")
	t.eq(sheet.lines().map(func(line): return line.count), [1, 1, 1, 1, 1, 1], "")
	t.eq(sheet.more(), "and 14 more", "")
	sheet.free()


func test_clicking_a_stack_drops_all_of_it(t):
	var made := long_list(5)
	var jobs: Jobs = made[0]
	var sheet := make_sheet()
	var dropped := []
	sheet.dropped.connect(func(from, many): dropped.append([from, many]))
	sheet.show_jobs(jobs, made[1], "", {jobs.list[0].serial: Jobs.WALKING})
	await frames()
	var middle: Vector2 = sheet.line_rect(1).get_center()
	t.eq(sheet._get_tooltip(middle), JobSheet.CLICK_ALL % 4, "")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = middle
	sheet._gui_input(click)
	t.eq(dropped, [[1, 4]], "the four after the one being walked to")
	sheet.free()


# At the bottom, everything the list still needs, and what I have of each.
func test_the_sheet_totals_what_it_needs(t):
	begin_land()
	for x in 3:
		draw_floor(Vector2i(14 + x, 8))
	var jobs := Jobs.new()
	var batch: Array = land.state.plans.keys().map(func(at): return {"kind": Jobs.PIECE, "place": {"at": at}})
	batch.append({"kind": Jobs.WANT, "place": {"what": "fridge", "cell": Vector2i(14, 12), "turn": 0}})
	batch.append({"kind": Jobs.TAKE_DOWN, "place": {"what": "crate", "cell": Vector2i(20, 12), "turn": 0}})
	jobs.add_batch(land.state, batch, Vector2(15.5, 8.5))
	var floor_planks: int = Things.PIECES.timber_floor.cost.planks * 3
	var has := {"planks": 5}
	var sheet := make_sheet()
	sheet.show_jobs(jobs, land.state, "", {}, func(item): return has.get(item, 0))
	t.eq(sheet.needs(), [
		{"item": "planks", "text": "5/%d" % (floor_planks + 8), "is_short": true},
		{"item": "glass", "text": "0/1", "is_short": true}], "taking down needs nothing")
	has = {"planks": 99, "glass": 1}
	sheet.show_jobs(jobs, land.state, "", {}, func(item): return has.get(item, 0))
	t.eq(sheet.needs().map(func(need): return need.is_short), [false, false], "enough of both")
	await frames()
	t.ok(sheet.words_fit(), "")
	sheet.free()


# A planned move's line: what it's called, one thing or how many.
func test_a_planned_move_is_named(t):
	begin_land()
	var crate: int = land.state.next_id
	land.change({"do": "build", "id": crate, "build": {"what": "crate", "cell": Vector2i(14, 8), "turn": 0, "left": 0, "by": SAM}})
	land.stand(SAM, Vector2(15.5, 10.5))
	var id: int = land.state.next_id
	t.eq(land.request(SAM, "plan_move", {"ids": [crate], "ats": [], "off": Vector2i(0, 3)}), "", "")
	t.eq(JobSheet.name_of(land.state, {"kind": Jobs.SHIFT, "place": {"move": id}}), "Move Crate", "")
	land.state.moves[id].of = Shifts.name_of(land.state, {"ids": [1, 2], "ats": [Vector2i.ZERO]})
	t.eq(JobSheet.name_of(land.state, {"kind": Jobs.SHIFT, "place": {"move": id}}), "Move 3 things", "")
