extends RefCounted

# The trains on the title screen, and its signs.


func test_one_train_at_a_time(t):
	var trains := TitleTrains.new()
	var gone_by := []
	for i in 36000:
		var before := trains.going
		trains.step(0.1, 20.0, 21.0)
		if trains.going != "" and before == "":
			gone_by.append(trains.going)
		if trains._trains.values().filter(func(one): return one.visible).size() > 1:
			t.ok(false, "two at once")
			break
	t.eq(gone_by[0], TitleTrains.COMMUTER, "never freight first")
	t.ok(gone_by.size() > 60 and gone_by.size() < 180, "%d in an hour" % gone_by.size())
	var freight := gone_by.count(TitleTrains.FREIGHT)
	t.ok(freight > 5 and freight < gone_by.size() / 2.0, "%d of them freight" % freight)
	trains.free()


func test_every_sign_can_be_written(t):
	for words in ["NEW", "LOAD", "CO-OP", "EXIT"] + Array(Brand.NAME.to_upper().split(" ")):
		for letter in words:
			t.ok(letter in SignLetters.LETTERS, letter)
			var image := Image.create_empty(11, 12, false, Image.FORMAT_RGBA8)
			SignLetters.paint(image, letter, Rect2i(0, 0, 11, 12), 3.0, Color.WHITE)
			t.ok(not image.get_used_rect().size == Vector2i.ZERO, letter)
