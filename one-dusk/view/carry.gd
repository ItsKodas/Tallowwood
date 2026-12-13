class_name Carry
extends RefCounted

# Crates, plates and laid fires, each shaped so it can be told apart from across the yard.
# Cooked food sits in a steel tub instead of a timber crate, and steams while it's hot.

const SLATS := Color("c79a6b")
const SLATS_SHADE := Color("a87c54")
const STEEL := Color("b1bab6")
const CHINA := Color("fbf3e2")
const TOMATO := Color("d94a3d")
const TOMATO_CUT := Color("ef6a48")
const SAUCE := Color("b8352c")
const BEEF := Color("8f2a36")
const FAT := Color("f2d0a2")
const COOKED_BEEF := Color("5e3a30")
const CRUMBS := Color("e0a03c")
const CHEESE := Color("f4d03f")
const CRUST := Color("c08040")
const LEAF := Color("4fa75a")
const GLASS := Color("6f9a58")
const FULL := 3


static func crate_mesh(crate: Dictionary) -> Mesh:
	var fullness := ceili(crate.portions * FULL / float(Tuning.CRATE_PORTIONS))
	var key := "%s %s %s %d" % [crate.kind, crate.cooked, crate.cut, fullness]
	return Blocks.keep(key, _make_crate.bind(crate, fullness))


static func plate_mesh(plate: Dictionary) -> Mesh:
	var key := "plate %s %s" % [plate.dish, plate.splash != null]
	return Blocks.keep(key, _make_plate.bind(plate.dish, plate.splash != null))


# Dry gum is thick and dark, pine is thin and pale, and smoky fires have leaves on.
static func fire_mesh(heat: String) -> Mesh:
	var key := "fire " + heat
	return Blocks.keep(key, _make_fire.bind(heat))


static func is_hot(crate: Dictionary, now: float) -> bool:
	return crate.hot_until > now


# A plate steams if the part that has to be hot still is.
static func is_plate_hot(plate: Dictionary, now: float) -> bool:
	return plate.parts.any(func(part): return part.kind == Food.COLD_KIND.get(plate.dish) and is_hot(part, now))


static func _make_crate(crate: Dictionary, fullness: int) -> Mesh:
	var blocks := Blocks.new()
	if crate.cooked:
		blocks.tube(Vector3.ZERO, 0.4, 0.3, 0.34, STEEL, 10)
		blocks.box(Vector3(0.0, 0.3, 0.0), Vector3(0.84, 0.06, 0.12), STEEL.darkened(0.25))
		_cooked(blocks, crate, 0.2 + 0.07 * fullness)
		return blocks.mesh(Blocks.vivid())
	blocks.box(Vector3(0.0, 0.03, 0.0), Vector3(0.68, 0.06, 0.54), SLATS_SHADE)
	for side in [-1.0, 1.0]:
		blocks.box(Vector3(0.0, 0.16, side * 0.26), Vector3(0.7, 0.2, 0.05), SLATS)
		blocks.box(Vector3(side * 0.33, 0.16, 0.0), Vector3(0.05, 0.2, 0.5), SLATS_SHADE)
	_raw(blocks, crate, fullness)
	return blocks.mesh(Blocks.vivid())


static func _cooked(blocks: Blocks, crate: Dictionary, top: float) -> void:
	var color := SAUCE if crate.kind == "tomato" else COOKED_BEEF
	blocks.tube(Vector3(0.0, top - 0.04, 0.0), 0.05, 0.31, 0.31, color, 10)
	var has_lumps: bool = crate.kind == "beef" or crate.cut != "fine"
	for i in (6 if has_lumps else 0):
		var spot := Vector2.from_angle(i * TAU / 5.0) * (0.17 if i < 5 else 0.0)
		blocks.box(Vector3(spot.x, top + 0.05, spot.y), Vector3(0.15, 0.1, 0.12), color.lightened(0.16), Basis(Vector3.UP, i))


static func _raw(blocks: Blocks, crate: Dictionary, fullness: int) -> void:
	match crate.kind:
		"tomato":
			_tomatoes(blocks, crate.cut, fullness)
		"beef":
			for i in fullness:
				blocks.box(Vector3(0.0, 0.16 + i * 0.1, 0.0), Vector3(0.56 - i * 0.05, 0.1, 0.4), BEEF if i % 2 == 0 else FAT, Basis(Vector3.UP, 0.12 * i))
		"chicken":
			for i in fullness:
				blocks.lump(Vector3(-0.19 + i * 0.19, 0.3, 0.06 - i * 0.05), Vector3(0.24, 0.26, 0.42), CRUMBS if i % 2 == 0 else CRUMBS.darkened(0.14), 6)
		"cheese":
			for i in fullness * 2:
				var turn := Basis(Vector3.UP, i * TAU / 6.0)
				blocks.box(Vector3(0.0, 0.27, 0.0) + turn * Vector3(0.0, 0.0, 0.13), Vector3(0.2, 0.28, 0.24), CHEESE if i % 2 == 0 else CHEESE.darkened(0.08), turn)
		"bread":
			for i in fullness:
				blocks.lump(Vector3(-0.2 + i * 0.2, 0.36, 0.0), Vector3(0.2, 0.44, 0.4), CRUST, 6)
				blocks.box(Vector3(-0.2 + i * 0.2, 0.57, 0.0), Vector3(0.05, 0.04, 0.26), FAT)
		"pickle":
			for i in mini(fullness, 2):
				var foot := Vector3(-0.16 + i * 0.32, 0.06, 0.0)
				blocks.tube(foot, 0.46, 0.15, 0.15, GLASS, 8)
				blocks.tube(foot + Vector3.UP * 0.46, 0.08, 0.13, 0.13, CHINA, 8)


static func _tomatoes(blocks: Blocks, cut: String, fullness: int) -> void:
	match cut:
		"fine":
			blocks.box(Vector3(0.0, 0.14 + 0.05 * fullness, 0.0), Vector3(0.58, 0.08, 0.44), TOMATO_CUT)
			for i in 5:
				blocks.box(Vector3(-0.22 + i * 0.11, 0.19 + 0.05 * fullness, -0.12 + (i * 2 % 5) * 0.06), Vector3(0.05, 0.03, 0.05), FAT)
		"chunky":
			for i in 3 + fullness * 2:
				blocks.box(Vector3(-0.2 + (i % 4) * 0.13, 0.24 + (i / 4) * 0.12, -0.11 + (i / 2 % 2) * 0.22), Vector3(0.15, 0.15, 0.15), TOMATO if i % 2 == 0 else TOMATO_CUT, Basis(Vector3(0.4, 1.0, 0.2).normalized(), i * 1.3))
		_:
			for i in fullness * 3 - 1:
				var layer := 0 if i < 6 else 1
				var spot := Vector3(-0.19 + (i % 3) * 0.19, 0.27 + layer * 0.15, -0.1 + (i / 3 % 2) * 0.2)
				blocks.lump(spot, Vector3(0.22, 0.2, 0.22), TOMATO, 6)
				blocks.box(spot + Vector3.UP * 0.11, Vector3(0.07, 0.03, 0.07), LEAF)


static func _make_plate(dish: String, has_splash: bool) -> Mesh:
	var blocks := Blocks.new()
	blocks.tube(Vector3.ZERO, 0.06, 0.2, 0.32, CHINA, 12)
	match dish:
		"parmy":
			blocks.lump(Vector3(0.0, 0.12, 0.0), Vector3(0.48, 0.16, 0.4), CRUMBS, 8)
			blocks.box(Vector3(0.0, 0.2, 0.0), Vector3(0.32, 0.05, 0.26), SAUCE)
			blocks.box(Vector3(0.02, 0.23, 0.0), Vector3(0.2, 0.05, 0.2), CHEESE, Basis(Vector3.UP, 0.5))
		"roll":
			blocks.lump(Vector3(0.0, 0.13, 0.0), Vector3(0.6, 0.2, 0.3), CRUST, 8)
			blocks.box(Vector3(0.0, 0.22, 0.0), Vector3(0.5, 0.08, 0.12), COOKED_BEEF)
			blocks.lump(Vector3(0.0, 0.3, 0.02), Vector3(0.56, 0.14, 0.24), CRUST.lightened(0.15), 8)
		"salad":
			for i in 5:
				var spot := Vector2.from_angle(i * TAU / 5.0) * 0.14
				blocks.lump(Vector3(spot.x, 0.15 + (i % 2) * 0.05, spot.y), Vector3(0.24, 0.2, 0.24), LEAF if i % 2 == 0 else LEAF.lightened(0.2), 5)
			for i in 3:
				var spot := Vector2.from_angle(i * TAU / 3.0 + 0.4) * 0.11
				blocks.box(Vector3(spot.x, 0.3, spot.y), Vector3(0.1, 0.1, 0.1), TOMATO)
	if has_splash:
		blocks.tube(Vector3(0.24, 0.06, 0.14), 0.14, 0.08, 0.1, GLASS, 6)
	return blocks.mesh(Blocks.vivid())


static func _make_fire(heat: String) -> Mesh:
	var blocks := Blocks.new()
	var lying := Basis(Vector3.RIGHT, PI / 2.0)
	match heat:
		"coals":
			for spot in [Vector2(-0.12, 0.1), Vector2(0.12, 0.1), Vector2(0.0, 0.29)]:
				blocks.tube(Vector3(spot.x, spot.y, -0.32), 0.64, 0.12, 0.12, Color("8a6450"), 7, lying)
				blocks.tube(Vector3(spot.x, spot.y, -0.33), 0.02, 0.1, 0.1, FAT, 7, lying)
		"flame":
			for i in 9:
				blocks.box(Vector3(-0.16 + (i % 4) * 0.11, 0.06 + (i / 4) * 0.12, 0.0), Vector3(0.07, 0.09, 0.66), FAT if i % 2 == 0 else Color("dfae72"), Basis(Vector3.UP, 0.08 * (i % 3 - 1)))
		"smoke":
			for i in 3:
				blocks.tube(Vector3(-0.14 + i * 0.14, 0.08, -0.32), 0.64, 0.07, 0.07, Color("8f8a62"), 6, lying)
			for i in 4:
				blocks.lump(Vector3(-0.14 + (i % 2) * 0.26, 0.24, -0.22 + i * 0.15), Vector3(0.26, 0.22, 0.24), Color("5f7a48") if i % 2 == 0 else Color("7c9658"), 5)
	return blocks.mesh(Blocks.vivid())
