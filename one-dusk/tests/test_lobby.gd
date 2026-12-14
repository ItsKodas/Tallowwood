# What Session keeps about the crew before the evening starts: looks nobody shares, and who has picked which job.
# And after it: telling the host when everyone has answered the questions.

const HELPERS := preload("res://tests/test_evening_one.gd")
const NAMES := ["Sam", "Alex", "Jo", "Kit", "Robin", "Lee"]

var e := HELPERS.new()
var s = e.s


# Everyone asks for blue except the host, who's in red.
func lobby(size: int) -> Array:
	var all := []
	for player in NAMES.slice(0, size):
		all.append(s.hosting(player) if all.is_empty() else s.joining(player))
	s.wait_for(func(): return all.all(func(one): return one.looks.size() == size))
	s.run(0.2)
	return all

func same_jobs(all: Array, jobs: Dictionary) -> bool:
	return s.wait_for(func(): return all.all(func(one): return one.jobs == jobs))


# Looks.

func test_a_taken_color_moves_the_newcomer(t):
	var all := lobby(6)
	var colors: Array = all[0].looks.values().map(func(look): return look.color)
	t.eq(colors.slice(0, 2), ["red", "blue"], "the first to ask gets it")
	for color in colors:
		t.eq(colors.count(color), 1, "only one in " + color)
	t.eq(all[5].looks, all[0].looks, "the same for everyone")

func test_changing_into_a_taken_color_keeps_mine(t):
	var all := lobby(2)
	all[1].change_look({"color": "red", "hat": "straw"})
	s.wait_for(func(): return all[1].looks.Alex.hat == "straw")
	t.eq(all[1].looks.Alex.color, "blue", "still blue")
	all[0].change_look({"color": "blue"})
	t.eq(all[0].looks.Sam.color, "red", "the host too")

func test_a_color_is_free_once_they_leave(t):
	var all := lobby(2)
	all[1].leave()
	s.wait_for(func(): return all[0].looks.size() == 1)
	t.eq(s.joining("Jo").looks.get("Jo", all[0].looks.get("Jo")).color, "blue", "blue again")


# Jobs.

func test_everyone_sees_who_has_which_job(t):
	var all := lobby(3)
	all[1].pick_job("cook+fire+builder")
	t.ok(same_jobs(all, {"Alex": "cook+fire+builder"}), "Alex cooks")
	all[2].pick_job("cook+fire+builder")
	all[0].pick_job("grower+fire+builder")
	t.ok(same_jobs(all, {"Alex": "cook+fire+builder", "Sam": "grower+fire+builder"}), "Jo was too late")
	all[1].pick_job("")
	t.ok(same_jobs(all, {"Sam": "grower+fire+builder"}), "Alex gave it up")
	all[1].pick_job("king")
	all[1].pick_job("x".repeat(300))
	s.run(0.3)
	t.eq([all[1].me, all[0].jobs], ["Alex", {"Sam": "grower+fire+builder"}], "nonsense changes nothing")

func test_the_host_fills_in_the_rest(t):
	var all := lobby(4)
	all[3].pick_job("yard_boss")
	s.wait_for(func(): return not all[0].jobs.is_empty())
	all[1].share_out_jobs()
	s.run(0.2)
	t.eq(all[0].jobs.size(), 1, "only the host can")
	all[0].share_out_jobs()
	t.ok(same_jobs(all, {"Sam": "grower", "Alex": "cook", "Jo": "fire+builder", "Kit": "yard_boss"}), "and Kit keeps theirs: %s" % all[1].jobs)
	t.eq(all[0].start_practice(all[0].jobs), OK, "good enough to start with")

func test_someone_leaving_changes_the_jobs(t):
	var all := lobby(3)
	all[0].share_out_jobs()
	s.wait_for(func(): return all[2].jobs.size() == 3)
	all[1].leave()
	t.ok(s.wait_for(func(): return all[2].jobs.get("Sam") == "grower+fire+builder" and all[2].jobs.get("Jo") == "cook+yard_boss"), "two jobs for two: %s" % all[0].jobs)
	all[0].start_evening(1, all[0].jobs)
	var before: Dictionary = all[0].jobs
	all[2].pick_job("grower+fire+builder")
	all[0].pick_job("")
	s.run(0.2)
	t.eq(all[0].jobs, before, "nobody swaps once it's started")

# How a PC knows it's in the lobby and not coming back to a game.
func test_jobs_are_only_sent_in_the_lobby(t):
	var all := lobby(2)
	var heard := []
	all[1].jobs_changed.connect(func(jobs): heard.append(jobs))
	all[0].share_out_jobs()
	s.wait_for(func(): return not heard.is_empty())
	all[0].start_evening(1, all[0].jobs)
	all[1].leave()
	heard.clear()
	s.join_again(all[1], "Alex")
	s.run(0.5)
	t.eq([all[1].me, heard], ["Alex", []], "back, and no lobby")


# Back from practice.

func test_the_host_takes_everyone_back_to_the_lobby(t):
	var all := lobby(3)
	all[0].share_out_jobs()
	s.wait_for(func(): return all[2].jobs.size() == 3)
	var badges: Dictionary = all[0].jobs
	t.eq(all[0].back_to_lobby(), ERR_UNAVAILABLE, "already there")
	all[0].start_practice(badges)
	s.wait_for(func(): return all.all(func(p): return not s._seen[p].views.is_empty()))
	t.eq(all[1].back_to_lobby(), ERR_UNAVAILABLE, "only the host can")
	all[2].leave()
	s.wait_for(func(): return not all[0].world.state.players.Jo.connected)
	s.run(0.3)
	var heard := []
	all[1].jobs_changed.connect(func(jobs): heard.append(jobs))
	s._seen[all[1]].joined.clear()
	t.eq(all[0].back_to_lobby(), OK, "back")
	t.ok(s.wait_for(func(): return not heard.is_empty()), "Alex is told")
	t.eq([all[0].world, all[1].me, s._seen[all[1]].joined.size(), s._seen[all[1]].lost_host], [null, "Alex", 1, 0], "still connected")
	t.eq([all[0].looks.keys(), all[1].looks.keys()], [["Sam", "Alex"], ["Sam", "Alex"]], "without whoever had gone")
	var late: Node = s.joining("Ash")
	t.eq(late.me, "Ash", "and somebody new can come in")
	all[1].pick_job(badges.Jo)
	t.ok(s.wait_for(func(): return all[0].jobs.get("Alex") == badges.Jo), "jobs can change")
	all[0].start_evening(1, {"Sam": "grower", "Alex": "cook", "Ash": "yard_boss"})
	t.eq(all[0].back_to_lobby(), ERR_UNAVAILABLE, "not once it counts")

func test_jobs_are_kept_on_the_way_back(t):
	var all := lobby(3)
	all[0].share_out_jobs()
	s.wait_for(func(): return all[2].jobs.size() == 3)
	var badges: Dictionary = all[0].jobs
	all[0].start_practice(badges)
	s.run(0.3)
	all[0].back_to_lobby()
	s.run(0.3)
	t.eq([all[0].jobs, all[2].jobs], [badges, badges], "everyone's")
	t.eq(all[0].start_practice(all[0].jobs), OK, "and practice can start again")


# The questions.

func listen(all: Array) -> Dictionary:
	var told := {}
	for session in all:
		var mine := []
		told[session] = mine
		session.finished_changed.connect(func(who): mine.append(who))
	return told

func test_only_the_host_hears_that_everyone_has_finished(t):
	var all: Array = e.at_the_questions()
	var told := listen(all)
	var answers: Dictionary = e.ANSWERS.merged({"depended_on": ""}, true)
	for session in all.slice(0, 2):
		session.answer_questions(answers)
	s.wait_for(func(): return all[1].now_asked == "")
	s.run(0.3)
	t.eq(told.values(), [[], [], []], "not while Jo is still writing")
	for list in e.heard.values():
		list.clear()
	all[2].answer_questions(answers)
	s.wait_for(func(): return not told[all[0]].is_empty())
	s.run(0.5)
	t.eq(told.values(), [["everyone"], [], []], "the host, once")
	for session in [all[1], all[2]]:
		for message in e.heard[session]:
			t.ok(message[0] == "view" or message == ["asked", {"what": "", "due": "questions"}], "%s was sent %s" % [session.me, message[0]])

func test_the_host_finishing_last_hears_it_then(t):
	var all: Array = e.at_the_questions()
	var told := listen(all)
	for session in [all[1], all[2]]:
		session.answer_questions(e.ANSWERS.merged({"depended_on": ""}, true))
	s.wait_for(func(): return all[1].now_asked == "" and all[2].now_asked == "")
	s.run(0.3)
	t.eq(told[all[0]], [], "nothing said while the host is still writing")
	all[0].answer_questions(e.ANSWERS)
	s.run(0.3)
	t.eq(told[all[0]], ["everyone"], "after the host's own are in")

func test_someone_who_left_holds_nobody_up(t):
	var all: Array = e.at_the_questions()
	var told := listen(all)
	for session in [all[0], all[1]]:
		session.answer_questions(e.ANSWERS.merged({"depended_on": ""}, true))
	s.run(0.3)
	t.eq(told[all[0]], [], "waiting for Jo")
	all[2].leave()
	s.wait_for(func(): return not told[all[0]].is_empty())
	t.eq(told[all[0]], ["everyone here"], "everyone who's here, but not Jo")
	s.join_again(all[2], "Jo")
	s.wait_for(func(): return all[2].now_asked == "questions")
	s.run(0.2)
	t.eq(told[all[0]], ["everyone here", "not yet"], "Jo's writing again")
	all[2].answer_questions(e.ANSWERS.merged({"depended_on": ""}, true))
	s.wait_for(func(): return all[2].now_asked == "")
	s.run(0.2)
	t.eq([told[all[0]], e.log_lines("answers").size()], [["everyone here", "not yet", "everyone"], 3], "Jo's late ones are kept")

# Dropping out after answering, and coming back or not, changes nothing.
func test_someone_back_after_answering_is_finished(t):
	var all: Array = e.at_the_questions()
	var told := listen(all)
	for session in [all[0], all[1]]:
		session.answer_questions(e.ANSWERS.merged({"depended_on": ""}, true))
	s.wait_for(func(): return all[1].now_asked == "")
	all[1].leave()
	s.wait_for(func(): return not all[0].world.state.players.Alex.connected)
	s.join_again(all[1], "Alex")
	s.run(0.5)
	all[2].answer_questions(e.ANSWERS.merged({"depended_on": ""}, true))
	t.ok(s.wait_for(func(): return not told[all[0]].is_empty()), "the host hears it")
	t.eq(told[all[0]], ["everyone"], "everyone, once")
	all[1].leave()
	s.run(0.5)
	t.eq(told[all[0]], ["everyone"], "and leaving afterwards doesn't undo it")
