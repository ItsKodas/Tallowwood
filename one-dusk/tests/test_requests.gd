var answers := []


func then(note: String) -> Callable:
	return func(ok, why): answers.append([note, ok, why])


# Answers come back in order and don't say what they're about, so Requests has to remember.
func test_two_quick_requests_get_their_own_answers(t):
	Session.me = ""
	var sent := []
	var requests := Requests.new(func(action, args): sent.append([action, args]))
	var refused := []
	requests.refused.connect(func(why): refused.append(why))
	requests.ask("pick", {"bed": "hill"}, then("pick"))
	requests.ask("take", {"crate": 4}, then("take"))
	t.eq(sent, [["pick", {"bed": "hill"}], ["take", {"crate": 4}]], "both sent")
	t.ok(requests.is_waiting("take", {"crate": 4}), "waiting for the second")
	requests.hear(true, "")
	t.eq(answers, [["pick", true, ""]], "the first answer is the first request's")
	t.ok(not requests.is_waiting("pick", {"bed": "hill"}), "and it's done")
	requests.hear(false, "Your hands are full.")
	t.eq(answers.back(), ["take", false, "Your hands are full."], "the second is the second's")
	t.eq(refused, ["Your hands are full."], "only the refusal is shown")

# Session answers these on the spot, ahead of anything still on its way to the host.
func test_one_that_cannot_be_sent_does_not_jump_the_queue(t):
	var sent := []
	var requests := Requests.new(func(action, args): sent.append(action))
	var refused := []
	requests.refused.connect(func(why): refused.append(why))
	requests.ask("pick", {"bed": "hill"}, then("pick"))
	requests.ask("lay_fire", {"logs": [], "label": "x".repeat(5000)}, then("lay_fire"))
	t.eq(sent, ["pick"], "never sent")
	t.eq(answers, [["lay_fire", false, World.NONSENSE]], "refused at once")
	requests.hear(true, "")
	t.eq(answers.back(), ["pick", true, ""], "the first still gets its own answer")
	t.eq(refused, [World.NONSENSE], "one refusal")

func test_answers_from_before_are_forgotten(t):
	var requests := Requests.new(func(_action, _args): pass)
	requests.ask("pick", {"bed": "hill"}, then("pick"))
	requests.forget()
	t.ok(not requests.is_waiting("pick", {"bed": "hill"}), "forgotten")
	requests.ask("take", {"crate": 4}, then("take"))
	requests.hear(true, "")
	t.eq(answers, [["take", true, ""]], "the next answer goes to the next request")

func test_an_answer_nobody_asked_for_is_still_shown_if_it_is_a_refusal(t):
	var requests := Requests.new(func(_action, _args): pass)
	var refused := []
	requests.refused.connect(func(why): refused.append(why))
	requests.hear(true, "The news.")
	requests.hear(false, "The pot's empty.")
	t.eq(refused, ["The pot's empty."], "the refusal")

# With the real Session, over the host's own queue.
func test_matches_what_the_host_says(t):
	var session: Node = load("res://net/session.gd").new()
	session.folder = "user://test_requests_%d/" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(session.folder)
	t.eq(session.host({"name": "Sam"}, 27000 + OS.get_process_id() / 4 % 900), OK, "hosting")
	session.start_evening(1, {"Sam": "cook"})
	var requests := Requests.new(session.ask)
	session.answered.connect(requests.hear)
	requests.ask("ready", {"phase": "pause"}, then("ready"))
	requests.ask("pick", {"bed": "hill"}, then("first"))
	requests.ask("pick", {"bed": "hill"}, then("second"))
	requests.ask("put", {"spot": "shelf"}, then("put"))
	for i in 5:
		session.step(0.05)
	t.eq(answers, [["ready", true, ""], ["first", true, ""], ["second", false, "Your hands are full."], ["put", true, ""]], "each its own")
	session.leave()
	for file in DirAccess.get_files_at(session.folder):
		DirAccess.remove_absolute(session.folder + file)
	DirAccess.remove_absolute(session.folder)
	session.free()


func test_refusals_show_for_three_seconds_each(t):
	var refusals := Refusals.new()
	refusals.say("Your hands are full.")
	refusals.step(2.0)
	refusals.say("The pot's empty.")
	t.eq(refusals.showing(), ["Your hands are full.", "The pot's empty."], "both")
	refusals.step(1.1)
	t.eq(refusals.showing(), ["The pot's empty."], "the first has had its 3 seconds")
	refusals.say("The pot's empty.")
	t.eq(refusals.showing(), ["The pot's empty."], "said once")
	refusals.step(2.9)
	t.eq(refusals.showing(), ["The pot's empty."], "from the latest time")
	refusals.step(0.2)
	t.eq(refusals.showing(), [], "gone")
