const CONDITIONS := {
	"Sam": {"delay": 0, "fps": 144, "seconds": 604, "drops": 0, "here": true},
	"Alex": {"delay": 48, "fps": 60, "seconds": 590, "drops": 2, "here": true},
	"Jo": {"delay": 120, "fps": 0, "seconds": 59, "drops": 1, "here": false},
}

func test_delays_are_rated(t):
	var expected := {0: "good", 99: "good", 100: "okay", 199: "okay", 200: "poor", 5000: "poor"}
	for delay in expected:
		t.eq(ConnectWords.rating(delay), expected[delay], "%d ms" % delay)

func test_lengths_of_time(t):
	t.eq(ConnectWords.length(0), "0 s", "none")
	t.eq(ConnectWords.length(59), "59 s", "seconds")
	t.eq(ConnectWords.length(604), "10 min 4 s", "minutes")
	t.eq(ConnectWords.length(3725), "62 min 5 s", "over an hour")

func test_results_as_plain_text(t):
	t.eq(ConnectWords.results(CONDITIONS, "Sam", "7", "2026-12-14 19:30"), "\n".join([
		"One Dusk connections, build 7, 2026-12-14 19:30",
		"Sam (host): 144 frames per second, connected for 10 min 4 s",
		"Alex: 48 ms delay (good), 60 frames per second, connected for 10 min 4 s, dropped 2 times".replace("10 min 4 s", "9 min 50 s"),
		"Jo: not connected now, last delay 120 ms (okay), was connected for 59 s, dropped 1 time",
	]), "results")

func test_never_dropped_is_said_for_everyone_but_the_host(t):
	var conditions := {"Alex": CONDITIONS.Alex.merged({"drops": 0}, true)}
	t.ok(ConnectWords.results(conditions, "Sam", "7", "now").ends_with("connected for 9 min 50 s, never dropped"), "said")

func test_a_delay_not_measured_yet(t):
	var conditions := {"Alex": CONDITIONS.Alex.merged({"delay": Attendance.NOT_MEASURED}, true)}
	t.ok(ConnectWords.results(conditions, "Sam", "7", "now").contains("Alex: delay not known yet, 60 frames"), "said")
	conditions.Alex.here = false
	t.ok(ConnectWords.results(conditions, "Sam", "7", "now").contains("Alex: not connected now, delay never measured, was connected"), "left too soon")

func test_every_failure_says_what_to_try_next(t):
	var seen := []
	for why in [Session.CANT_REACH, Session.OLD_VERSION, Session.ALREADY_STARTED, Session.FULL, Session.SAME_PC]:
		var advice := ConnectWords.advice(why, "26.1.2.3")
		t.ok(advice != why and advice.length() > 60 and advice.ends_with("."), why)
		t.ok(not advice in seen, why + " has its own")
		seen.append(advice)
	t.ok(ConnectWords.advice(Session.CANT_REACH, "26.1.2.3").contains("26.1.2.3"), "the address they tried")
	t.eq(ConnectWords.advice("Something new.", "26.1.2.3"), "Something new.", "a reason from a later build")

func test_cannot_reach_tries_the_firewall_first(t):
	var advice := ConnectWords.advice(Session.CANT_REACH, "26.1.2.3")
	t.ok(advice.contains(ConnectWords.FIREWALL_HELP), "where in the guide")
	t.ok(advice.find(ConnectWords.FIREWALL_HELP) < advice.find("VPN"), "before the VPN and the address")

func test_both_vpns_are_named(t):
	for words in [ConnectWords.NO_VPN, ConnectWords.advice(Session.CANT_REACH, "26.1.2.3")]:
		t.ok(words.contains("your VPN (Radmin VPN or Tailscale)"), words)

func test_losing_the_host_says_what_to_do(t):
	t.ok(ConnectWords.LOST_HOST.contains("press Try again"), "for me")
	t.ok(ConnectWords.LOST_HOST.contains("press Load and pick the latest day"), "and for the host")
	t.ok(ConnectWords.LOST_HOST.length() < 180, "in a few words")
