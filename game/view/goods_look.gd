class_name GoodsLook
extends RefCounted

# Goods you can count: a pile has exactly as many pieces in it as there are.

const FULL := Things.STACK


# Piles this many into a space, from the bottom up, with room left for a full stack. The front is towards z 0.
static func pile(blocks: Blocks, item: String, count: int, space: AABB) -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(item)
	var across := space.size
	match item:
		"wood", "sticks":
			# Lying front to back, so the ends show.
			var wide := ceili(sqrt(FULL * across.x / across.y))
			var each := minf(across.x / wide, across.y / ceilf(float(FULL) / wide))
			for i in count:
				var at := space.position + Vector3((i % wide + 0.5) * across.x / wide, (i / wide + 0.5) * each, luck.randf() * 0.04)
				_log(blocks, item, at, across.z - 0.05, each)
		"planks":
			# Flat, two across, with a little air between.
			var thick := across.y / (FULL / 2.0)
			for i in count:
				var at := space.position + Vector3((i % 2 + 0.5) * across.x / 2.0, (i / 2 + 0.5) * thick, across.z / 2.0)
				blocks.box(at, Vector3(across.x / 2.0 - 0.02, minf(thick, 0.1) * 0.8, across.z - luck.randf() * 0.05), [Paint.SLATS, Paint.CUT_WOOD, Paint.SLATS_SHADE][(i + i / 2) % 3])
		"bricks":
			# Five courses of four, each turned from the one below.
			var high := minf(across.y / 5.0, 0.13)
			for i in count:
				var is_long := i / 4 % 2 == 0
				var off := Vector3((i % 2 + 0.5) / 2.0, 0.0, (i % 4 / 2 + 0.5) / 2.0)
				var size := Vector3(across.x / 2.0, high, across.z / 2.0) - Vector3(0.025 if is_long else 0.05, 0.015, 0.05 if is_long else 0.025)
				blocks.box(space.position + off * Vector3(across.x, 0.0, across.z) + Vector3.UP * (i / 4 + 0.5) * high, size, Paint.BRICKS[(i + i / 4) % 3])
		"flowers":
			var wide := clampi(roundi(sqrt(FULL * across.x / across.z)), 1, FULL)
			var deep := ceili(float(FULL) / wide)
			for i in count:
				var at := space.position + Vector3((i % wide + 0.5) * across.x / wide, 0.0, (i / wide + 0.5) * across.z / deep)
				_flower(blocks, at, minf(across.y, 0.4) * luck.randf_range(0.75, 1.0), i)
		_:
			var each := pow(across.x * across.y * across.z / FULL, 1.0 / 3.0)
			var wide := maxi(roundi(across.x / each), 1)
			var deep := maxi(roundi(across.z / each), 1)
			var high := ceili(float(FULL) / (wide * deep))
			var size := Vector3(across.x / wide, minf(across.y / high, each), across.z / deep)
			for i in count:
				var cell := Vector3(i % wide, i / (wide * deep), (i / wide) % deep)
				_lump(blocks, item, space.position + (cell + Vector3(0.5, 0.5, 0.5)) * size, size, luck, i)


static func _log(blocks: Blocks, item: String, at: Vector3, long: float, thick: float) -> void:
	var lying := Basis(Vector3.RIGHT, PI / 2.0)
	var radius := thick * (0.5 if item == "wood" else 0.28)
	blocks.tube(at, long, radius, radius, Paint.BARK if item == "wood" else Paint.TIMBER, 6, lying)
	if item == "wood":
		blocks.tube(at + Vector3.FORWARD * 0.015, long + 0.03, radius * 0.7, radius * 0.7, Paint.CUT_WOOD, 6, lying)


static func _flower(blocks: Blocks, foot: Vector3, high: float, number: int) -> void:
	blocks.tube(foot, high, 0.018, 0.018, Paint.STALK, 3)
	blocks.box(foot + Vector3.UP * high, Vector3(0.12, 0.07, 0.12), Paint.FLOWERS[number % Paint.FLOWERS.size()])


static func _lump(blocks: Blocks, item: String, at: Vector3, size: Vector3, luck: RandomNumberGenerator, number: int) -> void:
	var off := Vector3(luck.randf_range(-0.1, 0.1), 0.0, luck.randf_range(-0.1, 0.1)) * size
	match item:
		"grass":
			# A sheaf, tied in the middle.
			blocks.lump(at, size * Vector3(1.0, 0.95, 1.0), Paint.HAY.darkened(0.12 * (number % 2)), 6)
			blocks.box(at, size * Vector3(0.3, 0.98, 1.0), Paint.STALK)
		"gravel":
			blocks.lump(at + off, size * Vector3(0.95, 0.8, 0.95), Paint.STONES[number % 3], 5)
		_:
			blocks.lump(at + off * 0.5, size * Vector3(1.05, 1.05, 1.05), Paint.STONES[number % 3].lightened(0.06), 6)
