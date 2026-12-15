class_name Mp3Frames
extends RefCounted

# Cuts MP3 bytes (MPEG-1 Layer III only, what the stations send) into whole frames.

const BITRATES := [0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320]
const RATES := [44100, 48000, 32000]


# Gives {frames: Array[PackedByteArray], left}: left is what comes after the last whole frame, to put in front of
# the next bytes of the stream. Junk between frames is skipped.
static func cut(data: PackedByteArray) -> Dictionary:
	var frames: Array[PackedByteArray] = []
	var at := 0
	while at + 4 <= data.size():
		var length := _length(data, at)
		if length == 0:
			at += 1
			continue
		var next := at + length
		if next + 2 <= data.size() and not _is_sync(data, next):
			at += 1
			continue
		if next > data.size():
			# Cut off at the end, unless another header follows, which would make this one a false alarm.
			if _header_after(data, at + 1):
				at += 1
				continue
			break
		frames.append(data.slice(at, next))
		at = next
	return {"frames": frames, "left": data.slice(at)}


# The sample rate of a frame, or 0 if it is not one.
static func rate_of(frame: PackedByteArray) -> int:
	if frame.size() < 4 or _length(frame, 0) == 0:
		return 0
	return RATES[(frame[2] >> 2) & 3]


# How long the frame starting at "at" is, or 0 if there is no MPEG-1 Layer III header there.
static func _length(data: PackedByteArray, at: int) -> int:
	if at + 4 > data.size() or data[at] != 0xFF or (data[at + 1] & 0xE0) != 0xE0:
		return 0
	var version := (data[at + 1] >> 3) & 3
	var layer := (data[at + 1] >> 1) & 3
	var bitrate := (data[at + 2] >> 4) & 15
	var rate := (data[at + 2] >> 2) & 3
	var pad := (data[at + 2] >> 1) & 1
	if version != 3 or layer != 1 or bitrate == 0 or bitrate == 15 or rate == 3:
		return 0
	@warning_ignore("integer_division")
	return 144 * int(BITRATES[bitrate]) * 1000 / int(RATES[rate]) + pad


static func _is_sync(data: PackedByteArray, at: int) -> bool:
	return data[at] == 0xFF and (data[at + 1] & 0xE0) == 0xE0


static func _header_after(data: PackedByteArray, from: int) -> bool:
	for at in range(from, data.size() - 3):
		if _length(data, at) > 0:
			return true
	return false
