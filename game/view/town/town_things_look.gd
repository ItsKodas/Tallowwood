class_name TownThingsLook
extends RefCounted

# What comes home from Tallowwood, as shapes: Lorna's neon and painted boards, Bert's one-off finds and his ordinary pieces,
# Ray's, Col's and Dot's own things, and the shops' own plain timber displays. Their phone stock stands on their displays as
# itself. The same shapes stand at the stop and in town. As every build, the middle of its cells is 0, 0 and its front faces
# -z before it's turned. What lights up has a second shape, its lit part (lit_mesh), that
# shines by itself and is only shown while TownStock.is_lit says it's lit. See Builds.

# Lorna's neon: tubes in pink or blue on a dark backing, on a low base, no wider or taller than these.
const PINK := Color("ff5fa8")
const BLUE := Color("5ec8ff")
# The same glass with no light in it: its own colour, a little dark, so a sign still shows what it is by day. A sign's front is
# out of the sun more often than not, and any darker reads black.
const OFF := {PINK: Color("d9518f"), BLUE: Color("50aad9")}
const BACKING := Color("524a62")
const BACKING_EDGE := Color("6f6a78")
# No wider than its foot in Things.BUILDS, with the backing's edge, so two side by side on a table never stand in each other.
const NEON_WIDE := 0.86
const NEON_HIGH := 0.56
const NEON_MARGIN := 0.045
const NEON_BASE := 0.05
const TUBE := 0.034
# Lit, a tube's a little fatter, so it covers the glass.
const TUBE_LIT := 0.04
# Each sign's tubes: [color, points], the points along each tube as seen from the front, x to the right and y down, in any
# units. They're fitted to the backing.
const NEON := {
	"neon_open": [
		[BLUE, [Vector2(-0.6, -1.2), Vector2(15.6, -1.2), Vector2(16.8, 0.0), Vector2(16.8, 5.0), Vector2(15.6, 6.2), Vector2(-0.6, 6.2),
			Vector2(-1.8, 5.0), Vector2(-1.8, 0.0), Vector2(-0.6, -1.2)]],
		[PINK, [Vector2(0.7, 0.0), Vector2(2.3, 0.0), Vector2(3.0, 0.8), Vector2(3.0, 4.2), Vector2(2.3, 5.0), Vector2(0.7, 5.0), Vector2(0.0, 4.2),
			Vector2(0.0, 0.8), Vector2(0.7, 0.0)]],
		[PINK, [Vector2(4.2, 5.0), Vector2(4.2, 0.0), Vector2(6.4, 0.0), Vector2(7.1, 0.7), Vector2(7.1, 1.9), Vector2(6.4, 2.6), Vector2(4.2, 2.6)]],
		[PINK, [Vector2(11.0, 0.0), Vector2(8.4, 0.0), Vector2(8.4, 5.0), Vector2(11.0, 5.0)]],
		[PINK, [Vector2(8.4, 2.5), Vector2(10.4, 2.5)]],
		[PINK, [Vector2(12.2, 5.0), Vector2(12.2, 0.0), Vector2(15.0, 5.0), Vector2(15.0, 0.0)]],
	],
	# A sickle-shaped gum leaf, hanging, with its midrib and a pink stalk.
	"neon_leaf": [
		[BLUE, [Vector2(2.0, 6.4), Vector2(3.2, 4.4), Vector2(5.2, 2.8), Vector2(8.0, 1.5), Vector2(11.6, 0.6), Vector2(9.6, 2.9),
			Vector2(7.0, 4.7), Vector2(4.4, 6.0), Vector2(2.0, 6.4)]],
		[BLUE, [Vector2(2.0, 6.4), Vector2(5.0, 4.4), Vector2(8.0, 2.5), Vector2(10.6, 1.1)]],
		[PINK, [Vector2(2.0, 6.4), Vector2(0.4, 7.6)]],
	],
	# A kookaburra side on, beak to the left, sitting on a branch: one tube round its big head, long beak, round body and short
	# tail, a dash for its eye, and the branch. Few strokes, far apart, so it reads small.
	"neon_kookaburra": [
		[BLUE, [Vector2(0.0, 3.0), Vector2(4.0, 1.6), Vector2(5.0, 0.4), Vector2(7.2, 0.2), Vector2(8.6, 1.4), Vector2(8.8, 3.0),
			Vector2(12.0, 5.2), Vector2(15.0, 6.2), Vector2(14.4, 7.4), Vector2(11.0, 7.0), Vector2(9.4, 8.2), Vector2(6.6, 8.2),
			Vector2(5.0, 6.4), Vector2(4.6, 4.4), Vector2(3.8, 3.6), Vector2(0.0, 3.0)]],
		[PINK, [Vector2(5.8, 2.4), Vector2(7.0, 2.4)]],
		[PINK, [Vector2(0.8, 9.6), Vector2(16.0, 9.6)]],
	],
	# A five-pointed star, with a twinkle off two of its points.
	"neon_star": [
		[PINK, [Vector2(5.0, 0.3), Vector2(6.18, 3.68), Vector2(9.76, 3.75), Vector2(6.9, 5.92), Vector2(7.94, 9.35), Vector2(5.0, 7.3),
			Vector2(2.06, 9.35), Vector2(3.1, 5.92), Vector2(0.24, 3.75), Vector2(3.82, 3.68), Vector2(5.0, 0.3)]],
		[BLUE, [Vector2(11.0, 0.2), Vector2(11.0, 2.2)]],
		[BLUE, [Vector2(10.0, 1.2), Vector2(12.0, 1.2)]],
		[BLUE, [Vector2(-1.4, 8.4), Vector2(-1.4, 9.8)]],
		[BLUE, [Vector2(-2.1, 9.1), Vector2(-0.7, 9.1)]],
	],
	# A road arrow, with the line down the middle of the road under it.
	"neon_arrow": [
		[BLUE, [Vector2(0.0, 2.8), Vector2(6.8, 2.8), Vector2(6.8, 0.6), Vector2(11.6, 4.4), Vector2(6.8, 8.2), Vector2(6.8, 6.0),
			Vector2(0.0, 6.0), Vector2(0.0, 2.8)]],
		[PINK, [Vector2(0.0, 9.8), Vector2(2.0, 9.8)]],
		[PINK, [Vector2(3.4, 9.8), Vector2(5.4, 9.8)]],
		[PINK, [Vector2(6.8, 9.8), Vector2(8.8, 9.8)]],
		[PINK, [Vector2(10.2, 9.8), Vector2(11.6, 9.8)]],
	],
}

# Lorna's boards: painted timber on two legs, the words in the game's letters. lines are the words, a line to each.
const BOARDS := {
	"board_welcome": {"lines": ["WELCOME"], "board": Color("f0e4c4"), "words": Color("2f6b45"), "edge": Color("2f6b45")},
	"board_drive_safe": {"lines": ["DRIVE", "SAFE"], "board": Color("b8452f"), "words": Color("f4ecd8"), "edge": Color("f4ecd8")},
	"board_roos": {"lines": ["MIND THE", "ROOS"], "board": Color("dba040"), "words": Color("3b2a20"), "edge": Color("3b2a20")},
}
const BOARD := Vector2(1.92, 0.9)
const BOARD_LOW := 0.48
const BOARD_LEGS := 0.8
# How far in from a board's edge its painted line is.
const BOARD_LINE_IN := 0.045
# The words on a board, the mile post and the enamel sign are this tall a dot (the mile post's miles bigger): the letters are
# all one height, and big enough to read from the closest the camera comes. Smaller, and a one-dot stroke drops out of the
# picture.
const BOARD_DOT := 0.042
# And as much as this much wider than tall, where there's room: seen from the side, a sign is narrower than it is, and the
# upright strokes go first.
const WORDS_WIDE := 1.3
# From a sign's edge to its words, either side.
const WORDS_IN := 0.1
# The rows of dots between two lines of words.
const LINE_GAP := 2

# How high the top of each seat is, as Rest.SITS has it.
const SEAT_TOPS := {"find_bus_bench": 0.28, "find_tractor_seat": 0.3, "camp_chair": 0.32}

# The lamps' light: where it comes from, as the lantern's does, and how far it goes. A small lamp lights less than a lantern.
const LAMP_LIGHT := Color(5.0, 2.4, 0.8) * 0.5
const LAMP_REACH := 3.0
# Neon throws a little of its own color on what's near it.
const NEON_LIGHT := {PINK: Color(2.6, 0.8, 1.7), BLUE: Color(0.8, 1.7, 2.8)}
const NEON_REACH := 2.2
const FLAME := Color("fff1b8")
const LAMP_GLASS := Color("ffd27a")

# Bert's finds.
const ENAMEL := Color("2f4f86")
const ENAMEL_WORDS := Color("f4ecd8")
# The enamel sign's plate, with its rim.
const ENAMEL_PLATE := Vector2(1.76, 0.5)
const BOWSER_RED := Color("c8442f")
const HOSE := Color("2e2a2c")
const CONCRETE := Color("b9b2a6")
# The mile post's stone: wide, high and deep, and its words.
const MILE := Vector3(1.96, 1.12, 0.24)
# Where to, and how far, the miles in bigger figures, as a mile post has them.
const MILE_TO := "BRISBANE"
const MILE_MILES := "38"
const MILES_BIGGER := 2.0
const MILE_POST := Color("ece6d8")
const MILE_INK := Color("2a2438")
const BENCH_GREEN := Color("7aa96a")
const BENCH_IRON := Color("41604a")
const DRUM_BLUE := Color("4f86c6")
const SOIL := Color("6b4a33")
const TRACTOR_RED := Color("c4432b")
const CAN := Color("c6ccc6")
const MAP_PAPER := Color("efe2bf")
const MAP_SEA := Color("8fc1d6")
const MAP_ROAD := Color("c8402f")
const MAP_BUSH := Color("9cbf78")
const FRAME := Color("5c3524")
const CLOCK_RIM := Color("b23a34")
const COOLER := Color("56a072")
const CRATE := Color("3b6fb6")
const JUG := Color("f2eee4")
const TIN := Color("b7b9ae")
const RUST := Color("8a4a2c")
const KERO_GLASS := Color("5f9a7a")
const CHIMNEY := Color("dbe8e2")
const RAIL_LAMP := Color("7a2a2a")
# Ray's valve radio: a cathedral-top case in honey timber, no bigger than VALVE_SIZE, with darker edging, a cloth grille in
# its arch and an amber dial. VALVE_DIAL is the middle of the dial's window, where its light goes. VALVE_ARCH is the arch's
# rings, [up from the shoulder, half as wide], and VALVE_CLOTH_EDGE the cloth's edge, [up from the ground, half as wide].
const VALVE_SIZE := Vector3(0.46, 0.56, 0.26)
const VALVE_DIAL := Vector3(0.0, 0.2, -0.135)
const VALVE_WOOD := Color("b07a45")
const VALVE_EDGE := Color("6e4526")
const VALVE_CLOTH := Color("d8c39a")
const VALVE_AMBER := Color("e8c05a")
const VALVE_ARCH := [Vector2(0.0, 0.22), Vector2(0.065, 0.21), Vector2(0.12, 0.18), Vector2(0.165, 0.135), Vector2(0.195, 0.085), Vector2(0.215, 0.035)]
const VALVE_CLOTH_EDGE := [Vector2(0.355, 0.118), Vector2(0.41, 0.108), Vector2(0.465, 0.09), Vector2(0.505, 0.062), Vector2(0.527, 0.033), Vector2(0.537, 0.0)]
# The top of its case, where the arch starts, and how deep the case is.
const VALVE_SHOULDER := 0.345
const VALVE_DEEP := 0.23
const NEEDLE := Color("2a2438")
# Col's.
const CANVAS_GREEN := Color("5f7f4a")
const CANVAS := Color("d8c9a0")
const STRIPE := Color("b8452f")
const ROPE := Color("c8b88a")
const BUNTING := [Color("d94a3d"), Color("ffd45c"), Color("5f9fe0"), Color("4fa75a"), Color("fff3d6")]
const BUNTING_HIGH := 1.5
const BUNTING_SAG := 0.15
# How far its poles stand either side of its middle.
const BUNTING_END := 0.95
const BUNTING_LINE := Color("2a2438")
const PENNANTS := 9
# A pennant's half width and how far it hangs, and how thick its line is, for each unit from one to the next.
const PENNANT := Vector2(0.36, 0.2 * PENNANTS / (BUNTING_END * 2.0))
const PENNANT_LINE := 0.012 * PENNANTS / (BUNTING_END * 2.0)
const AWNING_FRONT := 1.9
const AWNING_BACK := 1.6
# Dot's.
const POT_GLAZE := Color("3f7f8c")
const FRONDS := [Color("5f9a4a"), Color("4f8a3e")]
const LEAF := Color("4f8a3e")
const TRUNK := Color("9a958c")
const PETAL := Color("fff3d6")
const PETAL_MIDDLE := Color("ffd45c")
# Bert's finds that came after: the phone box's red, the bike's wicker, the oil tins, the water bag wet and dry, the
# thermos's green and the school bell's brass.
const PHONE_RED := Color("b8352c")
const WICKER := Color("c9a46a")
const SADDLE := Color("7a4a2c")
const OIL_TINS := [Color("e8c84a"), Color("4f8a3e"), BOWSER_RED]
const WATER_BAG := Color("c8b48a")
const WET := Color("a8946a")
const CORK := Color("b5875a")
const THERMOS := Color("2f6b45")
const BELL_BRASS := Color("c99a3a")
# And the ten after those: the roo sign's yellow and its roo, in rows of dots as the words are, the pump's green, the traffic
# light's housing and its glass, which never lights, the crossing sign's boards and their edge, the fruit crate's label, the
# suitcase's leather and straps, and the typewriter's black.
const ROO_YELLOW := Color("e8b830")
const ROO := [
	".......#....",
	".......##...",
	".......###..",
	".....###....",
	"...######...",
	"..#####.#...",
	".#####......",
	"##..##......",
	".....###....",
]
const ROO_DOT := 0.035
# How far over the truck knocked its board.
const ROO_TILT := 6.0
const PUMP_GREEN := Color("3f6b4a")
const SIGNAL := Color("2e2a2c")
const SIGNAL_GLASS := [Color("8a3a32"), Color("a8862e"), Color("3f7a4a")]
const CROSSING_WHITE := Color("f4ecd8")
const CROSSING_RED := Color("c8402f")
const FRUIT_LABEL := Color("e0a040")
const SUITCASE := Color("7a4a2e")
const SUITCASE_STRAP := Color("d8c39a")
const TOY_RED := Color("c8402f")
const TYPEWRITER := Color("2a2830")
# Bert's later ordinary pieces: the teapot, the cordial bottle's glass, and the picture frame's gilt and its bare back.
const TEAPOT := Color("6e4526")
const CORDIAL_GLASS := Color("4f8a5a")
const GILT := Color("c99a3a")
const FRAME_BACK := Color("5c3524")
# The hubcap leans back this far on its block, and the picture frame on its strut.
const HUBCAP_LEAN := 15.0
const FRAME_LEAN := 8.0
# The wagon wheel leans back this far against its stake.
const WHEEL_LEAN := 10.0
# Col's packs on a display, upright: [size, canvas].
const PACKS := {"day_pack": [Vector3(0.34, 0.42, 0.2), Color("4f7fa0")], "hiking_pack": [Vector3(0.4, 0.62, 0.26), Color("b8452f")]}
const PACK_STRAP := Color("3a3533")
const MAT := Color("e0c060")
# Bert's moulds lean back on a display, so what they're of shows from the front.
const MOULD_LEAN := 0.8
# Dot's seeds as they stand on a display: the piles a storage shelf shows, half a stack in this much room.
const SEED_ROOM := AABB(Vector3(-0.8, 0.0, -0.35), Vector3(1.6, 0.3, 0.7))

# The shops' displays are plain timber: a table with its top this high, a two-shelf stand with its top shelf this high, and
# a low plinth on the floor, where what's on show goes.
# A Christmas tree's width and height, and how wide a wreath is and how long a bit of tinsel.
const TREE := Vector2(1.3, 1.92)
const WREATH := 0.46
const TINSEL := 0.94
const TOPS := {"town_table": 0.75, "town_shelf": 0.95, "town_floor": 0.18}


# The thing as it's set down, at its feet, front to -z: its shape, and its lit part named Lit, hidden, if it has one.
static func make(item: String) -> Node3D:
	var out := Node3D.new()
	out.name = item
	var shape := MeshInstance3D.new()
	shape.name = "Shape"
	shape.mesh = mesh(item)
	out.add_child(shape)
	var lit := lit_part(item)
	if lit != null:
		out.add_child(lit)
	return out


# Its lit part, named Lit and hidden, or null for what never lights.
static func lit_part(what: String) -> MeshInstance3D:
	var lit := lit_mesh(what)
	if lit == null:
		return null
	var out := MeshInstance3D.new()
	out.name = "Lit"
	out.mesh = lit
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.visible = false
	return out


static func mesh(what: String) -> Mesh:
	return Blocks.keep("town %s" % what, func(): return _parts(what)[0].mesh())


# What goes on a wall, up where it hangs and with its back to the wall. In mesh it stands on its foot, as it does on a display.
static func hung_mesh(what: String) -> Mesh:
	return Blocks.keep("town hung %s" % what, func():
		var blocks := Blocks.new()
		var at: Vector3 = BuildLook.HUNG_BY[what]
		if what == "wreath":
			ChristmasLook.wreath(blocks, at, WREATH)
		else:
			ChristmasLook.tinsel(blocks, at, TINSEL)
		return blocks.mesh())


# What shines by itself while it's lit, or null for what never lights. Bunting counts as lit by day, but it's only flags.
static func lit_mesh(what: String) -> Mesh:
	if not Things.BUILDS.get(what, {}).get("lit", "") in [TownStock.LIT_OPEN, TownStock.LIT_NIGHT]:
		return null
	return Blocks.keep("town lit %s" % what, func(): return _parts(what)[1].mesh(Blocks.bright()))


# The light it throws while it's lit, as Builds.lights() has them but where it is before it stands anywhere, with its halo:
# {at, reach, color, halo, halo_size}. {} for what never lights.
static func light_of(what: String) -> Dictionary:
	if NEON.has(what):
		var color: Color = NEON[what][0][0] if what != "neon_open" else PINK
		# The halo's low on the sign, spilling onto what it stands on, so it's seen round the sign without washing out its
		# tubes. OPEN's is softer, or it washes out its letters.
		return {"at": Vector3(0.0, NEON_BASE + 0.04, -0.25), "reach": NEON_REACH, "color": NEON_LIGHT[color],
			"halo": color * (0.16 if what == "neon_open" else 0.3), "halo_size": 1.1}
	match what:
		"christmas_tree":
			return {"at": Vector3(0.0, 0.8, 0.0), "reach": 3.4, "color": ChristmasLook.TREE_LIGHT, "halo": Builds.HALO, "halo_size": 2.0}
		"find_kero_lamp":
			return {"at": Vector3(0.0, 0.34, 0.0), "reach": LAMP_REACH, "color": LAMP_LIGHT, "halo": Builds.HALO, "halo_size": 1.2}
		"find_rail_lamp":
			return {"at": Vector3(0.0, 0.13, -0.16), "reach": LAMP_REACH, "color": LAMP_LIGHT, "halo": Builds.HALO, "halo_size": 1.2}
	return {}


# How big a dot of the words on a board, the mile post or the enamel sign is: x across and y up. ZERO for anything else.
static func word_dot(what: String) -> Vector2:
	if BOARDS.has(what):
		return _dot_for(BOARDS[what].lines, BOARD.x)
	match what:
		"find_mile_post":
			return _dot_for([MILE_TO], MILE.x)
		"find_enamel_sign":
			return _dot_for(["SERVICE"], ENAMEL_PLATE.x - 0.06)
	return Vector2.ZERO


# BOARD_DOT tall, and as wide as the widest line has room for, up to WORDS_WIDE times that.
static func _dot_for(lines: Array, wide: float) -> Vector2:
	var widest := 0
	for line: String in lines:
		widest = maxi(widest, (PixelFont.rows_of(line)[0] as String).length())
	return Vector2(minf(BOARD_DOT * WORDS_WIDE, (wide - WORDS_IN * 2.0) / widest), BOARD_DOT)


# [shape, lit part].
static func _parts(what: String) -> Array:
	var body := Blocks.new()
	var lit := Blocks.new()
	if NEON.has(what):
		_neon(body, lit, NEON[what])
	elif BOARDS.has(what):
		_board(body, BOARDS[what])
	else:
		match what:
			"find_kero_lamp", "find_rail_lamp":
				_lamp(body, lit, what)
			"find_bowser":
				_bowser(body)
			"find_enamel_sign":
				_enamel_sign(body)
			"find_mile_post":
				_mile_post(body)
			"find_bus_bench":
				_bus_bench(body)
			"find_drum_planter":
				_drum_planter(body)
			"find_tractor_seat":
				_tractor_seat(body)
			"find_cream_can":
				_cream_can(body)
			"find_road_map":
				_road_map(body)
			"find_servo_clock":
				_servo_clock(body)
			"find_cooler":
				_cooler(body)
			"find_phone_box":
				_phone_box(body)
			"find_truck_grille":
				_truck_grille(body)
			"find_wagon_wheel":
				_wagon_wheel(body)
			"find_delivery_bike":
				_delivery_bike(body)
			"find_oil_rack":
				_oil_rack(body)
			"find_water_bag":
				_water_bag(body)
			"find_thermos":
				_thermos(body)
			"find_school_bell":
				_school_bell(body)
			"find_roo_sign":
				_roo_sign(body)
			"find_hand_pump":
				_hand_pump(body)
			"find_traffic_light":
				_traffic_light(body)
			"find_post_box":
				_post_box(body)
			"find_crossing_sign":
				_crossing_sign(body)
			"find_lunch_tin":
				_lunch_tin(body)
			"find_fruit_crate":
				_fruit_crate(body)
			"find_suitcase":
				_suitcase(body)
			"find_tin_truck":
				_tin_truck(body)
			"find_typewriter":
				_typewriter(body)
			"old_milk_crate":
				_milk_crate(body)
			"old_enamel_jug":
				_enamel_jug(body)
			"old_kero_tin":
				_kero_tin(body)
			"old_teapot":
				_teapot(body)
			"old_hubcap":
				_hubcap(body)
			"old_cordial_bottle":
				_cordial_bottle(body)
			"old_fishing_reel":
				_fishing_reel(body)
			"old_picture_frame":
				_picture_frame(body)
			"christmas_tree":
				ChristmasLook.tree(body, lit, TREE.y, TREE.x)
			"wreath":
				ChristmasLook.wreath(body, Vector3(0.0, WREATH * 0.62, 0.0), WREATH)
			"tinsel":
				ChristmasLook.tinsel(body, Vector3(0.0, TINSEL * 0.16, 0.0), TINSEL)
			"carved_kookaburra":
				ChristmasLook.kookaburra(body)
			"town_table":
				_table(body)
			"town_shelf":
				_shelf(body)
			"town_floor":
				_plinth(body)
			"valve_radio":
				valve_radio(body, Vector3.ZERO)
			"camp_chair":
				_camp_chair(body)
			"bunting":
				_bunting(body)
			"canvas_awning":
				_awning(body)
			"pot_fern":
				_fern(body)
			"pot_frangipani":
				_frangipani(body)
			# Phone stock, as it stands on a display in town.
			"wireless":
				GoodsLook.radio(body, Vector3.ZERO)
			"day_pack", "hiking_pack":
				_pack(body, what)
			_:
				if what in Things.MOULDS:
					GoodsLook.mould(body, what, Vector3.UP * GoodsLook.MOULD.z / 2.0 * sin(MOULD_LEAN), 1.0, Basis(Vector3.LEFT, MOULD_LEAN) * Basis(Vector3.UP, PI))
				elif TownStock.business_of(what) == "seeds":
					GoodsLook.pile(body, what, Things.STACK / 2, SEED_ROOM)
	return [body, lit]


# A straight piece from a to b, thick across: a tube, a hose, a stroke of paint.
static func _rod(blocks: Blocks, a: Vector3, b: Vector3, thick: float, color: Color, past := 0.0) -> void:
	var along := b - a
	var long := along.length()
	if long < 0.0001:
		return
	var x := along / long
	var up := Vector3.UP if absf(x.y) < 0.95 else Vector3.BACK
	var z := x.cross(up).normalized()
	var y := z.cross(x)
	blocks.box((a + b) / 2.0, Vector3(long + past, thick, thick), color, Basis(x, y, z))


# Rows of dots painted on a face that looks out to -z, the first row's top in the middle at top. A dot is dot.x across and
# dot.y up.
static func _words(blocks: Blocks, rows: Array, color: Color, top: Vector3, dot: Vector2) -> void:
	if rows.is_empty():
		return
	var wide: int = rows[0].length()
	# My right, looking at it, is -x.
	var top_left := top + Vector3.RIGHT * (wide * dot.x / 2.0)
	for y in rows.size():
		var row: String = rows[y]
		var x := 0
		while x < row.length():
			var run := 1
			while x + run < row.length() and row[x + run] == row[x]:
				run += 1
			if row[x] == "#":
				var from := top_left + Vector3.LEFT * (x * dot.x) + Vector3.DOWN * (y * dot.y)
				var to := from + Vector3.LEFT * (run * dot.x)
				var down := Vector3.DOWN * dot.y
				blocks.face([from, to, to + down, from + down], Vector3.FORWARD, color)
			x += run


# Lines of words one under another, LINE_GAP apart, the whole of them in the middle at middle.
static func _lines(blocks: Blocks, lines: Array, color: Color, middle: Vector3, dot: Vector2) -> void:
	var all_rows: Array = lines.map(func(line: String) -> Array: return PixelFont.rows_of(line))
	var tall := LINE_GAP * (all_rows.size() - 1)
	for rows: Array in all_rows:
		tall += rows.size()
	var top := middle.y + tall * dot.y / 2.0
	for rows: Array in all_rows:
		_words(blocks, rows, color, Vector3(middle.x, top, middle.z), dot)
		top -= (rows.size() + LINE_GAP) * dot.y


# Tubes along each stroke's points, fitted to the backing, in glass in the shape and lit in the lit part. One function for
# every sign, given its strokes.
static func _neon(body: Blocks, lit: Blocks, strokes: Array) -> void:
	var low: Vector2 = Vector2.INF
	var high: Vector2 = -Vector2.INF
	for stroke in strokes:
		for point: Vector2 in stroke[1]:
			low = low.min(point)
			high = high.max(point)
	var span := high - low
	var each := minf((NEON_WIDE - NEON_MARGIN * 2.0) / span.x, (NEON_HIGH - NEON_MARGIN * 2.0) / span.y)
	var panel := span * each + Vector2.ONE * NEON_MARGIN * 2.0
	var middle := Vector3(0.0, NEON_BASE + panel.y / 2.0, 0.03)
	# The base, and a little box behind for the transformer, with its lead.
	body.box(Vector3(0.0, NEON_BASE / 2.0, 0.0), Vector3(0.6, NEON_BASE, 0.18), Paint.IRON.darkened(0.45))
	body.box(Vector3(0.22, NEON_BASE + 0.03, 0.05), Vector3(0.1, 0.06, 0.07), Paint.IRON.darkened(0.3))
	body.box(Vector3(0.0, middle.y, middle.z), Vector3(panel.x + 0.02, panel.y + 0.02, 0.025), BACKING_EDGE)
	body.box(Vector3(0.0, middle.y, middle.z - 0.004), Vector3(panel.x, panel.y, 0.025), BACKING)
	var out := middle.z - 0.0125 - 0.02
	for stroke in strokes:
		var color: Color = stroke[0]
		var points: Array = stroke[1]
		for i in points.size() - 1:
			var a := _on_backing(points[i], low, span, each, middle, out)
			var b := _on_backing(points[i + 1], low, span, each, middle, out)
			_rod(body, a, b, TUBE, OFF[color], TUBE)
			_rod(lit, a, b, TUBE_LIT, color, TUBE_LIT)
		# A clip holding each tube's ends off the backing.
		for end in [points[0], points[-1]]:
			var at := _on_backing(end, low, span, each, middle, out)
			body.box(at + Vector3.BACK * 0.012, Vector3(0.012, 0.012, 0.024), Paint.STEEL)


# A point of a stroke, from the front: x is to my right, which is -x for a front that faces -z.
static func _on_backing(point: Vector2, low: Vector2, span: Vector2, each: float, middle: Vector3, out: float) -> Vector3:
	var from_middle := (point - low - span / 2.0) * each
	return Vector3(-from_middle.x, middle.y - from_middle.y, out)


static func _board(blocks: Blocks, paint: Dictionary) -> void:
	var middle := Vector3(0.0, BOARD_LOW + BOARD.y / 2.0, 0.0)
	for x in [-BOARD_LEGS, BOARD_LEGS]:
		blocks.box(Vector3(x, (BOARD_LOW + BOARD.y + 0.04) / 2.0, 0.045), Vector3(0.08, BOARD_LOW + BOARD.y + 0.04, 0.07), Paint.TIMBER)
	blocks.box(middle, Vector3(BOARD.x, BOARD.y, 0.05), paint.board)
	blocks.box(Vector3(0.0, BOARD_LOW + BOARD.y + 0.02, 0.0), Vector3(BOARD.x + 0.06, 0.04, 0.08), Paint.TIMBER_SHADE)
	blocks.box(Vector3(0.0, BOARD_LOW - 0.02, 0.0), Vector3(BOARD.x + 0.04, 0.04, 0.07), Paint.TIMBER_SHADE)
	# A painted line round the edge.
	var face := -0.027
	for y in [-1.0, 1.0]:
		blocks.box(Vector3(0.0, middle.y + y * (BOARD.y / 2.0 - BOARD_LINE_IN), face), Vector3(BOARD.x - BOARD_LINE_IN * 2.0 + 0.025, 0.025, 0.004), paint.edge)
	for x in [-1.0, 1.0]:
		blocks.box(Vector3(x * (BOARD.x / 2.0 - BOARD_LINE_IN), middle.y, face), Vector3(0.025, BOARD.y - BOARD_LINE_IN * 2.0, 0.004), paint.edge)
	_lines(blocks, paint.lines, paint.words, Vector3(0.0, middle.y, face - 0.003), _dot_for(paint.lines, BOARD.x))


# The kerosene lamp and the railway lamp. Each has glass that glows warm with the flame behind it, in the lit part.
static func _lamp(body: Blocks, lit: Blocks, what: String) -> void:
	if what == "find_kero_lamp":
		# A glass font on a foot, a brass burner, and a tall glass chimney with the flame low in it.
		body.tube(Vector3.ZERO, 0.03, 0.1, 0.085, KERO_GLASS.darkened(0.15), 10)
		body.tube(Vector3(0.0, 0.03, 0.0), 0.06, 0.035, 0.035, KERO_GLASS, 8)
		body.lump(Vector3(0.0, 0.15, 0.0), Vector3(0.22, 0.12, 0.22), KERO_GLASS, 9)
		body.tube(Vector3(0.0, 0.205, 0.0), 0.04, 0.06, 0.06, BuildLook.BRASS, 10)
		body.tube(Vector3(0.0, 0.245, 0.0), 0.035, 0.075, 0.05, BuildLook.BRASS.darkened(0.15), 10)
		body.box(Vector3(0.085, 0.255, 0.0), Vector3(0.03, 0.035, 0.012), BuildLook.BRASS)
		body.box(Vector3(0.0, 0.29, 0.0), Vector3(0.03, 0.02, 0.01), Color("2a2438"))
		for part in [[0.28, 0.06, 0.045, 0.062], [0.34, 0.06, 0.062, 0.042], [0.4, 0.1, 0.04, 0.04]]:
			body.tube(Vector3(0.0, part[0], 0.0), part[1], part[2], part[3], CHIMNEY, 10)
			lit.tube(Vector3(0.0, part[0] - 0.002, 0.0), part[1] + 0.004, part[2] + 0.004, part[3] + 0.004, LAMP_GLASS, 10)
		lit.lump(Vector3(0.0, 0.33, 0.0), Vector3(0.05, 0.09, 0.05), FLAME, 6)
		return
	# A railway hand lamp: a round tin body with a bullseye lens out front, a vented top, and a handle over it.
	body.tube(Vector3.ZERO, 0.025, 0.115, 0.115, Paint.IRON.darkened(0.3), 12)
	body.tube(Vector3(0.0, 0.025, 0.0), 0.22, 0.1, 0.1, RAIL_LAMP, 12)
	body.tube(Vector3(0.0, 0.245, 0.0), 0.06, 0.1, 0.05, RAIL_LAMP.darkened(0.2), 12)
	body.tube(Vector3(0.0, 0.3, 0.0), 0.05, 0.035, 0.035, Paint.IRON.darkened(0.3), 8)
	body.tube(Vector3(0.0, 0.35, 0.0), 0.015, 0.055, 0.055, Paint.IRON.darkened(0.3), 8)
	for x in [-0.09, 0.09]:
		body.box(Vector3(x, 0.33, 0.0), Vector3(0.018, 0.12, 0.018), Paint.STEEL)
	body.box(Vector3(0.0, 0.39, 0.0), Vector3(0.2, 0.018, 0.018), Paint.STEEL)
	var lens := Basis(Vector3.RIGHT, -PI / 2.0)
	body.tube(Vector3(0.0, 0.13, -0.09), 0.04, 0.075, 0.075, Paint.STEEL, 12, lens)
	body.tube(Vector3(0.0, 0.13, -0.12), 0.012, 0.06, 0.06, Color("e6e1c8"), 12, lens)
	lit.tube(Vector3(0.0, 0.13, -0.122), 0.016, 0.063, 0.063, LAMP_GLASS.lightened(0.2), 12, lens)
	# A small red one on the side.
	body.tube(Vector3(0.1, 0.13, 0.0), 0.02, 0.035, 0.035, Color("8f2a36"), 8, Basis(Vector3.BACK, -PI / 2.0))


# A tall rounded pump with a clock face and a glass globe, on a bit of the old servo's island.
static func _bowser(blocks: Blocks) -> void:
	blocks.box(Vector3(0.0, 0.06, 0.0), Vector3(1.8, 0.12, 0.72), CONCRETE)
	blocks.box(Vector3(0.0, 0.125, 0.0), Vector3(1.7, 0.01, 0.62), CONCRETE.lightened(0.1))
	for x in [-0.9, 0.9]:
		blocks.box(Vector3(x, 0.06, 0.0), Vector3(0.04, 0.12, 0.72), Color("e8c84a"))
	var at := Vector3(-0.2, 0.12, 0.0)
	blocks.loft([[0.0, 0.23, 0.18], [0.08, 0.245, 0.19], [0.92, 0.245, 0.19], [1.06, 0.22, 0.17], [1.14, 0.16, 0.12]], BOWSER_RED, at)
	# A cream band, and a door low on the front.
	blocks.box(at + Vector3(0.0, 0.66, 0.0), Vector3(0.5, 0.06, 0.39), Paint.CHINA)
	blocks.box(at + Vector3(0.0, 0.34, -0.19), Vector3(0.3, 0.42, 0.012), BOWSER_RED.darkened(0.18))
	blocks.box(at + Vector3(0.1, 0.36, -0.198), Vector3(0.03, 0.06, 0.012), Paint.STEEL)
	# The clock face that counted the gallons.
	var face := Basis(Vector3.RIGHT, -PI / 2.0)
	var dial := at + Vector3(0.0, 0.9, -0.19)
	blocks.tube(dial, 0.025, 0.155, 0.155, Paint.STEEL, 14, face)
	blocks.tube(dial + Vector3(0.0, 0.0, -0.02), 0.012, 0.13, 0.13, Paint.CHINA, 14, face)
	for i in 8:
		var round_it := Vector2.from_angle(i * TAU / 8.0) * 0.105
		blocks.box(dial + Vector3(round_it.x, round_it.y, -0.034), Vector3(0.018, 0.018, 0.004), Color("2a2438"))
	_rod(blocks, dial + Vector3(0.0, 0.0, -0.036), dial + Vector3(-0.06, 0.07, -0.036), 0.012, BOWSER_RED.darkened(0.3))
	# A chrome neck and the glass globe, with a red band round it.
	blocks.tube(at + Vector3(0.0, 1.14, 0.0), 0.1, 0.06, 0.06, Paint.STEEL, 8)
	blocks.lump(at + Vector3(0.0, 1.38, 0.0), Vector3(0.34, 0.3, 0.34), Paint.CHINA, 10)
	blocks.tube(at + Vector3(0.0, 1.33, 0.0), 0.06, 0.168, 0.168, BOWSER_RED, 12)
	blocks.tube(at + Vector3(0.0, 1.52, 0.0), 0.03, 0.05, 0.04, BOWSER_RED, 8)
	# The hose out of its side, looped down and up to the nozzle on its hook.
	var side := at + Vector3(-0.25, 0.0, 0.0)
	var hose := [side + Vector3(0.0, 0.82, 0.05), side + Vector3(-0.08, 0.6, 0.02), side + Vector3(-0.12, 0.34, -0.03), side + Vector3(-0.08, 0.24, -0.08),
		side + Vector3(-0.04, 0.4, -0.12), side + Vector3(-0.02, 0.62, -0.12)]
	for i in hose.size() - 1:
		_rod(blocks, hose[i], hose[i + 1], 0.04, HOSE, 0.04)
	blocks.box(side + Vector3(0.0, 0.7, -0.12), Vector3(0.05, 0.08, 0.06), Paint.STEEL)
	_rod(blocks, side + Vector3(-0.02, 0.66, -0.12), side + Vector3(-0.1, 0.62, -0.2), 0.03, Paint.STEEL)
	# A tin of oil on the island beside it.
	blocks.tube(Vector3(0.55, 0.13, -0.05), 0.2, 0.08, 0.08, Color("e8c84a"), 10)
	blocks.tube(Vector3(0.55, 0.33, -0.05), 0.02, 0.06, 0.06, Paint.IRON, 10)
	blocks.box(Vector3(0.55, 0.2, -0.13), Vector3(0.1, 0.06, 0.004), Paint.CHINA)


# Enamel, chipped at the edges, hanging on two hooks from an arm off a post: a long plate, so SERVICE is big enough to read.
static func _enamel_sign(blocks: Blocks) -> void:
	# The post stands behind the plate's end, and the arm comes forward off it to hang the plate over the front.
	var post := Vector3(0.86, 0.0, 0.34)
	var plate := Vector3(-0.1, 1.1, 0.2)
	var arm := 1.5
	blocks.box(post + Vector3(0.0, 0.03, 0.0), Vector3(0.22, 0.06, 0.22), Paint.STONES[1])
	blocks.box(post + Vector3(0.0, arm / 2.0 + 0.03, 0.0), Vector3(0.07, arm, 0.07), Paint.IRON)
	blocks.box(Vector3(post.x, arm, 0.27), Vector3(0.05, 0.05, 0.16), Paint.IRON)
	var arm_from := plate.x - ENAMEL_PLATE.x / 2.0 + 0.04
	blocks.box(Vector3((arm_from + post.x) / 2.0, arm, plate.z), Vector3(post.x - arm_from, 0.05, 0.05), Paint.IRON)
	_rod(blocks, Vector3(post.x, arm - 0.3, post.z), Vector3(post.x, arm, plate.z + 0.02), 0.035, Paint.IRON)
	_rod(blocks, Vector3(post.x, arm - 0.3, post.z - 0.04), Vector3(post.x - 0.3, arm, plate.z), 0.03, Paint.IRON)
	var top := plate.y + ENAMEL_PLATE.y / 2.0
	for x in [-1.0, 1.0]:
		blocks.box(Vector3(plate.x + x * (ENAMEL_PLATE.x / 2.0 - 0.1), (top + arm) / 2.0, plate.z), Vector3(0.012, arm - top, 0.012), Paint.STEEL)
	blocks.box(plate, Vector3(ENAMEL_PLATE.x, ENAMEL_PLATE.y, 0.025), ENAMEL_WORDS)
	blocks.box(plate + Vector3(0.0, 0.0, -0.004), Vector3(ENAMEL_PLATE.x - 0.06, ENAMEL_PLATE.y - 0.06, 0.025), ENAMEL)
	_lines(blocks, ["SERVICE"], ENAMEL_WORDS, plate + Vector3(0.0, 0.0, -0.02), word_dot("find_enamel_sign"))
	# Chips, where the enamel's gone and the iron shows.
	for chip in [Vector3(0.82, 0.2, 0.0), Vector3(-0.85, -0.14, 0.0), Vector3(-0.4, 0.22, 0.0), Vector3(0.86, -0.21, 0.0), Vector3(0.3, -0.23, 0.0)]:
		blocks.box(plate + chip + Vector3(0.0, 0.0, -0.0145), Vector3(0.035, 0.03, 0.004), Color("2a2438"))


# A wide whitewashed concrete milestone with a pitched top, BRISBANE across it and the miles big under that, and the dirt it
# came up with still round its foot.
static func _mile_post(blocks: Blocks) -> void:
	var wide := MILE.x
	var high := MILE.y
	var deep := MILE.z
	blocks.box(Vector3(0.0, high / 2.0, 0.0), Vector3(wide, high, deep), MILE_POST)
	# The pitched top, sloping both ways from a ridge along the middle.
	var ridge := high + 0.1
	for side in [-1.0, 1.0]:
		var low: float = deep / 2.0 * side
		blocks.face([Vector3(-wide / 2.0, high, low), Vector3(wide / 2.0, high, low), Vector3(wide / 2.0, ridge, 0.0), Vector3(-wide / 2.0, ridge, 0.0)],
			Vector3(0.0, deep / 2.0, side * 0.1).normalized(), MILE_POST.darkened(0.06))
	for x in [-1.0, 1.0]:
		blocks.face([Vector3(x * wide / 2.0, high, -deep / 2.0), Vector3(x * wide / 2.0, high, deep / 2.0), Vector3(x * wide / 2.0, ridge, 0.0)],
			Vector3(x, 0.0, 0.0), MILE_POST)
	var front := -deep / 2.0 - 0.003
	blocks.box(Vector3(0.0, high - 0.035, front + 0.001), Vector3(wide, 0.04, 0.004), MILE_INK)
	# Under the ink line along the top, where to, and the miles under that.
	var dot := word_dot("find_mile_post")
	var to := PixelFont.rows_of(MILE_TO)
	var top := high - 0.09
	_words(blocks, to, MILE_INK, Vector3(0.0, top, front), dot)
	top -= (to.size() + LINE_GAP / 2) * dot.y
	_words(blocks, PixelFont.rows_of(MILE_MILES), MILE_INK, Vector3(0.0, top, front), dot * MILES_BIGGER)
	for i in 8:
		var round_it := Vector2.from_angle(i * TAU / 8.0 + 0.4) * Vector2(0.86, 0.16)
		blocks.lump(Vector3(round_it.x, 0.04, round_it.y), Vector3(0.2, 0.08, 0.14), SOIL.lightened(0.1 * (i % 2)), 6)


# Green slats on dark iron ends, as high as the park bench, so friends sit on it the same.
static func _bus_bench(blocks: Blocks) -> void:
	var top: float = SEAT_TOPS.find_bus_bench
	for x in [-0.86, 0.0, 0.86]:
		var iron := BENCH_IRON if x != 0.0 else BENCH_IRON.darkened(0.2)
		blocks.box(Vector3(x, (top - 0.04) / 2.0, -0.2), Vector3(0.06, top - 0.04, 0.06), iron)
		blocks.box(Vector3(x, 0.34, 0.19), Vector3(0.06, 0.68, 0.06), iron)
		blocks.box(Vector3(x, top - 0.06, -0.02), Vector3(0.06, 0.04, 0.46), iron)
		if x != 0.0:
			blocks.box(Vector3(x, 0.45, -0.05), Vector3(0.07, 0.04, 0.42), iron)
			blocks.box(Vector3(x, 0.37, -0.24), Vector3(0.05, 0.16, 0.05), iron)
	for i in 3:
		blocks.box(Vector3(0.0, top - 0.02, -0.21 + i * 0.14), Vector3(1.84, 0.04, 0.12), BENCH_GREEN if i % 2 == 0 else BENCH_GREEN.darkened(0.12))
	for i in 2:
		blocks.box(Vector3(0.0, 0.42 + i * 0.16, 0.2), Vector3(1.84, 0.12, 0.035), BENCH_GREEN if i == 0 else BENCH_GREEN.darkened(0.12))


# An oil drum painted sky blue by the kids, with their flowers round it, full of soil and growing.
static func _drum_planter(blocks: Blocks) -> void:
	blocks.tube(Vector3.ZERO, 0.62, 0.3, 0.3, DRUM_BLUE, 14)
	for y in [0.0, 0.2, 0.41, 0.6]:
		blocks.tube(Vector3(0.0, y, 0.0), 0.025, 0.31, 0.31, DRUM_BLUE.darkened(0.2), 14)
	blocks.tube(Vector3(0.0, 0.58, 0.0), 0.03, 0.28, 0.28, SOIL, 14)
	# Painted flowers and a sun, a bit wobbly.
	var paints := [Color("ffd45c"), Color("d94a3d"), Paint.CHINA, Color("f5b3cb"), Color("ffd45c"), Color("ef8a2c")]
	for i in 6:
		var angle := i * TAU / 6.0 + 0.3
		var turn := Basis(Vector3.UP, angle)
		var out := turn * Vector3.FORWARD
		var high := 0.28 + 0.1 * (i % 2)
		blocks.box(out * 0.304 + Vector3.UP * (high - 0.08), Vector3(0.02, 0.16, 0.006), Color("4fa75a"), turn)
		blocks.box(out * 0.306 + Vector3.UP * high, Vector3(0.09, 0.09, 0.006), paints[i], turn)
		blocks.box(out * 0.309 + Vector3.UP * high, Vector3(0.035, 0.035, 0.006), Color("ef8a2c") if i % 3 != 2 else Color("d94a3d"), turn)
	for i in 7:
		var spot := Vector2.ZERO if i == 0 else Vector2.from_angle(i * TAU / 6.0) * 0.15
		blocks.lump(Vector3(spot.x, 0.68, spot.y), Vector3(0.2, 0.16, 0.2), Paint.STALK, 6)
		blocks.lump(Vector3(spot.x, 0.8 + 0.04 * (i % 3), spot.y), Vector3.ONE * 0.12, Paint.FLOWERS[i % 4], 5)


# A pressed-steel tractor seat on a post, with its drain slots, on a plate to stand on. As low as a milking stool is.
static func _tractor_seat(blocks: Blocks) -> void:
	var top: float = SEAT_TOPS.find_tractor_seat
	blocks.tube(Vector3.ZERO, 0.02, 0.19, 0.19, Paint.IRON.darkened(0.2), 10)
	for i in 3:
		var foot := Vector2.from_angle(i * TAU / 3.0 + PI / 2.0) * 0.14
		_rod(blocks, Vector3(foot.x, 0.02, foot.y), Vector3(0.0, top - 0.12, 0.0), 0.035, Paint.IRON)
	blocks.tube(Vector3(0.0, top - 0.14, 0.0), 0.1, 0.035, 0.035, Paint.STEEL, 8)
	blocks.tube(Vector3(0.0, top - 0.05, 0.0), 0.05, 0.15, 0.2, TRACTOR_RED, 12)
	# The back rises in a lip, as a tractor seat's does.
	for i in 5:
		var angle := PI / 2.0 + (i - 2) * 0.42
		var round_it := Vector2(cos(angle), sin(angle)) * 0.19
		blocks.box(Vector3(round_it.x, top + 0.03, round_it.y), Vector3(0.1, 0.07, 0.035), TRACTOR_RED.darkened(0.08), Basis(Vector3.UP, -angle + PI / 2.0))
	for x in [-0.08, 0.0, 0.08]:
		for z in [-0.06, 0.04]:
			blocks.box(Vector3(x, top + 0.001, z), Vector3(0.025, 0.004, 0.06), Color("2a2438"))


# A steel cream can with a faded red band, a lid and two handles.
static func _cream_can(blocks: Blocks) -> void:
	blocks.tube(Vector3.ZERO, 0.02, 0.15, 0.15, CAN.darkened(0.15), 12)
	blocks.tube(Vector3(0.0, 0.02, 0.0), 0.28, 0.14, 0.14, CAN, 12)
	blocks.tube(Vector3(0.0, 0.12, 0.0), 0.05, 0.143, 0.143, Color("b05a48"), 12)
	blocks.tube(Vector3(0.0, 0.3, 0.0), 0.07, 0.14, 0.07, CAN, 12)
	blocks.tube(Vector3(0.0, 0.37, 0.0), 0.06, 0.07, 0.07, CAN.darkened(0.05), 10)
	blocks.tube(Vector3(0.0, 0.43, 0.0), 0.03, 0.088, 0.088, CAN.darkened(0.12), 10)
	blocks.tube(Vector3(0.0, 0.46, 0.0), 0.03, 0.025, 0.025, CAN.darkened(0.2), 6)
	for x in [-0.155, 0.155]:
		blocks.box(Vector3(x, 0.32, 0.0), Vector3(0.03, 0.025, 0.1), CAN.darkened(0.25))


# The old highway before the motorway, framed: a red road winding up the coast past little towns, the sea down one side.
static func _road_map(blocks: Blocks) -> void:
	var tilt := Basis(Vector3.RIGHT, 0.22)
	var foot := Vector3(0.0, 0.0, -0.02)
	var wide := 0.56
	var high := 0.42
	blocks.box(foot + Vector3(0.0, 0.02, 0.06), Vector3(0.5, 0.04, 0.16), FRAME.darkened(0.2))
	_rod(blocks, _framed(foot, tilt, 0.0, high * 0.7, 0.03), foot + Vector3(0.0, 0.02, 0.12), 0.03, FRAME.darkened(0.2))
	blocks.box(_framed(foot, tilt, 0.0, high / 2.0 + 0.02), Vector3(wide, high, 0.03), FRAME, tilt)
	blocks.box(_framed(foot, tilt, 0.0, high / 2.0 + 0.02, -0.006), Vector3(wide - 0.07, high - 0.07, 0.03), MAP_PAPER, tilt)
	# The sea's on my right as I look at it, with the coast down the side.
	var paper := -0.0215
	blocks.box(_framed(foot, tilt, 0.205, high / 2.0 + 0.02, paper), Vector3(0.08, high - 0.07, 0.004), MAP_SEA, tilt)
	for bush in [Vector3(-0.15, 0.3, 0.1), Vector3(0.02, 0.12, 0.08), Vector3(-0.12, 0.1, 0.06)]:
		blocks.box(_framed(foot, tilt, bush.x, bush.y, paper), Vector3(bush.z, bush.z * 0.7, 0.004), MAP_BUSH, tilt)
	var road := [Vector2(-0.18, 0.06), Vector2(-0.08, 0.12), Vector2(-0.1, 0.2), Vector2(0.02, 0.26), Vector2(0.06, 0.34), Vector2(0.14, 0.4)]
	for i in road.size() - 1:
		_rod(blocks, _framed(foot, tilt, road[i].x, road[i].y, paper - 0.003), _framed(foot, tilt, road[i + 1].x, road[i + 1].y, paper - 0.003), 0.018, MAP_ROAD, 0.018)
	for town in [road[1], road[3], road[5]]:
		blocks.box(_framed(foot, tilt, town.x, town.y, paper - 0.008), Vector3(0.026, 0.026, 0.004), Color("2a2438"), tilt)


# A spot on the framed map, from the front: x to my right and y up from its foot, z out of it, all tilted back.
static func _framed(foot: Vector3, tilt: Basis, x: float, y: float, z := 0.0) -> Vector3:
	return foot + tilt * Vector3(-x, y, z)


# A round clock off a servo wall, in a red rim, on a little stand.
static func _servo_clock(blocks: Blocks) -> void:
	blocks.box(Vector3(0.0, 0.02, 0.0), Vector3(0.3, 0.04, 0.14), Paint.IRON.darkened(0.2))
	for x in [-0.08, 0.08]:
		blocks.box(Vector3(x, 0.07, 0.0), Vector3(0.03, 0.08, 0.03), Paint.IRON.darkened(0.2))
	var middle := Vector3(0.0, 0.26, 0.03)
	var face := Basis(Vector3.RIGHT, -PI / 2.0)
	blocks.tube(middle, 0.06, 0.18, 0.18, CLOCK_RIM, 16, face)
	blocks.tube(middle + Vector3(0.0, 0.0, -0.06), 0.008, 0.15, 0.15, Paint.CHINA, 16, face)
	for i in 12:
		var round_it := Vector2.from_angle(i * TAU / 12.0) * 0.125
		var big := 0.026 if i % 3 == 0 else 0.014
		blocks.box(middle + Vector3(round_it.x, round_it.y, -0.07), Vector3(big, big, 0.004), Color("2a2438"))
	_rod(blocks, middle + Vector3(0.0, 0.0, -0.072), middle + Vector3(-0.05, 0.05, -0.072), 0.016, Color("2a2438"))
	_rod(blocks, middle + Vector3(0.0, 0.0, -0.074), middle + Vector3(0.0, 0.1, -0.074), 0.012, Color("2a2438"))
	_rod(blocks, middle + Vector3(0.0, -0.02, -0.076), middle + Vector3(0.07, 0.08, -0.076), 0.006, CLOCK_RIM)


# A tin cooler, green with a cream lid, a chrome handle and catch, and the knocks of every cricket match.
static func _cooler(blocks: Blocks) -> void:
	blocks.loft([[0.0, 0.26, 0.15], [0.03, 0.27, 0.16], [0.26, 0.27, 0.16]], COOLER)
	blocks.box(Vector3(0.0, 0.3, 0.0), Vector3(0.56, 0.08, 0.34), Paint.CHINA)
	blocks.box(Vector3(0.0, 0.345, 0.0), Vector3(0.52, 0.01, 0.3), Paint.CHINA.darkened(0.06))
	for x in [-0.17, 0.17]:
		blocks.box(Vector3(x, 0.37, 0.0), Vector3(0.025, 0.05, 0.025), Paint.STEEL)
	blocks.box(Vector3(0.0, 0.4, 0.0), Vector3(0.38, 0.025, 0.03), Paint.STEEL)
	blocks.box(Vector3(0.0, 0.25, -0.168), Vector3(0.06, 0.07, 0.012), Paint.STEEL)
	for x in [-0.27, 0.27]:
		for z in [-0.16, 0.16]:
			blocks.box(Vector3(x, 0.03, z), Vector3(0.04, 0.06, 0.04), Paint.STEEL)
	blocks.box(Vector3(0.12, 0.1, -0.163), Vector3(0.06, 0.04, 0.004), COOLER.darkened(0.3))


# An old phone box on its step: cream below and red above, under a domed roof. Small panes of glass in a red frame on three
# sides, and through the front ones the dark phone on its shelf.
static func _phone_box(blocks: Blocks) -> void:
	var half := 0.36
	var step := 0.06
	var waist := 0.95
	var top := 1.72
	blocks.box(Vector3(0.0, step / 2.0, 0.0), Vector3(0.8, step, 0.8), CONCRETE)
	blocks.box(Vector3(0.0, (step + waist) / 2.0, 0.0), Vector3(half * 2.0, waist - step, half * 2.0), Paint.CHINA)
	blocks.box(Vector3(0.0, (waist + top) / 2.0, 0.0), Vector3(half * 2.0, top - waist, half * 2.0), PHONE_RED)
	# The corner posts stand a little proud, cream and then red.
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			var corner := Vector3(x * (half - 0.02), 0.0, z * (half - 0.02))
			blocks.box(corner + Vector3.UP * (step + waist) / 2.0, Vector3(0.06, waist - step, 0.06), Paint.CHINA.darkened(0.06))
			blocks.box(corner + Vector3.UP * (waist + top) / 2.0, Vector3(0.06, top - waist, 0.06), PHONE_RED.darkened(0.08))
	# A plain panel low on the door, a blank cream band under the roof, the cornice and the dome.
	blocks.box(Vector3(0.0, 0.5, -half - 0.004), Vector3(0.48, 0.62, 0.012), Paint.CHINA.darkened(0.08))
	blocks.box(Vector3(0.0, top - 0.05, 0.0), Vector3(half * 2.0 + 0.016, 0.06, half * 2.0 + 0.016), Paint.CHINA)
	blocks.box(Vector3(0.0, top + 0.035, 0.0), Vector3(0.78, 0.07, 0.78), PHONE_RED.darkened(0.12))
	blocks.loft([[0.0, 0.37, 0.37], [0.06, 0.35, 0.35], [0.12, 0.28, 0.28], [0.17, 0.16, 0.16], [0.19, 0.05, 0.05]], PHONE_RED,
		Vector3(0.0, top + 0.07, 0.0))
	# Three by three panes on the front and both sides; the back's solid.
	for angle in [0.0, PI / 2.0, -PI / 2.0]:
		var side := Basis(Vector3.UP, angle)
		for col in 3:
			for row in 3:
				var pane := Vector3((col - 1) * 0.2, 1.1 + row * 0.2, -half - 0.001)
				blocks.box(side * pane, Vector3(0.15, 0.16, 0.012), GoodsLook.GLASS, side)
	# The phone on its shelf, dark behind the middle row of the front.
	var glass := -half - 0.009
	for col in 3:
		blocks.box(Vector3((col - 1) * 0.2, 1.235, glass), Vector3(0.15, 0.03, 0.004), Paint.TIMBER)
	blocks.box(Vector3(0.0, 1.3, glass - 0.001), Vector3(0.1, 0.1, 0.004), Color("2a2438"))
	blocks.box(Vector3(0.0, 1.365, glass - 0.002), Vector3(0.13, 0.03, 0.004), Color("2a2438"))


# The front of an old cattle truck, stood on two timber feet: a steel frame of eleven upright slats over the dark radiator,
# a round headlamp in each wing, and a dented bull-bar across the bottom.
static func _truck_grille(blocks: Blocks) -> void:
	var wide := 1.7
	var low := 0.1
	var high := 0.9
	var middle := low + high / 2.0
	for x in [-0.55, 0.55]:
		blocks.box(Vector3(x, low / 2.0, 0.0), Vector3(0.16, low, 0.28), Paint.TIMBER)
	blocks.box(Vector3(0.0, middle, 0.03), Vector3(1.0, high - 0.1, 0.04), Color("2a2438"))
	blocks.box(Vector3(0.0, low + high - 0.04, 0.0), Vector3(wide, 0.08, 0.1), Paint.STEEL)
	blocks.box(Vector3(0.0, low + 0.04, 0.0), Vector3(wide, 0.08, 0.1), Paint.STEEL)
	var face := Basis(Vector3.RIGHT, -PI / 2.0)
	for side in [-1.0, 1.0]:
		blocks.box(Vector3(side * 0.675, middle, 0.01), Vector3(0.35, high - 0.08, 0.08), Paint.STEEL.darkened(0.2))
		blocks.box(Vector3(side * 0.52, middle, 0.0), Vector3(0.05, high, 0.1), Paint.STEEL)
		blocks.box(Vector3(side * (wide / 2.0 - 0.025), middle, 0.0), Vector3(0.05, high, 0.1), Paint.STEEL)
		var lamp := Vector3(side * 0.68, low + high * 0.6, -0.03)
		blocks.tube(lamp, 0.05, 0.13, 0.12, Paint.STEEL, 12, face)
		blocks.tube(lamp + Vector3(0.0, 0.0, -0.05), 0.012, 0.1, 0.1, Paint.CHINA, 12, face)
	# Thin from front to back, so from above the dark between them still shows.
	for i in 11:
		blocks.box(Vector3(-0.45 + i * 0.09, middle, -0.005), Vector3(0.04, high - 0.12, 0.03), Paint.STEEL.lightened(0.1))
	# The bull-bar, pushed in where it met something.
	var bar := [Vector3(-0.84, 0.25, -0.09), Vector3(-0.4, 0.23, -0.115), Vector3(0.14, 0.23, -0.115), Vector3(0.3, 0.19, -0.085),
		Vector3(0.46, 0.23, -0.115), Vector3(0.84, 0.25, -0.09)]
	for i in bar.size() - 1:
		_rod(blocks, bar[i], bar[i + 1], 0.05, Paint.IRON, 0.05)
	for x in [-0.45, 0.45]:
		_rod(blocks, Vector3(x, 0.23, -0.1), Vector3(x, 0.16, -0.04), 0.04, Paint.IRON.darkened(0.2))


# A wagon wheel off a dray, leaning back against a short stake: sixteen pieces of iron tyre round a timber rim, and twelve
# spokes from the hub. It's as wide as its foot.
static func _wagon_wheel(blocks: Blocks) -> void:
	var outer := 0.44
	var tyre := 0.05
	var middle := Vector3(0.0, outer, 0.0)
	var from := blocks.size()
	var rim := outer - tyre - 0.035
	for i in 16:
		var angle := i * TAU / 16.0 - PI / 2.0
		var out := Vector3(cos(angle), sin(angle), 0.0)
		var along := Basis(Vector3.BACK, angle + PI / 2.0)
		var on_tyre := outer - tyre / 2.0
		blocks.box(middle + out * on_tyre, Vector3(2.0 * on_tyre * sin(PI / 16.0) * 1.06, tyre, 0.07), Paint.IRON, along)
		blocks.box(middle + out * rim, Vector3(2.0 * rim * sin(PI / 16.0) * 1.1, 0.07, 0.06), Paint.TIMBER, along)
	for i in 12:
		var angle := i * TAU / 12.0 + PI / 12.0
		var out := Vector3(cos(angle), sin(angle), 0.0)
		_rod(blocks, middle + out * 0.06, middle + out * (rim - 0.03), 0.035, Paint.TIMBER)
	var axle := Basis(Vector3.RIGHT, PI / 2.0)
	blocks.tube(middle + Vector3(0.0, 0.0, -0.1), 0.2, 0.065, 0.065, Paint.TIMBER_SHADE, 10, axle)
	for z in [-0.105, 0.075]:
		blocks.tube(middle + Vector3(0.0, 0.0, z), 0.03, 0.075, 0.075, Paint.IRON, 10, axle)
	# Leaned back from where it touches the ground, a little up so its back edge doesn't sink, and set back so the lot's in
	# the middle of its foot.
	var foot := Vector3(0.0, 0.008, -0.075)
	var lean := Basis(Vector3.RIGHT, deg_to_rad(WHEEL_LEAN))
	blocks.turn_from(from, lean, foot)
	# The stake behind it, clear of the hub, where its rim rests.
	var stake := 0.56
	var back := foot.z + stake * tan(deg_to_rad(WHEEL_LEAN)) + 0.035 + 0.025
	blocks.box(Vector3(0.3, stake / 2.0, back), Vector3(0.05, stake, 0.05), Paint.TIMBER_SHADE)
	blocks.box(Vector3(0.3, stake + 0.01, back), Vector3(0.06, 0.02, 0.06), Paint.TIMBER_SHADE.darkened(0.2))


# The butcher's boy's bike, side on along x, front to -x, on its stand: an iron frame on two wheels, a big wicker basket over
# the front one, a leather saddle, a carrier over the back, and a plain red plate under the crossbar.
static func _delivery_bike(blocks: Blocks) -> void:
	var wheel := 0.3
	var front := Vector3(-0.52, wheel, 0.0)
	var back := Vector3(0.52, wheel, 0.0)
	for hub in [front, back]:
		_bike_wheel(blocks, hub, wheel)
	var frame := Paint.IRON
	var crank := Vector3(0.02, 0.3, 0.0)
	var seat := Vector3(0.16, 0.8, 0.0)
	var head_top := Vector3(-0.36, 0.82, 0.0)
	var head_low := Vector3(-0.4, 0.62, 0.0)
	_rod(blocks, crank, seat, 0.035, frame, 0.035)
	_rod(blocks, seat, head_top, 0.035, frame, 0.035)
	_rod(blocks, crank, head_low, 0.035, frame, 0.035)
	_rod(blocks, head_low, head_top, 0.045, frame, 0.045)
	for z in [-0.05, 0.05]:
		_rod(blocks, crank, back + Vector3(0.0, 0.0, z), 0.025, frame)
		_rod(blocks, seat, back + Vector3(0.0, 0.0, z), 0.025, frame)
		_rod(blocks, head_low, front + Vector3(0.0, 0.0, z), 0.03, frame)
	# The bars, with dark grips.
	var stem := head_top + Vector3(0.03, 0.12, 0.0)
	_rod(blocks, head_top, stem, 0.03, Paint.STEEL)
	_rod(blocks, stem + Vector3(0.0, 0.0, -0.2), stem + Vector3(0.0, 0.0, 0.2), 0.028, Paint.STEEL, 0.028)
	for z in [-0.19, 0.19]:
		blocks.box(stem + Vector3(0.0, 0.0, z), Vector3(0.04, 0.04, 0.08), HOSE)
	# The saddle on its post.
	_rod(blocks, seat, seat + Vector3(0.02, 0.09, 0.0), 0.028, Paint.STEEL)
	blocks.lump(seat + Vector3(0.04, 0.11, 0.0), Vector3(0.24, 0.06, 0.15), SADDLE, 8)
	# The carrier over the back wheel, on stays down to its axle.
	for z in [-0.07, 0.07]:
		_rod(blocks, Vector3(0.28, 0.66, z), Vector3(0.78, 0.66, z), 0.02, Paint.STEEL, 0.02)
		_rod(blocks, Vector3(0.74, 0.66, z), back + Vector3(0.0, 0.0, z), 0.018, Paint.STEEL)
	for x in [0.4, 0.52, 0.64, 0.76]:
		_rod(blocks, Vector3(x, 0.66, -0.07), Vector3(x, 0.66, 0.07), 0.02, Paint.STEEL)
	_rod(blocks, Vector3(0.28, 0.66, 0.0), seat + Vector3(0.0, -0.04, 0.0), 0.018, Paint.STEEL)
	# The plate, hung under the crossbar.
	blocks.box(Vector3(-0.12, 0.665, 0.0), Vector3(0.34, 0.15, 0.016), BOWSER_RED)
	# The chainring, the cranks and their pedals.
	var axle := Basis(Vector3.RIGHT, PI / 2.0)
	blocks.tube(crank + Vector3(0.0, 0.0, 0.03), 0.02, 0.09, 0.09, Paint.STEEL, 12, axle)
	for side in [-1.0, 1.0]:
		var pedal := crank + Vector3(side * 0.1, -side * 0.08, side * -0.09)
		_rod(blocks, crank + Vector3(0.0, 0.0, side * -0.05), pedal, 0.022, Paint.IRON.darkened(0.2))
		blocks.box(pedal + Vector3(0.0, 0.0, side * -0.03), Vector3(0.08, 0.025, 0.06), HOSE)
	# On its stand.
	for z in [-0.12, 0.12]:
		_rod(blocks, crank + Vector3(0.04, -0.02, 0.0), Vector3(0.1, 0.015, z), 0.022, Paint.IRON.darkened(0.2))
	_basket(blocks, Vector3(-0.6, 0.64, 0.0), Vector3(0.4, 0.26, 0.36))
	for z in [-0.08, 0.08]:
		_rod(blocks, Vector3(-0.6, 0.64, z), front + Vector3(0.0, 0.0, z * 0.6), 0.018, Paint.STEEL)
	_rod(blocks, Vector3(-0.42, 0.78, 0.0), head_top + Vector3(0.0, -0.04, 0.0), 0.022, Paint.STEEL)


# A wheel standing up along x: a ring of dark tyre round its hub, and six spokes.
static func _bike_wheel(blocks: Blocks, hub: Vector3, wheel: float) -> void:
	var tyre := 0.045
	var pieces := 14
	for i in pieces:
		# One piece flat at the bottom, so it stands on the ground and not in it.
		var angle := i * TAU / pieces - PI / 2.0
		var on_tyre := wheel - tyre / 2.0
		blocks.box(hub + Vector3(cos(angle), sin(angle), 0.0) * on_tyre, Vector3(2.0 * on_tyre * sin(PI / pieces) * 1.08, tyre, 0.045), HOSE,
			Basis(Vector3.BACK, angle + PI / 2.0))
	for i in 6:
		var out := Vector3(cos(i * TAU / 6.0 + 0.3), sin(i * TAU / 6.0 + 0.3), 0.0)
		_rod(blocks, hub, hub + out * (wheel - tyre), 0.016, Paint.STEEL)
	blocks.tube(hub + Vector3(0.0, 0.0, -0.04), 0.08, 0.03, 0.03, Paint.STEEL, 8, Basis(Vector3.RIGHT, PI / 2.0))


# A wicker basket, open at the top, its bottom in the middle at bottom: woven walls with darker bands round them and a rim.
static func _basket(blocks: Blocks, bottom: Vector3, size: Vector3) -> void:
	var wall := 0.025
	blocks.box(bottom + Vector3(0.0, wall / 2.0, 0.0), Vector3(size.x, wall, size.z), WICKER.darkened(0.15))
	for side in [-1.0, 1.0]:
		blocks.box(bottom + Vector3(side * (size.x - wall) / 2.0, size.y / 2.0, 0.0), Vector3(wall, size.y, size.z), WICKER)
		blocks.box(bottom + Vector3(0.0, size.y / 2.0, side * (size.z - wall) / 2.0), Vector3(size.x - wall * 2.0, size.y, wall), WICKER)
	for y in [size.y * 0.33, size.y * 0.66]:
		blocks.box(bottom + Vector3(0.0, y, 0.0), Vector3(size.x + 0.008, 0.025, size.z + 0.008), WICKER.darkened(0.18))
	blocks.box(bottom + Vector3(0.0, size.y - 0.015, 0.0), Vector3(size.x + 0.014, 0.03, size.z + 0.014), WICKER.darkened(0.1))


# A wire rack of steel rods, two shelves high, holding six oil tins, three to a shelf, in yellow, green and red.
static func _oil_rack(blocks: Blocks) -> void:
	var half := Vector2(0.215, 0.11)
	var top := 0.55
	var wire := 0.014
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			_rod(blocks, Vector3(x * half.x, 0.0, z * half.y), Vector3(x * half.x, top, z * half.y), 0.018, Paint.STEEL)
	for shelf in [0.03, 0.29]:
		for z in [-half.y, 0.0, half.y]:
			_rod(blocks, Vector3(-half.x, shelf, z), Vector3(half.x, shelf, z), wire, Paint.STEEL)
		for x in [-half.x, -0.07, 0.07, half.x]:
			_rod(blocks, Vector3(x, shelf, -half.y), Vector3(x, shelf, half.y), wire, Paint.STEEL)
		# A rail along the front, so the tins don't walk off.
		_rod(blocks, Vector3(-half.x, shelf + 0.07, -half.y), Vector3(half.x, shelf + 0.07, -half.y), wire, Paint.STEEL)
	for z in [-half.y, half.y]:
		_rod(blocks, Vector3(-half.x, top, z), Vector3(half.x, top, z), wire, Paint.STEEL)
	# Its handle.
	var handle := [Vector3(-0.1, top, 0.0), Vector3(-0.07, top + 0.05, 0.0), Vector3(0.07, top + 0.05, 0.0), Vector3(0.1, top, 0.0)]
	for i in handle.size() - 1:
		_rod(blocks, handle[i], handle[i + 1], 0.016, Paint.STEEL, 0.016)
	for x in [-half.x, half.x]:
		_rod(blocks, Vector3(x, top, -half.y), Vector3(x, top, half.y), wire, Paint.STEEL)
	_rod(blocks, Vector3(-half.x, top, 0.0), Vector3(half.x, top, 0.0), wire, Paint.STEEL)
	for i in 6:
		var row := 0 if i < 3 else 1
		var shelf: float = [0.03, 0.29][row]
		var color: Color = OIL_TINS[(i + row) % 3]
		var at := Vector3((i % 3 - 1) * 0.14, shelf + wire / 2.0, 0.0)
		blocks.tube(at, 0.17, 0.058, 0.058, color, 10)
		blocks.tube(at + Vector3.UP * 0.06, 0.05, 0.06, 0.06, color.lightened(0.25), 10)
		blocks.tube(at + Vector3.UP * 0.17, 0.008, 0.052, 0.052, color.darkened(0.2), 10)
		blocks.tube(at + Vector3(0.025, 0.17, 0.0), 0.022, 0.014, 0.014, Paint.STEEL, 6)


# A canvas water bag: a flattened lump, darker and wet low down, a timber spout with its cork at the top corner, and a rope
# loop to hang it by.
static func _water_bag(blocks: Blocks) -> void:
	blocks.lump(Vector3(0.0, 0.16, 0.0), Vector3(0.26, 0.32, 0.1), WATER_BAG, 8)
	blocks.lump(Vector3(0.0, 0.085, 0.0), Vector3(0.225, 0.15, 0.106), WET, 8)
	var tilt := Basis(Vector3.BACK, -0.4)
	var spout := Vector3(0.075, 0.25, 0.0)
	blocks.tube(spout, 0.07, 0.022, 0.02, Paint.TIMBER, 8, tilt)
	blocks.tube(spout + tilt * Vector3.UP * 0.07, 0.025, 0.017, 0.015, CORK, 8, tilt)
	var loop := [Vector3(-0.09, 0.28, 0.0), Vector3(-0.07, 0.38, 0.0), Vector3(-0.02, 0.42, 0.0), Vector3(0.03, 0.39, 0.0), Vector3(0.04, 0.3, 0.0)]
	for i in loop.size() - 1:
		_rod(blocks, loop[i], loop[i + 1], 0.018, ROPE.darkened(0.3), 0.018)


# A green thermos with two red bands and a steel cup for its lid.
static func _thermos(blocks: Blocks) -> void:
	blocks.tube(Vector3.ZERO, 0.015, 0.05, 0.053, Paint.STEEL.darkened(0.15), 10)
	blocks.tube(Vector3(0.0, 0.015, 0.0), 0.21, 0.055, 0.055, THERMOS, 10)
	blocks.tube(Vector3(0.0, 0.225, 0.0), 0.025, 0.055, 0.044, THERMOS, 10)
	for y in [0.05, 0.18]:
		blocks.tube(Vector3(0.0, y, 0.0), 0.025, 0.058, 0.058, BOWSER_RED, 10)
	blocks.tube(Vector3(0.0, 0.25, 0.0), 0.064, 0.05, 0.057, Paint.STEEL, 10)
	blocks.tube(Vector3(0.0, 0.314, 0.0), 0.006, 0.053, 0.053, Paint.STEEL.darkened(0.12), 10)


# A brass hand bell standing on its flared lip, with a turned timber handle.
static func _school_bell(blocks: Blocks) -> void:
	blocks.loft([[0.0, 0.11, 0.11], [0.015, 0.108, 0.108], [0.04, 0.088, 0.088], [0.09, 0.07, 0.07], [0.14, 0.062, 0.062], [0.175, 0.05, 0.05],
		[0.19, 0.028, 0.028]], BELL_BRASS)
	blocks.tube(Vector3(0.0, 0.19, 0.0), 0.015, 0.024, 0.022, BELL_BRASS.darkened(0.2), 8)
	blocks.tube(Vector3(0.0, 0.205, 0.0), 0.04, 0.015, 0.021, Paint.TIMBER, 8)
	blocks.tube(Vector3(0.0, 0.243, 0.0), 0.01, 0.025, 0.025, Paint.TIMBER_SHADE, 8)
	blocks.lump(Vector3(0.0, 0.262, 0.0), Vector3(0.05, 0.036, 0.05), Paint.TIMBER, 7)


# A roo crossing sign: a black roo leaping on a yellow diamond, on a steel post, the board knocked a bit crooked.
static func _roo_sign(blocks: Blocks) -> void:
	# No taller, as for the traffic light below.
	var middle := 1.43
	var post := 1.665
	blocks.box(Vector3(0.0, post / 2.0, 0.025), Vector3(0.055, post, 0.045), Paint.STEEL)
	var from := blocks.size()
	var diamond := Basis(Vector3.BACK, PI / 4.0)
	var side := 0.66 / sqrt(2.0)
	blocks.box(Vector3.ZERO, Vector3(side, side, 0.02), Color("2a2438"), diamond)
	blocks.box(Vector3(0.0, 0.0, -0.006), Vector3(side - 0.05, side - 0.05, 0.02), ROO_YELLOW.lightened(0.3), diamond)
	_words(blocks, ROO, Color("2a2438"), Vector3(0.0, ROO.size() * ROO_DOT / 2.0, -0.019), Vector2.ONE * ROO_DOT)
	for y in [-0.23, 0.23]:
		blocks.box(Vector3(0.0, y, -0.018), Vector3(0.025, 0.025, 0.006), Paint.STEEL)
	blocks.turn_from(from, Basis(Vector3.BACK, deg_to_rad(ROO_TILT)), Vector3(0.0, middle, -0.02))


# A cast-iron hand pump on a squat timber stand: a fat barrel, a spout curving over the front and a long handle up behind.
static func _hand_pump(blocks: Blocks) -> void:
	var stand := 0.17
	# Lighter than its paint, as its front is out of the sun more often than not and reads black.
	var green := PUMP_GREEN.lightened(0.22)
	for x in [-0.15, 0.15]:
		blocks.box(Vector3(x, 0.06, 0.0), Vector3(0.08, 0.12, 0.44), Paint.TIMBER_SHADE)
	for z in [-0.15, 0.0, 0.15]:
		blocks.box(Vector3(0.0, 0.145, z), Vector3(0.42, 0.05, 0.135), Paint.TIMBER)
	blocks.tube(Vector3(0.0, stand, 0.0), 0.035, 0.13, 0.13, green.darkened(0.2), 10)
	blocks.tube(Vector3(0.0, stand + 0.035, 0.0), 0.2, 0.06, 0.06, green, 10)
	# The barrel's fatter up where the water comes, with a lip round its top.
	blocks.tube(Vector3(0.0, 0.4, 0.0), 0.05, 0.06, 0.095, green, 10)
	blocks.tube(Vector3(0.0, 0.45, 0.0), 0.25, 0.095, 0.095, green, 10)
	blocks.tube(Vector3(0.0, 0.7, 0.0), 0.035, 0.115, 0.115, green.lightened(0.15), 10)
	blocks.tube(Vector3(0.0, 0.735, 0.0), 0.035, 0.08, 0.04, green, 10)
	var spout := [Vector3(0.0, 0.58, -0.07), Vector3(0.0, 0.6, -0.15), Vector3(0.0, 0.56, -0.205), Vector3(0.0, 0.48, -0.215)]
	for i in spout.size() - 1:
		_rod(blocks, spout[i], spout[i + 1], 0.065, green.lightened(0.2), 0.03)
	blocks.box(Vector3(0.0, 0.475, -0.2125), Vector3(0.07, 0.022, 0.07), Paint.IRON)
	# The rod down into it, the bracket the handle rocks on, and the handle.
	_rod(blocks, Vector3(0.0, 0.76, 0.0), Vector3(0.0, 0.84, -0.02), 0.025, Paint.STEEL)
	_rod(blocks, Vector3(0.0, 0.72, 0.08), Vector3(0.0, 0.88, 0.06), 0.04, green.darkened(0.1))
	_rod(blocks, Vector3(0.0, 0.83, -0.04), Vector3(0.0, 0.975, 0.22), 0.035, Paint.IRON, 0.02)
	blocks.lump(Vector3(0.0, 0.972, 0.215), Vector3(0.055, 0.055, 0.055), Paint.IRON.lightened(0.1), 6)


# An old traffic light on its pole: a dark box with red, amber and green glass one under another, each with a hood. It never
# shines.
static func _traffic_light(blocks: Blocks) -> void:
	var size := Vector3(0.3, 0.8, 0.25)
	# No taller, or with a roof over it, at Bert's on his plinth or at the stop, the red's cut off (see cutaway.gdshaderinc).
	var high := 1.76
	var middle := Vector3(0.0, high - size.y / 2.0, 0.065)
	blocks.box(Vector3(0.0, 0.025, 0.0), Vector3(0.34, 0.05, 0.34), CONCRETE)
	blocks.tube(Vector3(0.0, 0.05, 0.04), high - size.y - 0.03, 0.04, 0.04, Paint.STEEL, 8)
	blocks.tube(Vector3(0.0, 0.05, 0.04), 0.05, 0.075, 0.075, Paint.STEEL.darkened(0.2), 8)
	blocks.box(middle, size, SIGNAL)
	blocks.box(middle + Vector3(0.0, size.y / 2.0 - 0.015, 0.0), Vector3(size.x + 0.02, 0.03, size.z), SIGNAL.lightened(0.12))
	var front := middle.z - size.z / 2.0
	var face := Basis(Vector3.RIGHT, -PI / 2.0)
	for i in 3:
		var lens := Vector3(0.0, middle.y + (1 - i) * 0.25, front)
		blocks.tube(lens, 0.012, 0.106, 0.106, SIGNAL.lightened(0.16), 12, face)
		# The red and green a bit brighter than the glass is, or they read black in the shade of their hoods.
		blocks.tube(lens + Vector3(0.0, 0.0, -0.012), 0.01, 0.092, 0.092, Color(SIGNAL_GLASS[i] * [1.4, 1.05, 1.4][i], 1.0), 12, face)
		# Its hood, over the top and part way down each side.
		for j in 5:
			var angle := PI / 2.0 + (j - 2) * 0.6
			blocks.box(lens + Vector3(cos(angle), sin(angle), 0.0) * 0.107 + Vector3(0.0, 0.0, -0.032), Vector3(0.068, 0.012, 0.064), SIGNAL.lightened(0.1),
				Basis(Vector3.BACK, angle - PI / 2.0))


# A round red pillar box with a domed cap, a dark slot under a lip, and a cream plate with nothing on it.
static func _post_box(blocks: Blocks) -> void:
	# A bit lighter than the phone box, as a round thing shows more of its shaded side.
	var red := PHONE_RED.lightened(0.14)
	blocks.tube(Vector3.ZERO, 0.09, 0.225, 0.225, Color("2a2438"), 12)
	blocks.tube(Vector3(0.0, 0.09, 0.0), 0.86, 0.2, 0.2, red, 12)
	blocks.tube(Vector3(0.0, 0.09, 0.0), 0.035, 0.215, 0.215, red.darkened(0.12), 12)
	# The cap: a wide brim, then the dome.
	blocks.tube(Vector3(0.0, 0.95, 0.0), 0.05, 0.235, 0.235, red.darkened(0.12), 12)
	blocks.loft([[0.0, 0.22, 0.22], [0.05, 0.2, 0.2], [0.1, 0.145, 0.145], [0.135, 0.075, 0.075], [0.15, 0.03, 0.03]], red, Vector3(0.0, 1.0, 0.0))
	var front := -0.2 * cos(PI / 12.0)
	blocks.box(Vector3(0.0, 0.8, front), Vector3(0.19, 0.045, 0.02), Color("2a2438"))
	blocks.box(Vector3(0.0, 0.835, front - 0.005), Vector3(0.22, 0.022, 0.045), red.darkened(0.12))
	blocks.box(Vector3(0.0, 0.64, front), Vector3(0.16, 0.13, 0.016), Paint.CHINA)
	# The door it was emptied from, and its lock.
	blocks.box(Vector3(0.0, 0.35, front), Vector3(0.18, 0.32, 0.012), red.darkened(0.16))
	blocks.box(Vector3(0.055, 0.37, front - 0.008), Vector3(0.024, 0.036, 0.01), BELL_BRASS)


# A railway crossing sign: two white boards edged in red, crossed on a steel post.
static func _crossing_sign(blocks: Blocks) -> void:
	# No taller, as for the traffic light above.
	var middle := 1.37
	var post := 1.62
	var board := Vector2(0.94, 0.16)
	blocks.box(Vector3(0.0, post / 2.0, 0.03), Vector3(0.055, post, 0.045), Paint.STEEL)
	for i in 2:
		var lean := Basis(Vector3.BACK, PI / 4.0 if i == 0 else -PI / 4.0)
		var at := Vector3(0.0, middle, -0.002 - i * 0.022)
		blocks.box(at, Vector3(board.x, board.y, 0.016), CROSSING_RED, lean)
		blocks.box(at + Vector3(0.0, 0.0, -0.004), Vector3(board.x - 0.05, board.y - 0.055, 0.016), CROSSING_WHITE, lean)
	blocks.box(Vector3(0.0, middle, -0.038), Vector3(0.035, 0.035, 0.008), Paint.STEEL.darkened(0.2))


# A cane cutter's lunch tin: a domed lid like a little loaf, a catch, a wire handle, and one side knocked in.
static func _lunch_tin(blocks: Blocks) -> void:
	var half := Vector2(0.135, 0.08)
	blocks.box(Vector3(0.0, 0.045, 0.0), Vector3(half.x * 2.0, 0.09, half.y * 2.0), TIN)
	blocks.box(Vector3(0.0, 0.088, 0.0), Vector3(half.x * 2.0 + 0.012, 0.014, half.y * 2.0 + 0.012), TIN.darkened(0.25))
	# The lid's dome, a step at a time.
	for step in [[0.108, 0.98, 0.03], [0.128, 0.8, 0.02], [0.142, 0.5, 0.014]]:
		blocks.box(Vector3(0.0, step[0], 0.0), Vector3(half.x * 2.0, step[2], half.y * 2.0 * step[1]), TIN.lightened(0.08))
	for x in [-0.05, 0.05]:
		_rod(blocks, Vector3(x, 0.145, 0.0), Vector3(x * 0.9, 0.175, 0.0), 0.012, Paint.IRON.darkened(0.3))
	_rod(blocks, Vector3(-0.045, 0.176, 0.0), Vector3(0.045, 0.176, 0.0), 0.014, Paint.IRON.darkened(0.3), 0.014)
	blocks.box(Vector3(0.0, 0.085, -half.y - 0.006), Vector3(0.03, 0.04, 0.008), BuildLook.BRASS)
	# The dent, dark where it goes in and light along its lower lip.
	blocks.box(Vector3(0.075, 0.045, -half.y - 0.001), Vector3(0.06, 0.035, 0.004), TIN.darkened(0.35))
	blocks.box(Vector3(0.075, 0.025, -half.y - 0.002), Vector3(0.06, 0.008, 0.004), TIN.lightened(0.25))


# A fruit crate of thin slats with the dark showing between them, a faded orange label on each end, and a pineapple's top
# sticking out.
static func _fruit_crate(blocks: Blocks) -> void:
	var half := Vector2(0.245, 0.165)
	var high := 0.3
	blocks.box(Vector3(0.0, high * 0.42, 0.0), Vector3(half.x * 2.0 - 0.03, high * 0.84, half.y * 2.0 - 0.03), Paint.TIMBER.darkened(0.62))
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			blocks.box(Vector3(x * (half.x - 0.025), high / 2.0, z * (half.y - 0.025)), Vector3(0.04, high, 0.04), Paint.TIMBER_SHADE)
	for i in 3:
		var y := 0.045 + i * 0.105
		for side in [-1.0, 1.0]:
			blocks.box(Vector3(0.0, y, side * (half.y - 0.006)), Vector3(half.x * 2.0, 0.07, 0.012), Paint.TIMBER.lightened(0.12 if i == 1 else 0.05))
			blocks.box(Vector3(side * (half.x - 0.006), y, 0.0), Vector3(0.012, 0.07, half.y * 2.0 - 0.024), Paint.TIMBER)
	for side in [-1.0, 1.0]:
		blocks.box(Vector3(side * (half.x + 0.001), 0.15, 0.0), Vector3(0.006, 0.15, 0.22), FRUIT_LABEL)
		blocks.box(Vector3(side * (half.x + 0.0025), 0.15, 0.0), Vector3(0.006, 0.05, 0.22), FRUIT_LABEL.lightened(0.35))
	# The shoulders of a pineapple, and its leaves, spiky and leaning out.
	var top := Vector3(0.06, 0.25, 0.0)
	blocks.lump(top, Vector3(0.16, 0.1, 0.16), Color("dfae3e"), 8)
	for i in 11:
		var is_tall := i < 5
		var out := 0.3 if is_tall else 0.95
		var way := Basis(Vector3.UP, i * TAU / 5.0 + 0.3 if is_tall else i * TAU / 6.0) * Basis(Vector3.RIGHT, -out)
		blocks.tube(top + Vector3(0.0, 0.03, 0.0), 0.16 if is_tall else 0.13, 0.032, 0.005, FRONDS[i % 2].lightened(0.2), 4, way)


# A brown leather suitcase stood up, with two pale straps round it, brass corners and a handle on top.
static func _suitcase(blocks: Blocks) -> void:
	# Lighter than the leather is, or it reads black out of the sun.
	var leather := SUITCASE.lightened(0.28)
	var size := Vector3(0.56, 0.36, 0.17)
	blocks.box(Vector3(0.0, size.y / 2.0, 0.0), size, leather)
	# Where its two halves shut.
	blocks.box(Vector3(0.0, size.y / 2.0 + 0.002, 0.0), Vector3(size.x + 0.006, size.y + 0.004, 0.014), leather.darkened(0.4))
	for x in [-0.15, 0.15]:
		blocks.box(Vector3(x, size.y / 2.0 + 0.004, 0.0), Vector3(0.05, size.y + 0.008, size.z + 0.014), SUITCASE_STRAP)
		blocks.box(Vector3(x, size.y * 0.72, -size.z / 2.0 - 0.009), Vector3(0.062, 0.045, 0.008), BELL_BRASS)
	for x in [-1.0, 1.0]:
		for y in [0.025, size.y - 0.02]:
			blocks.box(Vector3(x * (size.x / 2.0 - 0.02), y, 0.0), Vector3(0.05, 0.05, size.z + 0.01), BELL_BRASS)
	for x in [-0.06, 0.06]:
		blocks.box(Vector3(x, size.y + 0.02, 0.0), Vector3(0.022, 0.045, 0.03), leather.darkened(0.35))
	blocks.box(Vector3(0.0, size.y + 0.046, 0.0), Vector3(0.142, 0.024, 0.034), leather.darkened(0.35))


# A tin toy truck side on along x, front to -x as the bike's is: a red cab and bonnet, a blue tray, and four black wheels.
static func _tin_truck(blocks: Blocks) -> void:
	var axle := Basis(Vector3.RIGHT, PI / 2.0)
	for x in [-0.11, 0.11]:
		for z in [-0.085, 0.057]:
			blocks.tube(Vector3(x, 0.037, z), 0.028, 0.037, 0.037, Color("2a2438"), 10, axle)
		for z in [-0.0875, 0.0855]:
			blocks.tube(Vector3(x, 0.037, z), 0.002, 0.015, 0.015, Paint.STEEL, 8, axle)
	blocks.box(Vector3(0.0, 0.05, 0.0), Vector3(0.37, 0.022, 0.1), Paint.IRON.darkened(0.4))
	# The bonnet, with its lamps, then the cab and its windows.
	blocks.box(Vector3(-0.152, 0.085, 0.0), Vector3(0.075, 0.06, 0.12), TOY_RED)
	blocks.box(Vector3(-0.191, 0.08, 0.0), Vector3(0.006, 0.035, 0.06), Paint.STEEL)
	for z in [-0.045, 0.045]:
		blocks.box(Vector3(-0.191, 0.09, z), Vector3(0.008, 0.022, 0.022), Paint.CHINA)
	blocks.box(Vector3(-0.066, 0.125, 0.0), Vector3(0.105, 0.14, 0.14), TOY_RED)
	blocks.box(Vector3(-0.066, 0.197, 0.0), Vector3(0.115, 0.01, 0.15), TOY_RED.darkened(0.15))
	blocks.box(Vector3(-0.119, 0.158, 0.0), Vector3(0.004, 0.045, 0.11), GoodsLook.GLASS)
	blocks.box(Vector3(-0.07, 0.158, 0.0), Vector3(0.06, 0.045, 0.144), GoodsLook.GLASS)
	# The tray, open at the top.
	blocks.box(Vector3(0.09, 0.072, 0.0), Vector3(0.195, 0.022, 0.15), CRATE.darkened(0.2))
	for z in [-0.069, 0.069]:
		blocks.box(Vector3(0.09, 0.108, z), Vector3(0.195, 0.06, 0.012), CRATE)
	for x in [-0.0015, 0.1815]:
		blocks.box(Vector3(x, 0.108, 0.0), Vector3(0.012, 0.06, 0.15), CRATE)


# An old black typewriter: three rows of cream keys climbing to the back, and a roller across the top with a sheet in it.
static func _typewriter(blocks: Blocks) -> void:
	blocks.box(Vector3(0.0, 0.02, 0.0), Vector3(0.38, 0.04, 0.33), TYPEWRITER)
	# Its sides and the hump the letters fly up from.
	for x in [-0.18, 0.18]:
		blocks.box(Vector3(x, 0.07, 0.055), Vector3(0.03, 0.11, 0.2), TYPEWRITER)
	blocks.box(Vector3(0.0, 0.075, 0.075), Vector3(0.35, 0.09, 0.13), TYPEWRITER.lightened(0.06))
	blocks.box(Vector3(0.0, 0.1205, 0.05), Vector3(0.2, 0.004, 0.05), Paint.STEEL.darkened(0.3))
	for row in 3:
		var at := Vector3(0.0, 0.043 + row * 0.02, -0.132 + row * 0.048)
		blocks.box(at + Vector3(0.0, -0.012, 0.004), Vector3(0.33, 0.022, 0.05), TYPEWRITER.lightened(0.03))
		for i in 7:
			blocks.box(at + Vector3((i - 3) * 0.045 + (row - 1) * 0.008, 0.006, 0.0), Vector3(0.03, 0.014, 0.028), Paint.CHINA)
	# The roller, its knobs and the arm that sends it back.
	var along := Basis(Vector3.BACK, -PI / 2.0)
	var roller := Vector3(0.0, 0.145, 0.105)
	blocks.tube(roller + Vector3(-0.185, 0.0, 0.0), 0.37, 0.026, 0.026, TYPEWRITER.lightened(0.18), 10, along)
	for x in [-0.215, 0.185]:
		blocks.tube(roller + Vector3(x, 0.0, 0.0), 0.03, 0.022, 0.022, Paint.STEEL, 8, along)
	_rod(blocks, roller + Vector3(0.18, 0.01, -0.01), roller + Vector3(0.2, 0.03, -0.09), 0.012, Paint.STEEL)
	# The sheet, up behind the roller and leaning back.
	blocks.box(Vector3(0.0, 0.176, 0.138), Vector3(0.24, 0.1, 0.006), Paint.CHINA, Basis(Vector3.RIGHT, 0.3))


# A blue milk crate: a frame of bars round an open middle.
static func _milk_crate(blocks: Blocks) -> void:
	var half := 0.21
	var high := 0.3
	blocks.box(Vector3(0.0, 0.0125, 0.0), Vector3(half * 2.0, 0.025, half * 2.0), CRATE.darkened(0.15))
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			blocks.box(Vector3(x * (half - 0.02), high / 2.0, z * (half - 0.02)), Vector3(0.04, high, 0.04), CRATE)
	for y in [0.1, 0.19, high - 0.02]:
		var thick := 0.04 if y > 0.2 else 0.022
		for side in [-1.0, 1.0]:
			blocks.box(Vector3(0.0, y, side * (half - 0.01)), Vector3(half * 2.0, thick, 0.02), CRATE)
			blocks.box(Vector3(side * (half - 0.01), y, 0.0), Vector3(0.02, thick, half * 2.0), CRATE.darkened(0.08))
	for along in [-0.1, 0.0, 0.1]:
		for side in [-1.0, 1.0]:
			blocks.box(Vector3(along, high / 2.0, side * (half - 0.01)), Vector3(0.02, high - 0.02, 0.02), CRATE)
			blocks.box(Vector3(side * (half - 0.01), high / 2.0, along), Vector3(0.02, high - 0.02, 0.02), CRATE.darkened(0.08))


# White enamel with a blue rim and handle, chipped, the spout to one side and the handle the other.
static func _enamel_jug(blocks: Blocks) -> void:
	blocks.tube(Vector3.ZERO, 0.015, 0.1, 0.1, ENAMEL, 12)
	blocks.tube(Vector3(0.0, 0.015, 0.0), 0.17, 0.1, 0.082, JUG, 12)
	blocks.tube(Vector3(0.0, 0.185, 0.0), 0.025, 0.086, 0.09, ENAMEL, 12)
	_rod(blocks, Vector3(-0.07, 0.19, 0.0), Vector3(-0.13, 0.22, 0.0), 0.04, JUG)
	blocks.box(Vector3(0.11, 0.16, 0.0), Vector3(0.06, 0.022, 0.022), ENAMEL)
	blocks.box(Vector3(0.135, 0.11, 0.0), Vector3(0.022, 0.1, 0.022), ENAMEL)
	blocks.box(Vector3(0.11, 0.06, 0.0), Vector3(0.05, 0.022, 0.022), ENAMEL)
	for chip in [Vector3(0.03, 0.06, -0.097), Vector3(-0.05, 0.14, -0.08), Vector3(0.06, 0.17, -0.06)]:
		blocks.box(chip, Vector3(0.022, 0.02, 0.006), Color("2a2438"), Basis(Vector3.UP, atan2(-chip.x, -chip.z)))


# A square kero tin, rusting, with a blank label panel, its cap and a wire handle.
static func _kero_tin(blocks: Blocks) -> void:
	blocks.box(Vector3(0.0, 0.16, 0.0), Vector3(0.22, 0.32, 0.22), TIN)
	blocks.box(Vector3(0.0, 0.325, 0.0), Vector3(0.235, 0.012, 0.235), TIN.darkened(0.15))
	blocks.box(Vector3(0.0, 0.17, -0.112), Vector3(0.17, 0.18, 0.004), Color("a8473a"))
	blocks.box(Vector3(0.0, 0.2, -0.115), Vector3(0.17, 0.025, 0.004), Paint.CHINA)
	for rust in [Vector3(0.07, 0.05, 0.05), Vector3(-0.06, 0.28, 0.04), Vector3(0.08, 0.27, 0.03)]:
		blocks.box(Vector3(rust.x, rust.y, -0.113), Vector3(rust.z, rust.z * 0.8, 0.004), RUST)
	blocks.tube(Vector3(0.06, 0.33, 0.06), 0.035, 0.025, 0.025, Paint.STEEL, 8)
	for x in [-0.08, 0.08]:
		blocks.box(Vector3(x, 0.36, 0.0), Vector3(0.012, 0.06, 0.012), Paint.STEEL)
	blocks.box(Vector3(0.0, 0.39, 0.0), Vector3(0.17, 0.014, 0.014), Paint.STEEL)


# A round brown teapot, its spout to one side and its handle the other, with a knob on its lid.
static func _teapot(blocks: Blocks) -> void:
	# Lighter than its glaze, or it reads black out of the sun.
	var brown := TEAPOT.lightened(0.3)
	blocks.tube(Vector3.ZERO, 0.02, 0.06, 0.065, brown.darkened(0.25), 10)
	blocks.lump(Vector3(0.0, 0.11, 0.0), Vector3(0.2, 0.19, 0.2), brown, 10)
	blocks.tube(Vector3(0.0, 0.19, 0.0), 0.018, 0.062, 0.055, brown.lightened(0.14), 10)
	blocks.tube(Vector3(0.0, 0.208, 0.0), 0.014, 0.05, 0.022, brown.lightened(0.14), 10)
	blocks.lump(Vector3(0.0, 0.24, 0.0), Vector3(0.038, 0.036, 0.038), brown.lightened(0.14), 7)
	_rod(blocks, Vector3(-0.075, 0.09, 0.0), Vector3(-0.115, 0.14, 0.0), 0.036, brown, 0.01)
	_rod(blocks, Vector3(-0.115, 0.14, 0.0), Vector3(-0.134, 0.188, 0.0), 0.026, brown.lightened(0.14), 0.01)
	var loop := [Vector3(0.08, 0.165, 0.0), Vector3(0.122, 0.17, 0.0), Vector3(0.138, 0.13, 0.0), Vector3(0.122, 0.085, 0.0), Vector3(0.085, 0.075, 0.0)]
	for i in loop.size() - 1:
		_rod(blocks, loop[i], loop[i + 1], 0.02, brown.lightened(0.14), 0.01)


# A steel hubcap on its edge, leaning back on a small block, with a raised middle and a dark ring round it.
static func _hubcap(blocks: Blocks) -> void:
	var radius := 0.2
	var face := Basis(Vector3.RIGHT, -PI / 2.0)
	var from := blocks.size()
	# Each a little prouder than the last, made facing -z with its lowest edge at 0, 0.
	var middle := Vector3(0.0, radius * cos(PI / 16.0), 0.0)
	blocks.tube(middle, 0.012, radius, radius, Paint.STEEL.darkened(0.12), 16, face)
	blocks.tube(middle + Vector3(0.0, 0.0, -0.012), 0.008, 0.17, 0.16, Paint.STEEL.lightened(0.15), 16, face)
	blocks.tube(middle + Vector3(0.0, 0.0, -0.02), 0.003, 0.115, 0.115, Color("2a2438"), 14, face)
	blocks.tube(middle + Vector3(0.0, 0.0, -0.023), 0.022, 0.078, 0.045, Paint.STEEL.lightened(0.3), 12, face)
	blocks.turn_from(from, Basis(Vector3.RIGHT, deg_to_rad(HUBCAP_LEAN)), Vector3(0.0, 0.0, -0.042))
	blocks.box(Vector3(0.0, 0.035, 0.03), Vector3(0.14, 0.07, 0.05), Paint.TIMBER)


# A green glass cordial bottle: straight sides, a narrow neck with a lip, and its cork.
static func _cordial_bottle(blocks: Blocks) -> void:
	blocks.tube(Vector3.ZERO, 0.02, 0.058, 0.062, CORDIAL_GLASS.darkened(0.25), 10)
	blocks.tube(Vector3(0.0, 0.02, 0.0), 0.15, 0.062, 0.062, CORDIAL_GLASS, 10)
	blocks.tube(Vector3(0.0, 0.17, 0.0), 0.045, 0.062, 0.024, CORDIAL_GLASS.lightened(0.1), 10)
	blocks.tube(Vector3(0.0, 0.215, 0.0), 0.06, 0.024, 0.021, CORDIAL_GLASS, 8)
	blocks.tube(Vector3(0.0, 0.27, 0.0), 0.018, 0.029, 0.029, CORDIAL_GLASS.lightened(0.15), 8)
	blocks.tube(Vector3(0.0, 0.288, 0.0), 0.032, 0.019, 0.022, CORK, 8)
	# Where it catches the light.
	blocks.box(Vector3(0.022, 0.1, -0.0585), Vector3(0.014, 0.11, 0.004), CORDIAL_GLASS.lightened(0.45))


# An old fishing reel side on: a steel spool with its line still on, a short foot, and a little crank with a cream knob.
static func _fishing_reel(blocks: Blocks) -> void:
	var middle := Vector3(0.0, 0.092, 0.0)
	var face := Basis(Vector3.RIGHT, -PI / 2.0)
	blocks.box(Vector3(0.0, 0.007, 0.0), Vector3(0.17, 0.014, 0.034), Paint.IRON.darkened(0.3))
	blocks.box(Vector3(0.0, 0.025, 0.0), Vector3(0.05, 0.03, 0.03), Paint.IRON.darkened(0.3))
	blocks.tube(middle + Vector3(0.0, 0.0, 0.04), 0.012, 0.068, 0.068, Paint.STEEL.darkened(0.15), 12, face)
	blocks.tube(middle + Vector3(0.0, 0.0, 0.028), 0.05, 0.054, 0.054, ROPE, 12, face)
	blocks.tube(middle + Vector3(0.0, 0.0, -0.022), 0.012, 0.068, 0.068, Paint.STEEL.lightened(0.1), 12, face)
	blocks.tube(middle + Vector3(0.0, 0.0, -0.034), 0.003, 0.04, 0.04, Paint.STEEL.darkened(0.3), 10, face)
	var end := middle + Vector3(-0.048, 0.026, -0.042)
	_rod(blocks, middle + Vector3(0.0, 0.0, -0.042), end, 0.016, Color("2a2438"), 0.016)
	blocks.tube(end + Vector3(0.0, 0.0, -0.002), 0.014, 0.013, 0.013, Paint.CHINA, 8, face)


# An empty gilt frame round a bare dark back, propped on its strut.
static func _picture_frame(blocks: Blocks) -> void:
	var wide := 0.39
	var high := 0.49
	var rail := 0.055
	var from := blocks.size()
	blocks.box(Vector3(0.0, high / 2.0, 0.004), Vector3(wide - 0.04, high - 0.04, 0.012), FRAME_BACK.lightened(0.22))
	for side in [-1.0, 1.0]:
		blocks.box(Vector3(side * (wide - rail) / 2.0, high / 2.0, 0.0), Vector3(rail, high, 0.026), GILT)
		blocks.box(Vector3(0.0, high / 2.0 + side * (high - rail) / 2.0, 0.0), Vector3(wide - rail * 2.0, rail, 0.026), GILT.lightened(0.1))
		# A lighter bead round the inside.
		blocks.box(Vector3(side * (wide / 2.0 - rail), high / 2.0, -0.011), Vector3(0.012, high - rail * 2.0, 0.012), GILT.lightened(0.35))
		blocks.box(Vector3(0.0, high / 2.0 + side * (high / 2.0 - rail), -0.011), Vector3(wide - rail * 2.0, 0.012, 0.012), GILT.lightened(0.35))
	var lean := Basis(Vector3.RIGHT, deg_to_rad(FRAME_LEAN))
	var foot := Vector3(0.0, 0.002, -0.04)
	blocks.turn_from(from, lean, foot)
	_rod(blocks, foot + lean * Vector3(0.0, high * 0.6, 0.015), Vector3(0.0, 0.012, 0.047), 0.02, FRAME_BACK)


static func _table(blocks: Blocks) -> void:
	var top: float = TOPS.town_table
	blocks.box(Vector3(0.0, top - 0.03, 0.0), Vector3(1.86, 0.06, 0.82), Paint.SLATS)
	for x in [-0.84, 0.84]:
		for z in [-0.34, 0.34]:
			blocks.box(Vector3(x, (top - 0.06) / 2.0, z), Vector3(0.08, top - 0.06, 0.08), Paint.TIMBER)
	blocks.box(Vector3(0.0, 0.2, 0.0), Vector3(1.7, 0.04, 0.6), Paint.TIMBER_SHADE)


static func _shelf(blocks: Blocks) -> void:
	var top: float = TOPS.town_shelf
	for x in [-0.92, 0.92]:
		for z in [-0.3, 0.3]:
			blocks.box(Vector3(x, (top + 0.05) / 2.0, z), Vector3(0.08, top + 0.05, 0.08), Paint.TIMBER)
	for y in [0.4, top]:
		blocks.box(Vector3(0.0, y - 0.03, 0.0), Vector3(1.9, 0.06, 0.7), Paint.SLATS)
		blocks.box(Vector3(0.0, y - 0.03, -0.35), Vector3(1.9, 0.08, 0.03), Paint.CUT_WOOD)
	blocks.box(Vector3(0.0, 0.1, 0.0), Vector3(1.8, 0.04, 0.6), Paint.TIMBER_SHADE)


# A low 2x1 plinth: four boards along it, in turn light and shaded, with dark gaps between them.
static func _plinth(blocks: Blocks) -> void:
	var top: float = TOPS.town_floor
	var board := 0.04
	blocks.box(Vector3(0.0, (top - board) / 2.0, 0.0), Vector3(1.88, top - board, 0.86), Paint.TIMBER_SHADE.darkened(0.45))
	for i in 4:
		blocks.box(Vector3(0.0, top - board / 2.0, -0.33 + i * 0.22), Vector3(1.94, board, 0.15), Paint.SLATS if i % 2 == 0 else Paint.SLATS_SHADE)


# Ray's valve radio, its feet at foot, by times as big, its front to -z before it's turned. Its build, its hand and its storage
# slot all draw it here, as GoodsLook.radio draws the wireless.
static func valve_radio(blocks: Blocks, foot: Vector3, by := 1.0, turn := Basis.IDENTITY) -> void:
	var at := func(spot: Vector3) -> Vector3: return foot + turn * (spot * by)
	var put := func(middle: Vector3, size: Vector3, color: Color) -> void:
		blocks.box(at.call(middle), size * by, color, turn)
	var rod := func(a: Vector3, b: Vector3, thick: float, color: Color) -> void:
		_rod(blocks, at.call(a), at.call(b), thick * by, color, thick * by)
	# Facing out of the front.
	var out := turn * Basis(Vector3.RIGHT, -PI / 2.0)
	var disc := func(middle: Vector3, thick: float, radius: float, color: Color) -> void:
		blocks.tube(at.call(middle), thick * by, radius * by, radius * by, color, 10, out)
	var deep := VALVE_DEEP
	var front := -deep / 2.0
	for x in [-0.18, 0.18]:
		for z in [-0.075, 0.075]:
			put.call(Vector3(x, 0.015, z), Vector3(0.05, 0.03, 0.05), VALVE_EDGE)
	# The case, between a dark plinth and a dark band at its shoulder.
	var low := 0.06
	var band := VALVE_SHOULDER - 0.025
	put.call(Vector3(0.0, low - 0.015, 0.0), Vector3(VALVE_SIZE.x, 0.03, deep), VALVE_EDGE)
	put.call(Vector3(0.0, (low + band) / 2.0, 0.0), Vector3(VALVE_SIZE.x - 0.02, band - low, deep), VALVE_WOOD)
	put.call(Vector3(0.0, (band + VALVE_SHOULDER) / 2.0, 0.0), Vector3(VALVE_SIZE.x, VALVE_SHOULDER - band, deep), VALVE_EDGE)
	# The arched top.
	var from := blocks.size()
	blocks.loft(VALVE_ARCH.map(func(ring: Vector2) -> Array: return [(VALVE_SHOULDER + ring.x) * by, ring.y * by, deep / 2.0 * by]), VALVE_WOOD)
	blocks.turn_from(from, turn, foot)
	# The cloth in the arch, framed in the darker timber, with three fret bars across it.
	var cloth := []
	for side in [1.0, -1.0]:
		var edge: Array = VALVE_CLOTH_EDGE.duplicate() if side > 0.0 else VALVE_CLOTH_EDGE.slice(0, -1)
		if side < 0.0:
			edge.reverse()
		for point: Vector2 in edge:
			cloth.append(at.call(Vector3(side * point.y, point.x, front - 0.0025)))
	blocks.face(cloth, turn * Vector3.FORWARD, VALVE_CLOTH)
	var frame: Array = VALVE_CLOTH_EDGE.map(func(point: Vector2) -> Vector2: return point + Vector2(0.006, 0.014))
	for side in [-1.0, 1.0]:
		for i in frame.size() - 1:
			rod.call(Vector3(side * frame[i].y, frame[i].x, front - 0.004), Vector3(side * frame[i + 1].y, frame[i + 1].x, front - 0.004), 0.016, VALVE_EDGE)
	rod.call(Vector3(-frame[0].y, frame[0].x, front - 0.004), Vector3(frame[0].y, frame[0].x, front - 0.004), 0.016, VALVE_EDGE)
	rod.call(Vector3(0.0, 0.36, front - 0.007), Vector3(0.0, 0.525, front - 0.007), 0.02, VALVE_WOOD)
	for x in [-1.0, 1.0]:
		rod.call(Vector3(x * 0.07, 0.36, front - 0.007), Vector3(x * 0.035, 0.505, front - 0.007), 0.02, VALVE_WOOD)
	# The amber dial in a dark surround, with its needle.
	put.call(Vector3(VALVE_DIAL.x, VALVE_DIAL.y, (VALVE_DIAL.z + 0.003 + front) / 2.0), Vector3(0.33, 0.1, front - VALVE_DIAL.z - 0.003), VALVE_EDGE)
	put.call(VALVE_DIAL, Vector3(0.3, 0.07, 0.006), VALVE_AMBER)
	put.call(VALVE_DIAL + Vector3(-0.04, 0.0, -0.0075), Vector3(0.012, 0.064, 0.003), NEEDLE)
	# Two knobs under it.
	for x in [-0.11, 0.11]:
		disc.call(Vector3(x, 0.1, front), 0.016, 0.03, VALVE_EDGE.darkened(0.25))
		disc.call(Vector3(x, 0.1, front - 0.016), 0.004, 0.012, VALVE_WOOD)


# A folding camp chair: green canvas slung on a steel frame, the legs crossed each side, arm rests and a cup ring in the right
# one, as whoever sits in it has it.
static func _camp_chair(blocks: Blocks) -> void:
	var top: float = SEAT_TOPS.camp_chair
	var steel := Paint.STEEL
	var thick := 0.025
	for x in [-0.23, 0.23]:
		# The crossed legs.
		_rod(blocks, Vector3(x, 0.015, -0.2), Vector3(x, top - 0.02, 0.17), thick, steel)
		_rod(blocks, Vector3(x, 0.015, 0.17), Vector3(x, top - 0.02, -0.2), thick, steel)
		# The rails the seat hangs from, the back's uprights and the arm.
		_rod(blocks, Vector3(x, top - 0.015, -0.21), Vector3(x, top - 0.015, 0.18), thick, steel, thick)
		_rod(blocks, Vector3(x, top - 0.02, 0.17), Vector3(x, 0.8, 0.33), thick, steel, thick)
		_rod(blocks, Vector3(x, top - 0.015, -0.19), Vector3(x, 0.5, -0.17), thick, steel)
		blocks.box(Vector3(x * 1.04, 0.51, 0.02), Vector3(0.06, 0.03, 0.42), CANVAS_GREEN)
	# The seat sags a little in the middle.
	for side in [-1.0, 1.0]:
		blocks.box(Vector3(side * 0.11, top - 0.03, -0.015), Vector3(0.23, 0.03, 0.37), CANVAS_GREEN, Basis(Vector3.BACK, side * 0.12))
	# The back leans well back, so it catches the sky.
	var lean := Basis(Vector3.RIGHT, atan2(0.16, 0.48))
	blocks.box(Vector3(0.0, 0.57, 0.24), Vector3(0.44, 0.36, 0.03), CANVAS_GREEN, lean)
	# The cup ring, on the right arm's front end.
	blocks.tube(Vector3(0.29, 0.49, -0.12), 0.035, 0.05, 0.05, steel, 10)
	blocks.tube(Vector3(0.29, 0.492, -0.12), 0.035, 0.036, 0.036, Color("2a2438"), 10)


# Bunting: a line of flags between two thin poles at the ends of its tiles, sagging in the middle, the flags in turn.
static func _bunting(blocks: Blocks) -> void:
	var end := BUNTING_END
	var tied := BUNTING_HIGH - 0.06
	for x in [-end, end]:
		blocks.box(Vector3(x, BUNTING_HIGH / 2.0, 0.0), Vector3(0.04, BUNTING_HIGH, 0.04), Paint.TIMBER)
		blocks.box(Vector3(x, 0.03, 0.0), Vector3(0.1, 0.06, 0.1), Paint.TIMBER_SHADE)
	flags(blocks, Vector3(-end, tied, 0.0), Vector3(end, tied, 0.0), BUNTING_SAG, PENNANTS)


# A line of many pennants, their colours in turn, from one end to the other and sagging this far in the middle. The pennants
# and the line are as big as there's room for, so a longer line with bigger gaps has bigger flags. The first bare units of the
# line have none.
static func flags(blocks: Blocks, from: Vector3, to: Vector3, sag: float, many: int, bare := 0.0, line := BUNTING_LINE) -> void:
	var on_line := func(share: float) -> Vector3: return from.lerp(to, share) + Vector3.DOWN * sag * (1.0 - pow(share * 2.0 - 1.0, 2.0))
	var long := from.distance_to(to)
	var each := (long - bare) / many
	var at := func(flag: float) -> Vector3: return on_line.call((bare + flag * each) / long)
	var thick := each * PENNANT_LINE
	var pieces := 12
	for i in pieces:
		_rod(blocks, on_line.call(float(i) / pieces), on_line.call(float(i + 1) / pieces), thick, line, thick)
	var out := Vector3.UP.cross(to - from).normalized()
	for i in many:
		var corners := [at.call(i + 0.5 - PENNANT.x), at.call(i + 0.5 + PENNANT.x), at.call(i + 0.5) + Vector3.DOWN * each * PENNANT.y]
		var color: Color = BUNTING[i % BUNTING.size()]
		blocks.face(corners, out, color)
		blocks.face(corners, -out, color.darkened(0.08))


# A canvas awning on four poles, higher at the front, with a red stripe and a scalloped valance along its front edge and a
# guy rope from each front pole to a peg.
static func _awning(blocks: Blocks) -> void:
	var x := 0.9
	var front := -0.36
	var back := 0.4
	for side in [-x, x]:
		blocks.box(Vector3(side, AWNING_FRONT / 2.0, front), Vector3(0.05, AWNING_FRONT, 0.05), Paint.TIMBER)
		blocks.box(Vector3(side, AWNING_BACK / 2.0, back), Vector3(0.05, AWNING_BACK, 0.05), Paint.TIMBER)
	# The sheet, sloping from the front poles' tops down to the back's, a little past them each way.
	var drop := Vector3(0.0, AWNING_BACK - AWNING_FRONT, back - front)
	var slope := Basis(Vector3.RIGHT, atan2(-drop.y, drop.z))
	var on_sheet := func(across: float, along: float, up := 0.0) -> Vector3:
		return Vector3(across, AWNING_FRONT + 0.02, front) + drop.normalized() * along + slope * Vector3.UP * up
	var long := drop.length() + 0.1
	blocks.box(on_sheet.call(0.0, long / 2.0 - 0.06), Vector3(x * 2.0 + 0.1, 0.025, long), CANVAS, slope)
	blocks.box(on_sheet.call(0.0, 0.0, 0.004), Vector3(x * 2.0 + 0.1, 0.025, 0.12), STRIPE, slope)
	for i in 5:
		var across: float = (i - 2) * (x * 2.0 + 0.1) / 5.0
		blocks.box(Vector3(across, AWNING_FRONT - 0.05, front - 0.06), Vector3(0.34, 0.12, 0.03), STRIPE if i % 2 == 0 else CANVAS)
		blocks.box(Vector3(across, AWNING_FRONT - 0.13, front - 0.06), Vector3(0.2, 0.06, 0.03), STRIPE if i % 2 == 0 else CANVAS)
	for side in [-1.0, 1.0]:
		var peg := Vector3(side * 0.98, 0.03, -0.47)
		_rod(blocks, Vector3(side * x, AWNING_FRONT - 0.05, front), peg, 0.012, ROPE)
		blocks.box(peg, Vector3(0.03, 0.06, 0.03), Paint.TIMBER_SHADE)


# A glazed pot, wider at the top, with seven fronds arching out of it and drooping.
static func _fern(blocks: Blocks) -> void:
	var rim := 0.2
	blocks.tube(Vector3.ZERO, rim, 0.09, 0.12, POT_GLAZE, 10)
	blocks.tube(Vector3(0.0, rim - 0.025, 0.0), 0.035, 0.128, 0.128, POT_GLAZE.lightened(0.12), 10)
	blocks.tube(Vector3(0.0, rim, 0.0), 0.008, 0.11, 0.11, SOIL, 10)
	for i in 7:
		var round_it := Basis(Vector3.UP, i * TAU / 7.0 + 0.3)
		var is_tall := i % 2 == 0
		# Up and out, then over and down: each a flat lump, made pointing out to -z and turned.
		var rise := 1.3 if is_tall else 0.7
		var long := 0.27 if is_tall else 0.13
		var base := Vector3(0.0, rim, 0.0) + round_it * Vector3(0.0, 0.0, -0.03)
		var up := Basis(Vector3.RIGHT, rise)
		var from := blocks.size()
		blocks.lump(Vector3(0.0, 0.0, -long / 2.0), Vector3(0.06, 0.018, long), FRONDS[i % 2], 6)
		blocks.turn_from(from, round_it * up, base)
		var tip := base + round_it * (up * Vector3(0.0, 0.0, -long * 0.9))
		var down := Basis(Vector3.RIGHT, -0.55)
		from = blocks.size()
		blocks.lump(Vector3(0.0, 0.0, -0.05), Vector3(0.05, 0.016, 0.1), FRONDS[(i + 1) % 2], 6)
		blocks.turn_from(from, round_it * down, tip)


# A frangipani in a timber half-barrel with two iron bands: a grey trunk forking into three branches, each ending in long
# leaves and two or three five-petal flowers.
static func _frangipani(blocks: Blocks) -> void:
	var barrel := 0.32
	blocks.tube(Vector3.ZERO, barrel, 0.22, 0.25, Paint.TIMBER, 12)
	for y in [0.06, 0.24]:
		blocks.tube(Vector3(0.0, y, 0.0), 0.03, 0.235 + y * 0.1, 0.235 + y * 0.1 + 0.004, Paint.IRON, 12)
	blocks.tube(Vector3(0.0, barrel, 0.0), 0.01, 0.23, 0.23, SOIL, 12)
	var fork := Vector3(0.0, 0.68, 0.0)
	blocks.tube(Vector3(0.0, barrel, 0.0), fork.y - barrel + 0.02, 0.045, 0.035, TRUNK, 7)
	for i in 3:
		var round_it := Basis(Vector3.UP, i * TAU / 3.0 + 0.5)
		var tip := fork + round_it * Vector3(0.0, 0.38 + 0.04 * i, -0.2)
		_rod(blocks, fork, tip, 0.04, TRUNK, 0.03)
		# Long leaves round the tip, leaning out.
		for j in 7:
			var leaf := round_it * Basis(Vector3.UP, j * TAU / 7.0) * Basis(Vector3.RIGHT, 0.45)
			var from := blocks.size()
			blocks.lump(Vector3(0.0, 0.0, -0.15), Vector3(0.12, 0.03, 0.31), LEAF if j % 2 == 0 else LEAF.lightened(0.12), 6)
			blocks.turn_from(from, leaf, tip + Vector3.UP * 0.02)
		for k in 2 + i % 2:
			var spot := tip + Vector3.UP * (0.1 + 0.04 * k) + round_it * Basis(Vector3.UP, k * 2.2) * Vector3(0.0, 0.0, -0.06)
			_flower(blocks, spot, k * 0.7 + i)


# Five cream petals round a yellow middle, facing up.
static func _flower(blocks: Blocks, middle: Vector3, angle: float) -> void:
	for p in 5:
		var round_it := Basis(Vector3.UP, angle + p * TAU / 5.0)
		blocks.box(middle + round_it * Vector3(0.0, 0.0, -0.035), Vector3(0.035, 0.015, 0.05), PETAL, round_it)
	blocks.box(middle + Vector3.UP * 0.006, Vector3(0.026, 0.016, 0.026), PETAL_MIDDLE)


# A pack standing up, its front to -z: a canvas body, a top flap, a front pocket, and two dark shoulder straps at the back.
# The hiking pack has a rolled mat strapped under its flap.
static func _pack(blocks: Blocks, what: String) -> void:
	var size: Vector3 = PACKS[what][0]
	var color: Color = PACKS[what][1]
	var has_mat := what == "hiking_pack"
	var body := size.y - (0.12 if has_mat else 0.05)
	blocks.lump(Vector3(0.0, body / 2.0, 0.0), Vector3(size.x, body, size.z), color, 8)
	blocks.box(Vector3(0.0, 0.025, 0.0), Vector3(size.x * 0.8, 0.05, size.z * 0.75), color.darkened(0.25))
	if has_mat:
		var along := Basis(Vector3.BACK, -PI / 2.0)
		blocks.tube(Vector3(-size.x * 0.55, size.y - 0.065, 0.0), size.x * 1.1, 0.06, 0.06, MAT, 8, along)
		for x in [-0.12, 0.12]:
			blocks.tube(Vector3(x - 0.01, size.y - 0.065, 0.0), 0.02, 0.064, 0.064, PACK_STRAP, 8, along)
	# The flap over the top, over the mat if there is one, and down the front a little, with a buckle.
	var lid := size.y - 0.035
	blocks.lump(Vector3(0.0, lid, -size.z * 0.1), Vector3(size.x * 0.82, 0.09, size.z * 0.9), color.lightened(0.15), 8)
	blocks.box(Vector3(0.0, lid - 0.07, -size.z * 0.44), Vector3(size.x * 0.5, 0.1, 0.03), color.lightened(0.15))
	blocks.box(Vector3(0.0, lid - 0.13, -size.z * 0.46), Vector3(0.05, 0.035, 0.02), Paint.STEEL)
	blocks.lump(Vector3(0.0, body * 0.3, -size.z * 0.42), Vector3(size.x * 0.62, body * 0.34, size.z * 0.35), color.lightened(0.1), 8)
	for x in [-1.0, 1.0]:
		_rod(blocks, Vector3(x * size.x * 0.22, body * 0.85, size.z * 0.45), Vector3(x * size.x * 0.28, body * 0.12, size.z * 0.45), 0.035, PACK_STRAP)
