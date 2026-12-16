class_name RadioDial
extends RefCounted

# The radio's stations, in dial order, and its numbers. A station's key is what a radio build stores, so keys never
# change once a save has them. Kinds: "hls" (ABC, HLS with AAC in MPEG-TS), "aac" (ICY ADTS AAC), "mp3" (ICY MP3),
# "game" (the game's own music, not streamed).

const STATIONS := [
	{"key": "triplej", "name": "Triple J", "kind": "hls", "url": "https://streaming.abc-cdn.net.au/audio/hls/triplejqld.m3u8?source=web"},
	{"key": "doublej", "name": "Double J", "kind": "hls", "url": "https://streaming.abc-cdn.net.au/audio/hls/doublejnsw.m3u8?source=web"},
	{"key": "unearthed", "name": "Triple J Unearthed", "kind": "hls", "url": "https://streaming.abc-cdn.net.au/audio/hls/triplejunearthed.m3u8?source=web"},
	{"key": "classic", "name": "ABC Classic", "kind": "hls", "url": "https://streaming.abc-cdn.net.au/audio/hls/classicfmnsw.m3u8?source=web"},
	{"key": "classic2", "name": "ABC Classic 2", "kind": "hls", "url": "https://streaming.abc-cdn.net.au/audio/hls/classic2.m3u8?source=web"},
	{"key": "jazz", "name": "ABC Jazz", "kind": "hls", "url": "https://streaming.abc-cdn.net.au/audio/hls/abcjazz.m3u8?source=web"},
	{"key": "country", "name": "ABC Country", "kind": "hls", "url": "https://streaming.abc-cdn.net.au/audio/hls/abccountry.m3u8?source=web"},
	{"key": "sbschill", "name": "SBS Chill", "kind": "aac", "url": "http://sbs-ice.streamguys1.com/sbschill"},
	{"key": "popasia", "name": "SBS PopAsia", "kind": "aac", "url": "https://sbs-ice.streamguys1.com/sbs-popasia-sbs-web"},
	{"key": "sunshine", "name": "104.9 Sunshine FM", "kind": "mp3", "url": "https://playerservices.streamtheworld.com/api/livestream-redirect/4SFM.mp3"},
	{"key": "game", "name": "Game music", "kind": "game", "url": ""},
]
const KEYS := ["triplej", "doublej", "unearthed", "classic", "classic2", "jazz", "country", "sbschill", "popasia", "sunshine", "game"]
# What a radio with missing fields, or one just set down, is tuned to.
const FIRST := "triplej"
const VOLUME := 6
const MOST_VOLUME := 10
# Heard within this many tiles, and at its loudest within LOUDEST_WITHIN.
const HEARD_WITHIN := 12.0
const LOUDEST_WITHIN := 2.0
# Live streams one PC keeps at once (game music doesn't count).
const MOST_STREAMS := 2
# Seconds a stream keeps going after nothing in earshot wants it.
const LINGER := 10.0
# Seconds of sound kept ahead of the listener.
const AHEAD := 4.0
# Seconds between tries at a station that didn't answer.
const RETRY := 15.0
# A radio that's on turns the game's own music off once it's at least this loud where I am: within about 10 tiles at full
# volume, nearer when it's turned down.
const MUTES_FROM := 0.05
# Once it's off, the music only comes back below this, so walking along the edge of earshot doesn't keep fading it in and out.
const UNMUTES_BELOW := 0.02
# A station already streaming keeps its place unless another is louder by more than this (25%).
const KEEPS_BY := 1.25
# The Radio bus's fixed gain, so a radio at full volume up close peaks below the bell and the cash register.
const BUS_DB := 6.0


# The station's own entry ({key, name, kind, url}), or an empty one for a key that isn't on the dial.
static func station(key: String) -> Dictionary:
	for one: Dictionary in STATIONS:
		if one.key == key:
			return one
	return {}


# The name players see, or "" for a key that isn't on the dial.
static func name_of(key: String) -> String:
	var name: String = station(key).get("name", "")
	return name


# What a radio build plays: {is_on, station, volume}. Anything missing, of the wrong type or off the dial is the default, and a
# volume outside 0..MOST_VOLUME is brought back into it.
static func fields(build: Dictionary) -> Dictionary:
	var on: Variant = build.get("is_on")
	var key: Variant = build.get("station")
	var loud: Variant = build.get("volume")
	return {
		"is_on": on if on is bool else false,
		"station": key if key is String and key in KEYS else FIRST,
		"volume": clampi(loud, 0, MOST_VOLUME) if loud is int else VOLUME,
	}
