const GUIDE_PAGE := preload("res://tools/guide_page.gd")

func body(markdown: String) -> String:
	var page: String = GUIDE_PAGE.to_html(markdown)
	return page.get_slice("<body>\n", 1).get_slice("\n</body>", 0)

func test_turns_the_guide_into_a_page(t):
	t.eq(body("# Join in\n\nHello **you**.\nSame line.\n\n1. Open it.\n2. Press `Host`.\n\n- a\n- b\n\n## Next"), "\n".join([
		"<h1>Join in</h1>", "<p>Hello <strong>you</strong>. Same line.</p>",
		"<ol>", "<li>Open it.</li>", "<li>Press <code>Host</code>.</li>", "</ol>",
		"<ul>", "<li>a</li>", "<li>b</li>", "</ul>", "<h2>Next</h2>",
	]), "blocks")

func test_tables(t):
	t.eq(body("| See | Do |\n|---|---|\n| a | **b** |"), "\n".join([
		"<table>", "<tr><th>See</th><th>Do</th></tr>", "<tr><td>a</td><td><strong>b</strong></td></tr>", "</table>",
	]), "table")

func test_a_message_to_copy(t):
	t.eq(body("> Hello.\n>\n> 1. Open **it**.\n> 2. Play.\n\nAfter."), "\n".join([
		"<blockquote>", "<p>Hello.</p>", "<ol>", "<li>Open <strong>it</strong>.</li>", "<li>Play.</li>", "</ol>", "</blockquote>", "<p>After.</p>",
	]), "message")

func test_links_and_odd_characters(t):
	t.eq(body("Go to [the site](https://example.com/a) & press <Go>."), "<p>Go to <a href=\"https://example.com/a\">the site</a> &amp; press &lt;Go&gt;.</p>", "safe")

func test_the_real_guide_leaves_no_marks_behind(t):
	var page := body(FileAccess.get_file_as_string("res://HOW-TO-JOIN.md"))
	for mark in ["**", "`", "](", "\n#", "|", "&gt;"]:
		t.ok(not page.contains(mark), "left behind: " + mark)
	t.ok(page.contains("<ol>") and page.contains("<table>"), "steps and a table")

# What the guide calls things must be what the program calls them.
func test_the_real_guide_matches_the_program(t):
	var guide := FileAccess.get_file_as_string("res://HOW-TO-JOIN.md")
	t.ok(guide.contains("UDP %d" % Session.PORT), "port")
	for words in ["**Host**", "**Join**", "**Copy**", "**Copy results**", "**Try again**", "**Stop hosting**", "## It didn't work", "## " + ConnectWords.FIREWALL_HELP]:
		t.ok(guide.contains(words), words)

func test_the_real_guide_points_at_parts_it_has(t):
	var guide := FileAccess.get_file_as_string("res://HOW-TO-JOIN.md")
	for part in ["If you're the host", "Why Windows warns you", "What to send your friends", "If you missed the firewall question", "It didn't work"]:
		t.ok(guide.contains("\n## %s\n" % part), "has it: " + part)
		t.ok(guide.contains("\"%s\"" % part), "points at it: " + part)

func test_the_real_guide_says_what_the_game_notes(t):
	var guide := FileAccess.get_file_as_string("res://HOW-TO-JOIN.md")
	t.eq(guide.split("\n\n")[1], ConnectWords.EARLY_TEST % "I'll", "before anything else")

# Leaving or stopping first would lose some of the results.
func test_the_real_guide_copies_the_results_before_anyone_leaves(t):
	var guide := FileAccess.get_file_as_string("res://HOW-TO-JOIN.md")
	var for_host := guide.get_slice("## If you're the host", 1).get_slice("\n## ", 0)
	var last := -1
	for step in ["press **Copy results**", "tell everyone we're done", "Press **Stop hosting**", "delete it in Radmin VPN"]:
		t.ok(for_host.find(step) > last, "in order: " + step)
		last = for_host.find(step)
	t.ok(guide.contains("When the host says we're done, press **Leave**."), "friends wait to be told")
