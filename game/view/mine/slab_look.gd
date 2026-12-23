class_name SlabLook
extends Node3D

# The slabs on the mine's faces, as state.mine has them, in the mine's own cells: rough rock standing out of the wall with loose rock
# heaped against it, copper showing green and pale, a crack that only shows by a light from the right side until it's chalked, the
# wedges in it, and once it's down what's left to break up. What's done to them is seen and heard here, whoever does it.

const SIZE := Vector3(1.8, 1.7, 0.3)
# How far across the crack runs, and how far down from the slab's top it can be, as a share of its height.
const CRACK_WIDE := 1.66
const CRACK_FROM := 0.22
const CRACK_TO := 0.72
const ROCKS := [Color("9b8f86"), Color("8e827b"), Color("a69a8f"), Color("877a75")]
const BEHIND := [Color("6f645f"), Color("665b58"), Color("776b65")]
const DEEP := Color("241a20")
const LIP := Color("b5a89b")
const CHALK := Color("e4dcc8")
const GREEN := GoodsLook.COPPER_GREEN
const SHINE := GoodsLook.COPPER_SHINE
# Copper's told by its twinkle too, for whoever can't tell it's green.
const TWINKLE := Color("fff2d8")
const STEEL := Color("9aa7ad")
const GOLD := Color("ffd45c")
const DUST := Color("a89a8c")
# How much of a crack that's only partly lit shows, in steps, so it doesn't creep.
const STEPS := 4
# How many blocks make up a slab.
const ACROSS := 6
const UP := 5
const DROPS_IN := 0.28
const COMES_UP_IN := 0.9

# {face: {"node", "crack", "twinkles", "slab", "lit", "levels", "stage", "deeps"}}. lit is how much light each side shows by now. deeps is how far out each of its blocks stands, across then up (_deep_at).
var _drawn := {}
var _time := 0.0
var _hill: HillLook


func _init(hill: HillLook) -> void:
	_hill = hill
	visible = false


# I've come to the mine: every slab, as it is now.
func arrive() -> void:
	visible = true
	for face in Mine.FACES.size():
		_show(face)


func leave() -> void:
	visible = false
	for face in _drawn:
		_drawn[face].node.queue_free()
	_drawn.clear()


# Something in state.mine changed (see Slabs.apply), while I'm here to see it.
func heard(change: Dictionary) -> void:
	if change.field != "slabs":
		return
	if not change.has("key"):
		arrive()
		return
	var was: Dictionary = _drawn.get(change.key, {}).get("slab", {})
	_show(change.key)
	_play_out(change, was)


# Once a frame while I'm in the mine. people is everyone here, as Slabs.raked wants them.
func step(seconds: float, people: Dictionary) -> void:
	_time += seconds
	for face: int in _drawn:
		var one: Dictionary = _drawn[face]
		if _hill.has_turned or _hill.has_shifted or not _hill.moved.is_empty():
			one.node.basis = _basis(face)
		for i in one.twinkles.size():
			one.twinkles[i].visible = int(_time * 2.2 + face * 0.7) % one.twinkles.size() == i
		if one.stage != Slabs.READ:
			continue
		# It comes up as the light stays on it, and once the host says it's seen, it's all there.
		var lit := Slabs.raked(Session.state, people, face)
		for side: String in lit:
			one.lit[side] = move_toward(one.lit[side], lit[side], seconds / Slabs.SEEN_AFTER)
		var levels := _levels(face, one.slab, one.lit)
		if levels != one.levels:
			one.levels = levels
			_show_crack(face)


# A slab's as low as the rock it's in is cut now (see HillLook.low_for), so one never stands on its own, nor hides whoever's behind it.
func _basis(face: int) -> Basis:
	var out: Vector2 = Mine.FACES[face].out
	var high := SIZE.y
	for cell in HillLook.cells_behind(Mine.FACES[face]):
		high = minf(high, _hill.high_at(cell))
	return Basis(Vector3.UP, atan2(out.x, out.y)) * Basis.from_scale(Vector3(1.0, high / SIZE.y, 1.0))


# How much of each stretch shows, in STEPS, from none to all of it. Only one that's been seen is all there.
static func _levels(face: int, slab: Dictionary, lit: Dictionary) -> Array:
	var stretches: Array = Slabs.shape(Session.state, face, slab.n).stretches
	return range(stretches.size()).map(func(i): return STEPS if slab.seen.has(i) else mini(ceili(lit[stretches[i].side] * STEPS), STEPS - 1))


# How high up the slab its crack is, this much of the way across.
static func _crack_high(about: Dictionary, across: float) -> float:
	return SIZE.y * (1.0 - lerpf(CRACK_FROM, CRACK_TO, Slabs.crack_at(about, across)))


func _show(face: int) -> void:
	if _drawn.has(face):
		_drawn[face].node.queue_free()
		_drawn.erase(face)
	var slab: Dictionary = Session.state.get("mine", Slabs.none()).slabs.get(face, {})
	if slab.is_empty():
		return
	var at: Vector2 = Mine.FACES[face].at
	var holder := Node3D.new()
	holder.position = Vector3(at.x, 0.0, at.y)
	holder.basis = _basis(face)
	add_child(holder)
	var one := {"node": holder, "slab": slab, "crack": null, "twinkles": [], "lit": {"left": 0.0, "right": 0.0}, "levels": [], "deeps": [], "stage": Slabs.stage(slab, Slabs.shape(Session.state, face, slab.n))}
	_drawn[face] = one
	var luck := RandomNumberGenerator.new()
	luck.seed = slab.n * 977 + face
	if one.stage in ["", Slabs.BREAK]:
		holder.add_child(_bare(luck).node())
		if one.stage == Slabs.BREAK:
			holder.add_child(_heap(slab, luck).node())
		return
	holder.add_child(_whole(luck, one.deeps).node())
	for i in 4:
		var twinkle := Blocks.new()
		if i < 3:
			twinkle.box(Vector3(luck.randf_range(-0.75, 0.75), luck.randf_range(0.2, 1.5), SIZE.z + 0.09), Vector3(0.09, 0.09, 0.04), TWINKLE)
		one.twinkles.append(twinkle.node())
		holder.add_child(one.twinkles[i])
	if slab.loose < Slabs.LOOSE:
		holder.add_child(_loose(slab.loose, luck).node())
	one.levels = _levels(face, slab, one.lit)
	_show_crack(face)


# Uneven blocks, the middle ones standing out furthest, with copper in them.
func _whole(luck: RandomNumberGenerator, deeps: Array) -> Blocks:
	var out := Blocks.new()
	var wide := SIZE.x / ACROSS
	var high := SIZE.y / UP
	for x in ACROSS:
		for y in UP:
			var deep := SIZE.z + luck.randf_range(-0.06, 0.05) - (0.1 if x in [0, 5] or y == 4 else 0.0)
			var up := high if y < 4 else high * luck.randf_range(0.5, 1.0)
			deeps.append(deep)
			out.box(Vector3((x - 2.5) * wide, y * high + up / 2.0, deep / 2.0), Vector3(wide, up, deep), ROCKS[luck.randi() % ROCKS.size()])
	for i in 7:
		var size := Vector3(luck.randf_range(0.11, 0.2), luck.randf_range(0.08, 0.14), 0.06)
		out.box(Vector3(luck.randf_range(-0.8, 0.8), luck.randf_range(0.12, 1.5), SIZE.z + 0.04), size, GREEN if i % 3 != 0 else SHINE)
	return out


# The hollow in the wall it came out of.
func _bare(luck: RandomNumberGenerator) -> Blocks:
	var out := Blocks.new()
	for x in 5:
		for y in 4:
			var deep := luck.randf_range(0.03, 0.09)
			out.box(Vector3((x - 2.0) * 0.36, y * 0.42 + 0.21, deep / 2.0), Vector3(0.36, 0.42, deep), BEHIND[luck.randi() % BEHIND.size()])
	return out


# Rock and rubble leaning on the front, in three heaps. Each swing has one off, from the left.
func _loose(gone: int, luck: RandomNumberGenerator) -> Blocks:
	var out := Blocks.new()
	for heap in Slabs.LOOSE:
		for i in 6:
			var size := luck.randf_range(0.26, 0.46)
			var middle := Vector3((heap - 1) * 0.6 + luck.randf_range(-0.2, 0.2), size * 0.4 + i * 0.21, SIZE.z + 0.3 - i * 0.045)
			var color: Color = ROCKS[luck.randi() % ROCKS.size()].darkened(0.18)
			if heap >= gone:
				out.lump(middle, Vector3(size * 1.15, size * 0.85, size), color, 6)
	return out


# What's come away, on the floor in front, a lump for each swing it still wants. One that split clean is in big pieces with copper
# right through them, and one that snapped short is smaller and duller.
func _heap(slab: Dictionary, luck: RandomNumberGenerator) -> Blocks:
	var out := Blocks.new()
	var big := 0.44 if slab.is_short else 0.6
	for i in Slabs.BREAKS_SHORT if slab.is_short else Slabs.BREAKS:
		var size := big * luck.randf_range(0.85, 1.1)
		var middle := Vector3((i - 1.5) * 0.44, size * 0.36, 0.42 + 0.16 * (i % 2))
		# Past the first row, they're on top of it.
		if i >= Slabs.BREAKS:
			middle = Vector3((i - Slabs.BREAKS - 1) * 0.44, 0.44, 0.46)
		var flecks := []
		for k in 3 if slab.is_short else 6:
			flecks.append(Vector3(luck.randf_range(-0.34, 0.34), luck.randf_range(0.0, 0.3), luck.randf_range(0.2, 0.42)))
		if i >= slab.left:
			continue
		out.lump(middle, Vector3(size, size * 0.8, size * 0.9), ROCKS[i % ROCKS.size()], 6)
		for k in flecks.size():
			out.box(middle + flecks[k] * size, Vector3.ONE * size * 0.18, GREEN if k % 3 != 0 else SHINE)
	return out


# The crack, as much of it as shows, its chalk, the wedges in it, and the short cracks each groan leaves.
func _show_crack(face: int) -> void:
	var one: Dictionary = _drawn[face]
	if one.crack != null:
		one.crack.queue_free()
		one.crack = null
	var slab: Dictionary = one.slab
	if slab.loose < Slabs.LOOSE:
		return
	var about := Slabs.shape(Session.state, face, slab.n)
	var out := Blocks.new()
	var pieces := 48
	var luck := RandomNumberGenerator.new()
	for i in pieces:
		var across := (i + 0.5) / pieces
		var stretch := 0
		while across > about.stretches[stretch].to:
			stretch += 1
		var is_marked: bool = slab.chalked.has(stretch)
		var share: float = 1.0 if is_marked else float(one.levels[stretch]) / STEPS
		if share <= 0.0:
			continue
		# The same each time it's drawn, however much of it shows.
		luck.seed = slab.n * 613 + face * 97 + i
		var x := (across - 0.5) * CRACK_WIDE
		var y := _crack_high(about, across)
		var wide := CRACK_WIDE / pieces + 0.01
		# A hint of it is thinner and broken up as well as paler.
		if share < 1.0 and i % 3 == 2:
			continue
		var gap := luck.randf_range(0.06, 0.1) if share >= 1.0 else 0.05
		# Joined to the last piece, however far it's jogged.
		var before := _crack_high(about, across - 1.0 / pieces)
		_on_rock(out, one.deeps, Vector2(x, (y + before) / 2.0), Vector2(wide, gap + absf(y - before)), 0.012, ROCKS[0].lerp(DEEP, share))
		if share < 1.0:
			continue
		# The edge below catches the light in places, and thin cracks run off it.
		if luck.randf() < 0.45:
			_on_rock(out, one.deeps, Vector2(x, minf(y, before) - gap / 2.0 - 0.02), Vector2(wide, 0.04), 0.02, LIP)
		if luck.randf() < 0.13:
			var way := 1.0 if luck.randf() < 0.5 else -1.0
			var slant := luck.randf_range(-0.03, 0.03)
			for step in luck.randi_range(2, 4):
				_on_rock(out, one.deeps, Vector2(x + slant * step, y + way * (0.07 + step * 0.055)), Vector2(0.04, 0.06), 0.01, ROCKS[1].lerp(DEEP, 0.75))
		# Chalked, there's a small cross over the middle of the stretch.
		var middle: float = (about.stretches[stretch].from + about.stretches[stretch].to) / 2.0
		if is_marked and int(middle * pieces) == i:
			for step in range(-2, 3):
				for way in [-1.0, 1.0]:
					_on_rock(out, one.deeps, Vector2(x + step * 0.045, y + 0.24 + way * step * 0.045), Vector2(0.05, 0.05), 0.07, CHALK)
	for wedge in slab.wedges:
		var spot: Dictionary = about.spots[wedge.spot]
		var still: float = 1.0 - float(wedge.driven) / spot.needs
		var sings := Slabs.sings(wedge, about)
		var on := Vector2((spot.at - 0.5) * CRACK_WIDE, _crack_high(about, spot.at))
		var at := Vector3(on.x, on.y, _deep_at(one.deeps, on))
		var long: float = 0.05 + 0.3 * still
		var lean := Basis(Vector3.UP, 0.5) if wedge.jam > 0 else Basis.IDENTITY
		out.box(at + lean * Vector3(0.0, 0.0, long / 2.0), Vector3(0.11, 0.13, long), GOLD if sings else STEEL, lean)
		out.box(at + lean * Vector3(0.0, 0.0, long), Vector3(0.16, 0.17, 0.05), GOLD if sings else STEEL.lightened(0.3), lean)
	for g in slab.groans:
		for k in 3:
			var across := float((slab.n * 23 + g * 41 + k * 31) % 100) / 100.0
			for down in 4:
				_on_rock(out, one.deeps, Vector2((across - 0.5) * CRACK_WIDE + (down % 2) * 0.05, _crack_high(about, across) - 0.12 - down * 0.08), Vector2(0.05, 0.09), 0.012, DEEP)
	one.crack = out.node()
	one.node.add_child(one.crack)


# Something thin on the slab's own uneven face, standing this far off it. Nothing's put where there's no rock.
static func _on_rock(out: Blocks, deeps: Array, at: Vector2, size: Vector2, off: float, color: Color) -> void:
	if absf(at.x) < SIZE.x / 2.0 and at.y >= 0.0 and at.y < SIZE.y:
		out.box(Vector3(at.x, at.y, _deep_at(deeps, at) + off / 2.0), Vector3(size.x, size.y, off), color)


# How far out the slab's face stands there.
static func _deep_at(deeps: Array, at: Vector2) -> float:
	var x := clampi(floori((at.x / SIZE.x + 0.5) * ACROSS), 0, ACROSS - 1)
	return deeps[x * UP + clampi(floori(at.y / SIZE.y * UP), 0, UP - 1)]


# What's just been done to one, seen and heard. My own blows have been heard already, as they landed on my strip.
func _play_out(change: Dictionary, was: Dictionary) -> void:
	var face: int = change.key
	var slab: Dictionary = change.value
	var is_mine: bool = change.get("by", "") == Session.me
	var spot: Vector2 = Mine.FACES[face].at + Mine.FACES[face].out * 0.5
	match change.get("did", ""):
		"loose":
			_hear("pick", spot)
			_chips(face, Vector3((was.get("loose", 0) - 1) * 0.6, 0.7, 0.5))
			if slab.loose >= Slabs.LOOSE:
				_hear("crumble", spot, 0.5)
		# A bit of grit falls as it opens up in the light.
		"seen":
			_hear("crumble", spot, 0.25, 1.5)
		"chalk":
			_hear("pencil", spot, 1.2)
		"wedge":
			_hear("wedge", spot, 0.45, 0.65)
		"loosen":
			if not is_mine:
				_hear("hollow", spot, 0.7, 1.2)
		"strike":
			var about := Slabs.shape(Session.state, face, slab.n)
			var i := Slabs.wedge_at(slab, change.spot)
			if not is_mine and i >= 0:
				_hear("wedge", spot, 1.0 if change.worth == Slabs.HEAVY else 0.6, WedgeBoard.high_of(slab.wedges[i].driven, about.spots[change.spot].needs))
			if change.groaned:
				_hear("groan", spot)
				_chips(face, Vector3((about.spots[change.spot].at - 0.5) * CRACK_WIDE, 0.9, 0.45))
			if slab.is_down:
				_hear("split", spot, 0.8 if slab.is_short else 1.0, 1.2 if slab.is_short else 1.0)
				_drop(face)
		"break":
			_hear("pick", spot)
			_chips(face, Vector3((was.get("left", 1) - 2.5) * 0.44, 0.35, 0.55))
			if slab.back_at > 0.0:
				_hear("crumble", spot, 0.7)
		"fresh":
			_hear("crumble", spot, 0.7, 0.6)
			_come_up(face)


static func _hear(name: String, at: Vector2, loud := 1.0, high := 1.0) -> void:
	if Sounds.here != null:
		Sounds.here.play_at(name, at, loud, high)


# Bits of rock off a spot on the slab, once.
func _chips(face: int, at: Vector3) -> void:
	var out := Sparks.chips(DUST)
	out.position = Vector3(Mine.FACES[face].at.x, 0.0, Mine.FACES[face].at.y) + _basis(face) * at
	add_child(out)
	out.finished.connect(out.queue_free)
	out.emitting = true


# It comes down off the wall in one go, and throws up dust along its foot.
func _drop(face: int) -> void:
	var heap: Node3D = _drawn[face].node.get_child(1)
	heap.position.y = 0.75
	var tween := heap.create_tween()
	tween.tween_property(heap, "position:y", 0.0, DROPS_IN).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func():
		for x in [-0.6, 0.0, 0.6]:
			_chips(face, Vector3(x, 0.15, 0.6)))


# A new one's pushed out of the wall.
func _come_up(face: int) -> void:
	var holder: Node3D = _drawn[face].node
	var there := holder.position
	var out := _basis(face) * Vector3(0.0, 0.0, 1.0)
	holder.position = there - out * (SIZE.z + 0.6)
	var tween := holder.create_tween()
	tween.tween_property(holder, "position", there, COMES_UP_IN).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for x in [-0.6, 0.0, 0.6]:
		_chips(face, Vector3(x, 0.9, 0.3))
