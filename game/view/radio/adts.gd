class_name Adts
extends RefCounted

# Cuts ADTS bytes (how AAC comes in a stream) into raw AAC frames, each with its sample rate and channels.

# The sample rates an ADTS header can name, by its rate index.
const RATES := [96000, 88200, 64000, 48000, 44100, 32000, 24000, 22050, 16000, 12000, 11025, 8000, 7350]
# The profile field for AAC-LC. Main, SSR and LTP frames are left out: the decoder can't play them.
const LC := 1


# Gives [{raw, rate_index, channels}], skipping junk between frames. A frame cut off at the end is left out.
static func frames(data: PackedByteArray) -> Array:
	return _scan(data, false).frames


# Like frames, but also gives the bytes after the last whole frame ("left"), to put in front of the next bytes of a
# stream that keeps coming. A frame cut off at the end is always kept in left, even when something like a header
# comes after its start: the next call, with more bytes, finds out whether it was a real frame.
static func cut(data: PackedByteArray) -> Dictionary:
	var found := _scan(data, true)
	var end: int = found.end
	return {"frames": found.frames, "left": data.slice(end)}


# Gives {frames, end}: end is where the first byte not used yet is (the start of a cut-off frame, or of the last few
# bytes that could still become a header). is_streaming keeps a cut-off frame for the next call; otherwise one is
# taken as false when a header that could be real comes after its start, as nothing more will come.
static func _scan(data: PackedByteArray, is_streaming: bool) -> Dictionary:
	var list := []
	var at := 0
	while at + 7 <= data.size():
		if not _is_header(data, at):
			at += 1
			continue
		var has_crc := (data[at + 1] & 1) == 0
		var profile := data[at + 2] >> 6
		var rate_index := (data[at + 2] >> 2) & 15
		var channels := ((data[at + 2] & 1) << 2) | (data[at + 3] >> 6)
		var length := ((data[at + 3] & 3) << 11) | (data[at + 4] << 3) | (data[at + 5] >> 5)
		var blocks := (data[at + 6] & 3) + 1
		var head := 9 if has_crc else 7
		# Something that only looks like a header: too short, a rate that doesn't exist, or no header after it.
		var next := at + length
		if length <= head or rate_index >= RATES.size() or (next + 2 <= data.size() and not _is_header(data, next)):
			at += 1
			continue
		if next > data.size():
			# Cut off at the end. Streaming, it waits for the rest: it is at most 8191 bytes (the length field is 13
			# bits), and the next call sees whether a header follows it. Otherwise a real header after it makes this
			# one a false alarm.
			if is_streaming:
				break
			if _header_after(data, at + 1):
				at += 1
				continue
			break
		if profile == LC and blocks == 1:
			list.append({"raw": data.slice(at + head, next), "rate_index": rate_index, "channels": channels})
		at = next
	return {"frames": list, "end": at}


# Whether a header that could be real starts anywhere from "from" on.
static func _header_after(data: PackedByteArray, from: int) -> bool:
	for at in range(from, data.size() - 6):
		if _is_header(data, at):
			var length := ((data[at + 3] & 3) << 11) | (data[at + 4] << 3) | (data[at + 5] >> 5)
			if length > 9 and ((data[at + 2] >> 2) & 15) < RATES.size():
				return true
	return false


# The 12 sync bits, and layer 0 (which also keeps MP3 headers out).
static func _is_header(data: PackedByteArray, at: int) -> bool:
	return data[at] == 0xFF and (data[at + 1] & 0xF6) == 0xF0
