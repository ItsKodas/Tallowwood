extends "res://tools/trailer/scene.gd"

# Late, with the last of the cars gone: the four of them round the fire. Then the name comes up over it.

const Place := preload("res://tools/trailer/place.gd")
const Cut := preload("res://tools/trailer/cut.gd")
const HOUR := 21.2
# In bars: the wordmark's all there as the song hits, with its lines a bar later, on the last note.
const CARD := 2.6


func _init() -> void:
	stop = "everything"


func setup(stage) -> void:
	stage.weather("clear")
	Session.world.traffic.clear()
	Place.light(stage, HOUR)
	var benches: Array = Place.all_of("log_bench")
	for i in 4:
		stage.mate(stage.MATES[i], Vector2(64.5 + (i % 2), 4.5 if i < 2 else 8.5), PI / 2.0 if i < 2 else -PI / 2.0, "", "")
		Session.world.set_person(stage.MATES[i], {"seat": {"id": benches[i / 2], "place": i % 2, "is_turned": false}})
	stage.look(Vector2(65.5, 6.5), stage.turn, stage.zoom)
	if stage.words != null:
		stage.words.end_card(-1.0)


func step(stage, into: float, _length: float) -> void:
	if stage.words != null:
		stage.words.end_card(into - CARD * Cut.BAR)
