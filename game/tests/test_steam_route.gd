extends "res://tests/helper.gd"

# Steam: Link's messages through Steam's relays, beside the usual way.

const NET := preload("res://tests/fake_steam_net.gd")
const STEP := 0.05

var _apps: Array = []
var _links: Array = []
var _heard := {}


func _app(net: Object, id: int) -> SteamApp:
	var app := SteamApp.new()
	app.start(net.app(id))
	_apps.append(app)
	return app


func _link() -> Link:
	var link := Link.new()
	var heard := {"opened": [], "closed": [], "arrived": []}
	_heard[link] = heard
	link.opened.connect(func(peer): heard.opened.append(peer))
	link.closed.connect(func(peer, on_purpose): heard.closed.append([peer, on_purpose]))
	link.arrived.connect(func(peer, kind, body): heard.arrived.append([peer, kind, body]))
	_links.append(link)
	return link


func _run(seconds: float) -> void:
	for i in ceili(seconds / STEP):
		for link in _links:
			link.step(STEP)
		OS.delay_msec(1)


func _done() -> void:
	for link in _links:
		link.close()
	for app in _apps:
		app.free()
	_links.clear()
	_apps.clear()
	_heard.clear()


func _pair() -> Array:
	var net := NET.new()
	var host := _link()
	var friend := _link()
	var host_app := _app(net, 765)
	var friend_app := _app(net, 766)
	return [net, host, friend, host_app, friend_app]


func test_join_and_talk(t) -> void:
	var made := _pair()
	var host: Link = made[1]
	var friend: Link = made[2]
	t.eq(host.host_steam(made[3]), OK)
	t.eq(friend.join_steam(made[4], 765), OK)
	_run(1.0)
	t.eq(_heard[host].opened, [2])
	t.eq(_heard[friend].opened, [Link.HOST])
	friend.send([Link.HOST], "hello", {"version": "1"})
	host.send([2], "refused", {"why": "no"})
	_run(0.2)
	t.eq(_heard[host].arrived.filter(func(heard): return heard[1] != "here"), [[2, "hello", {"version": "1"}]])
	t.eq(_heard[friend].arrived.filter(func(heard): return heard[1] != "here"), [[Link.HOST, "refused", {"why": "no"}]])
	t.eq(host.steam_id_of(2), 766)
	t.eq(host.house_of(2), "steam:766")
	t.eq(host.has_enet(), false)
	_done()


func test_big_message_arrives_whole(t) -> void:
	var made := _pair()
	var host: Link = made[1]
	var friend: Link = made[2]
	host.host_steam(made[3])
	friend.join_steam(made[4], 765)
	_run(0.5)
	var land := PackedByteArray()
	# Random, so squeezing it doesn't help, and still under what a welcome may be.
	land.resize(900000)
	for i in land.size():
		land[i] = randi() % 256
	var welcome := {"player": "Jo", "position": Vector2.ZERO, "facing": 0.0, "state": {"bytes": land}, "party": "", "steam_host": "", "is_new": false}
	t.ok(Messages.pack("welcome", welcome).size() > SteamRoute.PART_BYTES * 1.5, "too big for one Steam message")
	t.ok(Messages.pack("welcome", welcome).size() < Messages.KINDS.welcome.most_bytes, "but not for a welcome")
	host.send([2], "welcome", welcome)
	_run(0.5)
	var welcomes: Array = _heard[friend].arrived.filter(func(heard): return heard[1] == "welcome")
	t.eq(welcomes.size(), 1)
	t.ok(welcomes.size() == 1 and welcomes[0][2].state.bytes == land, "all of it, in order")
	_done()


func test_too_big_is_cut(t) -> void:
	var made := _pair()
	var host: Link = made[1]
	var friend: Link = made[2]
	var friend_api: Object = made[4]._api
	host.host_steam(made[3])
	friend.join_steam(made[4], 765)
	_run(0.5)
	var handle: int = friend.routes()[0]._conns.keys()[0]
	var part := PackedByteArray([SteamRoute.PART])
	part.resize(SteamRoute.PART_BYTES + 1)
	for i in 5:
		friend_api.sendMessageToConnection(handle, part, 8)
	_run(0.3)
	t.eq(_heard[host].closed, [[2, false]])
	t.eq(host.house_of(2), "", "and forgotten")
	_done()


func test_leaving_is_on_purpose(t) -> void:
	var made := _pair()
	var host: Link = made[1]
	var friend: Link = made[2]
	host.host_steam(made[3])
	friend.join_steam(made[4], 765)
	_run(0.5)
	friend.close()
	_run(0.2)
	t.eq(_heard[host].closed, [[2, true]])
	_done()


func test_steam_goes_away(t) -> void:
	var made := _pair()
	var host: Link = made[1]
	var friend: Link = made[2]
	host.host_steam(made[3])
	friend.join_steam(made[4], 765)
	_run(0.5)
	made[0].vanish(765)
	_run(0.2)
	t.eq(_heard[friend].closed, [[Link.HOST, false]])
	t.eq(_heard[host].closed, [[2, false]])
	_done()


func test_nobody_there(t) -> void:
	var made := _pair()
	var friend: Link = made[2]
	t.eq(friend.join_steam(made[4], 999), OK)
	_run(0.2)
	t.eq(_heard[friend].closed, [[Link.HOST, false]], "the same as an address nobody answers")
	_done()


func test_both_routes_at_once(t) -> void:
	var made := _pair()
	var host: Link = made[1]
	var friend: Link = made[2]
	var port := 26900 + OS.get_process_id() % 500
	t.eq(host.host(port), OK)
	t.eq(host.host_steam(made[3]), OK)
	var typed := _link()
	t.eq(typed.join("127.0.0.1", port), OK)
	friend.join_steam(made[4], 765)
	_run(1.0)
	t.eq(_heard[host].opened.size(), 2)
	var steam_peer: int = _heard[host].opened.filter(func(peer): return host.steam_id_of(peer) == 766)[0]
	var enet_peer: int = _heard[host].opened.filter(func(peer): return peer != steam_peer)[0]
	t.eq(host.has_enet(), true)
	made[0].vanish(766)
	_run(0.3)
	t.eq(_heard[host].closed, [[steam_peer, false]])
	host.send([enet_peer], "refused", {"why": "still here"})
	_run(0.3)
	t.eq(_heard[typed].arrived.filter(func(heard): return heard[1] == "refused").size(), 1)
	_done()


func test_latest_only_goes_unreliable(t) -> void:
	var made := _pair()
	var host: Link = made[1]
	var friend: Link = made[2]
	host.host_steam(made[3])
	friend.join_steam(made[4], 765)
	_run(0.5)
	friend.send([Link.HOST], "place", {"position": Vector2.ONE, "facing": 0.0, "held": "", "work": ""})
	friend.send([Link.HOST], "hello", {"version": "1"})
	var sends: Array = made[4]._api.calls.filter(func(call): return call[0] == "send")
	t.eq(sends[-2][3], 1, "place: unreliable, sent at once")
	t.eq(sends[-1][3], 8, "hello: reliable")
	_done()


func test_steam_starts_its_relays_and_sends_fast_enough(t) -> void:
	var made := _pair()
	var calls: Array = made[3]._api.calls
	t.ok(calls.has(["initRelayNetworkAccess"]))
	t.ok(calls.filter(func(call): return call[0] == "setGlobalConfigValueInt32" and call[1] == SteamApp.CONFIG_SEND_BUFFER).size() == 1)
	t.eq(calls.filter(func(call): return call[0] == "setGlobalConfigValueInt32" and call[1] == SteamApp.CONFIG_SEND_RATE_MIN), [], "a slow line keeps Steam's own floor")
	_done()


# Steam drops what it won't take, where ENet would keep it, so a friend who missed a change is let go rather than left
# with a different world.
func test_a_refused_send_lets_them_go(t) -> void:
	var made := _pair()
	var net: Object = made[0]
	var host: Link = made[1]
	var friend: Link = made[2]
	host.host_steam(made[3])
	friend.join_steam(made[4], 765)
	_run(0.5)
	net.refusing = true
	host.send([2], "refused", {"why": "no"})
	net.refusing = false
	_run(0.5)
	t.eq(_heard[host].closed, [[2, false]], "the host lets them go")
	t.eq(_heard[friend].closed, [[Link.HOST, false]], "and they hear it")
	_done()


# Something only the latest of is fine to miss.
func test_a_refused_latest_only_send_is_fine(t) -> void:
	var made := _pair()
	var net: Object = made[0]
	var host: Link = made[1]
	var friend: Link = made[2]
	host.host_steam(made[3])
	friend.join_steam(made[4], 765)
	_run(0.5)
	var route: SteamRoute = host.routes()[0]
	var handle: int = route._conns.keys()[0]
	net.refusing = true
	route.send(handle, Messages.pack("places", {"places": PackedFloat32Array([1.0])}), true)
	net.refusing = false
	_run(0.3)
	t.eq(_heard[host].closed, [])
	_done()
