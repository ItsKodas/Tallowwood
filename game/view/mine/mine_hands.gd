class_name MineHands
extends RefCounted

# What my hands can do in the mine, as TownHands is for town. Hands stands down away from the stop, so Main sends the F key and the
# mouse button here instead, except with the Off hand picked, when a click's for my light. The hint and F both go by target(), so
# they always agree.

# F or a click at a slab whose wedges can be set or struck: Main opens its strip.
@warning_ignore("unused_signal")
signal wedges_asked(face: int)
# Why something can't be done, for the news.
@warning_ignore("unused_signal")
signal said(text: String)

const HEAD_HOME := "Head home"

# Where on the ground, in the mine's own cells, a spot in the window is. See Hands.ground_under.
var ground_under: Callable
var _folks: Folks
# Whether the mouse button's down on the mine, and where the mouse is.
var _is_pressed := false
var _pointer := Vector2.ZERO


func _init(folks: Folks) -> void:
	_folks = folks


# Whether I'm in the mine, so that any of this is for me.
func is_in() -> bool:
	return Session.is_in() and _folks.place == Mine.IN_MINE and Homestead.where_of(Session.state, Session.me) == Mine.IN_MINE


# What F does now: {"home": true}, or {} for nothing.
func target() -> Dictionary:
	return pick(_folks.spot) if is_in() else {}


# What F means for someone standing at spot, in the mine's own cells.
static func pick(spot: Vector2) -> Dictionary:
	if spot.distance_to(Mine.SIGNPOST) <= Homestead.REACH and not Mine.is_underground(spot):
		return {"home": true}
	return {}


# The line above the hotbar, or [].
func hint() -> Array:
	if target().has("home"):
		return [Keys.part("use_facing"), {"words": HEAD_HOME}]
	return []


# F, with no panel open. Whether it did anything.
func use() -> bool:
	if target().has("home"):
		Session.ask("mine_home")
		return true
	return false


# The left button going down or coming up on the mine.
func press(is_down: bool) -> void:
	_is_pressed = is_down


# Once a frame while I'm in the mine, after Hands has let go of whatever I was working at and before Folks draws me, so what's set on
# Folks here stands. is_free is false while a panel or a box has the mouse.
func step(_seconds: float, pointer: Vector2, is_free: bool) -> void:
	_pointer = pointer
	if not is_free:
		_is_pressed = false


# Something in state.mine changed (see Slabs.apply).
func heard(_change: Dictionary) -> void:
	pass


# I've left the mine, or the game.
func let_go() -> void:
	_is_pressed = false
