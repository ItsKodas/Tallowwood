extends "res://tools/trailer/scene.gd"

# The storm rolls in, about four in the afternoon, at the place grown. The four mates are inside the new room together, out
# of it under the string lights, watching it come in at the windows, with a bite to eat. It's clear for a moment, then the game's own storm comes in
# over the shot: the sky darkens and greys, the rain comes and the lightning flashes, as the game does them. The road is
# empty. The mates are low on the screen, under where the name comes up at the end.

const Place := preload("res://tools/trailer/place.gd")

const HOUR := 16.0
# Seconds into the shot the storm starts. The game's weather then takes a few seconds to come right in.
const COMES_AFTER := 1.2
const LUCK := 31
const FIRST_ID := 7100
# The lightning's dice, so every take flashes at the same moment: once, as the storm's fully in, about seven seconds into
# the shot, at 30 or 60 frames a second. Found by running the game's own dice (WeatherView.step) for every seed.
const FLASH_LUCK := 1139

# Inside the new room, so its roof and front wall make way as they do for whoever's in it, and behind the mates, at the room's
# far end, so they're low on the screen. Its slow drift (shots.gd), on through the end, keeps it in the room and clear of the
# back wall: the camera is the host's spot, and the game would push it off the wall, which shows as a jump
# (test_cameras_stand_clear).
const CAMERA := Vector2(49.45, 4.16)
# Along the new room's front windows, close together, watching the storm come in, with Tom just behind with something to eat.
# All under the roof. {name: [spot, facing, held]}.
const MATES := {
	"Jo": [Vector2(46.85, 3.45), -1.75, ""],
	"Sam": [Vector2(47.6, 3.4), -1.5, "fruit_cup"],
	"Bec": [Vector2(48.35, 3.45), -1.3, ""],
	"Tom": [Vector2(47.95, 4.3), -2.3, "garden_salad"],
}


func setup(stage) -> void:
	stage.hour(HOUR)
	stage.look(CAMERA, stage.turn, stage.zoom)
	Place.quiet_traffic(LUCK, FIRST_ID)
	Place.build_grown(stage)
	_pose(stage)
	_weather(stage)
	# This is main.gd's own private _weather_luck, the dice its WeatherView flashes by, which the trailer sets directly.
	stage.main._weather_luck.seed = _flash_luck()


func _flash_luck() -> int:
	return FLASH_LUCK


# The storm, from a moment into the shot.
func _weather(stage) -> void:
	stage.weather("storm")
	Session.state.forced_weather.from = HOUR + COMES_AFTER / Day.SECONDS_AN_HOUR


func step(stage, _into: float, _length: float) -> void:
	_pose(stage)


func _pose(stage) -> void:
	for name in MATES:
		var how: Array = MATES[name]
		stage.mate(name, how[0], how[1], how[2], "")
