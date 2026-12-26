extends RefCounted

# The trailer's shots, in order, each as long as its bars of the song (cut.gd). To change the trailer, change this list. Each scene is
# a script in scenes/ with the shot's name. The cameras are the turn and zoom each scene starts with; the scenes say where.
#
# What the song does where: it's far off for the 2.5 bars of "highway", and opens up until it's all there on "kitchen". Everything
# after counts from there. Full energy for 4 bars, from "kitchen", then it stops dead, on "bush". 11 bars in, on "bakery", it goes
# round again. It takes a breath on "sundown" (bar 19) and is at its loudest for the 7 bars of the rush. From "fire" (bar 27)
# it's hits, and the last note rings from 4 bars into that.

const Cut := preload("res://tools/trailer/cut.gd")

# camera: turn is the view's eighth-turns (0 to 7), zoom the step of PixelScreen.zooms(), drift the tiles the view moves over
# the shot, across and down the screen as the shot starts (x to the right, y down). A text carries on over the cut when the
# next shot has the same one. reads is how many bars a text shows for, when that isn't the whole shot.
const SHOTS: Array[Dictionary] = [
	{"scene": "highway", "bars": 2.5, "text": "", "camera": {"turn": 0, "zoom": 0, "drift": Vector2.ZERO}},
	{"scene": "kitchen", "bars": 2.5, "text": "Run a truck stop with your mates", "camera": {"turn": 0, "zoom": 0, "drift": Vector2(0.4, 0)}},
	{"scene": "dusk", "bars": 1.5, "text": "", "camera": {"turn": 0, "zoom": 4, "drift": Vector2(1.5, 0)}},
	{"scene": "bush", "bars": 1.5, "text": "It starts with a patch of bush", "camera": {"turn": 0, "zoom": 2, "drift": Vector2(0.6, 0)}},
	{"scene": "clearing", "bars": 2.0, "text": "Clear it together", "camera": {"turn": 0, "zoom": 1, "drift": Vector2(0.6, 0)}},
	{"scene": "walls", "bars": 3.5, "text": "Build it a wall at a time", "camera": {"turn": 0, "zoom": 2, "drift": Vector2(0.4, 0)}},
	{"scene": "bakery", "bars": 1.5, "text": "Sell whatever you like", "camera": {"turn": 0, "zoom": 1, "drift": Vector2(0.4, 0)}},
	{"scene": "garden", "bars": 1.5, "text": "Sell whatever you like", "camera": {"turn": 0, "zoom": 1, "drift": Vector2(0.4, 0)}},
	{"scene": "stall", "bars": 1.0, "text": "Sell whatever you like", "camera": {"turn": 0, "zoom": 0, "drift": Vector2(0.4, 0)}},
	{"scene": "town", "bars": 1.5, "text": "Go into town", "camera": {"turn": 4, "zoom": 2, "drift": Vector2(0.5, 0)}},
	{"scene": "mine", "bars": 1.5, "text": "Dig your own mine", "camera": {"turn": 2, "zoom": 0, "drift": Vector2(0.3, 0)}},
	{"scene": "metal", "bars": 1.0, "text": "Make your own tools", "camera": {"turn": 0, "zoom": 0, "drift": Vector2(0.3, 0)}},
	{"scene": "sundown", "bars": 1.0, "text": "Then the sun goes down", "camera": {"turn": 6, "zoom": 5, "drift": Vector2(0.4, 0)}},
	{"scene": "rush_in", "bars": 1.0, "text": "And everyone turns up hungry", "camera": {"turn": 7, "zoom": 4, "drift": Vector2(0.6, 0)}},
	{"scene": "rush_kitchen", "bars": 3.0, "text": "And everyone turns up hungry", "camera": {"turn": 6, "zoom": 0, "drift": Vector2(0.4, 0)}},
	{"scene": "rush_deck", "bars": 2.0, "text": "", "camera": {"turn": 0, "zoom": 1, "drift": Vector2(0.6, 0)}},
	{"scene": "rush_all", "bars": 1.0, "text": "", "camera": {"turn": 4, "zoom": 5, "drift": Vector2(1.6, 0)}},
	{"scene": "fire", "bars": 4.3, "text": "Better with friends", "reads": 2.0, "camera": {"turn": 0, "zoom": 1, "drift": Vector2(0.6, 0)}},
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
		# The clock adds up frames, so it can be a hair short of the cut.
		if t < end - 0.001 or i == SHOTS.size() - 1:
			return {"index": i, "into": maxf(t - start, 0.0)}
		start = end
	return {"index": 0, "into": 0.0}


# The shot's text and how long it's up from the start of this shot. One that carries on into the next shot lasts to the end of that
# one too, and one carried on from the last shot is already up.
static func text_of(index: int) -> Dictionary:
	var shot: Dictionary = SHOTS[index]
	var lasts: float = shot.get("reads", shot.bars)
	for next in range(index + 1, SHOTS.size()):
		if shot.text == "" or SHOTS[next].text != shot.text:
			break
		lasts += SHOTS[next].bars
	return {"text": shot.text, "seconds": Cut.seconds(lasts), "carries_on": index > 0 and shot.text != "" and SHOTS[index - 1].text == shot.text}
