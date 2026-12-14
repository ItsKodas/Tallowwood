extends RefCounted

# Where the arrow goes, which way it points, and when the goal's words show.

const SCREEN := Vector2(1280, 720)
const ME := Vector2(640, 360)


func place(target: Vector2, from := ME) -> Dictionary:
	return ArrowPlace.point(target, from, SCREEN)


func test_over_something_in_sight_it_points_down(t):
	var found := place(Vector2(900, 300))
	t.eq([found.tip, found.toward], [Vector2(900, 300), Vector2.DOWN], "right on top of it")

func test_out_of_sight_it_waits_at_the_edge_and_points_there(t):
	for one in [[Vector2(3000, 360), Vector2.RIGHT], [Vector2(-900, 360), Vector2.LEFT], [Vector2(640, 2000), Vector2.DOWN], [Vector2(640, -900), Vector2.UP],
			[Vector2(2000, 1400), Vector2(1, 1)], [Vector2(-900, -900), Vector2(-1, -1)], [Vector2(-900, 1800), Vector2(-1, 1)], [Vector2(2000, -900), Vector2(1, -1)]]:
		var found := place(one[0])
		t.eq(found.toward, one[1], "towards %s" % one[0])
		t.ok(Rect2(Vector2.ZERO, SCREEN).has_point(found.tip), "on the screen: %s" % found.tip)
		var edge := Rect2(Vector2.ZERO, SCREEN).grow(-ArrowPlace.INSET)
		t.ok(not edge.grow(-1.0).has_point(found.tip), "at the edge: %s" % found.tip)
		t.ok(absf((found.tip - ME).angle_to(one[0] - ME)) < 0.01, "on the way there from me")

func test_standing_in_a_corner_myself(t):
	var found := place(Vector2(-300, -300), Vector2(5, 5))
	t.ok(Rect2(Vector2.ZERO, SCREEN).has_point(found.tip), "still on the screen: %s" % found.tip)

func test_all_of_it_fits_whichever_way_it_points(t):
	for toward in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		for each in [3.0, 2.0]:
			var parts := ArrowPlace.parts(Vector2(600, 300), toward, each)
			t.ok(not parts.arrow.grow(-0.01).intersects(parts.icon), "the icon is beside the arrow, %s" % toward)
			var tip: Vector2 = Vector2(600, 300) - parts.arrow.get_center()
			t.ok(tip.dot(toward) > 0.0, "and the arrow ends at the tip")
	for target in [Vector2(3000, 360), Vector2(-900, 360), Vector2(640, 2000), Vector2(640, -900), Vector2(2000, 1400), Vector2(-900, -900)]:
		var found := place(target)
		var parts := ArrowPlace.parts(found.tip, found.toward, 3.0)
		for part in parts.values():
			t.ok(Rect2(Vector2.ZERO, SCREEN).encloses(part), "%s for %s" % [part, target])

func test_words_show_for_a_moment_when_the_goal_changes(t):
	var words := GoalWords.new()
	words.hear("Pick tomatoes.")
	t.eq(words.showing(), "Pick tomatoes.", "new")
	words.step(GoalWords.SECONDS - 0.1)
	words.hear("Pick tomatoes.")
	t.eq(words.showing(), "Pick tomatoes.", "nearly done")
	words.step(0.2)
	t.eq(words.showing(), "", "quiet again")
	words.hear("Pick tomatoes.")
	t.eq(words.showing(), "", "the same goal says nothing")
	words.hear("Stir the sauce.")
	t.eq(words.showing(), "Stir the sauce.", "a new one does")
	words.forget()
	words.hear("Stir the sauce.")
	t.eq(words.showing(), "Stir the sauce.", "and so does a new game")
