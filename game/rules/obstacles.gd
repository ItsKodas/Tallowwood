class_name Obstacles
extends RefCounted

# What nobody can walk through: whole tiles, and the walls between them. Doors open, so they're only here for helping people
# through.

var cells := {}
var edges := {}
var doors := {}


# Whether someone can go straight from one tile to the next.
func is_open(from: Vector2i, to: Vector2i) -> bool:
	return not cells.has(to) and not edges.has(Edges.between(from, to))
