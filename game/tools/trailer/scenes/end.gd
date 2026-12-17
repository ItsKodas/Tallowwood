extends "res://tools/trailer/scenes/storm.gd"

# The end: the storm held, with no cut in the picture. It's the storm scene, set up again as it was when that shot ended: the
# same place and mates, the storm already in, the clock on by the storm's length, and the camera where the storm's drift left
# it, drifting on the same way (shots.gd gives both the same turn, zoom and pace). Over it, the name comes up: the TALLOWWOOD
# wordmark, then "Early Access" a bar later. The music fades out over the end.

const Shots := preload("res://tools/trailer/shots.gd")
const Cut := preload("res://tools/trailer/cut.gd")
# The lightning flashes once as the name comes up, about a second in. See storm.gd's FLASH_LUCK.
const END_FLASH_LUCK := 295


func setup(stage) -> void:
	var storm := _storm_shot()
	var lasted := 0.0
	var drift := Vector2.ZERO
	if storm.is_empty():
		# Without the storm shot, it holds the storm from its own start, so there's a jump where the end begins.
		push_error("The end carries on from the storm shot, and shots.gd has none: keep a shot called storm before the end, or change scenes/end.gd.")
	else:
		lasted = Cut.seconds(storm.bars)
		drift = storm.camera.drift
	super.setup(stage)
	stage.hour(HOUR + lasted / Day.SECONDS_AN_HOUR)
	stage.look(CAMERA + Iso.map_direction(drift), stage.turn, stage.zoom)
	if stage.words != null:
		stage.words.end_card(-1.0)


func _flash_luck() -> int:
	return END_FLASH_LUCK


# It's been storming a while: all in, from the first frame.
func _weather(stage) -> void:
	stage.weather("storm")


func step(stage, into: float, length: float) -> void:
	super.step(stage, into, length)
	if stage.words != null:
		stage.words.end_card(into)


static func _storm_shot() -> Dictionary:
	for shot in Shots.SHOTS:
		if shot.scene == "storm":
			return shot
	return {}
