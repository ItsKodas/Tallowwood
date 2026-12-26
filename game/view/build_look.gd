class_name BuildLook
extends RefCounted

# What can be built, as shapes. The middle of its cells is 0, 0 and its front faces the highway before it's turned.

# How much taller a road sign's board is for each thing promoted on it.
const SIGN_LINE := 0.42
# Which neighbours a fence or a wall joins up with, as bits of a number.
const JOINS := {Vector2i.RIGHT: 1, Vector2i.DOWN: 2, Vector2i.LEFT: 4, Vector2i.UP: 8}
const JOINED := ["fence", "wall"]
# A bay's packed gravel, and the cream paint of its lines.
const BAY_GRAVEL := Color("a49684")
const BAY_LINE := Color("ece3cf")
# Roads in the build menu's picture: how thick, and what color packed gravel is.
const ROAD_HIGH := 0.02
const ROAD_GRAVEL := Color("a79379")
const ROAD_TAR := Color("4d4757")
# What people work at, which stays readable at night. See Blocks.work().
const WORK := ["counter", "prep_table", "workbench", "fridge", "hotbox", "fryer", "hand_mill", "oven", "scrap_bay", "furnace", "anvil", "forge"]
# An anvil's stump, greyer than sawn timber.
const STUMP := Color("9a8258")
# The bare earth inside a stockpile that's for nothing yet.
const PEGGED_GROUND := Color("9a7a58")
# They join up with each other and the roadside. See ground.gdshader.
const PATHS := ["gravel_path", "stone_path", "deck"]
# A menu board's front: its middle, how far it leans back, and its black.
const BOARD_AT := Vector3(0.0, 0.5, -0.142)
const BOARD_LEAN := 0.2
const BOARD_DARK := Color("2f3a33")
# The middle of a copper lamp's glass, where its light comes from.
const COPPER_LAMP_AT := Vector3(0.0, 1.66, -0.36)
# The same for the lamps that hang and the candle's flame.
const HANGING_LAMP_AT := Vector3(0.0, 1.4, 0.0)
const WALL_LAMP_AT := Vector3(0.0, 1.3, -0.27)
const CANDLE_AT := Vector3(0.0, 0.26, 0.0)
# What each lamp that hangs is fixed by. The ceiling's is as high as the walls, so it isn't cut away with the roof.
const HUNG_BY := {"hanging_lamp": Vector3(0.0, 1.92, 0.0), "wall_lamp": Vector3(0.0, 1.38, -0.42), "wreath": Vector3(0.0, 1.36, -0.42), "tinsel": Vector3(0.0, 1.5, -0.42)}


# Pulled up over whoever's asleep in it, from the foot. Its z is 0 at the foot and goes back towards the pillow.
static func covers(what: String) -> Mesh:
	return Blocks.keep("covers %s" % what, func():
		var blocks := Blocks.new()
		if what == "swag":
			blocks.box(Vector3(0.0, 0.3, -0.5), Vector3(0.8, 0.14, 1.0), Paint.CANVAS.lightened(0.08))
		else:
			blocks.box(Vector3(0.0, 0.58, -0.5), Vector3(0.9, 0.14, 1.0), Paint.BLANKET)
			blocks.box(Vector3(0.0, 0.62, -0.98), Vector3(0.9, 0.07, 0.1), Paint.CHINA)
		return blocks.mesh())


# A little bird for the birdbath, facing -z with its feet at 0: a rainbow lorikeet or a noisy miner.
static func bird(kind: String) -> Mesh:
	return Blocks.keep("bird %s" % kind, func():
		var blocks := Blocks.new()
		if kind == "lorikeet":
			blocks.box(Vector3(0.0, 0.06, 0.0), Vector3(0.07, 0.07, 0.11), Color("3f9a3a"))
			blocks.box(Vector3(0.0, 0.065, -0.04), Vector3(0.072, 0.05, 0.04), Color("f08a24"))
			blocks.box(Vector3(0.0, 0.11, -0.05), Vector3(0.06, 0.055, 0.055), Color("3d5fc4"))
			blocks.box(Vector3(0.0, 0.1, -0.09), Vector3(0.025, 0.025, 0.03), Color("e0322b"))
			blocks.box(Vector3(0.0, 0.055, 0.09), Vector3(0.03, 0.02, 0.09), Color("5fae3c"))
		else:
			blocks.box(Vector3(0.0, 0.06, 0.0), Vector3(0.07, 0.07, 0.11), Color("a9a9a4"))
			blocks.box(Vector3(0.0, 0.11, -0.05), Vector3(0.06, 0.055, 0.055), Color("b8b8b2"))
			blocks.box(Vector3(0.0, 0.13, -0.05), Vector3(0.062, 0.02, 0.05), Color("2c2c2c"))
			blocks.box(Vector3(0.0, 0.11, -0.07), Vector3(0.064, 0.015, 0.02), Color("f2c230"))
			blocks.box(Vector3(0.0, 0.1, -0.09), Vector3(0.02, 0.02, 0.03), Color("f2c230"))
			blocks.box(Vector3(0.0, 0.055, 0.09), Vector3(0.035, 0.02, 0.09), Color("8e8e8a"))
		for x in [-0.015, 0.015]:
			blocks.box(Vector3(x, 0.012, 0.0), Vector3(0.008, 0.025, 0.008), Color("5a4a3a"))
		return blocks.mesh())


# A green tree frog, for the pond at night.
static func frog() -> Mesh:
	return Blocks.keep("frog", func():
		var blocks := Blocks.new()
		blocks.lump(Vector3(0.0, 0.03, 0.0), Vector3(0.08, 0.05, 0.1), Color("6cbf4a"), 6)
		for x in [-0.025, 0.025]:
			blocks.box(Vector3(x, 0.06, -0.035), Vector3(0.02, 0.02, 0.02), Color("e8c84a"))
			blocks.box(Vector3(x * 1.6, 0.012, -0.03), Vector3(0.02, 0.012, 0.03), Color("5aa83c"))
		return blocks.mesh())


# The thin light across a radio's dial while it plays, shining whatever the light, at the middle of its dial's window. See
# GoodsLook.radio() and TownThingsLook.valve_radio().
const DIAL_LIGHT := Color("ffa63d")


static func dial_light(at := GoodsLook.DIAL) -> Mesh:
	return Blocks.keep("dial light %s" % at, func():
		var blocks := Blocks.new()
		blocks.box(at + Vector3(0.0, 0.0, -0.002), Vector3(0.144, 0.05, 0.008), DIAL_LIGHT)
		return blocks.mesh(Blocks.bright()))


# Where a radio's dial light goes: the wireless's, or Ray's valve radio's.
static func dial_at(what: String) -> Vector3:
	return TownThingsLook.VALVE_DIAL if what == "valve_radio" else GoodsLook.DIAL


# Something that's down, with nothing it meets on any side.
static func mesh_of(build: Dictionary) -> Mesh:
	return mesh(build.what, Water.size_of(build) if build.what == Water.TANK else 0)


# Things from town are drawn by TownThingsLook.
# joins is what it meets on each side, for what's in JOINED, which size it is for a tank, and what a road sign promotes.
static func mesh(what: String, joins := 0) -> Mesh:
	if TownStock.is_town_build(what):
		return TownThingsLook.hung_mesh(what) if Hung.is_hung(what) else TownThingsLook.mesh(what)
	return Blocks.keep("build %s %d" % [what, joins], func():
		var out := _make(what, joins).mesh(Blocks.work() if what in WORK else Blocks.matte())
		if what == "hotbox":
			_glaze(out, _hotbox_glass())
		return out)


# A menu board's front with nothing chalked on it, over the top two of its lines, for a meal's picture to go on. See Builds.
static func board_front() -> Mesh:
	return Blocks.keep("menu board front", func():
		var leaning := Basis(Vector3.RIGHT, BOARD_LEAN)
		return Blocks.new().box(BOARD_AT + leaning * Vector3(0.0, 0.13, -0.018), Vector3(0.46, 0.3, 0.01), BOARD_DARK, leaning).mesh(Blocks.matte()))


# A finished hand mill is drawn as its stand and, on its own so it can turn, its top stone with the crank. See Builds.
static func mill_stand() -> Mesh:
	return Blocks.keep("mill stand", func():
		var blocks := Blocks.new()
		_mill_stand(blocks)
		return blocks.mesh(Blocks.work()))


static func mill_top() -> Mesh:
	return Blocks.keep("mill top", func():
		var blocks := Blocks.new()
		_mill_top(blocks)
		return blocks.mesh(Blocks.work()))


# Two millstones on a timber stand, with a spout at the front for the flour.
static func _mill_stand(blocks: Blocks) -> void:
	for x in [-0.26, 0.26]:
		for z in [-0.26, 0.26]:
			blocks.box(Vector3(x, 0.25, z), Vector3(0.08, 0.5, 0.08), Paint.TIMBER)
	blocks.box(Vector3(0.0, 0.52, 0.0), Vector3(0.66, 0.06, 0.66), Paint.SLATS)
	blocks.tube(Vector3(0.0, 0.55, 0.0), 0.1, 0.27, 0.27, Paint.STONES[1], 8)
	blocks.box(Vector3(0.0, 0.58, -0.3), Vector3(0.1, 0.05, 0.12), Paint.CUT_WOOD)


# The top stone and the crank on it, round the middle of the stand, where it turns.
static func _mill_top(blocks: Blocks) -> void:
	blocks.tube(Vector3(0.0, 0.65, 0.0), 0.1, 0.25, 0.25, Paint.STONES[0], 8)
	blocks.box(Vector3(0.0, 0.76, 0.0), Vector3(0.08, 0.02, 0.08), Paint.IRON)
	blocks.box(Vector3(0.17, 0.84, 0.0), Vector3(0.04, 0.18, 0.04), Paint.TIMBER_SHADE)
	blocks.box(Vector3(0.08, 0.76, 0.0), Vector3(0.2, 0.03, 0.04), Paint.IRON)


# Glass sides as a second part of the mesh, in window glass, so what's inside shows through. Its own colour is only for a
# picture drawn all in one paint, such as BuildShot's.
static func _glaze(out: ArrayMesh, glass: Blocks) -> void:
	var pane := glass.mesh(Blocks.glass())
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, pane.surface_get_arrays(0))
	out.surface_set_material(out.get_surface_count() - 1, pane.surface_get_material(0))


# The hotbox: a steel cabinet with a glass case on it, two shelves of four trays, and an orange heat strip along the lid.
const HOTBOX_FROM := 0.6
const HOTBOX_TO := 1.22
const HOTBOX_SHELVES := [0.62, 0.9]
const HOTBOX_TRAY := Vector3(0.16, 0.22, 0.46)
# The middle of each tray along x.
const HOTBOX_TRAYS := [-0.27, -0.09, 0.09, 0.27]
const HOT_STRIP := Color("f58f34")


static func _hotbox_glass() -> Blocks:
	var out := Blocks.new()
	var high := HOTBOX_TO - HOTBOX_FROM
	var middle := (HOTBOX_FROM + HOTBOX_TO) / 2.0
	for z in [-0.28, 0.28]:
		out.box(Vector3(0.0, middle, z), Vector3(0.74, high, 0.01), GoodsLook.GLASS)
	for x in [-0.38, 0.38]:
		out.box(Vector3(x, middle, 0.0), Vector3(0.01, high, 0.54), GoodsLook.GLASS)
	return out


# The deep fryer: a steel cabinet on iron legs with a well of dark gold oil in its top, and a splashback at the back that the
# basket hangs from to drain. FryerLook draws the basket and the food.
static func _fryer(blocks: Blocks) -> void:
	var well := FryerLook.WELL
	var top := FryerLook.OIL_AT + 0.03
	for x in [-0.29, 0.29]:
		for z in [-0.24, 0.24]:
			blocks.box(Vector3(x, 0.06, z), Vector3(0.06, 0.12, 0.06), Paint.IRON)
	blocks.box(Vector3(0.0, 0.47, 0.0), Vector3(0.7, 0.7, 0.6), Paint.STEEL)
	# The door, its handle, and the thermostat's knob and light.
	blocks.box(Vector3(0.0, 0.42, -0.302), Vector3(0.56, 0.48, 0.01), Paint.STEEL.darkened(0.08))
	blocks.box(Vector3(0.2, 0.5, -0.31), Vector3(0.03, 0.14, 0.02), Paint.IRON)
	blocks.box(Vector3(0.18, 0.76, -0.305), Vector3(0.07, 0.07, 0.02), Paint.IRON)
	blocks.box(Vector3(-0.2, 0.76, -0.305), Vector3(0.04, 0.04, 0.02), HOT_STRIP)
	# The oil, and the rim round it.
	blocks.box(Vector3(well.get_center().x, FryerLook.OIL_AT - 0.02, well.get_center().y), Vector3(well.size.x, 0.04, well.size.y), FryerLook.OIL)
	var front := well.position.y
	var back := well.end.y
	blocks.box(Vector3(0.0, top - 0.04, (front - 0.3) / 2.0), Vector3(0.7, 0.08, front + 0.3), Paint.STEEL)
	blocks.box(Vector3(0.0, top - 0.04, (back + 0.3) / 2.0), Vector3(0.7, 0.08, 0.3 - back), Paint.STEEL)
	for side in [-1.0, 1.0]:
		blocks.box(Vector3(side * (well.end.x + 0.35) / 2.0, top - 0.04, well.get_center().y), Vector3(0.35 - well.end.x, 0.08, well.size.y), Paint.STEEL)
	# The splashback, and the bar the basket hangs from.
	blocks.box(Vector3(0.0, top + 0.17, 0.27), Vector3(0.7, 0.34, 0.06), Paint.STEEL)
	blocks.box(Vector3(0.0, top + 0.32, 0.29), Vector3(0.7, 0.04, 0.04), Paint.STEEL.lightened(0.15))
	blocks.box(Vector3(0.0, top + 0.2, 0.225), Vector3(0.3, 0.03, 0.03), Paint.IRON)


# Turned the way the build is, with its middle in the middle of its cells.
static func standing(what: String, cell: Vector2i, turn: int) -> Transform3D:
	var middle := Plot.middle(Rect2i(cell, Plot.size_of(what, turn)))
	return Transform3D(Basis(Vector3.UP, -turn * PI / 2.0), Vector3(middle.x, 0.0, middle.y))


# high is how far off the ground it stands, for a radio or bell on a table or a ledge (Tops.high_of).
static func standing_at(build: Dictionary, high := 0.0) -> Transform3D:
	# A bay on the strip lies where cars stop, always with its painted edge towards the road.
	if Parking.is_bay(build.what) and build.has("cell") and Parking.is_on_strip(build):
		var at := Parking.drawn_middle(build)
		return Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(at.x, high, at.y))
	var middle := Plot.middle_of(build)
	return Transform3D(Basis(Vector3.UP, -Plot.angle_of(build)), Vector3(middle.x, high, middle.y))


# The room each slot's goods have.
static func spaces(what: String, many := 0) -> Array[AABB]:
	var out: Array[AABB] = []
	match what:
		"pile":
			out.append(AABB(Vector3(-0.36, 0.0, -0.36), Vector3(0.72, 0.6, 0.72)))
		"pallet":
			for y in 2:
				for x in 4:
					out.append(AABB(Vector3(-0.9 + x * 0.455, 0.2 + y * 0.46, -0.4), Vector3(0.43, 0.44, 0.8)))
		"crate" when many > 4:
			# The one by the old shack, which came with more in it.
			for z in 2:
				for x in 4:
					out.append(AABB(Vector3(-0.38 + x * 0.19, 0.1, -0.38 + z * 0.39), Vector3(0.18, 0.62, 0.36)))
		"crate":
			for z in 2:
				for x in 2:
					out.append(AABB(Vector3(-0.38 + x * 0.39, 0.1, -0.38 + z * 0.39), Vector3(0.36, 0.62, 0.36)))
		"wood_rack":
			for x in 4:
				out.append(AABB(Vector3(-0.88 + x * 0.445, 0.14, -0.36), Vector3(0.42, 1.0, 0.72)))
		"bay":
			for x in 4:
				out.append(AABB(Vector3(-0.86 + x * 0.435, 0.02, -0.4), Vector3(0.42, 0.72, 0.76)))
		"fridge":
			# Four shelves of two, one stack a side.
			for y in 4:
				for x in 2:
					out.append(AABB(Vector3(-0.82 + x * 0.84, 0.3 + y * 0.31, -0.26), Vector3(0.78, 0.27, 0.5)))
		"hotbox":
			# A stack to a tray, the top shelf first, as the panel's rows are.
			for y in [1, 0]:
				for x: float in HOTBOX_TRAYS:
					var bottom: float = HOTBOX_SHELVES[y] + 0.025
					out.append(AABB(Vector3(x - HOTBOX_TRAY.x / 2.0, bottom, -HOTBOX_TRAY.z / 2.0), HOTBOX_TRAY))
		"shelves":
			for y in 4:
				for x in 2:
					out.append(AABB(Vector3(-0.88 + x * 0.9, 0.16 + y * 0.46, -0.3), Vector3(0.84, 0.34, 0.56)))
		"tall_shelves":
			for y in 4:
				for x in 4:
					out.append(AABB(Vector3(-0.88 + x * 0.445, 0.16 + y * 0.46, -0.3), Vector3(0.42, 0.34, 0.56)))
	return out


static func contents(what: String, slots: Array) -> Mesh:
	if Things.is_stockpile(what):
		var item := Things.piled_in(what)
		var most: int = Things.BUILDS[what].slots * Things.STACK
		var many := Bag.count(slots, item)
		return heap(item, 0 if many == 0 else maxi(ceili(float(many) * GoodsLook.HEAP / most), GoodsLook.LEAST_HEAP))
	var blocks := Blocks.new()
	var room := spaces(what, slots.size())
	for i in slots.size():
		if slots[i] != null:
			GoodsLook.pile(blocks, slots[i].item, slots[i].count, room[i])
	return blocks.mesh(Blocks.vivid())


# An empty one has a few loose pieces lying in it, so it's plain what goes there.
static func heap(item: String, pieces: int) -> Mesh:
	return Blocks.keep("heap %s %d" % [item, pieces], func():
		var blocks := Blocks.new()
		if pieces > 0:
			GoodsLook.heap(blocks, item, pieces)
		elif item != "":
			GoodsLook.strays(blocks, item)
		return blocks.mesh(Blocks.vivid()))


# Packed gravel with painted lines across both ends and along the road side, which is -x.
static func _bay(blocks: Blocks, long: float) -> void:
	var wide := Parking.DRAWN_WIDE
	blocks.box(Vector3(0.0, 0.01, 0.0), Vector3(wide, 0.02, long - 0.1), BAY_GRAVEL)
	for i in 7 * int(long):
		var spot := Vector2(fposmod(i * 0.37, wide - 0.2) - wide / 2.0 + 0.1, fposmod(i * 0.61, long - 0.3) - long / 2.0 + 0.15)
		blocks.box(Vector3(spot.x, 0.025, spot.y), Vector3(0.12, 0.01, 0.1), Paint.STONES[i % 3])
	for end in [-1.0, 1.0]:
		blocks.box(Vector3(0.0, 0.03, end * (long / 2.0 - 0.12)), Vector3(wide, 0.01, 0.1), BAY_LINE)
	blocks.box(Vector3(-wide / 2.0 + 0.05, 0.03, 0.0), Vector3(0.1, 0.01, long - 0.24), BAY_LINE)


static func _make(what: String, joins: int) -> Blocks:
	var blocks := Blocks.new()
	if Things.is_stockpile(what):
		_stockpile(blocks, Things.piled_in(what))
		return blocks
	match what:
		"parking_bay", "long_bay":
			_bay(blocks, Things.BUILDS[what].size.y)
		# Only for the ghost while placing and the build menu's picture: built ones are painted into the ground (see CarParkLook).
		"driveway":
			blocks.box(Vector3(0.0, ROAD_HIGH / 2.0, 0.0), Vector3(1.0, ROAD_HIGH, 1.0), ROAD_GRAVEL)
		"asphalt_road":
			blocks.box(Vector3(0.0, ROAD_HIGH / 2.0, 0.0), Vector3(1.0, ROAD_HIGH, 1.0), ROAD_TAR)
		"car_space":
			var space := {"what": Parking.SPACE, "cell": Vector2i(-1, -2), "turn": 0}
			for line in CarParkLook.space_lines(space, true):
				var middle := line.get_center()
				blocks.box(Vector3(middle.x, ROAD_HIGH + 0.014, middle.y), Vector3(line.size.x, 0.01, line.size.y), BAY_LINE)
		"pallet":
			for x in [-0.9, 0.0, 0.9]:
				blocks.box(Vector3(x, 0.06, 0.0), Vector3(0.14, 0.12, 0.9), Paint.SLATS_SHADE)
			for i in 5:
				blocks.box(Vector3(0.0, 0.15, -0.38 + i * 0.19), Vector3(1.96, 0.05, 0.14), Paint.SLATS if i % 2 == 0 else Paint.CUT_WOOD)
		"crate":
			_crate(blocks)
		"wood_rack":
			for x in [-0.95, 0.95]:
				for z in [-0.36, 0.36]:
					blocks.box(Vector3(x, 0.6, z), Vector3(0.09, 1.2, 0.09), Paint.TIMBER)
				blocks.box(Vector3(x, 1.14, 0.0), Vector3(0.07, 0.07, 0.7), Paint.TIMBER_SHADE)
			for z in [-0.28, 0.28]:
				blocks.box(Vector3(0.0, 0.08, z), Vector3(1.9, 0.1, 0.12), Paint.TIMBER)
		"bay":
			for y in 3:
				blocks.box(Vector3(0.0, 0.14 + y * 0.26, 0.44), Vector3(1.94, 0.23, 0.1), Paint.TIMBER if y % 2 == 0 else Paint.TIMBER_SHADE)
				for x in [-0.93, 0.93]:
					blocks.box(Vector3(x, 0.14 + y * 0.26 - 0.05 * y, 0.02), Vector3(0.1, 0.23, 0.84), Paint.TIMBER_SHADE if y % 2 == 0 else Paint.TIMBER)
		"shelves":
			for x in [-0.94, 0.94]:
				for z in [-0.34, 0.34]:
					blocks.box(Vector3(x, 1.0, z), Vector3(0.08, 2.0, 0.08), Paint.TIMBER_SHADE)
			for y in 5:
				blocks.box(Vector3(0.0, 0.12 + y * 0.46, 0.0), Vector3(1.92, 0.06, 0.72), Paint.SLATS if y < 4 else Paint.SLATS_SHADE)
				# A pale edge along the front, so it's plain which side is open even in the shade.
				blocks.box(Vector3(0.0, 0.12 + y * 0.46, -0.37), Vector3(1.92, 0.1, 0.04), Paint.CUT_WOOD)
			# Boards across the back, with a gap between.
			for y in 5:
				blocks.box(Vector3(0.0, 0.25 + y * 0.375, 0.36), Vector3(1.9, 0.35, 0.03), Paint.SLATS_SHADE if y % 2 == 0 else Paint.TIMBER)
		"tall_shelves":
			# No higher than shelves, as a roof has to clear them, but with a stack for every hand's width. Copper pipe for posts,
			# braced across the back where the other has boards.
			for x in [-0.92, 0.92]:
				for z in [-0.33, 0.33]:
					blocks.tube(Vector3(x, 0.0, z), 1.98, 0.045, 0.045, GoodsLook.COPPER, 8)
					for y in 5:
						blocks.tube(Vector3(x, 0.06 + y * 0.46, z), 0.12, 0.06, 0.06, GoodsLook.COPPER_SHADE, 8)
			for y in 5:
				blocks.box(Vector3(0.0, 0.12 + y * 0.46, 0.0), Vector3(1.84, 0.06, 0.68), Paint.SLATS if y < 4 else Paint.SLATS_SHADE)
				blocks.box(Vector3(0.0, 0.13 + y * 0.46, -0.35), Vector3(1.8, 0.08, 0.03), GoodsLook.COPPER_SHINE)
			for side in [-1.0, 1.0]:
				blocks.box(Vector3(0.0, 1.04, 0.35), Vector3(0.05, 2.5, 0.025), GoodsLook.COPPER_SHADE, Basis(Vector3.BACK, side * 0.79))
		"sign":
			for x in [-0.7, 0.7]:
				blocks.box(Vector3(x, 1.6, 0.06), Vector3(0.15, 3.2, 0.15), Paint.TIMBER)
			# Up over people's heads, as it's wider than the tiles it stands on, and big enough to read from the road. joins is how
			# many things it promotes, with a line more board for each.
			var more := joins * SIGN_LINE
			blocks.box(Vector3(0.0, 2.46 + more / 2.0, -0.04), Vector3(4.08, 1.6 + more, 0.08), Paint.TIMBER_SHADE)
			blocks.box(Vector3(0.0, 2.46 + more / 2.0, -0.09), Vector3(3.94, 1.46 + more, 0.04), Paint.CHINA)
			for x in 11:
				blocks.lump(Vector3(-1.95 + x * 0.39, 3.3 + more, -0.06), Vector3.ONE * 0.13, Blocks.lamp(Paint.LAMP), 5)
		"swag":
			blocks.box(Vector3(0.0, 0.08, 0.0), Vector3(0.82, 0.14, 1.84), Paint.CANVAS)
			blocks.box(Vector3(0.0, 0.17, 0.22), Vector3(0.74, 0.08, 1.34), Paint.CANVAS.lightened(0.16))
			blocks.box(Vector3(0.0, 0.2, -0.66), Vector3(0.56, 0.12, 0.32), Paint.CHINA)
		"bed":
			blocks.box(Vector3(0.0, 0.24, 0.0), Vector3(0.9, 0.16, 1.9), Paint.SLATS_SHADE)
			for x in [-0.4, 0.4]:
				for z in [-0.9, 0.9]:
					blocks.box(Vector3(x, 0.3, z), Vector3(0.1, 0.6, 0.1), Paint.TIMBER)
			blocks.box(Vector3(0.0, 0.58, -0.93), Vector3(0.9, 0.5, 0.08), Paint.SLATS)
			blocks.box(Vector3(0.0, 0.38, 0.0), Vector3(0.82, 0.14, 1.78), Paint.CHINA)
			blocks.box(Vector3(0.0, 0.45, 0.28), Vector3(0.88, 0.1, 1.24), Paint.BLANKET)
			blocks.box(Vector3(0.0, 0.5, -0.64), Vector3(0.6, 0.12, 0.34), Color.WHITE)
		"workbench":
			for x in [-0.84, 0.84]:
				for z in [-0.3, 0.3]:
					blocks.box(Vector3(x, 0.34, z), Vector3(0.12, 0.68, 0.12), Paint.TIMBER)
			blocks.box(Vector3(0.0, 0.2, 0.0), Vector3(1.7, 0.06, 0.6), Paint.TIMBER_SHADE)
			for i in 3:
				blocks.box(Vector3(0.0, 0.73, -0.26 + i * 0.26), Vector3(1.92, 0.1, 0.24), Paint.SLATS if i % 2 == 0 else Paint.SLATS_SHADE)
			# A vice at one end, a plank half sawn, and a saw.
			blocks.box(Vector3(-0.82, 0.86, -0.3), Vector3(0.22, 0.2, 0.12), Paint.IRON)
			blocks.box(Vector3(-0.82, 0.84, -0.46), Vector3(0.07, 0.07, 0.2), Paint.STEEL)
			blocks.box(Vector3(0.28, 0.81, 0.06), Vector3(1.0, 0.06, 0.2), Paint.CUT_WOOD)
			blocks.box(Vector3(0.1, 0.9, 0.08), Vector3(0.03, 0.16, 0.46), Paint.STEEL)
			blocks.box(Vector3(0.1, 0.96, -0.2), Vector3(0.07, 0.16, 0.14), Paint.BLANKET)
		"hand_mill":
			_mill_stand(blocks)
			_mill_top(blocks)
		"scrap_bay":
			# Boards on the ground with low sides, open at the front, and a sign up on two posts at the back that drivers can see.
			# It's open under the sign, so what's on the bay shows from behind too.
			for i in 5:
				blocks.box(Vector3(0.0, 0.04, -0.76 + i * 0.38), Vector3(1.9, 0.08, 0.36), Paint.SLATS if i % 2 == 0 else Paint.SLATS_SHADE)
			# A canvas sheet over them, which copper shows up on.
			blocks.box(Vector3(0.0, 0.085, -0.02), Vector3(1.74, 0.02, 1.7), Paint.CANVAS)
			blocks.box(Vector3(0.0, 0.15, 0.93), Vector3(1.94, 0.14, 0.07), Paint.SLATS)
			for x in [-0.93, 0.93]:
				blocks.box(Vector3(x, 0.15, 0.1), Vector3(0.08, 0.14, 1.6), Paint.SLATS)
			# Its words are painted on by Builds.
			for x in [-0.84, 0.84]:
				blocks.box(Vector3(x, MetalLook.SIGN_AT.y / 2.0, 0.93), Vector3(0.1, MetalLook.SIGN_AT.y, 0.08), Paint.TIMBER_SHADE)
			blocks.box(Vector3(0.0, MetalLook.SIGN_AT.y, 0.89), Vector3(MetalLook.SIGN_SIZE.x + 0.08, MetalLook.SIGN_SIZE.y + 0.08, 0.05), Paint.TIMBER)
		"furnace":
			# A brick block with a dark mouth, a chimney at one end and a stone ledge at the other.
			blocks.box(Vector3(-0.4, 0.5, 0.0), Vector3(1.1, 1.0, 0.86), Paint.BRICKS[0])
			blocks.box(Vector3(-0.4, 1.04, 0.0), Vector3(1.16, 0.08, 0.92), Paint.STONES[0])
			blocks.box(Vector3(-0.4, 0.5, -0.44), Vector3(0.5, 0.4, 0.02), Color("2a1d18"))
			blocks.box(Vector3(-0.7, 1.4, 0.2), Vector3(0.3, 0.7, 0.3), Paint.BRICKS[2])
			blocks.box(Vector3(0.55, 0.25, 0.0), Vector3(0.76, 0.5, 0.8), Paint.STONES[1])
			MetalLook.empty_moulds(blocks)
		"forge":
			# A brick hearth with a dish of dark coals in its top, a hood over the back of it with a chimney, and a tub of water at one end.
			blocks.box(Vector3(-0.3, 0.32, 0.04), Vector3(1.3, 0.64, 0.84), Paint.BRICKS[0])
			blocks.box(Vector3(-0.3, 0.68, 0.04), Vector3(1.36, 0.1, 0.9), Paint.STONES[0])
			blocks.box(Vector3(-0.3, 0.735, -0.04), Vector3(0.96, 0.02, 0.56), Color("2a1d18"))
			for i in 9:
				blocks.lump(MetalLook.BED + Vector3((i % 3 - 1) * 0.28 + 0.04 * (i / 3), 0.0, (i / 3 - 1) * 0.16), Vector3(0.24, 0.12, 0.2), GoodsLook.COALS[i % 3], 5)
			blocks.box(Vector3(-0.3, 1.02, 0.4), Vector3(1.24, 0.66, 0.14), Paint.BRICKS[2])
			blocks.box(Vector3(-0.3, 1.38, 0.26), Vector3(1.3, 0.1, 0.44), Paint.STONES[1])
			blocks.box(Vector3(-0.3, 1.6, 0.34), Vector3(0.34, 0.4, 0.28), Paint.BRICKS[0])
			blocks.tube(Vector3(0.68, 0.0, 0.0), 0.5, 0.25, 0.28, Paint.SLATS, 9)
			for high in [0.1, 0.36]:
				blocks.tube(Vector3(0.68, high, 0.0), 0.05, 0.285, 0.29, Paint.IRON, 9)
			blocks.tube(Vector3(0.68, 0.46, 0.0), 0.045, 0.23, 0.23, Color("3a5f8a"), 9)
		"anvil":
			# A big flat stone on a stump, with the bark still on.
			blocks.tube(Vector3.ZERO, 0.46, 0.34, 0.3, STUMP, 9)
			blocks.tube(Vector3(0.0, 0.02, 0.0), 0.1, 0.39, 0.33, STUMP.darkened(0.12), 9)
			blocks.tube(Vector3(0.0, 0.46, 0.0), 0.015, 0.29, 0.29, Paint.CUT_WOOD, 9)
			blocks.box(Vector3(0.0, 0.55, 0.0), Vector3(0.84, 0.15, 0.58), Paint.STONES[0])
			blocks.box(Vector3(0.0, 0.56, 0.0), Vector3(0.72, 0.16, 0.66), Paint.STONES[0])
		"oven":
			# A brick dome on a brick base, with a dark mouth at the front and a little chimney.
			blocks.box(Vector3(0.0, 0.3, 0.0), Vector3(0.9, 0.6, 0.8), Paint.BRICKS[0])
			blocks.box(Vector3(0.0, 0.62, 0.0), Vector3(0.92, 0.06, 0.82), Paint.STONES[0])
			blocks.lump(Vector3(0.0, 0.9, 0.04), Vector3(0.8, 0.56, 0.72), Paint.BRICKS[1], 8)
			blocks.box(Vector3(0.0, 0.8, -0.33), Vector3(0.34, 0.2, 0.06), Paint.BRICKS[2])
			blocks.box(Vector3(0.0, 0.78, -0.36), Vector3(0.24, 0.14, 0.02), Color("2a1d18"))
			blocks.box(Vector3(0.18, 1.22, 0.18), Vector3(0.12, 0.3, 0.12), Paint.BRICKS[2])
		"gravel_path":
			blocks.box(Vector3(0.0, 0.01, 0.0), Vector3(1.0, 0.03, 1.0), Color("b9a891"))
			for i in 9:
				var spot := Vector2(fposmod(i * 0.37, 0.9) - 0.45, fposmod(i * 0.61, 0.9) - 0.45)
				blocks.box(Vector3(spot.x, 0.03, spot.y), Vector3(0.13, 0.02, 0.11), Paint.STONES[i % 3].lightened(0.12))
		"stone_path":
			for spot in [Vector4(-0.25, -0.24, 0.44, 0.42), Vector4(0.25, -0.27, 0.42, 0.38), Vector4(-0.27, 0.25, 0.38, 0.42), Vector4(0.22, 0.22, 0.48, 0.46)]:
				blocks.box(Vector3(spot.x, 0.03, spot.y), Vector3(spot.z, 0.07, spot.w), Paint.STONES[1 if spot.x < 0.0 else 0])
		"deck":
			for i in 4:
				blocks.box(Vector3(0.0, 0.05, -0.375 + i * 0.25), Vector3(1.0, 0.1, 0.22), Paint.SLATS if i % 2 == 0 else Paint.SLATS_SHADE)
		"fence":
			blocks.box(Vector3(0.0, 0.42, 0.0), Vector3(0.14, 0.84, 0.14), Paint.TIMBER)
			_join(joins, func(middle: Vector3, size: Vector3) -> void:
				for y in [0.34, 0.66]:
					blocks.box(middle + Vector3.UP * y, size + Vector3(0.0, 0.09, 0.0), Paint.SLATS), 0.07)
		"wall":
			blocks.box(Vector3(0.0, 0.33, 0.0), Vector3(0.5, 0.66, 0.5), Paint.STONES[0])
			blocks.box(Vector3(0.0, 0.69, 0.0), Vector3(0.56, 0.1, 0.56), Paint.STONES[1])
			_join(joins, func(middle: Vector3, size: Vector3) -> void:
				blocks.box(middle + Vector3.UP * 0.15, size + Vector3(0.0, 0.3, 0.0), Paint.STONES[2])
				blocks.box(middle + Vector3.UP * 0.44, size + Vector3(0.0, 0.28, 0.0), Paint.STONES[1]), 0.36)
		"campfire":
			for i in 8:
				var around := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 8.0) * 0.36
				blocks.lump(around + Vector3.UP * 0.08, Vector3(0.24, 0.2, 0.22), Paint.STONES[i % 3], 6)
			for i in 3:
				blocks.tube(Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 3.0) * 0.24 + Vector3.UP * 0.04, 0.46, 0.06, 0.05, Paint.BARK, 6, Basis(Vector3.UP, i * TAU / 3.0) * Basis(Vector3.RIGHT, 0.75))
		"bbq":
			# A brick stand with a black hotplate, and a shelf of planks at the side.
			for x in [-0.32, 0.32]:
				blocks.box(Vector3(x, 0.3, 0.0), Vector3(0.18, 0.6, 0.52), Paint.BRICKS[0 if x < 0.0 else 1])
			blocks.box(Vector3(0.0, 0.18, 0.0), Vector3(0.48, 0.36, 0.46), Paint.BRICKS[2])
			blocks.box(Vector3(0.0, 0.64, 0.0), Vector3(0.86, 0.06, 0.58), Color("3a3533"))
			blocks.box(Vector3(0.0, 0.68, -0.27), Vector3(0.86, 0.06, 0.04), Paint.IRON)
			blocks.box(Vector3(0.0, 0.42, 0.0), Vector3(0.48, 0.04, 0.46), Paint.SLATS)
		"birdbath":
			blocks.tube(Vector3(0.0, 0.0, 0.0), 0.5, 0.08, 0.06, Paint.STONES[1], 6)
			blocks.box(Vector3(0.0, 0.04, 0.0), Vector3(0.3, 0.08, 0.3), Paint.STONES[2])
			blocks.lump(Vector3(0.0, 0.54, 0.0), Vector3(0.48, 0.1, 0.48), Paint.STONES[0], 8)
			blocks.lump(Vector3(0.0, 0.59, 0.0), Vector3(0.36, 0.02, 0.36), Color("7fb0c4"), 8)
		"prep_table":
			blocks.box(Vector3(0.0, 0.86, 0.0), Vector3(1.86, 0.08, 0.72), Paint.STEEL)
			blocks.box(Vector3(0.0, 0.3, 0.0), Vector3(1.76, 0.04, 0.64), Paint.SLATS_SHADE)
			for x in [-0.86, 0.86]:
				for z in [-0.3, 0.3]:
					blocks.box(Vector3(x, 0.42, z), Vector3(0.07, 0.84, 0.07), Paint.IRON)
			blocks.box(Vector3(-0.45, 0.92, 0.04), Vector3(0.6, 0.04, 0.4), Paint.CUT_WOOD)
			blocks.box(Vector3(0.45, 0.96, 0.0), Vector3(0.3, 0.1, 0.3), Paint.CHINA)
		"fridge":
			# A display fridge, open at the front so you can see what's left.
			var white := Color("e8eef0")
			blocks.box(Vector3(0.0, 0.08, 0.0), Vector3(1.8, 0.16, 0.7), Paint.IRON)
			blocks.box(Vector3(0.0, 1.62, 0.0), Vector3(1.8, 0.2, 0.7), white)
			blocks.box(Vector3(0.0, 0.86, 0.31), Vector3(1.8, 1.56, 0.08), white)
			for x in [-0.87, 0.0, 0.87]:
				blocks.box(Vector3(x, 0.86, 0.0), Vector3(0.06 if x == 0.0 else 0.08, 1.56, 0.7), white)
			for y in [0.27, 0.58, 0.89, 1.2]:
				blocks.box(Vector3(0.0, y, 0.0), Vector3(1.74, 0.03, 0.62), Color("a9d3d8"))
			blocks.box(Vector3(0.0, 1.62, -0.36), Vector3(1.5, 0.1, 0.02), Color("5f9fe0"))
		"hotbox":
			# The cabinet under it, with a kick plate and a door.
			blocks.box(Vector3(0.0, 0.04, 0.0), Vector3(0.74, 0.08, 0.54), Paint.IRON)
			blocks.box(Vector3(0.0, 0.34, 0.0), Vector3(0.8, 0.52, 0.6), Paint.STEEL)
			blocks.box(Vector3(0.0, 0.34, -0.302), Vector3(0.66, 0.4, 0.01), Paint.STEEL.darkened(0.08))
			blocks.box(Vector3(0.24, 0.42, -0.31), Vector3(0.03, 0.14, 0.02), Paint.IRON)
			# Steel posts at the corners of the glass, and the lid with its heat strip.
			for x in [-0.38, 0.38]:
				for z in [-0.28, 0.28]:
					blocks.box(Vector3(x, (HOTBOX_FROM + HOTBOX_TO) / 2.0, z), Vector3(0.04, HOTBOX_TO - HOTBOX_FROM, 0.04), Paint.STEEL)
			blocks.box(Vector3(0.0, HOTBOX_TO + 0.04, 0.0), Vector3(0.8, 0.08, 0.6), Paint.STEEL)
			blocks.box(Vector3(0.0, HOTBOX_TO + 0.081, -0.04), Vector3(0.66, 0.01, 0.16), HOT_STRIP)
			blocks.box(Vector3(0.0, HOTBOX_TO + 0.02, -0.301), Vector3(0.7, 0.03, 0.01), HOT_STRIP)
			# Two shelves of four trays.
			for shelf in HOTBOX_SHELVES:
				blocks.box(Vector3(0.0, shelf, 0.0), Vector3(0.74, 0.02, 0.54), Paint.IRON)
				for x: float in HOTBOX_TRAYS:
					blocks.box(Vector3(x, shelf + 0.018, 0.0), Vector3(HOTBOX_TRAY.x, 0.016, HOTBOX_TRAY.z), Paint.STEEL.lightened(0.2))
		"fryer":
			_fryer(blocks)
		"counter":
			blocks.box(Vector3(0.0, 0.5, 0.0), Vector3(0.96, 1.0, 0.56), Paint.TIMBER)
			blocks.box(Vector3(0.0, 1.03, 0.0), Vector3(1.0, 0.06, 0.66), Paint.SLATS)
			blocks.box(Vector3(0.0, 0.5, -0.29), Vector3(0.84, 0.86, 0.02), Paint.TIMBER_SHADE)
			blocks.box(Vector3(0.3, 1.1, 0.12), Vector3(0.14, 0.1, 0.1), Paint.STEEL)
		"help_wanted":
			blocks.box(Vector3(0.0, 0.55, 0.0), Vector3(0.08, 1.1, 0.08), Paint.TIMBER)
			blocks.box(Vector3(0.0, 1.0, -0.06), Vector3(0.6, 0.4, 0.04), Paint.CHINA)
			blocks.box(Vector3(0.0, 1.0, -0.085), Vector3(0.5, 0.3, 0.01), Color("c8402f"))
			for i in 2:
				blocks.box(Vector3(0.0, 1.06 - i * 0.12, -0.092), Vector3(0.38 - i * 0.1, 0.05, 0.01), Paint.CHINA)
		"mailbox":
			# An old cream can on its side on a post, its lid to the road for a door, with a tin pipe under it for the paper.
			var along := Basis(Vector3.RIGHT, -PI / 2.0)
			blocks.box(Vector3(0.0, 0.42, 0.02), Vector3(0.12, 0.84, 0.12), Paint.TIMBER)
			blocks.box(Vector3(0.0, 0.86, 0.02), Vector3(0.2, 0.05, 0.56), Paint.TIMBER_SHADE)
			blocks.tube(Vector3(0.0, 1.09, 0.34), 0.5, 0.21, 0.21, Paint.CHINA, 10, along)
			blocks.tube(Vector3(0.0, 1.09, 0.16), 0.1, 0.22, 0.22, Paint.BLANKET, 10, along)
			blocks.tube(Vector3(0.0, 1.09, -0.16), 0.08, 0.21, 0.15, Paint.CHINA.darkened(0.12), 10, along)
			blocks.tube(Vector3(0.0, 1.09, -0.24), 0.07, 0.18, 0.18, Paint.BLANKET, 10, along)
			blocks.box(Vector3(0.0, 1.09, -0.33), Vector3(0.05, 0.12, 0.05), Paint.IRON)
			blocks.tube(Vector3(0.0, 0.7, 0.24), 0.46, 0.1, 0.1, Paint.STEEL, 8, along)
			blocks.tube(Vector3(0.0, 0.7, -0.2), 0.08, 0.07, 0.07, Paint.CHINA, 8, along)
		"menu_board":
			# An A-frame, chalk on black.
			for z in [-0.12, 0.12]:
				blocks.box(Vector3(0.0, 0.46, z), Vector3(0.62, 0.88, 0.04), Paint.TIMBER, Basis(Vector3.RIGHT, -0.2 if z > 0.0 else 0.2))
			# The two sides lean in to meet at the top, and the board's on the front one.
			blocks.box(BOARD_AT, Vector3(0.5, 0.6, 0.02), BOARD_DARK, Basis(Vector3.RIGHT, BOARD_LEAN))
			for i in 4:
				blocks.box(Vector3(-0.06 + (i % 2) * 0.08, 0.68 - i * 0.12, -0.12 - i * 0.024), Vector3(0.3 - (i % 2) * 0.1, 0.03, 0.01), Paint.CHINA, Basis(Vector3.RIGHT, 0.2))
		"picnic_table":
			blocks.box(Vector3(0.0, 0.72, 0.0), Vector3(1.8, 0.06, 0.8), Paint.SLATS)
			for z in [-0.62, 0.62]:
				blocks.box(Vector3(0.0, 0.3, z), Vector3(1.8, 0.05, 0.28), Paint.SLATS_SHADE)
			for x in [-0.7, 0.7]:
				blocks.box(Vector3(x, 0.36, 0.0), Vector3(0.08, 0.72, 0.6), Paint.TIMBER)
				blocks.box(Vector3(x, 0.24, 0.0), Vector3(0.08, 0.06, 1.5), Paint.TIMBER_SHADE)
		"pond":
			blocks.lump(Vector3(0.0, 0.03, 0.0), Vector3(1.62, 0.04, 1.5), Color("4f86a0"), 10)
			blocks.lump(Vector3(-0.15, 0.04, 0.1), Vector3(1.1, 0.03, 0.9), Color("5f99b2"), 9)
			for i in 12:
				var round_it := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 12.0) * Vector3(0.82, 1.0, 0.76)
				blocks.lump(round_it + Vector3.UP * 0.06, Vector3(0.3, 0.14, 0.26), Paint.STONES[i % 3], 6)
			for i in 6:
				blocks.box(Vector3(0.48 + (i % 3) * 0.07, 0.25 + (i % 2) * 0.08, -0.4 + i * 0.04), Vector3(0.03, 0.5 + (i % 2) * 0.16, 0.03), Paint.STALK)
			blocks.lump(Vector3(-0.3, 0.06, -0.2), Vector3(0.2, 0.02, 0.18), Color("6ea84e"), 7)
		"light_post":
			# As tall as a wall, with an iron band at the top that strings hook onto. See Strings.
			blocks.box(Vector3(0.0, (Strings.POST_HIGH - 0.03) / 2.0, 0.0), Vector3(0.12, Strings.POST_HIGH - 0.03, 0.12), Paint.TIMBER)
			blocks.box(Vector3(0.0, Strings.POST_HIGH - 0.015, 0.0), Vector3(0.14, 0.03, 0.14), Paint.TIMBER_SHADE)
			blocks.box(Vector3(0.0, Strings.HOOK_HIGH, 0.0), Vector3(0.15, 0.03, 0.15), Paint.IRON)
		# Only for the build menu's picture. Hung, they're drawn by StringsLook.
		"string_lights", "christmas_lights":
			for i in 11:
				var x := -1.3 + i * 0.26
				var sag := 1.9 - 0.22 * (1.0 - pow(x / 1.3, 2.0))
				blocks.box(Vector3(x, sag + 0.03, 0.0), Vector3(0.27, 0.015, 0.015), Color("2b2622"))
				if i % 2 == 1 or i == 0:
					var bulb := StringsLook.bulb_color(what, i)
					blocks.lump(Vector3(x, sag - 0.05, 0.0), Vector3.ONE * 0.08, Blocks.lamp(bulb), 5)
		"donation_box":
			# A post with a box on top and a slot, and a hand-painted sign.
			blocks.box(Vector3(0.0, 0.4, 0.0), Vector3(0.12, 0.8, 0.12), Paint.TIMBER)
			blocks.box(Vector3(0.0, 0.9, 0.0), Vector3(0.34, 0.24, 0.28), Paint.SLATS)
			blocks.box(Vector3(0.0, 1.03, 0.0), Vector3(0.18, 0.02, 0.04), Color("3a3533"))
			blocks.box(Vector3(0.0, 0.9, -0.15), Vector3(0.26, 0.14, 0.02), Paint.CHINA)
			blocks.box(Vector3(-0.06, 0.92, -0.165), Vector3(0.1, 0.02, 0.01), Paint.BLANKET)
			blocks.box(Vector3(0.04, 0.88, -0.165), Vector3(0.12, 0.02, 0.01), Paint.BLANKET)
		"bin":
			# A small dark-green wheelie bin: a body, a lid with a lip, a handle bar at the back, and two wheels.
			var green := Color("2f5a3c")
			var lid := Color("3b6e4a")
			blocks.box(Vector3(0.0, 0.42, 0.0), Vector3(0.44, 0.74, 0.4), green)
			blocks.box(Vector3(0.0, 0.82, -0.01), Vector3(0.5, 0.08, 0.46), lid)
			blocks.box(Vector3(0.0, 0.89, 0.2), Vector3(0.4, 0.04, 0.06), lid)
			blocks.box(Vector3(0.0, 0.6, -0.21), Vector3(0.3, 0.05, 0.02), Color("233f2b"))
			for x in [-0.2, 0.2]:
				blocks.box(Vector3(x, 0.07, 0.17), Vector3(0.06, 0.14, 0.14), Paint.IRON)
		"honesty_box":
			# A post with a locked wooden box and a coin slot, and a painted "$" plate.
			blocks.box(Vector3(0.0, 0.4, 0.0), Vector3(0.12, 0.8, 0.12), Paint.TIMBER)
			blocks.box(Vector3(0.0, 0.88, 0.0), Vector3(0.36, 0.26, 0.3), Paint.TIMBER_SHADE)
			blocks.box(Vector3(0.0, 1.02, 0.0), Vector3(0.2, 0.02, 0.04), Color("3a3533"))
			blocks.box(Vector3(0.0, 0.88, -0.16), Vector3(0.2, 0.18, 0.02), Paint.CHINA)
			blocks.box(Vector3(0.0, 0.88, -0.175), Vector3(0.03, 0.14, 0.01), Paint.BLANKET)
			blocks.box(Vector3(0.0, 0.92, -0.175), Vector3(0.1, 0.03, 0.01), Paint.BLANKET)
			blocks.box(Vector3(0.0, 0.84, -0.175), Vector3(0.1, 0.03, 0.01), Paint.BLANKET)
		"lantern":
			blocks.box(Vector3(0.0, 0.9, 0.0), Vector3(0.13, 1.8, 0.13), Paint.TIMBER)
			blocks.box(Vector3(0.0, 1.72, -0.16), Vector3(0.09, 0.09, 0.4), Paint.TIMBER)
			blocks.box(Vector3(0.0, 1.48, -0.3), Vector3(0.22, 0.28, 0.22), Blocks.lamp(Paint.LAMP))
			blocks.box(Vector3(0.0, 1.64, -0.3), Vector3(0.28, 0.06, 0.28), Paint.IRON)
		"hanging_lamp":
			# A glass under a wide limewashed timber shade, on a rope.
			blocks.box(Vector3(0.0, 1.9, 0.0), Vector3(0.16, 0.04, 0.16), Paint.TIMBER_SHADE)
			blocks.box(Vector3(0.0, 1.76, 0.0), Vector3(0.035, 0.26, 0.035), Paint.ROPE)
			blocks.tube(Vector3(0.0, 1.51, 0.0), 0.14, 0.23, 0.07, Paint.CHINA.darkened(0.12), 8)
			blocks.tube(Vector3(0.0, 1.49, 0.0), 0.025, 0.24, 0.24, Paint.SLATS, 8)
			blocks.tube(HANGING_LAMP_AT + Vector3.DOWN * 0.08, 0.17, 0.08, 0.12, Blocks.lamp(Paint.LAMP), 8)
		"wall_lamp":
			# A board on the wall, with a glass hung off its arm.
			# Thick enough to stand out from any wall. Stones come out the furthest.
			blocks.box(Vector3(0.0, 1.38, -0.385), Vector3(0.16, 0.42, 0.07), Paint.TIMBER)
			blocks.box(Vector3(0.0, 1.52, -0.31), Vector3(0.06, 0.06, 0.2), Paint.TIMBER)
			blocks.box(WALL_LAMP_AT + Vector3.UP * 0.15, Vector3(0.23, 0.04, 0.23), Paint.TIMBER_SHADE)
			blocks.box(WALL_LAMP_AT, Vector3(0.17, 0.26, 0.17), Blocks.lamp(Paint.LAMP))
			blocks.box(WALL_LAMP_AT + Vector3.DOWN * 0.145, Vector3(0.2, 0.03, 0.2), Paint.TIMBER_SHADE)
		"candle":
			# In a turned timber dish.
			blocks.tube(Vector3.ZERO, 0.025, 0.07, 0.1, Paint.TIMBER, 8)
			blocks.tube(Vector3(0.0, 0.025, 0.0), 0.02, 0.1, 0.11, Paint.SLATS, 8)
			blocks.tube(Vector3(0.0, 0.03, 0.0), 0.17, 0.045, 0.04, Paint.CHINA, 6)
			blocks.tube(Vector3(0.0, 0.2, 0.0), 0.1, 0.035, 0.008, Blocks.lamp(Paint.LAMP), 6)
		"copper_lamp":
			# A pipe with a swan neck, and a round glass under a wide copper hat.
			blocks.tube(Vector3.ZERO, 0.1, 0.11, 0.08, GoodsLook.COPPER_SHADE, 8)
			blocks.tube(Vector3(0.0, 0.1, 0.0), 1.9, 0.05, 0.05, GoodsLook.COPPER, 8)
			blocks.tube(Vector3(0.0, 0.9, 0.0), 0.07, 0.068, 0.068, GoodsLook.COPPER_SHADE, 8)
			blocks.box(Vector3(0.0, 2.05, -0.08), Vector3(0.08, 0.08, 0.24), GoodsLook.COPPER, Basis(Vector3.RIGHT, 0.7))
			blocks.box(Vector3(0.0, 2.11, -0.25), Vector3(0.08, 0.08, 0.26), GoodsLook.COPPER)
			blocks.tube(COPPER_LAMP_AT + Vector3.UP * 0.3, 0.16, 0.035, 0.035, GoodsLook.COPPER_SHADE, 6)
			blocks.tube(COPPER_LAMP_AT + Vector3.UP * 0.17, 0.15, 0.25, 0.06, GoodsLook.COPPER, 10)
			blocks.tube(COPPER_LAMP_AT + Vector3.UP * 0.15, 0.025, 0.26, 0.26, GoodsLook.COPPER_SHINE, 10)
			blocks.tube(COPPER_LAMP_AT + Vector3.DOWN * 0.15, 0.3, 0.1, 0.15, Blocks.lamp(Paint.LAMP), 8)
			blocks.tube(COPPER_LAMP_AT + Vector3.DOWN * 0.19, 0.05, 0.05, 0.11, GoodsLook.COPPER_SHADE, 8)
		"bench":
			# As high as their knees. See Folks.SEATS.
			blocks.box(Vector3(0.0, 0.24, -0.05), Vector3(1.8, 0.08, 0.44), Paint.SLATS)
			blocks.box(Vector3(0.0, 0.54, 0.2), Vector3(1.8, 0.24, 0.07), Paint.SLATS)
			for x in [-0.76, 0.76]:
				blocks.box(Vector3(x, 0.11, -0.04), Vector3(0.1, 0.22, 0.38), Paint.TIMBER)
				blocks.box(Vector3(x, 0.37, 0.2), Vector3(0.1, 0.56, 0.08), Paint.TIMBER)
		"log_bench":
			# Sawn down the middle, with the flat side up, on two short bits of another.
			var along := Basis(Vector3.BACK, -PI / 2.0)
			blocks.tube(Vector3(-0.9, 0.09, 0.0), 1.8, 0.19, 0.19, Paint.BARK, 8, along)
			blocks.tube(Vector3(-0.915, 0.09, 0.0), 1.83, 0.14, 0.14, Paint.CUT_WOOD, 8, along)
			blocks.box(Vector3(0.0, 0.265, 0.0), Vector3(1.8, 0.05, 0.25), Paint.CUT_WOOD)
			for x in [-0.6, 0.6]:
				blocks.box(Vector3(x, 0.05, 0.0), Vector3(0.16, 0.1, 0.5), Paint.TIMBER_SHADE)
		"stump":
			blocks.tube(Vector3.ZERO, 0.08, 0.29, 0.24, Paint.BARK.darkened(0.15), 8)
			blocks.tube(Vector3(0.0, 0.08, 0.0), 0.18, 0.24, 0.22, Paint.BARK, 8)
			blocks.tube(Vector3(0.0, 0.26, 0.0), 0.015, 0.19, 0.19, Paint.CUT_WOOD, 8)
			blocks.tube(Vector3(0.0, 0.275, 0.0), 0.008, 0.1, 0.1, Paint.BARK.lightened(0.15), 8)
			blocks.tube(Vector3(0.0, 0.283, 0.0), 0.006, 0.06, 0.06, Paint.CUT_WOOD, 8)
		"wireless":
			GoodsLook.radio(blocks, Vector3.ZERO)
		"tank":
			_tank(blocks, joins)
		"garden_tap":
			# A pipe up beside a timber post, with a brass tap over a flat stone.
			blocks.lump(Vector3(0.0, 0.02, -0.08), Vector3(0.4, 0.06, 0.36), Paint.STONES[1], 7)
			blocks.box(Vector3(0.0, 0.38, 0.08), Vector3(0.12, 0.76, 0.1), Paint.TIMBER)
			blocks.box(Vector3(0.0, 0.77, 0.08), Vector3(0.15, 0.04, 0.13), Paint.CUT_WOOD)
			blocks.tube(Vector3(0.0, 0.0, 0.0), 0.62, 0.032, 0.032, Paint.STEEL.darkened(0.2), 6)
			blocks.box(Vector3(0.0, 0.62, -0.06), Vector3(0.07, 0.07, 0.2), BRASS)
			blocks.box(Vector3(0.0, 0.57, -0.15), Vector3(0.065, 0.1, 0.06), BRASS.darkened(0.15))
			blocks.box(Vector3(0.0, 0.69, -0.05), Vector3(0.04, 0.08, 0.04), BRASS.darkened(0.25))
			blocks.box(Vector3(0.0, 0.73, -0.05), Vector3(0.18, 0.035, 0.05), Color("d94a3d"))
		"sink":
			# A timber cupboard with a stone trough let into its top, and a brass tap over it at the back.
			blocks.box(Vector3(0.0, 0.05, 0.02), Vector3(0.8, 0.1, 0.56), Paint.TIMBER_SHADE)
			blocks.box(Vector3(0.0, 0.41, 0.02), Vector3(0.86, 0.62, 0.62), Paint.TIMBER)
			for x in [-0.21, 0.21]:
				blocks.box(Vector3(x, 0.4, -0.3), Vector3(0.36, 0.5, 0.02), Paint.CUT_WOOD)
				blocks.box(Vector3(x * 0.38, 0.5, -0.32), Vector3(0.04, 0.1, 0.03), BRASS.darkened(0.15))
			var stone: Color = Paint.STONES[1]
			blocks.box(Vector3(0.0, 0.74, 0.0), Vector3(0.9, 0.06, 0.7), stone.darkened(0.18))
			blocks.box(Vector3(0.0, 0.79, -0.31), Vector3(0.9, 0.14, 0.08), stone)
			blocks.box(Vector3(0.0, 0.79, 0.26), Vector3(0.9, 0.14, 0.18), stone)
			for x in [-0.4, 0.4]:
				blocks.box(Vector3(x, 0.79, -0.05), Vector3(0.1, 0.14, 0.46), stone)
			blocks.box(Vector3(0.0, 0.78, -0.05), Vector3(0.7, 0.03, 0.44), GoodsLook.WATER)
			# The splash board, and the tap with a red handle, as the garden's has.
			blocks.box(Vector3(0.0, 1.0, 0.33), Vector3(0.9, 0.3, 0.04), Paint.CHINA)
			blocks.box(Vector3(0.0, 0.98, 0.24), Vector3(0.07, 0.24, 0.07), BRASS)
			blocks.box(Vector3(0.0, 1.08, 0.12), Vector3(0.07, 0.07, 0.28), BRASS)
			blocks.box(Vector3(0.0, 1.03, 0.0), Vector3(0.065, 0.1, 0.06), BRASS.darkened(0.15))
			blocks.box(Vector3(0.0, 1.14, 0.22), Vector3(0.18, 0.04, 0.05), Color("d94a3d"))
		"sprinkler":
			# A pipe up from a stone footing, with a brass head that turns and an arm that flicks the water round.
			blocks.lump(Vector3(0.0, 0.05, 0.0), Vector3(0.3, 0.1, 0.28), Paint.STONES[1], 6)
			blocks.tube(Vector3(0.0, 0.06, 0.0), 0.38, 0.032, 0.032, Paint.IRON, 6)
			blocks.tube(Vector3(0.0, 0.43, 0.0), 0.08, 0.065, 0.05, BRASS, 6)
			blocks.box(Vector3(0.06, 0.54, 0.0), Vector3(0.24, 0.035, 0.035), BRASS.darkened(0.25), Basis(Vector3.BACK, 0.3))
			blocks.box(Vector3(0.17, 0.585, 0.0), Vector3(0.05, 0.05, 0.05), Paint.STEEL)
			blocks.box(Vector3(0.0, 0.53, 0.0), Vector3(0.04, 0.06, 0.04), Paint.IRON)
		"wide_sprinkler":
			# Taller than the other, on a round footing, with four long arms that spin and a nozzle turned up on the end of each.
			blocks.lump(Vector3(0.0, 0.05, 0.0), Vector3(0.42, 0.12, 0.4), Paint.STONES[1], 7)
			blocks.tube(Vector3(0.0, 0.08, 0.0), 0.56, 0.045, 0.04, GoodsLook.COPPER, 8)
			blocks.tube(Vector3(0.0, 0.3, 0.0), 0.06, 0.062, 0.062, GoodsLook.COPPER_SHADE, 8)
			blocks.tube(Vector3(0.0, 0.62, 0.0), 0.1, 0.09, 0.07, GoodsLook.COPPER_SHADE, 8)
			blocks.lump(Vector3(0.0, 0.75, 0.0), Vector3.ONE * 0.1, GoodsLook.COPPER_SHINE, 6)
			for i in 4:
				var way := Basis(Vector3.UP, PI / 4.0 + i * PI / 2.0)
				blocks.box(way * Vector3(0.18, 0.67, 0.0), Vector3(0.3, 0.045, 0.045), GoodsLook.COPPER, way)
				blocks.box(way * Vector3(0.33, 0.7, 0.03), Vector3(0.055, 0.1, 0.07), GoodsLook.COPPER_SHINE, way)
		"bell":
			GoodsLook.bell(blocks, Vector3.ZERO)
		"crockery", "tea_towels":
			GoodsLook.kitchen_piece(blocks, what, Vector3.ZERO)
		_ when not ThunderEggs.about(what).is_empty():
			EggLook.put(blocks, what, Vector3.ZERO)
		"planter":
			blocks.box(Vector3(0.0, 0.18, 0.0), Vector3(0.9, 0.36, 0.6), Paint.SLATS_SHADE)
			blocks.box(Vector3(0.0, 0.36, 0.0), Vector3(0.8, 0.04, 0.5), Paint.TIMBER_SHADE)
			for i in 10:
				var foot := Vector3(-0.34 + (i % 5) * 0.17, 0.36, -0.12 + (i / 5) * 0.24)
				blocks.lump(foot + Vector3.UP * 0.07, Vector3(0.2, 0.14, 0.2), Paint.STALK, 5)
				blocks.lump(foot + Vector3.UP * (0.2 + 0.06 * (i % 3)), Vector3.ONE * 0.15, Paint.FLOWERS[i % 4], 5)
	return blocks


# Bearers to keep it off the ground, with posts to hold up what would roll, or low boards round what would spill.
static func _stockpile(blocks: Blocks, item: String) -> void:
	if item == "":
		_blank_stockpile(blocks)
		return
	if item in ["stone", "gravel", "copper_bits", "copper_ore", "iron_ore", "iron_bits", "coal", "charcoal"]:
		for z in [-0.92, 0.92]:
			blocks.box(Vector3(0.0, 0.13, z), Vector3(2.94, 0.26, 0.1), Paint.TIMBER)
		for x in [-1.42, 1.42]:
			blocks.box(Vector3(x, 0.13, 0.0), Vector3(0.1, 0.26, 1.76), Paint.TIMBER_SHADE)
		return
	for x in [-1.1, 0.0, 1.1]:
		blocks.box(Vector3(x, 0.05, 0.0), Vector3(0.16, 0.1, 1.8), Paint.TIMBER_SHADE)
	for z in [-0.7, 0.7]:
		blocks.box(Vector3(0.0, 0.05, z), Vector3(2.8, 0.08, 0.14), Paint.TIMBER)
	# Posts at the ends, as high as a full one, for what would roll.
	if item in ["wood", "sticks"]:
		var high := 1.7 if item == "wood" else 1.2
		for x in [-1.44, 1.44]:
			for z in [-0.6, 0.6]:
				blocks.box(Vector3(x, high / 2.0, z), Vector3(0.1, high, 0.1), Paint.TIMBER)


const PEGS_HIGH := 0.5


# One that's for nothing yet: a bare patch pegged out with rope.
static func _blank_stockpile(blocks: Blocks) -> void:
	blocks.box(Vector3(0.0, 0.015, 0.0), Vector3(2.8, 0.03, 1.8), PEGGED_GROUND)
	for x in [-1.4, 1.4]:
		for z in [-0.9, 0.9]:
			blocks.box(Vector3(x, PEGS_HIGH / 2.0, z), Vector3(0.1, PEGS_HIGH, 0.1), Paint.TIMBER)
	for z in [-0.9, 0.9]:
		blocks.box(Vector3(0.0, 0.4, z), Vector3(2.8, 0.045, 0.045), Paint.ROPE)
	for x in [-1.4, 1.4]:
		blocks.box(Vector3(x, 0.4, 0.0), Vector3(0.045, 0.045, 1.8), Paint.ROPE)


# The stop's water tank, in each of its sizes (Water.TANKS), all on the same tiles. Each has a level strip up the front, which
# tank_level draws the water in as it changes: from and to are how high that runs, and z how far out from the middle.
const TANK_STRIPS := [
	{"from": 0.36, "to": 1.24, "z": -0.875},
	{"from": 0.34, "to": 1.7, "z": -0.855},
	{"from": 0.22, "to": 2.02, "z": -0.965},
	{"from": 2.42, "to": 3.64, "z": -0.845},
]
# The pipe it spills from once it's full, round to one side of the strip: how high up it is, and how far out the wall is there.
const TANK_OVERFLOWS := [{"high": 1.2, "out": 0.85}, {"high": 1.66, "out": 0.85}, {"high": 1.96, "out": 0.95}, {"high": 3.58, "out": 0.82}]
const OVERFLOW_WAY := Vector3(-0.7071, 0.0, -0.7071)
const OVERFLOW_LONG := 0.2
const TANK_SIDES := 14
const LEVEL_WATER := Color("5f9fe0")
const BRASS := Color("c9a24a")
const CONCRETE := Color("a9a59b")
# Timber that's been out in the sun for years.
const WEATHERED := Color("8d8378")


static func _tank(blocks: Blocks, size: int) -> void:
	match size:
		1:
			_corrugated_tank(blocks)
		2:
			_concrete_tank(blocks)
		3:
			_steel_tower(blocks)
		_:
			_timber_tank(blocks)
	var spills: Dictionary = TANK_OVERFLOWS[size]
	blocks.box(OVERFLOW_WAY * (spills.out + OVERFLOW_LONG / 2.0 - 0.03) + Vector3.UP * spills.high, Vector3(0.13, 0.13, OVERFLOW_LONG + 0.06), Paint.IRON, Basis.looking_at(OVERFLOW_WAY))
	# A dark slot with a pale frame, empty until there's water in it.
	var strip: Dictionary = TANK_STRIPS[size]
	var middle: float = (strip.from + strip.to) / 2.0
	blocks.box(Vector3(0.0, middle, strip.z + 0.015), Vector3(0.21, strip.to - strip.from + 0.06, 0.03), Paint.CHINA)
	blocks.box(Vector3(0.0, middle, strip.z), Vector3(0.15, strip.to - strip.from, 0.03), Color("3a3533"))


# Old staves held in by iron hoops, some gone darker than the rest, on a stand of bearers.
static func _timber_tank(blocks: Blocks) -> void:
	for z in [-0.6, 0.0, 0.6]:
		blocks.box(Vector3(0.0, 0.08, z), Vector3(1.7, 0.16, 0.22), Paint.TIMBER_SHADE)
	for i in 5:
		blocks.box(Vector3(-0.76 + i * 0.38, 0.2, 0.0), Vector3(0.34, 0.08, 1.8), Paint.SLATS if i % 2 == 0 else Paint.SLATS_SHADE)
	blocks.tube(Vector3(0.0, 0.24, 0.0), 1.04, 0.8, 0.8, Paint.TIMBER_SHADE, TANK_SIDES)
	var staves := 22
	for i in staves:
		var way := Basis(Vector3.UP, TAU * i / staves)
		var stave := ([Paint.TIMBER, Paint.SLATS_SHADE, Paint.TIMBER.darkened(0.12), Paint.SLATS_SHADE.darkened(0.1)][(i * 7) % 4] as Color).lerp(WEATHERED, 0.45)
		blocks.box(way * Vector3(0.0, 0.79, -0.83), Vector3(0.225, 1.1 + 0.03 * ((i * 5) % 3), 0.06), stave, way)
	for high in [0.38, 0.78, 1.18]:
		blocks.tube(Vector3(0.0, high, 0.0), 0.05, 0.875, 0.875, Paint.IRON, TANK_SIDES)
	# Boards over the top, with a hatch the rain goes in by.
	for i in 5:
		var x := -0.66 + i * 0.33
		blocks.box(Vector3(x, 1.37, 0.0), Vector3(0.3, 0.05, sqrt(0.81 - x * x) * 1.9), (Paint.SLATS if i % 2 == 0 else Paint.SLATS_SHADE).lerp(WEATHERED, 0.45))
	blocks.box(Vector3(0.2, 1.42, 0.24), Vector3(0.42, 0.06, 0.42), Paint.TIMBER)
	blocks.box(Vector3(0.2, 1.46, 0.24), Vector3(0.06, 0.04, 0.2), Paint.IRON)
	_tank_tap(blocks, 0.36, -0.86)


# Round and ridged, light and dark all the way up, on a low stand of bricks and boards.
static func _corrugated_tank(blocks: Blocks) -> void:
	var from := 0.24
	var high := 1.6
	var rings := 22
	for x in [-0.62, 0.62]:
		for z in [-0.62, 0.62]:
			blocks.box(Vector3(x, 0.08, z), Vector3(0.3, 0.16, 0.3), Paint.BRICKS[(1 if x < 0.0 else 0) + (1 if z < 0.0 else 0)])
	for i in 5:
		blocks.box(Vector3(0.0, 0.2, -0.76 + i * 0.38), Vector3(1.9, 0.08, 0.34), Paint.SLATS if i % 2 == 0 else Paint.SLATS_SHADE)
	var each := high / rings
	for i in rings:
		var radius := 0.85 + (0.0 if i % 2 == 0 else 0.015)
		blocks.tube(Vector3(0.0, from + i * each, 0.0), each, radius, radius, Paint.STEEL if i % 2 == 0 else Paint.STEEL.darkened(0.14), TANK_SIDES)
	_tank_lid(blocks, from + high, 0.88)
	_tank_tap(blocks, 0.36, -0.8)


# A low cone, and the strainer where the rain goes in.
static func _tank_lid(blocks: Blocks, at: float, radius: float) -> void:
	blocks.tube(Vector3(0.0, at, 0.0), 0.2, radius, 0.16, Paint.STEEL.darkened(0.1), TANK_SIDES)
	blocks.tube(Vector3(0.0, at + 0.2, 0.0), 0.06, 0.18, 0.18, Paint.IRON, 8)
	blocks.tube(Vector3(0.0, at + 0.26, 0.0), 0.01, 0.14, 0.14, Paint.STEEL.darkened(0.35), 8)


# Poured in rings, with a seam between each and the next, and rungs up the side to a hatch.
static func _concrete_tank(blocks: Blocks) -> void:
	for i in 4:
		blocks.tube(Vector3(0.0, i * 0.53, 0.0), 0.5, 0.95, 0.95, CONCRETE if i % 2 == 0 else CONCRETE.darkened(0.06), 16)
		blocks.tube(Vector3(0.0, i * 0.53 + 0.5, 0.0), 0.03, 0.92, 0.92, CONCRETE.darkened(0.3), 16)
	blocks.tube(Vector3(0.0, 2.12, 0.0), 0.1, 0.98, 0.98, CONCRETE.lightened(0.1), 16)
	blocks.tube(Vector3(0.0, 2.22, 0.0), 0.03, 0.9, 0.86, CONCRETE.darkened(0.08), 16)
	blocks.tube(Vector3(0.3, 2.25, 0.2), 0.08, 0.24, 0.24, Paint.IRON, 8)
	for i in 7:
		blocks.box(Vector3(-0.98, 0.35 + i * 0.28, 0.0), Vector3(0.06, 0.04, 0.3), Paint.IRON)
	_tank_tap(blocks, 0.36, -0.9)


# Up on four braced legs, with a pipe down the middle of them.
static func _steel_tower(blocks: Blocks) -> void:
	var up := 2.2
	for x in [-0.72, 0.72]:
		for z in [-0.72, 0.72]:
			blocks.box(Vector3(x, 0.05, z), Vector3(0.26, 0.1, 0.26), CONCRETE)
			blocks.box(Vector3(x, up / 2.0, z), Vector3(0.1, up, 0.1), Paint.IRON)
	for side in 4:
		var way := Basis(Vector3.UP, side * PI / 2.0)
		blocks.box(way * Vector3(0.0, 1.1, -0.72), Vector3(1.44, 0.06, 0.06), Paint.IRON, way)
		for part: Array in [[0.58, 1.0], [1.62, -1.0]]:
			blocks.box(way * Vector3(0.0, part[0], -0.72), Vector3(1.7, 0.045, 0.045), Paint.STEEL.darkened(0.3), way * Basis(Vector3.BACK, 0.6 * part[1]))
	blocks.tube(Vector3.ZERO, up, 0.07, 0.07, Paint.STEEL.darkened(0.2), 8)
	blocks.box(Vector3(0.0, up, 0.0), Vector3(1.72, 0.1, 1.72), Paint.STEEL.darkened(0.35))
	for i in 5:
		blocks.tube(Vector3(0.0, up + 0.05 + i * 0.3, 0.0), 0.28, 0.83, 0.83, Paint.STEEL if i % 2 == 0 else Paint.STEEL.darkened(0.08), TANK_SIDES)
		blocks.tube(Vector3(0.0, up + 0.33 + i * 0.3, 0.0), 0.02, 0.81, 0.81, Paint.STEEL.darkened(0.35), TANK_SIDES)
	_tank_lid(blocks, up + 1.55, 0.86)
	# A ladder up one side.
	for z in [-0.14, 0.14]:
		blocks.box(Vector3(0.86, 1.85, z), Vector3(0.04, 3.7, 0.04), Paint.IRON)
	for i in 12:
		blocks.box(Vector3(0.86, 0.25 + i * 0.3, 0.0), Vector3(0.03, 0.03, 0.28), Paint.IRON)
	_tank_tap(blocks, 0.5, -0.78)


# Low on the front, to one side, with a brass handle.
static func _tank_tap(blocks: Blocks, high: float, z: float) -> void:
	blocks.box(Vector3(0.42, high, z), Vector3(0.06, 0.06, 0.16), Paint.IRON)
	blocks.box(Vector3(0.42, high - 0.04, z - 0.07), Vector3(0.06, 0.1, 0.05), Paint.IRON)
	blocks.box(Vector3(0.42, high + 0.05, z - 0.04), Vector3(0.12, 0.03, 0.03), BRASS)


# The water up the level strip of a tank this size, as high as it's full, or null when it's dry.
static func tank_level(water: int, size: int) -> Mesh:
	var full: int = Water.TANKS[size].holds
	var high := roundf(clampf(float(water) / full, 0.0, 1.0) * 100.0) / 100.0
	if water <= 0:
		return null
	# A little always shows while there's any.
	high = maxf(high, 0.03)
	return Blocks.keep("tank %d level %d" % [size, roundi(high * 100.0)], func():
		var blocks := Blocks.new()
		var strip: Dictionary = TANK_STRIPS[size]
		var up: float = (strip.to - strip.from) * high
		blocks.box(Vector3(0.0, strip.from + up / 2.0, strip.z - 0.006), Vector3(0.12, up, 0.03), LEVEL_WATER)
		blocks.box(Vector3(0.0, strip.from + up - 0.015, strip.z - 0.01), Vector3(0.12, 0.03, 0.03), LEVEL_WATER.lightened(0.35))
		return blocks.mesh())


# What spills from a full one in the rain.
static func tank_spill(size: int) -> Mesh:
	return Blocks.keep("tank %d spill" % size, func():
		var water := Gutters.RainMesh.new()
		var spills: Dictionary = TANK_OVERFLOWS[size]
		Gutters.pour(water, OVERFLOW_WAY * (spills.out + OVERFLOW_LONG - 0.02) + Vector3.UP * (spills.high - 0.02), OVERFLOW_WAY, OVERFLOW_WAY.rotated(Vector3.UP, PI / 2.0))
		return water.mesh())


static func _crate(blocks: Blocks) -> void:
	blocks.box(Vector3(0.0, 0.05, 0.0), Vector3(0.84, 0.08, 0.84), Paint.SLATS_SHADE)
	for y in 2:
		for side in [-0.43, 0.43]:
			blocks.box(Vector3(0.0, 0.18 + y * 0.24, side), Vector3(0.92, 0.19, 0.05), Paint.SLATS)
			blocks.box(Vector3(side, 0.18 + y * 0.24, 0.0), Vector3(0.05, 0.19, 0.84), Paint.SLATS_SHADE)
	for x in [-0.42, 0.42]:
		for z in [-0.42, 0.42]:
			blocks.box(Vector3(x, 0.28, z), Vector3(0.1, 0.56, 0.1), Paint.TIMBER)


# On its own it runs along the x axis. part is given the middle and the size of each piece, flat on the ground.
static func _join(joins: int, part: Callable, thick: float) -> void:
	var sides := joins if joins != 0 else 5
	for side: Vector2i in JOINS:
		if sides & JOINS[side]:
			var along := Vector3(side.x, 0.0, side.y)
			part.call(along * 0.25, along.abs() * 0.5 + Vector3(thick, 0.0, thick) * (Vector3.ONE - along.abs()))
