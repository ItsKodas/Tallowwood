class_name BotPlayer
extends Node

# A bot as a real player on this PC: its own connection, and a body that walks to each job before doing it.

const SESSION := preload("res://net/session.gd")
const LOOKS := [
	{"name": "Alex", "gender": "female", "skin": "sand", "hair": "long", "hair_color": "red", "color": "green", "hat": "straw", "top": "flannel", "pants": "jeans", "pants_color": "blue"},
	{"name": "Jo", "gender": "female", "skin": "deep", "hair": "curly", "hair_color": "black", "color": "blue", "top": "singlet", "pants": "shorts", "pants_color": "khaki"},
	{"name": "Kit", "gender": "male", "skin": "honey", "hair": "short", "hair_color": "black", "beard": "full", "color": "yellow", "hat": "cap", "top": "hivis", "pants": "cargo", "pants_color": "navy"},
	{"name": "Robin", "gender": "male", "skin": "ivory", "hair": "buzz", "hair_color": "blonde", "beard": "mustache", "color": "pink", "top": "tee", "pants": "overalls", "pants_color": "blue"},
	{"name": "Lee", "gender": "female", "skin": "bronze", "hair": "bun", "hair_color": "dark_brown", "color": "purple", "top": "hoodie", "pants": "track", "pants_color": "charcoal"},
]
const CLOSE_ENOUGH := 0.05
const ANSWERS := {"remember": "", "depended_on": "", "what_they_did": "", "nothing_to_do": "no"}

var bot := Bot.new()
var session: Node = SESSION.new()
# Stands around without working, for pictures.
var is_resting := false

var _look: Dictionary
var _spot := Vector2.ZERO
var _facing := 0.0
var _path: Array = []
var _face_to := Vector2.ZERO
var _number: int
var _asked: Array[String] = []
# Whose order each of the others is doing.
var _tickets := {}


func _init(number: int) -> void:
	_number = number
	_look = LOOKS[number % LOOKS.size()]
	_spot = Walking.START_SPOTS[(number + 1) % Walking.START_SPOTS.size()]


func _ready() -> void:
	session.folder = "user://bots/%s/" % _look.name
	DirAccess.make_dir_recursive_absolute(session.folder)
	add_child(session)
	session.state_changed.connect(_on_state_changed)
	session.answered.connect(_on_answered)
	session.player_moved.connect(_on_player_moved)
	session.asked.connect(_on_asked)
	session.could_not_join.connect(func(why): push_error("%s couldn't join: %s" % [_look.name, why]))
	session.join("127.0.0.1", _look)


# Every second one says yes to another day, so with any number of bots it's up to you.
static func votes_yes(number: int) -> bool:
	return number % 2 == 0


func _process(delta: float) -> void:
	_walk(delta)
	session.move(_spot, _facing, bot.busy() if _path.is_empty() and not is_resting else "", 0 if is_resting else bot.ticket())


func go_to(rect: Rect2, view: Dictionary) -> void:
	var blocked := Walking.blocked_cells(view)
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, Tuning.GRID_WIDTH, Tuning.GRID_HEIGHT)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for cell in blocked:
		grid.set_point_solid(cell)
	var goal := _cell_beside(rect, Walking.open_ground(blocked))
	_path = grid.get_id_path(Vector2i(_spot), goal).map(func(cell): return Vector2(cell) + Vector2.ONE * 0.5)
	_face_to = rect.get_center()


# Nothing is asked for until the body gets there, so nobody works from across the yard.
func _on_state_changed(view: Dictionary) -> void:
	if is_resting or not _path.is_empty() or not view.players.has(session.me):
		return
	var before := bot.doing()
	bot.act(view, session.me, view.players[session.me].badge, _ask)
	var now := bot.doing()
	if now != before and not now.is_empty():
		var rect := _where(now, view)
		if rect.has_area():
			go_to(rect, view)


func _ask(action: String, args: Dictionary) -> void:
	_asked.append(action)
	session.ask(action, args)


func _on_player_moved(player: String, _position: Vector2, _turned: float, _busy: String, ticket: int) -> void:
	_tickets[player] = ticket
	bot.taken = _tickets.values().filter(func(diner): return diner != 0)


func _on_answered(ok: bool, why: String) -> void:
	if _asked.pop_front() == "answer_radio" and ok:
		bot.hear(why)


func _on_asked(what: String) -> void:
	match what:
		PrivateAnswers.ANOTHER_DAY:
			session.answer_another_day(votes_yes(_number))
		PrivateAnswers.QUESTIONS:
			session.answer_questions(ANSWERS)


func _walk(delta: float) -> void:
	if _path.is_empty():
		return
	var ahead: Vector2 = _path[0] - _spot
	_spot = _spot.move_toward(_path[0], Walking.SPEED * delta)
	_facing = lerp_angle(_facing, ahead.angle(), 1.0 - exp(-12.0 * delta))
	if _spot.distance_to(_path[0]) < CLOSE_ENOUGH:
		_path.pop_front()
		if _path.is_empty():
			_facing = (_face_to - _spot).angle()


# Bots think in rougher places than the map has.
static func _where(idea: Dictionary, view: Dictionary) -> Rect2:
	var places := Stations.places(view)
	var args: Dictionary = idea.args
	match idea.at:
		"pots":
			return places[args.pot + ("_fire" if idea.action in ["feed", "light"] else "_pot")]
		"benches":
			return Rect2(args.cell, Vector2.ONE)
		"yard":
			var id: int = args.get("vehicle", 0)
			for diner in view.yard.diners:
				if diner.id == args.get("diner"):
					id = diner.vehicle
			return places.get(Stations.VEHICLE + str(id), Rect2(Layout.yard_cell(view.yard.squares), Vector2.ONE))
	return places.get(idea.at, Rect2())


func _cell_beside(rect: Rect2, open: Dictionary) -> Vector2i:
	var around := rect.grow(1.0)
	var best := Vector2i(_spot)
	var shortest := INF
	for cell: Vector2i in open:
		var middle := Vector2(cell) + Vector2.ONE * 0.5
		var distance := middle.distance_to(_spot)
		if around.has_point(middle) and distance < shortest:
			best = cell
			shortest = distance
	# The road is off the map, so stand at the kerb.
	if shortest == INF:
		best = Vector2i(clampi(int(rect.position.x), 0, Tuning.GRID_WIDTH - 1), Tuning.GRID_HEIGHT - 1)
	return best
