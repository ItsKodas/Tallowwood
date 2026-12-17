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


func test_song_at(t):
	var length: float = Shots.length()
	var start: Dictionary = Cut.song_at(0.0, length)
	t.ok(absf(start.position - Cut.FIRST_BEAT) < 0.001 and not start.second, "starts on the first bar line")
	t.eq(start.volume, 1.0, "starts at full volume")
	var after: Dictionary = Cut.song_at(_join() + 1.0, length)
	t.ok(after.second, "the second piece plays after the join")
	t.ok(absf(after.position - (Cut.SECOND_FROM + 1.0)) < 0.01, "a second in, at %s" % after.position)
	t.ok(not Cut.song_at(_join() - 1.0, length).second, "the first piece plays before it")
	t.ok(Cut.song_at(length - 0.01, length).volume < 0.05, "the end has faded out")
	t.ok(Cut.song_at(_join(), length).volume < 0.5, "the join dips for the crossfade")
	t.eq(Cut.song_at(_join() + 1.0, length).volume, 1.0, "full volume a second after it")
	var at := 0.0
	while at <= length:
		var said: Dictionary = Cut.song_at(at, length)
		t.ok(said.volume >= 0.0 and said.volume <= 1.0, "volume %s at %s" % [said.volume, at])
		at += 0.05


func test_second_piece_fits_in_the_song(t):
	# The game plays the first 137.7 seconds of the song; the second piece has to end inside that.
	var length: float = Shots.length()
	t.ok(Cut.song_at(length, length).position < 137.0, "the end is at %s in the song" % Cut.song_at(length, length).position)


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
