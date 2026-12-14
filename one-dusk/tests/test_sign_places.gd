# Two people from one vehicle stand about 21 pixels apart, and a sign is 39 wide.
const SCREEN := Vector2(1280, 720)
const SIZE := Vector2(39, 45)


func sign_at(x: float, y: float, urgent := false) -> Dictionary:
	return {"head": Vector2(x, y), "size": SIZE, "urgent": urgent}

func home(x: float, y: float) -> Rect2:
	return Rect2(Vector2(x - SIZE.x / 2.0, y - SIZE.y), SIZE)

func check_apart(t, placed: Array, what: String) -> void:
	for i in placed.size():
		t.ok(Rect2(Vector2.ZERO, SCREEN).encloses(placed[i].rect), "%s: %d is on the screen" % [what, placed[i].index])
		for j in i:
			t.ok(not placed[i].rect.intersects(placed[j].rect), "%s: %d and %d are apart" % [what, placed[i].index, placed[j].index])


func test_one_sign_sits_over_its_head(t):
	t.eq(SignPlaces.lay_out([sign_at(400, 300)], SCREEN, []), [{"index": 0, "rect": home(400, 300)}], "right above")

func test_neighbors_signs_are_nudged_apart(t):
	var placed := SignPlaces.lay_out([sign_at(400, 300), sign_at(421, 310)], SCREEN, [])
	check_apart(t, placed, "two")
	for sign in placed:
		var head: float = [400.0, 421.0][sign.index]
		t.ok(sign.rect.position.x - 4.0 <= head and head <= sign.rect.end.x + 4.0, "%d is still over its own head" % sign.index)
	placed.sort_custom(func(a, b): return a.index < b.index)
	t.ok(placed[0].rect.position.x < placed[1].rect.position.x, "in the same order as their heads")

func test_urgent_signs_stay_put_and_go_on_top(t):
	for urgent in 2:
		var signs := [sign_at(400, 300, urgent == 0), sign_at(421, 310, urgent == 1)]
		var placed := SignPlaces.lay_out(signs, SCREEN, [])
		t.eq(placed[-1].index, urgent, "drawn last")
		t.eq(placed[-1].rect, home(signs[urgent].head.x, signs[urgent].head.y), "right above their head")

func test_a_full_yard_of_signs(t):
	var signs := []
	for i in 14:
		signs.append(sign_at(500 + (i % 7) * 21, 280 + (i / 7) * 25, i % 3 == 0))
	var placed := SignPlaces.lay_out(signs, SCREEN, [])
	t.eq(placed.size(), 14, "all of them")
	check_apart(t, placed, "fourteen")

func test_signs_just_past_the_edge_are_kept(t):
	for head in [Vector2(-20, 300), Vector2(1300, 300), Vector2(600, 10), Vector2(600, 750)]:
		var placed := SignPlaces.lay_out([sign_at(head.x, head.y)], SCREEN, [])
		t.eq(placed.size(), 1, "kept at %s" % head)
		check_apart(t, placed, str(head))

func test_anyone_well_off_the_screen_is_skipped(t):
	for head in [Vector2(-300, 300), Vector2(1600, 300), Vector2(600, -200), Vector2(600, 1000)]:
		t.eq(SignPlaces.lay_out([sign_at(head.x, head.y, true)], SCREEN, []), [], "nothing for %s" % head)

func test_signs_keep_off_the_prompt(t):
	var prompt := Rect2(1000, 650, 270, 60)
	var placed := SignPlaces.lay_out([sign_at(1100, 690)], SCREEN, [prompt])
	t.ok(not placed[0].rect.intersects(prompt), "moved")
	check_apart(t, placed, "beside the prompt")

func test_words_move_up_past_signs_or_down_at_the_top(t):
	var sign := Rect2(400, 300, 39, 45)
	var words := SignPlaces.find_room(Rect2(350, 290, 200, 30), [sign], SCREEN)
	t.ok(words.end.y <= sign.position.y, "up")
	t.eq(words.position.x, 350.0, "not sideways")
	var high := Rect2(400, 12, 39, 45)
	words = SignPlaces.find_room(Rect2(350, 20, 200, 30), [high], SCREEN)
	t.ok(words.position.y >= high.end.y, "no room above, so down")

func test_speech_goes_beside_its_sign_when_there_is_no_room_above(t):
	var sign := Rect2(600, 10, 39, 45)
	var words := SignPlaces.nearest_free(Rect2(500, -40, 240, 40), [sign], SCREEN)
	check_apart(t, [{"index": 0, "rect": words}], "speech")
	t.ok(not words.intersects(sign), "off the sign")
	t.ok(words.position.y < sign.end.y, "beside it, and not down over anyone's face")
	var low := Rect2(600, 300, 39, 45)
	t.eq(SignPlaces.nearest_free(Rect2(500, 257, 240, 40), [low], SCREEN), Rect2(500, 257, 240, 40), "above it when there's room")
