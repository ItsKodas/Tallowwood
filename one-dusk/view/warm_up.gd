class_name WarmUp
extends Node3D

# The game stops for a moment the first time it draws each see-through material. This draws them all as the game
# opens, buried under the kitchen, so it doesn't happen when the first truck pulls in or a fire is lit.

const BURIED := Vector3(12.0, -4.0, 7.0)
const FRAMES := 10

var _embers := Sparks.embers(0.1)
var _frames_left := FRAMES


func _init() -> void:
	position = BURIED
	var truck := VehicleLook.new({"id": 0, "kind": "semi", "squares": 3, "col": false, "loose": false})
	truck.shine(1.0)
	for part in [truck, Sparks.glow(Color.WHITE, 1.0), _embers]:
		add_child(part)


func _ready() -> void:
	_embers.emitting = true


func _process(_delta: float) -> void:
	_frames_left -= 1
	if _frames_left <= 0:
		queue_free()
