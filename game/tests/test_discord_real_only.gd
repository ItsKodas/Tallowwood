extends RefCounted

# Only the real game tells Discord what you're doing, so a copy run from the editor, for a test or a try-out never
# shows up as you playing.


func test_only_the_real_game_reaches_discord(t):
	var main: Main = load("res://view/main.tscn").instantiate()
	# Tests run from the project, never from an exported game, so this copy mustn't reach Discord.
	t.eq(main.uses_discord, false, "not this copy, run for tests")
	main.free()
