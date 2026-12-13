func gone(names: Array) -> Dictionary:
	var out := {}
	for player in names:
		out[player] = {"here": false}
	return out

func test_who_left(t):
	var conditions := {"Sam": {"here": true}}.merged(gone(["Alex", "Jo", "Kit", "Ash", "Robin"]))
	t.eq(ConnectPanel.who_left(conditions, {"Sam": {}}), ["Alex", "Jo", "Kit", "Ash", "Robin"], "everyone who left")
	t.eq(ConnectPanel.who_left(conditions, {"Sam": {}, "Jo": {}}), ["Alex", "Kit", "Ash", "Robin"], "not Jo, who is just back")

func test_a_long_list_scrolls_instead_of_pushing_the_buttons_away(t):
	var tree: SceneTree = Engine.get_main_loop()
	# Controls only measure themselves once the window is running.
	await tree.process_frame
	var panel := ConnectPanel.new()
	tree.root.add_child(panel)
	var heights := []
	for how_many in [1, 2, 12]:
		Session.looks = {"Sam": Looks.clean({"name": "Sam"})}
		Session.conditions = gone(range(how_many).map(func(i): return "Friend %d" % i))
		panel.show_people()
		t.eq(panel._people.get_child_count(), 1 + how_many, "everyone is in the list")
		heights.append(panel._list.custom_minimum_size.y)
	Session.leave()
	panel.free()
	t.ok(heights[0] > 0.0 and heights[1] > heights[0], "as tall as it needs to be: %s" % [heights])
	t.eq(heights[2], ConnectPanel.MOST_LIST_HEIGHT, "but no taller than this")

func test_firewall_help_until_somebody_gets_in(t):
	var sam := {"Sam": {"here": true}}
	t.ok(ConnectPanel.is_nobody_in_yet({}, {"Sam": {}}), "just started")
	t.ok(ConnectPanel.is_nobody_in_yet(sam, {"Sam": {}}), "still alone")
	t.ok(not ConnectPanel.is_nobody_in_yet(sam, {"Sam": {}, "Jo": {}}), "Jo is in")
	t.ok(not ConnectPanel.is_nobody_in_yet(sam.merged(gone(["Jo"])), {"Sam": {}}), "Jo got in once, so it isn't the firewall")
