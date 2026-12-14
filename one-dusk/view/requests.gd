class_name Requests
extends RefCounted

# Everything I ask the host for, and whose answer is whose. Session's answers come back in the order they were
# asked, but don't say what they're about. So everything on this PC has to ask through here.

signal refused(why: String)

var _send: Callable
var _waiting: Array[Dictionary] = []


# send is Session.ask.
func _init(send: Callable) -> void:
	_send = send


# then(ok, why) is called with the answer. A refusal is shown either way.
func ask(action: String, args := {}, then := Callable()) -> void:
	var request := {"action": action, "args": args}
	# Session would answer this at once, ahead of the answers still on their way.
	if not Messages.fits("request", request):
		_settle({"then": then}, false, World.NONSENSE)
		return
	_waiting.append({"request": request, "then": then})
	_send.call(action, args)


# Connect this to Session.answered.
func hear(ok: bool, why: String) -> void:
	_settle({} if _waiting.is_empty() else _waiting.pop_front(), ok, why)


func is_waiting(action: String, args: Dictionary) -> bool:
	return _waiting.any(func(one): return one.request == {"action": action, "args": args})


# The connection those were asked over is gone, and their answers with it.
func forget() -> void:
	_waiting.clear()


func _settle(asked: Dictionary, ok: bool, why: String) -> void:
	if not ok:
		refused.emit(why)
	var then: Callable = asked.get("then", Callable())
	if then.is_valid():
		then.call(ok, why)
