extends RefCounted

# Alerts over the hotbar.


func test_bounces_up_and_settles(t):
	t.ok(News.bounce(0.0) > 20.0, "it comes from below")
	t.ok(range(40).any(func(i): return News.bounce(i * 0.02) < -4.0), "goes over")
	t.ok(absf(News.bounce(1.2)) < 0.5, "and settles")
	t.eq([News.flash(0.0), News.flash(News.FLASH_SECONDS)], [1.0, 0.0], "")


func test_said_again(t):
	var news := News.new()
	news.say("No room", 2.5)
	news._process(1.0)
	news.say("Someone is here")
	news.say("No room", 2.5)
	t.eq([news.showing(), news._lines[0].age], [["No room", "Someone is here"], 0.0], "once, and it bounces again")
	for i in 20:
		news.say("Struggling", 0.3)
		news._process(0.05)
	t.ok(news._lines[-1].age > 0.9, "what's still going on only bounces once")
	for i in 100:
		news._process(0.1)
	t.eq(news.showing(), [], "")
	news.free()
