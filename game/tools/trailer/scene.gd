extends RefCounted

# What every scene of the trailer is: a script in scenes/ named for its shot in shots.gd, extending this one. The runner
# opens a fresh stage for each shot, so a scene builds everything it shows and never depends on another.

# Which of the game's part-grown stops it's filmed at (Presets.LIST), or "" for new land. Set it in _init.
var stop := ""


# Once, at the start of the shot, on a fresh stage: the land, the builds, the mates, the hour, the weather, and where the
# camera starts (stage.look). The camera starts at Plot.START with the shot's own turn and zoom until it says otherwise. Keep
# the shot's turn here: a different one glides round on screen, as a player's turning does.
func setup(_stage) -> void:
	pass


# Every frame of the shot, `into` seconds in, of `length`: the mates' moves, the clock and so on. The runner moves the camera
# by the shot's drift on its own.
func step(_stage, _into: float, _length: float) -> void:
	pass
