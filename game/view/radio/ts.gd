class_name TsDemux
extends RefCounted

# Pulls the AAC (ADTS) bytes out of an MPEG-TS piece, as HLS sends them.

const PACKET := 188


# The bytes of the audio stream (a PES stream id from 0xC0 to 0xDF), without the TS and PES headers.
static func demux(ts: PackedByteArray) -> PackedByteArray:
	var out := PackedByteArray()
	var audio_pid := -1
	var at := 0
	var lost := false
	while at + PACKET <= ts.size():
		# A real packet starts with the sync byte. After losing the way, another one must follow it too, so a 0x47
		# inside junk doesn't pass.
		if ts[at] != 0x47 or (lost and at + PACKET < ts.size() and ts[at + PACKET] != 0x47):
			lost = true
			at += 1
			continue
		lost = false
		var end := at + PACKET
		var start := (ts[at + 1] & 0x40) != 0
		var pid := ((ts[at + 1] & 0x1F) << 8) | ts[at + 2]
		var fields := (ts[at + 3] >> 4) & 3
		var p := at + 4
		if fields & 2:
			p += 1 + ts[at + 4]
		if fields & 1 and p < end:
			if start and p + 9 <= end and ts[p] == 0 and ts[p + 1] == 0 and ts[p + 2] == 1:
				var stream := ts[p + 3]
				if stream >= 0xC0 and stream <= 0xDF:
					audio_pid = pid
				if pid == audio_pid:
					p += 9 + ts[p + 8]
			if pid == audio_pid and p < end:
				out.append_array(ts.slice(p, end))
		at = end
	return out
