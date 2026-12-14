class_name Brand
extends RefCounted

# What the game's called, which is only for now. To change it, change these, then config/name in project.godot and the
# names in export_presets.cfg, and run tools/make_splash.gd. Any new letters need drawing in sign_letters.gd. Saves stay
# where they are whatever it's called, because project.godot has its own name for their folder.

const NAME := "Dusk One"
# The same on the big sign, a line each. The route marker goes after the last.
const SIGN := ["DUSK", "ONE"]
