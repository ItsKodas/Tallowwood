extends "res://tools/trailer/scene.gd"

# The opening: the highway at dusk comes up out of black, with the road, the crickets and the band far off, then the game's name as the band gets nearer. It's
# the title screen's own picture, without its buttons.

const Cut := preload("res://tools/trailer/cut.gd")
# How long the picture takes to come up out of the black, in seconds.
const COMES_UP := 1.5
# The name comes up over this long, on a beat.
const NAME_BARS := 1.25
const NAME_TAKES := 0.8
# How far the name's lifted from where the title has it, in the picture's small pixels, so it's clear of the mountain.
const NAME_UP := 16
# The road and the crickets, louder than the game has them: there's hardly anything else to hear yet, and the title's own hum is too low for a
# phone or a laptop to play.
const TYRES := 1.6
const CRICKETS := 6.0
# They drop to this share as the band gets nearer.
const UNDER_SONG := 0.45
# Who's on the road, the same in every take.
const LUCK := 3

var _name: Control


func setup(stage) -> void:
	var around: Node = stage.main.around
	around.open()
	around.screen.visible = false
	# Opening the title starts its own song.
	stage.quiet_music()
	var road: TitleRoad = stage.main.title.road
	for vehicle: Node in road._vehicles.values():
		vehicle.free()
	road._vehicles.clear()
	road.traffic = TitleTraffic.new(TitleRoad.SPEEDS, LUCK)
	road.traffic.fill(road.width())
	road.step(0.0)
	stage.main._sounds.set_volume(1.0)
	# No train, which would come at a different time each take.
	road.trains._until = INF
	# The road's drawn into its own picture only once it's been seen on screen, so on the first frame it would be empty.
	road.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_name = stage.main.title._sign
	_name.position.y -= NAME_UP * stage.main.title.unit()
	step(stage, 0.0, 1.0)


func step(stage, into: float, _length: float) -> void:
	if stage.words != null:
		stage.words.black(1.0 - smoothstep(0.0, COMES_UP, into))
	_name.modulate.a = clampf((into - Cut.seconds(NAME_BARS)) / NAME_TAKES, 0.0, 1.0)
	var sounds: Sounds = stage.main._sounds
	var loud := lerpf(1.0, UNDER_SONG, Cut.nearness(into))
	sounds.keep("trailer tyres", "tyres", TYRES * loud)
	sounds.keep("trailer crickets", "crickets", CRICKETS * loud)
