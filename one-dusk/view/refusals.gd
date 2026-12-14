class_name Refusals
extends RefCounted

# What I've just been told no about, each for a few seconds. Guide writes them above my head. What I've just tasted is
# kept the same way.

const SECONDS := 3.0

var _seconds: float
var _said: Array[Dictionary] = []


func _init(seconds := SECONDS) -> void:
	_seconds = seconds


func say(why: String) -> void:
	_said.assign(_said.filter(func(one): return one.why != why))
	_said.append({"why": why, "left": _seconds})


func step(seconds: float) -> void:
	for one in _said:
		one.left -= seconds
	_said.assign(_said.filter(func(one): return one.left > 0.0))


func showing() -> Array:
	return _said.map(func(one): return one.why)


func clear() -> void:
	_said.clear()
