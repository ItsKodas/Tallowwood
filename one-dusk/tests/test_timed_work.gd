const HERE := Vector2(5.0, 5.0)

var finished := 0
var still := true


func started(word := "chop") -> TimedWork:
	var work := TimedWork.new()
	work.start(word, HERE, func(): return still, func(): finished += 1)
	return work

func run(work: TimedWork, seconds: float, spot := HERE) -> void:
	for i in roundi(seconds / 0.1):
		work.step(0.1, spot)


func test_staying_put_finishes_it(t):
	for word in TimedWork.SECONDS:
		finished = 0
		var work := started(word)
		t.eq(work.word, word, "busy")
		run(work, TimedWork.SECONDS[word] - 0.2)
		t.eq(finished, 0, word + " not yet")
		t.ok(work.share() > 0.9 and work.share() < 1.0, "nearly")
		run(work, 0.4)
		t.eq(finished, 1, word + " done")
		t.eq(work.word, "", "not busy any more")
		run(work, 20.0)
		t.eq(finished, 1, "once")

# Bots spend the same time, and only these words can be sent.
func test_everyone_takes_the_same_time(t):
	t.eq(TimedWork.SECONDS, {"chop": Bot.CHOPPING_SECONDS, "plate": Bot.PLATING_SECONDS, "build": Bot.BUILDING_SECONDS, "patch": Bot.PATCHING_SECONDS}, "seconds")
	t.eq([""] + TimedWork.SECONDS.keys(), Messages.BUSY, "words")

func test_walking_away_stops_it(t):
	var work := started()
	run(work, 5.0)
	run(work, 0.1, HERE + Vector2(0.2, 0.0))
	t.eq(work.word, "", "stopped")
	run(work, 20.0)
	t.eq(finished, 0, "never asked for")

# People press E before they've quite stopped walking.
func test_the_last_step_before_starting_does_not_count(t):
	var work := started()
	work.step(0.1, HERE + Vector2(0.2, 0.0))
	work.step(0.1, HERE + Vector2(0.5, 0.0))
	t.eq(work.word, "chop", "settling in")
	run(work, 5.0, HERE + Vector2(0.5, 0.0))
	t.eq(work.word, "chop", "still going")
	run(work, 0.1, HERE + Vector2(0.8, 0.0))
	t.eq(work.word, "", "walked off")

func test_stopping_by_hand(t):
	var work := started()
	run(work, 5.0)
	work.stop()
	run(work, 20.0)
	t.eq([work.word, finished, work.share()], ["", 0, 0.0], "nothing happened")
	work = started()
	run(work, 5.2)
	t.eq(work.word, "chop", "starts again from the beginning")

# The host is asked anyway, because its answer says what went wrong.
func test_something_vanishing_midway_ends_it_at_once(t):
	var work := started()
	run(work, 3.0)
	still = false
	run(work, 0.1)
	t.eq([work.word, finished], ["", 1], "asked straight away")

func test_nobody_spends_time_on_what_cannot_work(t):
	still = false
	var work := started()
	run(work, 0.1)
	t.eq([work.word, finished], ["", 1], "asked straight away")
