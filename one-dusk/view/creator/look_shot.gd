class_name LookShot
extends SubViewport

# A little picture of a head, a shirt or some pants, for the buttons that change them.

# What's in the middle, how much shows from top to bottom, how far it's turned, how big the picture is,
# and which choices change it.
const VIEWS := {
	"head": {"middle": {"male": 1.68, "female": 1.6}, "high": 0.56, "turn": 0.55, "cells": Vector2i(19, 18),
		"needs": ["skin", "hair", "hair_color", "beard", "hat", "color"]},
	"top": {"middle": {"male": 1.17, "female": 1.1}, "high": 0.82, "turn": 0.3, "cells": Vector2i(19, 19),
		"needs": ["skin", "top", "color", "pants", "pants_color"]},
	"pants": {"middle": {"male": 0.71, "female": 0.67}, "high": 1.42, "turn": 0.62, "cells": Vector2i(14, 23),
		"needs": ["skin", "top", "color", "pants", "pants_color"]},
}

var _figure := Figure.new()
var _camera := Camera3D.new()
var _view: Dictionary


func _init(part: String) -> void:
	_view = VIEWS[part]
	own_world_3d = true
	transparent_bg = true
	size = _view.cells
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = _view.high
	add_child(_camera)
	_figure.show_only(part)
	_figure.rotation.y = _view.turn
	add_child(_figure)
	Stage.light_figure(self)


func show_look(look: Dictionary) -> void:
	_figure.wear(look)
	_camera.position = Vector3(0.0, _view.middle[look.gender], 4.0)
	render_target_update_mode = SubViewport.UPDATE_ONCE
