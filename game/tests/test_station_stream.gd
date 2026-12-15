extends "res://tests/helper.gd"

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
	var a := stream.add_reader()
	var _idle := stream.add_reader()
	stream.start()
	var started := Time.get_ticks_usec()
	var pulled := 0
	var playing := false
	var silent := 0
	while Time.get_ticks_usec() - started < 6000000:
		var owed := int(float(Time.get_ticks_usec() - started) / 1000000.0 * RATE) - pulled
		if owed > 0:
			var sound := stream.pull(a, owed)
			pulled += owed
			if not playing:
				# Silence before the first sound is fine; from the first sound on, no frame may be silence.
				var first := 0
				while first < sound.size() and sound[first] == Vector2.ZERO:
					first += 1
				playing = first < sound.size()
				sound = sound.slice(first)
			silent += silent_frames(sound)
		OS.delay_msec(20)
	t.ok(playing, "it played")
	t.eq(silent, 0, "no silence once playing")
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
	var a := stream.add_reader()
	stream.start()
	var started := Time.get_ticks_usec()
	var pulled := 0
	while Time.get_ticks_usec() - started < 2000000:
		var owed := int(float(Time.get_ticks_usec() - started) / 1000000.0 * RATE) - pulled
		if owed > 0:
			stream.pull(a, owed)
			pulled += owed
		OS.delay_msec(20)
	var b := stream.add_reader()
	var heard_b := stream.pull(b, 2048)
	var heard_a := stream.pull(a, 2048)
	t.eq(silent_frames(heard_a), 0, "A hears sound")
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
