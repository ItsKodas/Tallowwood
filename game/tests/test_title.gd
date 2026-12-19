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
	for words in ["NEW", "LOAD", "CO-OP", "EXIT", "SETTINGS"]:
		for letter in words:
			t.ok(letter in SignLetters.LETTERS, letter)
			var image := Image.create_empty(11, 12, false, Image.FORMAT_RGBA8)
			SignLetters.paint(image, letter, Rect2i(0, 0, 11, 12), 3.0, Color.WHITE)
			t.ok(not image.get_used_rect().size == Vector2i.ZERO, letter)


func test_the_name_can_be_written(t):
	var name := Brand.NAME.to_upper()
	for letter in name:
		t.ok(letter in Wordmark.LETTERS, letter)
	var picture := TitleSign.picture()
	t.eq(picture.get_size(), TitleSign.size(), "the picture's the size it says")
	t.eq(picture.get_used_rect().size, picture.get_size(), "nothing wasted round it")


func test_two_ws_stay_apart(t):
	# Between the Ws there's a wider gap than between other letters, and it goes all the way down.
	var cell := 1
	var picture := Wordmark.picture("WW", cell)
	var outline := maxi(1, cell / 2)
	var gap_at: int = outline + Wordmark.LETTERS.W[0].length() * cell
	for y in Wordmark.ROWS * cell:
		for x in Wordmark.DOUBLE_GAP * cell:
			var color := picture.get_pixel(gap_at + x, y + outline)
			t.ok(not color in Wordmark.FILL and color != Wordmark.LIGHT, "no letter in the gap at %d, %d" % [x, y])


func test_the_name_fits_the_narrowest_title(t):
	t.ok(TitleSign.size().x < TitleView.COLUMNS - 20, "%d across" % TitleSign.size().x)


func test_the_name_sits_halfway_down_to_the_trees(t):
	for rows in [240, 260, 320, 480]:
		var top := TitleView.sign_top(rows)
		var above := top
		var below := TitleView.treeline(rows) - top - TitleSign.size().y
		t.ok(absi(above - below) <= 1, "%d rows: %d above, %d below" % [rows, above, below])
		t.ok(top >= TitleView.SIGN_TOP, "%d rows: not off the top" % rows)


func test_the_name_fits_a_narrow_loading_screen(t):
	var across: float = Loading.SIGN.get_width() / PixelScreen.SHRINK
	# The narrowest window, where a small pixel would be 3 of the window's pixels.
	var pixel := Loading.name_pixel(740.0, 3.0, 1.0)
	t.ok(across * pixel <= 740.0 * Loading.FITS, "%d wide" % (across * pixel))
	t.eq(pixel, roundf(pixel), "whole pixels, so the letters stay crisp")
	t.eq(Loading.name_pixel(1920.0, 3.0, 1.0), 3.0, "the usual size when there's room")
