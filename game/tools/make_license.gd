extends SceneTree

# Writes the licenses that have to go with every copy of the game, because it has Godot inside it:
# godot --headless --path . -s tools/make_license.gd

const FILE := "res://dist/GODOT-LICENSE.txt"


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(FILE.get_base_dir())
	var out := FileAccess.open(FILE, FileAccess.WRITE)
	out.store_string("Dusk One is made with the Godot Engine, which comes with this license:\n\n%s\n\nGodot includes work by others:\n" % Engine.get_license_text())
	for part in Engine.get_copyright_info():
		out.store_string("\n%s\n" % part.name)
		for piece in part.parts:
			out.store_string("  Copyright %s\n  License: %s\n" % ["; ".join(piece.copyright), piece.license])
	var licenses := Engine.get_license_info()
	for name in licenses:
		out.store_string("\n----- %s -----\n\n%s\n" % [name, licenses[name]])
	out.close()
	quit()
