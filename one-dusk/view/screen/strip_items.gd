class_name StripItems
extends RefCounted

# Turns a station's page into icons to choose from. A page is:
#   {title, lines: [words], rows: [{key, name, detail, icon, buttons: [{text, icon, do}]}], detail}
#   Only key and title are needed.
# A row becomes one icon: its first button is E, and its second is R. Any more get icons of their own. A row can also have:
#   label     what to write under the icons, if it isn't the name
#   group     rows with the same one sit together, apart from the rest
#   makes     true if it's something to make, and not the thing itself
#   is_on     true if it's what's chosen now, such as a dish on the board
#   at_once   true if its detail can't wait, such as what someone has asked for
# And a page:
#   start     the group to start in
#   more      {group: how many didn't fit}
#   speech    true if someone's saying it
# An icon is {key, icon, name, detail, main, second, group, makes, is_on, at_once}, where main and second are
# {text, icon, do}, or {} for none.


# [] if there's nothing to press, and then words() has all of it.
static func from(page: Dictionary, view: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row in page.rows:
		var buttons: Array = row.get("buttons", []).map(func(button): return {"text": button.text, "icon": Icons.for_button(button), "do": button.do})
		var name: String = row.get("name", "")
		var detail: String = row.get("detail", "")
		if name == "" and not buttons.is_empty():
			name = buttons[0].text
		if row.has("label"):
			name = row.label
		elif not buttons.is_empty() and name.contains(", "):
			detail = (_sentence(name.substr(name.find(", ") + 2)) + " " + detail).strip_edges()
			name = name.get_slice(", ", 0)
		out.append(_item(row, row.key, Icons.for_row(row, view), name, detail, buttons))
		for i in range(2, buttons.size()):
			out.append(_item(row, "%s/%d" % [row.key, i], buttons[i].icon, buttons[i].text, _sentence(row.name), [buttons[i]]))
	return out if out.any(func(one): return not one.main.is_empty()) else ([] as Array[Dictionary])


# Everything on a page that has nothing to press.
static func words(page: Dictionary) -> String:
	var out: Array = page.get("lines", []).duplicate()
	out.append_array(page.rows.map(func(row): return "%s %s" % [_sentence(row.get("name", "")), row.get("detail", "")]))
	out.append(page.get("detail", ""))
	return _join(out)


# For whoever rests on one of them.
static func explain(page: Dictionary, item: Dictionary) -> String:
	return _join([" ".join(page.get("lines", [])), item.detail, page.get("detail", "")])


static func _item(row: Dictionary, key: String, icon: String, name: String, detail: String, buttons: Array) -> Dictionary:
	return {
		"key": key, "icon": icon, "name": name, "detail": detail,
		"main": {} if buttons.is_empty() else buttons[0], "second": {} if buttons.size() < 2 else buttons[1],
		"group": row.get("group", ""), "makes": row.get("makes", false), "is_on": row.get("is_on", false), "at_once": row.get("at_once", false),
	}


static func _join(parts: Array) -> String:
	return "\n".join(parts.map(func(part): return part.strip_edges()).filter(func(part): return part != ""))


static func _sentence(words: String) -> String:
	return words if words == "" or words.right(1) in [".", "?", "!"] else FoodWords.sentence(words)
