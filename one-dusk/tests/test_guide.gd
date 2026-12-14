extends "res://tests/hands_kit.gd"

# The arrow, the E key and the goal's words in the real scene.


func test_the_arrow_points_at_the_goal_until_i_am_there(t):
	await play()
	main.crew.spot = Vector2(12.5, 7.0)
	main.crew._looking_around = 0.0
	await frames(3)
	var goal := Goals.goal(main.place.view, "Sam")
	t.eq([goal.ask, main._guide.arrow_station()], ["pick", "hill"], goal.text)
	t.eq(main._guide.goal_words(), goal.text, "with its words, as it's new")
	main._guide._goal_words.step(GoalWords.SECONDS)
	t.eq([main._guide.arrow_station(), main._guide.goal_words()], ["hill", ""], "then only the arrow")
	await go_to("hill")
	t.eq([main._guide.arrow_station(), main._guide.here().icon], ["", "tomato"], "the key takes over once I'm there")
	await press_e()
	await frames(3)
	t.eq(main._guide.arrow_station(), "chopping_board", "then the next thing")
	t.ok(main._guide.goal_words() != "", "with its words")
	await finish()

func test_the_key_hides_while_choosing_or_busy(t):
	await play()
	await go_to("wood")
	t.eq(main._guide.here().icon, "logs", "E lays a fire")
	await press_e()
	t.eq([main._guide.here(), main._guide.arrow_station()], [Here.NOTHING, ""], "the strip has its own keys, and nothing else asks for attention")
	await press(KEY_ESCAPE)
	t.eq(main._guide.here().icon, "logs", "back again")
	var box := LineEdit.new()
	main.keys.take(box)
	t.eq(main._guide.here(), Here.NOTHING, "and not while something else has the keyboard")
	box.free()
	await finish()

func test_a_new_game_forgets_the_goal(t):
	await play()
	Session.joined.emit("Sam", Vector2(12.0, 8.0), 0.0)
	t.eq([main._guide.arrow_station(), main._guide.goal_words()], ["", ""], "nothing until there's a view")
	await finish()

# Nothing else on the screen says how.
func test_it_says_how_to_walk_until_i_have(t):
	await play()
	t.ok(main._guide.shows_how_to_walk(), "I haven't moved yet")
	main.crew.spot += Vector2(Guide.WALKED, 0.0)
	await frames(3)
	t.ok(not main._guide.shows_how_to_walk(), "now I know")
	main.crew.spot -= Vector2(Guide.WALKED, 0.0)
	await frames(3)
	t.ok(not main._guide.shows_how_to_walk(), "and it doesn't come back")
	await finish()

# The mouse could be anywhere, or off the window. I'm looking at myself, having just pressed E.
func test_placing_is_explained_above_me(t):
	await play()
	main.crew.spot = Vector2(15.5, 10.5)
	await frames(3)
	main.hands.do(BuildPage.page(main.place.view, "Sam").rows[0].buttons[0].do)
	await frames(30)
	t.ok(main.placing.is_open(), "choosing a spot")
	var head: Vector2 = main._guide._head()
	var near: Array = main._guide._taken.filter(func(rect): return rect.has_area() and rect.end.y <= head.y and rect.end.y > head.y - 80.0 and absf(rect.get_center().x - head.x) < 4.0)
	t.eq(near.size(), 2, "what to click, and how to leave it, right over my head: %s from %s" % [main._guide._taken, head])
	await finish()

# A busy dusk: signs, speech, a strip or a key, the arrow, a taste and a refusal, all drawn at once.
func test_nothing_drawn_covers_anything_else(t):
	await play()
	for frame in [["shelves", ""], ["shelves", "open"], ["drop", ""], ["sauce_pot", ""]]:
		await go_to(frame[0])
		if frame[1] == "open":
			Kitchen.add_crate(Session.world, Food.make("bread"), "shelf")
			Session._has_news = true
			await frames(4)
			await press_e()
		main.hands.tell("Very savoury, quite rich, a bit sweet, a hint of bitter.")
		main.hands.refusals.say("Those won't burn together. Use four dry gum, four dry pine, or two dry pine and two green gum.")
		await frames(3)
		var taken: Array = main._guide._taken.filter(func(rect): return rect.has_area())
		t.ok(taken.size() >= 4, "%s: %d things are drawn" % [frame, taken.size()])
		for i in taken.size():
			t.ok(Rect2(Vector2.ZERO, main._guide.size).encloses(taken[i]), "%s: %s is on the screen" % [frame, taken[i]])
			for j in i:
				t.ok(taken[i] == taken[j] or not taken[i].grow(-0.5).intersects(taken[j]), "%s: %s and %s are apart" % [frame, taken[i], taken[j]])
		main.hands.close()
	await finish()

# Joining, or a vehicle pulling in, moves me before I'm drawn there.
func test_i_still_have_a_shape_the_moment_i_am_moved(t):
	await play()
	main.crew.spot = Vector2(22.5, 2.5)
	await frames(3)
	main.crew.spot = Vector2(2.0, 12.5)
	var me := main._guide._my_body()
	t.ok(me.size.y > 0.0 and me.size.y < 200.0, "head over feet: %s" % me)
	main.crew.spot = Vector2(22.5, 2.5)
	await frames(3)
	main.crew.spot = Vector2(22.5, 13.5)
	t.ok(main._guide._my_body().size.y < 200.0, "and not stretched across the yard: %s" % main._guide._my_body())
	await finish()

# A card that takes the keys is in front, and WASD types into it.
func test_the_walking_hint_waits_for_the_keys(t):
	await play()
	var card := Control.new()
	main.keys.take(card)
	t.ok(not main._guide.shows_how_to_walk(), "not while a card has them")
	main.keys.give_back(card)
	t.ok(main._guide.shows_how_to_walk(), "then it's back")
	card.free()
	await finish()
