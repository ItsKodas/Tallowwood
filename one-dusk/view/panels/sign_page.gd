class_name SignPage
extends RefCounted

# What the Sign by the road says tonight. Only in the pause, before the day starts.

const BRINGS := "A couple more people after %s. Only lights up if tonight's board can do it, and they won't pay for the wrong thing."


static func page(view: Dictionary, _me: String) -> Dictionary:
	if not Allowed.now("set_sign", view):
		return {}
	var rows := Yard.SIGN_LINES.keys().map(func(line): return _row(line, line, line, BRINGS % ForecastWords.AFTER[Yard.SIGN_LINES[line]], view))
	rows.append(_row("blank", "Nothing", "", "Nobody extra.", view))
	return {"title": "The Sign", "lines": ForecastWords.lines(view), "rows": rows}


static func _row(key: String, name: String, line: String, detail: String, view: Dictionary) -> Dictionary:
	if view.yard.sign.line == line:
		return {"key": key, "name": name, "detail": "That's what it says now.", "is_on": true, "buttons": []}
	var button := {"text": "Put up", "icon": "sign_" + Yard.SIGN_LINES[line]} if line != "" else {"text": "Wipe it", "icon": "wipe"}
	button.do = {"ask": "set_sign", "args": {"line": line}}
	return {"key": key, "name": name, "detail": detail, "buttons": [button]}
