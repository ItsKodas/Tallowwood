class_name Mist
extends Node3D

# The mist on the land and round the town on a winter's morning: see mist.gdshader. It's thick until the sun's on it and gone by CLEARS_BY.
# It's not drawn at all the rest of the time.

# In hours. It only comes in before anyone's up.
const COMES_IN := Vector2(4.0, 5.0)
const CLEARS_FROM := 7.1
const CLEARS_BY := 8.0
# How high its sheets are, in tiles, and how thick each gets. Nearly all of it is in the lowest, which is under rows, sprouts, dropped
# goods, corner marks and string, so they all stand clear of it. The other two are only a haze, for trunks and people to stand up out of.
const SHEETS := {0.035: 0.5, 0.45: 0.09, 0.8: 0.07}
# How wide they are, which is past anything seen from the stop or the town.
const WIDE := 260.0

var _paint := ShaderMaterial.new()


func _init() -> void:
	_paint.shader = preload("res://view/mist.gdshader")
	_paint.set_shader_parameter("patches", Land._noise(Land.GRAIN_DOTS, 0.02))
	# Before long grass, wires and bulbs, which are drawn over it whichever's higher.
	_paint.render_priority = -1
	var mesh := PlaneMesh.new()
	mesh.size = Vector2.ONE * WIDE
	mesh.material = _paint
	for high: float in SHEETS:
		var sheet := MeshInstance3D.new()
		sheet.mesh = mesh
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sheet.position = Vector3(Plot.SIZE.x / 2.0, high, Plot.SIZE.y / 2.0)
		sheet.set_instance_shader_parameter("most", SHEETS[high])
		add_child(sheet)
	visible = false


# season is SeasonLook's mist, and wet how much rain and cloud there is, which it doesn't lie under.
# It hardly lies on bitumen or dug soil: that's between road's two edges, right across the place, and land's own roads and beds. land is null
# away from the stop.
func lie(season: float, hour: float, wet: float, road: Vector2, land: Land) -> void:
	var thick := season * left_at(hour) * (1.0 - wet)
	visible = thick > 0.0
	if visible:
		_paint.set_shader_parameter("thick", thick)
		_paint.set_shader_parameter("road", road)
		_paint.set_shader_parameter("roads", land.roads.ground if land != null and land.roads.has_any() else null)
		_paint.set_shader_parameter("dug", land.dug_picture if land != null else null)


# How much of it's left at this hour of the day.
static func left_at(hour: float) -> float:
	return smoothstep(COMES_IN.x, COMES_IN.y, hour) * (1.0 - smoothstep(CLEARS_FROM, CLEARS_BY, hour))
