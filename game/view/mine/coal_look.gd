class_name CoalLook
extends MeshInstance3D

# The cart everyone fills with coal between them (see CoalCart): a small iron one on the bare floor, with as much in it as they've dug.

const LONG := 0.72
const WIDE := 0.5
const HIGH := 0.42
const SIDES := [Color("7a4a35"), Color("5e3628")]
const RIM := Color("9a6147")
const SHINE := [Color("a9bde0"), Color("6f83b4")]
const WHEEL := Color("2b2f3c")
# How long it hops for as some goes in.
const HOPS_FOR := 0.25

var _shows := -1
var _hop := 0.0


func _init() -> void:
	visible = false


# As state.mine has it now.
func catch_up() -> void:
	var coal := CoalCart.of(Session.state)
	visible = not coal.is_empty()
	if not visible:
		return
	position = Vector3(coal.at.x + 0.5, 0.0, coal.at.y + 0.5)
	rotation.y = 0.35
	if _shows != coal.in:
		_shows = coal.in
		mesh = _cart(coal.in)


func hop() -> void:
	_hop = HOPS_FOR


func step(seconds: float) -> void:
	if _hop > 0.0:
		_hop = maxf(_hop - seconds, 0.0)
		position.y = sin(_hop / HOPS_FOR * PI) * 0.07


static func _cart(many: int) -> Mesh:
	return Blocks.keep("coal cart %d" % many, func():
		var blocks := Blocks.new()
		blocks.box(Vector3(0.0, 0.17, 0.0), Vector3(LONG, 0.06, WIDE), SIDES[1])
		for side: float in [-1.0, 1.0]:
			blocks.box(Vector3(0.0, HIGH * 0.5 + 0.14, side * WIDE * 0.5), Vector3(LONG, HIGH * 0.8, 0.05), SIDES[0])
			blocks.box(Vector3(side * LONG * 0.5, HIGH * 0.5 + 0.14, 0.0), Vector3(0.05, HIGH * 0.8, WIDE), SIDES[1])
			blocks.box(Vector3(0.0, HIGH * 0.9 + 0.15, side * WIDE * 0.52), Vector3(LONG + 0.08, 0.05, 0.07), RIM)
			blocks.box(Vector3(side * LONG * 0.52, HIGH * 0.9 + 0.15, 0.0), Vector3(0.07, 0.05, WIDE + 0.08), RIM)
			for end: float in [-1.0, 1.0]:
				blocks.box(Vector3(end * 0.22, 0.09, side * 0.27), Vector3(0.18, 0.18, 0.05), WHEEL)
		if many > 0:
			var top := 0.2 + HIGH * 1.05 * many / CoalCart.HOLDS
			blocks.box(Vector3(0.0, top * 0.5 + 0.08, 0.0), Vector3(LONG - 0.06, top - 0.14, WIDE - 0.06), GoodsLook.COALS[0])
			for i in 6:
				blocks.lump(Vector3((i % 3 - 1) * 0.2, top + 0.02, (i / 3 - 0.5) * 0.2), Vector3(0.2, 0.14, 0.18), GoodsLook.COALS[1] if i % 2 == 0 else GoodsLook.IRON_SHADE, 5)
				# It shines, so how full it is shows in the dark.
				blocks.box(Vector3((i % 3 - 1) * 0.2 + 0.03, top + 0.09, (i / 3 - 0.5) * 0.2 + 0.03), Vector3(0.09, 0.03, 0.07), SHINE[i % 2])
		return blocks.mesh(Blocks.vivid()))
