extends "res://tests/playing_together.gd"

# Invite only: the host's choice reaches everyone in the game, so nobody here gives their friends a Join button.


func test_a_joiner_has_the_hosts_choice(t):
	var sam := hosting()
	t.eq([sam.invite_only, sam.is_invite_only()], [true, true], "on to start with")
	var jo := joining("Jo")
	t.eq(jo.is_invite_only(), true, "Jo hears it's on")
	var told := [0]
	jo.invite_only_changed.connect(func(): told[0] += 1)
	sam.set_invite_only(false)
	run_until(func(): return not jo.is_invite_only())
	t.eq([sam.is_invite_only(), jo.is_invite_only(), told[0] > 0], [false, false, true], "turned off, Jo hears it straight away")
	var al := joining("Al")
	t.eq(al.is_invite_only(), false, "someone new hears it's off when they come in")
	sam.set_invite_only(true)
	run_until(func(): return jo.is_invite_only() and al.is_invite_only())
	t.eq([jo.is_invite_only(), al.is_invite_only()], [true, true], "and on again")


func test_a_joiners_own_setting_is_kept_for_when_they_host(t):
	var sam := hosting()
	sam.set_invite_only(false)
	var jo := pc("Jo")
	jo.invite_only = true
	let_in(jo, "Jo")
	t.eq([jo.is_invite_only(), jo.invite_only], [false, true], "the host's goes, and Jo's own is still there")
	jo.leave()
	t.eq(jo.is_invite_only(), true, "after leaving it's Jo's own again")


func test_the_host_alone_says(t):
	hosting()
	var jo := joining("Jo")
	t.eq(Messages.KINDS.invite_only.from, [Messages.FROM_HOST], "a player can't send it")
	jo.set_invite_only(false)
	t.eq(jo.is_invite_only(), true, "a joiner turning theirs off changes nothing here")


func test_the_message_goes_both_ways_and_is_only_ever_true_or_false(t):
	for on in [true, false]:
		t.eq(Messages.open(Messages.pack("invite_only", {"on": on}), Messages.FROM_HOST), {"on": on}, "%s" % on)
	t.eq(Messages.open(Messages.pack("invite_only", {"on": 1}), Messages.FROM_HOST), null, "not a number")
	t.eq(Messages.open(Messages.pack("invite_only", {"on": "yes"}), Messages.FROM_HOST), null, "nor words")
	t.eq(Messages.open(Messages.pack("invite_only", {}), Messages.FROM_HOST), null, "nor nothing")
	t.eq(Messages.open(Messages.pack("invite_only", {"on": true}), Messages.FROM_PLAYER), null, "and never from a player")
