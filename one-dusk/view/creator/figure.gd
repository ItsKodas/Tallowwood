class_name Figure
extends Node3D

# Someone up close, for the character screen: a man's or a woman's build in the same work clothes, about 1.75 tall.
# A look is {gender, skin, hair, hair_color, beard, hat, top, shirt, pants, pants_color}, where shirt is its color. Nothing but the build depends on the gender.

const SKINS := [Color("f3c6a8"), Color("e6ab86"), Color("cf9365"), Color("a66b45"), Color("85593f"), Color("5f4136")]
const HAIR_COLORS := [Color("332a33"), Color("58392c"), Color("7b4a2c"), Color("b5562c"), Color("dcae5c"), Color("a9a5a6"), Color("d9689a")]
const CHOICES := {
	"gender": ["male", "female"],
	"skin": [0, 1, 2, 3, 4, 5],
	"hair": ["none", "buzz", "short", "curly", "ponytail", "long", "bun"],
	"hair_color": [0, 1, 2, 3, 4, 5, 6],
	"beard": ["none", "stubble", "mustache", "full"],
	"shirt": ["red", "orange", "yellow", "green", "blue", "purple", "pink", "white"],
	"hat": ["none", "cap", "beanie", "bucket", "straw"],
	"top": ["work", "tee", "singlet", "flannel", "hivis", "hoodie"],
	"pants": ["jeans", "shorts", "cargo", "track", "overalls"],
	"pants_color": [0, 1, 2, 3, 4, 5],
}
const PANTS_COLORS := [Color("46506e"), Color("5f7ba6"), Color("b39a6c"), Color("6d7350"), Color("7a5238"), Color("3a3640")]
const NAVY := Color("2e3a5c")
const SHINY := Color("d5dcd8")
const BELT := Color("5c3b2e")
const BOOTS := Color("a06a3c")
const SOLE := Color("3a2a2c")
const BUCKLE := Color("e3c56a")
const CREAM := Color("f3ead8")
const STRAW := Color("ecca72")
const BUCKET := Color("b9bba0")
const INK := Color("2b2233")
# How high the neck starts, and where the arms hang from: out, then up.
const BUILDS := {
	"male": {"neck": 1.455, "arm": Vector2(0.262, 1.385)},
	"female": {"neck": 1.375, "arm": Vector2(0.203, 1.31)},
}

# From the waist to the neck.
const TORSO := {
	"male": [[0.95, 0.184, 0.118], [1.08, 0.188, 0.122], [1.24, 0.22, 0.138], [1.36, 0.248, 0.13], [1.42, 0.225, 0.108], [1.46, 0.12, 0.08]],
	"female": [[0.905, 0.149, 0.106], [1.0, 0.134, 0.096], [1.12, 0.163, 0.118, 0, 0.004], [1.19, 0.174, 0.132, 0, 0.014], [1.28, 0.184, 0.112, 0, 0.002], [1.34, 0.172, 0.094], [1.38, 0.098, 0.074]],
}

var _parts := {}
var _time := 0.0


func _init() -> void:
	for part in ["body", "head", "left", "right"]:
		_parts[part] = MeshInstance3D.new()
		add_child(_parts[part])


func wear(look: Dictionary) -> void:
	var build: Dictionary = BUILDS[look.gender]
	if _parts.body.visible:
		_parts.body.mesh = _body(look)
	if _parts.head.visible:
		_parts.head.mesh = head(look)
	_parts.head.position = Vector3(0.0, build.neck + 0.055, 0.015)
	var arm: Mesh = _arm(look) if _parts.left.visible else null
	for side in [["left", -1.0], ["right", 1.0]]:
		_parts[side[0]].mesh = arm
		_parts[side[0]].position = Vector3(side[1] * build.arm.x, build.arm.y, 0.0)


# For the little pictures on the buttons: "head", "top" or "pants".
func show_only(part: String) -> void:
	set_process(false)
	_parts.head.visible = part == "head"
	_parts.body.visible = part != "head"
	for side in [["left", -1.0], ["right", 1.0]]:
		_parts[side[0]].visible = part == "top"
		_parts[side[0]].rotation.z = side[1] * 0.2


# Breathing, and looking about a little.
func _process(delta: float) -> void:
	_time += delta
	var breath := sin(_time * 1.9)
	_parts.body.scale = Vector3(1.0, 1.0 + breath * 0.004, 1.0 + breath * 0.012)
	_parts.head.rotation = Vector3(breath * 0.012, sin(_time * 0.6) * 0.07, 0.0)
	for side in [["left", -1.0], ["right", 1.0]]:
		_parts[side[0]].rotation = Vector3(-0.06 + breath * 0.02, 0.0, side[1] * (0.13 + breath * 0.012))


static func cloth() -> ShaderMaterial:
	return Blocks.keep("figure", func():
		var out := ShaderMaterial.new()
		out.shader = preload("res://view/creator/figure.gdshader")
		return out)


static func _body(look: Dictionary) -> Mesh:
	var blocks := Blocks.new()
	_legs(blocks, look)
	_torso(blocks, look)
	return blocks.mesh(cloth())


static func _legs(blocks: Blocks, look: Dictionary) -> void:
	var color: Color = PANTS_COLORS[look.pants_color]
	var skin: Color = SKINS[look.skin]
	var is_man: bool = look.gender == "male"
	var thick := 1.0 if is_man else 0.9
	var loose := 0.012 if look.pants in ["cargo", "track"] else 0.0
	for side in [-1.0, 1.0]:
		var foot := Vector3(side * (0.112 if is_man else 0.092), 0.0, 0.0)
		blocks.loft([[0.0, 0.078, 0.145, 0, 0.035], [0.035, 0.08, 0.147, 0, 0.035]], SOLE, foot)
		blocks.loft([[0.035, 0.072, 0.135, 0, 0.035], [0.085, 0.07, 0.125, 0, 0.03], [0.125, 0.068, 0.085, 0, -0.01], [0.21, 0.07, 0.08, 0, -0.01]], BOOTS, foot)
		if look.pants == "shorts":
			blocks.loft([[0.2, 0.066 * thick, 0.074 * thick, 0, -0.008], [0.27, 0.068 * thick, 0.077 * thick, 0, -0.01]], CREAM, foot)
			blocks.loft([[0.26, 0.058 * thick, 0.066 * thick, 0, -0.01], [0.36, 0.066 * thick, 0.08 * thick, 0, -0.014], [0.47, 0.06 * thick, 0.066 * thick], [0.6, 0.08 * thick, 0.09 * thick]], skin, foot)
			blocks.loft([[0.52, 0.101 * thick, 0.112 * thick], [0.555, 0.101 * thick, 0.112 * thick]], color.darkened(0.2), foot)
			blocks.loft([[0.555, 0.098 * thick, 0.11 * thick], [0.82, 0.1, 0.12, -side * 0.004]], color, foot)
			continue
		if look.pants in ["jeans", "overalls"]:
			blocks.loft([[0.19, 0.078, 0.088, 0, -0.01], [0.225, 0.08, 0.09, 0, -0.01]], color.lightened(0.4), foot)
		else:
			blocks.loft([[0.185, 0.074, 0.084, 0, -0.01], [0.23, 0.074, 0.084, 0, -0.01]], color.darkened(0.25), foot)
		if is_man:
			blocks.loft([[0.2, 0.074 + loose, 0.084 + loose, 0, -0.005], [0.48, 0.082 + loose, 0.09 + loose], [0.84, 0.1, 0.118, -side * 0.006]], color, foot)
		else:
			blocks.loft([[0.2, 0.064 + loose, 0.074 + loose, 0, -0.005], [0.36, 0.07 + loose, 0.084 + loose, 0, -0.008], [0.48, 0.068 + loose, 0.078 + loose], [0.8, 0.1, 0.12, side * 0.002]], color, foot)
		match look.pants:
			"cargo":
				var out := 0.1 * thick + 0.008
				blocks.box(foot + Vector3(side * out, 0.53, 0.005), Vector3(0.035, 0.15, 0.125), color.lightened(0.1))
				blocks.box(foot + Vector3(side * (out + 0.004), 0.595, 0.005), Vector3(0.04, 0.04, 0.135), color.darkened(0.25))
			"track":
				var low := 0.076 if is_man else 0.067
				blocks.loft([[0.23, 0.014, 0.034, side * (low + 0.008)], [0.48, 0.014, 0.034, side * (low + 0.014)], [0.84, 0.014, 0.034, side * 0.094]], CREAM, foot)
	if is_man:
		blocks.loft([[0.78, 0.19, 0.122], [0.88, 0.188, 0.12], [0.93, 0.182, 0.115]], color)
	else:
		blocks.loft([[0.74, 0.192, 0.126], [0.82, 0.192, 0.126], [0.9, 0.16, 0.11]], color)
	var belt := 0.935 if is_man else 0.893
	var around := [[belt - 0.02, 0.189, 0.122], [belt + 0.02, 0.189, 0.122]] if is_man else [[belt - 0.018, 0.164, 0.117], [belt + 0.019, 0.154, 0.11]]
	if look.pants in ["track", "overalls"]:
		blocks.loft(around, color.darkened(0.15))
		if look.pants == "track":
			for side in [-1.0, 1.0]:
				blocks.box(Vector3(side * 0.014, belt - 0.03, 0.124), Vector3(0.01, 0.07, 0.014), CREAM)
	else:
		blocks.loft(around, BELT)
		blocks.box(Vector3(0.0, belt, 0.122 if is_man else 0.116), Vector3(0.06, 0.044, 0.02), BUCKLE)


static func _torso(blocks: Blocks, look: Dictionary) -> void:
	var shirt: Color = PlainLook.PEOPLE[look.shirt]
	var skin: Color = SKINS[look.skin]
	var is_man: bool = look.gender == "male"
	var rings: Array = TORSO[look.gender]
	var neck: float = BUILDS[look.gender].neck
	var chest := 1.25 if is_man else 1.17
	var wide := 0.066 if is_man else 0.05
	blocks.loft([[neck - 0.05, wide, wide], [neck + 0.1, wide * 0.94, wide * 0.94]], skin)
	match look.top:
		"singlet":
			# Bare shoulders, with a strap over each.
			var edge := chest + 0.085
			blocks.loft(_part(rings, rings[0][0], edge), shirt)
			blocks.loft(_part(rings, edge, rings.back()[0]), skin)
			for side in [-1.0, 1.0]:
				_strap(blocks, rings, side * (0.1 if is_man else 0.078), edge - 0.01, 0.05, shirt)
			blocks.loft([_at(rings, chest - 0.2, 0.004), _at(rings, chest - 0.17, 0.004)], shirt.darkened(0.3))
		"hivis":
			var split := chest - 0.06
			blocks.loft(_part(rings, rings[0][0], split), NAVY)
			blocks.loft(_part(rings, split, rings.back()[0]), shirt)
			for at in [chest - 0.205, chest - 0.1]:
				blocks.loft([_at(rings, at, 0.005), _at(rings, at + 0.042, 0.005)], SHINY)
			for side in [-1.0, 1.0]:
				_strap(blocks, rings, side * (0.12 if is_man else 0.092), chest - 0.06, 0.036, SHINY)
		_:
			blocks.loft(rings, shirt)
	match look.top:
		"work", "flannel", "hivis":
			for side in [-1.0, 1.0]:
				blocks.box(Vector3(side * 0.058, neck - 0.005, 0.068), Vector3(0.075, 0.05, 0.05), (NAVY if look.top == "hivis" else shirt.darkened(0.36)), Basis(Vector3.BACK, side * 0.6))
		"tee":
			blocks.loft([[neck - 0.02, wide + 0.022, wide + 0.02], [neck + 0.012, wide + 0.012, wide + 0.012]], shirt.darkened(0.36))
			blocks.loft([_at(rings, chest - 0.03, 0.004), _at(rings, chest + 0.035, 0.004)], CREAM)
		"hoodie":
			blocks.loft([[neck - 0.045, 0.14 if is_man else 0.115, 0.1, 0, -0.03], [neck + 0.02, 0.125 if is_man else 0.105, 0.105, 0, -0.04], [neck + 0.05, 0.1 if is_man else 0.088, 0.07, 0, -0.07]], shirt.darkened(0.25))
			for side in [-1.0, 1.0]:
				blocks.box(Vector3(side * 0.035, chest + 0.06, _front(rings, chest + 0.06)), Vector3(0.013, 0.12, 0.02), CREAM)
			blocks.box(Vector3(0.0, chest - 0.2, _front(rings, chest - 0.2) - 0.002), Vector3(0.2 if is_man else 0.17, 0.1, 0.03), shirt.darkened(0.25))
			blocks.loft([_at(rings, rings[0][0] - 0.01, 0.012), _at(rings, rings[0][0] + 0.035, 0.01)], shirt.darkened(0.25))
	if look.top == "flannel":
		var dark := shirt.darkened(0.42)
		for i in 4:
			var at := chest - 0.24 + i * 0.1
			blocks.loft([_at(rings, at, 0.002), _at(rings, at + 0.026, 0.002)], dark)
		for x in [-0.12, -0.055, 0.055, 0.12]:
			_strap(blocks, rings, x * (1.0 if is_man else 0.84), rings[0][0] + 0.01, 0.02, dark)
	if look.top in ["work", "flannel"]:
		for i in 3:
			var at := chest + 0.06 - i * 0.085
			blocks.box(Vector3(0.0, at, _front(rings, at)), Vector3(0.018, 0.018, 0.02), shirt.darkened(0.6))
	if look.top == "work":
		blocks.box(Vector3(0.095, chest, _front(rings, chest) - 0.004), Vector3(0.078, 0.075, 0.016), shirt.darkened(0.3))
		blocks.box(Vector3(0.095, chest + 0.05, _front(rings, chest + 0.05) - 0.002), Vector3(0.07, 0.026, 0.022), CREAM)
	if look.pants == "overalls":
		var color: Color = PANTS_COLORS[look.pants_color]
		var half := 0.115 if is_man else 0.095
		var top := chest + 0.04
		for face in [1.0, -1.0]:
			var rows := []
			for at in [rings[0][0] - 0.02, chest - 0.16, chest - 0.06, top]:
				var ring := _at(rings, at, 0.012)
				rows.append([at, half, 0.02, 0, ring[4] + face * (ring[2] - 0.016)])
			blocks.loft(rows, color)
		for side in [-1.0, 1.0]:
			_strap(blocks, rings, side * (half - 0.022), top - 0.02, 0.034, color.darkened(0.12), 0.012)
			blocks.box(Vector3(side * (half - 0.022), top - 0.015, _front(rings, top) + 0.014), Vector3(0.03, 0.03, 0.02), BUCKLE)
		blocks.box(Vector3(0.0, chest - 0.05, _front(rings, chest - 0.05) + 0.016), Vector3(0.1, 0.075, 0.014), color.darkened(0.2))


# The body's shape at this height, a little bigger all round.
static func _at(rings: Array, high: float, more := 0.0) -> Array:
	var full := func(ring: Array) -> Array: return ring + [0.0, 0.0] if ring.size() == 3 else ring
	var above := 1
	while above < rings.size() - 1 and rings[above][0] < high:
		above += 1
	var low: Array = full.call(rings[above - 1])
	var top: Array = full.call(rings[above])
	var share := clampf((high - low[0]) / (top[0] - low[0]), 0.0, 1.0)
	return [high, lerpf(low[1], top[1], share) + more, lerpf(low[2], top[2], share) + more, 0.0, lerpf(low[4], top[4], share)]


static func _part(rings: Array, from: float, to: float) -> Array:
	return [_at(rings, from)] + rings.filter(func(ring): return ring[0] > from + 0.001 and ring[0] < to - 0.001) + [_at(rings, to)]


# How far forward the chest is at this height.
static func _front(rings: Array, high: float) -> float:
	var ring := _at(rings, high)
	return ring[2] + ring[4]


# A strip up the front, over the shoulder and down the back.
static func _strap(blocks: Blocks, rings: Array, x: float, from: float, wide: float, color: Color, out := 0.004) -> void:
	var top: float = rings[-2][0]
	for face in [1.0, -1.0]:
		var rows := []
		for at in [from] + rings.map(func(ring): return ring[0]).filter(func(high): return high > from + 0.001 and high < top) + [top, lerpf(top, rings.back()[0], 0.5)]:
			var ring := _at(rings, at, out)
			rows.append([at, wide / 2.0, 0.012, x, ring[4] + face * (ring[2] - 0.01)])
		blocks.loft(rows, color)
	var peak := _at(rings, lerpf(top, rings.back()[0], 0.5), out)
	blocks.box(Vector3(x, peak[0] + 0.004, 0.0), Vector3(wide, 0.022, peak[2] * 2.0), color)


static func _arm(look: Dictionary) -> Mesh:
	var blocks := Blocks.new()
	var shirt: Color = PlainLook.PEOPLE[look.shirt]
	var skin: Color = SKINS[look.skin]
	var thick := 1.0 if look.gender == "male" else 0.76
	var long := 1.0 if look.gender == "male" else 0.93
	var ring := func(y: float, wide: float, deep: float) -> Array: return [y * long, wide * thick, deep * thick]
	blocks.loft([ring.call(-0.62, 0.032, 0.046), ring.call(-0.55, 0.04, 0.056), ring.call(-0.49, 0.036, 0.042)], skin)
	var sleeve := shirt.darkened(0.14)
	var trim := shirt.darkened(0.36)
	if look.top in ["work", "tee", "singlet"]:
		blocks.loft([ring.call(-0.5, 0.04, 0.044), ring.call(-0.34, 0.054, 0.058), ring.call(-0.2, 0.056, 0.06)], skin)
	if look.top == "singlet":
		blocks.loft([ring.call(-0.21, 0.056, 0.06), ring.call(-0.07, 0.068, 0.074), ring.call(0.01, 0.056, 0.064), ring.call(0.035, 0.03, 0.04)], skin.darkened(0.04))
		return blocks.mesh(cloth())
	if look.top in ["work", "tee"]:
		blocks.loft([ring.call(-0.25, 0.07, 0.078), ring.call(-0.21, 0.07, 0.078)], trim)
	else:
		var cuff := NAVY if look.top == "hivis" else trim
		blocks.loft([ring.call(-0.52, 0.05, 0.056), ring.call(-0.47, 0.052, 0.058)], cuff)
		blocks.loft([ring.call(-0.48, 0.054, 0.06), ring.call(-0.34, 0.064, 0.07), ring.call(-0.2, 0.066, 0.074)], NAVY if look.top == "hivis" else sleeve)
		if look.top == "hivis":
			blocks.loft([ring.call(-0.35, 0.068, 0.074), ring.call(-0.3, 0.069, 0.076)], SHINY)
	blocks.loft([ring.call(-0.21, 0.066, 0.074), ring.call(-0.06, 0.075, 0.084), ring.call(0.02, 0.06, 0.07), ring.call(0.045, 0.03, 0.04)], sleeve)
	if look.top == "flannel":
		for at in [-0.42, -0.32, -0.22, -0.12]:
			blocks.loft([ring.call(at, 0.07, 0.077), ring.call(at + 0.026, 0.07, 0.077)] if at > -0.3 else [ring.call(at, 0.065, 0.071), ring.call(at + 0.026, 0.066, 0.073)], shirt.darkened(0.45))
	return blocks.mesh(cloth())


# From the chin at 0 up to about 0.3.
static func head(look: Dictionary) -> Mesh:
	var blocks := Blocks.new()
	var skin: Color = SKINS[look.skin]
	var hair: Color = HAIR_COLORS[look.hair_color]
	var is_man: bool = look.gender == "male"
	if is_man:
		blocks.loft([[0.0, 0.078, 0.07, 0, 0.034], [0.035, 0.114, 0.11, 0, 0.016], [0.11, 0.13, 0.134], [0.21, 0.134, 0.14], [0.27, 0.12, 0.128], [0.3, 0.08, 0.09]], skin)
	else:
		blocks.loft([[0.0, 0.048, 0.055, 0, 0.044], [0.035, 0.088, 0.1, 0, 0.02], [0.105, 0.124, 0.13, 0, 0.002], [0.21, 0.13, 0.137], [0.27, 0.117, 0.126], [0.3, 0.078, 0.088]], skin)
	for side in [-1.0, 1.0]:
		blocks.loft([[0.1, 0.014, 0.024], [0.165, 0.018, 0.034]], skin.darkened(0.08), Vector3(side * 0.137, 0.0, -0.005))
		var eye := Vector3(side * 0.054, 0.148, 0.134)
		var eye_high := 0.036 if is_man else 0.042
		blocks.box(eye, Vector3(0.05, eye_high, 0.014), Color("fbf5ea"))
		blocks.box(eye + Vector3(-side * 0.004, -0.002, 0.006), Vector3(0.026, eye_high, 0.01), INK)
		if is_man:
			blocks.box(eye + Vector3(0.0, 0.042, 0.002), Vector3(0.062, 0.018, 0.02), hair.darkened(0.2), Basis(Vector3.BACK, -side * 0.1))
		else:
			blocks.box(eye + Vector3(side * 0.003, 0.024, 0.004), Vector3(0.058, 0.011, 0.014), INK)
			blocks.box(eye + Vector3(side * 0.031, 0.016, 0.0), Vector3(0.012, 0.014, 0.014), INK)
			blocks.box(eye + Vector3(side * 0.004, 0.056, 0.0), Vector3(0.05, 0.011, 0.018), hair.darkened(0.2), Basis(Vector3.BACK, -side * 0.2))
	var nose := 1.0 if is_man else 0.78
	blocks.loft([[0.092, 0.022 * nose, 0.022, 0, 0.142], [0.115, 0.02 * nose, 0.02, 0, 0.142], [0.16, 0.011 * nose, 0.01, 0, 0.138]], skin.darkened(0.07))
	var lips := skin.lerp(Color("a3473f"), 0.45 if is_man else 0.65)
	var mouth := Vector3(0.05, 0.013, 0.02) if is_man else Vector3(0.044, 0.018, 0.02)
	blocks.box(Vector3(0.0, 0.056, 0.124 if is_man else 0.119), mouth, lips)
	for side in [-1.0, 1.0]:
		blocks.box(Vector3(side * mouth.x * 0.6, 0.065, 0.122 if is_man else 0.116), Vector3(0.014, 0.012, 0.018), lips.darkened(0.12))
	_beard(blocks, look.beard, hair, skin)
	_hair(blocks, look.hair, hair, look.hat != "none")
	_hat(blocks, look.hat, PlainLook.PEOPLE[look.shirt])
	return blocks.mesh(cloth())


static func _beard(blocks: Blocks, beard: String, hair: Color, skin: Color) -> void:
	var color := skin.lerp(hair, 0.38) if beard == "stubble" else hair
	if beard in ["stubble", "full"]:
		var more := 0.0 if beard == "stubble" else 0.01
		blocks.loft([[-0.006 - more * 2.6, 0.072, 0.068, 0, 0.036 + more], [0.034, 0.118 + more * 0.4, 0.112 + more, 0, 0.016], [0.05, 0.121 + more * 0.4, 0.115 + more, 0, 0.011]], color)
		for side in [-1.0, 1.0]:
			blocks.box(Vector3(side * 0.112, 0.085, 0.045), Vector3(0.048 + more, 0.1, 0.1), color)
	if beard in ["mustache", "full"]:
		for side in [-1.0, 1.0]:
			blocks.box(Vector3(side * 0.027, 0.079, 0.141), Vector3(0.058, 0.023, 0.026), hair, Basis(Vector3.BACK, -side * 0.22))
	if beard == "full":
		blocks.box(Vector3(0.0, 0.058, 0.133), Vector3(0.05, 0.012, 0.014), Color("a3564a"))


# Under a hat only what hangs below it shows.
static func _hair(blocks: Blocks, hair: String, color: Color, under_hat: bool) -> void:
	if hair == "none":
		return
	if hair == "buzz":
		blocks.loft([[0.12, 0.137, 0.09, 0, -0.054], [0.2, 0.14, 0.126, 0, -0.018], [0.215, 0.14, 0.128, 0, -0.016]], color)
		if not under_hat:
			blocks.loft([[0.215, 0.14, 0.143, 0, -0.001], [0.272, 0.128, 0.134], [0.308, 0.084, 0.094]], color)
		return
	if hair == "curly":
		for i in 9:
			var around := PI * 0.97 + PI * 1.06 * i / 8.0
			for row in (1 if under_hat else 2):
				blocks.lump(Vector3(cos(around) * 0.14, 0.15 + row * 0.085, sin(around) * 0.135 - 0.01), Vector3(0.095, 0.1, 0.095), color.lightened(0.07 * ((i + row) % 2)), 6)
		if not under_hat:
			for i in 8:
				var around := TAU * i / 8.0
				blocks.lump(Vector3(cos(around) * 0.1, 0.292, sin(around) * 0.105), Vector3(0.115, 0.1, 0.115), color.lightened(0.07 * (i % 2)), 6)
			blocks.lump(Vector3(0.0, 0.325, 0.0), Vector3(0.17, 0.1, 0.17), color, 7)
		return
	var low := 0.1 if hair == "short" else 0.07
	blocks.loft([[low, 0.132, 0.075, 0, -0.074], [low + 0.07, 0.147, 0.105, 0, -0.048], [0.23, 0.148, 0.122, 0, -0.03]], color)
	if not under_hat:
		blocks.loft([[0.228, 0.148, 0.146, 0, -0.004], [0.285, 0.138, 0.14, 0, -0.002], [0.328, 0.096, 0.1, 0, -0.006]], color)
		# A parting, with the fringe swept to one side.
		blocks.box(Vector3(0.02, 0.238, 0.131), Vector3(0.2, 0.046, 0.032), color.lightened(0.07), Basis(Vector3.BACK, 0.17))
	match hair:
		"ponytail":
			blocks.loft([[0.2, 0.034, 0.034, 0, -0.17], [0.235, 0.034, 0.034, 0, -0.17]], Color("c4432b"))
			blocks.loft([[-0.14, 0.018, 0.02, 0, -0.205], [-0.04, 0.046, 0.044, 0, -0.215], [0.12, 0.054, 0.05, 0, -0.215], [0.24, 0.036, 0.034, 0, -0.18]], color)
		"long":
			blocks.loft([[-0.17, 0.12, 0.034, 0, -0.112], [-0.08, 0.146, 0.048, 0, -0.112], [0.12, 0.15, 0.06, 0, -0.1]], color)
			for side in [-1.0, 1.0]:
				blocks.loft([[-0.13, 0.02, 0.034, 0, -0.03], [-0.03, 0.027, 0.056, 0, -0.016], [0.22, 0.02, 0.07, 0, 0.0]], color.lightened(0.05), Vector3(side * 0.139, 0.0, 0.0))
		"bun":
			if under_hat:
				blocks.lump(Vector3(0.0, 0.07, -0.17), Vector3(0.13, 0.12, 0.12), color.lightened(0.06), 8)
			else:
				blocks.lump(Vector3(0.0, 0.345, -0.07), Vector3(0.16, 0.14, 0.16), color.lightened(0.06), 8)


static func _hat(blocks: Blocks, hat: String, shirt: Color) -> void:
	match hat:
		"cap":
			var color := shirt.darkened(0.28)
			blocks.loft([[0.2, 0.154, 0.16], [0.28, 0.15, 0.156], [0.34, 0.112, 0.118], [0.358, 0.05, 0.05]], color)
			blocks.loft([[0.203, 0.118, 0.09, 0, 0.2], [0.222, 0.122, 0.09, 0, 0.19]], color.darkened(0.2))
			blocks.box(Vector3(0.0, 0.268, 0.158), Vector3(0.1, 0.062, 0.014), CREAM)
		"beanie":
			var color := shirt.darkened(0.22)
			blocks.loft([[0.245, 0.15, 0.156], [0.31, 0.14, 0.146], [0.37, 0.098, 0.104], [0.39, 0.04, 0.04]], color)
			blocks.loft([[0.195, 0.158, 0.164], [0.255, 0.158, 0.164]], CREAM)
			blocks.lump(Vector3(0.0, 0.41, 0.0), Vector3(0.1, 0.09, 0.1), CREAM, 7)
		"bucket":
			blocks.loft([[0.18, 0.235, 0.24], [0.2, 0.232, 0.237], [0.245, 0.162, 0.168]], BUCKET)
			blocks.loft([[0.245, 0.163, 0.169], [0.275, 0.16, 0.166]], BUCKET.darkened(0.3))
			blocks.loft([[0.275, 0.158, 0.164], [0.35, 0.13, 0.136]], BUCKET)
		"straw":
			blocks.loft([[0.205, 0.29, 0.3], [0.225, 0.29, 0.3]], STRAW)
			blocks.loft([[0.225, 0.158, 0.164], [0.268, 0.156, 0.162]], Color("8f2a36"))
			blocks.loft([[0.268, 0.155, 0.161], [0.34, 0.14, 0.146], [0.362, 0.1, 0.11]], STRAW)
