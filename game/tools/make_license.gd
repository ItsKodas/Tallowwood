extends SceneTree

# Writes the licenses that have to go with every copy of the game, because it has Godot inside it:
# godot --headless --path . -s tools/make_license.gd

const FILE := "res://dist/Tallowwood/GODOT-LICENSE.txt"


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(FILE.get_base_dir())
	var out := FileAccess.open(FILE, FileAccess.WRITE)
	out.store_string("Tallowwood is made with the Godot Engine, which comes with this license:\n\n%s\n\nGodot includes work by others:\n" % Engine.get_license_text())
	for part in Engine.get_copyright_info():
		out.store_string("\n%s\n" % part.name)
		for piece in part.parts:
			out.store_string("  Copyright %s\n  License: %s\n" % ["; ".join(piece.copyright), piece.license])
	var licenses := Engine.get_license_info()
	for name in licenses:
		out.store_string("\n----- %s -----\n\n%s\n" % [name, licenses[name]])
	out.store_string("\n----- Tallowwood also includes -----\n\nThe radio's AAC decoder is under the Mozilla Public License 2.0. It is ported from the AAC decoder in Symphonia, by The Project Symphonia Developers, with code first written for NihAV by Kostya Shishkov. Its source is in the game's public repo, in game/view/radio/. The license is at https://mozilla.org/MPL/2.0/\n")
	out.store_string("\nTallowwood talks to Steam through GodotSteam (libgodotsteam.windows.template_release.x86_64.dll), which comes with this license:\n\n%s\n" % FileAccess.get_file_as_string("res://addons/godotsteam/license.md"))
	out.store_string("\nsteam_api64.dll is Valve's Steamworks API, redistributed under the Steamworks SDK Access Agreement. Copyright Valve Corporation.\n")
	out.close()
	quit()
