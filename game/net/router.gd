class_name Router
extends Node

# Asks this home's router to let friends in, which is called UPnP, and finds the address they type. Some routers can't or
# won't, so how says how it went. Asking takes seconds, so it's done on a thread.

signal changed

# Still asking for the first time.
const TRYING := "trying"
const OPEN := "open"
# No router answered, or it said no. Someone may still have opened the port on its settings page, which can't be told from here.
const CLOSED := "closed"
# The router has no address of its own on the internet, so opening it isn't enough.
const SHARED := "shared"
# I turned Open it on my router off. The game doesn't touch the router, and says which port to open.
const BY_HAND := "by_hand"

# Plain text with this home's address, for when the router doesn't know it. Nothing is sent but the question.
const ASK_WEB := "https://api.ipify.org"
const WEB_SECONDS := 8.0
# If the game ever stops without saying so, the router closes the port by itself after this long.
const LEASE_SECONDS := 7200
# Routers get restarted, and addresses change.
const CHECK_SECONDS := 600.0
const TRY_AGAIN_SECONDS := 30.0
# However often check_soon() is called.
const SOONEST_SECONDS := 10.0
# Another PC here may be hosting too, so the next few ports are tried as well.
const MOST_PORTS := 8
const MOST_WAYS_OUT := 3
const IS_TAKEN := [UPNP.UPNP_RESULT_CONFLICT_WITH_OTHER_MAPPING, UPNP.UPNP_RESULT_CONFLICT_WITH_OTHER_MECHANISM]

var how := ""
# "" until it's known.
var address := ""
# What friends type after the address. Nearly always the one I asked for.
var port := 0
# This PC's address at home, or "" if the router didn't say.
var here := ""
# Finds the router's UPNPDevice, or null. Tests have their own.
var find := _find
var web := ASK_WEB
# False when I'd rather open the port on the router myself. Read when hosting starts, so it can't change under a game.
var asks_router := true

var _wanted := 0
# The port on this PC that _thread or the last answer is about.
var _asked := 0
# The router and the port it has open now, if any.
var _gate: Object = null
var _held := 0
# When _held runs out, or INF if it never does.
var _until := 0.0
var _thread: Thread = null
var _until_check := 0.0
var _since_check := 0.0
# The thread stops as soon as it can once this is set.
var _is_over := false
var _request: HTTPRequest = null
var _from_web := ""
var _until_web := 0.0


func _init() -> void:
	# Godot complains if the first of a kind is made on a thread.
	UPNP.new()
	UPNPDevice.new()


# Called as often as you like. The port on this PC friends should reach, or 0 for none any more.
func want(local_port: int) -> void:
	_wanted = local_port


# When it looks like something's changed, such as someone dropping out.
func check_soon() -> void:
	_until_check = minf(_until_check, SOONEST_SECONDS - _since_check)


# Whether leaving now may take a moment.
func is_busy() -> bool:
	return _thread != null or _held != 0


func _process(delta: float) -> void:
	_until_check -= delta
	_since_check += delta
	_until_web -= delta
	if _thread != null:
		if not _thread.is_alive():
			_take(_thread.wait_to_finish())
	elif _wanted != _asked or (_wanted != 0 and _until_check <= 0.0):
		_ask()


func _exit_tree() -> void:
	_is_over = true
	if _thread != null:
		_take(_thread.wait_to_finish())
	if _held != 0:
		_gate.delete_port_mapping(_held, "UDP")
		_held = 0


func _ask() -> void:
	if not asks_router:
		if _held == 0:
			_by_hand()
			return
		# A port from the last host is still open. It's only closed here, and nothing new is opened.
		var left := {"gate": _gate, "held": _held, "until": _until, "here": here, "is_same": false}
		_asked = 0
		_thread = Thread.new()
		_thread.start(_work.bind(0, left, find))
		return
	if _wanted != _asked:
		_say(TRYING if _wanted != 0 else "", "", _wanted)
	var old := {"gate": _gate, "held": _held, "until": _until, "here": here, "is_same": _wanted == _asked}
	_asked = _wanted
	_thread = Thread.new()
	_thread.start(_work.bind(_asked, old, find))


# Only the web is asked, for the address. The router is left alone.
func _by_hand() -> void:
	_asked = _wanted
	_since_check = 0.0
	# Sooner while the web hasn't said the address yet, since a failed try isn't asked again by anything else.
	_until_check = CHECK_SECONDS if _from_web != "" else TRY_AGAIN_SECONDS
	if _wanted == 0:
		_say("", "", 0)
		return
	_ask_web()
	_say(BY_HAND, _from_web, _wanted)


func _take(answer: Dictionary) -> void:
	_thread = null
	_gate = answer.gate
	_held = answer.held
	_until = answer.until
	if answer.here != "":
		here = answer.here
	if _asked == 0 or _asked != _wanted:
		return
	_since_check = 0.0
	# Sooner if it runs out sooner, for routers that won't make it last longer until it has.
	_until_check = clampf(_until - Time.get_unix_time_from_system() + 1.0, 1.0, CHECK_SECONDS) if answer.is_open else TRY_AGAIN_SECONDS
	var is_mine := is_public(answer.address)
	if not is_mine:
		_ask_web()
	var result := CLOSED if not answer.is_open else SHARED if answer.address != "" and not is_mine else OPEN
	_say(result, answer.address if is_mine else _from_web, _held if _held != 0 else _asked)


func _say(new_how: String, new_address: String, new_port: int) -> void:
	if [how, address, port] != [new_how, new_address, new_port]:
		how = new_how
		address = new_address
		port = new_port
		changed.emit()


# On the thread. Nothing here touches anything of the game's. held is kept even when the router's gone quiet, so it still
# gets closed in the end.
func _work(local_port: int, old: Dictionary, finder: Callable) -> Dictionary:
	var out := {"gate": null, "held": 0, "until": 0.0, "is_open": false, "address": "", "here": ""}
	if old.held != 0 and not old.is_same:
		old.gate.delete_port_mapping(old.held, "UDP")
	if local_port == 0:
		return out
	if old.is_same:
		out.gate = old.gate
		out.held = old.held
		out.until = old.until
	# One missed search doesn't mean it's gone.
	var found: Object = finder.call()
	if found != null:
		out.gate = found
	if out.gate == null or _is_over:
		return out
	out.address = out.gate.query_external_address()
	out.here = out.gate.get_igd_our_addr()
	# Asking for the one it already has only makes it last longer.
	var from: int = old.held if old.is_same and old.held != 0 else local_port
	for outside in range(from, mini(from + MOST_PORTS, 65536)):
		var asked_at := Time.get_unix_time_from_system()
		var opened := _open(out.gate, outside, local_port)
		var answer: int = opened.answer
		if answer == UPNP.UPNP_RESULT_SUCCESS:
			out.merge({"held": outside, "until": asked_at + opened.seconds, "is_open": true}, true)
		elif answer in IS_TAKEN and outside == out.held:
			# Some routers won't open one again that's already open, even for us. But if this PC slept for hours or has a
			# new address, someone else may have it now, and it isn't ours to close.
			if asked_at < out.until and (old.here == "" or out.here == old.here):
				out.is_open = true
			else:
				out.held = 0
		if out.is_open or _is_over or not answer in IS_TAKEN:
			break
	return out


# Some routers only open a port for good, and don't always say that's why they refused.
# {answer, seconds}
static func _open(gate: Object, outside: int, local_port: int) -> Dictionary:
	var answer: int = gate.add_port_mapping(outside, local_port, Brand.NAME, "UDP", LEASE_SECONDS)
	if answer in [UPNP.UPNP_RESULT_SUCCESS, UPNP.UPNP_RESULT_NOT_AUTHORIZED] + IS_TAKEN:
		return {"answer": answer, "seconds": LEASE_SECONDS}
	return {"answer": gate.add_port_mapping(outside, local_port, Brand.NAME, "UDP", 0), "seconds": INF}


# Windows asks on one network only, which can be the wrong one if this PC is on several.
func _find() -> Object:
	for way_out in [""] + PcAddresses.at_home().slice(0, MOST_WAYS_OUT):
		if _is_over:
			return null
		var looking := UPNP.new()
		looking.discover_multicast_if = way_out
		looking.discover()
		var gate := looking.get_gateway()
		if gate != null and gate.is_valid_gateway():
			return gate
	return null


# Whether anyone on the internet could have an address like this, rather than only a home or a provider's own network.
static func is_public(ip: String) -> bool:
	if not PcAddresses.is_ipv4(ip):
		return false
	var first := ip.get_slice(".", 0).to_int()
	var second := ip.get_slice(".", 1).to_int()
	return not (first in [0, 10, 127] or first >= 224 or (first == 100 and second >= 64 and second <= 127) or (first == 169 and second == 254)
		or (first == 172 and second >= 16 and second <= 31) or (first == 192 and second == 168))


func _ask_web() -> void:
	if web == "" or _until_web > 0.0 or not is_inside_tree():
		return
	if _request == null:
		_request = HTTPRequest.new()
		_request.timeout = WEB_SECONDS
		_request.body_size_limit = 100
		_request.request_completed.connect(_on_web_answer)
		add_child(_request)
	if _request.request(web) == OK:
		_until_web = CHECK_SECONDS


func _on_web_answer(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var told := body.get_string_from_ascii().strip_edges()
	if result == HTTPRequest.RESULT_SUCCESS and code == 200 and is_public(told):
		_from_web = told
		if how in [CLOSED, SHARED, BY_HAND] or (how == OPEN and address == ""):
			_say(how, told, port)
	else:
		_until_web = TRY_AGAIN_SECONDS
