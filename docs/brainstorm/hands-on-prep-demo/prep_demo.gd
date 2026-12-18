extends SceneTree

# Demo for the hands-on prep (not for GitHub). Play:  godot --path game -s res://tools/prep_demo.gd
# Watch it make every dish and take pictures:        godot --path game -s res://tools/prep_demo.gd -- watch
# The same with clicks alone, no drags:               godot --path game -s res://tools/prep_demo.gd -- watch clicks

var _kept: RefCounted


func _initialize() -> void:
	_kept = load("res://tools/prep_demo_setup.gd").new()
	_kept.clicks = "clicks" in OS.get_cmdline_user_args()
	_kept.run(self, "watch" in OS.get_cmdline_user_args())
