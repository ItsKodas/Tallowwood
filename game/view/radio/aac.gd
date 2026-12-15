# An AAC-LC decoder, ported to GDScript from Symphonia's symphonia-codec-aac.
# Copyright (c) 2019-2026 The Project Symphonia Developers.
#
# Previous Author: Kostya Shishkov <kostya.shiskov@gmail.com>
#
# This source file includes code originally written for the NihAV
# project. With the author's permission, it has been relicensed for,
# and ported to the Symphonia project.
#
# This Source Code Form is subject to the terms of the Mozilla Public
# License, v. 2.0. If a copy of the MPL was not distributed with this
# file, You can obtain one at https://mozilla.org/MPL/2.0/.
class_name AacDecoder
extends RefCounted

# One raw AAC frame in (no ADTS header), 1024 samples a channel out. AAC-LC only, one or two channels, any ADTS rate.
# A frame it can't read is refused (decode_frame gives false) without an engine error, and leaves nothing behind, so
# the next good frame plays on as if the bad one had never come. HE-AAC's extra layer (SBR) is skipped: its core plays.

const ONLY_LONG := 0
const LONG_START := 1
const EIGHT_SHORT := 2
const LONG_STOP := 3

const ZERO_HCB := 0
const RESERVED_HCB := 12
const NOISE_HCB := 13
const INTENSITY_HCB2 := 14
const INTENSITY_HCB := 15

# What can come in a raw frame.
const SCE := 0
const CPE := 1
const CCE := 2
const LFE := 3
const DSE := 4
const PCE := 5
const FIL := 6
const END := 7

const SCALE_LONG := 1.0 / 2048.0
const SCALE_SHORT := 1.0 / 256.0
const NOISE_SEED := 0x1f2e3d4c
# Lets the bit reader look a few bytes past the end without going off the array.
const PADDING := [0, 0, 0, 0, 0, 0, 0, 0]

# The last frame's sound, 1024 samples each. Mono gives the same in both.
var left := PackedFloat32Array()
var right := PackedFloat32Array()
# The window sequence of the last frame decoded: ONLY_LONG, LONG_START, EIGHT_SHORT or LONG_STOP.
var last_window := ONLY_LONG
# Why the last frame was refused, for working out what went wrong.
var error := ""

var _rate_index := -1
var _channels := 0
var _long_bands := PackedInt32Array()
var _short_bands := PackedInt32Array()
var _tns_long := 0
var _tns_short := 0


func _init() -> void:
	for book in AacTables.LENS.size():
		trees.append(_tree(AacTables.CODES[book], AacTables.LENS[book]))
	for book in 11:
		var vals := PackedInt32Array()
		var count: int = AacTables.LENS[book].size()
		for cw in count:
			match book + 1:
				1, 2, 3, 4:
					@warning_ignore("integer_division")
					vals.append_array([cw / 27, (cw / 9) % 3, (cw / 3) % 3, cw % 3])
				5, 6:
					@warning_ignore("integer_division")
					vals.append_array([cw / 9 - 4, cw % 9 - 4])
				7, 8:
					@warning_ignore("integer_division")
					vals.append_array([cw / 8, cw % 8])
				9, 10:
					@warning_ignore("integer_division")
					vals.append_array([cw / 13, cw % 13])
				11:
					@warning_ignore("integer_division")
					vals.append_array([cw / 17, cw % 17])
		pair_values.append(vals)
	pow43.resize(8192)
	for i in 8192:
		pow43[i] = pow(float(i), 4.0 / 3.0)
	normal_scf.resize(256)
	intensity_scf.resize(256)
	for i in 256:
		normal_scf[i] = pow(2.0, 0.25 * float(i - 56 - 100))
		intensity_scf[i] = pow(0.5, 0.25 * float(i - 155))
	sine_long = _sine(1024)
	sine_short = _sine(128)
	kbd_long = _kbd(4.0, 1024)
	kbd_short = _kbd(6.0, 128)
	for m in [1024, 128]:
		_make_twiddles(m)
	pcm_long.resize(2048)
	pcm_short.resize(1152)
	ms_used.resize(8 * 64)
	left.resize(1024)
	right.resize(1024)
	set_format(4, 2)


# The ADTS rate index (0 to 12, see Adts.RATES) and channel count the frames will have. Changing either starts afresh.
func set_format(rate_index: int, channels: int) -> void:
	if rate_index == _rate_index and channels == _channels:
		return
	_rate_index = rate_index
	_channels = channels
	if not _is_playable():
		return
	_long_bands = PackedInt32Array(AacTables.LONG_BANDS[rate_index])
	_short_bands = PackedInt32Array(AacTables.SHORT_BANDS[rate_index])
	_tns_long = AacTables.TNS_MAX_LONG[rate_index]
	_tns_short = AacTables.TNS_MAX_SHORT[rate_index]
	ics0 = Ics.new(_long_bands, _short_bands)
	ics1 = Ics.new(_long_bands, _short_bands)
	spare = Ics.new(_long_bands, _short_bands)
	lcg = NOISE_SEED
	last_window = ONLY_LONG


func _is_playable() -> bool:
	return _rate_index >= 0 and _rate_index < AacTables.LONG_BANDS.size() and _channels >= 1 and _channels <= 2


# Gives false, and leaves left and right as they were, for a frame it can't play.
func decode_frame(raw: PackedByteArray) -> bool:
	error = ""
	if not _is_playable():
		error = "unsupported format"
		return false
	buf = raw.duplicate()
	end_bit = buf.size() * 8
	buf.append_array(PADDING)
	pos = 0
	ics0.keep()
	ics1.keep()
	var lcg_was := lcg
	var filled := _read_elements()
	if error == "" and filled == 0:
		error = "no sound in it"
	if error != "":
		ics0.put_back()
		ics1.put_back()
		lcg = lcg_was
		return false
	_synth(ics0, left)
	if filled == 1:
		right = left.duplicate()
	else:
		_synth(ics1, right)
	last_window = ics0.window_sequence
	return true


# Reads every element up to the end one. Gives how many channels it filled.
func _read_elements() -> int:
	var filled := 0
	while error == "":
		if end_bit - pos < 3:
			_fail("no end")
			break
		var id := _bits(3)
		match id:
			SCE:
				_bits(4)
				if filled >= _channels:
					_fail("more channels than promised")
				else:
					_decode_ics(ics0 if filled == 0 else ics1, false)
					filled += 1
			CPE:
				_bits(4)
				if filled + 2 > _channels:
					_fail("more channels than promised")
				else:
					_decode_cpe()
					filled += 2
			LFE:
				# Read past it, and nothing plays it.
				_bits(4)
				_decode_ics(spare, false)
			DSE:
				_bits(4)
				var align := _bit() == 1
				var count := _bits(8)
				if count == 255:
					count += _bits(8)
				if align:
					pos = (pos + 7) & ~7
				pos += count * 8
			FIL:
				# HE-AAC's extra layer comes in these, and is skipped.
				var count := _bits(4)
				if count == 15:
					count += _bits(8) - 1
				pos += count * 8
			END:
				break
			_:
				# A coupling channel or a program config: more than one or two plain channels.
				_fail("element %d" % id)
		if pos > end_bit:
			_fail("past the end")
	return filled


# Keeps the first reason.
func _fail(why: String) -> void:
	if error == "":
		error = why


# ---- bits ----
var buf := PackedByteArray()
var pos := 0
var end_bit := 0

# Reading past the end gives 0 and refuses the frame.
func _bit() -> int:
	if pos >= end_bit:
		_fail("past the end")
		return 0
	var b := (buf[pos >> 3] >> (7 - (pos & 7))) & 1
	pos += 1
	return b

func _bits(n: int) -> int:
	if n == 0:
		return 0
	if pos + n > end_bit:
		_fail("past the end")
		pos = end_bit
		return 0
	var p := pos >> 3
	var v := (buf[p] << 24) | (buf[p + 1] << 16) | (buf[p + 2] << 8) | buf[p + 3]
	v = (v << (pos & 7)) & 0xFFFFFFFF
	pos += n
	return v >> (32 - n)

# ---- tables ----
var trees := []
var pair_values := []
var pow43 := PackedFloat32Array()
var normal_scf := PackedFloat32Array()
var intensity_scf := PackedFloat32Array()
var sine_long := PackedFloat32Array()
var sine_short := PackedFloat32Array()
var kbd_long := PackedFloat32Array()
var kbd_short := PackedFloat32Array()
var fft_cos := {}
var fft_sin := {}
var pre_cos := {}
var pre_sin := {}
var post_cos := {}
var post_sin := {}

func _tree(codes: Array, lens: Array) -> PackedInt32Array:
	var tree := PackedInt32Array([0, 0])
	for s in codes.size():
		var node := 0
		var length: int = lens[s]
		var code: int = codes[s]
		for b in range(length - 1, -1, -1):
			var slot := node * 2 + ((code >> b) & 1)
			if b == 0:
				tree[slot] = -(s + 1)
			else:
				if tree[slot] == 0:
					tree.append(0)
					tree.append(0)
					@warning_ignore("integer_division")
					tree[slot] = tree.size() / 2 - 1
				node = tree[slot]
	return tree

func _vlc(tree: PackedInt32Array) -> int:
	var node := 0
	while true:
		if pos >= end_bit:
			_fail("past the end")
			return 0
		var t := tree[node * 2 + ((buf[pos >> 3] >> (7 - (pos & 7))) & 1)]
		pos += 1
		if t < 0:
			return -t - 1
		if t == 0:
			_fail("bad code")
			return 0
		node = t
	return 0

func _sine(size: int) -> PackedFloat32Array:
	var w := PackedFloat32Array()
	w.resize(size)
	for n in size:
		w[n] = sin((float(n) + 0.5) * PI / float(2 * size))
	return w

func _kbd(alpha: float, size: int) -> PackedFloat32Array:
	var dlen := float(size)
	var alpha2 := (alpha * PI / dlen) * (alpha * PI / dlen)
	var kb := PackedFloat64Array()
	var total := 0.0
	for n in size:
		var x := float(n * (size - n)) * alpha2
		var val := 1.0
		for k in range(63, 0, -1):
			val = val * x / float(k * k) + 1.0
		total += val
		kb.append(total)
	total += 1.0
	var w := PackedFloat32Array()
	w.resize(size)
	for n in size:
		w[n] = sqrt(kb[n] / total)
	return w

# ---- transform ----
func _make_twiddles(m: int) -> void:
	@warning_ignore("integer_division")
	var h := m / 2
	var pc := PackedFloat32Array()
	var ps := PackedFloat32Array()
	var qc := PackedFloat32Array()
	var qs := PackedFloat32Array()
	for k in h:
		pc.append(cos(-PI * (float(k) + 0.25) / float(m)))
		ps.append(sin(-PI * (float(k) + 0.25) / float(m)))
		qc.append(cos(-PI * float(k) / float(m)))
		qs.append(sin(-PI * float(k) / float(m)))
	pre_cos[m] = pc
	pre_sin[m] = ps
	post_cos[m] = qc
	post_sin[m] = qs
	var fc := PackedFloat32Array()
	var fs := PackedFloat32Array()
	@warning_ignore("integer_division")
	for k in h / 2:
		fc.append(cos(-2.0 * PI * float(k) / float(h)))
		fs.append(sin(-2.0 * PI * float(k) / float(h)))
	fft_cos[h] = fc
	fft_sin[h] = fs

func _fft(re: PackedFloat32Array, im: PackedFloat32Array, n: int) -> void:
	var j := 0
	for i in range(1, n):
		var bit := n >> 1
		while j & bit:
			j ^= bit
			bit >>= 1
		j |= bit
		if i < j:
			var t := re[i]
			re[i] = re[j]
			re[j] = t
			t = im[i]
			im[i] = im[j]
			im[j] = t
	var tc: PackedFloat32Array = fft_cos[n]
	var ts: PackedFloat32Array = fft_sin[n]
	var size := 2
	while size <= n:
		var half := size >> 1
		@warning_ignore("integer_division")
		var step := n / size
		var start := 0
		while start < n:
			var k := 0
			for a in range(start, start + half):
				var b := a + half
				var wr := tc[k]
				var wi := ts[k]
				var xr := re[b] * wr - im[b] * wi
				var xi := re[b] * wi + im[b] * wr
				re[b] = re[a] - xr
				im[b] = im[a] - xi
				re[a] += xr
				im[a] += xi
				k += step
			start += size
		size <<= 1

# IMDCT of m coefficients (from x at offset xo) into 2m samples (into y at offset yo), times scale.
func _imdct(x: PackedFloat32Array, xo: int, m: int, y: PackedFloat32Array, yo: int, scale: float) -> void:
	var h := m >> 1
	var re := PackedFloat32Array()
	var im := PackedFloat32Array()
	re.resize(h)
	im.resize(h)
	var pc: PackedFloat32Array = pre_cos[m]
	var ps: PackedFloat32Array = pre_sin[m]
	for k in h:
		var a := x[xo + 2 * k]
		var b := x[xo + m - 1 - 2 * k]
		re[k] = a * pc[k] - b * ps[k]
		im[k] = a * ps[k] + b * pc[k]
	_fft(re, im, h)
	var qc: PackedFloat32Array = post_cos[m]
	var qs: PackedFloat32Array = post_sin[m]
	var u := PackedFloat32Array()
	u.resize(m)
	for k in h:
		var zr := re[k] * qc[k] - im[k] * qs[k]
		var zi := re[k] * qs[k] + im[k] * qc[k]
		u[2 * k] = zr * scale
		u[m - 1 - 2 * k] = -zi * scale
	for n in h:
		y[yo + n] = u[n + h]
	for n in range(h, 3 * h):
		y[yo + n] = -u[3 * h - 1 - n]
	for n in range(3 * h, 4 * h):
		y[yo + n] = -u[n - 3 * h]


# ---- channel state ----
class Ics:
	var window_sequence := 0
	var prev_window_sequence := 0
	var window_shape := false
	var prev_window_shape := false
	var grouping := [false, false, false, false, false, false, false, false]
	var group_start := PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0])
	var window_groups := 1
	var num_windows := 1
	var max_sfb := 0
	var long_win := true
	var global_gain := 0
	var sfb_cb := PackedInt32Array()
	var scales := PackedFloat32Array()
	var coeffs := PackedFloat32Array()
	var delay := PackedFloat32Array()
	var pulse := []
	var tns := []
	var long_bands := PackedInt32Array()
	var short_bands := PackedInt32Array()
	# The windows as they were before this frame, put back if it's refused.
	var _kept_sequence := 0
	var _kept_prev_sequence := 0
	var _kept_shape := false
	var _kept_prev_shape := false

	func _init(long: PackedInt32Array, short: PackedInt32Array) -> void:
		long_bands = long
		short_bands = short
		sfb_cb.resize(8 * 64)
		scales.resize(8 * 64)
		coeffs.resize(1024)
		delay.resize(1024)

	func bands() -> PackedInt32Array:
		return long_bands if long_win else short_bands

	func group_start_of(g: int) -> int:
		if g == 0:
			return 0
		if g >= window_groups:
			return 1 if long_win else 8
		return group_start[g]

	func copy_common(other: Ics) -> void:
		prev_window_sequence = window_sequence
		prev_window_shape = window_shape
		window_sequence = other.window_sequence
		window_shape = other.window_shape
		grouping = other.grouping.duplicate()
		group_start = other.group_start.duplicate()
		window_groups = other.window_groups
		num_windows = other.num_windows
		max_sfb = other.max_sfb
		long_win = other.long_win

	func keep() -> void:
		_kept_sequence = window_sequence
		_kept_prev_sequence = prev_window_sequence
		_kept_shape = window_shape
		_kept_prev_shape = prev_window_shape

	func put_back() -> void:
		window_sequence = _kept_sequence
		prev_window_sequence = _kept_prev_sequence
		window_shape = _kept_shape
		prev_window_shape = _kept_prev_shape

var ics0: Ics
var ics1: Ics
# Where a low-frequency channel is read into, and left.
var spare: Ics
var lcg := NOISE_SEED
var ms_used := PackedByteArray()
var pcm_long := PackedFloat32Array()
var pcm_short := PackedFloat32Array()

# ---- ICS parsing ----
func _decode_info(ics: Ics) -> void:
	ics.prev_window_sequence = ics.window_sequence
	ics.prev_window_shape = ics.window_shape
	if _bit():
		_fail("reserved bit")
		return
	ics.window_sequence = _bits(2)
	ics.window_shape = _bit() == 1
	ics.window_groups = 1
	if ics.window_sequence == EIGHT_SHORT:
		ics.long_win = false
		ics.num_windows = 8
		ics.max_sfb = _bits(4)
		for i in 7:
			ics.grouping[i] = _bit() == 1
			if not ics.grouping[i]:
				ics.group_start[ics.window_groups] = i + 1
				ics.window_groups += 1
	else:
		ics.long_win = true
		ics.num_windows = 1
		ics.max_sfb = _bits(6)
		if _bit():
			_fail("predictor data")
			return
	if ics.max_sfb + 1 > ics.bands().size():
		_fail("max_sfb too big")

func _decode_ics(ics: Ics, common_window: bool) -> void:
	ics.global_gain = _bits(8)
	if not common_window:
		_decode_info(ics)
		if error != "":
			return
	# sections
	var sect_bits := 5 if ics.long_win else 3
	var esc := (1 << sect_bits) - 1
	for g in ics.window_groups:
		var k := 0
		var sections := 0
		while k < ics.max_sfb:
			if sections >= 64 or error != "":
				_fail("too many sections")
				return
			var cb := _bits(4)
			if cb == RESERVED_HCB:
				_fail("reserved book")
				return
			var length := 0
			while true:
				var incr := _bits(sect_bits)
				length += incr
				if incr < esc:
					break
			if k + length > ics.max_sfb:
				_fail("section too long")
				return
			for sfb in range(k, k + length):
				ics.sfb_cb[g * 64 + sfb] = cb
			k += length
			sections += 1
	# scale factors
	var noise_first := true
	var scf_intensity := 155
	var scf_noise := ics.global_gain - 90 + 100
	var scf_normal := ics.global_gain
	var scf_tree: PackedInt32Array = trees[11]
	for g in ics.window_groups:
		for sfb in ics.max_sfb:
			var cb := ics.sfb_cb[g * 64 + sfb]
			var at := g * 64 + sfb
			if cb == ZERO_HCB:
				ics.scales[at] = 0.0
			elif cb == INTENSITY_HCB or cb == INTENSITY_HCB2:
				scf_intensity += _vlc(scf_tree) - 60
				if scf_intensity < 0 or scf_intensity > 255:
					_fail("intensity scale")
					return
				ics.scales[at] = intensity_scf[scf_intensity]
			elif cb == NOISE_HCB:
				if noise_first:
					noise_first = false
					scf_noise += _bits(9) - 256
				else:
					scf_noise += _vlc(scf_tree) - 60
				if scf_noise < 0 or scf_noise > 255:
					_fail("noise scale")
					return
				ics.scales[at] = normal_scf[scf_noise]
			else:
				scf_normal += _vlc(scf_tree) - 60
				if scf_normal < 0 or scf_normal > 255:
					_fail("normal scale")
					return
				ics.scales[at] = normal_scf[scf_normal]
	# pulse
	ics.pulse = []
	if _bit():
		if not ics.long_win:
			_fail("pulse in short window")
			return
		var count := _bits(2) + 1
		var start_sfb := _bits(6)
		var offs := []
		var amps := []
		for i in count:
			offs.append(_bits(5))
			amps.append(_bits(4))
		ics.pulse = [count, start_sfb, offs, amps]
	# tns
	ics.tns = []
	if _bit():
		var max_order := 12 if ics.long_win else 7
		for w in ics.num_windows:
			var filters := []
			var n_filt := _bits(2 if ics.long_win else 1)
			var coef_res := _bit() == 1 if n_filt != 0 else false
			for f in n_filt:
				var length := _bits(6 if ics.long_win else 4)
				var order := _bits(5 if ics.long_win else 3)
				if order > max_order:
					_fail("tns order")
					return
				var direction := false
				var coef := PackedFloat32Array()
				coef.resize(21)
				if order > 0:
					direction = _bit() == 1
					var compress := _bit() == 1
					var res_bits := 4 if coef_res else 3
					if compress:
						res_bits -= 1
					var sign_mask := 1 << (res_bits - 1)
					var fac_base := 8.0 if coef_res else 4.0
					var iqfac := (fac_base - 0.5) / (PI / 2.0)
					var iqfac_m := (fac_base + 0.5) / (PI / 2.0)
					var tmp := PackedFloat32Array()
					tmp.resize(20)
					for i in order:
						var val := _bits(res_bits)
						var c := float(val - (1 << res_bits)) if (val & sign_mask) != 0 else float(val)
						tmp[i] = sin(c / iqfac if c >= 0.0 else c / iqfac_m)
					var b := PackedFloat32Array()
					b.resize(21)
					for m in range(1, order + 1):
						for i in range(1, m):
							b[i] = coef[i - 1] + tmp[m - 1] * coef[m - i - 1]
						for i in m - 1:
							coef[i] = b[i + 1]
						coef[m - 1] = tmp[m - 1]
				filters.append([length, order, direction, coef])
			ics.tns.append(filters)
	# gain control
	if _bit():
		_fail("gain control")
		return
	# spectrum
	ics.coeffs.fill(0.0)
	var bands := ics.bands()
	for g in ics.window_groups:
		var cur_w := ics.group_start_of(g)
		var next_w := ics.group_start_of(g + 1)
		for sfb in ics.max_sfb:
			var cb := ics.sfb_cb[g * 64 + sfb]
			if cb == ZERO_HCB or cb == INTENSITY_HCB or cb == INTENSITY_HCB2:
				continue
			var scale := ics.scales[g * 64 + sfb]
			var start: int = bands[sfb]
			var end: int = bands[sfb + 1]
			for w in range(cur_w, next_w):
				var from := start + w * 128
				var to := end + w * 128
				if cb == NOISE_HCB:
					_noise(ics.coeffs, from, to, scale)
				else:
					_spectrum(cb, ics.coeffs, from, to, scale)
				if error != "":
					return

func _noise(c: PackedFloat32Array, from: int, to: int, sf: float) -> void:
	var energy := 0.0
	for i in range(from, to):
		lcg = (lcg * 1664525 + 1013904223) & 0xFFFFFFFF
		var v := float(lcg - 0x100000000 if lcg >= 0x80000000 else lcg)
		c[i] = v
		energy += v * v
	var scale := sf / sqrt(energy)
	for i in range(from, to):
		c[i] *= scale

func _spectrum(cb: int, c: PackedFloat32Array, from: int, to: int, scale: float) -> void:
	var tree: PackedInt32Array = trees[cb - 1]
	var vals: PackedInt32Array = pair_values[cb - 1]
	if cb <= 4:
		var i := from
		while i < to:
			var at := _vlc(tree) * 4
			for q in 4:
				var a := vals[at + q]
				if cb <= 2:
					c[i + q] = float(a - 1) * scale
				elif a != 0:
					var sign := 1.0 - 2.0 * float(_bit())
					c[i + q] = sign * (scale if a == 1 else 2.51984209978974632953 * scale)
			i += 4
		return
	var i := from
	while i < to:
		var at := _vlc(tree) * 2
		var a := vals[at]
		var b := vals[at + 1]
		if cb <= 6:
			c[i] = (-pow43[-a] if a < 0 else pow43[a]) * scale
			c[i + 1] = (-pow43[-b] if b < 0 else pow43[b]) * scale
		else:
			var sa := 1.0 - 2.0 * float(_bit()) if a != 0 else 1.0
			var sb := 1.0 - 2.0 * float(_bit()) if b != 0 else 1.0
			if cb == 11:
				if a == 16:
					a = _escape()
				if b == 16:
					b = _escape()
			c[i] = sa * pow43[a] * scale
			c[i + 1] = sb * pow43[b] * scale
		i += 2

func _escape() -> int:
	var n := 0
	while _bit() == 1:
		n += 1
		if n >= 9:
			_fail("escape too long")
			return 0
	return (1 << (n + 4)) + _bits(n + 4)

# ---- channel pair ----
func _decode_cpe() -> void:
	var common_window := _bit() == 1
	var ms_present := 0
	if common_window:
		_decode_info(ics0)
		if error != "":
			return
		ms_present = _bits(2)
		if ms_present == 3:
			_fail("ms mask")
			return
		for g in ics0.window_groups:
			for sfb in ics0.max_sfb:
				if ms_present == 1:
					ms_used[g * 64 + sfb] = _bit()
				else:
					ms_used[g * 64 + sfb] = 1 if ms_present == 2 else 0
		ics1.copy_common(ics0)
	_decode_ics(ics0, common_window)
	if error != "":
		return
	_decode_ics(ics1, common_window)
	if error != "" or not common_window:
		return
	var bands := ics0.bands()
	var g := 0
	for w in ics0.num_windows:
		if w > 0 and not ics0.grouping[w - 1]:
			g += 1
		for sfb in ics0.max_sfb:
			var start: int = w * 128 + bands[sfb]
			var end: int = w * 128 + bands[sfb + 1]
			var cb1 := ics1.sfb_cb[g * 64 + sfb]
			if cb1 == INTENSITY_HCB or cb1 == INTENSITY_HCB2:
				var invert := ms_present == 1 and ms_used[g * 64 + sfb] == 1
				var dir := 1.0 if cb1 == INTENSITY_HCB else -1.0
				var factor := -1.0 if invert else 1.0
				var scale := dir * factor * ics1.scales[g * 64 + sfb]
				for i in range(start, end):
					ics1.coeffs[i] = scale * ics0.coeffs[i]
			elif ics0.sfb_cb[g * 64 + sfb] == NOISE_HCB or cb1 == NOISE_HCB:
				pass
			elif ms_used[g * 64 + sfb] == 1:
				for i in range(start, end):
					var m := ics0.coeffs[i]
					var s := ics1.coeffs[i]
					ics0.coeffs[i] = m + s
					ics1.coeffs[i] = m - s

# ---- synthesis ----
func _synth(ics: Ics, dst: PackedFloat32Array) -> void:
	var bands := ics.bands()
	var c := ics.coeffs
	if ics.pulse.size() > 0:
		var start_sfb: int = ics.pulse[1]
		if start_sfb < bands.size() - 1:
			var k: int = bands[start_sfb]
			var band := start_sfb
			for p in int(ics.pulse[0]):
				k += int(ics.pulse[2][p])
				if k >= 1024:
					break
				while bands[band + 1] <= k:
					band += 1
				var scale := ics.scales[band]
				var base := 0.0
				if c[k] != 0.0 and scale != 0.0:
					base = pow(absf(c[k]) / scale, 0.75) * signf(c[k])
				base += float(ics.pulse[3][p]) if base > 0.0 else -float(ics.pulse[3][p])
				c[k] = signf(base) * pow(absf(base), 4.0 / 3.0) * scale
	if ics.tns.size() > 0:
		var max_bands := mini(_tns_long if ics.long_win else _tns_short, ics.max_sfb)
		for w in ics.num_windows:
			var bottom := bands.size() - 1
			for f in ics.tns[w]:
				var top := bottom
				bottom = maxi(top - int(f[0]), 0)
				var order: int = f[1]
				if order == 0:
					continue
				var start: int = w * 128 + bands[mini(bottom, max_bands)]
				var end: int = w * 128 + bands[mini(top, max_bands)]
				var lpc: PackedFloat32Array = f[3]
				if not f[2]:
					var m := 0
					for i in range(start, end):
						for j in mini(order, m):
							c[i] -= c[i - j - 1] * lpc[j]
						m += 1
				else:
					var m := 0
					for i in range(end - 1, start - 1, -1):
						for j in mini(order, m):
							c[i] -= c[i + j + 1] * lpc[j]
						m += 1
	_window(ics, dst)

func _window(ics: Ics, dst: PackedFloat32Array) -> void:
	var seq := ics.window_sequence
	var long_win := kbd_long if ics.window_shape else sine_long
	var short_win := kbd_short if ics.window_shape else sine_short
	var prev_long := kbd_long if ics.prev_window_shape else sine_long
	var prev_short := kbd_short if ics.prev_window_shape else sine_short
	var delay := ics.delay
	if seq != EIGHT_SHORT:
		_imdct(ics.coeffs, 0, 1024, pcm_long, 0, SCALE_LONG)
	else:
		for w in 8:
			_imdct(ics.coeffs, w * 128, 128, pcm_long, w * 256, SCALE_SHORT)
		pcm_short.fill(0.0)
		for w in 8:
			var src := w * 256
			if w > 0:
				for i in 128:
					pcm_short[w * 128 + i] += pcm_long[src + i] * short_win[i]
					pcm_short[w * 128 + i + 128] += pcm_long[src + i + 128] * short_win[127 - i]
			else:
				for i in 128:
					pcm_short[i] = pcm_long[src + i] * prev_short[i]
					pcm_short[i + 128] = pcm_long[src + i + 128] * short_win[127 - i]
	match seq:
		ONLY_LONG, LONG_START:
			for i in 1024:
				dst[i] = delay[i] + pcm_long[i] * prev_long[i]
		EIGHT_SHORT:
			for i in 448:
				dst[i] = delay[i]
			for i in range(448, 1024):
				dst[i] = delay[i] + pcm_short[i - 448]
		LONG_STOP:
			for i in 448:
				dst[i] = delay[i]
			for i in range(448, 576):
				dst[i] = delay[i] + pcm_long[i] * prev_short[i - 448]
			for i in range(576, 1024):
				dst[i] = delay[i] + pcm_long[i]
	match seq:
		ONLY_LONG, LONG_STOP:
			for i in 1024:
				delay[i] = pcm_long[i + 1024] * long_win[1023 - i]
		EIGHT_SHORT:
			for i in 576:
				delay[i] = pcm_short[i + 576]
			for i in range(576, 1024):
				delay[i] = 0.0
		LONG_START:
			for i in 448:
				delay[i] = pcm_long[i + 1024]
			for i in range(448, 576):
				delay[i] = pcm_long[i + 1024] * short_win[127 - (i - 448)]
			for i in range(576, 1024):
				delay[i] = 0.0

