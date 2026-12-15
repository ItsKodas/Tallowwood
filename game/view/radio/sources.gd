class_name RadioSources
extends RefCounted

# What a StationStream runs on its thread for each kind of station: it fetches, decodes, and gives the sound to the
# stream until stopped. Returning means it failed (the stream says "No signal" and tries again later).

# How long a connection may go without sending anything before it counts as failed.
const STALL_MSEC := 10000
# Bytes asked for at a time.
const READ_SIZE := 16384
# The most a playlist or an HLS piece may be.
const MOST_PIECE := 4 * 1024 * 1024
# Bytes that may come without a single frame of sound before the stream counts as failed (it isn't what we expect).
const MOST_WITHOUT_SOUND := 256 * 1024
# How long an HLS list may go without a new piece before the stream counts as failed.
const MOST_WITHOUT_PIECE_MSEC := 30000
# How often to look at the HLS list again while waiting for a new piece.
const LIST_AGAIN_MSEC := 2000
# HLS starts this many pieces back from the live edge, so there is sound in hand straight away.
const PIECES_BACK := 2
# MP3: frames decoded at a time, and the frames from the last batch decoded again first (for the bit reservoir) and
# thrown away.
const MP3_BATCH := 20
const MP3_OVERLAP := 2
const MP3_FRAME_SAMPLES := 1152
const STEP_MSEC := 50


# The source for a station's stream. Game music isn't streamed, so "game" (and an unknown key) gives an empty
# Callable.
static func for_station(key: String) -> Callable:
	var station := RadioDial.station(key)
	var kind: String = station.get("kind", "")
	var url: String = station.get("url", "")
	match kind:
		"hls":
			return hls.bind(url)
		"aac":
			return icy_aac.bind(url)
		"mp3":
			# mix_audio gives sound at the mix rate. Asked for here, on the main thread.
			return icy_mp3.bind(url, int(AudioServer.get_mix_rate()))
	return Callable()


# ABC stations: an HLS master list, the AAC-LC variant's media list, and MPEG-TS pieces holding ADTS AAC.
static func hls(stream: StationStream, url: String) -> void:
	var reader := HttpReader.new()
	var master := _fetch(reader, url, stream)
	if master.is_empty():
		return
	var variant := Hls.pick_variant(master.get_string_from_utf8(), reader.url)
	if variant == "":
		return
	var decoder := AacDecoder.new()
	var next := -1
	var waiting: Array[String] = []
	var new_piece_at := Time.get_ticks_msec()
	while not stream.is_stopping():
		if waiting.is_empty():
			var text := _fetch(reader, variant, stream)
			if text.is_empty():
				return
			# The pieces are beside where the list came from, after any redirect.
			var media := Hls.parse_media(text.get_string_from_utf8(), reader.url)
			var first: int = media.sequence
			var pieces: Array = media.pieces
			# At the start, or when the list has moved past the next piece (it waited too long), start near the edge.
			if next < first or next > first + pieces.size():
				next = first + maxi(pieces.size() - PIECES_BACK, 0)
			for i in range(next - first, pieces.size()):
				var piece: String = pieces[i]
				waiting.append(piece)
			next = first + pieces.size()
			if waiting.is_empty():
				if Time.get_ticks_msec() - new_piece_at > MOST_WITHOUT_PIECE_MSEC:
					return
				_rest(stream, LIST_AGAIN_MSEC)
				continue
			new_piece_at = Time.get_ticks_msec()
		var adts := piece_adts(waiting.pop_front(), func(piece: String) -> PackedByteArray: return _fetch(reader, piece, stream))
		if adts.is_empty():
			return
		for frame: Dictionary in Adts.frames(adts):
			_give_aac(stream, decoder, frame)
			if stream.is_stopping():
				return


# The ADTS bytes of one HLS piece, fetched with fetch.call(url) -> PackedByteArray (empty when it failed). A piece
# that fails (no answer, cut short, or no sound in it) is tried once more, so one bad fetch doesn't cost a retry wait.
# Empty if both tries fail.
static func piece_adts(url: String, fetch: Callable) -> PackedByteArray:
	var adts := PackedByteArray()
	for _try in 2:
		var bytes: PackedByteArray = fetch.call(url)
		adts = TsDemux.demux(bytes)
		if not adts.is_empty():
			break
	return adts


# SBS stations: an endless ICY stream of ADTS AAC.
static func icy_aac(stream: StationStream, url: String) -> void:
	var reader := HttpReader.new()
	if reader.open(url, Time.get_ticks_msec() + STALL_MSEC, stream.is_stopping) != OK:
		return
	var decoder := AacDecoder.new()
	var left := PackedByteArray()
	var without_sound := 0
	while not stream.is_stopping():
		reader.deadline = Time.get_ticks_msec() + STALL_MSEC
		var got := reader.read(READ_SIZE, stream.is_stopping)
		if got.is_empty():
			break
		left.append_array(got)
		var cut := Adts.cut(left)
		left = cut.left
		without_sound += got.size()
		for frame: Dictionary in cut.frames:
			if _give_aac(stream, decoder, frame):
				without_sound = 0
			if stream.is_stopping():
				break
		if without_sound > MOST_WITHOUT_SOUND:
			break
	reader.close()


# Sunshine FM: an endless ICY stream of MP3, decoded MP3_BATCH frames at a time by AudioStreamMP3, each batch led by
# the last MP3_OVERLAP frames of the one before, whose sound is thrown away. The sound comes at mix_rate.
static func icy_mp3(stream: StationStream, url: String, mix_rate: int) -> void:
	var reader := HttpReader.new()
	if reader.open(url, Time.get_ticks_msec() + STALL_MSEC, stream.is_stopping) != OK:
		return
	var left := PackedByteArray()
	var frames: Array[PackedByteArray] = []
	var last: Array[PackedByteArray] = []
	var without_sound := 0
	while not stream.is_stopping():
		reader.deadline = Time.get_ticks_msec() + STALL_MSEC
		var got := reader.read(READ_SIZE, stream.is_stopping)
		if got.is_empty():
			break
		left.append_array(got)
		var cut := Mp3Frames.cut(left)
		left = cut.left
		var found: Array = cut.frames
		for frame: PackedByteArray in found:
			frames.append(frame)
		without_sound += got.size()
		while frames.size() >= MP3_BATCH and not stream.is_stopping():
			var now: Array[PackedByteArray] = frames.slice(0, MP3_BATCH)
			frames = frames.slice(MP3_BATCH)
			if _give_mp3(stream, last, now, mix_rate):
				without_sound = 0
			last = now.slice(now.size() - MP3_OVERLAP)
		if without_sound > MOST_WITHOUT_SOUND:
			break
	reader.close()


# Decodes one ADTS frame and gives its sound. False for a frame the decoder refused (it is skipped).
static func _give_aac(stream: StationStream, decoder: AacDecoder, frame: Dictionary) -> bool:
	var rate_index: int = frame.rate_index
	var channels: int = frame.channels
	var raw: PackedByteArray = frame.raw
	decoder.set_format(rate_index, channels)
	if not decoder.decode_frame(raw):
		return false
	var rate: int = Adts.RATES[rate_index]
	stream.give(decoder.left, decoder.right, rate)
	return true


static func _give_mp3(stream: StationStream, last: Array[PackedByteArray], now: Array[PackedByteArray], mix_rate: int) -> bool:
	var rate := Mp3Frames.rate_of(now[0])
	if rate == 0:
		return false
	var piece := PackedByteArray()
	for frame in last:
		piece.append_array(frame)
	for frame in now:
		piece.append_array(frame)
	var mp3 := AudioStreamMP3.new()
	mp3.data = piece
	var playback := mp3.instantiate_playback()
	playback.start(0.0)
	var per := float(MP3_FRAME_SAMPLES) * mix_rate / rate
	var sound := playback.mix_audio(1.0, int(round(per * (last.size() + now.size()))))
	sound = sound.slice(int(round(per * last.size())))
	if sound.is_empty():
		return false
	stream.give_frames(sound, mix_rate)
	return true


# The whole body of a playlist or piece; empty if it failed, came short of its Content-Length, or was stopped.
static func _fetch(reader: HttpReader, url: String, stream: StationStream) -> PackedByteArray:
	var body := PackedByteArray()
	if reader.open(url, Time.get_ticks_msec() + STALL_MSEC, stream.is_stopping) != OK:
		return body
	while not reader.is_done() and body.size() <= MOST_PIECE:
		reader.deadline = Time.get_ticks_msec() + STALL_MSEC
		body.append_array(reader.read(READ_SIZE, stream.is_stopping))
	var length: String = reader.headers.get("content-length", "")
	var cut_short := Time.get_ticks_msec() >= reader.deadline or (length != "" and body.size() != length.to_int())
	reader.close()
	if stream.is_stopping() or cut_short or body.size() > MOST_PIECE:
		return PackedByteArray()
	return body


static func _rest(stream: StationStream, msec: int) -> void:
	var until := Time.get_ticks_msec() + msec
	while Time.get_ticks_msec() < until and not stream.is_stopping():
		OS.delay_msec(STEP_MSEC)
