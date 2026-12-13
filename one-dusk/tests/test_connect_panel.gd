func gone(names: Array) -> Dictionary:
	var out := {}
	for player in names:
		out[player] = {"here": false}
	return out

func test_who_left(t):
	var conditions := {"Sam": {"here": true}}.merged(gone(["Alex", "Jo", "Kit", "Ash", "Robin"]))
	t.eq(ConnectPanel.who_left(conditions, {"Sam": {}}), ["Alex", "Jo", "Kit", "Ash", "Robin"], "everyone who left")
	t.eq(ConnectPanel.who_left(conditions, {"Sam": {}, "Jo": {}}), ["Alex", "Kit", "Ash", "Robin"], "not Jo, who is just back")

# Whatever is in it, Copy results and Stop hosting must stay on the window.
func test_the_buttons_never_leave_the_window(t):
	var tree: SceneTree = Engine.get_main_loop()
	var window_height: int = ProjectSettings.get_setting("display/window/size/viewport_height")
	var crew := {}
	for i in 6:
		crew["Somebody %d" % i] = Looks.clean({"name": "Somebody %d" % i})
	for addresses in [
		["203.0.113.41", "203.0.113.42", "192.168.100.200", "192.168.156.101"],
		["172.31.132.101", "192.168.100.200", "192.168.156.101", "192.168.157.101"],
		["26.12.34.56", "100.101.102.103", "192.168.100.200", "192.168.156.101"],
		[],
	]:
		for how_many_left in [0, 12]:
			var panel := ConnectPanel.new()
			panel.theme = PlainLook.theme()
			tree.root.add_child(panel)
			Session.me = "Somebody 0"
			Session._peer_of = {"Somebody 0": Link.HOST}
			Session.looks = crew
			Session.conditions = gone(range(how_many_left).map(func(i): return "Friend %d" % i))
			panel.show_people()
			panel._addresses_changed(PcAddresses.sorted(addresses))
			# Words that run over several lines only know their height once they've been laid out.
			for i in 5:
				await tree.process_frame
			var bottom: float = panel.size.y + 2 * ConnectPanel.MARGIN
			t.ok(bottom <= window_height, "%d of %d, %d left, %s" % [bottom, window_height, how_many_left, addresses])
			t.eq(panel._people.get_child_count(), crew.size() + how_many_left, "everyone is in the list")
			t.eq(panel._people.get_parent().size.y >= panel._people.size.y, how_many_left == 0, "six fit, and only more than that scrolls")
			Session.leave()
			panel.free()

func test_firewall_help_until_somebody_gets_in(t):
	var sam := {"Sam": {"here": true}}
	t.ok(ConnectPanel.is_nobody_in_yet({}, {"Sam": {}}), "just started")
	t.ok(ConnectPanel.is_nobody_in_yet(sam, {"Sam": {}}), "still alone")
	t.ok(not ConnectPanel.is_nobody_in_yet(sam, {"Sam": {}, "Jo": {}}), "Jo is in")
	t.ok(not ConnectPanel.is_nobody_in_yet(sam.merged(gone(["Jo"])), {"Sam": {}}), "Jo got in once, so it isn't the firewall")
