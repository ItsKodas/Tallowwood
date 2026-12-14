# Whether anyone has got in yet, which decides if the host is told about the firewall.

const HERE := {"here": true}
const GONE := {"here": false}


func test_nobody_in_yet(t):
	t.ok(Invite.is_nobody_in_yet({"Sam": HERE}, {"Sam": {}}), "only the host")
	t.ok(not Invite.is_nobody_in_yet({"Sam": HERE, "Jo": HERE}, {"Sam": {}, "Jo": {}}), "Jo's in")
	t.ok(not Invite.is_nobody_in_yet({"Sam": HERE, "Jo": GONE}, {"Sam": {}}), "Jo got in and left, so the firewall's fine")

func test_who_left(t):
	t.eq(Invite.who_left({"Sam": HERE, "Jo": GONE, "Kit": GONE}, {"Sam": {}, "Kit": {}}), ["Jo"], "gone for good, not dropped out")
