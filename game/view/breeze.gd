class_name Breeze
extends Node3D

# The wind as it looks and sounds on this PC. Wind says how hard it blows and which way, and this eases towards it and hands it to
# everything that moves by itself, in wind.gdshaderinc. Nothing's sent, and nothing depends on it.

# How much of it I want to see, from Settings.
const FULL: String = ViewSettings.BREEZES[0]
const LESS: String = ViewSettings.BREEZES[1]
const STILL: String = ViewSettings.BREEZES[2]
# How hard it looks to blow on each, next to how hard it does.
const LOOKS := {FULL: 1.0, LESS: 0.6, STILL: 0.0}
# How fast it changes: from still to a gale in about four seconds.
const CHANGES := 0.25

# How often the smoke hears which way to go, and how hard it's pushed: hardly on a still day, and more in the wind and the gusts.
const SMOKE_EVERY := 0.2
const SMOKE_DRIFTS := 0.06
const SMOKE_BLOWS := Vector2(0.5, 0.6)

static var choice := FULL

# How hard it's blowing here, from 0 to 1, whatever's chosen, and which way.
var force := 0.0
var way: Vector2 = Wind.WAYS[0].normalized()
# In seconds. It only ever stops with the game, and never goes round.
var clock := 0.0
# Whether I'm out in the open. Nothing blows underground. Main sets it.
var is_outside := true

var leaves := BlownLeaves.new()

var _snaps := true
var _trodden := Trodden.new()
var _until_smoke := 0.0
var _place := ""


func _init() -> void:
	add_child(leaves)


# The next step goes straight to how it is, on land or a day just come to.
func clear() -> void:
	_snaps = true
	force = 0.0
	leaves.clear()
	_trodden.clear()
	_show()


# place is where I am, as Folks.place has it: every place has its own trails. middle is the middle of the view, walkers everyone who's about, {who: where}, and trees_near what BlownLeaves.step() calls.
func step(seconds: float, state: Dictionary, place: String, middle: Vector2, walkers: Dictionary, trees_near: Callable) -> void:
	if place != _place:
		_place = place
		clear()
	var now := Wind.at(state, state.hour)
	clock += seconds
	# It only turns overnight, while nobody's looking.
	way = now.way
	force = now.force if _snaps else move_toward(force, now.force, seconds * CHANGES)
	_snaps = false
	_show()
	if choice == STILL:
		_trodden.clear()
	else:
		_trodden.step(seconds, clock, middle, walkers)
	leaves.step(seconds, self, middle, trees_near)
	_until_smoke -= seconds
	if _until_smoke <= 0.0:
		_until_smoke = SMOKE_EVERY
		for smoke: CPUParticles3D in get_tree().get_nodes_in_group(Sparks.SMOKE):
			if smoke.emitting:
				var at := smoke.global_position
				var hard: float = SMOKE_DRIFTS + LOOKS[choice] * (force * SMOKE_BLOWS.x + gust_at(Vector2(at.x, at.z)) * SMOKE_BLOWS.y)
				smoke.gravity = Vector3(way.x * hard, Sparks.SMOKE_LIFTS, way.y * hard)


# It's just been chosen in Settings, maybe with the game held behind the menu.
func show_choice() -> void:
	if choice == STILL:
		leaves.clear()
		_trodden.clear()
	_show()


func _show() -> void:
	RenderingServer.global_shader_parameter_set("wind", Vector4(way.x, way.y, force * LOOKS[choice], clock))
	Blades.spare(choice != FULL)
	WildLook.spare(choice != FULL)


# How gusty it is somewhere, from 0 to 1. As in wind.gdshaderinc, but for how much of it I've asked to see.
func gust_at(at: Vector2) -> float:
	var along := at.dot(way)
	# Not way.orthogonal(), which is the other way round.
	var across := at.dot(Vector2(-way.y, way.x))
	var front := along * 0.21 - clock * 1.5 + sin(across * 0.13 + clock * 0.09) * 1.3 + sin(across * 0.41 + 1.7) * 0.4
	return smoothstep(0.1, 1.0, sin(front) * 0.65 + sin(front * 0.37 + across * 0.05 + 2.0) * 0.45) * force
