extends RefCounted

# Which song plays when.

const SIGN := {"what": "sign", "cell": Vector2i(22, 1), "turn": 0, "left": 0, "sells": ["wood"]}


# Nothing can play outside the game itself.
class Quiet extends Music:
	func play(name: String) -> void:
		_other_for = 0.0
		track = name


func land(hour: float, is_open: bool) -> Dictionary:
	var crate := {"what": "crate", "cell": Vector2i(22, 4), "turn": 0, "left": 0, "slots": [{"item": "wood", "count": 5}, null, null, null] if is_open else Bag.empty(4)}
	return {"hour": hour, "builds": {1: SIGN, 2: crate}, "keeps": {}}


func test_a_song_for_each_part_of_the_day(t):
	for is_open in [true, false]:
		t.eq([8.0, 16.9, 20.6, 23.0].map(func(hour): return Music.track_for(land(hour, is_open))), ["day", "day", "night", "night"], "")
	t.eq(Music.track_for(land(18.0, true)), "dusk", "with something to sell")
	t.eq(Music.track_for(land(18.0, false)), "closed", "with nothing to sell")


func test_dusk_waits_before_it_changes_its_mind(t):
	var music := Quiet.new()
	music.play("dusk")
	for i in 10:
		music.settle("closed", 1.0)
	t.eq(music.track, "dusk", "sold out for a moment")
	music.settle("dusk", 1.0)
	for i in 13:
		music.settle("closed", 1.0)
	t.eq(music.track, "dusk", "and it starts counting again")
	for i in 2:
		music.settle("closed", 1.0)
	t.eq(music.track, "closed", "")
	music.settle("night", 0.1)
	t.eq(music.track, "night", "the time of day doesn't wait")
	music.free()


func test_every_song_is_there(t):
	for name in Music.TRACKS:
		var stream: AudioStream = load(Music.TRACKS[name].file)
		t.ok(stream != null and stream.get_length() > Music.TRACKS[name].get("loop_offset", 0.0) + 20.0, name)
