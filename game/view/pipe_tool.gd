class_name PipeTool
extends RefCounted

# Drawing pipes in build mode, and rubbing them out. A drag lays a line, along and then across, once the button comes up. Rubbing out
# goes tile by tile under the pointer. PipesLook draws what's shown here.

const DRAW := "draw"
const RUB_OUT := "rub_out"

const HOW_TO_DRAW := "Drag to place pipe"
const HOW_TO_RUB := "Drag along pipe to remove it"
const LAYING := "%d tiles of pipe"
const LAYING_ONE := "1 tile of pipe"
const THERE_ALREADY := "There's pipe here already"
const JOIN_IT := "Click to join it up"
const ROOF_JOINED := "Roof, %d tiles\nJoined to the tank."
const ROOF_NOT := "Roof, %d tiles\nNot joined to the tank."

var does := DRAW:
	set(value):
		does = value
		stop()
# What a drag would lay, or what's under the pointer to be rubbed out: tiles, for PipesLook.
var shown: Array[Vector2i] = []
# How requests are sent, for tests to look at.
var ask := func(what: String, args: Dictionary) -> void: Session.ask(what, args)

# Where a drag of pipe began, or null, and whether it goes along x first.
var _from: Variant = null
var _along_x := true
# While rubbing out: the last tile I was over, or null, and {tile: true} for what I've asked to have out.
var _rubbed_to: Variant = null
var _rubbed := {}


func stop() -> void:
	_from = null
	_rubbed_to = null
	_rubbed.clear()
	shown = []


func is_dragging() -> bool:
	return _from != null or _rubbed_to != null


# Once a frame, with the tile under the pointer. Gives the words for beside it.
func step(state: Dictionary, cell: Vector2i, was_pressed: bool, is_pressed: bool) -> String:
	return _rub_out(state, cell, was_pressed, is_pressed) if does == RUB_OUT else _draw(state, cell, was_pressed, is_pressed)


func _draw(state: Dictionary, cell: Vector2i, was_pressed: bool, is_pressed: bool) -> String:
	if was_pressed:
		_from = cell
		_along_x = true
	if _from == null:
		_show_one(cell, Plot.is_land(cell) and not state.pipes.has(cell))
		var about := about_tile(state, cell)
		return about if about != "" else HOW_TO_DRAW if Plot.is_land(cell) else Pipes.NOT_OUR_LAND
	var from: Vector2i = _from
	# Whichever way I first went.
	if (cell - from).abs().x + (cell - from).abs().y == 1:
		_along_x = cell.y == from.y
	var line := bent(from, cell, _along_x)
	shown = line.filter(func(one: Vector2i) -> bool: return Plot.is_land(one) and not state.pipes.has(one))
	if is_pressed:
		return "" if shown.is_empty() else LAYING_ONE if shown.size() == 1 else LAYING % shown.size()
	_from = null
	var unjoined := taker_at(state, cell) if cell == from else 0
	if unjoined != 0:
		ask.call("join_up", {"ids": [unjoined]})
	else:
		_send(shown, true)
	shown = []
	return ""


func _rub_out(state: Dictionary, cell: Vector2i, was_pressed: bool, is_pressed: bool) -> String:
	if was_pressed:
		_rubbed_to = cell
		_rubbed.clear()
	if _rubbed_to == null:
		_show_one(cell, state.pipes.has(cell))
		return HOW_TO_RUB
	var goes: Array[Vector2i] = []
	for one in bent(_rubbed_to, cell, true):
		if state.pipes.has(one) and not _rubbed.has(one):
			_rubbed[one] = true
			goes.append(one)
	_send(goes, false)
	_rubbed_to = cell if is_pressed else null
	shown = []
	return ""


func _show_one(cell: Vector2i, is_shown: bool) -> void:
	shown = []
	if is_shown:
		shown.append(cell)


func _send(cells: Array, is_on: bool) -> void:
	for i in range(0, cells.size(), Pipes.MOST_AT_ONCE):
		ask.call("pipe", {"cells": cells.slice(i, i + Pipes.MOST_AT_ONCE), "is_on": is_on})


# Every tile from one to another, with one corner.
static func bent(from: Vector2i, to: Vector2i, along_x: bool) -> Array[Vector2i]:
	var corner := Vector2i(to.x, from.y) if along_x else Vector2i(from.x, to.y)
	var out: Array[Vector2i] = [from]
	for end: Vector2i in [corner, to]:
		var at: Vector2i = out.back()
		var step := (end - at).sign()
		while at != end:
			at += step
			out.append(at)
	return out


# Something there that takes water and isn't joined, or 0.
static func taker_at(state: Dictionary, cell: Vector2i) -> int:
	for id: int in Pipes.left_out(state, true) + Pipes.planned_left_out(state):
		if Plot.cells_of(state.builds.get(id, state.wanted.get(id))).has(cell):
			return id
	return 0


# What's on a tile, as far as water goes, or "".
static func about_tile(state: Dictionary, cell: Vector2i) -> String:
	var unjoined := taker_at(state, cell)
	if unjoined != 0:
		var build: Dictionary = state.builds.get(unjoined, state.wanted.get(unjoined))
		return "\n".join([Things.BUILDS[build.what].name, Pipes.NOT_JOINED, JOIN_IT])
	for id: int in Pipes.net(state).builds.keys() + [Water.tank_in(state)]:
		if id != 0 and Plot.cells_of(state.builds[id]).has(cell):
			return Hands.tell_of_water(state, id)
	for roof: Dictionary in Pipes.net(state).roofs:
		if roof.cells.has(cell):
			return (ROOF_JOINED if roof.is_joined else ROOF_NOT) % roof.cells.size()
	if state.pipes.has(cell):
		return THERE_ALREADY if Pipes.net(state).cells.has(cell) else Pipes.NOT_JOINED
	return ""
