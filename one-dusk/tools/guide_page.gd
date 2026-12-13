extends SceneTree

# Turns HOW-TO-JOIN.md into a page that opens in any browser:
#   godot_console --headless --path one-dusk -s tools/guide_page.gd -- where/to/write.html
# Knows only what the guide uses: headings, paragraphs, lists, tables, messages to copy, bold, code and links.

const GUIDE := "res://HOW-TO-JOIN.md"
const PAGE := """<!DOCTYPE html>
<html lang="en-AU">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>One Dusk: how to join</title>
<style>
body { font: 18px/1.6 "Segoe UI", sans-serif; color: #2a2438; background: #fdf8f0; max-width: 44rem; margin: 2rem auto; padding: 0 1.25rem; }
h1, h2 { line-height: 1.25; }
h2 { margin-top: 2.5rem; padding-top: 1rem; border-top: 3px solid #f2a541; }
li { margin: .5rem 0; }
blockquote { margin: 1rem 0; padding: .25rem 1.25rem; background: #fff; border: 1px solid #d9cbb8; border-radius: 8px; }
code { background: #f1e4d0; padding: .1rem .35rem; border-radius: 4px; }
table { border-collapse: collapse; width: 100%; }
th, td { text-align: left; vertical-align: top; padding: .6rem; border-bottom: 1px solid #d9cbb8; }
a { color: #8a4b00; }
</style>
</head>
<body>
%s
</body>
</html>
"""


func _initialize() -> void:
	var where := OS.get_cmdline_user_args()
	var guide := FileAccess.get_file_as_string(GUIDE)
	if where.size() != 1 or guide == "":
		printerr("Say where to write the page, and check that %s is there." % GUIDE)
		quit(1)
		return
	var file := FileAccess.open(where[0], FileAccess.WRITE)
	if file == null or not file.store_string(to_html(guide)):
		printerr("Couldn't write %s" % where[0])
		quit(1)
		return
	file.close()
	quit(0)


static func to_html(markdown: String) -> String:
	return PAGE.replace("%s", _blocks(markdown.replace("\r", "")))


static func _blocks(markdown: String) -> String:
	var out: Array[String] = []
	for block in markdown.split("\n\n", false):
		out.append(_block(block.strip_edges().split("\n", false)))
	return "\n".join(out)


static func _block(lines: PackedStringArray) -> String:
	if lines.is_empty():
		return ""
	if lines[0].begins_with("## "):
		return "<h2>%s</h2>" % _inline(lines[0].trim_prefix("## "))
	if lines[0].begins_with("# "):
		return "<h1>%s</h1>" % _inline(lines[0].trim_prefix("# "))
	if lines[0].begins_with("|"):
		return _table(lines)
	if lines[0].begins_with(">"):
		return "<blockquote>\n%s\n</blockquote>" % _blocks(_swap("\n".join(lines), "(?m)^> ?", ""))
	if lines[0].begins_with("- "):
		return _list("ul", lines, "^- ")
	if lines[0].begins_with("1. "):
		return _list("ol", lines, "^\\d+\\. ")
	return "<p>%s</p>" % _inline(" ".join(lines))


static func _list(kind: String, lines: PackedStringArray, mark: String) -> String:
	var items := Array(lines).map(func(line): return "<li>%s</li>" % _inline(_swap(line, mark, "")))
	return "<%s>\n%s\n</%s>" % [kind, "\n".join(items), kind]


static func _table(lines: PackedStringArray) -> String:
	var rows: Array[String] = []
	for i in lines.size():
		if i == 1:
			continue
		var cell := "<th>%s</th>" if i == 0 else "<td>%s</td>"
		var cells := Array(lines[i].trim_prefix("|").trim_suffix("|").split("|"))
		rows.append("<tr>%s</tr>" % "".join(cells.map(func(text): return cell % _inline(text.strip_edges()))))
	return "<table>\n%s\n</table>" % "\n".join(rows)


static func _inline(text: String) -> String:
	var safe := text.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
	safe = _swap(safe, "\\*\\*(.+?)\\*\\*", "<strong>$1</strong>")
	safe = _swap(safe, "`(.+?)`", "<code>$1</code>")
	return _swap(safe, "\\[(.+?)\\]\\((.+?)\\)", "<a href=\"$2\">$1</a>")


static func _swap(text: String, pattern: String, with: String) -> String:
	return RegEx.create_from_string(pattern).sub(text, with, true)
