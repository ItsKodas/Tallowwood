class_name LookShot
extends SubViewport

# A little picture of a head, a shirt, some pants or boots, for the buttons that change them and the slots they go in.

# What's in the middle, how much shows from top to bottom, how far it's turned, how big the picture is,
# and which choices change it.
const VIEWS := {
	"head": {"middle": {"male": 1.68, "female": 1.6}, "high": 0.56, "turn": 0.55, "cells": Vector2i(19, 18),
		"needs": ["skin", "hair", "hair_color", "beard", "hat", "color", "eyes", "nose", "mouth", "glasses"]},
	"face": {"middle": {"male": 1.675, "female": 1.595}, "high": 0.47, "turn": 0.4, "cells": Vector2i(23, 20),
		"needs": ["skin", "hair", "hair_color", "beard", "hat", "color", "eyes", "nose", "mouth", "glasses"]},
	"top": {"middle": {"male": 1.17, "female": 1.1}, "high": 0.82, "turn": 0.3, "cells": Vector2i(19, 19),
		"needs": ["skin", "top", "color", "pants", "pants_color"]},
	"pants": {"middle": {"male": 0.71, "female": 0.67}, "high": 1.42, "turn": 0.62, "cells": Vector2i(14, 23),
		"needs": ["skin", "top", "color", "pants", "pants_color", "shoes", "shoe_color"]},
	# Narrower pants from the waist down to the ankles, and the feet alone, for the creator's rows.
	"legs": {"middle": {"male": 0.56, "female": 0.54}, "high": 0.88, "turn": 0.62, "cells": Vector2i(10, 13),
		"needs": ["skin", "top", "color", "pants", "pants_color", "shoes", "shoe_color"]},
	"feet": {"middle": {"male": 0.11, "female": 0.11}, "high": 0.3, "turn": 0.75, "cells": Vector2i(12, 9),
		"needs": ["skin", "pants", "pants_color", "shoes", "shoe_color"]},
	"boots": {"middle": {"male": 0.14, "female": 0.14}, "high": 0.42, "turn": 0.75, "cells": Vector2i(21, 15),
		"needs": ["skin", "pants", "pants_color", "shoes", "shoe_color"]},
}

var _figure := Figure.new()
var _camera := Camera3D.new()
var _view: Dictionary


# finer is how many times as many pixels, for when it's drawn bigger.
func _init(part: String, finer := 1) -> void:
	_view = VIEWS[part]
	own_world_3d = true
	transparent_bg = true
	size = _view.cells * finer
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = _view.high
	add_child(_camera)
	_figure.show_only("head" if part == "face" else part)
	_figure.rotation.y = _view.turn
	add_child(_figure)
	Stage.light_figure(self)


# Always at middle height and a regular build, so the camera's on them and every picture matches the rest.
func show_look(look: Dictionary, mood := Moods.PLAIN) -> void:
	_figure.mood = mood
	_figure.wear(look.merged({"height": "middle", "build": "regular"}, true))
	_camera.position = Vector3(0.0, _view.middle[look.gender], 4.0)
	render_target_update_mode = SubViewport.UPDATE_ONCE
