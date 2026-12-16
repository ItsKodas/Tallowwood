class_name NoParkingLook
extends MeshInstance3D

# The roadside marked No parking: a solid yellow line painted along the edge of the tarmac, the Australian way of saying
# nobody stops here. Everyone sees it, so nobody wonders why cars drive past a stretch.

const YELLOW := Color("ffd23f")
# Where it's painted, across the road, and how wide.
const AT := -3.0
const WIDE := 0.2
const ENDS := 0.04

var _shown := {}


func show_marks(marks: Dictionary) -> void:
	if marks == _shown and mesh != null:
		return
	_shown = marks.duplicate()
	var blocks := Blocks.new()
	for run in runs(marks):
		var long: float = run.y - run.x - ENDS * 2.0
		blocks.box(Vector3((run.x + run.y) / 2.0, 0.035, AT), Vector3(long, 0.01, WIDE), YELLOW)
	mesh = blocks.mesh(Blocks.vivid())


# Marked columns side by side, as [from, to) along the road.
static func runs(marks: Dictionary) -> Array[Vector2]:
	var columns := marks.keys()
	columns.sort()
	var out: Array[Vector2] = []
	for x: int in columns:
		if not out.is_empty() and out[-1].y == x:
			out[-1].y = x + 1
		else:
			out.append(Vector2(x, x + 1))
	return out
