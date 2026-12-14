class_name Refusals
extends RefCounted

# What I've just been told no about, each for a few seconds. Overlay writes them above my head.

const SECONDS := 3.0

var _said: Array[Dictionary] = []


func say(why: String) -> void:
	_said.assign(_said.filter(func(one): return one.why != why))
	_said.append({"why": why, "left": SECONDS})


func step(seconds: float) -> void:
	for one in _said:
		one.left -= seconds
	_said.assign(_said.filter(func(one): return one.left > 0.0))


func showing() -> Array:
	return _said.map(func(one): return one.why)


func clear() -> void:
	_said.clear()
