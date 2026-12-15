class_name StationStream
extends RefCounted

# One station's sound, fetched and decoded on a thread of its own. The source (see RadioSources) runs on that thread
# and hands sound over with give; players on the main thread take it out with pull, each reader at its own place.
# Nothing here waits on the thread except join, and join is only called once is_finished() is true (or at quit).
#
# The sound is kept as a queue of chunks, oldest first, holding at most KEEP seconds. Giving adds a whole chunk to the
# queue without copying its samples under the lock; pulling copies out what one player asks for (a fraction of a
# second) while it holds the lock. Positions count frames from the start of the stream.

# Seconds of sound kept at most; a reader further behind jumps forward to the oldest kept. A reader back from a
# pause of FRESH_MSEC or more jumps to the furthest reader still pulling instead.
const KEEP := 8.0
# A reader that hasn't pulled for this long doesn't hold the stream back.
const FRESH_MSEC := 2000
const STEP_MSEC := 50

# Seconds between a failed source and the next try. Tests set it shorter before start().
var retry_seconds := RadioDial.RETRY

var _source: Callable
var _thread := Thread.new()
var _lock := Mutex.new()
var _stopping := false
var _status := "tuning"
var _rate := 0
var _chunks: Array[PackedVector2Array] = []
var _starts := PackedInt64Array()
# The position just after the newest sound.
var _written := 0
# The furthest any reader has got; where "ahead" counts from when no reader is pulling.
var _mark := 0
# Reader id -> its position, and -> when it last pulled (Time.get_ticks_msec()).
var _at := {}
var _pulled := {}
var _next_reader := 1


# source.call(stream) runs on the stream's thread, giving sound until stopped; returning means it failed. Whoever
# starts a stream keeps a reference to it until join(): the thread doesn't hold one.
func _init(source: Callable) -> void:
	_source = source


func start() -> void:
	if not _thread.is_started():
		_thread.start(_run)


# Sets the stop flag and returns at once. The thread closes its own connection and ends.
func stop() -> void:
	_lock.lock()
	_stopping = true
	_lock.unlock()


func is_stopping() -> bool:
	_lock.lock()
	var stopping := _stopping
	_lock.unlock()
	return stopping


func is_finished() -> bool:
	return not _thread.is_started() or not _thread.is_alive()


# Only once is_finished() is true, or at quit after stop().
func join() -> void:
	if _thread.is_started():
		_thread.wait_to_finish()


# "tuning" until the first sound, "playing" once sound has come, "no_signal" after the source failed (until sound
# comes again).
func status() -> String:
	_lock.lock()
	var now := _status
	_lock.unlock()
	return now


# The sample rate of the sound, or 0 before any has come.
func rate() -> int:
	_lock.lock()
	var now := _rate
	_lock.unlock()
	return now


# Seconds of sound buffered ahead of the slowest reader that is pulling.
func ahead() -> float:
	_lock.lock()
	var frames := _ahead_frames(Time.get_ticks_msec())
	var now_rate := _rate
	_lock.unlock()
	return float(frames) / now_rate if now_rate > 0 else 0.0


# A new reader starts where the furthest reader is, so two players of one stream never echo. With no other reader,
# it starts where the last one got to (or at the first sound), with what is buffered ahead of that.
func add_reader() -> int:
	_lock.lock()
	var id := _next_reader
	_next_reader += 1
	var at := -1
	for other: int in _at.values():
		at = maxi(at, other)
	if at < 0:
		at = _mark
	_at[id] = at
	_pulled[id] = Time.get_ticks_msec()
	_lock.unlock()
	return id


func drop_reader(reader: int) -> void:
	_lock.lock()
	_at.erase(reader)
	_pulled.erase(reader)
	_lock.unlock()


# The next "frames" frames for this reader, with silence where nothing has come yet. Never waits.
func pull(reader: int, frames: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	frames = maxi(frames, 0)
	var now := Time.get_ticks_msec()
	_lock.lock()
	if _at.has(reader):
		var at: int = _at[reader]
		var pulled: int = _pulled[reader]
		if now - pulled >= FRESH_MSEC:
			# Back from a pause: in step with the others again, so two radios on one station never echo.
			at = _furthest_fresh(now, reader)
		at = maxi(at, _oldest())
		if at < _written:
			var i := _starts.bsearch(at, false) - 1
			while out.size() < frames and i < _chunks.size():
				var chunk := _chunks[i]
				var from := at - _starts[i]
				var take := mini(chunk.size() - from, frames - out.size())
				out.append_array(chunk.slice(from, from + take))
				at += take
				i += 1
		_at[reader] = at
		_pulled[reader] = now
		_mark = maxi(_mark, at)
	_lock.unlock()
	out.resize(frames)
	return out


# Called by the source on the stream's thread. Every sample is kept within [-1, 1] (a damaged AAC frame can be
# loud). Sleeps while AHEAD seconds or more are buffered; gives up when stopped.
func give(left: PackedFloat32Array, right: PackedFloat32Array, sample_rate: int) -> void:
	var count := mini(left.size(), right.size())
	var sound := PackedVector2Array()
	sound.resize(count)
	for i in count:
		sound[i] = Vector2(clampf(left[i], -1.0, 1.0), clampf(right[i], -1.0, 1.0))
	_keep(sound, sample_rate)


# Like give, for sound that is already in frames (MP3).
func give_frames(sound: PackedVector2Array, sample_rate: int) -> void:
	var kept := sound.duplicate()
	var low := Vector2(-1.0, -1.0)
	var high := Vector2(1.0, 1.0)
	for i in kept.size():
		kept[i] = kept[i].clamp(low, high)
	_keep(kept, sample_rate)


func _keep(sound: PackedVector2Array, sample_rate: int) -> void:
	if sound.is_empty() or sample_rate <= 0:
		return
	while true:
		_lock.lock()
		if _stopping:
			_lock.unlock()
			return
		if sample_rate != _rate:
			# A new rate starts the sound afresh; readers jump forward to it.
			_chunks.clear()
			_starts = PackedInt64Array()
			_rate = sample_rate
		if _ahead_frames(Time.get_ticks_msec()) < int(RadioDial.AHEAD * _rate):
			_chunks.append(sound)
			_starts.append(_written)
			_written += sound.size()
			var most := int(KEEP * _rate)
			while not _chunks.is_empty() and _written - _starts[0] > most:
				_chunks.pop_front()
				_starts.remove_at(0)
			_status = "playing"
			_lock.unlock()
			return
		_lock.unlock()
		OS.delay_msec(STEP_MSEC)


# Holding the lock.
func _oldest() -> int:
	return _starts[0] if not _starts.is_empty() else _written


# Holding the lock. Where the furthest reader that pulled lately is, leaving one out; else the furthest any got.
func _furthest_fresh(now: int, leaving_out: int) -> int:
	var furthest := -1
	for reader: int in _at:
		var pulled: int = _pulled[reader]
		if reader != leaving_out and now - pulled < FRESH_MSEC:
			var at: int = _at[reader]
			furthest = maxi(furthest, at)
	return furthest if furthest >= 0 else _mark


# Holding the lock. From the slowest reader that pulled lately, or else from the furthest any reader got.
func _ahead_frames(now: int) -> int:
	var base := -1
	for reader: int in _at:
		var pulled: int = _pulled[reader]
		if now - pulled < FRESH_MSEC:
			var at: int = _at[reader]
			base = at if base < 0 else mini(base, at)
	if base < 0:
		base = _mark
	return _written - maxi(base, _oldest())


func _run() -> void:
	while not is_stopping():
		# No source (a station that isn't streamed) fails at once, quietly.
		if _source.is_valid():
			_source.call(self)
		if is_stopping():
			return
		_lock.lock()
		_status = "no_signal"
		_lock.unlock()
		var until := Time.get_ticks_msec() + int(retry_seconds * 1000.0)
		while Time.get_ticks_msec() < until and not is_stopping():
			OS.delay_msec(STEP_MSEC)
