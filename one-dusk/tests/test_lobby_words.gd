# What the lobby says it's waiting for, and who can start.

const CREW := ["Sam", "Alex", "Jo", "Kit"]
const ALL := {"Sam": "grower", "Alex": "cook", "Jo": "fire+builder", "Kit": "yard_boss"}


func some(names: Array) -> Dictionary:
	var out := {}
	for player in names:
		out[player] = ALL[player]
	return out


func test_it_says_who_it_is_waiting_for(t):
	t.eq(LobbyWords.status(some([]), CREW, "Sam"), "Pick a job.", "me first")
	t.eq(LobbyWords.status(some(["Sam"]), CREW, "Sam"), "Waiting for Alex, Jo and Kit to pick a job.", "three")
	t.eq(LobbyWords.status(some(["Sam", "Alex", "Jo"]), CREW, "Alex"), "Waiting for Kit to pick a job.", "one")
	t.eq(LobbyWords.status(ALL, CREW, "Alex"), "Waiting for Sam to start.", "the host")
	t.eq(LobbyWords.status(ALL, CREW, "Sam"), "Everyone's got a job. Nobody else can join once you start.", "my turn, if I'm the host")
	t.eq(LobbyWords.status({"Sam": CrewJobs.EVERYTHING}, ["Sam"], "Sam"), "On your own, you do every job. Friends can still join you.", "alone")

func test_only_the_host_can_start_and_only_when_everyone_has_a_job(t):
	t.ok(LobbyWords.can_start(ALL, CREW, "Sam"), "the host")
	t.ok(not LobbyWords.can_start(ALL, CREW, "Alex"), "someone else")
	t.ok(not LobbyWords.can_start(some(["Sam", "Alex", "Jo"]), CREW, "Sam"), "Kit hasn't picked")
	t.ok(LobbyWords.can_start({"Sam": CrewJobs.EVERYTHING}, ["Sam"], "Sam"), "alone")
	t.ok(not LobbyWords.can_start({}, [], ""), "nobody")

func test_every_job_says_what_it_is_for(t):
	for job in Goals.JOBS:
		t.ok(IconPictures.PICTURES.has(LobbyWords.ICONS[job]), job + " has an icon")
		t.ok(LobbyWords.FOR[job].length() in range(10, 45), job + " has one short line")

func test_everyone_hears_what_the_game_notes(t):
	t.ok(LobbyWords.early_test(["Sam", "Jo"], "Jo").ends_with("Only Sam will read it."), "a friend")
	t.ok(LobbyWords.early_test(["Sam", "Jo"], "Sam").ends_with("Only you'll read it."), "the host")
