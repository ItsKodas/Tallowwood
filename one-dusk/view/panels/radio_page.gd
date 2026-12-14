class_name RadioPage
extends RefCounted

# What the radio said. Only whoever answered it hears this.


static func page(_view: Dictionary, _me: String, news: String) -> Dictionary:
	return {"title": "The radio", "lines": Array(news.split("\n")) + ["Only you heard that. Tell the others."], "rows": [], "speech": true}
