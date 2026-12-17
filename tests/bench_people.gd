extends SceneTree

# How quick strangers and players are to step and draw, with 20 strangers and 6 of us, then 40 and 10. Not one of the tests:
# it needs a window, and its numbers go by the PC. The bench is in bench_people_body.gd, loaded once the game's ready.
#
#   godot --path game -s tests/bench_people.gd --position 4640,90


func _initialize() -> void:
	await process_frame
	await load("res://tests/bench_people_body.gd").new().run(self)
	quit()
