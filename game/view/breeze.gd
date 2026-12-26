class_name Breeze
extends Node3D

# The wind as it looks and sounds on this PC. Wind says how hard it blows and which way, and this eases towards it and hands it to
# everything that moves by itself, in wind.gdshaderinc. Nothing's sent, and nothing depends on it.

# How much of it I want to see, from Settings.
const FULL := "full"
const LESS := "less"
const STILL := "still"
const CHOICES := [FULL, LESS, STILL]
# How hard it looks to blow on each, next to how hard it does.
const LOOKS := {FULL: 1.0, LESS: 0.6, STILL: 0.0}
# How fast it changes: from still to a gale in about four seconds.
const CHANGES := 0.25

static var choice := FULL

# How hard it's blowing here, from 0 to 1, whatever's chosen, and which way.
var force := 0.0
var way: Vector2 = Wind.WAYS[0].normalized()
# In seconds. It only ever stops with the game, and never goes round.
var clock := 0.0

var _snaps := true


# The next step goes straight to how it is, on land or a day just come to.
func clear() -> void:
	_snaps = true
	force = 0.0
	_show()


func step(seconds: float, state: Dictionary) -> void:
	var now := Wind.at(state, state.hour)
	clock += seconds
	# It only turns overnight, while nobody's looking.
	way = now.way
	force = now.force if _snaps else move_toward(force, now.force, seconds * CHANGES)
	_snaps = false
	_show()


func _show() -> void:
	RenderingServer.global_shader_parameter_set("wind", Vector4(way.x, way.y, force * LOOKS[choice], clock))
	RenderingServer.global_shader_parameter_set("blades_spared", 0.0 if choice == FULL else 1.0)


# How gusty it is somewhere, from 0 to 1. As in wind.gdshaderinc, but for how much of it I've asked to see.
func gust_at(at: Vector2) -> float:
	var along := at.dot(way)
	var across := at.dot(way.orthogonal())
	var front := along * 0.21 - clock * 1.5 + sin(across * 0.13 + clock * 0.09) * 1.3 + sin(across * 0.41 + 1.7) * 0.4
	return smoothstep(0.1, 1.0, sin(front) * 0.65 + sin(front * 0.37 + across * 0.05 + 2.0) * 0.45) * force
