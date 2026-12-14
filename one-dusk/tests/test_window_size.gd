# The window is measured in pixels, so a very sharp screen needs a bigger one.

const SMALL := Vector2i(1280, 720)


func test_how_much_bigger(t):
	t.eq(WindowSize.bigger_by(96, SMALL, Vector2i(1920, 1040)), 1.0, "an ordinary screen")
	t.eq(WindowSize.bigger_by(192, SMALL, Vector2i(3840, 2080)), 2.0, "twice as sharp")
	t.near(WindowSize.bigger_by(192, SMALL, Vector2i(1920, 1040)), 1.3, "never past the edges")
	t.eq(WindowSize.bigger_by(192, SMALL, Vector2i(1280, 720)), 1.0, "and never smaller")
	t.eq(WindowSize.bigger_by(192, SMALL, Vector2i.ZERO), 1.0, "if Windows won't say")
