class_name Hls
extends RefCounted

# Reads HLS playlists: which stream to take from a master list, and the pieces of a media list.

const GOOD_CODEC := "mp4a.40.2"


# The URL of the variant that is AAC-LC, else the first one. Empty if the list names none.
static func pick_variant(master: String, base_url: String) -> String:
	var lines := master.split("\n")
	var first := ""
	for i in lines.size():
		var line := lines[i].strip_edges()
		if not line.begins_with("#EXT-X-STREAM-INF"):
			continue
		var url := _next_url(lines, i + 1)
		if url == "":
			continue
		if first == "":
			first = url
		if GOOD_CODEC in line:
			return absolute(url, base_url)
	return absolute(first, base_url) if first != "" else ""


# {sequence, pieces (absolute URLs), target (seconds)} of a media playlist.
static func parse_media(text: String, base_url: String) -> Dictionary:
	var sequence := 0
	var target := 0.0
	var pieces: Array[String] = []
	for raw in text.split("\n"):
		var line := raw.strip_edges()
		if line.begins_with("#EXT-X-MEDIA-SEQUENCE:"):
			sequence = line.get_slice(":", 1).to_int()
		elif line.begins_with("#EXT-X-TARGETDURATION:"):
			target = line.get_slice(":", 1).to_float()
		elif line != "" and not line.begins_with("#"):
			pieces.append(absolute(line, base_url))
	return {"sequence": sequence, "pieces": pieces, "target": target}


# A URL from a playlist made absolute against the playlist's own address.
static func absolute(url: String, base_url: String) -> String:
	if url.begins_with("http://") or url.begins_with("https://"):
		return url
	var scheme_end := base_url.find("://") + 3
	if url.begins_with("//"):
		# Another host, the same scheme: "https:" and then the URL.
		return base_url.substr(0, scheme_end - 2) + url
	# The address without its query, so a slash in the query isn't taken for a folder.
	var plain := base_url.get_slice("?", 0).get_slice("#", 0)
	var path_start := plain.find("/", scheme_end)
	var origin := plain if path_start < 0 else plain.substr(0, path_start)
	if url.begins_with("/"):
		return origin + url
	# A bare host has the root as its folder.
	if path_start < 0:
		return origin + "/" + url
	return plain.substr(0, plain.rfind("/") + 1) + url


static func _next_url(lines: PackedStringArray, from: int) -> String:
	for i in range(from, lines.size()):
		var line := lines[i].strip_edges()
		if line != "" and not line.begins_with("#"):
			return line
	return ""
