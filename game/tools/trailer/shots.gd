extends RefCounted

# The trailer's shots, in order, each as long as its bars of the song. The first five come to the opening piece's 15 bars, so
# the music's join falls on the cut to the time-lapse. To change the trailer, change this list. Each scene is a script in
# scenes/ with the shot's name. The cameras are where each scene starts; the scenes tune them.
#
# The end carries on from the storm with no cut (scenes/end.gd is the storm's scene, set up as the storm shot left it), so the
# two change together: keep the storm right before the end, with the same turn and zoom, and its drift at the same pace.

const Cut := preload("res://tools/trailer/cut.gd")

# camera: turn is the view's eighth-turns (0 to 7), zoom the step of PixelScreen.zooms(), drift the tiles the view moves over
# the shot, across and down the screen as the shot starts (x to the right, y down).
const SHOTS: Array[Dictionary] = [
	{"scene": "mountains", "bars": 2.0, "text": "", "camera": {"turn": 0, "zoom": 1, "drift": Vector2.ZERO}},
	{"scene": "arrive", "bars": 2.0, "text": "Grab your mates", "camera": {"turn": 3, "zoom": 1, "drift": Vector2(0, 1.5)}},
	{"scene": "clearing", "bars": 3.0, "text": "Clear the bush. Plant. Build.", "camera": {"turn": 0, "zoom": 1, "drift": Vector2(0.8, 0)}},
	{"scene": "stall", "bars": 4.0, "text": "Open a roadside stall", "camera": {"turn": 7, "zoom": 0, "drift": Vector2(0.6, 0)}},
	{"scene": "first_dusk", "bars": 4.0, "text": "", "camera": {"turn": 7, "zoom": 1, "drift": Vector2(0, 0)}},
	{"scene": "days", "bars": 8.0, "text": "Lose track of the days", "camera": {"turn": 7, "zoom": 2, "drift": Vector2.ZERO}},
	{"scene": "rush", "bars": 4.0, "text": "Feed the dusk rush", "camera": {"turn": 0, "zoom": 1, "drift": Vector2(0.5, 0)}},
	{"scene": "storm", "bars": 4.0, "text": "Wait out the storm together", "camera": {"turn": 6, "zoom": 0, "drift": Vector2(0.4, 0)}},
	{"scene": "end", "bars": 3.0, "text": "", "camera": {"turn": 6, "zoom": 0, "drift": Vector2(0.3, 0)}},
]


# The trailer's length: the shots, then the fade out of the song.
static func length() -> float:
	var bars := 0.0
	for shot in SHOTS:
		bars += shot.bars
	return Cut.seconds(bars) + Cut.FADE_OUT


# Which shot plays at trailer time `t`, and how far into it. After the last shot, the fade out stays on the last.
static func shot_at(t: float) -> Dictionary:
	var start := 0.0
	for i in SHOTS.size():
		var end := start + Cut.seconds(SHOTS[i].bars)
		if t < end or i == SHOTS.size() - 1:
			return {"index": i, "into": maxf(t - start, 0.0)}
		start = end
	return {"index": 0, "into": 0.0}
