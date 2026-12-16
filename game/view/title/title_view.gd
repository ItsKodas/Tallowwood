class_name TitleView
extends Control

signal fitted

# The picture behind the title screen: the last sun on the Glass House Mountains, which slide slowly by, the
# pine plantations in front of them a little quicker, the sign with the game's name, and the highway. The window is
# always at least this many small pixels high, so there's room for all of it.

const ROWS := 240.0
# And never fewer across, or the buttons wouldn't fit.
const COLUMNS := 366.0
const HOUR := 18.0
# Everything up and down is in small pixels from the bottom.
const LAND := 72
const ROAD_HIGH := 124
# The name sits halfway between the top of the window and the treeline. But never closer to the top than this.
const SIGN_TOP := 4
# Small pixels a second.
const CLOUD_SPEED := 1.2
# up is how far it stands above the land. The mountains are lifted so the pines only cover the ground in front of them.
const STRIPS := {
	"peaks": {"speed": 3.0, "cells": Vector2i(Peaks.LENGTH, Peaks.HIGH), "up": 50},
	"far_pines": {"speed": 9.0, "cells": Vector2i(840, 44), "up": 14},
	"pines": {"speed": 17.0, "cells": Vector2i(960, 53), "up": 5},
}

# How many pixels of the window one small pixel is across.
var _has_blown := false
var each := 3
# The window in small pixels.
var cells := Vector2i(427, 240)
var road: TitleRoad

var _light := DayLight.at(HOUR)
var _sky := ColorRect.new()
var _strips := {}
var _sign := TextureRect.new()
var _road_layer: TextureRect
var _time := 0.0


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky.material = _material(preload("res://view/title/title_sky.gdshader"))
	_sky.material.set_shader_parameter("high", _light.sky)
	_sky.material.set_shader_parameter("low", _light.horizon)
	add_child(_sky)
	var pictures := {
		"peaks": Peaks.picture(),
		"far_pines": Pines.picture(STRIPS.far_pines.cells, 4, 8.0, 10.0, 0.2, 0.2, 0.15, 5),
		"pines": Pines.picture(STRIPS.pines.cells, 3, 16.0, 17.0, 0.34, 0.0, 0.5, 9),
	}
	for name in STRIPS:
		_strips[name] = _layer(ImageTexture.create_from_image(pictures[name]))
	_sign.texture = ImageTexture.create_from_image(TitleSign.picture())
	_sign.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sign.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	road = TitleRoad.new(_light)
	_road_layer = _live_layer(road)
	# In front, because in a short window the wires come up to it.
	add_child(_sign)
	for child in get_children():
		if child is Control:
			child.mouse_filter = Control.MOUSE_FILTER_IGNORE


# We're driving along with the window down, so there's the road, and whatever train's beside us.
func sound(sounds: Sounds) -> void:
	sounds.keep("title tyres", "tyres", 0.12, 0.85)
	sounds.keep("title engine", "engine_ute", 0.14, 0.85)
	var near := road.trains.nearness(road.width())
	if road.trains.going != "":
		var is_freight := road.trains.going == TitleTrains.FREIGHT
		sounds.keep("title " + road.trains.going, "freight" if is_freight else "train", near * 0.9)
		# The long ones blow for the crossing.
		if is_freight and not _has_blown:
			sounds.play("train_horn")
		_has_blown = is_freight
	else:
		_has_blown = false


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit()


# It waits where it is while nobody can see it.
func _process(delta: float) -> void:
	if is_visible_in_tree():
		step(delta)


func step(seconds: float) -> void:
	_time += seconds
	_sky.material.set_shader_parameter("drifted", _time * CLOUD_SPEED)
	for name in _strips:
		var length: float = STRIPS[name].cells.x * each
		_strips[name].material.set_shader_parameter("gone", floorf(fposmod(_time * STRIPS[name].speed * each, length)))
	road.step(seconds)
	_road_layer.material.set_shader_parameter("pattern_gone", roundf(road.gone * road.each_unit()))


static func size_of_each(window: Vector2) -> int:
	return maxi(mini(floori(window.y / ROWS), floori(window.x / COLUMNS)), 1)


# What's drawn first, one after the other.
func parts() -> Array:
	return get_children() + road.parts()


# How big a small pixel is in the units everything on the screen is laid out in.
func unit() -> float:
	return each * get_viewport_rect().size.y / get_window().size.y


func _fit() -> void:
	var window := Vector2(get_window().size)
	each = size_of_each(window)
	cells = Vector2i((window / each).ceil())
	_place(_sky, Vector2i.ZERO, cells)
	var ground := cells.y - LAND
	_sky.material.set_shader_parameter("ground", float(ground))
	for name in _strips:
		var high: int = STRIPS[name].cells.y
		_place(_strips[name], Vector2i(0, ground - high - STRIPS[name].up), Vector2i(cells.x, high))
	var board := TitleSign.size()
	_place(_sign, Vector2i(roundi((cells.x - board.x) / 2.0), sign_top(cells.y)), board)
	_place(_road_layer, Vector2i(0, cells.y - ROAD_HIGH), Vector2i(cells.x, ROAD_HIGH))
	road.show_size(Vector2i(cells.x, ROAD_HIGH))
	fitted.emit()


# How far down the name's top is, in a window this many small pixels high.
static func sign_top(rows: int) -> int:
	return maxi(roundi((treeline(rows) - TitleSign.size().y) / 2.0), SIGN_TOP)


# How far down the top of the pines is.
static func treeline(rows: int) -> int:
	return rows - LAND - STRIPS.pines.up - STRIPS.pines.cells.y


func _place(layer: Control, corner: Vector2i, size_in_cells: Vector2i) -> void:
	layer.position = corner * unit()
	layer.size = size_in_cells * unit()
	if layer.material != null:
		layer.material.set_shader_parameter("each", float(each))
		layer.material.set_shader_parameter("cells", Vector2(size_in_cells))


func _live_layer(picture: SubViewport) -> TextureRect:
	var out := _layer(picture.get_texture())
	out.add_child(picture)
	return out


func _layer(picture: Texture2D) -> TextureRect:
	var out := TextureRect.new()
	out.texture = picture
	out.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	out.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	out.material = _material(preload("res://view/title/title_layer.gdshader"))
	add_child(out)
	return out


static func _material(shader: Shader) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = shader
	out.set_shader_parameter("nearest_color", Palette.kept_colors())
	return out
