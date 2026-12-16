extends "res://tests/helper.gd"

# The radio's AAC decoder, against what ffmpeg made of the same tone.
# The fixtures are a 440 Hz tone with a click at 0.2 s (so short windows happen), made by ffmpeg's own encoder.
# The .f32 files are ffmpeg's decoding of them, with the encoder's 1024 samples of priming cut off the front.

const FIXTURES := "res://tests/radio_fixtures/"
const PRIMING := 1024
const BEST_NOISE_DB := 90.0


func bytes_of(name: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(FIXTURES + name)


# Every frame of a fixture, through one decoder. Gives the sound (interleaved when stereo), what was refused, and
# whether any frame used short windows.
func decode_all(frames: Array, channels: int, bad_first := false) -> Dictionary:
	var decoder := AacDecoder.new()
	var out := PackedFloat32Array()
	var refused := 0
	var halves_taken := 0
	var had_short := false
	for frame in frames:
		var raw: PackedByteArray = frame.raw
		var rate_index: int = frame.rate_index
		decoder.set_format(rate_index, channels)
		@warning_ignore("integer_division")
		if bad_first and decoder.decode_frame(raw.slice(0, raw.size() / 2)):
			halves_taken += 1
		if not decoder.decode_frame(raw):
			refused += 1
			decoder.left.fill(0.0)
			decoder.right.fill(0.0)
		had_short = had_short or decoder.last_window == AacDecoder.EIGHT_SHORT
		for i in 1024:
			out.append(decoder.left[i])
			if channels == 2:
				out.append(decoder.right[i])
	return {"sound": out, "refused": refused, "halves_taken": halves_taken, "had_short": had_short}


# How far below ffmpeg's sound the difference from ours is.
func noise_db(ours: PackedFloat32Array, theirs: PackedFloat32Array, skip: int) -> float:
	var loud := 0.0
	var noise := 0.0
	for i in theirs.size():
		var a := theirs[i]
		var d := a - ours[skip + i]
		loud += a * a
		noise += d * d
	return 10.0 * log(loud / maxf(noise, 1e-30)) / log(10.0)


func test_frames_are_found(t):
	var frames := Adts.frames(bytes_of("tone_lc44.aac"))
	# 0.4 s at 44.1 kHz is 19 frames with the priming.
	t.ok(frames.size() > 15, "44.1 kHz frames: %d" % frames.size())
	t.ok(frames.all(func(f): return f.rate_index == 4 and f.channels == 2 and f.raw.size() > 0), "44.1 kHz stereo")
	t.eq(Adts.RATES[4], 44100, "")
	var low := Adts.frames(bytes_of("tone_lc24.aac"))
	t.ok(low.size() > 8, "24 kHz frames: %d" % low.size())
	t.ok(low.all(func(f): return f.rate_index == 6 and f.channels == 1), "24 kHz mono")
	t.eq(Adts.RATES.size(), 13, "")
	t.eq(Adts.frames(PackedByteArray([0xFF, 0xF1, 0x50])), [], "too short to be a frame")


func test_decodes_like_ffmpeg_44(t):
	var frames := Adts.frames(bytes_of("tone_lc44.aac"))
	var got := decode_all(frames, 2)
	var theirs := bytes_of("tone_lc44.f32").to_float32_array()
	t.eq(got.refused, 0, "frames refused")
	t.ok(got.had_short, "a frame with eight short windows")
	var ours: PackedFloat32Array = got.sound
	t.eq(ours.size(), theirs.size() + PRIMING * 2, "as long as ffmpeg's")
	var db := noise_db(ours, theirs, PRIMING * 2)
	t.ok(db > BEST_NOISE_DB, "%.1f dB" % db)


func test_decodes_like_ffmpeg_24(t):
	var frames := Adts.frames(bytes_of("tone_lc24.aac"))
	var got := decode_all(frames, 1)
	var theirs := bytes_of("tone_lc24.f32").to_float32_array()
	t.eq(got.refused, 0, "frames refused")
	var ours: PackedFloat32Array = got.sound
	t.eq(ours.size(), theirs.size() + PRIMING, "as long as ffmpeg's")
	var db := noise_db(ours, theirs, PRIMING)
	t.ok(db > BEST_NOISE_DB, "%.1f dB" % db)


func test_bad_frame_is_refused(t):
	var decoder := AacDecoder.new()
	var frames := Adts.frames(bytes_of("tone_lc44.aac"))
	var whole: PackedByteArray = frames[3].raw
	var luck := RandomNumberGenerator.new()
	for n in 20:
		luck.seed = n
		var junk := PackedByteArray()
		for i in 200:
			junk.append(luck.randi_range(0, 255))
		t.ok(not decoder.decode_frame(junk), "200 random bytes, seed %d" % n)
		t.ok(decoder.decode_frame(whole), "the next whole frame, seed %d" % n)
	t.ok(not decoder.decode_frame(PackedByteArray()), "nothing")
	decoder.set_format(4, 6)
	t.ok(not decoder.decode_frame(whole), "six channels")
	decoder.set_format(13, 2)
	t.ok(not decoder.decode_frame(whole), "no such rate")
	decoder.set_format(4, 1)
	t.ok(not decoder.decode_frame(whole), "a stereo frame when mono was promised")
	decoder.set_format(4, 2)
	t.ok(decoder.decode_frame(whole), "back to stereo")
	# Each frame cut in half, then the whole of it: every half is refused, and the sound is as good as ever.
	var got := decode_all(frames, 2, true)
	t.eq(got.halves_taken, 0, "halves taken")
	t.eq(got.refused, 0, "whole frames refused")
	var db := noise_db(got.sound, bytes_of("tone_lc44.f32").to_float32_array(), PRIMING * 2)
	t.ok(db > BEST_NOISE_DB, "after the halves, %.1f dB" % db)
