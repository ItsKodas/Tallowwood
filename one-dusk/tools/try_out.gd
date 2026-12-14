extends Node

# Starts the game from the command line, until there's a lobby. Run from the project's folder:
#   godot --path one-dusk                                you, with bots in the other four jobs
#   godot --path one-dusk -- --job cook                  the same, in the job you name (see JOBS in view/goals.gd)
#   godot --path one-dusk -- --alone                     only you
#   godot --path one-dusk -- --friends 1 --bots 3        you, three bots, and room for one friend to join
#   godot --path one-dusk -- --join 26.12.34.56          joins someone who's hosting
# Also: --name Jo, --color blue, --hat straw, --evening 2, --copy 2 (for a second copy on one PC) and
# --delay 150 (milliseconds added each way, for testing).
# For pictures and measuring, see shot.gd.

const DEFAULT_BOTS := 4
const ALL_JOBS := "grower+cook+fire+builder+yard_boss"

var bots: Array[BotPlayer] = []
var options := {}

var _main: Main
var _crew_size := 1
var _notice := Notice.new()


func _init(main: Main) -> void:
	_main = main


# {"join": "26.1.2.3", "alone": ""} from "--join=26.1.2.3 --alone" or "--join 26.1.2.3 --alone".
static func read(words: PackedStringArray) -> Dictionary:
	var out := {}
	var waiting := ""
	for word in words:
		if word.begins_with("--"):
			waiting = word.trim_prefix("--").get_slice("=", 0)
			out[waiting] = word.substr(word.find("=") + 1) if word.contains("=") else ""
		elif waiting != "":
			out[waiting] = word
			waiting = ""
	return out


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
	options = read(OS.get_cmdline_user_args())
	get_window().title = "One Dusk"
	if options.has("copy"):
		Session.folder = "user://copy_%d/" % options.copy.to_int()
		DirAccess.make_dir_recursive_absolute(Session.folder)
	Session.test_delay = options.get("delay", "0").to_float() / 1000.0
	_main.panels.add_child(_notice)
	Session.could_not_join.connect(func(why): _say(why))
	Session.lost_host.connect(func(): _say("Lost the host."))
	if options.has("join"):
		_join()
	else:
		_host()
	if options.has("shot") or options.has("measure"):
		add_child(load("res://tools/shot.gd").new(self, _main))


func _process(_delta: float) -> void:
	if Session.is_host() and Session.world == null and Session.looks.size() >= _crew_size:
		Session.start_evening(options.get("evening", "1").to_int(), share_jobs(Session.looks.keys(), options.get("job", "builder")))


func _join() -> void:
	if Session.join(options.join, _look()) != OK:
		_say(Session.CANT_REACH)


func _host() -> void:
	if Session.host(_look()) != OK:
		_say("Another copy on this PC is already hosting.")
		return
	var how_many: int = 0 if options.has("alone") else options.get("bots", str(DEFAULT_BOTS)).to_int()
	_crew_size = 1 + how_many + options.get("friends", "0").to_int()
	for i in how_many:
		bots.append(BotPlayer.new(i))
		add_child(bots.back())


func _look() -> Dictionary:
	return {"name": options.get("name", "Sam"), "color": options.get("color", "red"), "hat": options.get("hat", "cap")}


func _say(what: String) -> void:
	print(what)
	_notice.say(what, {"Quit": func(): get_tree().quit()})
