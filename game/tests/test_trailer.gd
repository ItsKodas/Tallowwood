extends RefCounted

# The trailer's song cut and shot list (tools/trailer). The scene scripts come in later tasks.

const Cut := preload("res://tools/trailer/cut.gd")
const Shots := preload("res://tools/trailer/shots.gd")

const LINES := ["Grab your mates", "Clear the bush. Plant. Build.", "Open a roadside stall", "Lose track of the days",
		"Feed the dusk rush", "Wait out the storm together"]


# Where the opening piece ends, in trailer seconds (the trailer's 0 plays the song from FIRST_BEAT).
func _join() -> float:
	return Cut.FIRST_END - Cut.FIRST_BEAT


func _first_days() -> int:
	for i in Shots.SHOTS.size():
		if Shots.SHOTS[i].scene == "days":
			return i
	return -1


func _start_of(index: int) -> float:
	var at := 0.0
	for i in index:
		at += Cut.seconds(Shots.SHOTS[i].bars)
	return at


func test_trailer_is_ninety_seconds(t):
	var length: float = Shots.length()
	t.ok(length >= 88.0 and length <= 92.0, "%s seconds" % length)


func test_join_is_on_the_cut(t):
	t.ok(_first_days() >= 0, "there's a days shot")
	t.ok(absf(_start_of(_first_days()) + Cut.FIRST_BEAT - Cut.FIRST_END) < 0.02, "the days start at %s, the song's opening ends at %s" % [_start_of(_first_days()), _join()])


func test_joins_are_on_bar_lines(t):
	for song_time in [Cut.FIRST_END, Cut.SECOND_FROM]:
		var off: float = fposmod(song_time - Cut.FIRST_BEAT, Cut.bar())
		t.ok(minf(off, Cut.bar() - off) < 0.05, "%s is %s off a bar line" % [song_time, off])
	t.ok(Cut.FIRST_END > 38.0 and Cut.FIRST_END < 42.0, "the opening ends near 40 seconds")


func test_pieces_at(t):
	var length: float = Shots.length()
	var start: Array = Cut.pieces_at(0.0, length)
	t.eq(start.size(), 1, "one piece at the start")
	t.ok(absf(start[0].position - Cut.FIRST_BEAT) < 0.001, "starts on the first bar line")
	t.eq(start[0].volume, 1.0, "starts at full volume")
	t.eq(Cut.pieces_at(_join() - 1.0, length).size(), 1, "one piece before the join")
	var inside: Array = Cut.pieces_at(_join(), length)
	t.eq(inside.size(), 2, "two pieces at the join")
	t.ok(absf(inside[0].position - Cut.FIRST_END) < 0.001, "the first is at the end of its piece")
	t.ok(absf(inside[1].position - Cut.SECOND_FROM) < 0.001, "the second is at its start")
	for at in [_join() - Cut.CROSSFADE * 0.49, _join(), _join() + Cut.CROSSFADE * 0.49]:
		var two: Array = Cut.pieces_at(at, length)
		t.eq(two.size(), 2, "two pieces at %s" % at)
		t.ok(absf(two[0].volume * two[0].volume + two[1].volume * two[1].volume - 1.0) < 0.001, "equal power at %s" % at)
	var after: Array = Cut.pieces_at(_join() + 1.0, length)
	t.eq(after.size(), 1, "one piece after the window")
	t.ok(absf(after[0].position - (Cut.SECOND_FROM + 1.0)) < 0.01, "a second in, at %s" % after[0].position)
	t.eq(after[0].volume, 1.0)
	t.ok(Cut.pieces_at(length - 0.01, length)[0].volume < 0.05, "the end has faded out")
	var at := 0.0
	while at <= length:
		for piece in Cut.pieces_at(at, length):
			t.ok(piece.volume >= 0.0 and piece.volume <= 1.0, "volume %s at %s" % [piece.volume, at])
		at += 0.05


func test_second_piece_fits_in_the_song(t):
	# The trailer plays the whole WAV; the second piece has to end, faded, before its end.
	var length: float = Shots.length()
	var end: float = Cut.pieces_at(length, length)[0].position
	t.ok(end <= Cut.SONG_LENGTH - Cut.FADE_OUT, "the end is at %s of %s seconds" % [end, Cut.SONG_LENGTH])


func test_text_lines(t):
	var said := []
	for shot in Shots.SHOTS:
		if shot.text != "":
			said.append(shot.text)
	t.eq(said, LINES)


func test_cameras(t):
	for shot in Shots.SHOTS:
		var camera: Dictionary = shot.camera
		t.ok(camera.turn >= 0 and camera.turn <= 7, "%s turn" % shot.scene)
		t.ok(camera.zoom >= 0 and camera.zoom < PixelScreen.ZOOMS.size(), "%s zoom" % shot.scene)
		t.ok(camera.drift is Vector2, "%s drift" % shot.scene)


func test_shot_at(t):
	t.eq(Shots.shot_at(0.0).index, 0)
	t.eq(Shots.shot_at(_join() + 0.01).index, _first_days())
	var last: Dictionary = Shots.shot_at(Shots.length())
	t.eq(last.index, Shots.SHOTS.size() - 1, "the fade out stays on the last shot")
	var second: Dictionary = Shots.shot_at(Cut.seconds(Shots.SHOTS[0].bars) + 0.5)
	t.eq(second.index, 1)
	t.ok(absf(second.into - 0.5) < 0.001, "into the shot")
