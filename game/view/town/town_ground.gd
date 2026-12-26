class_name TownGround
extends Node3D

# Tallowwood's main street, round the shops Houses and Builds draw from Town.layout(): the ground, the kerbs, verandahs on
# timber posts under low iron roofs, the painted fronts above them, the neon on Ray's front and the barber's, the bunting
# across the street, the TALLOWWOOD sign, the gums, and the bush round the town. It's all made once, the first time it's shown,
# since the street never changes. Everything's in the town's own cells.

# How far the ground and the bush go on past the town, in cells.
const AROUND := 40.0
const PIECE := 10.0
const BUSH_AROUND := 26
# A verandah's iron roof, against the front wall and at its front edge, and how far its posts are apart at most.
const ROOF_BACK := 2.3
const ROOF_FRONT := 2.08
# The false front over each shop's wall, and the raised middle of it, peeking over the verandah.
const FRONT_TOP := 3.4
const FRONT_MIDDLE := 3.8
const FRONT_THICK := 0.1
# It stands this far out from the wall, in front of a gable's eaves and trim.
const FRONT_OUT := Roofs.EAVES + 0.1
# The painted sign standing along the verandah's front edge, where it's seen from the street: from and to how high, and how
# thick. The words on it are in dots this big, or smaller to fit, in from its ends and edges by these. Where a name won't fit
# in dots of WORDS_LEAST, its first word goes up on the false front, as big, so every name reads from the default zoom.
const SIGN_FROM := 1.96
const SIGN_TO := 3.0
const SIGN_THICK := 0.06
const WORDS_DOT := 0.12
const WORDS_LEAST := 0.11
const WORDS_IN := 0.4
const WORDS_EDGE := 0.1
# Words on the false front stand clear of the verandah's roof, which hides what's under it.
const FRONT_WORDS_FROM := 2.45
const KERB := Vector2(0.14, 0.1)
const IRON := [Color("9aa5ab"), Color("7f898f")]
const RED_IRON := [Color("a4574a"), Color("87463c")]
const IRON_STRIP := 0.12
const KERB_COLOR := Color("b9b2a4")
# How each front's painted: the board, its trim and the words, and the iron over it. By its x.
const FRONTS := {
	0: {"board": Color("f4ecd8"), "trim": Color("2c3f5a"), "words": Color("b8352c"), "iron": RED_IRON},
	4: {"board": Color("e8dcc0"), "trim": Color("8c3b2e"), "words": Color("7a2e24"), "iron": RED_IRON},
	18: {"board": Color("4f7f78"), "trim": Color("e8dcc0"), "words": Color("f4ecd8"), "iron": IRON},
	28: {"board": Color("c9a46a"), "trim": Color("6b4a2e"), "words": Color("4a3020"), "iron": IRON},
	40: {"board": Color("9fb8c4"), "trim": Color("f4ecd8"), "words": Color("2c3f5a"), "iron": IRON},
	50: {"board": Color("8fb573"), "trim": Color("f4ecd8"), "words": Color("2f4a2a"), "iron": IRON},
	60: {"board": Color("d8c39a"), "trim": Color("6e4526"), "words": Color("4a3020"), "iron": IRON},
}
# A neon sign on a closed front is one of Lorna's this much bigger, with its foot this high, so it fills the raised middle.
const CLOSED_NEON_BIGGER := 1.6
const CLOSED_NEON_FROM := 2.78
# A string of bunting across the street: how far it sags, how many flags it has, and how high its pole is.
const ACROSS_SAG := 0.35
const ACROSS_FLAGS := 24
const ACROSS_POLE := 2.95
# Its first flag's this far out from the verandah's sign, so none hangs over the shop's name.
const ACROSS_BARE := 1.05
# Both footpaths carry on out of town to the west as worn gravel, to about this x.
const TRACK_TO := -8.0
# A road sign's green, light enough to read as green at midday, with cream letters, on posts this high.
const SIGN_BOARD := Color("52a774")
const SIGN_EDGE := Color("f4ecd8")
const SIGN_WORDS := Color("f7efd9")
const SIGN_HIGH := Vector2(1.1, 2.0)
# A kookaburra on a branch, in neon: h head, e eye, k beak, b body, w wing, t tail, f feet, - the branch. The eye isn't lit.
const KOOKABURRA := [
	"......hhhh........",
	".....hhhhhh.......",
	"....hhehhhhkkkk...",
	"....hhhhhhhkkkkk..",
	"....hhhhhh........",
	"...bbbwwwbb.......",
	"..bbbwwwwwbb......",
	"..bbbbwwwwbb......",
	"...bbbbbbbb.......",
	"....bbbb.tttt.....",
	"....bbbb..tttt....",
	"--f---f-------....",
]
const NEON := {
	"h": Color("fff1c4"), "k": Color("ffd36b"), "b": Color("ff8a3d"), "w": Color("5ec8ff"), "t": Color("ff6a3d"),
	"f": Color("ffd36b"), "-": Color("7ee06a"),
}
const EYE := Color("2a2230")
const NEON_DOT := 0.07
const NEON_GLOW := Color("ff9a40") * 0.5
# The light it throws on the footpath at night, as LampList has lights.
const NEON_LIGHT := Color(2.6, 1.5, 0.9)
const NEON_REACH := 3.2
# Which of Town.GUMS are jacarandas, and how far out from the town there are any more, in cells.
const JACARANDAS := [0, 2]
const PLANTED_IN := 9

# The town's Christmas tree: how wide and high, and the light it throws at night. The lights along each front hang in loops this wide under
# the verandah's sign, this far down, with this many bulbs to a loop, and light the footpath in turn.
const TREE := Vector2(2.7, 4.3)
const TREE_REACH := 6.0
const LOOP := 1.0
const LOOP_DOWN := 0.16
const LOOP_BULBS := 4
const ROW_LIGHTS := [Color(1.15, 0.45, 0.35), Color(0.4, 0.95, 0.5), Color(0.4, 0.65, 1.25), Color(1.15, 0.95, 0.35)]
const ROW_REACH := 2.8
const WREATH := 0.62

# Whether it's Christmas, as I last showed it.
var is_christmas := false
# What's only up at Christmas, made the first time it is: each front's own, and the tree.
var _christmas: Array[Node3D] = []
var _tree_lit: Node3D
var _tree_glow: MeshInstance3D
# Where each front's lights light the footpath: [[at, color, front]].
var _row_lights := []
var _street := {}
var _material := ShaderMaterial.new()
# Each front's verandah and painted board, by its rect, so the one I'm in can go while I'm inside.
var _fronts := {}
# Each string of bunting across the street, by the rect of the front it's tied to.
var _strings := {}
# [[mesh, transform, points, front]] of what could cover someone: the fronts and the trees. front is a front's node, or null.
var _covers := []
# The trees that drop leaves. See WildLand.only_near().
var _trees_about := []
var _glow: MeshInstance3D
# The lit parts of the neon on closed fronts.
var _lit: Array[Node3D] = []


func _init() -> void:
	_material.shader = preload("res://view/town/town_ground.gdshader")
	_material.set_shader_parameter("grain", Land._noise(Land.GRAIN_DOTS, 0.35))
	_material.set_shader_parameter("patches", Land._noise(Land.GRAIN_DOTS, 0.02))
	visible = false


# The street, as Town.street() has it. Made the first time only.
func show_street(street: Dictionary) -> void:
	visible = true
	if _street == street:
		return
	for child in get_children():
		child.queue_free()
	_fronts.clear()
	_strings.clear()
	_covers.clear()
	_trees_about.clear()
	_glow = null
	_lit.clear()
	_christmas.clear()
	_row_lights.clear()
	_tree_lit = null
	_tree_glow = null
	is_christmas = false
	_street = street
	_ground(street)
	var blocks := Blocks.new()
	_kerbs(blocks, street)
	_sign(blocks, street.sign)
	for pole in Town.bunting_poles():
		blocks.box(Vector3(pole.x, ACROSS_POLE / 2.0, pole.y), Vector3(Town.BUNTING_POLE.x, ACROSS_POLE, Town.BUNTING_POLE.y), Paint.TIMBER)
	_flower_bed(blocks, Town.BED)
	add_child(blocks.node())
	for facade in street.facades:
		_front(facade.rect, facade.words)
		if facade.has("neon"):
			_neon(facade.rect, facade.neon)
	for key in Town.SHOPS:
		_front(Town.SHOPS[key].rect, Town.painted(key))
	for x in Town.BUNTING_ACROSS:
		var string := MeshInstance3D.new()
		string.name = "Across%d" % int(x)
		string.mesh = across(x)
		add_child(string)
		for rect: Rect2i in _fronts:
			if rect.position.x <= x and x < rect.end.x:
				_strings[rect] = string
	if street.get("neon") is Rect2i and _fronts.has(street.neon):
		_kookaburra(street.neon)
	_trees(street)


# How soaked the ground is after rain, from 0 to 1, as the stop's.
func soak(amount: float) -> void:
	_material.set_shader_parameter("soaked", amount)


# Once a frame. Inside a shop its verandah and board go, as its walls in front do, so the room can be seen, and the neon on
# Ray's front goes with it. So does the closed front beside Col's or Dot's: it's under the same roof, which comes off both. A
# string of bunting goes with the front it's tied to, or its end would hang in the air. All the neon glows at night.
# lifts_all is for looking into every shop on the map.
func step(me: Vector2, lamps: float, lifts_all := false) -> void:
	var mine: Array = _fronts.keys().filter(func(rect: Rect2i) -> bool: return Rect2(rect).has_point(me))
	for rect: Rect2i in _fronts:
		_fronts[rect].visible = not lifts_all and not mine.any(func(one: Rect2i) -> bool: return one.grow(1).intersects(rect))
		if _strings.has(rect):
			_strings[rect].visible = _fronts[rect].visible
	if _glow != null:
		_glow.visible = lamps > 0.1
	for lit in _lit:
		lit.visible = lamps > 0.1
	if is_christmas:
		StringsLook.light_glows(lamps if lamps > 0.1 else 0.0, lamps)
		_tree_lit.visible = lamps > 0.1
		_tree_glow.visible = lamps > 0.1
		for one in _christmas:
			for glows in one.find_children("Glows", "", true, false):
				glows.visible = lamps > 0.1


# The lights, the wreaths and the tree go up for Christmas, and come down after it.
func dress_up(is_on: bool) -> void:
	if is_on == is_christmas or _street.is_empty():
		return
	is_christmas = is_on
	if is_on and _christmas.is_empty():
		_put_up()
	for one in _christmas:
		one.visible = is_on


func _put_up() -> void:
	var number := 0
	for rect: Rect2i in _fronts:
		var all := Node3D.new()
		all.name = "Christmas"
		# In loops along under the sign, out in front of it, where they never hide the shop's name.
		var at := PackedVector3Array()
		var loops := roundi(rect.size.x / LOOP)
		var out := Town.POST_Y + 0.14
		for i in loops * LOOP_BULBS + 1:
			var part := i / float(LOOP_BULBS)
			var down := sin(fposmod(part, 1.0) * PI) * LOOP_DOWN
			at.append(Vector3(rect.position.x + 0.1 + part * (rect.size.x - 0.2) / loops, SIGN_FROM - 0.03 - down, out))
		all.add_child(StringsLook.row(at, StringsLook.seed_of(number + 1)))
		# A row along the top of the false front too, so they're seen from across the street with the verandah in shadow.
		var top := PackedVector3Array()
		for i in rect.size.x * 2 + 1:
			top.append(Vector3(rect.position.x + i * 0.5, FRONT_TOP + 0.12, rect.end.y + FRONT_OUT + FRONT_THICK))
		all.add_child(StringsLook.row(top.duplicate(), StringsLook.seed_of(number + 9)))
		var blocks := Blocks.new()
		for spot in wreaths_on(rect):
			ChristmasLook.wreath(blocks, Vector3(0.0, 0.0, 0.0), WREATH)
			var node := blocks.node()
			node.position = spot
			# Its front's to -z, and the street's to +z.
			node.rotation.y = PI
			all.add_child(node)
			blocks = Blocks.new()
		(_fronts[rect] as Node3D).add_child(all)
		_christmas.append(all)
		for i in maxi(rect.size.x / 4, 1):
			_row_lights.append([Vector3(rect.position.x + (i + 0.5) * 4.0, 0.6, Town.POST_Y + 0.7), ROW_LIGHTS[(number + i) % ROW_LIGHTS.size()], _fronts[rect]])
		number += 1
	var tree := Node3D.new()
	tree.name = "Tree"
	tree.position = Vector3(Town.BED.x, 0.0, Town.BED.y)
	var body := Blocks.new()
	var lit := Blocks.new()
	ChristmasLook.tree(body, lit, TREE.y, TREE.x)
	var body_node := body.node()
	tree.add_child(body_node)
	_tree_lit = lit.node(Blocks.bright())
	_tree_lit.visible = false
	tree.add_child(_tree_lit)
	_tree_glow = Sparks.glow(Builds.HALO, 5.0)
	_tree_glow.position = Vector3(0.0, TREE.y * 0.5, 0.0)
	_tree_glow.visible = false
	tree.add_child(_tree_glow)
	add_child(tree)
	_christmas.append(tree)
	_covers.append([body_node.mesh, tree.transform, [Town.BED], tree])


# Where a front's wreaths hang: on the verandah posts either side of its door, or on the middle one of a shop that never opens. The door
# itself is out of sight behind the sign from everywhere but inside.
static func wreaths_on(rect: Rect2i) -> Array[Vector3]:
	var door := rect.position.x + rect.size.x / 2.0
	for shop in Town.SHOPS:
		if Town.SHOPS[shop].rect == rect:
			door = Town.DOORS[shop] + 0.5
	var posts := Town.posts().filter(func(post: Vector2) -> bool: return rect.position.x <= post.x and post.x <= rect.end.x)
	posts.sort_custom(func(a: Vector2, b: Vector2) -> bool: return absf(a.x - door) < absf(b.x - door))
	var out: Array[Vector3] = []
	for post: Vector2 in posts.slice(0, 2):
		out.append(Vector3(post.x, 1.32, post.y + Town.POST.y / 2.0 + 0.05))
	return out


# A ring of stones round dark soil with flowers in it.
func _flower_bed(blocks: Blocks, at: Vector2) -> void:
	var middle := Vector3(at.x, 0.0, at.y)
	var wide := Town.BED_SIZE.x / 2.0
	blocks.tube(middle, 0.1, wide - 0.08, wide - 0.1, Color("6b4a34"), 12)
	for i in 14:
		var way := Vector3(cos(TAU * i / 14.0), 0.0, sin(TAU * i / 14.0))
		blocks.lump(middle + way * (wide - 0.06) + Vector3.UP * 0.08, Vector3(0.32, 0.2, 0.26), Paint.STONES[i % 3], 6)
	for i in 16:
		var way := Vector3(cos(i * 2.39996), 0.0, sin(i * 2.39996)) * (wide - 0.28) * sqrt((i + 0.5) / 16.0)
		blocks.box(middle + way + Vector3.UP * 0.16, Vector3(0.05, 0.16, 0.05), Paint.STALK)
		blocks.box(middle + way + Vector3.UP * 0.26, Vector3(0.13, 0.08, 0.13), Paint.FLOWERS[i % Paint.FLOWERS.size()])


# The lights it throws at night, as LampList wants them: the neon on the footpath, unless it's hidden with Ray's front.
func lights() -> Array:
	var out := []
	if _glow != null and _glow.is_visible_in_tree():
		var at := _glow.global_position
		out.append({"at": Vector3(at.x, 0.4, at.z + 1.2), "reach": NEON_REACH, "color": NEON_LIGHT})
	if is_christmas and _tree_lit.is_visible_in_tree():
		out.append({"at": Vector3(Town.BED.x, 1.2, Town.BED.y), "reach": TREE_REACH, "color": ChristmasLook.TREE_LIGHT})
		for one: Array in _row_lights:
			if one[2].visible:
				out.append({"at": one[0], "reach": ROW_REACH, "color": one[1]})
	return out


# What could cover someone here, for Hiding. A front that's gone while I'm inside covers nobody.
func before(spot: Vector2) -> Array:
	var out := []
	if not visible:
		return out
	for one: Array in _covers:
		if one[3] != null and not one[3].visible:
			continue
		var points: Array = one[2]
		if points.any(func(point): return Hiding.could_cover(point, spot)):
			out.append([one[0], one[1]])
	return out


func _ground(street: Dictionary) -> void:
	var bitumen: Rect2i = street.bitumen
	var paths: Array = street.footpaths
	_material.set_shader_parameter("bitumen", _rect(bitumen))
	_material.set_shader_parameter("north_path", _rect(paths[0]))
	_material.set_shader_parameter("south_path", _rect(paths[1]))
	_material.set_shader_parameter("size", Vector2(Town.SIZE))
	_material.set_shader_parameter("track_to", TRACK_TO)
	_material.set_shader_parameter("jacarandas", PackedVector2Array(JACARANDAS.map(func(i: int) -> Vector2: return street.gums[i])))
	_material.set_shader_parameter("gravel", ImageTexture.create_from_image(gravel_of(street)))
	var mesh := PlaneMesh.new()
	mesh.size = Vector2.ONE * PIECE
	mesh.material = _material
	var corner := -Vector2.ONE * AROUND
	var count := Vector2i(((Vector2(Town.SIZE) + Vector2.ONE * AROUND * 2.0) / PIECE).ceil())
	for cell in Plot.cells(Rect2i(Vector2i.ZERO, count)):
		var piece := MeshInstance3D.new()
		piece.mesh = mesh
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var middle := corner + (Vector2(cell) + Vector2.ONE * 0.5) * PIECE
		piece.position = Vector3(middle.x, 0.0, middle.y)
		add_child(piece)


static func _rect(rect: Rect2i) -> Vector4:
	return Vector4(rect.position.x, rect.position.y, rect.end.x, rect.end.y)


# One dot a cell, lit for gravel: the lane behind the shops, and the ways between them out to the footpath.
static func gravel_of(street: Dictionary) -> Image:
	var out := Image.create_empty(Town.SIZE.x, Town.SIZE.y, false, Image.FORMAT_R8)
	var fronts: Array[Rect2i] = []
	for facade in street.facades:
		fronts.append(facade.rect)
	for key in Town.SHOPS:
		fronts.append(Town.SHOPS[key].rect)
	var path: Rect2i = street.footpaths[0]
	var back: int = fronts.reduce(func(least, rect): return mini(least, rect.position.y), path.position.y)
	for cell in Plot.cells(Rect2i(0, back - 3, Town.SIZE.x, path.position.y - back + 3)):
		if fronts.all(func(rect): return not rect.has_point(cell)):
			out.set_pixelv(cell, Color.WHITE)
	return out


func _kerbs(blocks: Blocks, street: Dictionary) -> void:
	var bitumen: Rect2i = street.bitumen
	for y in [bitumen.position.y, bitumen.end.y]:
		var side := -1.0 if y == bitumen.position.y else 1.0
		blocks.box(Vector3(Town.SIZE.x / 2.0, KERB.y / 2.0, y + side * KERB.x / 2.0), Vector3(Town.SIZE.x, KERB.y, KERB.x), KERB_COLOR)


# A verandah on timber posts under a low iron roof, and the painted board above it with the words on.
func _front(rect: Rect2i, words: String) -> void:
	var look: Dictionary = FRONTS.get(rect.position.x, FRONTS[4])
	var blocks := Blocks.new()
	var wall := float(rect.end.y)
	var depth := 2.0
	var front := Town.POST_Y + 0.04
	var x0 := float(rect.position.x)
	var x1 := float(rect.end.x)
	var width := x1 - x0
	# The roof: strips of corrugated iron down the slope, one high and one low by turns.
	var slope := Vector3(0.0, ROOF_FRONT - ROOF_BACK, front - wall)
	var along := slope.length()
	var tilt := Basis(Vector3.RIGHT, -atan2(ROOF_FRONT - ROOF_BACK, front - wall))
	var strips := int(width / IRON_STRIP)
	for i in strips:
		var x := x0 + (i + 0.5) * width / strips
		var is_ridge := i % 2 == 0
		var middle := Vector3(x, (ROOF_BACK + ROOF_FRONT) / 2.0 + (0.02 if is_ridge else 0.0), (wall + front) / 2.0)
		blocks.box(middle, Vector3(width / strips, 0.03, along), look.iron[0 if is_ridge else 1], tilt)
	# Posts, where Town keeps people from walking through them.
	for post in Town.posts():
		if post.x < x0 or post.x > x1:
			continue
		blocks.box(Vector3(post.x, ROOF_FRONT / 2.0, post.y), Vector3(Town.POST.x, ROOF_FRONT, Town.POST.y), Paint.POST)
	# The false front over the wall, with a raised middle and a cap along its top.
	var board_low := PieceLook.HIGH
	var middle_x := (x0 + x1) / 2.0
	var out := wall + FRONT_OUT
	blocks.box(Vector3(middle_x, (board_low + FRONT_TOP) / 2.0, out), Vector3(width, FRONT_TOP - board_low, FRONT_THICK), look.board)
	var raised := minf(width * 0.4, 4.0)
	blocks.box(Vector3(middle_x, (FRONT_TOP + FRONT_MIDDLE) / 2.0, out), Vector3(raised, FRONT_MIDDLE - FRONT_TOP, FRONT_THICK), look.board)
	blocks.box(Vector3(middle_x, FRONT_TOP + 0.03, out), Vector3(width + 0.1, 0.07, FRONT_THICK + 0.06), look.trim)
	blocks.box(Vector3(middle_x, FRONT_MIDDLE + 0.03, out), Vector3(raised + 0.1, 0.07, FRONT_THICK + 0.06), look.trim)
	# The sign along the verandah's front, edged top and bottom, with the words.
	blocks.box(Vector3(middle_x, (SIGN_FROM + SIGN_TO) / 2.0, front), Vector3(width, SIGN_TO - SIGN_FROM, SIGN_THICK), look.board)
	for high in [SIGN_FROM + 0.03, SIGN_TO - 0.03]:
		blocks.box(Vector3(middle_x, high, front), Vector3(width + 0.04, 0.06, SIGN_THICK + 0.03), look.trim)
	var lines := sign_lines(words, width)
	if lines[0] != "":
		var rows := PixelFont.rows_of(lines[0])
		var dot := words_dot(lines[0], width, FRONT_TOP - FRONT_WORDS_FROM)
		var top_left := Vector3(middle_x - rows[0].length() * dot / 2.0, FRONT_WORDS_FROM + rows.size() * dot, out + FRONT_THICK / 2.0 + 0.01)
		paint(blocks, rows, {"#": look.words}, top_left, Vector3.RIGHT, Vector3.BACK, dot)
	var rows := PixelFont.rows_of(lines[1])
	if not rows.is_empty():
		var dot := words_dot(lines[1], width, SIGN_TO - SIGN_FROM)
		var top_left := Vector3(middle_x - rows[0].length() * dot / 2.0, (SIGN_FROM + SIGN_TO) / 2.0 + rows.size() * dot / 2.0, front + SIGN_THICK / 2.0 + 0.01)
		paint(blocks, rows, {"#": look.words}, top_left, Vector3.RIGHT, Vector3.BACK, dot)
	var node := blocks.node()
	add_child(node)
	_fronts[rect] = node
	var points := []
	for x in range(rect.position.x, rect.end.x + 1, 2):
		points.append(Vector2(x, wall + depth / 2.0))
	_covers.append([node.mesh, node.transform, points, node])


# A shop's name as [on the false front, on the verandah's sign]: all on the sign if it fits there big enough, or else its first
# word goes up on the front.
static func sign_lines(words: String, width: float) -> Array:
	if words_dot(words, width, SIGN_TO - SIGN_FROM) >= WORDS_LEAST or not words.contains(" "):
		return ["", words]
	return [words.get_slice(" ", 0), words.substr(words.find(" ") + 1)]


# How big a dot these words are painted in, on a board this wide and high.
static func words_dot(words: String, width: float, high: float) -> float:
	var rows := PixelFont.rows_of(words)
	if rows.is_empty():
		return WORDS_DOT
	return minf(WORDS_DOT, minf((high - WORDS_EDGE * 2.0) / rows.size(), (width - WORDS_IN * 2.0) / rows[0].length()))


# The neon kookaburra on the raised middle of Ray's false front, where it's seen over the verandah, lit up at night with a
# glow round it. It's part of the front, so it goes with it while I'm inside.
func _kookaburra(rect: Rect2i) -> void:
	var front: Node3D = _fronts[rect]
	var blocks := Blocks.new()
	var wide: int = KOOKABURRA[0].length()
	var middle_x := rect.position.x + rect.size.x / 2.0
	var wall := float(rect.end.y)
	var top_left := Vector3(middle_x - wide * NEON_DOT / 2.0, FRONT_MIDDLE - 0.06, wall + FRONT_OUT + FRONT_THICK / 2.0 + 0.03)
	var colors := {"e": EYE}
	for key in NEON:
		colors[key] = Blocks.lamp(NEON[key])
	paint(blocks, KOOKABURRA, colors, top_left, Vector3.RIGHT, Vector3.BACK, NEON_DOT)
	front.add_child(blocks.node())
	_glow = Sparks.glow(NEON_GLOW, 1.8)
	_glow.position = Vector3(middle_x, FRONT_MIDDLE - 0.06 - KOOKABURRA.size() * NEON_DOT / 2.0, wall + FRONT_OUT + 0.3)
	_glow.visible = false
	front.add_child(_glow)


# One of Lorna's neon signs, up on the raised middle of a closed front as the kookaburra is on Ray's, facing the street. It
# lights up at night but throws no light.
func _neon(rect: Rect2i, item: String) -> void:
	var neon := TownThingsLook.make(item)
	neon.name = item.to_pascal_case()
	neon.position = Vector3(rect.position.x + rect.size.x / 2.0, CLOSED_NEON_FROM, rect.end.y + FRONT_OUT + FRONT_THICK / 2.0 + Things.BUILDS[item].foot.y / 2.0 * CLOSED_NEON_BIGGER)
	neon.rotation.y = PI
	neon.scale = Vector3.ONE * CLOSED_NEON_BIGGER
	(_fronts[rect] as Node3D).add_child(neon)
	_lit.append(neon.get_node("Lit"))


# The bunting across the street at this x, its line and flags: from the top of the verandah's sign to the top of its pole. It's
# made of what people are: as bright on the side in the shade, which the camera sees first, and it never goes thin over them. The
# line's pale rope, as a dark one over the shop's name looks like part of a letter.
static func across(x: float) -> Mesh:
	var blocks := Blocks.new()
	var from := Vector3(x, SIGN_TO - 0.05, Town.POST_Y + 0.08)
	var to := Vector3(x, ACROSS_POLE, Town.BUNTING_POLE_Y)
	TownThingsLook.flags(blocks, from, to, ACROSS_SAG, ACROSS_FLAGS, ACROSS_BARE, TownThingsLook.ROPE)
	return blocks.mesh(Blocks.person())


# TALLOWWOOD in cream on a road-sign green board with a cream edge, on two posts at Town.SIGN, facing the town's camera
# as it first turns there, so it's read as I arrive.
func _sign(blocks: Blocks, at: Vector2) -> void:
	var along := Vector3(Town.SIGN_ALONG.x, 0.0, Town.SIGN_ALONG.y)
	var out := Vector3(-along.z, 0.0, along.x)
	var turn := Basis(Vector3.UP, -atan2(along.z, along.x))
	var long := Town.SIGN_LONG
	var high := SIGN_HIGH.y - SIGN_HIGH.x
	var middle := Vector3(at.x, (SIGN_HIGH.x + SIGN_HIGH.y) / 2.0, at.y)
	blocks.box(middle - out * 0.03, Vector3(long + 0.1, high + 0.1, 0.05), SIGN_EDGE, turn)
	blocks.box(middle, Vector3(long, high, 0.06), SIGN_BOARD, turn)
	for post in Town.sign_posts():
		blocks.box(Vector3(post.x, SIGN_HIGH.y / 2.0, post.y) - out * 0.08, Vector3(Town.SIGN_POST.x, SIGN_HIGH.y, Town.SIGN_POST.y), Paint.POST, turn)
	var rows := PixelFont.rows_of(Town.NAME.to_upper())
	var wide: int = rows[0].length()
	var dot := minf((high - 0.3) / rows.size(), (long - 0.4) / wide)
	var top_left := middle - along * (wide * dot / 2.0) + Vector3.UP * (rows.size() * dot / 2.0) + out * 0.04
	paint(blocks, rows, {"#": SIGN_WORDS}, top_left, along, out, dot)


# Rows of dots as flat faces, one for each run of the same letter: top_left is the first row's first dot's corner, right the
# way along a row, out the way the faces look, and dot how big each one is.
static func paint(blocks: Blocks, rows: Array, colors: Dictionary, top_left: Vector3, right: Vector3, out: Vector3, dot: float) -> void:
	for y in rows.size():
		var row: String = rows[y]
		var x := 0
		while x < row.length():
			var letter := row[x]
			var run := 1
			while x + run < row.length() and row[x + run] == letter:
				run += 1
			if colors.has(letter):
				var from := top_left + right * (x * dot) + Vector3.DOWN * (y * dot)
				var to := from + right * (run * dot)
				var down := Vector3.DOWN * dot
				blocks.face([from, to, to + down, from + down], out, colors[letter])
			x += run


# For BlownLeaves.
func trees_near(middle: Vector2, reach: Vector2) -> Array:
	return WildLand.only_near(_trees_about, middle, reach)


# The trees along the south footpath, two of them gums and two jacarandas, and the bush all round the town, the same every time. A few of
# the trees nearest the town are jacarandas somebody planted. They're all where they were when they were gums and wattles.
func _trees(street: Dictionary) -> void:
	var standing := {}
	for i in street.gums.size():
		standing[Vector2i(street.gums[i].floor())] = "jacaranda" if i in JACARANDAS else "gum"
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(Town.NAME)
	var town := Rect2i(Vector2i(-2, -2), Town.SIZE + Vector2i(4, 4))
	var road: Rect2i = street.bitumen.grow(2)
	for cell in Plot.cells(town.grow(BUSH_AROUND)):
		if town.has_point(cell) or cell.y >= road.position.y and cell.y < road.end.y:
			continue
		var roll := luck.randf()
		if roll < 0.09:
			standing[cell] = "jacaranda" if town.grow(PLANTED_IN).has_point(cell) and posmod(cell.x + cell.y, 3) == 0 else "gum" if roll < 0.055 else "wattle"
		elif roll < 0.17:
			standing[cell] = "bush"
		elif roll < 0.42:
			standing[cell] = "grass" if roll < 0.34 else "weeds"
	var alike := {}
	for cell: Vector2i in standing:
		var stands := WildLook.drawn(cell, standing[cell])
		alike.get_or_add([standing[cell], stands.variant], []).append([cell, stands.transform])
	for key in alike:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = WildLook.mesh(key[0], key[1])
		many.instance_count = alike[key].size()
		for i in alike[key].size():
			var stands: Transform3D = alike[key][i][1]
			many.set_instance_transform(i, stands)
			if key[0] in WildLook.SHEDS:
				_trees_about.append([Vector2(stands.origin.x, stands.origin.z), key[0], 0.0])
			if WildLook.THINS.has(key[0]):
				_covers.append([many.mesh, stands, [Vector2(stands.origin.x, stands.origin.z)], null])
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		if key[0] in WildLook.FINE:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
