class_name Stores
extends Node3D

# Where things are kept: the rack of laid fires, the shelves, the pass, the wood pile, the delivery pallet and
# crates on the ground. Also the kitchen's frame and the chopping board.

const TIMBER := Color("a87c54")
const TIMBER_SHADE := Color("86603f")
const BEAM := Color("8a6448")
const LAMINATE := Color("ded0bb")
const CHALKBOARD := Color("2c3a3a")
const BRASS := Color("f4c94f")
const BULB := Color("ffe08a")
const SHELF_HEIGHTS := [0.72, 0.1]
const PER_SHELF := 5
const RACK_ROOM := 6
const PALLET_ROOM := 9
const PASS_ROOM := 6
const PASS_HEIGHT := 0.86
const CRATE_SIZE := 0.95
const FRAME_HEIGHT := 2.35
# The near side of the tonight board, where the two dishes are written.
const MENU_MIDDLE := Vector3(16.95, 1.5, 4.72)
const MENU_SIZE := Vector2(1.7, 0.95)
const KINDS := ["tomato", "pickle", "beef", "chicken", "cheese", "bread"]
const LOGS := {
	"dry_gum": {"spot": Vector2(0.42, 0.45), "radius": 0.11, "color": Color("8a6450"), "end": Color("f2d0a2")},
	"dry_pine": {"spot": Vector2(1.45, 0.45), "radius": 0.08, "color": Color("dfae72"), "end": Color("f2d0a2")},
	"green_gum": {"spot": Vector2(0.42, 1.5), "radius": 0.09, "color": Color("8f8a62"), "end": Color("dfd096")},
}

var _shelved := {}
var _wood := MeshInstance3D.new()
var _wood_shown := {}


func _init() -> void:
	var blocks := Blocks.new()
	_rack(blocks)
	_shelves(blocks)
	_pass(blocks)
	_chopping_board(blocks)
	_pallet(blocks)
	_pegs(blocks)
	var strings := Blocks.new()
	_frame(blocks, strings)
	add_child(blocks.node())
	var bulbs := strings.node(Blocks.fine())
	bulbs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bulbs)
	add_child(_wood)


func show_stores(view: Dictionary) -> void:
	var things := {}
	_put_crates(things, view)
	for i in mini(view.rack.size(), RACK_ROOM):
		var fire: Dictionary = view.rack[i]
		things["fire %d" % fire.id] = {"mesh": Carry.fire_mesh(fire.heat), "at": Vector3(7.3 + i % RACK_ROOM * 0.48, 0.62, 1.5), "hot": false}
	var plates: Array = view.plates.values().filter(func(p): return p.where == "pass")
	for i in plates.size():
		var at := Vector3(14.4 + i % PASS_ROOM * 0.44, PASS_HEIGHT + i / PASS_ROOM * 0.3, 4.4)
		things["plate %d" % plates[i].id] = {"mesh": Carry.plate_mesh(plates[i]), "at": at, "hot": Carry.is_plate_hot(plates[i], view.now)}
	_show(things)
	if _wood_shown != view.wood:
		_wood_shown = view.wood.duplicate()
		_wood.mesh = _wood_pile(view.wood).mesh()


# Grouped by kind, so the same sort of food is always found together.
func _put_crates(things: Dictionary, view: Dictionary) -> void:
	var shelf: Array = view.crates.values().filter(func(c): return c.where == "shelf")
	shelf.sort_custom(func(a, b): return [KINDS.find(a.kind), a.id] < [KINDS.find(b.kind), b.id])
	for i in shelf.size():
		var row := i / PER_SHELF
		var at := Vector3(14.42 + i % PER_SHELF * 0.79, SHELF_HEIGHTS[row] if row < 2 else 1.2 + (row - 2) * 0.5, 1.62 if row == 0 else 1.25)
		_add_crate(things, shelf[i], at, view.now)
	var road: Array = view.crates.values().filter(func(c): return c.where == "road")
	for i in road.size():
		var at := Vector3(0.42 + i % 3 * 0.6, 0.22 + i / PALLET_ROOM * 0.45, 11.42 + i / 3 % 3 * 0.58)
		_add_crate(things, road[i], at, view.now)
	var ground := Stations.ground_spots(view)
	for id in ground:
		_add_crate(things, view.crates[id], Vector3(ground[id].x, 0.0, ground[id].y), view.now)


func _add_crate(things: Dictionary, crate: Dictionary, at: Vector3, now: float) -> void:
	things["crate %d" % crate.id] = {"mesh": Carry.crate_mesh(crate), "at": at, "hot": Carry.is_hot(crate, now)}


func _show(things: Dictionary) -> void:
	for name in _shelved.keys():
		if not things.has(name):
			_shelved[name].queue_free()
			_shelved.erase(name)
	for name in things:
		if not _shelved.has(name):
			_shelved[name] = MeshInstance3D.new()
			_shelved[name].scale = Vector3.ONE * CRATE_SIZE
			add_child(_shelved[name])
			var steam := Sparks.steam()
			steam.position.y = 0.4
			_shelved[name].add_child(steam)
		_shelved[name].mesh = things[name].mesh
		_shelved[name].position = things[name].at
		_shelved[name].get_child(0).emitting = things[name].hot


func _rack(blocks: Blocks) -> void:
	for x in [7.1, 8.5, 9.9]:
		for side in [-1.0, 1.0]:
			blocks.box(Vector3(x, 0.45, 1.5 + side * 0.26), Vector3(0.1, 0.95, 0.1), TIMBER, Basis(Vector3.RIGHT, side * 0.3))
	for z in [1.28, 1.72]:
		blocks.box(Vector3(8.5, 0.57, z), Vector3(2.96, 0.08, 0.1), TIMBER_SHADE)


# Two steps, the back one higher, so every crate shows. Corrugated iron at the ends.
func _shelves(blocks: Blocks) -> void:
	blocks.box(Vector3(16.0, 0.66, 1.64), Vector3(3.96, 0.08, 0.66), TIMBER)
	blocks.box(Vector3(16.0, 0.06, 1.3), Vector3(3.96, 0.1, 0.6), TIMBER_SHADE)
	blocks.box(Vector3(16.0, 0.33, 1.94), Vector3(3.96, 0.62, 0.06), TIMBER_SHADE)
	for x in [14.04, 17.96]:
		for i in 5:
			blocks.box(Vector3(x, 0.42, 1.1 + i * 0.2), Vector3(0.06 if i % 2 == 0 else 0.1, 0.84, 0.2), Land.IRON if i % 2 == 0 else Land.IRON_SHADE)


# A pale counter with the bell at one end and tonight's board at the other.
func _pass(blocks: Blocks) -> void:
	blocks.box(Vector3(16.0, 0.38, 4.5), Vector3(3.8, 0.76, 0.7), Color("48669f"))
	for i in 9:
		blocks.box(Vector3(14.3 + i * 0.425, 0.38, 4.13), Vector3(0.06, 0.7, 0.06), Color("6a92bf"))
	blocks.box(Vector3(16.0, 0.81, 4.5), Vector3(4.0, 0.1, 0.96), LAMINATE)
	var board := Vector3(MENU_MIDDLE.x, MENU_MIDDLE.y, MENU_MIDDLE.z + 0.06)
	blocks.box(board, Vector3(MENU_SIZE.x + 0.14, MENU_SIZE.y + 0.14, 0.06), TIMBER)
	blocks.box(board - Vector3(0.0, 0.0, 0.03), Vector3(MENU_SIZE.x, MENU_SIZE.y, 0.06), CHALKBOARD)
	for side in [-0.7, 0.7]:
		blocks.box(board + Vector3(side, -0.55, 0.0), Vector3(0.08, 0.4, 0.06), TIMBER_SHADE)
	blocks.tube(Vector3(14.14, PASS_HEIGHT, 4.2), 0.05, 0.14, 0.14, TIMBER_SHADE, 8)
	blocks.lump(Vector3(14.14, PASS_HEIGHT + 0.14, 4.2), Vector3(0.28, 0.24, 0.28), BRASS, 8)


func _chopping_board(blocks: Blocks) -> void:
	for x in [5.2, 6.8]:
		blocks.tube(Vector3(x, 0.0, 3.5), 0.6, 0.26, 0.22, Color("86603f"), 8)
	blocks.box(Vector3(6.0, 0.66, 3.5), Vector3(1.96, 0.14, 0.86), Color("e5ae7c"))
	blocks.box(Vector3(5.85, 0.76, 3.5), Vector3(0.9, 0.06, 0.6), Color("fbf3e2"))
	for i in 3:
		blocks.box(Vector3(5.6 + i * 0.16, 0.82, 3.55), Vector3(0.1, 0.1, 0.12), Carry.TOMATO)
	blocks.box(Vector3(6.2, 0.92, 3.45), Vector3(0.06, 0.26, 0.36), Carry.STEEL, Basis(Vector3.BACK, 0.25))
	blocks.box(Vector3(6.2, 1.0, 3.17), Vector3(0.08, 0.1, 0.24), Carry.BEEF)


# The pallet by the road, with the flag that says deliveries land here.
func _pallet(blocks: Blocks) -> void:
	for i in 5:
		blocks.box(Vector3(1.0, 0.16, 11.2 + i * 0.4), Vector3(1.9, 0.07, 0.28), TIMBER if i % 2 == 0 else TIMBER_SHADE)
	for x in [0.2, 1.0, 1.8]:
		blocks.box(Vector3(x, 0.07, 12.0), Vector3(0.16, 0.14, 1.8), TIMBER_SHADE)
	blocks.box(Vector3(0.08, 0.9, 12.9), Vector3(0.08, 1.8, 0.08), Land.POST)
	blocks.box(Vector3(0.45, 1.55, 12.9), Vector3(0.7, 0.42, 0.04), Color("3f7fd1"))
	blocks.box(Vector3(0.45, 1.55, 12.87), Vector3(0.3, 0.12, 0.04), Land.POST)


# Pegs at the corners of where benches go.
func _pegs(blocks: Blocks) -> void:
	var area := Layout.BENCH_AREA
	for corner in [area.position, Vector2i(area.end.x, area.position.y), area.end, Vector2i(area.position.x, area.end.y)]:
		blocks.box(Vector3(corner.x, 0.22, corner.y), Vector3(0.08, 0.44, 0.08), TIMBER)
		blocks.box(Vector3(corner.x, 0.4, corner.y), Vector3(0.14, 0.12, 0.14), BRASS)


# Posts and beams over the kitchen. The iron roof is left out, or nobody could see in. Bulbs hang from it.
func _frame(blocks: Blocks, strings: Blocks) -> void:
	var corners := [Vector3(7.05, 0.0, 1.05), Vector3(17.95, 0.0, 1.05), Vector3(17.95, 0.0, 4.95), Vector3(7.05, 0.0, 8.95)]
	for corner in corners:
		blocks.box(corner + Vector3.UP * FRAME_HEIGHT / 2.0, Vector3(0.13, FRAME_HEIGHT, 0.13), BEAM)
	for i in 4:
		_string_of_bulbs(strings, corners[i] + Vector3.UP * FRAME_HEIGHT, corners[(i + 1) % 4] + Vector3.UP * FRAME_HEIGHT)
	_string_of_bulbs(strings, corners[0] + Vector3.UP * FRAME_HEIGHT, corners[2] + Vector3.UP * FRAME_HEIGHT)


func _string_of_bulbs(blocks: Blocks, from: Vector3, to: Vector3) -> void:
	var count := roundi(from.distance_to(to) / 0.62)
	var before := from
	for i in range(1, count + 1):
		var share := i / float(count)
		var here := from.lerp(to, share) - Vector3.UP * sin(share * PI) * 0.5
		blocks.tube(before, before.distance_to(here), 0.02, 0.02, Color("40375f"), 3, Basis(Quaternion(Vector3.UP, (here - before).normalized())))
		if i < count:
			blocks.lump(here - Vector3.UP * 0.08, Vector3(0.15, 0.17, 0.15), Blocks.lamp(BULB), 5)
		before = here


# One small stack for each kind of wood, as tall as what's left.
func _wood_pile(wood: Dictionary) -> Blocks:
	var blocks := Blocks.new()
	var corner := Vector3(1.0, 0.0, 9.0)
	var lying := Basis(Vector3.RIGHT, PI / 2.0)
	for kind in LOGS:
		var log: Dictionary = LOGS[kind]
		var across := 4
		for i in mini(wood[kind], 32):
			var x: float = (i % across - (across - 1) / 2.0) * log.radius * 2.0 + (log.radius if i / across % 2 == 1 else 0.0)
			var at := corner + Vector3(log.spot.x + x, log.radius + i / across * log.radius * 1.75, log.spot.y - 0.38)
			blocks.tube(at, 0.76, log.radius, log.radius, log.color, 6, lying)
			blocks.tube(at - Vector3(0.0, 0.0, 0.01), 0.02, log.radius * 0.8, log.radius * 0.8, log.end, 6, lying)
		if kind == "green_gum" and wood[kind] > 0:
			for i in 4:
				blocks.lump(corner + Vector3(log.spot.x - 0.3 + i * 0.2, 0.34 + wood[kind] / across * 0.14, log.spot.y + 0.1 * (i % 2)), Vector3(0.3, 0.24, 0.34), Color("5f7a48") if i % 2 == 0 else Color("7c9658"), 5)
	for i in mini(wood.planks, 24):
		blocks.box(corner + Vector3(1.3 + i % 2 * 0.36, 0.05 + i / 2 * 0.09, 1.45), Vector3(0.32, 0.07, 0.98), Color("e5ae7c") if i / 2 % 2 == 0 else Color("d58c5a"))
	return blocks
