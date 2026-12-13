# Dusk ends the moment the last diner is done, so the news about them arrives after they've left the view.
const STEP := 0.05
const SERVED := {"type": "served", "diner": 7, "dish": "parmy", "result": "hit", "says": "Beautiful."}


func view(has_people: bool) -> Dictionary:
	var vehicle := {"id": 3, "square": 2, "squares": 1, "kind": "ute", "col": false, "loose": false}
	var diner := {"id": 7, "vehicle": 3, "bench": false, "served": false, "left": false, "patience": 60.0}
	return {
		"phase": "dusk" if has_people else "pause", "builds": [], "now": 0.0,
		"yard": {"squares": 8, "orders": [], "bell": {"held": []}, "vehicles": [vehicle] if has_people else [], "diners": [diner] if has_people else []},
	}

func run_for(yard: YardLook, seconds: float) -> void:
	for i in int(seconds / STEP):
		yard._process(STEP)

func finish(yard: YardLook) -> void:
	yard.free()
	Blocks.kept.clear()


func test_the_last_diner_eats_and_goes_home(t):
	var yard := YardLook.new()
	yard.show_yard(view(true))
	run_for(yard, 0.5)
	yard.show_yard(view(false))
	run_for(yard, 0.2)
	yard.hear(SERVED)
	run_for(yard, 1.0)
	t.eq(yard.bubbles().map(func(b): return b.says), ["Beautiful."], "still here, saying so")
	run_for(yard, 40.0)
	t.eq(yard.bubbles(), [], "gone")
	var left := yard.get_children().filter(func(part): return not part.is_queued_for_deletion())
	t.eq(left.size(), 1, "and their ute too, leaving only what's built")
	finish(yard)

func test_news_about_strangers_is_ignored(t):
	var yard := YardLook.new()
	yard.hear(SERVED)
	yard.show_yard(view(false))
	yard.hear(SERVED)
	yard.hear({"type": "left_hungry", "diner": 99})
	yard.hear({"type": "drove_on", "vehicle": 99})
	t.eq(yard.bubbles(), [], "nothing to show")
	finish(yard)
