class_name StripItems
extends RefCounted

# Turns a station's page into icons to choose from. A page is:
#   {title, lines: [words], rows: [{key, name, detail, icon, buttons: [{text, icon, do}]}], detail, back}
#   key and title are needed. back is a deed for going back to the page before.
# A row becomes one icon: its first button is E, and its second is R. Any more get icons of their own.
# An icon is {key, icon, name, detail, main, second}, where main and second are {text, icon, do}, or {} for none.

const BACK := "back"


# [] if there's nothing to press, and then words() has all of it.
static func from(page: Dictionary, view: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row in page.rows:
		var buttons: Array = row.get("buttons", []).map(func(button): return {"text": button.text, "icon": Icons.for_button(button), "do": button.do})
		var name: String = row.get("name", "")
		var detail: String = row.get("detail", "")
		if name == "" and not buttons.is_empty():
			name = buttons[0].text
		elif not buttons.is_empty() and name.contains(", "):
			detail = (_sentence(name.substr(name.find(", ") + 2)) + " " + detail).strip_edges()
			name = name.get_slice(", ", 0)
		out.append(_item(row.key, Icons.for_row(row, view), name, detail, buttons))
		for i in range(2, buttons.size()):
			out.append(_item("%s/%d" % [row.key, i], buttons[i].icon, buttons[i].text, _sentence(row.name), [buttons[i]]))
	if page.has("back"):
		out.append(_item(BACK, "put_back", "Back", "", [{"text": "Back", "icon": "put_back", "do": page.back}]))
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


static func _item(key: String, icon: String, name: String, detail: String, buttons: Array) -> Dictionary:
	return {
		"key": key, "icon": icon, "name": name, "detail": detail,
		"main": {} if buttons.is_empty() else buttons[0], "second": {} if buttons.size() < 2 else buttons[1],
	}


static func _join(parts: Array) -> String:
	return "\n".join(parts.map(func(part): return part.strip_edges()).filter(func(part): return part != ""))


static func _sentence(words: String) -> String:
	return words if words == "" or words.right(1) in [".", "?", "!"] else FoodWords.sentence(words)
