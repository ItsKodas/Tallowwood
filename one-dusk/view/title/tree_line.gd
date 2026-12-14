class_name TreeLine
extends RefCounted

# A long row of gum trees and scrub that starts again at its end, for the title screen to slide past.

const SCRUB := [Color("2f6a4a"), Color("3d7a50"), Color("4d8a55"), Color("5f9458")]
const LEAVES := [Color("4d8a55"), Color("3d7a50"), Color("5f9458")]


# length and the spacing are in units of the map. thick is how solid the scrub under the trees is.
static func blocks(length: float, spacing: float, size: float, thick: float, luck_seed: int) -> Blocks:
	var out := Blocks.new()
	var luck := RandomNumberGenerator.new()
	luck.seed = luck_seed
	for i in int(length / spacing):
		var at := (i + luck.randf_range(0.1, 0.9)) * spacing
		var tree := size * luck.randf_range(0.7, 1.15)
		var back := luck.randf_range(0.0, 3.0)
		var tree_seed := luck.randi()
		for end in _ends(at, length, tree * 2.5):
			var same := RandomNumberGenerator.new()
			same.seed = tree_seed
			_gum(out, Vector3(end, 0.0, -back), tree, same)
	var bushes := int(length * 1.6 * thick)
	for i in bushes:
		var at := length * (i + luck.randf()) / bushes
		var high := luck.randf_range(0.5, 1.3) * thick * size
		var color: Color = SCRUB[luck.randi() % SCRUB.size()]
		for end in _ends(at, length, 2.0):
			out.lump(Vector3(end, high * 0.35, luck.randf_range(0.0, 1.5)), Vector3(luck.randf_range(1.3, 2.4), high, 1.2), color, 5)
	return out


# Tall and straight with a pale trunk and a loose, high crown, the way they grow near the coast.
static func _gum(blocks: Blocks, foot: Vector3, size: float, luck: RandomNumberGenerator) -> void:
	var lean := Basis(Vector3.BACK, luck.randf_range(-0.07, 0.07))
	var high := luck.randf_range(2.6, 3.4) * size
	blocks.tube(foot, high, 0.17 * size, 0.08 * size, Land.TRUNK, 5, lean)
	var top := foot + lean * Vector3.UP * high
	for i in 4:
		var side := -1.0 if i % 2 == 0 else 1.0
		var from := foot + lean * Vector3.UP * high * (0.55 + i * 0.1)
		var to := from + Vector3(side * luck.randf_range(0.5, 0.95), luck.randf_range(0.45, 0.8), luck.randf_range(-0.3, 0.3)) * size
		var along := to - from
		blocks.tube(from, along.length(), 0.07 * size, 0.04 * size, Land.TRUNK_SHADE, 4, Basis(Vector3.RIGHT.cross(along).normalized().cross(along.normalized()), along.normalized(), Vector3.RIGHT.cross(along).normalized()).orthonormalized())
		blocks.lump(to + Vector3.UP * 0.15 * size, Vector3(luck.randf_range(0.9, 1.35), luck.randf_range(0.65, 0.9), 1.0) * size, LEAVES[i % LEAVES.size()])
	for i in 3:
		blocks.lump(top + Vector3(luck.randf_range(-0.45, 0.45), luck.randf_range(-0.1, 0.5), 0.2) * size, Vector3(luck.randf_range(0.9, 1.3), luck.randf_range(0.7, 1.0), 1.0) * size, LEAVES[i])


# Where it goes, and where it goes again if it reaches over an end.
static func _ends(at: float, length: float, reach: float) -> Array:
	return [at, at - length, at + length].filter(func(spot): return spot > -reach and spot < length + reach)
