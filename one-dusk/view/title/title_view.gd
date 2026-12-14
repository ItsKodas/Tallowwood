class_name TitleView
extends Control

signal fitted

# The picture behind the title screen: the last sun on the Glass House Mountains, which slide slowly by, the
# bush in front of them a little quicker, the sign with the game's name, and the highway. The window is always about
# this many small pixels high, so it's laid out the same on every screen.

const ROWS := 240.0
# And never fewer across, or the buttons wouldn't fit.
const COLUMNS := 275.0
# A window nearly big enough for the next size up gets it.
const NEARLY := 0.25
const HOUR := 18.0
# Everything up and down is in small pixels from the bottom.
const LAND := 72
const ROAD_HIGH := 118
const SIGN_FROM_TOP := 0.03
# Small pixels a second.
const CLOUD_SPEED := 1.2
# The trees are low, so they never hide the mountains.
const STRIPS := {
	"peaks": {"speed": 3.0, "cells": Vector2i(Peaks.LENGTH, Peaks.HIGH)},
	"bush": {"speed": 9.0, "cells": Vector2i(840, 16), "each_unit": 3.0},
	"gums": {"speed": 17.0, "cells": Vector2i(960, 30), "each_unit": 5.0},
}

# How many pixels of the window one small pixel is across.
var each := 3
# The window in small pixels.
var cells := Vector2i(427, 240)
var road: TitleRoad

var _light := DayLight.at(HOUR, SkyLight.CLEAR)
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
	var trees := {
		"bush": TreeLine.blocks(280.0, 1.5, 1.1, 1.5, 5),
		"gums": TreeLine.blocks(192.0, 9.0, 1.2, 1.0, 9),
	}
	for name in STRIPS:
		if trees.has(name):
			_strips[name] = _live_layer(TitleStrip.new(trees[name], STRIPS[name].cells, STRIPS[name].each_unit, _light))
		else:
			_strips[name] = _layer(ImageTexture.create_from_image(Peaks.picture()))
	_sign.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sign.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(_sign)
	road = TitleRoad.new(_light)
	_road_layer = _live_layer(road)
	for child in get_children():
		if child is Control:
			child.mouse_filter = Control.MOUSE_FILTER_IGNORE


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
	_road_layer.material.set_shader_parameter("pattern_gone", road.gone * road.each_unit())


static func size_of_each(window: Vector2) -> int:
	return maxi(mini(floori(window.y / ROWS + NEARLY), floori(window.x / COLUMNS)), 1)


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
		_place(_strips[name], Vector2i(0, ground - high), Vector2i(cells.x, high))
	var top := roundi(cells.y * SIGN_FROM_TOP)
	var board := TitleSign.size()
	_sign.texture = ImageTexture.create_from_image(TitleSign.picture(ground - top))
	_place(_sign, Vector2i(roundi((cells.x - board.x) / 2.0), top), Vector2i(board.x, ground - top))
	_place(_road_layer, Vector2i(0, cells.y - ROAD_HIGH), Vector2i(cells.x, ROAD_HIGH))
	road.show_size(Vector2i(cells.x, ROAD_HIGH))
	fitted.emit()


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
