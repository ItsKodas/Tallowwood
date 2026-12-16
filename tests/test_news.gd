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


# The phone stands in the middle, so news goes beside it rather than over its Close button.
func test_beside_the_phone(t):
	# The smallest real window, with a unit to each pixel, so words are as big as they would be.
	var root: Window = Engine.get_main_loop().root
	var was := [root.size, root.content_scale_size]
	root.size = Vector2i(UiSize.LEAST_ROOM)
	root.content_scale_size = Vector2i(UiSize.LEAST_ROOM)
	var news := News.new()
	news.set_anchors_preset(Control.PRESET_TOP_LEFT)
	news.size = Vector2(UiSize.LEAST_ROOM)
	news.beside = 730.0
	news.say("Hollow Hill: Rocks are on the way, and here's a good deal more to say so it wraps.")
	var box := news._size_of(news._lines[0])
	var left := news.left_of(box)
	t.ok(left >= 730.0 + News.MARGIN, "right of the phone: %s" % left)
	t.ok(left + box.x <= news.size.x - News.MARGIN, "and still on the screen: %s" % (left + box.x))
	news.beside = 0.0
	t.eq(news.left_of(box), ((news.size.x - box.x) / 2.0), "in the middle with no phone")
	news.free()
	root.size = was[0]
	root.content_scale_size = was[1]
