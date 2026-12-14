extends Node

# Starts a game from the command line without the opening or the lobby, for testing. Run from the project's folder:
#   godot --path one-dusk                                the title screen, as friends see it
#   godot --path one-dusk -- --bots 4                    you, with bots in the other four jobs
#   godot --path one-dusk -- --job cook                  the same, in the job you name (see JOBS in view/goals.gd)
#   godot --path one-dusk -- --alone                     only you
#   godot --path one-dusk -- --friends 1 --bots 3        you, three bots, and room for one friend to join
#   godot --path one-dusk -- --join 26.12.34.56          joins someone who's hosting
# Also: --name Jo, --color blue, --hat straw, --evening 2 and --delay 150 (milliseconds added each way, for testing).
# --copy 2 is for a second copy on one PC. By itself it goes to the title screen.
# For pictures and measuring, see shot.gd.

const DEFAULT_BOTS := 4
const ALL_JOBS := "grower+cook+fire+builder+yard_boss"

var bots: Array[BotPlayer] = []
var options := {}

var _main: Main
var _crew_size := 1


func _init(main: Main, given: Dictionary) -> void:
	_main = main
	options = given


# The host, who is first, builds unless they ask for another job. Bots can run a kitchen without that, but not without
# the others.
static func share_jobs(players: Array, hosts_job := "builder") -> Dictionary:
	if players.size() == 1:
		return {players[0]: ALL_JOBS}
	var jobs: Array = Tuning.BADGES_BY_CREW[players.size()].duplicate()
	var mine: int = jobs.find_custom(func(job): return job.split("+").has(hosts_job))
	var out := {players[0]: jobs.pop_at(maxi(mine, 0))}
	for i in range(1, players.size()):
		out[players[i]] = jobs[i - 1]
	return out


func _ready() -> void:
	Session.test_delay = options.get("delay", "0").to_float() / 1000.0
	if options.has("join"):
		_main.around.join(options.join, _look())
	else:
		_host()
	if options.has("shot") or options.has("measure"):
		add_child(load("res://tools/shot.gd").new(self, _main))


func _process(_delta: float) -> void:
	if Session.is_host() and Session.world == null and Session.looks.size() >= _crew_size:
		Session.start_evening(options.get("evening", "1").to_int(), share_jobs(Session.looks.keys(), options.get("job", "builder")))


func _host() -> void:
	if not _main.around.host(_look()):
		return
	var how_many: int = 0 if options.has("alone") else options.get("bots", str(DEFAULT_BOTS)).to_int()
	_crew_size = 1 + how_many + options.get("friends", "0").to_int()
	for i in how_many:
		bots.append(BotPlayer.new(i))
		add_child(bots.back())


func _look() -> Dictionary:
	return {"name": options.get("name", "Sam"), "color": options.get("color", "red"), "hat": options.get("hat", "cap")}
