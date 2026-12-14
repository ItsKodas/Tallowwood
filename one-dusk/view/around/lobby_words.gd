class_name LobbyWords
extends RefCounted

# What each job is for, and what we're waiting for before anyone can start.

const ICONS := {"grower": "tomato", "cook": "spoon", "fire": "flame", "builder": "hammer", "yard_boss": "park"}
const FOR := {
	"grower": "Picks tomatoes and chops them.", "cook": "Runs the sauce and picks the dishes.", "fire": "Lays the fires and smokes the beef.",
	"builder": "Builds, carries and fixes.", "yard_boss": "Parks trucks and takes orders.",
}


# badges is Session.jobs, and players is everyone here, the host first.
static func status(badges: Dictionary, players: Array, me: String) -> String:
	var picking := CrewJobs.still_picking(badges, players)
	if picking.has(me):
		return "Pick a job."
	if not picking.is_empty():
		return "Waiting for %s to pick a job." % PlainList.of(picking)
	if players.size() == 1:
		return "On your own, you do every job. Friends can still join you."
	if me != players[0]:
		return "Waiting for %s to start." % players[0]
	return "Everyone's got a job. Nobody else can join once you start."


static func can_start(badges: Dictionary, players: Array, me: String) -> bool:
	return not players.is_empty() and me == players[0] and CrewJobs.still_picking(badges, players).is_empty()


# What the game keeps and who reads it, for everyone before we start.
static func early_test(players: Array, me: String) -> String:
	return ConnectWords.EARLY_TEST % ("you'll" if me == players[0] else "%s will" % players[0])
