extends RefCounted

# A pretend router on every test, so nothing is ever opened on a real one.

const HOME := "203.0.113.5"


class Pretend:
	var address := HOME
	var home := "192.168.1.20"
	# {port outside: port on this PC}
	var opened := {}
	var taken := []
	var is_for_good_only := false
	var says_no := false
	var leases := []

	func query_external_address() -> String:
		return address

	func get_igd_our_addr() -> String:
		return home

	func add_port_mapping(outside: int, inside: int, _name: String, _kind: String, seconds: int) -> int:
		leases.append(seconds)
		if says_no:
			return UPNP.UPNP_RESULT_NOT_AUTHORIZED
		if outside in taken:
			return UPNP.UPNP_RESULT_CONFLICT_WITH_OTHER_MAPPING
		if is_for_good_only and seconds > 0:
			return UPNP.UPNP_RESULT_ACTION_FAILED
		opened[outside] = inside
		return UPNP.UPNP_RESULT_SUCCESS

	func delete_port_mapping(outside: int, _kind: String) -> int:
		opened.erase(outside)
		return UPNP.UPNP_RESULT_SUCCESS


func _with(gate: Object) -> Router:
	var out := Router.new()
	out.find = func(): return gate
	out.web = ""
	return out


func _settle(router: Router) -> void:
	router._process(0.0)
	while router._thread != null:
		OS.delay_msec(1)
		router._process(0.0)


func test_opens_for_friends_and_closes_after(t) -> void:
	var gate := Pretend.new()
	var router := _with(gate)
	_settle(router)
	t.eq([router.how, gate.leases], ["", []], "nothing's asked until someone hosts")
	router.want(24680)
	router._process(0.0)
	t.eq(router.how, Router.TRYING, "")
	_settle(router)
	t.eq([router.how, router.address, router.port, router.here], [Router.OPEN, HOME, 24680, "192.168.1.20"], "")
	t.eq([gate.opened, gate.leases], [{24680: 24680}, [Router.LEASE_SECONDS]], "")
	router.want(0)
	_settle(router)
	t.eq([router.how, gate.opened], ["", {}], "")
	router.free()


func test_closing_the_game_closes_the_port(t) -> void:
	var gate := Pretend.new()
	var router := _with(gate)
	router.want(24680)
	_settle(router)
	router._exit_tree()
	t.eq(gate.opened, {}, "")
	router.want(24681)
	router._process(0.0)
	router._exit_tree()
	t.eq(gate.opened, {}, "even while it was still asking")
	router.free()


func test_another_pc_here_has_the_port(t) -> void:
	var gate := Pretend.new()
	gate.taken = [24680, 24681]
	var router := _with(gate)
	router.want(24680)
	_settle(router)
	t.eq([router.how, router.port, gate.opened], [Router.OPEN, 24682, {24682: 24680}], "")
	gate.taken = []
	router._until_check = 0.0
	_settle(router)
	t.eq([router.port, gate.opened], [24682, {24682: 24680}], "friends already have that one")
	router.free()


func test_a_missed_search_changes_nothing(t) -> void:
	var gate := Pretend.new()
	var router := _with(gate)
	router.want(24680)
	_settle(router)
	router.find = func(): return null
	router._until_check = 0.0
	_settle(router)
	t.eq([router.how, router.address, gate.leases.size()], [Router.OPEN, HOME, 2], "it asked the same one")
	gate.says_no = true
	router._until_check = 0.0
	_settle(router)
	t.eq(router.how, Router.CLOSED, "")
	router._exit_tree()
	t.eq(gate.opened, {}, "but it's still closed in the end")
	router.free()


func test_a_router_that_will_not_open_it_twice(t) -> void:
	var gate := Pretend.new()
	var router := _with(gate)
	router.want(24680)
	_settle(router)
	gate.taken = [24680]
	router._until_check = 0.0
	_settle(router)
	t.eq([router.how, router.port, gate.opened], [Router.OPEN, 24680, {24680: 24680}], "")
	router.free()


# This PC slept for hours, or its address at home changed, and another PC took the port.
func test_a_port_that_is_not_ours_any_more(t) -> void:
	for change in ["slept", "moved"]:
		var gate := Pretend.new()
		var router := _with(gate)
		router.want(24680)
		_settle(router)
		gate.taken = [24680]
		gate.opened = {24680: 5}
		if change == "slept":
			router._until = Time.get_unix_time_from_system() - 1.0
		else:
			gate.home = "192.168.1.21"
		router._until_check = 0.0
		_settle(router)
		t.eq([router.how, router.port, gate.opened], [Router.OPEN, 24681, {24680: 5, 24681: 24680}], change)
		router._exit_tree()
		t.eq(gate.opened, {24680: 5}, "theirs is left alone")
		router.free()


func test_checking_soon(t) -> void:
	var gate := Pretend.new()
	var router := _with(gate)
	router.want(24680)
	_settle(router)
	gate.address = "198.51.100.9"
	router.check_soon()
	_settle(router)
	t.eq(router.address, HOME, "not straight after the last time")
	router._process(Router.SOONEST_SECONDS + 1.0)
	_settle(router)
	t.eq(router.address, "198.51.100.9", "")
	router.free()


func test_changing_port(t) -> void:
	var gate := Pretend.new()
	var router := _with(gate)
	router.want(24680)
	_settle(router)
	router.want(30000)
	_settle(router)
	t.eq([router.port, gate.opened], [30000, {30000: 30000}], "")
	router.free()


func test_routers_that_only_open_for_good(t) -> void:
	var gate := Pretend.new()
	gate.is_for_good_only = true
	var router := _with(gate)
	router.want(24680)
	_settle(router)
	t.eq([router.how, gate.leases], [Router.OPEN, [Router.LEASE_SECONDS, 0]], "")
	router.free()


func test_no_router_or_it_says_no(t) -> void:
	var router := _with(null)
	router.want(24680)
	_settle(router)
	t.eq([router.how, router.address, router.port], [Router.CLOSED, "", 24680], "")
	router._on_web_answer(HTTPRequest.RESULT_SUCCESS, 200, [], "198.51.100.7\n".to_ascii_buffer())
	t.eq([router.how, router.address], [Router.CLOSED, "198.51.100.7"], "still shown, for opening it by hand")
	router._on_web_answer(HTTPRequest.RESULT_SUCCESS, 200, [], "<html>Log in".to_ascii_buffer())
	t.eq(router.address, "198.51.100.7", "a hotel's login page isn't an address")
	var gate := Pretend.new()
	router.find = func(): return gate
	router._until_check = 0.0
	_settle(router)
	t.eq([router.how, router.address], [Router.OPEN, HOME], "they turned it on")
	router.free()
	var strict := Pretend.new()
	strict.says_no = true
	router = _with(strict)
	router.want(24680)
	_settle(router)
	t.eq([router.how, router.address], [Router.CLOSED, HOME], "")
	router.free()


func test_a_shared_address(t) -> void:
	for address in ["100.70.1.2", "192.168.0.2", "10.1.1.1", "172.20.0.3"]:
		var gate := Pretend.new()
		gate.address = address
		var router := _with(gate)
		router.want(24680)
		_settle(router)
		t.eq([router.how, router.address], [Router.SHARED, ""], address)
		router._on_web_answer(HTTPRequest.RESULT_SUCCESS, 200, [], HOME.to_ascii_buffer())
		t.eq([router.how, router.address], [Router.SHARED, HOME], "")
		router.free()


func test_addresses(t) -> void:
	for typed in ["203.0.113.5", " 203.0.113.5:24680 ", "203,0,113,5.", "\"203.0.113.5:24680\"", "Come and join, it's %s tonight." % "203.0.113.5:24680"]:
		t.eq(PcAddresses.tidy(typed), "203.0.113.5:24680", typed)
	t.eq(PcAddresses.tidy("Come and join, it's %s tonight." % "203.0.113.5:30000"), "203.0.113.5:30000", "")
	t.eq(PcAddresses.parts("203.0.113.5:30000"), {"address": "203.0.113.5", "port": 30000}, "")
	for typed in ["", "Sam", "203.0.113", "203.0.113.5:", "203.0.113.5:99999", "203.0.113.5:0", "203.0.113.5:1:2", "::1", "203.0.113.5 or 198.51.100.7"]:
		t.eq(PcAddresses.tidy(typed), "", typed)
	t.eq(["", " 30000 ", "80", "70000", "abc", "-5"].map(PcAddresses.port_from), [Session.PORT, 30000, 0, 0, 0, 0], "")


func test_what_is_remembered(t) -> void:
	var folder := "user://test_remembered/"
	DirAccess.make_dir_recursive_absolute(folder)
	var old := ConfigFile.new()
	old.set_value(Remembered.PART, "name", "Koda")
	old.save(folder + Remembered.FILE)
	Remembered.save(folder, "203.0.113.5:30000", "pies at dusk", "30001")
	var back := Remembered.read(folder)
	t.eq([back.look.name, back.address, back.password, back.port], ["Koda", "203.0.113.5:30000", "pies at dusk", "30001"], "")
	DirAccess.remove_absolute(folder + Remembered.FILE)
	t.eq(Remembered.read(folder).port, "", "")
	DirAccess.remove_absolute(folder)
