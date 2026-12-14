# What Session adds around the days: practice before them, and the private vote and questions after them.

const HELPERS := preload("res://tests/test_session.gd")
const CREW := {"Sam": "cook", "Alex": "grower", "Jo": "yard_boss"}
const WHOLE_DAY := Tuning.PREP_SECONDS + Tuning.DUSK_SECONDS
const ANSWERS := {"remember": "zebra crossing", "depended_on": "Jo", "what_they_did": "juggled emus", "nothing_to_do": "a bit"}

# Sam hosts. s runs the sessions, one per PC.
var s := HELPERS.new()
var folder: String = HELPERS.FOLDER
# By session: what it was asked, how votes ended, and every message that arrived, apart from where people stand.
var asked := {}
var ended := {}
var heard := {}


# The signals hold only these lists. If they held this object, it would never be freed.
func listen_to(session: Node) -> void:
	var was_asked := []
	var how_it_ended := []
	asked[session] = was_asked
	ended[session] = how_it_ended
	session.asked.connect(func(what): was_asked.append(what))
	session.vote_ended.connect(func(another_day): how_it_ended.append(another_day))

func note_messages(session: Node) -> void:
	var messages := []
	heard[session] = messages
	session._link.arrived.connect(func(_peer, kind, body):
		if not kind in ["here", "places", "conditions", "heard", "place"]:
			messages.append([kind, body]))

func lobby(crew := CREW) -> Array:
	var all := []
	for player in crew:
		all.append(s.hosting(player) if all.is_empty() else s.joining(player))
		listen_to(all.back())
		note_messages(all.back())
	return all

func play_days(host: Node, days: int) -> void:
	for i in days:
		for player in host.world.state.players:
			host.world.request(player, "ready", {"phase": "pause"})
		s.run(0.1)
		host.world.tick(WHOLE_DAY - host.world.state.clock - 1.0)
		s.run(0.1)
		host.world.tick(2.0)
		s.run(0.2)

# All three days done, and everyone's been asked about another.
func after_day_three(crew := CREW) -> Array:
	var all := lobby(crew)
	all[0].start_evening(1, crew)
	play_days(all[0], 3)
	s.wait_for(func(): return all.all(func(session): return session.now_asked == "another_day"))
	return all

# Nobody wanted another day.
func at_the_questions(crew := CREW) -> Array:
	var all := after_day_three(crew)
	for session in all:
		session.answer_another_day(false)
	s.wait_for(func(): return all.all(func(session): return session.now_asked == "questions"))
	return all

func logs(owner := "Sam") -> Array:
	return Array(DirAccess.get_files_at(folder + owner)).filter(func(file): return file.ends_with(".jsonl"))

func log_lines(type: String, file := "") -> Array:
	return NightReport.read(folder + "Sam/" + (logs()[0] if file == "" else file)).lines.filter(func(line): return line.type == type)


# Practice.

func test_the_host_starts_practice_and_then_the_evening(t):
	var all := lobby()
	t.eq(all[1].start_practice(CREW), ERR_UNAUTHORIZED, "not the host")
	t.eq(all[0].start_practice({"Sam": "cook"}), ERR_INVALID_PARAMETER, "someone has no badge")
	t.eq(all[0].start_practice(CREW), OK, "started")
	t.eq(all[0].start_practice(CREW), ERR_ALREADY_IN_USE, "only once")
	s.wait_for(func(): return all.all(func(p): return not s._seen[p].views.is_empty()))
	t.eq(s._seen[all[1]].views.back().phase, "practice", "everyone's in it")
	s.pick(all[0], all[1])
	s.run(0.5)
	t.eq(Array(DirAccess.get_files_at(folder + "Sam")), ["token"], "nothing saved, nothing logged")
	var badges := {"Sam": "fire", "Alex": "cook", "Jo": "grower"}
	t.eq(all[0].start_evening(1, badges), OK, "the real thing, with other badges")
	t.eq(all[0].world.state, World.start(1, badges).state, "all fresh")
	s.wait_for(func(): return all.all(func(p): return s._seen[p].views.back().phase == "pause"))
	for session in all:
		t.eq(s._seen[session].views.back().players.Alex, {"badge": "cook", "holding": null, "ready": false, "connected": true}, session.me)
	t.eq(all[0].start_practice(CREW), ERR_ALREADY_IN_USE, "no going back")
	s.run(0.2)
	t.eq([logs().size(), all[0].saved_days().map(func(d): return d.day)], [1, [1]], "logged and saved from here")
	t.eq([log_lines("did"), log_lines("started")[0].players], [[], badges], "and nothing from practice")

func test_practice_that_runs_out_waits_for_the_host(t):
	var all := lobby()
	all[0].start_practice(CREW)
	all[0].world.tick(Tuning.PRACTICE_SECONDS + 5.0)
	s.wait_for(func(): return all.all(func(p): return not s._seen[p].views.is_empty() and s._seen[p].views.back().over))
	s.run(1.0)
	var view: Dictionary = s._seen[all[2]].views.back()
	t.eq([view.phase, view.over], ["practice", true], "time's up")
	t.eq([asked[all[0]], asked[all[2]]], [[], []], "no vote or questions about practice")
	t.eq(all[0].start_evening(1, CREW), OK, "on to the evening")

func test_dropping_out_of_practice_and_coming_back(t):
	var all := lobby()
	all[0].start_practice(CREW)
	var id: int = s.pick(all[0], all[1])
	all[1].leave()
	s.wait_for(func(): return not all[0].world.state.players.Alex.connected)
	t.eq(all[0].world.state.crates[id].where, "ground", "put down, as in a day")
	s.join_again(all[1], "Someone")
	t.eq([all[1].me, all[0].world.state.players.Alex.connected], ["Alex", true], "back in as themselves")
	s.wait_for(func(): return not s._seen[all[1]].views.is_empty() and s._seen[all[1]].views.back().phase == "practice")
	var late: Node = s.joining("Ash")
	t.eq(s._seen[late].could_not_join, ["They've already started. Ask them to add you next time."], "strangers wait, as in a day")

func test_someone_missing_when_the_evening_starts(t):
	var all := lobby()
	all[0].start_practice(CREW)
	all[1].leave()
	s.wait_for(func(): return not all[0].world.state.players.Alex.connected)
	t.eq(all[0].start_evening(1, CREW), OK, "starts without Alex")
	t.eq(all[0].world.state.players.Alex.connected, false, "who's still away")
	for session in [all[0], all[2]]:
		session.ask("ready", {"phase": "pause"})
	s.wait_for(func(): return all[0].world.state.phase == "prep")
	t.eq(all[0].world.state.phase, "prep", "and doesn't hold it up")
	s.join_again(all[1], "Alex")
	t.eq([all[1].me, all[0].world.state.players.Alex.connected], ["Alex", true], "joins partway through")


# Another day?

func test_more_than_half_means_another_day(t):
	var all := after_day_three()
	t.eq(all.map(func(p): return asked[p]), [["another_day"], ["another_day"], ["another_day"]], "everyone's asked, once")
	t.ok(all.all(func(p): return s._seen[p].views.back().over), "the view said it was over first")
	all[0].answer_another_day(true)
	all[1].answer_another_day(false)
	s.run(0.5)
	t.eq(all.map(func(p): return ended[p]), [[], [], []], "waiting for Jo")
	t.eq(all.map(func(p): return p.now_asked), ["", "", "another_day"], "only Jo still has the question")
	all[2].answer_another_day(true)
	s.wait_for(func(): return all.all(func(p): return not ended[p].is_empty()))
	t.eq(all.map(func(p): return ended[p]), [[true], [true], [true]], "two of three")
	s.run(0.5)
	var view: Dictionary = s._seen[all[1]].views.back()
	t.eq([view.day, view.over, view.phase], [4, false, "pause"], "on to day 4")
	t.ok(view.forecast.has("guess"), "with its forecast")
	play_days(all[0], 1)
	s.wait_for(func(): return all.all(func(p): return p.now_asked == "questions"))
	t.eq(asked[all[1]], ["another_day", "", "questions"], "no second vote, just the questions")

func test_half_is_not_enough(t):
	var crew := {"Sam": "cook", "Alex": "grower", "Jo": "yard_boss", "Kit": "fire+builder"}
	var all := after_day_three(crew)
	for i in 4:
		all[i].answer_another_day(i < 2)
	s.wait_for(func(): return all.all(func(p): return p.now_asked == "questions"))
	t.eq(all.map(func(p): return ended[p]), [[false], [false], [false], [false]], "two of four")
	t.eq([all[0].world.state.over, all[0].world.state.day], [true, 4], "that's the evening")

# All anyone's ever told is how it ended.
func test_nobody_learns_how_anyone_voted(t):
	var told := []
	for jo_says in [true, false]:
		var all := after_day_three()
		for session in all:
			heard[session].clear()
		all[2].answer_another_day(jo_says)
		s.run(0.6)
		t.eq(heard[all[1]].filter(func(m): return m[0] != "view"), [], "nothing said when Jo answers")
		all[0].answer_another_day(true)
		all[1].answer_another_day(true)
		s.wait_for(func(): return not ended[all[1]].is_empty())
		told.append(heard[all[1]].filter(func(m): return m[0] != "view"))
		t.ok(not str(heard[all[1]]).contains("yes"), "not in any message")
		for session in all:
			session.leave()
	t.eq(told[0], [["asked", {"what": "", "due": "another_day"}], ["vote_ended", {"another_day": true}]], "only that their own went through, and the result")
	t.eq(told[1], told[0], "the same whatever Jo said")

func test_leaving_without_voting_holds_nobody_up(t):
	var all := after_day_three()
	all[0].answer_another_day(true)
	all[2].answer_another_day(true)
	s.run(0.3)
	t.eq(ended[all[0]], [], "waiting for Alex")
	all[1].leave()
	s.wait_for(func(): return not ended[all[0]].is_empty())
	t.eq([ended[all[0]], ended[all[2]]], [[true], [true]], "two of the two still here")

func test_only_those_still_here_are_counted(t):
	var all := after_day_three()
	all[1].answer_another_day(true)
	s.wait_for(func(): return all[1].now_asked == "")
	all[1].leave()
	s.wait_for(func(): return not all[0].world.state.players.Alex.connected)
	all[0].answer_another_day(true)
	all[2].answer_another_day(false)
	s.wait_for(func(): return not ended[all[2]].is_empty())
	t.eq(ended[all[2]], [false], "one of two, without Alex's yes")

func test_coming_back_during_the_vote(t):
	var all := after_day_three()
	all[1].answer_another_day(true)
	s.wait_for(func(): return all[1].now_asked == "")
	for i in [1, 2]:
		all[i].leave()
	s.wait_for(func(): return not all[0].world.state.players.Alex.connected and not all[0].world.state.players.Jo.connected)
	for i in [1, 2]:
		asked[all[i]].clear()
		s.join_again(all[i], "Back")
	s.run(0.6)
	t.eq([asked[all[1]], asked[all[2]]], [[""], ["another_day"]], "Alex's answer stands, and Jo is asked again")
	t.eq(all[1].now_due, "another_day", "so Alex knows what they're waiting for")
	all[2].answer_another_day(true)
	all[0].answer_another_day(false)
	s.wait_for(func(): return not ended[all[0]].is_empty())
	t.eq(ended[all[0]], [true], "both count")

func test_voting_twice_or_too_early_does_nothing(t):
	var all := lobby()
	all[0].start_evening(1, CREW)
	for session in all:
		session.answer_another_day(true)
	all[1]._link.send([Link.HOST], "another_day", {"yes": true})
	play_days(all[0], 3)
	s.wait_for(func(): return all.all(func(p): return p.now_asked == "another_day"))
	t.eq(all.map(func(p): return p.now_asked), ["another_day", "another_day", "another_day"], "everyone's still asked")
	all[1].answer_another_day(false)
	all[1]._link.send([Link.HOST], "another_day", {"yes": true})
	s.run(0.3)
	all[0].answer_another_day(true)
	all[2].answer_another_day(false)
	s.wait_for(func(): return not ended[all[0]].is_empty())
	t.eq(ended[all[0]], [false], "the first answer counts")

func test_leaving_from_the_new_signals(t):
	for leaver in [0, 1]:
		for signal_name in ["asked", "vote_ended"]:
			var all := lobby()
			all[0].start_evening(1, CREW)
			var session: Node = all[leaver]
			s.when(session, signal_name, session.leave)
			play_days(all[0], 3) if signal_name == "vote_ended" or leaver == 1 else finish_until_gone(all[0])
			s.wait_for(func(): return session.me == "" or session.now_asked != "")
			for each in all:
				each.answer_another_day(true)
			s.run(1.0)
			t.eq([session.me, session.world, session.now_asked], ["", null, ""], "%s: %d left" % [signal_name, leaver])
			for each in all:
				each.leave()

func finish_until_gone(host: Node) -> void:
	play_days(host, 2)
	for player in CREW:
		host.world.request(player, "ready", {"phase": "pause"})
	host.world.tick(WHOLE_DAY + 1.0)
	s.run(0.5)


# The questions.

func test_answers_go_only_into_the_hosts_log(t):
	var all := at_the_questions()
	for session in all:
		heard[session].clear()
	t.eq(all[1].answer_questions(ANSWERS), OK, "Alex")
	t.eq(all[0].answer_questions(ANSWERS.merged({"remember": "purple wombat"}, true)), OK, "Sam")
	s.run(1.0)
	t.eq(all.map(func(p): return p.now_asked), ["", "", "questions"], "Jo hasn't answered")
	var lines := log_lines("answers")
	t.eq(lines.map(func(l): return [l.player, l.owner, l.remember, l.depended_on, l.what_they_did, l.nothing_to_do]), [
		["Sam", true, "purple wombat", "Jo", "juggled emus", "a bit"], ["Alex", false, "zebra crossing", "Jo", "juggled emus", "a bit"]], "in the log, the host's marked as the owner's")
	for secret in ["zebra", "wombat", "emus"]:
		for session in [all[1], all[2]]:
			t.ok(not str(heard[session]).contains(secret), "%s was never sent %s" % [session.me, secret])
		for session in all:
			t.ok(not str(s._seen[session]).contains(secret), "%s was never shown %s" % [session.me, secret])
	t.eq(heard[all[2]].filter(func(m): return m[0] != "view"), [], "Jo isn't even told that someone answered")
	t.eq([logs("Alex"), logs("Jo")], [[], []], "only the host has a log")
	all[2].answer_questions(ANSWERS.merged({"depended_on": ""}, true))
	s.run(0.5)
	t.eq(log_lines("answers").size(), 3, "nobody is an answer too")

func test_answers_that_make_no_sense(t):
	var all := at_the_questions()
	var alex: Node = all[1]
	var bad := {
		"yourself": {"depended_on": "Alex"}, "a stranger": {"depended_on": "Ash"}, "no such amount": {"nothing_to_do": "heaps"},
		"a number": {"remember": 5}, "nothing picked": {"nothing_to_do": ""},
	}
	for note in bad:
		t.eq(alex.answer_questions(ANSWERS.merged(bad[note], true)), ERR_INVALID_PARAMETER, note)
		alex._link.send([Link.HOST], "answers", {"answers": ANSWERS.merged(bad[note], true)})
		s.run(0.6)
	t.eq(alex.answer_questions({}), ERR_INVALID_PARAMETER, "nothing at all")
	s.run(0.3)
	t.eq([log_lines("answers"), alex.now_asked], [[], "questions"], "the host took none of them, and still asks")
	t.eq(alex.answer_questions(ANSWERS.merged({"remember": "\U01F600".repeat(900), "what_they_did": "  two\nlines\u202e "}, true)), OK, "a long one")
	s.wait_for(func(): return alex.now_asked == "")
	var line: Dictionary = log_lines("answers")[0]
	t.eq([line.remember, line.what_they_did], ["\U01F600".repeat(PrivateAnswers.MOST_LETTERS), "two lines"], "cut to fit and tidied")
	t.eq(alex.answer_questions(ANSWERS), ERR_UNAVAILABLE, "only once")
	alex._link.send([Link.HOST], "answers", {"answers": ANSWERS})
	s.run(0.3)
	t.eq(log_lines("answers").size(), 1, "whatever they send")

func test_nobody_is_asked_before_the_end(t):
	var all := lobby()
	t.eq(all[0].answer_questions(ANSWERS), ERR_UNAVAILABLE, "in the lobby")
	all[0].start_evening(1, CREW)
	s.run(0.5)
	t.eq(all[1].answer_questions(ANSWERS), ERR_UNAVAILABLE, "before day 1")
	all[1]._link.send([Link.HOST], "answers", {"answers": ANSWERS})
	s.run(0.3)
	t.eq([log_lines("answers"), all[1].now_asked], [[], ""], "ignored")

func test_coming_back_for_the_questions(t):
	var all := at_the_questions()
	all[1].answer_questions(ANSWERS)
	s.wait_for(func(): return all[1].now_asked == "")
	for i in [1, 2]:
		all[i].leave()
		s.run(0.3)
		asked[all[i]].clear()
		s.join_again(all[i], "Back")
	s.run(0.6)
	t.eq([asked[all[1]], asked[all[2]]], [[""], ["questions"]], "only Jo still has them to do")
	t.eq(all[1].now_due, "questions", "and Alex is told theirs are in")


# Dropping out in the pause.

func test_a_dropout_in_the_pause_holds_the_day_up_for_a_minute(t):
	var all := lobby()
	all[0].start_evening(1, CREW)
	s.run(0.2)
	all[0]._link.cut(all[0]._peer_of.Jo)
	all[0]._lose_player("Jo", true)
	for session in [all[0], all[1]]:
		session.ask("ready", {"phase": "pause"})
	s.run(1.0, [all[0], all[1]])
	t.eq([all[0].world.state.phase, s._seen[all[1]].views.back().awaited], ["pause", ["Jo"]], "waiting, and everyone's told who for")
	s.join_again(all[2], "Jo")
	s.run(0.3)
	t.eq([all[2].me, all[0].world.state.phase, s._seen[all[1]].views.back().awaited], ["Jo", "pause", []], "back in time")
	all[2].ask("ready", {"phase": "pause"})
	s.wait_for(func(): return all[0].world.state.phase == "prep")
	t.eq(all[0].world.state.phase, "prep", "and on with it, all three")

# Jo goes during practice, and the other two are ready for day 1.
func after_jo_goes_in_practice(dropped: bool) -> String:
	var all := lobby()
	all[0].start_practice(CREW)
	s.run(0.2)
	all[0]._link.cut(all[0]._peer_of.Jo)
	all[0]._lose_player("Jo", dropped)
	all[0].start_evening(1, CREW)
	for session in [all[0], all[1]]:
		session.ask("ready", {"phase": "pause"})
	s.run(1.0, [all[0], all[1]])
	return all[0].world.state.phase

func test_dropping_out_of_practice_holds_day_one_up_too(t):
	t.eq(after_jo_goes_in_practice(true), "pause", "Jo may be back any second")

func test_leaving_practice_holds_nobody_up(t):
	t.eq(after_jo_goes_in_practice(false), "prep", "Jo chose to go")

func test_leaving_in_the_pause_holds_nobody_up(t):
	var all := lobby()
	all[0].start_evening(1, CREW)
	s.run(0.2)
	all[2].leave()
	for session in [all[0], all[1]]:
		session.ask("ready", {"phase": "pause"})
	s.run(0.5)
	t.eq(all[0].world.state.phase, "prep", "Jo chose to go")


# Finishing early.

func test_the_host_can_finish_in_the_pause(t):
	var all := lobby()
	all[0].start_evening(1, CREW)
	s.run(0.2)
	t.eq(all[0].finish_here(), ERR_UNAVAILABLE, "not before day 1 is done")
	play_days(all[0], 2)
	t.eq(all[1].finish_here(), ERR_UNAVAILABLE, "only the host can")
	t.eq(all[0].finish_here(), OK, "after two days")
	s.wait_for(func(): return all.all(func(p): return p.now_asked == "questions"))
	t.eq(all.map(func(p): return asked[p]), [["questions"], ["questions"], ["questions"]], "no vote, straight to the questions")
	t.eq(all[0].finish_here(), ERR_UNAVAILABLE, "only once")
	for session in all:
		session.answer_questions(ANSWERS.merged({"depended_on": ""}, true))
	s.run(0.5)
	var text := NightLog.report(folder + "Sam/" + logs()[0])
	t.ok(text.contains("2 days finished"), "the report says how many:\n" + text)

func test_carrying_on_after_finishing_early_asks_the_questions(t):
	var all := lobby()
	all[0].start_evening(1, CREW)
	s.run(0.2)
	play_days(all[0], 2)
	all[0].finish_here()
	s.run(0.5)
	for session in all:
		session.leave()
	all[0].host({"name": "Sam"}, s._port)
	t.eq([all[0].saved_days()[0].day, all[0].saved_days()[0].over], [3, true], "saved as over")
	asked[all[0]].clear()
	all[0].carry_on(1, 3)
	s.run(0.5)
	t.eq(asked[all[0]], ["questions"], "the questions, and still no vote")

func test_not_while_a_day_is_being_played(t):
	var all := lobby()
	all[0].start_evening(1, CREW)
	play_days(all[0], 1)
	for session in all:
		session.ask("ready", {"phase": "pause"})
	s.wait_for(func(): return all[0].world.state.phase == "prep")
	t.eq(all[0].finish_here(), ERR_UNAVAILABLE, "in the prep")


# The log and the saves.

func test_what_people_do_is_logged(t):
	var all := lobby()
	all[0].start_evening(1, CREW)
	for session in all:
		session.ask("ready", {"phase": "pause"})
	s.wait_for(func(): return all[0].world.state.phase == "prep")
	s.pick(all[0], all[1])
	all[1].ask("pick", {"bed": "hill"})
	all[2].ask("answer_radio")
	for i in 32:
		all[1].move(Vector2(5.0 + i % 3, 7.0), 0.0)
		s.run(1.0)
	s.wait_for(func(): return not log_lines("did").filter(func(l): return l.action == "answer_radio").is_empty())
	t.eq(log_lines("did").filter(func(l): return l.action != "ready").map(func(l): return [l.player, l.action]), [["Alex", "pick"], ["Jo", "answer_radio"]], "accepted ones only")
	all[0].leave()
	t.eq(log_lines("idle").map(func(l): return l.player).has("Alex"), true, "walking about is still waiting, and leaving writes it down")

func test_a_crash_before_the_vote_is_over_asks_again(t):
	var all := after_day_three()
	all[0].answer_another_day(true)
	for session in all:
		session.leave()
	all[0].host({"name": "Sam"}, s._port)
	t.eq(all[0].carry_on(1, 4), OK, "carried on")
	asked[all[0]].clear()
	s.run(0.5)
	t.eq(asked[all[0]], ["another_day"], "asked again")

func test_a_crash_after_voting_for_another_day_goes_straight_to_it(t):
	var all := after_day_three()
	for session in all:
		session.answer_another_day(true)
	s.wait_for(func(): return not ended[all[0]].is_empty())
	s.run(0.5)
	for session in all:
		session.leave()
	var first: String = logs()[0]
	all[0].host({"name": "Sam"}, s._port)
	t.eq(all[0].saved_days()[0].over, false, "day 4 is saved as one to play")
	t.eq(all[0].carry_on(1, 4), OK, "carried on")
	asked[all[0]].clear()
	s.run(0.5)
	t.eq([all[0].world.state.day, all[0].world.state.over, asked[all[0]]], [4, false, []], "no second vote")
	var second: String = logs().filter(func(file): return file != first)[0]
	t.eq(log_lines("day", second).map(func(l): return l.day), [1.0, 2.0, 3.0], "the log has the first three days")
	t.eq([log_lines("carried_on", second).size(), log_lines("started", second).size()], [1, 1], "and says what happened")
	t.ok(log_lines("vote", second).size() == 1, "and the vote that got them here")

func test_a_crash_during_the_questions_after_the_extra_day_asks_them_again(t):
	var all := after_day_three()
	for session in all:
		session.answer_another_day(true)
	s.wait_for(func(): return not ended[all[0]].is_empty())
	s.run(0.3)
	play_days(all[0], 1)
	s.wait_for(func(): return all.all(func(p): return p.now_asked == "questions"))
	all[1].answer_questions(ANSWERS)
	s.wait_for(func(): return all[1].now_asked == "")
	for session in all:
		session.leave()
	all[0].host({"name": "Sam"}, s._port)
	t.eq([all[0].saved_days()[0].day, all[0].saved_days()[0].over], [5, true], "offered, though there's no day 5")
	asked[all[0]].clear()
	t.eq(all[0].carry_on(1, 5), OK, "carried on")
	s.run(0.5)
	t.eq(asked[all[0]], ["questions"], "just the questions")
	all[0].answer_questions(ANSWERS)
	all[0].leave()
	var text := NightLog.report(folder + "Sam/" + logs().filter(func(file): return file.ends_with("_2.jsonl"))[0])
	t.ok(text.contains("4 days finished") and text.contains("Didn't answer: Jo") and not text.contains("Didn't answer: Alex"), "Alex's answers from before are still there:\n" + text)

func test_a_save_that_will_not_open_is_mentioned(t):
	var sam: Node = s.hosting()
	sam.start_evening(1, {"Sam": "cook"})
	s.run(0.1)
	play_days(sam, 2)
	sam.leave()
	sam.host({"name": "Sam"}, s._port)
	t.eq(sam.saved_days().map(func(d): return d.day), [3, 2, 1], "three good ones")
	t.eq(sam.skipped_days, [], "none skipped")
	var file := FileAccess.open(folder + "Sam/evening_1_day_2.save", FileAccess.WRITE)
	file.store_string("half a fi")
	file.close()
	var old := Saves.read(folder + "Sam/evening_1_day_3.save")
	old.version = "0.old"
	Saves.write(folder + "Sam/evening_1_day_3.save", old)
	t.eq(sam.saved_days().map(func(d): return d.day), [1], "the good one is still offered")
	t.eq(sam.skipped_days, [{"evening": 1, "day": 2, "why": "broken"}, {"evening": 1, "day": 3, "why": "old version"}], "and the others are named")
	sam.saved_days()
	t.eq(sam.skipped_days.size(), 2, "not twice")

func test_the_host_hears_when_the_evening_is_not_being_kept(t):
	var sam: Node = s.hosting()
	var told := []
	sam.keeping_changed.connect(func(is_kept): told.append(is_kept))
	sam.start_evening(1, {"Sam": "cook"})
	s.run(0.1)
	var blocked := folder + "Sam/evening_1_day_2.save.new"
	DirAccess.make_dir_absolute(blocked)
	play_days(sam, 1)
	t.eq(told, [false], "as soon as a save fails")
	s.run(6.0)
	t.eq(told, [false], "said once, however often it's tried")
	DirAccess.remove_absolute(blocked)
	s.run(6.0)
	t.eq(told, [false, true], "and once it's fine again")

func test_the_host_hears_when_the_log_will_not_write(t):
	var sam: Node = s.hosting()
	var told := []
	sam.keeping_changed.connect(func(is_kept): told.append(is_kept))
	sam.start_evening(1, {"Sam": "cook"})
	s.run(0.1)
	t.eq(told, [], "nothing wrong yet")
	sam._log._file = null
	var aside: String = sam._log.path + ".aside"
	DirAccess.rename_absolute(sam._log.path, aside)
	DirAccess.make_dir_absolute(sam._log.path)
	sam.ask("ready", {"phase": "pause"})
	s.run(6.0)
	t.eq(told, [false], "nothing can be written to it, said once")
	DirAccess.remove_absolute(sam._log.path)
	DirAccess.rename_absolute(aside, sam._log.path)
	s.run(6.0)
	t.eq(told, [false, true], "until it's opened again")
	t.eq(log_lines("did").size(), 1, "and nothing's lost")
