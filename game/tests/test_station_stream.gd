extends "res://tests/helper.gd"

# These keep to the clock, so they run on their own, after the rest (see tests/run.gd).
const RUN_ALONE := ["test_idle_reader_holds_nothing_up", "test_idle_reader_comes_back_in_step", "test_late_reader_is_in_step", "test_pull_never_waits"]

# A station's stream on its own thread, fed by fake sources: nothing here goes on the network.

const RATE := 44100
const CHUNK := 1024


# A 1 kHz ramp that never touches zero, so silence (exactly zero) stands out. "from" is the first frame's number.
static func ramp(from: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(CHUNK)
	for i in CHUNK:
		out[i] = 0.1 + 0.8 * fmod(float(from + i) * 1000.0 / RATE, 1.0)
	return out


# Gives the ramp as fast as the stream takes it, until stopped.
static func ramp_source(stream: StationStream) -> void:
	var at := 0
	while not stream.is_stopping():
		var sound := ramp(at)
		stream.give(sound, sound, RATE)
		at += CHUNK


# Waits for something to come true, up to a limit. Gives whether it did.
static func wait_for(check: Callable, most_msec: int) -> bool:
	var until := Time.get_ticks_msec() + most_msec
	while Time.get_ticks_msec() < until:
		if check.call():
			return true
		OS.delay_msec(5)
	return check.call()


static func finish(stream: StationStream) -> void:
	stream.stop()
	wait_for(stream.is_finished, 2000)
	stream.join()


static func silent_frames(sound: PackedVector2Array) -> int:
	return sound.count(Vector2.ZERO)


# One reader pulling at real-time pace from "started" (Time.get_ticks_usec()), checking every frame against the ramp
# once the sound has begun, so a dropped, repeated or silent frame counts as wrong.
class Steady:
	var stream: StationStream
	var reader := 0
	var started := 0
	var pulled := 0
	var playing := false
	# The ramp frame number expected next.
	var next := 0
	var wrong := 0

	func _init(on: StationStream) -> void:
		stream = on
		reader = on.add_reader()

	func keep_up() -> void:
		var owed := int(float(Time.get_ticks_usec() - started) / 1000000.0 * RATE) - pulled
		if owed <= 0:
			return
		var sound := stream.pull(reader, owed)
		pulled += owed
		if not playing:
			# Silence before the first sound is fine.
			var first := 0
			while first < sound.size() and sound[first] == Vector2.ZERO:
				first += 1
			playing = first < sound.size()
			sound = sound.slice(first)
		wrong += off_ramp(sound, next)
		next += sound.size()

	# How many frames are not the ramp's, counting from frame number "from".
	static func off_ramp(sound: PackedVector2Array, from: int) -> int:
		var count := 0
		for i in sound.size():
			var want := 0.1 + 0.8 * fmod(float(from + i) * 1000.0 / RATE, 1.0)
			if absf(sound[i].x - want) > 0.00001 or sound[i].y != sound[i].x:
				count += 1
		return count


func test_two_readers_hear_the_same(t):
	var stream := StationStream.new(ramp_source)
	var a := stream.add_reader()
	var b := stream.add_reader()
	stream.start()
	t.ok(wait_for(func(): return stream.ahead() >= 0.5, 2000), "sound came")
	var heard_a := stream.pull(a, 4096)
	var heard_b := stream.pull(b, 4096)
	t.eq(heard_a.size(), 4096, "as many frames as asked")
	t.eq(heard_a, heard_b, "the same sound")
	t.eq(silent_frames(heard_a), 0, "no silence in it")
	t.eq(stream.status(), "playing", "playing")
	t.eq(stream.rate(), RATE, "rate")
	finish(stream)


func test_keeps_about_four_seconds_ahead(t):
	var stream := StationStream.new(ramp_source)
	stream.start()
	OS.delay_msec(1000)
	var ahead := stream.ahead()
	t.ok(ahead >= 4.0 and ahead <= 4.5, "about 4 s ahead, got %.3f" % ahead)
	finish(stream)


func test_idle_reader_holds_nothing_up(t):
	var stream := StationStream.new(ramp_source)
	var a := Steady.new(stream)
	var _idle := stream.add_reader()
	stream.start()
	a.started = Time.get_ticks_usec()
	while Time.get_ticks_usec() - a.started < 6000000:
		a.keep_up()
		OS.delay_msec(20)
	t.ok(a.playing, "it played")
	t.eq(a.wrong, 0, "every frame in order, no silence once playing")
	finish(stream)


# Two radios on one station: B's player pauses for 3 s while A plays on. When B pulls again it is in step with A.
func test_idle_reader_comes_back_in_step(t):
	var stream := StationStream.new(ramp_source)
	var a := Steady.new(stream)
	var b := Steady.new(stream)
	stream.start()
	a.started = Time.get_ticks_usec()
	b.started = a.started
	while Time.get_ticks_usec() - a.started < 4000000:
		a.keep_up()
		if Time.get_ticks_usec() - a.started < 1000000:
			b.keep_up()
		OS.delay_msec(20)
	var heard_b := stream.pull(b.reader, 2048)
	var heard_a := stream.pull(a.reader, 2048)
	t.ok(a.playing and b.playing, "both played")
	t.eq(a.wrong + b.wrong, 0, "every frame in order")
	t.eq(Steady.off_ramp(heard_a, a.next), 0, "A goes on in order")
	t.eq(heard_b, heard_a, "B is back in step with A")
	finish(stream)


func test_no_signal_then_retry(t):
	var calls := [0]
	var stream := StationStream.new(func(_s: StationStream) -> void: calls[0] += 1)
	stream.retry_seconds = 0.2
	stream.start()
	t.ok(wait_for(func(): return stream.status() == "no_signal", 200), "no signal within 200 ms")
	t.ok(wait_for(func(): return calls[0] >= 2, 2000), "called again after the retry time")
	finish(stream)


func test_stop_is_quick(t):
	var stream := StationStream.new(func(s: StationStream) -> void:
		while not s.is_stopping():
			OS.delay_msec(50)
	)
	stream.start()
	OS.delay_msec(100)
	var before := Time.get_ticks_usec()
	stream.stop()
	t.ok(Time.get_ticks_usec() - before < 5000, "stop returns at once")
	t.ok(wait_for(stream.is_finished, 1000), "finished within a second")
	before = Time.get_ticks_usec()
	stream.join()
	t.ok(Time.get_ticks_usec() - before < 5000, "join returns at once")


func test_late_reader_is_in_step(t):
	var stream := StationStream.new(ramp_source)
	var a := Steady.new(stream)
	stream.start()
	a.started = Time.get_ticks_usec()
	while Time.get_ticks_usec() - a.started < 2000000:
		a.keep_up()
		OS.delay_msec(20)
	var b := stream.add_reader()
	var heard_b := stream.pull(b, 2048)
	var heard_a := stream.pull(a.reader, 2048)
	t.eq(a.wrong, 0, "A heard every frame in order")
	t.eq(Steady.off_ramp(heard_a, a.next), 0, "A goes on in order")
	t.eq(heard_b, heard_a, "B starts where A is")
	finish(stream)


func test_pull_never_waits(t):
	var stream := StationStream.new(func(s: StationStream) -> void:
		while not s.is_stopping():
			OS.delay_msec(50)
	)
	var r := stream.add_reader()
	stream.start()
	var heard: Array[PackedVector2Array] = []
	var before := Time.get_ticks_usec()
	for i in 100:
		heard.append(stream.pull(r, 1024))
	var spent := Time.get_ticks_usec() - before
	t.ok(spent < 20000, "100 pulls in under 20 ms, took %d us" % spent)
	t.ok(heard.all(func(s: PackedVector2Array) -> bool: return s.size() == 1024 and silent_frames(s) == 1024), "silence")
	t.eq(stream.status(), "tuning", "still tuning")
	finish(stream)


func test_no_source_fails_quietly(t):
	var stream := StationStream.new(Callable())
	stream.retry_seconds = 0.05
	stream.start()
	t.ok(wait_for(func(): return stream.status() == "no_signal", 200), "no signal within 200 ms")
	# Several retries go by; the runner fails the test if any of them logs an error.
	OS.delay_msec(300)
	t.eq(stream.status(), "no_signal", "still no signal")
	finish(stream)


# One TS packet carrying the start of an audio PES with this payload (under 175 bytes).
static func ts_piece(payload: PackedByteArray) -> PackedByteArray:
	var pes := PackedByteArray([0, 0, 1, 0xC0, 0, 0, 0x80, 0x00, 0]) + payload
	var stuffing := 184 - pes.size() - 1
	var packet := PackedByteArray([0x47, 0x41, 0x00, 0x30, stuffing])
	if stuffing > 0:
		packet.append(0)
		for i in stuffing - 1:
			packet.append(0xFF)
	return packet + pes


func test_bad_piece_is_tried_again(t):
	var sound := PackedByteArray([0xFF, 0xF1, 1, 2, 3, 4, 5, 6, 7, 8])
	var asked: Array[String] = []
	var answers := [PackedByteArray(), ts_piece(sound)]
	var fetch := func(url: String) -> PackedByteArray:
		asked.append(url)
		var answer: PackedByteArray = answers.pop_front() if not answers.is_empty() else PackedByteArray()
		return answer
	t.eq(RadioSources.piece_adts("https://cdn.test/a1.ts", fetch), sound, "the second try's sound")
	t.eq(asked, ["https://cdn.test/a1.ts", "https://cdn.test/a1.ts"] as Array[String], "the same piece asked for twice")
	asked.clear()
	answers.assign([ts_piece(sound)])
	t.eq(RadioSources.piece_adts("https://cdn.test/a2.ts", fetch), sound, "a good piece")
	t.eq(asked.size(), 1, "asked for once")
	asked.clear()
	var junk := PackedByteArray()
	junk.resize(400)
	answers.assign([junk, junk, ts_piece(sound)])
	t.eq(RadioSources.piece_adts("https://cdn.test/a3.ts", fetch).size(), 0, "nothing after two bad tries")
	t.eq(asked.size(), 2, "tried twice only")
