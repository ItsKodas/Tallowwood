class_name DepositLook
extends Node3D

# The lumps of ore people have dug up to (see Deposits), in the mine's own cells: each one boulder a bit under waist high, in a hollow in
# the rock its own size. It's made in two halves that meet along its crack, so the crack's a real gap between them once a light's found it,
# a third at a time, and there's nothing to see there before. Wedges stand in it as they're set, and once it's split each half falls back
# with what's inside showing, till it's collected. HillLook cuts down whatever rock would hide one. What's done to them is seen and heard
# here, whoever does it.

# How high each size is.
const HIGH: Array[float] = [0.66, 0.74, 0.82]
const EGG_HIGH := 0.8
# Round the boulder from the floor up: how wide it is there, and how high up that is, as shares of the whole.
const ROUND := [Vector2(1.0, 0.0), Vector2(1.03, 0.34), Vector2(0.92, 0.74), Vector2(0.7, 0.96)]
const EGG_ROUND := [Vector2(0.62, 0.0), Vector2(0.93, 0.2), Vector2(1.0, 0.48), Vector2(0.84, 0.78), Vector2(0.52, 0.96)]
# How square its corners are: 2 is round.
const SQUARE := 3.2
# How many pieces it's in for each tile along the crack, and how far each corner's off where it'd be.
const PIECES := 3
const ROUGH := 0.075
# The crack: how far it is from its middle to each lip, how deep it goes, how far it wanders to either side, and how
# much lower the rock is at each lip.
const GAP := 0.1
const DEEP := 0.34
const WANDERS := Vector2(0.03, 0.14)
const DIPS := 0.045
# How wide the fresh edge along a lip is, and how often there's one.
const LIP_WIDE := 0.065
const LIPS := 0.6
# How much less ore there is right along the crack, so it's never lost in a patch of it.
const BARE := 0.3
# This share of the corners round the top of it has no ore, whichever boulder it is. And how much there is at a corner before any shows, as SHOWS is in
# deposit.gdshader.
const NO_ORE := 0.66
const SHOWS := 0.56

# A thunder egg's knobs, and how many of the ore's lumps stand out of a boulder for each of its tiles: how many, and how wide each is. And
# the stones round the foot of either.
const KNOBS := 15
const KNOB := Vector2(0.2, 0.32)
const LUMPS := 0.8
const LUMP := Vector2(0.13, 0.22)
const STONES := 1.6
const STONE := Vector2(0.12, 0.24)

const ROCKS := {
	Deposits.COPPER: [Color("6e584a"), Color("7a6252"), Color("5f4b41")],
	Deposits.EGG: [Color("8a7d76"), Color("7a6e69"), Color("978a82")],
	Deposits.IRON: [Color("565a6e"), Color("666a80"), Color("464a5c")],
}
const LIP := {Deposits.COPPER: Color("867468"), Deposits.EGG: Color("a89c94"), Deposits.IRON: Color("8c90a6")}
# What shows on the inside once it's open: how far out from the middle each ring of it goes, the rock behind the ore, and what's under it.
const INSIDE: Array[float] = [1.0, 0.84, 0.62, 0.36, 0.0]
# How much less ore there is at each corner of that in one with next to none, against all there could be.
const ORE_LESS := 0.24
const INSIDE_ROCK := Color("5a4438")
const UNDER := Color("2c2225")
# How far each half falls back, in degrees, how big it is by then, so that it stays on its own tiles, and how long it takes.
const FALLS := 42.0
const FALLEN := 0.76
const FALLS_IN := 0.32
# How big what's left is by the last swing it takes to collect.
const LAST := 0.6
# A wedge: how wide it is, how high it stands before it's been hit, and once it's in.
const WEDGE_WIDE := 0.11
const WEDGE_HIGH := Vector2(0.34, 0.06)
const STEEL := Color("9aa7ad")
const GOLD := Color("ffd45c")
const BENT := Color("5d6870")
const DUST := {Deposits.COPPER: Color("a89a8c"), Deposits.EGG: Color("b4aaa4"), Deposits.IRON: Color("9a94a0")}
# What shows in a lump of each kind, the darker edge of a patch of it, and the bits that shine. Copper's are the shader's own.
const ORE_COLOURS := {Deposits.IRON: [Color("c4542a"), Color("6b2718"), Color("d9b8a4")]}

const IN_CRACK := Color("2a1512")
const DEEPEST := Color("0c0608")

# {its first tile: {"node", "from", "wedges", "halves"}}: what it was made from, the node with its wedges in, and each half of it if it's open.
var _drawn := {}
var _hill: HillLook


func _init(hill: HillLook) -> void:
	_hill = hill
	hill.put_together.connect(_show)
	hill.went.connect(_drop)


# How high one stands, by its first tile in the rock.
static func high_of(byte: int) -> float:
	return EGG_HIGH if Deposits.kind_of(byte) == Deposits.EGG else HIGH[Deposits.size_of(byte)]


func _drop(piece: Vector2i) -> void:
	for first: Vector2i in _drawn.keys():
		if HillLook.piece_of(first) == piece:
			_forget(first)


func _forget(first: Vector2i) -> void:
	_drawn[first].node.queue_free()
	_drawn.erase(first)


# Every one that starts in a piece of the hill, as it is now.
func _show(piece: Vector2i) -> void:
	for cell in HillLook.tiles_of(piece):
		if Mine.deposit_at(cell) == cell:
			_show_one(cell)
		elif _drawn.has(cell):
			_forget(cell)


func _show_one(first: Vector2i) -> void:
	var byte := Mine.kind(first)
	var work := Splitting.at(Session.state, first)
	var from := [byte, work.seen.duplicate(), work.is_down, work.left]
	if not _drawn.has(first) or _drawn[first].from != from:
		if _drawn.has(first):
			_forget(first)
		var node := Node3D.new()
		var middle := Rect2(Deposits.tiles(first, byte)).get_center()
		node.position = Vector3(middle.x, 0.0, middle.y)
		node.rotation.y = -PI / 2.0 * Deposits.turn_of(byte)
		_drawn[first] = {"node": node, "from": from, "wedges": null, "halves": []}
		add_child(node)
		if work.is_down:
			_drawn[first].halves = _add_open(node, first, byte, work)
		else:
			var whole := MeshInstance3D.new()
			whole.mesh = boulder(Deposits.kind_of(byte), Deposits.size_of(byte), Hill.count_of(first), work.seen)
			node.add_child(whole)
	if not work.is_down:
		_show_wedges(first, byte, work)


# Each wedge standing in the crack, lower the further it's been driven.
func _show_wedges(first: Vector2i, byte: int, work: Dictionary) -> void:
	var one: Dictionary = _drawn[first]
	if one.wedges != null:
		one.wedges.queue_free()
		one.wedges = null
	if work.wedges.is_empty():
		return
	var about := Splitting.shape(Session.state, first)
	var out := Blocks.new()
	for wedge: Dictionary in work.wedges:
		var spot: Dictionary = about.spots[wedge.spot]
		var color := BENT if wedge.is_over else GOLD if Splitting.is_gold(wedge, about) else STEEL
		var high := lerpf(WEDGE_HIGH.x, WEDGE_HIGH.y, float(wedge.driven) / spot.needs)
		var foot := _on_crack(Deposits.kind_of(byte), Deposits.size_of(byte), Hill.count_of(first), spot.at)
		# One stuck in a hollow leans right over, and so does one that's been bent.
		var lean := Basis(Vector3.BACK, 0.55) if wedge.jam > 0 or wedge.is_over else Basis.IDENTITY
		out.box(foot + lean * Vector3(0.0, high / 2.0 - 0.05, 0.0), Vector3(WEDGE_WIDE, high + 0.1, WEDGE_WIDE * 0.8), color, lean)
		out.box(foot + lean * Vector3(0.0, high, 0.0), Vector3(WEDGE_WIDE * 1.6, 0.05, WEDGE_WIDE * 1.5), color.lightened(0.3), lean)
	one.wedges = out.node()
	one.node.add_child(one.wedges)


# Split, with its halves fallen back, or whatever of them there is to see, and loose lumps between. Gives the halves.
func _add_open(node: Node3D, first: Vector2i, byte: int, work: Dictionary) -> Array:
	var kind := Deposits.kind_of(byte)
	var size := Deposits.size_of(byte)
	var about := Splitting.shape(Session.state, first)
	var is_egg := kind == Deposits.EGG
	# How much of the ore there could be there is, which is how much of it shows.
	var share: float = 1.0 if is_egg else float(work.gives) / about.most
	var halves := []
	for turn: float in [-1.0, 1.0]:
		# An egg that didn't split clean has only one half worth having, or none.
		if is_egg and work.gives < (Splitting.PAIR if turn > 0.0 else Splitting.HALF):
			continue
		var half := MeshInstance3D.new()
		half.mesh = opened(kind, size, Hill.count_of(first), turn, about.coloring, share)
		half.set_meta("turn", turn)
		half.set_meta("half", _half(kind, size))
		half.set_meta("left", 1.0 if is_egg else lerpf(LAST, 1.0, float(work.left - 1) / (Splitting.COLLECTS[size] - 1)))
		_fall(1.0, half)
		node.add_child(half)
		halves.append(half)
	var lumps := MeshInstance3D.new()
	lumps.mesh = _loose(kind, size, Hill.count_of(first), work, share)
	node.add_child(lumps)
	return halves


# A half this much of the way over, from 0 to 1.
static func _fall(far: float, half: MeshInstance3D) -> void:
	var turn: float = half.get_meta("turn")
	var big: float = lerpf(1.0, FALLEN * half.get_meta("left"), far)
	var foot := Vector3(0.0, 0.0, turn * half.get_meta("half").y * big)
	half.transform = Transform3D(Basis(Vector3.RIGHT, turn * deg_to_rad(FALLS) * far), Vector3.ZERO).translated(foot) * Transform3D(Basis.from_scale(Vector3.ONE * big), -foot)


# The lumps lying round one that's split, fewer with each swing.
static func _loose(kind: int, size: int, number: int, work: Dictionary, share: float) -> ArrayMesh:
	var out := Facets.new()
	out.is_loose = true
	var luck := RandomNumberGenerator.new()
	luck.seed = number * 17 + 3
	var half := _half(kind, size)
	var is_egg := kind == Deposits.EGG
	# Smashed, that's all there is of it.
	var each := 5 if is_egg and work.gives == Splitting.GRAVEL else 3 if is_egg and work.gives == Splitting.HALF else 2
	for i in Splitting.COLLECTS[size] * each:
		var at := Vector3(luck.randf_range(-0.85, 0.85) * half.x, 0.0, luck.randf_range(-0.5, 0.5) * half.y)
		if is_egg and work.gives == Splitting.HALF:
			at.z = absf(at.z) + 0.1
		var wide := luck.randf_range(0.18, 0.32) * (0.8 if is_egg else 1.0)
		# There's always one with some in it, and it's the last to go.
		var has_ore := not is_egg and (luck.randf() < 0.75 * share or i == 0)
		var color: Color = ROCKS[kind][luck.randi() % 3]
		# Its shape's worked out even once it's gone, so the rest stay as they were.
		var into := Facets.new() if i >= work.left * each else out
		into.bump(at, Vector3.UP, wide, 0.75, luck, color, 1.0 if has_ore else 0.0)
	return out.mesh(paint(kind))


# Something in state.mine changed (see MineState.apply).
func heard(change: Dictionary) -> void:
	if not is_visible_in_tree():
		return
	if change.has("gone"):
		if _drawn.has(change.gone):
			_forget(change.gone)
		if change.has("did"):
			var tiles := Rect2(Deposits.tiles(change.gone, change.was))
			Sounds.hear_at("pick", tiles.get_center())
			Sounds.hear_at("crumble", tiles.get_center(), 0.8)
			_puff(tiles, Deposits.kind_of(change.was), 4)
	elif change.field == "deposits":
		if not change.has("key"):
			for first: Vector2i in _drawn.keys():
				_forget(first)
		elif Mine.deposit_at(change.key) == change.key and _hill.shows(change.key):
			_show_one(change.key)
			_play_out(change)


# What's just been done to one, seen and heard. My own blows have been heard already, as they landed on my strip.
func _play_out(change: Dictionary) -> void:
	var first: Vector2i = change.key
	var work: Dictionary = change.value
	var byte := Mine.kind(first)
	var tiles := Rect2(Deposits.tiles(first, byte))
	var kind := Deposits.kind_of(byte)
	var spot := tiles.get_center()
	var is_mine: bool = change.get("by", "") == Session.me
	match change.get("did", ""):
		# A bit of grit falls as it opens up in the light.
		"seen":
			Sounds.hear_at("crumble", Splitting.third_at(first, byte, change.third), 0.3, 1.5)
		"wedge":
			Sounds.hear_at("wedge", spot, 0.45, 0.65)
		"loosen":
			if not is_mine:
				Sounds.hear_at("hollow", spot, 0.7, 1.2)
		"strike":
			var about := Splitting.shape(Session.state, first)
			var i := Splitting.wedge_at(work, change.spot)
			if not is_mine and i >= 0:
				Sounds.hear_at("wedge", spot, 1.0 if change.worth == Splitting.HEAVY else 0.6, WedgeBoard.high_of(work.wedges[i].driven, about.spots[change.spot].needs, work.wedges[i].is_over))
			if change.groaned:
				Sounds.hear_at("groan", spot)
				_puff(tiles, kind, 2)
				_shake(_drawn[first].node)
			if work.is_down:
				var is_clean := Splitting.is_clean(work, about)
				Sounds.hear_at("split", spot, 1.0 if is_clean else 0.8, 1.0 if is_clean else 1.2)
				_puff(tiles, kind, 4)
				for half: MeshInstance3D in _drawn[first].halves:
					_fall(0.0, half)
					half.create_tween().tween_method(_fall.bind(half), 0.0, 1.0, FALLS_IN).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		"collect":
			Sounds.hear_at("pick", spot)
			_puff(tiles, kind, 1)


# Bits of rock and dust off so many places on it, once.
func _puff(tiles: Rect2, kind: int, many: int) -> void:
	for i in many:
		var at := tiles.get_center() + tiles.size * Vector2(randf_range(-0.3, 0.3), randf_range(-0.3, 0.3))
		for out: CPUParticles3D in [Sparks.chips(DUST[kind]), Sparks.dust(DUST[kind], 6, 0.3)]:
			out.position = Vector3(at.x, 0.5, at.y)
			add_child(out)
			out.finished.connect(out.queue_free)
			out.emitting = true


static func _shake(node: Node3D) -> void:
	var there := node.position
	var tween := node.create_tween()
	for off: float in [0.05, -0.04, 0.02, 0.0]:
		tween.tween_property(node, "position", there + Vector3(off, 0.0, -off * 0.5), 0.05)


# One boulder, with its crack along x, standing on the middle of its foot. The same number always makes the same one, however much of its
# crack shows.
static func boulder(kind: int, size: int, number: int, seen: Dictionary) -> ArrayMesh:
	var out := Facets.new()
	var made := _made(kind, size, number)
	var luck: RandomNumberGenerator = made.luck
	var is_egg := kind == Deposits.EGG
	var half: Vector2 = made.half
	var high: float = made.high
	var many: int = made.many
	var top: int = made.top
	var seam: Dictionary = made.seam
	var corners: Dictionary = made.corners
	var ore: FastNoiseLite = made.ore
	# How open it is at each corner along it, from 0 to 1.
	var open := range(many + 1).map(func(i: int) -> float: return _open_at(float(i) / many, seen))
	# How much more or less there is all over, so that every one has its share.
	var all := []
	for turn: float in corners:
		for row: Array in corners[turn].slice(2, top + 2):
			for at: Vector3 in row.slice(1, many):
				all.append(ore.get_noise_3dv(at) * 0.5 + 0.5)
	all.sort()
	var more: float = SHOWS - all[int(all.size() * NO_ORE)]
	var ore_at := func(at: Vector3) -> float: return ore.get_noise_3dv(at) * 0.5 + 0.5 + more if kind in Deposits.ORES else 0.0
	for turn: float in [-1.0, 1.0]:
		var rows: Array = corners[turn]
		var spread := func(ring: int, i: int) -> Vector3:
			var at: Vector3 = rows[ring][i]
			if not (i in [0, many] or ring == top + 2):
				return at
			var much: float = open[i] * clampf(float(ring) / top, 0.0, 1.0)
			return at + Vector3(0.0, -DIPS * much, turn * GAP * much)
		for ring in top + 2:
			for i in many:
				var four: Array[Vector3] = [spread.call(ring, i), spread.call(ring, i + 1), spread.call(ring + 1, i + 1), spread.call(ring + 1, i)]
				var ores := []
				for k in 4:
					var is_by_crack: bool = ring + int(k > 1) == top + 2 or i + int(k in [1, 2]) in [0, many]
					ores.append(ore_at.call(four[k]) - (BARE if is_by_crack else 0.0))
				var shade := luck.randf_range(0.93, 1.07)
				var color: Color = ROCKS[kind][luck.randi() % 3]
				for three: Array in [[0, 1, 2], [0, 2, 3]] if (i + ring) % 2 else [[0, 1, 3], [1, 2, 3]]:
					var points := three.map(func(k: int) -> Vector3: return four[k])
					out.three(points, turn, color, shade, three.map(func(k: int) -> float: return ores[k]))
		_open_up(out, luck, kind, spread, open, top, many, turn, seam)
	var tiles := Deposits.SIZES[size].x * Deposits.SIZES[size].y
	# Whatever stands out of it: on a corner of its shape, and never by the crack.
	for i in KNOBS if is_egg else int(tiles * LUMPS) if kind in Deposits.ORES else 0:
		var ring := luck.randi_range(1, top)
		var at: Vector3 = corners[1.0 if i % 2 else -1.0][ring][luck.randi_range(1, many - 1)]
		var away := (at - Vector3(at.x * 0.5, high * 0.3, 0.0)).normalized()
		if is_egg:
			out.bump(at, away, luck.randf_range(KNOB.x, KNOB.y), 0.32, luck, ROCKS[kind][luck.randi() % 3], 0.0)
		elif ore_at.call(at) > SHOWS:
			out.bump(at, away, luck.randf_range(LUMP.x, LUMP.y), 0.5, luck, ROCKS[kind][0], 1.0)
	for i in roundi(tiles * STONES):
		var round_it := Vector2.from_angle((i + luck.randf_range(-0.3, 0.3)) * TAU / roundi(tiles * STONES))
		# Out to the edge of its square, a little past its foot.
		var foot := round_it / maxf(absf(round_it.x) / (half.x + 0.02), absf(round_it.y) / (half.y + 0.02))
		foot = foot.lerp(round_it * minf(half.x, half.y), 0.3 if is_egg else 0.12)
		out.bump(Vector3(foot.x, 0.0, foot.y), Vector3.UP, luck.randf_range(STONE.x, STONE.y), 0.7, luck, ROCKS[kind][luck.randi() % 3], 0.0)
	return out.mesh(paint(kind))


# How far its foot goes from the middle: along its crack, and to either side.
static func _half(kind: int, size: int) -> Vector2:
	return Vector2(Deposits.SIZES[size]) / 2.0 - Vector2.ONE * Deposits.OFF_EDGE[kind]


# The shape of one before any of its crack's open: {"luck", "half", "high", "many", "rings", "top", "crack", "seam", "corners", "ore"}. luck is
# for whatever comes after.
static func _made(kind: int, size: int, number: int) -> Dictionary:
	var luck := RandomNumberGenerator.new()
	luck.seed = number * 31 + 7
	var is_egg := kind == Deposits.EGG
	var half := _half(kind, size)
	var high: float = EGG_HIGH if is_egg else HIGH[size]
	var many := Deposits.SIZES[size].x * PIECES
	var rings: Array = EGG_ROUND if is_egg else ROUND
	var ore := FastNoiseLite.new()
	ore.seed = luck.randi() & 0x7fffffff
	ore.frequency = 1.05
	# Where the crack runs: how far along, and how far to one side.
	var crack: Array[Vector2] = []
	var side := 1.0 if luck.randf() < 0.5 else -1.0
	for i in many + 1:
		var is_end := i in [0, many]
		crack.append(Vector2(lerpf(-half.x, half.x, float(i) / many) + (0.0 if is_end else luck.randf_range(-0.05, 0.05)), side * luck.randf_range(WANDERS.x, WANDERS.y) * (0.6 if is_egg else 1.0)))
		if luck.randf() < 0.75:
			side = -side
	var top: int = rings.size() - 1
	# The corners of each half, ring by ring from the floor up to the lip of the crack, each ring from one end of the crack to the other. Where
	# the halves meet they've the same corners, but for how open the crack is.
	var seam := {}
	var corners := {}
	for turn: float in [-1.0, 1.0]:
		var rows := []
		for ring in top + 3:
			var row := []
			for i in many + 1:
				var is_seam: bool = i in [0, many] or ring == top + 2
				var at: Vector3
				if is_seam and seam.has([ring, i]):
					at = seam[[ring, i]]
				else:
					at = _corner(crack[i], half, turn, rings, ring, high, SQUARE if not is_egg else 2.0)
					var rough := ROUGH * (0.6 if ring == 0 or ring > top else 1.0)
					at += Vector3(luck.randf_range(-rough, rough), luck.randf_range(-rough, rough) * (0.0 if ring == 0 else 0.6), luck.randf_range(-rough, rough))
					if is_seam:
						seam[[ring, i]] = at
				row.append(at)
			rows.append(row)
		corners[turn] = rows
	return {"luck": luck, "half": half, "high": high, "many": many, "rings": rings, "top": top, "crack": crack, "seam": seam, "corners": corners, "ore": ore}


# A spot on top of one, this much of the way along its crack.
static func _on_crack(kind: int, size: int, number: int, along: float) -> Vector3:
	var made := _made(kind, size, number)
	var at: float = along * made.many
	var i := mini(int(at), made.many - 1)
	var a: Vector3 = made.seam[[made.top + 2, i]]
	return a.lerp(made.seam[[made.top + 2, i + 1]], at - i) + Vector3.DOWN * DIPS


# One half of one that's split, stood where it was: its outside, and all that's inside on the face it split along, with
# this share of the ore there could be.
static func opened(kind: int, size: int, number: int, turn: float, coloring: int, share := 1.0) -> ArrayMesh:
	var out := Facets.new()
	var made := _made(kind, size, number)
	var luck: RandomNumberGenerator = made.luck
	var many: int = made.many
	var rows: Array = made.corners[turn]
	for ring in made.top + 2:
		for i in many:
			var four: Array[Vector3] = [rows[ring][i], rows[ring][i + 1], rows[ring + 1][i + 1], rows[ring + 1][i]]
			var color: Color = ROCKS[kind][luck.randi() % 3]
			for three: Array in [[0, 1, 2], [0, 2, 3]]:
				out.three(three.map(func(k: int) -> Vector3: return four[k]), turn, color, 1.0, [0.0, 0.0, 0.0])
	# Round the edge of the face: up one end, along the top and down the other.
	var edge: Array[Vector3] = []
	for ring in made.top + 1:
		edge.append(rows[ring][0])
	edge.append_array(rows[made.top + 2])
	for ring in range(made.top, -1, -1):
		edge.append(rows[ring][many])
	edge.append(edge[0].lerp(edge[-1], 0.5))
	var middle := Vector3(0.0, made.high * 0.48, 0.0)
	var way := Vector3(0.0, 0.0, -turn)
	var is_egg := kind == Deposits.EGG
	# From the outside in. An egg's bands are the same all round, and copper's in patches.
	var rings: Array = [1.0] + EggLook.OUT + [0.0] if is_egg else INSIDE
	var ores := []
	for ring in rings.size():
		ores.append(range(edge.size()).map(func(_i: int) -> float: return 0.0 if is_egg or ring == 0 else luck.randf_range(0.46, 0.86) - ORE_LESS * (1.0 - share)))
	# However little there is, some of it shows.
	if not is_egg:
		ores[2][luck.randi() % edge.size()] = 0.86
	for ring in rings.size() - 1:
		var color: Color = INSIDE_ROCK
		if is_egg:
			color = ROCKS[kind][2] if ring == 0 else EggLook.BANDS[ThunderEggs.COLORINGS[coloring]][ring - 1]
		for i in edge.size():
			var next := (i + 1) % edge.size()
			var points := [middle.lerp(edge[i], rings[ring]), middle.lerp(edge[next], rings[ring]), middle.lerp(edge[next], rings[ring + 1]), middle.lerp(edge[i], rings[ring + 1])]
			var ore := [ores[ring][i], ores[ring][next], ores[ring + 1][next], ores[ring + 1][i]]
			for three: Array in [[0, 1, 2], [0, 2, 3]]:
				out.flat(three.map(func(k: int) -> Vector3: return points[k]), way, color, three.map(func(k: int) -> float: return ore[k]))
	# What it stood on, for when it's tipped back.
	for i in many - 1:
		out.flat([rows[0][0], rows[0][i + 1], rows[0][i + 2]], Vector3.DOWN, UNDER, [0.0, 0.0, 0.0])
	return out.mesh(paint(kind))


# Where a corner is before it's roughened: ring says how far up, and past the last of rings it's the top, halfway to the crack, then the crack.
static func _corner(crack: Vector2, half: Vector2, turn: float, rings: Array, ring: int, high: float, square: float) -> Vector3:
	var top := rings.size() - 1
	var scale: Vector2 = rings[mini(ring, top)]
	# How far out the side is here, from none at either end of the crack.
	var out := pow(maxf(1.0 - pow(absf(crack.x) / half.x, square), 0.0), 1.0 / square)
	var there := Vector3(crack.x * scale.x, high * scale.y, lerpf(crack.y, turn * half.y * scale.x, out))
	if ring <= top:
		return there
	return there.lerp(Vector3(there.x, high, crack.y), 0.5 if ring == top + 1 else 1.0)


# How open the crack is this much of the way along: 1 where it's been found, and closed by the end of the third.
static func _open_at(along: float, seen: Dictionary) -> float:
	var third := mini(floori(along * Deposits.THIRDS), Deposits.THIRDS - 1)
	if not seen.has(third):
		return 0.0
	for other in [third - 1, third + 1]:
		var edge := float(maxi(third, other)) / Deposits.THIRDS
		if other >= 0 and other < Deposits.THIRDS and not seen.has(other) and absf(along - edge) < 0.02:
			return 0.0
	return 1.0


# One side of the gap: down from this half's lip into the dark, and the fresh edge along it.
static func _open_up(out: Facets, luck: RandomNumberGenerator, kind: int, spread: Callable, open: Array, top: int, many: int, turn: float, seam: Dictionary) -> void:
	# Along the whole of it, from the floor at one end, over the top, to the floor at the other: [ring, i], and which way is in.
	var along := []
	for ring in range(0, top + 1):
		along.append([ring, 0, Vector3.RIGHT])
	for i in many + 1:
		along.append([top + 2, i, Vector3.DOWN])
	for ring in range(top, -1, -1):
		along.append([ring, many, Vector3.LEFT])
	for k in along.size() - 1:
		var a: Array = along[k]
		var b: Array = along[k + 1]
		var has_lip := luck.randf() < LIPS
		if open[a[1]] + open[b[1]] <= 0.0:
			continue
		var lip_a: Vector3 = spread.call(a[0], a[1])
		var lip_b: Vector3 = spread.call(b[0], b[1])
		var in_a: Vector3 = seam[[a[0], a[1]]] + a[2] * DEEP * open[a[1]]
		var in_b: Vector3 = seam[[b[0], b[1]]] + b[2] * DEEP * open[b[1]]
		out.dark([lip_a, lip_b, in_b, in_a], Vector3(0.0, 0.3, -turn), [IN_CRACK, IN_CRACK, DEEPEST, DEEPEST])
		if has_lip and a[2] == Vector3.DOWN and b[2] == Vector3.DOWN:
			var up := Vector3.UP * 0.015
			var back := up + Vector3(0.0, 0.0, turn * LIP_WIDE)
			for points: Array in [[lip_a + back, lip_b + back, lip_b + up], [lip_a + back, lip_b + up, lip_a + up]]:
				out.three(points, turn, LIP[kind], 1.0, [0.0, 0.0, 0.0])


static func paint(kind: int) -> ShaderMaterial:
	return Blocks.keep("deposit %d" % kind, func() -> ShaderMaterial:
		var out := ShaderMaterial.new()
		out.shader = preload("res://view/mine/deposit.gdshader")
		out.set_shader_parameter("grain", Blocks.keep("deposit grain", Land._noise.bind(Land.GRAIN_DOTS, 0.35)))
		if ORE_COLOURS.has(kind):
			for i in 3:
				out.set_shader_parameter(["ore", "ore_edge", "ore_bright"][i], ORE_COLOURS[kind][i])
		return out)


# Three-cornered faces, each its own shade by how it leans, with how much ore there is at each corner.
class Facets:
	# How bright one that leans right over is, and one that's flat on top.
	const LEANING := 0.55
	const LOOSE_LEANING := 0.85
	const FLAT := 1.1

	# Whether they're lumps lying about. So low, they're lit much as the floor is, or they'd look like holes in it.
	var is_loose := false
	var _points := PackedVector3Array()
	var _normals := PackedVector3Array()
	var _colors := PackedColorArray()
	var _how := PackedVector2Array()

	# turn is which half of the boulder it's on, with its corners going along the crack first and then up.
	func three(points: Array, turn: float, color: Color, shade: float, ore: Array) -> void:
		var normal: Vector3 = (points[1] - points[0]).cross(points[2] - points[0])
		if normal.length_squared() < 1e-8:
			return
		normal = normal.normalized() * turn
		var lit := Color(color * lerpf(LOOSE_LEANING if is_loose else LEANING, FLAT, clampf(normal.y, 0.0, 1.0)) * shade, 0.0 if is_loose else 1.0)
		_add(points, normal, [lit, lit, lit], [Vector2(ore[0], 0.0), Vector2(ore[1], 0.0), Vector2(ore[2], 0.0)])

	# A small lump standing out of something: this wide, and as high as that share of it.
	func bump(at: Vector3, away: Vector3, wide: float, high: float, luck: RandomNumberGenerator, color: Color, ore: float) -> void:
		var side := away.cross(Vector3.RIGHT if absf(away.x) < 0.8 else Vector3.FORWARD).normalized()
		var foot := []
		var top := []
		var spin := luck.randf() * TAU
		for k in 5:
			var out := side.rotated(away, spin + k * TAU / 5.0) * wide * luck.randf_range(0.42, 0.58)
			foot.append(at - away * 0.04 + out)
			top.append(at + away * wide * high * luck.randf_range(0.8, 1.2) + out * 0.62)
		var ores := [ore, ore, ore]
		for k in 5:
			var next := (k + 1) % 5
			three([foot[k], foot[next], top[next]], 1.0, color, 1.0, ores)
			three([foot[k], top[next], top[k]], 1.0, color, 1.0, ores)
			if k in [1, 2, 3]:
				three([top[0], top[k], top[next]], 1.0, color, 1.0, ores)

	# One that's all the same brightness.
	func flat(points: Array, normal: Vector3, color: Color, ore: Array) -> void:
		_add(points, normal, [color, color, color], ore.map(func(much: float) -> Vector2: return Vector2(much, 0.0)))

	# Four corners in the crack.
	func dark(points: Array, out: Vector3, colors: Array) -> void:
		for three: Array in [[0, 1, 2], [0, 2, 3]]:
			_add(three.map(func(k: int) -> Vector3: return points[k]), out.normalized(), three.map(func(k: int) -> Color: return colors[k]), [Vector2.DOWN, Vector2.DOWN, Vector2.DOWN])

	# Godot draws the side they go clockwise from.
	func _add(points: Array, normal: Vector3, colors: Array, how: Array) -> void:
		var is_round: bool = (points[1] - points[0]).cross(points[2] - points[0]).dot(normal) > 0.0
		for k: int in [0, 2, 1] if is_round else [0, 1, 2]:
			_points.append(points[k])
			_normals.append(normal)
			_colors.append(colors[k])
			_how.append(how[k])

	func mesh(material: Material) -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _points
		arrays[Mesh.ARRAY_NORMAL] = _normals
		arrays[Mesh.ARRAY_COLOR] = _colors
		arrays[Mesh.ARRAY_TEX_UV] = _how
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(0, material)
		return out
