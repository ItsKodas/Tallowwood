extends "res://tests/pages_kit.gd"

# The top corner: how the day's going, money and tonight's dishes.

var tree: SceneTree = Engine.get_main_loop()


func at(phase: String, clock: float) -> float:
	return Hud.day_gone(view_in(phase).merged({"clock": clock}, true))


func test_the_sun_moves_along_the_day(t):
	t.near(at("prep", 0.0), 0.0, "the start")
	t.ok(at("prep", 50.0) < at("prep", 100.0), "getting on")
	t.near(at("prep", Tuning.PREP_SECONDS), Hud.DUSK_STARTS, "dusk starts at the mark")
	t.near(at("dusk", 0.0), Hud.DUSK_STARTS, "from either side")
	t.near(at("dusk", Tuning.DUSK_SECONDS), 1.0, "the end")

# Practice has its own clock, and the sun goes right along it.
func test_practice_has_its_own_track(t):
	t.near(at("practice", 0.0), 0.0, "the start")
	t.near(at("practice", Tuning.PRACTICE_SECONDS / 2.0), 0.5, "halfway")
	t.near(at("practice", Tuning.PRACTICE_SECONDS), 1.0, "the end")

func test_it_stays_small_and_in_the_corner(t):
	await tree.process_frame
	tree.root.size = Vector2i(1280, 720)
	var hud := Hud.new()
	tree.root.add_child(hud)
	t.eq(hud.covers(), Rect2(), "nothing before there's a game")
	var view := view_in()
	for money in [0, 40, 9999]:
		view.money = money
		hud.show_view(view, "Sam")
		var covers := hud.covers()
		t.ok(covers.end.x < 420.0 and covers.end.y < 56.0, "$%d: %s" % [money, covers])
		t.ok(covers.position.x >= 0.0 and covers.position.y >= 0.0, "on the screen")
	hud.show_view(view, "Nobody")
	t.ok(not hud.visible, "nothing for someone who isn't playing")
	hud.free()

# After the lobby, this is all that says which job I picked.
func test_my_job_is_beside_the_day(t):
	var view := view_in()
	t.eq(Hud.jobs(view, "Sam"), ["cook"], "mine")
	view.players.Sam.badge = "grower+fire+builder"
	t.eq(Hud.jobs(view, "Sam"), ["grower", "fire", "builder"], "all of mine")
	view.players.Sam.badge = CrewJobs.EVERYTHING
	t.eq(Hud.jobs(view, "Sam"), [], "on my own, every job's mine")
	for job in Goals.JOBS:
		t.ok(IconPictures.SMALL.has(LobbyWords.ICONS[job]), "a small %s" % LobbyWords.ICONS[job])
