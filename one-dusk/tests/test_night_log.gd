# The evening, written down, and the page the owner reads afterwards.

const CREW := {"Sam": "cook", "Alex": "grower", "Jo": "yard_boss", "Kit": "fire", "Robin": "builder"}
const NO_ANSWER := {"remember": "", "depended_on": "", "what_they_did": "", "nothing_to_do": "no"}

static var FOLDER := "user://test_night_log_%d/" % OS.get_process_id()

var notes: NightLog
var world: World


func _init() -> void:
	clear_folder()

static func clear_folder() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER + file)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		if notes != null:
			notes.close()
		clear_folder()
		DirAccess.remove_absolute(FOLDER)

# Sam is the owner. It's the first moment of day 1's prep.
func begin(crew := CREW) -> void:
	world = World.start(1, crew)
	notes = NightLog.new(FOLDER)
	notes.begin(world.state, "Sam", "0.test")
	for player in crew:
		ask(player, "ready", {"phase": "pause"})

func ask(player: String, action: String, args := {}) -> Dictionary:
	var answer := world.request(player, action, args)
	if answer.ok:
		notes.note_action(player, action, args, world.state)
	return answer

func pass_time(seconds: float) -> void:
	for i in roundi(seconds / 0.5):
		world.tick(0.5)
		notes.watch(world.state)

func finish_day() -> void:
	var day: int = world.state.day
	while world.state.day == day:
		pass_time(0.5)

func next_day() -> void:
	for player in world.state.players:
		if world.state.players[player].connected:
			ask(player, "ready", {"phase": "pause"})

func lines(type := "") -> Array:
	var out := []
	for text in FileAccess.get_file_as_string(notes.path).split("\n", false):
		var line: Dictionary = JSON.parse_string(text)
		if type in ["", line.type]:
			out.append(line)
	return out

func idle_of(player: String) -> float:
	return lines("idle").filter(func(l): return l.player == player).reduce(func(sum, l): return sum + l.seconds, 0.0)

func answer(player: String, named: String, more := {}) -> void:
	notes.note_answers(player, NO_ANSWER.merged({"depended_on": named}, true).merged(more, true), player == "Sam", world.state)

# A whole evening with nothing done in it, ready for the answers.
func three_days(crew := CREW) -> void:
	begin(crew)
	for day in 3:
		finish_day()
		if day < 2:
			next_day()

func page() -> String:
	notes.close()
	return NightLog.report(notes.path)

func has(t, text: String, part: String, note := "") -> void:
	t.ok(text.contains(part), "%s: no \"%s\" in\n%s" % [note, part, text])

func lacks(t, text: String, part: String, note := "") -> void:
	t.ok(not text.contains(part), "%s: \"%s\" is in\n%s" % [note, part, text])


# Writing it down.

func test_every_accepted_action_is_written_as_it_happens(t):
	begin()
	t.ok(notes.path.begins_with(FOLDER + "one_dusk_" + Time.get_date_string_from_system()) and notes.path.ends_with(".jsonl"), notes.path)
	pass_time(12.0)
	ask("Alex", "pick", {"bed": "hill"})
	t.eq(ask("Alex", "pick", {"bed": "hill"}).ok, false, "hands full")
	var did: Array = lines("did").filter(func(l): return l.action == "pick")
	t.eq(did.size(), 1, "once, and it's in the file already")
	t.eq([did[0].player, did[0].with, did[0].day, did[0].phase, did[0].clock], ["Alex", {"bed": "hill"}, 1.0, "prep", 12.0], "who, what and when")
	t.eq(did[0].at.length(), "19:04:33".length(), "and the time on the wall")
	var started: Dictionary = lines("started")[0]
	t.eq([started.evening, started.players, started.owner], [1.0, CREW, "Sam"], "who played")

func test_odd_details_never_break_a_line(t):
	begin()
	ask("Alex", "pick", {"bed": "hill", "label": NAN, "style": INF, "line": "two\nlines \"quoted\""})
	ask("Kit", "lay_fire", {"logs": ["dry_gum", "dry_gum", "dry_gum", "dry_gum"], "label": "\U01F600\" \\ "})
	notes.close()
	var text := FileAccess.get_file_as_string(notes.path).split("\n", false)
	for line in text:
		t.ok(JSON.parse_string(line) is Dictionary, line)
	t.eq(lines("did").filter(func(l): return l.action != "ready").size(), 2, "both there")

func test_idle_time_adds_up(t):
	begin()
	pass_time(20.0)
	ask("Alex", "pick", {"bed": "hill"})
	pass_time(40.0)
	ask("Alex", "put", {"spot": "shelf"})
	pass_time(29.5)
	ask("Alex", "pick", {"bed": "hill"})
	t.near(idle_of("Alex"), 40.0, "only the long gap, and all of it")
	finish_day()
	var length: float = world.state.now
	t.near(idle_of("Alex"), 40.0 + length - 89.5, "and from there to the end of the day")
	t.near(idle_of("Jo"), length, "did nothing all day")
	next_day()
	pass_time(10.0)
	ask("Jo", "answer_radio")
	t.near(idle_of("Jo"), length, "the pause doesn't count, and each day starts again")
	t.near(lines("day")[0].here.Jo, length, "how long they were there")

func test_what_counts_as_idle(t):
	t.eq([0.0, 29.9, 30.0, 31.5].map(NightLog.idle_seconds), [0.0, 0.0, 30.0, 31.5], "half a minute or more, and then all of it")

# Walking isn't an action, and neither is being told no.
func test_wandering_is_idle(t):
	begin()
	for i in 10:
		pass_time(5.0)
		t.eq(ask("Alex", "take", {"crate": -1}).ok, false, "refused")
	pass_time(5.0)
	ask("Alex", "pick", {"bed": "hill"})
	t.near(idle_of("Alex"), 55.0, "the whole time")

func test_dropping_out_is_not_idling(t):
	begin()
	pass_time(40.0)
	world.set_connected("Jo", false)
	notes.watch(world.state)
	pass_time(60.0)
	world.set_connected("Jo", true)
	notes.watch(world.state)
	pass_time(10.0)
	ask("Jo", "answer_radio")
	t.near(idle_of("Jo"), 40.0, "only while there")
	t.eq([lines("left").map(func(l): return l.player), lines("back").map(func(l): return l.player)], [["Jo"], ["Jo"]], "noted")
	finish_day()
	t.near(lines("day")[0].here.Jo, world.state.now - 60.0, "there for the rest")
	t.near(lines("day")[0].here.Alex, world.state.now, "the others all day")

func test_served_plates_are_written_with_everyone_on_them(t):
	begin()
	finish_prep_and_serve("Jo")
	var served := lines("served")
	t.eq(served.size(), 1, "one")
	t.eq([served[0].player, served[0].parts_by, served[0].day, served[0].dish], ["Jo", ["Alex", "Kit"], 1.0, "roll"], "who carried it out, who made it, and when")
	t.ok(served[0].has("result") and served[0].has("pay"), "how it went")

func finish_prep_and_serve(server: String) -> void:
	pass_time(Tuning.PREP_SECONDS + 1.0)
	ask("Jo", "park", {"vehicle": world.state.yard.vehicles[0].id, "square": 1})
	ask("Jo", "take_order", {"diner": world.state.yard.diners[0].id})
	var id := world.new_id()
	var beef := Food.make("beef").merged({"by": ["Alex"]}, true)
	world.state.plates[id] = {"id": id, "dish": "roll", "parts": [beef, Food.make("bread"), Food.make("pickle")], "splash": null, "by": ["Kit"], "where": "held:" + server}
	world.state.players[server].holding = {"what": "plate", "id": id}
	ask(server, "serve", {"diner": world.state.yard.diners[0].id})

func test_each_evening_gets_its_own_file(t):
	begin()
	var first := notes.path
	notes.close()
	begin()
	t.ok(notes.path != first and notes.path.ends_with("_2.jsonl"), notes.path)
	t.eq(lines("started").size(), 1, "a fresh one")

func test_a_file_that_will_not_open_loses_nothing(t):
	world = World.start(1, CREW)
	notes = NightLog.new(FOLDER)
	DirAccess.make_dir_absolute(notes.path)
	notes.begin(world.state, "Sam", "0.test")
	DirAccess.remove_absolute(notes.path)
	ask("Sam", "ready", {"phase": "pause"})
	t.eq(lines().map(func(l): return l.type), ["started", "did"], "written once it opens")


func test_a_line_that_will_not_write_is_kept(t):
	begin()
	t.eq(notes.is_writing(), true, "fine")
	notes._file = FileAccess.open(notes.path, FileAccess.READ)
	ask("Alex", "pick", {"bed": "hill"})
	t.eq([notes.is_writing(), lines("did").size()], [false, CREW.size()], "it says so")
	ask("Jo", "answer_radio")
	t.eq([notes.is_writing(), lines("did").size()], [true, CREW.size() + 2], "and both are there once it works, once each")


# Carrying on and crashes.

func test_carrying_on_keeps_the_days_before_it(t):
	begin()
	ask("Alex", "pick", {"bed": "hill"})
	finish_day()
	var morning := world.snapshot()
	next_day()
	ask("Alex", "pick", {"bed": "creek"})
	ask("Jo", "answer_radio")
	notes._file.store_string("{\"type\":\"did\",\"player\":\"Al")
	notes.close()
	var old := notes.path
	var old_text := FileAccess.get_file_as_string(old)

	world = World.from_snapshot(morning)
	notes = NightLog.new(FOLDER, old.get_file())
	notes.begin(world.state, "Sam", "0.test")
	next_day()
	ask("Kit", "pick", {"bed": "creek"})
	t.eq(FileAccess.get_file_as_string(old), old_text, "the old file is left alone")
	t.eq(lines("did").filter(func(l): return l.action != "ready").map(func(l): return [l.player, l.day]), [["Alex", 1.0], ["Kit", 2.0]], "day 2 only as it was played in the end")
	t.eq(lines("carried_on").map(func(l): return l.day), [2.0], "noted")
	finish_day()
	var text := page()
	has(t, text, "carried on from the start of day 2", "told")
	has(t, text, "2 days", "both days")

func test_carrying_on_without_the_old_file(t):
	for lost in ["one_dusk_2020-01-01.jsonl", "", "../token", "evening_1_day_1.save"]:
		world = World.start(1, CREW)
		world.state.day = 2
		notes = NightLog.new(FOLDER, lost)
		notes.begin(world.state, "Sam", "0.test")
		next_day()
		finish_day()
		has(t, page(), "Day 1 isn't in this file", lost)

# Put here so a "Nobody else wanted another day" isn't taken for the whole story.
func test_a_vote_without_everyone_says_so(t):
	begin()
	three_days()
	notes.note_vote(1, 2, "no", false, world.state)
	has(t, page(), "Someone had dropped out by then. A vote from anyone who wasn't there at the end isn't counted, even a yes.")
	notes.note_vote(1, 3, "no", false, world.state)
	lacks(t, page(), "dropped out by then", "everyone was there")

# However the game dies, what was written before still makes a page.
func test_a_broken_last_line_is_left_out(t):
	three_days()
	answer("Alex", "Kit")
	answer("Jo", "Kit", {"remember": "Caf\u00e9 \U01F600 smoke"})
	notes.close()
	var bytes := FileAccess.get_file_as_bytes(notes.path)
	var whole := NightLog.report(notes.path)
	lacks(t, whole, "cut off", "a good file")
	var cut := FOLDER + "cut.jsonl"
	for lost in range(1, 260, 3):
		var file := FileAccess.open(cut, FileAccess.WRITE)
		file.store_buffer(bytes.slice(0, bytes.size() - lost))
		file.close()
		var text := NightLog.report(cut)
		t.ok(text.contains("EVENING 1") and text.contains("3 days"), "%d bytes short" % lost)
	has(t, NightLog.report(cut), "cut off", "says so")

func test_files_that_are_not_an_evening(t):
	t.ok(NightLog.report(FOLDER + "none.jsonl").contains("couldn't be opened"), "no file")
	for content in ["", "hello\n", "{\"type\":\"did\"}\n", "[1]\n5\n", "{}\n"]:
		var file := FileAccess.open(FOLDER + "odd.jsonl", FileAccess.WRITE)
		file.store_string(content)
		file.close()
		t.ok(NightLog.report(FOLDER + "odd.jsonl").contains("isn't an evening"), content)

func test_a_day_that_never_finished_is_left_out(t):
	begin()
	ask("Alex", "pick", {"bed": "hill"})
	finish_day()
	next_day()
	ask("Alex", "pick", {"bed": "hill"})
	pass_time(60.0)
	var text := page()
	has(t, text, "Day 2 wasn't finished")
	has(t, text, "picked x1", "day 1's only")

func test_a_crew_of_any_size_gets_a_page(t):
	for players in range(1, 7):
		var crew := {}
		for i in players:
			crew[BotEvening.NAMES[i]] = Tuning.BADGES_BY_CREW.get(players, ["grower+cook+fire+builder+yard_boss"])[i]
		three_days(crew)
		for player in crew:
			answer(player, "Sam" if player != "Sam" else "")
		var text := page()
		has(t, text, "%d player" % players)
		for player in crew:
			has(t, text, player)
		lacks(t, text, "nan")
		lacks(t, text, "<null>")
		t.ok(text.split("\n").size() <= 75, "%d lines" % text.split("\n").size())


# What it says.

# With four answers, names at random look like a good spread four times in five.
func test_the_page_starts_with_the_main_question(t):
	three_days()
	answer("Alex", "Jo"); answer("Jo", "Kit"); answer("Robin", "Jo"); answer("Kit", "")
	notes.note_vote(1, 3, "yes", false, world.state)
	var text := page()
	var signs := text.split("\n\n")[1].split("\n")
	t.eq(signs[0], "THE MAIN QUESTION: not counted yet. Did people talk about each other's work without being asked? The mark is 5 remarks from 3 people.", "first")
	has(t, text, "Named: Jo 2, Kit 1, Nobody 1")
	has(t, text, "1 of the other 4 wanted another day")
	has(t, text, "Nothing to do: a bit 0, a lot 0")
	has(t, text, "Four answers are too few to prove anything. Use them to decide what to ask people.")
	lacks(t, text, "GOOD SIGN")
	lacks(t, text, "BAD SIGN")

func test_report_gives_the_count_for_one_star(t):
	three_days()
	for player in ["Alex", "Jo", "Robin"]:
		answer(player, "Kit")
	answer("Kit", "Alex")
	answer("Sam", "Jo")
	var text := page()
	has(t, text, "Named: Kit 3, Alex 1")
	lacks(t, text, "BAD SIGN")
	lacks(t, text, "You were hosting", "Kit wasn't")

func test_report_when_everyone_names_the_same_person_or_nobody(t):
	three_days()
	for player in ["Alex", "Jo", "Kit", "Robin"]:
		answer(player, "Sam")
	has(t, page(), "BAD SIGN    Everyone named Sam")
	has(t, page(), "You were hosting and already know the game, so that may be why. Read what they wrote.", "Sam's the host")
	three_days()
	for player in ["Alex", "Jo", "Kit", "Robin"]:
		answer(player, "")
	has(t, page(), "BAD SIGN    Most people said Nobody")
	lacks(t, page(), "You were hosting", "not Sam")
	three_days()
	answer("Alex", ""); answer("Jo", ""); answer("Kit", "Jo"); answer("Robin", "Jo")
	lacks(t, page(), "BAD SIGN", "half isn't most")

func test_too_few_answers_to_tell(t):
	three_days({"Sam": "cook", "Alex": "grower"})
	answer("Alex", "Sam")
	var text := page()
	has(t, text, "CAN'T TELL")
	lacks(t, text, "Everyone named", "one answer isn't everyone")

# Four others, two for Kit: exactly half. Counting the owner would make it three of five.
func test_owner_left_out_of_score(t):
	three_days()
	answer("Alex", "Kit"); answer("Jo", "Kit"); answer("Robin", "Alex"); answer("Kit", "Alex")
	answer("Sam", "Kit", {"what_they_did": "kept my fire going", "remember": "owner remembers", "nothing_to_do": "a lot"})
	notes.note_vote(0, 4, "yes", false, world.state)
	var text := page()
	lacks(t, text, "Kit was named by")
	has(t, text, "Named: Alex 2, Kit 2")
	has(t, text, "0 of the other 4 wanted another day", "the owner's yes doesn't count")
	var split := text.split("YOUR OWN ANSWERS")
	t.eq(split.size(), 2, "a part of its own")
	for mine in ["kept my fire going", "owner remembers"]:
		lacks(t, split[0], mine, "not with the others")
		has(t, split[1], mine, "under the owner's")
	has(t, split[0], "a lot: 0", "nor their idle answer")

# What people wrote is there, but not who wrote it or who said what about another day.
func test_the_page_keeps_what_was_private_private(t):
	three_days()
	answer("Alex", "Kit", {"remember": "The meat catching", "what_they_did": "Smoked the beef", "nothing_to_do": "a lot"})
	answer("Jo", "Alex", {"remember": "The last ute"})
	notes.note_vote(3, 1, "no", true, world.state)
	for line in lines("vote"):
		t.eq(CREW.keys().filter(func(player): return str(line).contains(player)), [], "no names with the vote")
	var text := page()
	has(t, text, "3 of the other 4 said yes")
	for wrote in ["The meat catching", "Smoked the beef", "The last ute"]:
		has(t, text, wrote)
		for line in text.split("\n"):
			if line.contains(wrote):
				t.ok(not line.contains("Alex") and not line.contains("Jo"), "who wrote it: " + line)
	has(t, text, "Robin", "still listed")
	has(t, text, "Didn't answer: Sam, Kit, Robin")

func test_waiting_around_is_counted(t):
	three_days()
	answer("Alex", "Kit", {"nothing_to_do": "a lot"}); answer("Jo", "Kit", {"nothing_to_do": "a bit"})
	var text := page()
	has(t, text, "Nothing to do: a bit 1, a lot 1")
	has(t, text, "no: 0, a bit: 1, a lot: 1")
	has(t, text, "ASK THEM    Long gaps for more than half the time: Alex, Jo, Kit, Robin", "measured, which isn't proof")
	has(t, text, "Expect nearly everyone to be named here", "so nobody takes it as a fault")

# It counts chores too, so a Yard Boss gets ninety and a Grower fifteen.
func test_the_job_column_does_not_invite_ranking(t):
	three_days()
	var text := page()
	lacks(t, text, "Choices")
	lacks(t, text, "choices")
	has(t, text, "Job actions")
	has(t, text, "don't compare people by it")

func test_rising_takings_prove_nothing(t):
	three_days()
	for type in ["day"]:
		t.eq(lines(type).size(), 3, "each day's takings")
	has(t, page(), "can't tell you whether anyone was missed")

func test_the_yard_boss_gets_a_fair_look(t):
	begin()
	finish_prep_and_serve("Kit")
	finish_day()
	var text := page()
	has(t, text, "Jo was the Yard Boss")
	has(t, text, "rarely touches a plate")
	has(t, text, "parked x1")

# The latest answer counts, if a carried-on evening asked twice.
func test_answering_twice_counts_once(t):
	three_days()
	answer("Alex", "Kit"); answer("Alex", "Jo")
	var text := page()
	has(t, text, "Jo: 1")
	lacks(t, text, "Kit: 1")

func test_the_report_as_a_file_to_open(t):
	var log_file := "user://test_report_%d.jsonl" % OS.get_process_id()
	var file := FileAccess.open(log_file, FileAccess.WRITE)
	file.store_line(JSON.stringify({"type": "started", "day": 1, "at": "19:00:00", "date": "2026-12-14", "evening": 1, "players": {"Sam": "cook"}, "owner": "Sam", "version": "1"}))
	file.close()
	var written := NightLog.write_report(log_file)
	t.eq(written, log_file.trim_suffix(".jsonl") + ".txt", "beside the log, and Windows knows what opens it")
	t.eq(FileAccess.get_file_as_string(written), NightLog.report(log_file), "the same page")
	for one in [log_file, written]:
		DirAccess.remove_absolute(one)
