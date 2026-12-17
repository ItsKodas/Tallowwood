class_name Limb
extends RefCounted

# An arm or a leg in two parts, which reaches for a spot and bends in the middle to get there.

# How far past its length it stretches before it gives up. A little looks like effort.
const STRETCH := 1.16

var upper := MeshInstance3D.new()
var lower := MeshInstance3D.new()
var _upper_long: float
var _lower_long: float
# How much wider than usual it is, side to side and front to back, for a larger build.
var thick := 1.0


# Both hang down from their joint, at 0, 0.
func _init(holder: Node3D, upper_long: float, lower_long: float) -> void:
	_upper_long = upper_long
	_lower_long = lower_long
	holder.add_child(upper)
	holder.add_child(lower)


func resize(upper_long: float, lower_long: float) -> void:
	_upper_long = upper_long
	_lower_long = lower_long


# From the shoulder or hip to the hand or foot. bend is the way the elbow or knee points.
func reach(from: Vector3, to: Vector3, bend: Vector3) -> void:
	var off := to - from
	var long := _upper_long + _lower_long
	var far := clampf(off.length(), 0.05, long * STRETCH)
	var along := off.normalized() if off.length() > 0.001 else Vector3.DOWN
	var scale := maxf(far / long, 1.0)
	var a := _upper_long * scale
	var b := _lower_long * scale
	# How far along the straight line the bend is, and how far out from it.
	var by := clampf((a * a - b * b + far * far) / (2.0 * far), -a, a)
	var out := (bend - along * bend.dot(along)).normalized()
	var joint := from + along * by + out * sqrt(maxf(a * a - by * by, 0.0))
	_aim(upper, from, joint, out, scale, thick)
	_aim(lower, joint, from + along * far, out, scale, thick)


static func _aim(part: Node3D, from: Vector3, to: Vector3, out: Vector3, scale: float, thick: float) -> void:
	var down := (from - to).normalized()
	var side := down.cross(Vector3.BACK if absf(down.z) < 0.9 else Vector3.UP).normalized()
	part.transform = Transform3D(Basis(side * thick, down * scale, side.cross(down) * thick), from)
