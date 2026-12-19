extends "res://tests/helper.gd"

# These keep to the clock, so they run on their own, after the rest (see tests/run.gd).
const RUN_ALONE := ["test_reader_gives_up_when_told"]

# How the radio reads its streams: HTTP heads and URLs, HLS playlists, MPEG-TS pieces, MP3 frames and ADTS cutting.
# Nothing here goes past this computer: the one reader test talks to a server it opens on 127.0.0.1.


func test_heads_and_urls(t):
	var moved := HttpReader.parse_head("HTTP/1.1 302 Found\r\nLocation: https://a.b/x\r\n")
	t.eq(moved.code, 302, "redirect code")
	t.eq(moved.headers.location, "https://a.b/x", "location, lowercase name")
	t.eq(HttpReader.parse_head("ICY 200 OK\r\n").code, 200, "ICY head")
	t.eq(HttpReader.parse_head("nonsense").code, 0, "no code")
	var plain := HttpReader.split_url("http://sbs-ice.streamguys1.com/sbschill")
	t.eq(plain.tls, false, "plain")
	t.eq(plain.host, "sbs-ice.streamguys1.com", "host")
	t.eq(plain.port, 80, "port 80")
	t.eq(plain.path, "/sbschill", "path")
	var secure := HttpReader.split_url("https://x.example.com/live/a.m3u8?source=web&b=1")
	t.eq(secure.tls, true, "tls")
	t.eq(secure.port, 443, "port 443")
	t.eq(secure.path, "/live/a.m3u8?source=web&b=1", "query kept")
	var odd := HttpReader.split_url("http://localhost:8080?x=1")
	t.eq(odd.port, 8080, "port given")
	t.eq(odd.host, "localhost", "host without port")
	t.eq(odd.path, "/?x=1", "path made from the query")


func test_playlists(t):
	var master := "#EXTM3U\n#EXT-X-STREAM-INF:BANDWIDTH=64000,CODECS=\"mp4a.40.5\"\nlow/index.m3u8\n"
	master += "#EXT-X-STREAM-INF:BANDWIDTH=128000,CODECS=\"mp4a.40.2\"\nhigh/index.m3u8?x=1\n"
	t.eq(Hls.pick_variant(master, "https://cdn.test/audio/hls/master.m3u8?source=web"), "https://cdn.test/audio/hls/high/index.m3u8?x=1", "the 40.2 one, made absolute")
	var only := "#EXTM3U\n#EXT-X-STREAM-INF:BANDWIDTH=64000,CODECS=\"mp4a.40.5\"\n/low.m3u8\n"
	t.eq(Hls.pick_variant(only, "https://cdn.test/a/m.m3u8"), "https://cdn.test/low.m3u8", "else the first")
	var media := "#EXTM3U\r\n#EXT-X-TARGETDURATION:10\r\n#EXT-X-MEDIA-SEQUENCE:812\r\n#EXTINF:10.0,\r\na1.ts\r\n#EXTINF:10.0,\r\na2.ts\r\n#EXTINF:10.0,\r\nhttps://other.test/a3.ts\r\n"
	var got := Hls.parse_media(media, "https://cdn.test/audio/hls/high/index.m3u8?x=1")
	t.eq(got.sequence, 812, "sequence")
	t.eq(got.target, 10.0, "target")
	var pieces: Array = got.pieces
	t.eq(pieces.size(), 3, "three pieces")
	t.eq(pieces[0], "https://cdn.test/audio/hls/high/a1.ts", "relative")
	t.eq(pieces[1], "https://cdn.test/audio/hls/high/a2.ts", "relative")
	t.eq(pieces[2], "https://other.test/a3.ts", "already absolute")


func test_absolute_urls(t):
	t.eq(Hls.absolute("//cdn.example/x.ts", "https://a.example/p/list.m3u8"), "https://cdn.example/x.ts", "same scheme, other host")
	t.eq(Hls.absolute("//cdn.example/x.ts", "http://a.example/p/list.m3u8"), "http://cdn.example/x.ts", "plain too")
	t.eq(Hls.absolute("x.m3u8", "https://a.example"), "https://a.example/x.m3u8", "against a bare host")
	t.eq(Hls.absolute("x.m3u8", "https://a.example?k=1"), "https://a.example/x.m3u8", "a bare host with a query")
	t.eq(Hls.absolute("/x.m3u8", "https://a.example"), "https://a.example/x.m3u8", "from the root of a bare host")
	t.eq(Hls.absolute("/x.m3u8", "https://a.example?k=1"), "https://a.example/x.m3u8", "from the root of a bare host with a query")
	t.eq(Hls.absolute("/x.m3u8", "https://a.example/p/q/list.m3u8?k=1"), "https://a.example/x.m3u8", "from the root")
	t.eq(Hls.absolute("x.ts", "https://a.example/p/q/list.m3u8?k=/1"), "https://a.example/p/q/x.ts", "beside it, a slash in the query")
	t.eq(Hls.absolute("x.ts", "https://a.example/"), "https://a.example/x.ts", "")


# One 188-byte TS packet: the payload goes at the end behind stuffing in the adaptation field when it is short.
func ts_packet(pid: int, start: bool, payload: PackedByteArray) -> PackedByteArray:
	var p := PackedByteArray([0x47, (0x40 if start else 0) | (pid >> 8), pid & 255])
	var room := 184
	if payload.size() < room:
		var stuffing := room - payload.size() - 1
		p.append(0x30)
		p.append(stuffing)
		if stuffing > 0:
			p.append(0)
			for i in stuffing - 1:
				p.append(0xFF)
	else:
		p.append(0x10)
	p.append_array(payload)
	assert(p.size() == 188)
	return p


func test_ts(t):
	var pat := ts_packet(0, true, PackedByteArray([0, 0, 0xB0, 13, 0, 1, 0xC1, 0, 0]))
	var sound := PackedByteArray()
	for i in 200:
		sound.append(i)
	# A PES header: start code, audio stream id, length, flags, no header data.
	var pes := PackedByteArray([0, 0, 1, 0xC0, 0, 0, 0x80, 0x00, 0])
	var first := ts_packet(0x100, true, pes + sound.slice(0, 175))
	var second := ts_packet(0x100, false, sound.slice(175))
	var junk := PackedByteArray()
	junk.resize(188)
	junk.fill(0x11)
	var video := ts_packet(0x101, true, PackedByteArray([0, 0, 1, 0xE0, 0, 0, 0x80, 0, 0, 9, 9, 9]))
	t.eq(TsDemux.demux(pat + first + junk + video + second), sound, "the audio payload only")
	t.eq(TsDemux.demux(PackedByteArray()).size(), 0, "nothing")


func test_reader_gives_up_when_told(t):
	var server := TCPServer.new()
	t.eq(server.listen(0, "127.0.0.1"), OK, "listening")
	var port := server.get_local_port()
	var flag := {"stop": false}
	var reader := HttpReader.new()
	var started := Time.get_ticks_msec()
	var result := {"code": -1}
	var thread := Thread.new()
	thread.start(func() -> void:
		result.code = reader.open("http://127.0.0.1:%d/never" % port, Time.get_ticks_msec() + 10000, func() -> bool: return flag.stop))
	var held := []
	while Time.get_ticks_msec() - started < 200:
		if server.is_connection_available():
			held.append(server.take_connection())
		OS.delay_msec(5)
	flag.stop = true
	thread.wait_to_finish()
	var took := Time.get_ticks_msec() - started
	t.ok(took < 300, "gave up after %d ms" % took)
	t.ok(result.code != OK, "not opened")
	t.eq(reader.read(100, func() -> bool: return true).size(), 0, "nothing to read")
	reader.close()
	server.stop()


# The head and the start of the body can come in one read of 16 KB or more (a whole TLS record, as the ABC's server
# sends), and the head must still be found in it.
func test_reader_takes_a_big_first_read(t):
	var server := TCPServer.new()
	t.eq(server.listen(0, "127.0.0.1"), OK, "listening")
	var port := server.get_local_port()
	var body := PackedByteArray()
	body.resize(40000)
	for i in body.size():
		body[i] = i % 251
	var reader := HttpReader.new()
	var result := {"code": -1, "body": PackedByteArray()}
	var thread := Thread.new()
	thread.start(func() -> void:
		result.code = reader.open("http://127.0.0.1:%d/piece.ts" % port, Time.get_ticks_msec() + 5000)
		var got := PackedByteArray()
		while result.code == OK and not reader.is_done():
			got.append_array(reader.read(16384))
		result.body = got)
	var started := Time.get_ticks_msec()
	var peer: StreamPeerTCP = null
	var asked := PackedByteArray()
	while Time.get_ticks_msec() - started < 3000:
		if peer == null and server.is_connection_available():
			peer = server.take_connection()
		if peer != null:
			peer.poll()
			var waiting := peer.get_available_bytes()
			if waiting > 0:
				var part: Array = peer.get_partial_data(waiting)
				var bytes: PackedByteArray = part[1]
				asked.append_array(bytes)
			if asked.get_string_from_ascii().contains("\r\n\r\n"):
				# The whole answer in one write, so the reader's first read is a full 16 KB.
				var head := "HTTP/1.0 200 OK\r\nContent-Length: %d\r\n\r\n" % body.size()
				peer.put_data(head.to_ascii_buffer() + body)
				break
		OS.delay_msec(5)
	OS.delay_msec(200)
	if peer != null:
		peer.disconnect_from_host()
	thread.wait_to_finish()
	t.eq(result.code, OK, "opened")
	t.eq(reader.headers.get("content-length", ""), str(body.size()), "head read")
	var got: PackedByteArray = result.body
	t.eq(got.size(), body.size(), "the whole body")
	t.ok(got == body, "the same bytes")
	reader.close()
	server.stop()


# The end of a head is looked for only from where the last look stopped, less the three bytes that could start it.
func test_head_end_looked_for_in_new_bytes(t):
	var head := "HTTP/1.0 200 OK\r\nA: b\r\n\r\nbody".to_ascii_buffer()
	var end := 21
	t.eq(HttpReader.find_end(head, 0), end, "")
	t.eq(HttpReader.find_end(head, end), end, "from its start")
	t.eq(HttpReader.find_end(head, end + 1), -1, "not looked for again before from")
	t.eq(HttpReader.find_end(head.slice(0, end + 3), 0), -1, "not there yet")


# A head that comes in pieces, split inside its blank line, is still found.
func test_reader_takes_a_head_in_pieces(t):
	var server := TCPServer.new()
	t.eq(server.listen(0, "127.0.0.1"), OK, "listening")
	var port := server.get_local_port()
	var reader := HttpReader.new()
	var result := {"code": -1, "body": PackedByteArray()}
	var thread := Thread.new()
	thread.start(func() -> void:
		result.code = reader.open("http://127.0.0.1:%d/x" % port, Time.get_ticks_msec() + 5000)
		var got := PackedByteArray()
		while result.code == OK and not reader.is_done():
			got.append_array(reader.read(100))
		result.body = got)
	var started := Time.get_ticks_msec()
	var peer: StreamPeerTCP = null
	while peer == null and Time.get_ticks_msec() - started < 3000:
		if server.is_connection_available():
			peer = server.take_connection()
		OS.delay_msec(5)
	if peer != null:
		for piece in ["HTTP/1.0 200 OK\r\nContent-", "Length: 3\r\n\r", "\nabc"]:
			peer.put_data(piece.to_ascii_buffer())
			OS.delay_msec(80)
		peer.disconnect_from_host()
	thread.wait_to_finish()
	server.stop()
	t.eq(result.code, OK, "opened")
	t.eq(reader.headers.get("content-length", ""), "3", "")
	t.eq(result.body, "abc".to_ascii_buffer(), "")


# A media list that was moved by a redirect: its pieces are found beside where it went, not where it was asked for.
func test_hls_pieces_beside_a_moved_list(t):
	var server := TCPServer.new()
	t.eq(server.listen(0, "127.0.0.1"), OK, "listening")
	var port := server.get_local_port()
	var answers := {
		"/m.m3u8": ["200 OK", "", "#EXTM3U\n#EXT-X-STREAM-INF:BANDWIDTH=1,CODECS=\"mp4a.40.2\"\nv/list.m3u8\n"],
		"/v/list.m3u8": ["302 Found", "Location: /moved/list.m3u8\r\n", ""],
		"/moved/list.m3u8": ["200 OK", "", "#EXTM3U\n#EXT-X-TARGETDURATION:2\n#EXT-X-MEDIA-SEQUENCE:1\n#EXTINF:2,\np1.ts\n"],
	}
	var stream := StationStream.new(RadioSources.hls.bind("http://127.0.0.1:%d/m.m3u8" % port))
	stream.retry_seconds = 30.0
	stream.start()
	var asked := _serve(server, answers, func(paths: Array) -> bool: return paths.any(func(path: String) -> bool: return path.ends_with("p1.ts")), 5000)
	stream.stop()
	var until := Time.get_ticks_msec() + 3000
	while not stream.is_finished() and Time.get_ticks_msec() < until:
		OS.delay_msec(5)
	t.ok(stream.is_finished(), "finished")
	stream.join()
	server.stop()
	t.ok("/moved/p1.ts" in asked, "the piece beside the moved list: %s" % [asked])
	t.ok(not "/v/p1.ts" in asked, "")


# Answers each connection to the server by the path it asks for, from answers {path: [status, more head lines, body]}
# (404 for any other), one at a time, until done.call(paths asked so far) or most_msec pass. Gives the paths asked.
func _serve(server: TCPServer, answers: Dictionary, done: Callable, most_msec: int) -> Array:
	var asked := []
	var started := Time.get_ticks_msec()
	while Time.get_ticks_msec() - started < most_msec and not done.call(asked):
		if not server.is_connection_available():
			OS.delay_msec(5)
			continue
		var peer := server.take_connection()
		var request := PackedByteArray()
		while Time.get_ticks_msec() - started < most_msec and not request.get_string_from_ascii().contains("\r\n\r\n"):
			peer.poll()
			var waiting := peer.get_available_bytes()
			if waiting > 0:
				var part: Array = peer.get_partial_data(waiting)
				var bytes: PackedByteArray = part[1]
				request.append_array(bytes)
			else:
				OS.delay_msec(5)
		var path := request.get_string_from_ascii().get_slice(" ", 1)
		asked.append(path)
		var answer: Array = answers.get(path, ["404 Not Found", "", ""])
		var status: String = answer[0]
		var more: String = answer[1]
		var body: String = answer[2]
		var head := "HTTP/1.0 %s\r\n%sContent-Length: %d\r\n\r\n" % [status, more, body.to_utf8_buffer().size()]
		peer.put_data((head + body).to_utf8_buffer())
		OS.delay_msec(20)
		peer.disconnect_from_host()
	return asked


func test_mp3_cut(t):
	var header := PackedByteArray([0xFF, 0xFB, 0x90, 0x00])
	var frame := header.duplicate()
	frame.resize(417)
	var junk := PackedByteArray()
	junk.resize(100)
	junk.fill(0x11)
	var third := header.duplicate()
	third.resize(50)
	var got := Mp3Frames.cut(junk + frame + frame + third)
	var frames: Array = got.frames
	t.eq(frames.size(), 2, "two frames")
	t.ok(frames.all(func(f: PackedByteArray) -> bool: return f.size() == 417), "whole frames")
	t.eq(got.left, third, "the start of the third is left")
	t.eq(Mp3Frames.rate_of(frame), 44100, "rate")
	# What was left is put back in front of the rest of the stream.
	var rest := frame.slice(50)
	var more := Mp3Frames.cut(got.left + rest)
	t.eq(more.frames.size(), 1, "the third is whole now")
	t.eq(more.left.size(), 0, "nothing left")


func test_adts_cut(t):
	var data := FileAccess.get_file_as_bytes("res://tests/radio_fixtures/tone_lc44.aac")
	var first := _adts_length(data, 0)
	var second := _adts_length(data, first)
	var third := _adts_length(data, first + second)
	var end := first + second
	var piece := data.slice(0, end + third / 2)
	var got := Adts.cut(piece)
	t.eq(got.frames.size(), 2, "two whole frames")
	t.eq(got.left, data.slice(end, end + third / 2), "half of the third is left")
	# The left bytes plus the rest make the third frame.
	var again := Adts.cut(got.left + data.slice(end + third / 2, end + third))
	t.eq(again.frames.size(), 1, "the third")
	t.eq(again.left.size(), 0, "nothing left")
	# A false header claiming more than there is (4000 bytes) is held while it could still be a frame cut off, and once
	# the rest of the bytes come it is seen to be false and the real frames after it come out.
	var fake := PackedByteArray([0xFF, 0xF1, 0x50, 0x41, 0xF4, 0x1F, 0x00, 0x11, 0x11])
	var mixed := Adts.cut(fake + data.slice(0, end))
	t.eq(mixed.frames.size(), 0, "held while it could be a frame cut off")
	t.eq(mixed.left.size(), fake.size() + end, "all of it left")
	var rest := Adts.cut(mixed.left + data.slice(end))
	t.eq(rest.frames.size(), Adts.frames(data).size(), "every real frame by the second call")
	t.eq(rest.left.size(), 0, "nothing left")
	t.eq(Adts.frames(fake + data.slice(0, end)).size(), 2, "frames skips it at once")


# Bytes coming in pieces of any size give every frame that the whole bytes give.
func test_adts_cut_in_pieces(t):
	for name in ["tone_lc44", "tone_lc24"]:
		var data := FileAccess.get_file_as_bytes("res://tests/radio_fixtures/%s.aac" % name)
		var whole := Adts.frames(data).size()
		var luck := RandomNumberGenerator.new()
		luck.seed = 7
		var counts := []
		for trial in 20:
			counts.append(_pieces(data, luck, func(bytes: PackedByteArray) -> Dictionary: return Adts.cut(bytes)))
		t.ok(counts.all(func(got: int) -> bool: return got == whole), "%s: %d each time, got %s" % [name, whole, counts])


func test_mp3_cut_in_pieces(t):
	var data := _mp3_stream(60)
	var whole: Array = Mp3Frames.cut(data).frames
	t.eq(whole.size(), 60, "the whole bytes give every frame")
	var luck := RandomNumberGenerator.new()
	luck.seed = 7
	var counts := []
	for trial in 20:
		counts.append(_pieces(data, luck, func(bytes: PackedByteArray) -> Dictionary: return Mp3Frames.cut(bytes)))
	t.ok(counts.all(func(got: int) -> bool: return got == 60), "60 each time, got %s" % [counts])


# How many frames cut.call() gives when data comes in pieces of 100 to 1500 bytes, each led by what was left before.
func _pieces(data: PackedByteArray, luck: RandomNumberGenerator, cut: Callable) -> int:
	var left := PackedByteArray()
	var got := 0
	var at := 0
	while at < data.size():
		var n := luck.randi_range(100, 1500)
		left.append_array(data.slice(at, at + n))
		at += n
		var out: Dictionary = cut.call(left)
		left = out.left
		var frames: Array = out.frames
		got += frames.size()
	return got


# MP3 frames (128 kbit/s, 44.1 kHz, so 417 or 418 bytes) full of bytes that are often 0xFF or a sync's second byte, so
# a cut-off frame's tail often holds something that looks like a header.
func _mp3_stream(count: int) -> PackedByteArray:
	var luck := RandomNumberGenerator.new()
	luck.seed = 3
	var out := PackedByteArray()
	for i in count:
		var pad := i % 3 == 0
		var frame := PackedByteArray([0xFF, 0xFB, 0x92 if pad else 0x90, 0x00])
		var size := 418 if pad else 417
		while frame.size() < size:
			var pick := luck.randi_range(0, 7)
			frame.append([0xFF, 0xFB, 0x90, 0xFF][pick] if pick < 4 else luck.randi_range(0, 255))
		out.append_array(frame)
	return out


func _adts_length(data: PackedByteArray, at: int) -> int:
	return ((data[at + 3] & 3) << 11) | (data[at + 4] << 3) | (data[at + 5] >> 5)
