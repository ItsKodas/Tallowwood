class_name Main
extends Control

# The game's scene. It passes on what Session says to the land and the people, and what's pressed to my hands.

# Starts a game from the command line, for testing. Friends' copies don't have it.
# What F says at the road sign: it opens Y on the Sign tab. And at a menu board, which opens it on its till's card.
const SIGN_HINT := "Pick what it promotes"
const BOARD_HINT := "Click to choose its meal"
# How long the shaders' clock runs before it starts over, as TIME does.
const LAND_CLOCK_ROUND := 3600.0
# At a till that takes orders, and to a waiting customer. "the" fits every dish's name, so there's no a or an to get wrong.
const TAKE_ORDER := "Take the order"
const OUT_HERE := "Out of that."
const SAY_OUT := "Say we're out of it"
const HAND_OVER := "Hand over the %s"
const WAITING_FOR := "Waiting for the %s"
# F reaches a waiting customer this many tiles off, this far either side of the way I face.
const CUSTOMER_REACH := 1.3
const CUSTOMER_CONE := PI / 3.0

# A lit flashlight's pool: how far ahead of the one holding it, how far it reaches, and its whiter light than a lamp's. The glow
# round them reaches less.
const FLASHLIGHT_AHEAD := 2.8
const FLASHLIGHT_REACH := 3.0
const FLASHLIGHT_GLOW := 1.8
const FLASHLIGHT_COLOR := Color(7.0, 6.4, 5.0)
# Down the mine it's a beam instead, from their middle: how far it reaches, and how far either side of the way they face, in radians.
const BEAM_REACH := 5.5
const BEAM_COLOR := Color(14.0, 13.2, 10.6)
const BEAM_WIDE := deg_to_rad(25.0)
const BEAM_HIGH := 0.9
# To black when I'm hit, and back again.
const OUT_SECONDS := Vector2(0.22, 2.2)
# Whoever's come to find me, as Overlay knows them.
const FINDER := "finder:"
const SECOND_CLICK_MSEC := 350
# How long a furnace's hint is kept before it's worked out again.
const FURNACE_WORDS_MSEC := 300
# Holding F this long at storage puts things in. Letting go sooner opens it, or closes it if it's open.
const HOLD_F_SECONDS := 0.5
# Moving further than this calls off carrying on to storage nearby, which is all measured from where I stood.
const F_HOLD_MOVES := 0.3
# How much my own light dims as the dark of the mine gets to me, from one to the other and back this often, in seconds. It's all there by the time I stumble.
const DIMS := Vector2(0.2, 0.3)
const DIMS_EVERY := 4.0
const DIMS_BY := 3.5
const TOO_DARK := "Too dark? Turn on Brighter underground in Settings, Game."
const TRY_OUT := "res://tools/try_out.gd"
const EYE_HEIGHT := 0.7
# Any smaller and the character screen doesn't fit.
const SMALLEST_WINDOW := Vector2i(740, 620)
const DAWN_SECONDS := 1.6
# How long the camera takes to glide a quarter turn round.
const TURN_SECONDS := 0.4
# How long the camera takes to tip down to the top-down view, or back.
const TIP_SECONDS := 0.5
const DARK := Color("17131f")
# Once a bigger tank can be bought.
const PUT_IN := "%s put %d point%s into %s"
const TOOK_OUT := "%s took %d point%s back out of %s"
const BIGGER_TANK := "Click your water tank with no can in hand to make it bigger"
# How bright the lamps' pools are before the night closes in, at dusk or in a storm by day, so they stay small spots.
const DUSK_SHARE := 0.25
# How much of the sky's light the night took is given back under a roof at the stop, so a room's dim until there's a lamp in it.
# In town it's all given back, as nobody there can put one up.
const ROOM_AT_NIGHT := 0.45

# How long each chop of the knife takes at the prep table.
const KNIFE_PACE := 0.45
const METAL_PACE := 0.8
# The town's shopfronts face +y, so in town the camera's half a turn round from where I keep it at the stop, and the
# street's seen from the front. Turning it there turns the stop's view too, as if it were one camera.
const TOWN_TURN := 4
# Out of the cab, how quickly my eye glides from where the cab stopped back to me.
const RIDE_EYE_GLIDES := 10.0
# What changes at the stop and only draws it. While I'm away they wait: it's all drawn again on the way home.
const STOP_DRAWN := ["wild", "soil", "garden", "no_parking", "in_space", "build", "string", "piece", "plans", "wanted", "roof", "unroof", "rain", "hit", "tap", "says", "chat_line"]
# What changes how the stop looks from above, so the phone's maps take their picture of it again. Soil says so itself as it's
# drawn, as the rain and a new day change it too. See _keep_stop_picture.
const IN_PICTURE := ["wild", "soil", "garden", "no_parking", "build", "string", "piece", "plans", "wanted", "roof", "unroof", "rain", "stop_lines", "move_plan"]
# Seconds that are enough for anything that glides or fades to be done.
const AT_ONCE := 100.0
# How long what Wal says on the way stays up: about as long as the ride.
const WAL_FOR := 9.0
const LIGHT_HINT := "Click to turn the flashlight %s"
const NEEDS_LIGHT := "It's pitch black in there. Make a flashlight at a workbench, or bring lanterns"
const LIGHT_IN_BAG := "Drag your flashlight into the Off hand box to light it"
const BIN_HINT := "Right click: throw out what you're holding"
# What only works at the stop, refused in town with Homestead.AWAY.
const STOP_KEYS := ["build_mode", "craft", "private_seat"]
# Where I could have a drink from, looked for this often, in seconds.
const DRINK_LOOKS_EVERY := 0.25
var _until_drink_look := 0.0
var _drinks_at := 0
var _fills_at := 0
const FILL_BOTTLE := "Fill your water bottle"
const DRINK_AND_FILL := "Have a drink and fill your water bottle"
# Out of my bottle, with how many are left in it.
const SIPS := "%s, %d left"
# In the cab, all that works. The rest says Homestead.IN_THE_CAB, if it would have done something.
const CAB_KEYS := ["phone", "phone_back", "backpack", "business", "turn_left", "turn_right", "zoom_in", "zoom_out"]
const CAB_REFUSES := ["use_facing", "eat", "build_mode", "map", "craft", "sleep", "expressions", "turn", "off_hand", "private_seat", "place_freely"]
var screen := PixelScreen.new()
# Seconds, for the shaders and steam. See _hold_still. It goes on from one game's screen to the next, as TIME did.
static var land_clock := 0.0
var folks := Folks.new()
var hands: Hands
var hud := Hud.new()
# Stacks being dragged between my hotbar, backpack and open storage.
var drag := SlotDrag.new()
var hold_ring := HoldRing.new()
# The storage F's being held at: {id, held, in_panel}, or nothing.
var f_hold := {}
# A drop the host has said yes to, and its change hasn't come yet.
# Drops and Shift or Ctrl + clicks asked of the host and not answered yet. Answers come in the order asked, so the last one is the drop on screen.
var _drop_asks := 0
# On what a drag asks of storage, as clicks ask the same.
const DRAG_TAG := "drag"
# Tills I've put up that nobody's said what to sell at yet, as {id: seconds it's been finished in no zone}. See _ask_new_tills.
var _new_tills := {}
# The same for stockpiles, by {id: true}, in the order they went up. See _ask_new_piles.
var _new_piles := {}
# Where I last was, and for how many seconds. It asks about them once I've stood still this long, never while I'm walking.
const STANDS_FOR := 1.0
var _stood_at := Vector2.ZERO
var _stood_for := 0.0
# How long a new till has to be in a zone. The host makes one round it a moment after it's finished.
const ZONE_WITHIN := 5.0
# How long after a click in build mode it waits, so it never opens under the mouse half way down a row of counters.
const CLICKS_OVER := 1.5
var _since_click := INF
# The picture behind the title screen, and the one behind the opening. null until they're first needed.
var title: TitleView = null
var stage: Stage = null
var around: Around
var loading := Loading.new()
var ui := UiSize.new()
# The Esc menu's All volume, and the window's Full screen: made in _ready.
var all_volume: AllVolume
var full_screen: FullScreen
# The build menu, some storage or the sign, if one's open.
var talk: Talk
# Who I'm choosing a counter or prep table for, from the staff screen.
var _picking_post := ""
var _wheel: MoodWheel
# Goods on the ground have come or gone. See _keep_goods_clear.
var _goods_are_old := false
var _signs_are_old := false
# How big a unit was on the screen as the signs were painted, each way round.
var _signs_seen_by := []
# And a frame ago, so they wait till the camera's stopped.
var _sign_view := []
# How many tiles were dug when I last looked at the foot of the walls.
var _soil_tiles := -1
# A planned move's walls, floors and roofs, drawn again once the frame after rather than once a piece.
var _walls_are_old := false
var _sounds := Sounds.new()
var _land_sounds: LandSounds
# The steady cook clock the ovens were last looked at, or -1 before the first look. See _hear_ovens.
var _ovens_at := -1.0
# What a furnace's hint says, kept a moment, as working it out looks through all the storage in reach: {id, until, words}.
var _furnace_words := {}
# The radios I hear, and how loud I like them.
var _radios: Radios
# The slot I'm on.
var _in_hands := []
var _cursors := Cursors.new()
var _tiredness := Tiredness.new()
var panel: ChunkyPanel = null
# The whole of wherever I am from above. Hidden until M.
var map := BigMap.new()
var build_mode: BuildMode
# My character working through my jobs.
var worker: Builder
var tray: BuildTray
# My character's jobs, top right.
var job_sheet := JobSheet.new()
# What waiting customers ordered, bottom left. Looked at again only when the orders change, or whether it shows.
var orders_list := OrdersList.new()
var people_list := PeopleList.new()
var _orders_are_old := true
var _orders_shown := false
# What those in line are after, as the Orders list last had it (What's wanted), and what else my perks tell me.
var _in_line := {}
var _nudges := Nudges.new()
# Something's changed, so the tray's counts are looked at again, once, next frame.
var _tray_is_old := false
# Off in tests, so nothing starts by itself.
var reads_command_line := true
# Off in tests, so they never open anything on a real router.
var uses_router := true
# Only the real game tells Discord what you're doing. Copies run from the editor or for tests and try-outs would
# otherwise show up as you playing, alongside or instead of the game you're really in.
var uses_discord := OS.has_feature("template")
var discord: Discord = null
# The same goes for Steam. SteamApp also checks it itself.
var uses_steam := OS.has_feature("template")
# null unless Steam started.
var steam: SteamApp = null
# Where the camera's turn is kept. Tests point it somewhere else.
var settings_path := ViewSettings.SETTINGS_FILE

var _wild := WildLand.new()
var _breeze := Breeze.new()
var _turf := Turf.new()
var _builds := Builds.new()
var _strings := StringsLook.new()
var _houses := Houses.new()
var _wishes := Wishes.new()
# Everyone's planned moves.
var _move_looks := MoveLooks.new()
var _pipes_look := PipesLook.new()
# How dark it's gone since I was hit by a car, from 0 to 1.
var _out := 0.0
# Whether it's the dark of the mine I'm out from, and the way to each friend who is: see steps_round.
var _is_out_in_dark := false
var _steps_round := {}
var _fields := Fields.new()
var _highway := Highway.new()
var _no_parking := NoParkingLook.new()
var _hiding: Hiding
var _sky := SkyLight.new()
# The stop from above, for the phone's maps to draw on.
var _stop_picture: StopPicture
var _land := Land.new()
# The day the land was last coloured for and the first day it has seasons, how it looks then (see SeasonLook), and its morning mist.
var _season_of := Vector3i.ZERO
var _season := SeasonLook.TODAY
var _mist := Mist.new()
# Tallowwood, drawn while I'm in town instead of the stop. Its shops are Houses' and Builds' to draw, from shown.
var _town := TownGround.new()
var _town_folk := TownFolk.new()
var _mine_look := MineLook.new()
var _dig_look := DigLook.new(_mine_look.hill)
# Whether I've been in the dark since the game started, so the file that says I've been told of the setting is only read once.
var _has_looked_told := false
# Wal's cabs, drawn from state.taxi wherever I am, with what the view's seen of them (see CabLook.poses); the
# strip over the hotbar while one waits where I am; the ride's black, over everything but news while I'm on the road; and F at
# the cab at the rank.
var cab_look := CabLook.new()
var other_cab := CabLook.new()
# Cabs from town and the mine can get back together, with one waiting at the stand and others still driving off up the road.
var _cab_looks: Array[CabLook] = [cab_look, other_cab, CabLook.new(), CabLook.new(), CabLook.new()]
var _cabs_seen := {}
var cab_strip := CabStrip.new()
var ride_view := RideView.new()
# Being found at three in the morning, and whoever finds me: see Finding.
var found_view := FoundView.new()
var _finder_look := FinderLook.new()
var _wal := WalScene.new()
var _fireworks := Fireworks.new()
# Whether I've been told this lot has started.
var _fireworks_told := false
# Our talk's instance id, while it's on, or 0. A talk that's gone counts as null, so it can't be kept itself.
var _wal_talk := 0
var town_hands := TownHands.new(folks)
var mine_hands := MineHands.new(folks)
# Riding, where my eye is: on my cab as it drives off and pulls in, gliding back to me once I'm out. INF when it's on me.
var _ride_eye := Vector2.INF
var _ride_place := ""
# Whether I was in Wal's cab a moment ago, so getting out of it isn't taken for getting out of the ore cart.
var _was_in_cab := false
# Real seconds since the host's last clock change, on a PC that isn't the host, for the view's ride clock.
var _since_clock := 0.0
# How many times a place has been drawn afresh by show_place.
var places_shown := 0
# A copy of each friend's trip today as it was when they last got to town: {carried, coming}, each {item: count}. So getting
# home names only what came back this time. This PC's own, from the news it's heard; anyone it never saw arrive counts from the
# day's start.
var _trip_from := {}
# What Houses and Builds are drawing: the stop's state, or the layout() of the town or the mine while I'm there.
var shown := {}
# The rain, chased in real time. Its lightning is this PC's own luck.
var _weather := WeatherView.new()
var _weather_luck := RandomNumberGenerator.new()
# How far indoors I am, from 0 to 1, as of the last frame.
var _shut := 0.0
var _overlay: Overlay
var _guide := Guide.new()
# The pallets standing here, as of the last look.
var _standing: Array = []
var _until_deliveries := 0.0
# The first-days guide's card, on land started with it.
var guide_card := GuideCard.new()
var deeds_card := DeedsCard.new()
var alerts := PhoneAlerts.new()
var _alerts_are_old := true
var _was_looking_at := ""
# The arrow, the patch and the pulses for the guide's next task, or a delivery.
var guide_marks := GuideMarks.new(self)
# What takes the food I'm holding.
var serve_pulse := ServePulse.new(self)
var _music_button: MusicButton
var _shots := Node.new()
var _night := ColorRect.new()
# First person, for the console's fpv.
var _my_eyes := MyEyes.new(self)
var _darkness := 0.0
var _around_number := -1
# Whether the land has ever been drawn, and whether it's being drawn for the first time now, behind the loading screen.
var _has_drawn_land := false
var _is_drawing_land := false
# Which way this PC likes the camera, kept between games. Loading puts the camera back to this.
var _wanted_turn := 0
# The camera's turn in the mine. It always opens at Mine.TURN, and turning it there is forgotten when I leave.
var _mine_turn := Mine.TURN
var _is_turning := false
# Presses while it's gliding, to go on with after: + left, - right.
var _turns_waiting := 0
# How far the camera has tipped towards top-down, before smoothing.
var _tipped := 0.0
# Off for tests, so they leave the real one alone.
var moves_mouse := true
var _pointer := Vector2.ZERO
# The traveller I'm chatting with, or 0.
var _chat_id := 0
# When a right click last stopped what I was placing. Another one straight after doesn't mean anything else.
var _stopped_at := -SECOND_CLICK_MSEC
# When a click last handed someone their food, and who.
var _handed_at := -SECOND_CLICK_MSEC
var _handed_to := 0
# On my way to bed after Z, or null.
var _to_bed: ToBed = null
# The hour I asked to be woken at today when I get there, or 0 for in the morning.
var _wakes_at := 0.0
# When I last swung at anything, and how long after it a click's still for that.
var _worked_at := -WORKING_MSEC
const WORKING_MSEC := 1500
# How long the mouse has pointed my light at nothing, and how long that is before walking turns me again.
var _off_spot_for := 0.0
const OFF_SPOT_SECONDS := 0.25
# When I next look at what F's for with my light out, how often, and what it was going to be last time. See _pick_f_way.
var _until_f_look := 0.0
const F_LOOKS_EVERY := 0.1
var _f_next := []
# How long I've held a key to get down, whether I've let go of what was down as I went up, and whether the ring's showing it.
var _wriggled := 0.0
var _has_let_go := false
var _shows_wriggle := false
# The selection card is made again when what's picked out or the land changes, or what it was made for: whether it shows,
# the side, and where I stand for a roof, a string or a move, which go by reach.
var _card_is_old := true
var _card_for := []


func _ready() -> void:
	Keys.start()
	# Build mode's Camera keys, from before it moved to keys.cfg as Swap with walking, comes over once.
	Keys.load_build_swap_from_view(settings_path)
	DisplayServer.window_set_min_size(SMALLEST_WINDOW)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	theme = PlainLook.theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hands = Hands.new(folks, screen, _wild, _houses)
	hands.line_of = screen.line_through
	hands.stands_on = _builds.on_cell
	mine_hands.rock_under = func(pointer: Vector2) -> Variant: return _mine_look.under(screen.line_through(pointer)) if _has_mouse() and get_viewport().gui_get_hovered_control() == null else null
	mine_hands.line_under = func(pointer: Vector2) -> Variant: return screen.line_through(pointer) if _has_mouse() and get_viewport().gui_get_hovered_control() == null else null
	mine_hands.struck.connect(_on_struck)
	mine_hands.wedges_asked.connect(open_wedges)
	mine_hands.ride_asked.connect(ride_from)
	mine_hands.got.connect(func(gives: Dictionary, at: Vector2, grade: int) -> void: _float_goods(gives, at, Session.me, false, {grade: gives.values()[0]} if grade > 0 else {}))
	mine_hands.cheered.connect(func(words: String): around.news.say(words, 6.0))
	hands.meets = func(from: Vector3, towards: Vector3) -> Array: return _builds.met_along(from, towards, Hands.PICKS_UP_TO, Hands.PICKS_NEAR)
	_builds.paths_changed.connect(_land.show_paths)
	_builds.stands_changed.connect(_houses.stands_changed)
	_fields.dug.connect(_land.show_dug)
	_weather_luck.randomize()
	_fireworks.went_up.connect(func() -> void: _sounds.play("rocket", 0.55 * _fireworks_heard()))
	_fireworks.burst.connect(func(big: float) -> void: _sounds.play("firework", big * _fireworks_heard(), lerpf(1.12, 0.92, big - 0.4)))
	_weather.thunder.connect(func(loud): _sounds.play("thunder", WeatherView.thunder_heard(loud, _shut) * (1.0 - _mine_look.underground)))
	for part in [_land, _breeze, _turf, _wild, _fields, _builds, _strings, _houses, _wishes, _highway, _no_parking, _town, _town_folk, _mine_look, _dig_look, _finder_look, _wal, _mist, _fireworks] + _cab_looks + [_sky, folks, hands]:
		screen.world.add_child(part)
	screen.world.add_child(_move_looks)
	screen.world.add_child(_pipes_look)
	screen.world.add_child(guide_marks.patch())
	_hiding = Hiding.new([
		func(spot): return _wild.before(spot) if is_at_stop() else [], _builds.before, _houses.before,
		func(spot): return _highway.before(spot) + _land.fire_sign.before(spot) if is_at_stop() else [], _town.before, _mine_look.before])
	_builds.lowered = _houses.ledge_drop
	_builds.can_see_in = _houses.can_point_at
	_builds.roof_over = _houses.roof_over
	_builds.smokes_from = _houses.smokes_from
	_builds.sign_dots = func(build: Dictionary) -> Vector2: return screen.sign_dots(Plot.angle_of(build))
	_builds.shown = func() -> Dictionary: return Session.state if shown.is_empty() else shown
	_overlay = Overlay.new(self)
	tray = BuildTray.new(_shots, tray_counts())
	tray.visible = false
	build_mode = BuildMode.new(self)
	worker = Builder.new(Session, folks, folks.blocked)
	worker.others = folks.others
	hands.worker = worker
	hands.roof_asked.connect(open_roofs)
	add_child(build_mode)
	tray.picked.connect(build_mode.pick.bind(false))
	tray.piece_picked.connect(build_mode.pick.bind(true))
	# A chip clicked for the shape I'm drawing, or the road I'm placing, changes it in my hand as well, as Tab does.
	tray.kind_chosen.connect(func(piece: String):
		if hands.mode in [Hands.DRAWING, Hands.PLACING] and PieceKinds.kinds_of(hands.what).has(piece):
			hands.swap_kind(piece))
	tray.tool_picked.connect(build_mode.pick_tool)
	tray.top_down_pressed.connect(build_mode.toggle_top_down)
	tray.follow_toggled.connect(build_mode.set_follow)
	tray.clear_asked.connect(_ask_to_clear_plans)
	tray.join_asked.connect(func(ids: Array): Session.ask("join_up", {"ids": ids}))
	tray.pipes_do.connect(func(does: String): hands.pipes.does = does)
	tray.tree_asked.connect(_show_node)
	tray.selection_card.pressed.connect(func(): hands.delete_selection())
	tray.selection_card.choose_pressed.connect(func():
		var piles := Selection.piles_of(Session.state, hands.selection()) if hands.has_selection() else []
		if not piles.is_empty():
			_open_piles(piles))
	hands.selection_changed.connect(_on_selection_changed)
	hands.asks_to_take_down.connect(_ask_to_take_down)
	job_sheet.dropped.connect(func(from, many):
		for i in many:
			worker.jobs.drop(from))
	map.places = folks.all_places
	map.covers = _boxes_over_map
	TreeMap.shots = _shots
	_stop_picture = screen.make_picture()
	MapView.picture = _stop_picture
	_fields.dug.connect(func(_soil: Dictionary, _looks: Dictionary): _stop_picture.change())
	PhonePanel.alerts = alerts
	alerts.buzzed.connect(func():
		_sounds.play("buzz")
		hud.shake_phone())
	alerts.quietened.connect(func(): _alerts_are_old = true)
	map.closed.connect(func():
		folks.keys.give_back(map)
		hands.let_go()
		_show_for_map()
		_sounds.play("shut"))
	_night.color = DARK
	_night.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_night.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var music := Music.new()
	_radios = Radios.new(music, RadioVolume.new())
	_music_button = MusicButton.new(music, _sounds, _radios.volume, ui)
	all_volume = AllVolume.new()
	var night := NightBrightness.new()
	night.changed.connect(func(): set_night_brightness(night.volume, night.is_brighter_underground))
	_sky.night_brightness = night.volume
	_sky.is_brighter = night.is_brighter_underground
	around = Around.new(self, music, _sounds, _radios.volume, night)
	if uses_discord:
		discord = Discord.new()
		discord.set_on(ViewSettings.load_discord(settings_path))
		discord.join_asked.connect(around.on_discord_join)
		add_child(discord)
	Session.friends_of_friends = ViewSettings.load_friends_of_friends(settings_path)
	Session.invite_only = ViewSettings.load_invite_only(settings_path)
	Session.guides = ViewSettings.load_guide(settings_path)
	deeds_card.is_put_away = not ViewSettings.load_deeds(settings_path)
	deeds_card.changed = func() -> void: ViewSettings.save_deeds(not deeds_card.is_put_away, settings_path)
	Console.is_on = ViewSettings.load_console(settings_path)
	Breeze.choice = ViewSettings.load_breeze(settings_path)
	Session.locks = true
	if uses_steam:
		steam = SteamApp.new()
		if steam.start():
			add_child(steam)
			Session.steam = steam
			steam.join_asked.connect(around.on_steam_join)
			# Steam started the game for a Join. It waits until the title screen's up.
			if steam.launch_connect() != "":
				around.on_steam_join(steam.launch_connect())
		else:
			steam.free()
			steam = null
	_land_sounds = LandSounds.new(_sounds, folks, _highway, _houses, _builds)
	_sounds.on_screen = screen.heard_at
	_houses.covers = func(cells): return _builds.shapes_on(cells) + (_wild.shapes_on(cells) if is_at_stop() else [])
	_houses.is_clear_ground = func(cell): return _builds.on_cell(cell).is_empty()
	_wild.grown_at = func(cell: Vector2i) -> float: return Growing.share(Session.state, cell)
	_turf.is_clear = func(cell: Vector2i) -> bool:
		var state := Session.state
		return not state.wild.has(cell) and not state.floors.has(cell) and not state.soil.has(cell) and not _builds.is_covered(cell)
	_turf.is_clear_around = func(cell: Vector2i) -> bool: return (cell.y >= 0 or cell.y < -WildLand.THINGS_OFF_THE_ROAD) and WildLand.grows_at(cell) and not _wild.has_around(cell)
	full_screen = FullScreen.new(settings_path, reads_command_line, SMALLEST_WINDOW)
	for layer in [_sounds, ui, screen, _overlay, _tiredness, map, _night, guide_marks, _guide, guide_card, deeds_card, orders_list, people_list, hud, cab_strip, ride_view, found_view, tray, job_sheet, _shots, music, all_volume, _radios, night, _music_button, around, guide_marks.pulses, drag, hold_ring, loading, full_screen, _cursors]:
		add_child(layer)
	# Before the world's first frame, whether I host or join.
	_wanted_turn = ViewSettings.load_turn(settings_path)
	people_list.is_folded = ViewSettings.load_people_folded(settings_path)
	people_list.folded.connect(func(is_folded): ViewSettings.save_people_folded(is_folded, settings_path))
	screen.turn_to(_wanted_turn)
	Session.joined.connect(_on_joined)
	Session.lost_host.connect(func(_was_on_purpose: bool):
		build_mode.close()
		worker.forget()
		_put_cab_away())
	Session.changed.connect(_on_changed)
	Session.answered.connect(func(action, why):
		# My character's jobs hear their own answers. Where it's heading says nothing.
		if Session.answer_tag.begins_with("job:"):
			worker.hear(Session.answer_tag, why)
			return
		if Session.answer_tag == "heading":
			return
		# Carrying on to storage nearby goes by what I'll have left, which can be a moment out. Nothing to say if it was.
		if action == "store_matching_near" and why in [Homestead.NOTHING_MATCHES, Homestead.NOTHING_TO_STORE, Homestead.FULL]:
			return
		# Buying in town: the card that asked hears it, in its red line, instead of the news. One for a card that's gone, or
		# another display's, or an ask it's already heard, is nobody's now.
		if action == "buy":
			if panel is BuyCard and Session.answer_tag == buy_tag(panel.display, panel.ask):
				_heard_buy(why)
			return
		# The strip says these itself, as it's over the news.
		if action in WedgeStrip.ASKS and panel is WedgeStrip:
			return
		if action in ["roof", "unroof"] and tray.roof_card != null and Session.answer_tag == tray.roof_card.tag():
			tray.roof_card.hear(why)
		_hear_drop(action, why)
		if action == "store" and why != "" and panel is StockpilePanel:
			panel.putting = ""
		hands.hear_answer(why, action))
	Session.player_moved.connect(folks.hear)
	# The road's the stop's. In town it's never heard, and the next news puts it right on the way home.
	Session.traffic_moved.connect(func(traffic):
		if is_at_stop():
			_highway.hear(traffic))
	folks.vehicles = _highway.in_the_way
	hands.bays_in_use = _highway.bays_in_use
	hands.people_about = func() -> Array: return folks.everyone() + _highway.everyone()
	for some_hands in [hands, mine_hands]:
		some_hands.said.connect(func(text):
			around.news.say(text, 2.5, News.WARNING)
			_sounds.play("cant"))
	_tiredness.warned.connect(func(words):
		around.news.say(words, 9.0, News.WARNING)
		_sounds.play("boobook", 2.5))
	hud.gloom.reached.connect(_warn_of_gloom)
	hud.energy.worn_out.connect(func(): around.news.say(Energy.FIRST_TIME, 9.0, News.WARNING))
	hands.opened.connect(open_build)
	hands.binned.connect(_bin_held)
	hud.slot_clicked.connect(_on_slot_clicked)
	hud.off_hand_clicked.connect(func():
		if _is_in_the_cab():
			return
		take_over()
		hands.pick_off_hand())
	hud.bar.drag_started.connect(func(slot): drag.start("bar", hud.bar, slot))
	hud.bar.quick_clicked.connect(func(slot):
		if panel is CharacterPanel:
			_send_across("bar", slot)
		else:
			_on_slot_clicked(slot, false))
	hud.off_hand.drag_started.connect(func(slot):
		var off: Variant = hud.off_hand.slots[0]
		if off != null and off.item in Things.OFF_HAND:
			drag.start("off", hud.off_hand, slot))
	drag.targets = _slot_targets()
	drag.dropped.connect(_on_dropped)
	drag.gave_up.connect(func(): _drop_asks = 0)
	hud.sleep_pressed.connect(sleep)
	hud.pages_pressed.connect(toggle_phone)
	hud.shape_picked.connect(hands.pick_shape)
	empty()
	if reads_command_line:
		_start_from(Options.read(OS.get_cmdline_user_args()))


func _process(delta: float) -> void:
	# With the console turned off in Settings there'd be no way to type it again.
	ConsoleCommands.is_fine = ConsoleCommands.is_fine and Console.is_on
	screen.is_chunky = not ConsoleCommands.is_fine
	_my_eyes.step(delta)
	_keep_holding_f(delta)
	var is_in := Session.is_in()
	# Y waits for me on my own, as the menus do.
	Session.wants_pause = around.has_menu() or around.arrival != null or panel is BusinessPanel or panel is SellPanel and panel.is_edit
	_hold_still(delta)
	# For what goes on easing along whether or not the day does.
	var moves := 0.0 if is_held() else delta
	screen.rests = not is_in
	for layer in [screen, _overlay, _tiredness, _night, hud, _guide, guide_card, deeds_card]:
		layer.visible = is_in
	_hide_under_map()
	job_sheet.visible = job_sheet.visible and is_in
	# The corner note is for the menus. In a game, Esc has the volumes.
	_music_button.showing(not is_in)
	if _is_drawing_land:
		screen.rests = false
		screen.visible = true
	_cursors.show_one(hands.cursor if is_in and _hands_free() and get_viewport().gui_get_hovered_control() in [null, map] else Cursors.ARROW)
	_highway.is_loading = loading.is_busy
	if not is_in or _needs_me() or map.visible and (folks.is_riding() or map.place != folks.place):
		map.close()
	_tip_camera(moves if is_in else INF)
	if not is_in:
		_to_bed = null
		orders_list.visible = false
		people_list.forget()
		_orders_are_old = true
		# However I left (the host may have gone), no radio plays or streams.
		if not _radios.is_quiet():
			_radios.stop_all()
		if title != null and title.visible:
			title.sound(_sounds)
		_keep_warm()
		return
	var state := Session.state
	var is_here := is_at_stop()
	# Away, nothing at the stop can be built.
	if folks.is_away() and build_mode.is_on:
		build_mode.close()
	if _walls_are_old and is_here:
		_walls_are_old = false
		_houses.change()
		_strings.walls_changed()
	if is_here:
		_move_looks.redraw(state)
	var arrival := around.arrival
	if arrival != null:
		if not is_held():
			arrival.step(delta)
		arrival.show_box(not around.has_menu())
	_keep_phone_map()
	# On a client the cook clock goes on by its own frames between the host's changes, unless the game is paused or waits at dawn.
	if not Session.is_host() and not Session.is_paused() and not around.awaits_start():
		Ages.creep(delta)
	if not Session.is_paused() or arrival != null and not around.has_menu():
		hands.step(delta, _pointer, _hands_free())
		# Both are kept maps, so this only draws again when something changed.
		var placing := hands.car_park_preview()
		if is_here:
			_land.roads.show_map(LaneMap.of(state) if placing.is_empty() else LaneMap.preview(state, placing.ghosts, placing.moving), state.get("stop_lines", {}))
		var pointable := folks.everyone() + (_highway.everyone() if is_here else [])
		folks.point_at(hands.person_at_pointer(pointable) if _has_mouse() and get_viewport().gui_get_hovered_control() == null else null)
		folks.is_thinking = crafting() != null
		_chop_while_prepping()
		_turn_mill()
		_work_metal()
		_highway.show_makers(Benches.staff_at(state) if is_here else {})
		mine_hands.step(delta, _pointer, _hands_free())
		_step_wal(delta)
		_aim_light(delta)
		_pick_f_way(delta)
		_walk_to_bed(delta)
		if folks.work != "" or hands.is_pressed_on():
			_worked_at = Time.get_ticks_msec()
		_wriggle(delta)
		if folks.can_walk() and folks.walking_keys() != Vector2.ZERO:
			take_over()
		# Walking my character myself in build mode holds its jobs where they are.
		if build_mode.is_walking():
			worker.pause()
		# Your character doesn't get a head start on your plans behind the morning card, and away it's held where it was.
		if folks.is_away():
			worker.take_over()
		else:
			worker.step(delta, build_mode.is_on, around.awaits_start())
		build_mode.step(delta)
		# Only once there's something on it, so an empty clipboard never clutters the screen.
		job_sheet.visible = (build_mode.is_on or worker.is_working()) and not worker.jobs.list.is_empty()
		if job_sheet.visible:
			job_sheet.show_jobs(worker.jobs, state, worker.top_line, worker.doing(), tray_counts())
		tray.beside = job_sheet.get_global_rect() if job_sheet.visible else Rect2()
		tray.hint = _placing_keys() if build_mode.is_on else []
		tray.pipes_does = hands.pipes.does
		_step_roof_card()
		tray.holding = _holding() if build_mode.is_on else ""
		tray.is_counted = hands.mode != Hands.MOVING
		_show_selection_card()
		if build_mode.is_on and _tray_is_old:
			_tray_is_old = false
			tray.show_counts(tray_counts())
		# A friend's shapes, then a stranger's, then warming: one shape a frame between them.
		var made := PersonLook.made
		folks.step(delta)
		if is_here:
			if _goods_are_old:
				_keep_goods_clear()
			_wild.step(delta)
			_turf.step()
			_fields.step(state.day, Water.has_rained_by(state, state.hour), state)
		_weather.step(state, delta, _weather_luck)
		_light_world(delta)
		# The name's painted to go on whole dots, so again when the camera's in closer, further out or round another way.
		var seen_by := [screen.sign_dots(0.0), screen.sign_dots(PI / 2.0)]
		if (_signs_are_old or seen_by != _signs_seen_by and seen_by == _sign_view) and is_here:
			_signs_are_old = false
			_signs_seen_by = seen_by
			_builds.show_signs(state)
		_sign_view = seen_by
		_builds.tucked_in = folks.tucked_in() if is_here else []
		_builds.cooking = Builds.cooked_on(Session.state, _highway.grilling()) if is_here else []
		_builds.milling = _builds.turned_by(folks.milling()) if is_here else {}
		_builds.carried = _carried_spots() if is_here else {}
		_builds.hands_on = state.get("hands_on", {})
		_builds.step(delta, fposmod(state.hour, 24.0), _sky.lamps(), folks.spot, _sky.dark())
		if is_here:
			_hear_ovens()
		else:
			_ovens_at = -1.0
		for words: String in _nudges.step(delta, is_here, _builds.fryers, _builds.ovens):
			around.news.say(words, 6.0)
			_sounds.play("tick", 1.6)
		if is_here:
			_strings.step(delta, _sky.lamps(), _sky.dark())
			_highway.players = folks.spots()
			_highway.near = folks.spot
			_highway.may_make = PersonLook.made == made
			_highway.step(delta, _sky.lamps())
		elif folks.place == Mine.IN_MINE:
			_step_mine(delta)
		else:
			_step_town(delta, PersonLook.made == made)
		_houses.open_all = build_mode.is_on or map.lifts_roofs()
		_houses.aloft = _builds.carried.keys() + ([_builds.lifted] if _builds.lifted != 0 else [])
		_houses.step(delta, folks.spot, folks.spots() + ([] if is_here else _town_folk.spots()), _sky.daylight(), _highway.at_doors() if is_here else {})
		folks.show_marker(build_mode.is_on)
		var job_spots := _job_spots() if is_here else []
		_wishes.mark_jobs(job_spots, folks.marker_colour() if build_mode.is_on else Folks.colour_of(state.people[Session.me]))
		_houses.mark_jobs(job_spots)
		_wishes.visible = is_here and (_houses.shut < 1.0 or build_mode.is_on)
		_move_looks.visible = _wishes.visible
		_pipes_look.step(state, hands.pipes, is_here and build_mode.is_on and build_mode.tool == BuildMode.PIPES, is_here and hands.mode == Hands.PLACING and hands.what in Pipes.TAKERS)
		screen.show_through(_houses.seen_through, _houses.gone)
		_shut = smoothstep(0.0, 1.0, _houses.shut)
		var is_first_person := _my_eyes.is_shown()
		if is_first_person:
			_shut = 1.0 if _houses.is_under_roof(folks.spot) else 0.0
		_show_weather()
		_step_fireworks(delta)
		screen.keep_rain_out(_houses.inside_picture, _shut)
		_hiding.thin_over(_thin_spots() if is_here and not is_first_person and not map.visible and Iso.slope > (Iso.SLOPE + Iso.TOP_DOWN) / 2.0 else [])
		# What's in front of a cab thins too, as it does in front of people. No name can start with a space.
		var cabs := {}
		for look in _cab_looks:
			if look.visible:
				cabs[" cab " + look.drawing] = look.seen_spots()
		# On the map everyone's marked over whatever they're under, so nothing thins for them.
		var thins := not map.visible and not is_first_person
		_hiding.step(delta, _in_the_open(folks.seen_spots()) if thins else {}, cabs if thins else {})
		_sounds.ears = folks.spot if arrival == null and not _ride_eye.is_finite() else _middle()
		if is_here:
			_land_sounds.downpipes = _houses.downpipes
			_land_sounds.step(delta, state.hour, _weather, _shut)
		_tiredness.step(delta, state.hour, folks.is_asleep(), not is_here and not folks.is_riding(), Gloom.of(state, Session.me))
		hud.gloom.step(delta, Gloom.of(state, Session.me), folks.place != Mine.IN_MINE or Gloom.is_lit(state, folks.spot))
		hud.energy.step(delta, Energy.of(state, Session.me), Energy.is_on(state) and not folks.is_asleep())
		var looking_at: String = panel.app if panel is PhonePanel else ""
		if _alerts_are_old or looking_at != _was_looking_at:
			_alerts_are_old = false
			_was_looking_at = looking_at
			alerts.count(state, looking_at)
			hud.show_new(alerts.total())
		# The arrow to the way out shows through a blink in the mine. Everywhere else what's over the land goes under the lids.
		if (_tiredness.get_index() < _overlay.get_index()) != (folks.place == Mine.IN_MINE):
			move_child(_tiredness, _overlay.get_index())
	else:
		hands.let_go()
		# A flash never hangs on the screen while the game waits.
		screen.lightning(0.0)
	if not is_held():
		_step_breeze(delta)
	_show_cab(moves)
	_show_finding(moves)
	# A radio plays on while the game waits behind the Esc menu. From town or the cab on the road none is heard.
	_radios.step(delta, _sounds.ears, not is_here or ride_view.key != "")
	map.step(delta)
	screen.is_held = map.holds_still()
	_keep_stop_picture(delta)
	_look_at_middle()
	_sky.show_dome(_my_eyes.is_shown())
	_show_night()
	hud.show_state(state, Session.me, -1 if hands.is_off_hand else hands.slot)
	hud.line = _with_food(_what_now(), delta)
	hud.show_shapes(hands.mode, hands.what, hands.drafting.wants())
	_overlay.note = hands.note
	# Over the card's greyed button, the note says why, as its tooltip does.
	if tray.selection_card.note_at(_pointer) != "":
		_overlay.note = tray.selection_card.note_at(_pointer)
	_overlay.pointer = _pointer
	_hear_hands()
	# The first-days guide says what to do instead, while it's going.
	_guide.visible = is_here and panel == null and talk == null and arrival == null and around.showing == "" and not _is_down() and not map.visible and not build_mode.is_on \
		and not guide_card.is_guiding(state)
	# Over the morning card too, as the first step is to start the day, and in build mode, where a lot of the steps are done. The
	# build tray's along the bottom.
	# The backpack makes room for it, and any other panel only has it hidden if it's in the way: see where it's placed.
	# Deliveries only while I could walk over to one.
	_until_deliveries -= delta
	if _until_deliveries <= 0.0:
		_until_deliveries = GuideMarks.LOOKS_EVERY
		_standing = Deliveries.standing(state)
	guide_card.deliveries = _standing.filter(func(id): return state.builds.has(id)) if is_here and panel == null and around.showing == "" and not build_mode.is_on and not folks.is_asleep() else []
	guide_card.visible = guide_card.wants(state) and talk == null and arrival == null and around.showing in ["", "morning"] \
		and not around.has_menu() and not _is_down() and not map.visible
	if Tutorial.needs_controls(state, Session.me):
		_watch_controls(delta)
	elif Tutorial.is_on(state):
		guide_card.watch_placing({"angle": hands.tilt, "off_grid": hands.is_off_grid} if hands.mode == Hands.PLACING and hands.can_tilt() else {})
	if not panel is CharacterPanel:
		guide_card.at_most = INF
	if guide_card.visible:
		guide_card.show_state(state, hud.corner(), _lowest_for_guide())
	# Under the deliveries, when they're here with no guide.
	_guide.show_state(state, hud.corner().merge(guide_card.get_global_rect()) if guide_card.visible else hud.corner())
	guide_marks.step(delta, guide_card.wants(state) and talk == null and arrival == null and not around.has_menu() and not _is_down() and not map.visible)
	hud.visible = talk == null and arrival == null and not _is_down()
	hud.is_building = build_mode.is_on
	# Under whichever of those is up, wherever I am. Never while I'm building or looking at something else.
	deeds_card.visible = hud.visible and panel == null and around.showing == "" and not around.has_menu() and not build_mode.is_on and not map.visible \
		and not guide_card.is_guiding(state) and deeds_card.wants(state)
	if deeds_card.visible:
		deeds_card.show_state(state, Session.me, _over_deeds())
	# Beside the hotbar, so it goes with it (in a chat, behind the morning card, knocked out), and only at the stop, where the
	# orders are.
	var orders_shown := is_here and hud.visible and not build_mode.is_on and not map.visible
	var in_line := MealOrders.in_line(state, _highway.rings) if orders_shown and Perks.has(state, Whose.id_of(state, Session.me), Trades.COOK, Perks.WANTED) else {}
	if _orders_are_old or orders_shown != _orders_shown or in_line != _in_line:
		_orders_are_old = false
		_orders_shown = orders_shown
		_in_line = in_line
		orders_list.refresh(state, orders_shown, in_line)
	# After the guide's marks, as it leaves alone what they point at.
	serve_pulse.step(delta, orders_shown and panel == null and hands.mode == "" and _picking_post == "" \
		and around.showing == "" and not around.has_menu() and not folks.is_asleep() and not folks.is_away() \
		and not Larks.is_busy(state, Session.me) and not _my_eyes.is_shown())
	if _wheel != null:
		_wheel.point(_pointer)
	_darken(moves)
	_ask_new_tills(delta)
	_ask_new_piles(delta)
	guide_card.says = guide_marks.says
	_place_panel()
	for over: Control in [panel, tray.roof_card]:
		if over != null and guide_card.visible and guide_card.get_global_rect().grow(Hud.GAP / 2.0).intersects(over.get_global_rect()):
			guide_card.visible = false
	_place_people(delta)
	if _my_eyes.is_shown():
		_my_eyes.clear_screen([_overlay, _guide, guide_card, deeds_card, guide_marks, guide_marks.pulses, guide_marks.patch(), hud, orders_list, people_list, tray, job_sheet, hold_ring])
	_keep_warm()


# Behind the Esc menu with nobody else here, everything waits: not only the day, but whatever's falling, flashing or being said. Music and the
# radio play on.
func is_held() -> bool:
	return Session.is_paused() and around.has_menu()


# What goes by itself, rather than by what _process does. The shaders' own clock is land_clock, for what falls and twinkles.
func _hold_still(delta: float) -> void:
	var how := Node.PROCESS_MODE_DISABLED if is_held() else Node.PROCESS_MODE_INHERIT
	screen.world.process_mode = how
	around.news.is_held = is_held()
	if not is_held():
		land_clock = fposmod(land_clock + delta, LAND_CLOCK_ROUND)
		RenderingServer.global_shader_parameter_set("land_clock", land_clock)


# The wind goes on behind a panel, as the rain does.
func _step_breeze(delta: float) -> void:
	var is_here := folks.place == Town.STOP
	var in_mine := folks.place == Mine.IN_MINE
	var walkers := folks.walkers()
	if is_here:
		walkers.merge(_highway.walkers())
	elif not in_mine:
		walkers.merge(_town_folk.walkers())
	_breeze.is_outside = not in_mine or _mine_look.underground < 0.5
	_breeze.step(delta, Session.state, folks.place, _middle(), walkers, _wild.trees_near if is_here else _mine_look.trees_near if in_mine else _town.trees_near)
	_land_sounds.breeze = _breeze.force
	_land_sounds.gust = _breeze.gust_at(folks.spot)


# Long grass right beside goods on the ground would hide them.
func _keep_goods_clear() -> void:
	_goods_are_old = false
	var beside := {}
	for build: Dictionary in Session.state.builds.values():
		if build.what == "pile":
			for cell in Plot.cells(Plot.area(build).grow(1)):
				beside[cell] = true
	_wild.keep_short(beside)


# Grass and wind has just been chosen, which shows at once, even with the game held behind the menu.
func show_breeze() -> void:
	_breeze.show_choice()
	if is_at_stop():
		_turf.step()


# Who's here, at the bottom left, wherever I am. It goes with the hotbar, and under an open panel. My energy's under it, and the orders sit on top.
func _place_people(delta: float) -> void:
	hud.place_energy()
	var bar := hud.bar_room()
	var is_shown := hud.visible and not build_mode.is_on and not map.visible
	var highest := maxf(hud.corner().end.y, _guide.bottom())
	if guide_card.visible:
		highest = maxf(highest, guide_card.get_global_rect().end.y)
	if deeds_card.visible:
		highest = maxf(highest, deeds_card.get_global_rect().end.y)
	highest += Hud.GAP + (orders_list.size.y + Hud.GAP if orders_list.visible else 0.0)
	people_list.step(delta, folks, is_shown, bar, hud.lowest_left(), highest, panel.get_global_rect() if panel != null else Rect2(), panel is CharacterPanel)
	orders_list.keep_clear_of(bar, people_list.position.y - Hud.GAP if people_list.visible else hud.lowest_left())
	var corners: Array[Rect2] = []
	for one: Control in [people_list, orders_list, hud.energy]:
		if one.is_visible_in_tree():
			corners.append(one.get_global_rect())
	hud.keep_line_clear(corners)


# Shapes for people nobody's needed yet, a little at a time, so nobody waits for theirs. Most are made behind the loading
# screen. Last in the frame, so it knows whether anyone else made one.
func _keep_warm() -> void:
	PersonLook.keep_warm(loading.visible)


func music_button() -> MusicButton:
	return _music_button


# Where the corners' own things are on the screen, for arrows to keep out from under.
func overlay_covers() -> Array[Rect2]:
	var out := _overlay.arrow_covers()
	if _guide.box().has_area():
		out.append(_guide.box())
	if deeds_card.visible:
		out.append(deeds_card.get_global_rect())
	return out


# What the next deeds go under: the clock, the deliveries and the one-line hint.
func _over_deeds() -> Rect2:
	var out := hud.corner()
	if guide_card.visible:
		out = out.merge(guide_card.get_global_rect())
	return out.merge(_guide.box()) if _guide.box().has_area() else out


# How I am right now, for the guide's list of controls. It only looks.
func _watch_controls(delta: float) -> void:
	var picks := false
	for slot in Things.BAR:
		picks = picks or Input.is_action_just_pressed("hotbar_%d" % (slot + 1))
	guide_card.watch({"walks": folks.walking_keys() != Vector2.ZERO and folks.can_walk() and panel == null and not map.visible, "turn": _wanted_turn, "high": screen.view_height(),
		"slot": -1 if hands.is_off_hand else hands.slot, "picks": picks and panel == null, "bag": panel is CharacterPanel, "map": map.visible}, delta)


# The guide's card stops above the hotbar when it's wide enough to be under it, or above the build tray and its cards.
func _lowest_for_guide() -> float:
	if build_mode.is_on:
		for card: Control in [tray.selection_card, tray.card(), tray.pipe_card(), tray.roof_card]:
			if card != null and card.is_visible_in_tree():
				return card.get_global_rect().position.y
		return tray.top()
	var room := hud.bar_room()
	return room.position.y if room.position.x < hud.corner().position.x + guide_card.size.x else size.y


# From above, the treetops thin over where I'm pointing, then my jobs, then the nearest plans to the middle of the view.
func _thin_spots() -> Array:
	var out := [screen.on_ground(_pointer)] + _job_spots()
	var plans: Array = Session.state.plans.keys().map(Edges.middle)
	for id in Session.state.wanted:
		plans.append(Plot.middle_of(Session.state.wanted[id]))
	plans.sort_custom(func(a, b): return a.distance_squared_to(build_mode.eye) < b.distance_squared_to(build_mode.eye))
	return (out + plans).slice(0, Session.MOST_PLAYERS)


# What's being carried, and where whoever's carrying it is drawn: {id: Vector2}.
func _carried_spots() -> Dictionary:
	var out := {}
	var carrying: Dictionary = Session.state.get("carrying", {})
	for name in carrying:
		var spot: Variant = folks.spot_of(name)
		if spot != null:
			out[carrying[name]] = spot
	return out


# Where the plans on my jobs are, on the ground.
func _job_spots() -> Array:
	var out := []
	for job in worker.jobs.list:
		if job.kind == Jobs.PIECE:
			out.append(Edges.middle(job.place.at))
		elif job.kind == Jobs.WANT:
			out.append(Plot.middle_of(job.place))
		# On the end of a planned move with work left, where my character works.
		elif job.kind == Jobs.SHIFT and Jobs.end_rect(Session.state, job).has_area():
			out.append(Jobs.middle(Session.state, job))
	return out


# The card for what's picked out, above the tray, while build mode has nothing from the tray in hand and nothing's being
# dragged, so it never shows with the holding card.
func _show_selection_card() -> void:
	var shows := build_mode.is_on and hands.mode == "" and build_mode.tool == BuildMode.PLACE and not hands.is_dragging() and hands.has_selection()
	var held := hands.selection() if shows else {}
	var by_reach: bool = shows and not (held.roofs + held.strings + held.moves).is_empty()
	var now := [shows, Vector2i((folks.spot * 4.0).floor()) if by_reach else Vector2i.ZERO]
	if not _card_is_old and now == _card_for:
		return
	_card_is_old = false
	_card_for = now
	tray.selection_card.show_for(Selection.card(Session.state, held, folks.spot) if shows else {})


func _on_selection_changed() -> void:
	_card_is_old = true
	# Asking about taking down what was picked out stops once that's changed.
	if panel is TakeDownPanel:
		close_panel()


# Del on more than Selection.ASKS_OVER things to take down asks first. Esc keeps them picked out.
func _ask_to_take_down(count: int) -> void:
	var asking := TakeDownPanel.new(count)
	asking.sure.connect(func():
		hands.confirm_take_down()
		close_panel())
	_open(asking)


# Clear plans on the tray: whose, first, when friends have some too.
func _ask_to_clear_plans() -> void:
	var all := Carpentry.how_many_planned(Session.state)
	if all == 0:
		return
	var is_moving: bool = Session.state.get("moves", {}).values().any(Shifts.is_started)
	var asking := ClearPlansPanel.new(Carpentry.how_many_planned(Session.state, Session.me), all, is_moving)
	asking.sure.connect(func(everyone: bool):
		Session.ask("clear_plans", {"everyone": everyone})
		close_panel())
	_open(asking)


# Picking something else from the hotbar. Dragging a ghost to plan a move lifts nothing, so it makes no sound.
func _hear_hands() -> void:
	var now := [-1 if hands.is_off_hand else hands.slot]
	if now != _in_hands and not _in_hands.is_empty():
		_sounds.play("tick")
	_in_hands = now


func _exit_tree() -> void:
	# Mine to set, from the view settings, so it goes with me.
	Session.guides = false
	Session.locks = false
	Blocks.kept.clear()
	Blades.forget()
	Icons.kept.clear()
	BuildShot.kept.clear()
	Brush.kept_font = null
	Brush.kept_grains.clear()


# The mouse means the land, not a panel, a menu or the map.
func _has_mouse() -> bool:
	return not map.visible and _hands_free()


# The mouse is for my hands, on the land or on the map.
func _hands_free() -> bool:
	return not _my_eyes.is_shown() and panel == null and not map.visible and not tray.covers(_pointer) and not job_sheet.covers(_pointer) and talk == null and around.arrival == null and _wheel == null and not around.has_menu() and around.showing == "" and not around.notice.visible


# Something's happened to me, or someone wants me, so the map gets out of the way.
func _needs_me() -> bool:
	return map.visible and (folks.is_asleep() or folks.is_out() or folks.is_larking() or talk != null or around.showing != "" or around.arrival != null or around.notice.visible)



func highway() -> Highway:
	return _highway


func sounds() -> Sounds:
	return _sounds


# How a build's drawn at the stop, or null.
func shape_of(id: int) -> MeshInstance3D:
	return _builds.shape_of(id)


func show_title(is_up: bool) -> void:
	if is_up and title == null:
		title = TitleView.new()
		add_child(title)
		move_child(title, screen.get_index() + 1)
	if title != null:
		title.visible = is_up


func show_stage(is_up: bool) -> void:
	if is_up and stage == null:
		stage = Stage.new()
		add_child(stage)
		move_child(stage, screen.get_index() + 1)
	if stage != null:
		stage.visible = is_up
		if is_up:
			stage.start()


# Everything up to the title screen. The character's screen is drawn too, so nothing has to stop before there's land.
func load_game(last: Callable) -> void:
	loading.run("Getting ready", [
		func():
			show_title(true)
			return Loading.one_by_one(title.parts()),
		func():
			show_title(false)
			show_stage(true)
			return Loading.one_by_one(stage.parts()),
		show_stage.bind(false),
	], last)


# last is what starts or joins a game.
func load_land(words: String, last: Callable) -> void:
	if _has_drawn_land:
		loading.run(words, [], last)
		return
	_is_drawing_land = true
	# Drawn with the rest of it, with none of it there yet, so the first misty morning doesn't stop for it. empty() puts it away.
	_mist.visible = true
	loading.run(words, FirstLook.steps(screen, _sky, _wild, _fields, _builds, _houses, _highway, folks, hands, func(): return _wanted_turn, _breeze.leaves, _turf), func():
		_is_drawing_land = false
		_has_drawn_land = true
		empty()
		last.call())


# The same as closing the window, which nothing hears about when the game quits by itself.
func close_game() -> void:
	worker.forget()
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
	get_tree().quit()


# Whatever's held down may be let go of in another window, where nobody tells me.
func _notification(what: int) -> void:
	# The save and goodbye go first, because the router can take seconds to answer.
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		Session.leave()
		_radios.stop_all()
		if around.router != null and around.router.is_busy():
			get_window().mode = Window.MODE_MINIMIZED
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and hands != null:
		hands.press(false)
		mine_hands.press(false)
		close_wheel(false)
		# F's letting go never comes when the window goes, so it's called off rather than put away.
		_call_off_f()


# Nobody here and nothing going on. Leaving the land comes here, so no radio streams after it.
func empty() -> void:
	ConsoleCommands.is_first_person = false
	ConsoleCommands.is_fine = false
	build_mode.close()
	worker.forget()
	_radios.stop_all()
	map.close()
	close_panel()
	# The next game's phone starts on its home screen, not on a page of this one.
	PhonePanel.last_app = PhonePanel.HOME
	PhonePanel.last_page = null
	drag.settle()
	drag.targets = _slot_targets()
	_drop_asks = 0
	_new_tills.clear()
	_new_piles.clear()
	close_wheel(false)
	end_talk()
	hands.reset()
	folks.clear()
	# Whatever I was at, the next game starts at the stop, with no trips heard of and the cabs' clock from the host's.
	folks.place = Town.STOP
	_trip_from.clear()
	_since_clock = 0.0
	hud.gloom.forget()
	hud.energy.forget()
	alerts.forget()
	_alerts_are_old = true
	_is_out_in_dark = false
	_steps_round.clear()
	shown = {}
	_leave_town()
	_leave_mine()
	_put_cab_away()
	_put_finding_away()
	_wal.put_away()
	_wal_talk = 0
	for part in _stop_parts():
		part.visible = true
	_hiding.clear()
	_highway.clear()
	_overlay.clear()
	_sky.clear()
	_weather.clear()
	_breeze.clear()
	_turf.clear()
	_darkness = 0.0
	_out = 0.0
	_season_of = Vector3i.ZERO
	_put_season(SeasonLook.TODAY)
	_sky.haze = 0.0
	screen.wash(Color(0.0, 0.0, 0.0, 0.0))
	_mist.visible = false
	# No lamps, night or season are left behind for the title or the character's screen, which share the shaders.
	_no_night()


# Wal's cabs where I am, the strip while one waits, and the ride while I'm on the road, whose music is the cab's radio. The
# strip stays through a chat, when the hotbar's put away, over the chat's board, so a friend chatting still sees the cab's
# waiting. In build mode it's over the build tray.
func _show_cab(delta: float) -> void:
	_was_in_cab = folks.is_riding()
	if not Session.is_in():
		_put_cab_away()
		return
	var state := Session.state
	# Between the host's clock changes a friend's PC keeps the ride's clock going by its own frames, as the cook clock does.
	if not Session.is_host() and not Session.is_paused() and not around.awaits_start() and not Finding.is_on(state):
		_since_clock += delta
	var now := CabLook.view_now(state, _since_clock)
	# While the clock stands still for someone being found, they drive on: see Finding.now.
	if Finding.is_on(state):
		now += found_view.gone / Day.SECONDS_AN_HOUR
	var riding := RideView.cab_of(state, Session.me)
	var ride := {}
	if riding != "":
		var cab := Taxi.cab_of(state, riding)
		var since: float = (now - CabLook.departs_at(state, riding, _cabs_seen, Taxi.rides_for(state, Session.me))) * Day.SECONDS_AN_HOUR
		var left: float = (cab.at - now) * Day.SECONDS_AN_HOUR
		ride = {"key": riding, "phase": RideView.phase(since, left), "at": cab.at}
		# In the dark, where I'm going is drawn under it, so I step out there the moment the cab stops.
		var ahead := Taxi.goes_to(cab) if riding == "out" else Town.STOP
		if not ride.phase in ["off", "fading_out"] and folks.place != ahead:
			folks.show_ahead(ahead)
			show_place(ahead)
		ride_view.show_ride(riding, cab.riders, RideView.darkness(since, left), ahead)
	elif _cart_goes_to() != Mine.NOWHERE:
		ride_view.show_cart(delta, Landings.called(state, _cart_goes_to()))
	else:
		ride_view.ease_out(delta)
	# Nor is one leaving seen by whoever's being found, once their eyes have shut: it'd drive over them.
	var is_found := not Finding.scene_of(state, Session.me).is_empty() and Finding.have_shut(found_view.gone)
	var poses := CabLook.follow_all(_cab_looks, state, now, folks.place, _highway.heard, _cabs_seen, riding, is_found)
	# Its lights would float out there in the black.
	if folks.place == Mine.IN_MINE and riding == "" and _mine_look.underground > 0.9:
		for look in _cab_looks:
			look.visible = false
	_follow_my_cab(ride, poses, state, now, delta)
	cab_strip.show_for(state, Session.me)
	cab_strip.visible = cab_strip.visible and around.arrival == null and not _is_down()
	if cab_strip.visible:
		cab_strip.reset_size()
		var under := talk.top_of_board() if talk != null else tray.top() if build_mode.is_on and tray.visible else hud.top_of_bar()
		cab_strip.position = Vector2((size.x - cab_strip.size.x) / 2.0, under - cab_strip.size.y - Hud.GAP).round()
		# Nor on the card for pipes or a roof, or its buttons would be under the strip.
		for card: Control in [tray.pipe_card(), tray.roof_card]:
			if card != null and card.is_visible_in_tree() and card.get_global_rect().intersects(cab_strip.get_global_rect()):
				cab_strip.position.y = roundf(card.global_position.y - cab_strip.size.y - Hud.GAP)
	_radios.music.cab_level = _radios.volume.level() if riding != "" else -1.0


# Riding, my eye's on my cab as it drives off and as it pulls in, and in the dark on where it'll come into sight. Once I'm out,
# it glides back to me, unless I've been put down somewhere else.
func _follow_my_cab(ride: Dictionary, poses: Array, state: Dictionary, now: float, delta: float) -> void:
	if not ride.is_empty():
		var mine := poses.filter(func(pose: Dictionary) -> bool: return CabLook.is_mine(pose, ride.key))
		if ride.phase == "dark":
			var first := CabLook.poses(state, maxf(now, ride.at - CabLook.IN_SIGHT / Day.SECONDS_AN_HOUR + 0.0001), folks.place, _cabs_seen.duplicate(true), _highway.heard, ride.key)
			mine = first.filter(func(pose: Dictionary) -> bool: return CabLook.is_mine(pose, ride.key))
		if not mine.is_empty():
			_ride_eye = mine[0].at
			_ride_place = folks.place
		return
	if not _ride_eye.is_finite():
		return
	if _ride_place != folks.place:
		_ride_eye = Vector2.INF
		return
	_ride_eye = _ride_eye.lerp(folks.spot, 1.0 - exp(-delta * RIDE_EYE_GLIDES))
	if _ride_eye.distance_to(folks.spot) < 0.02:
		_ride_eye = Vector2.INF


# No cab, strip or black, at once, and the music back to its own.
func _put_cab_away() -> void:
	for look in _cab_looks:
		look.show_pose({})
	_cabs_seen.clear()
	cab_strip.visible = false
	ride_view.put_away()
	_ride_eye = Vector2.INF
	_radios.music.cab_level = -1.0


# Three in the morning: if it's me they've come for, whoever's come and what I see of it, which holding any key skips. Everyone else
# goes black along with them.
func _show_finding(delta: float) -> void:
	if not Session.is_in() or not Finding.is_on(Session.state):
		_put_finding_away()
		return
	if not Session.is_paused():
		found_view.step(delta)
	var mine := Finding.scene_of(Session.state, Session.me)
	if mine.is_empty():
		# It's in the black, bigger.
		if not found_view.visible and Finding.goes_black(Finding.longest(Session.state), found_view.gone) > 0.0:
			around.news.clear()
			found_view.show_black(Session.state)
		elif found_view.visible:
			found_view.show_black(Session.state)
		return
	_finder_look.show_scene(mine, found_view.since, delta)
	if found_view.since >= Finding.fades_from(mine):
		_overlay.forget(FINDER)
	elif found_view.since >= Finding.says_from(mine) and found_view.since - delta < Finding.says_from(mine):
		_overlay.say_over(FINDER, FoundWords.says(mine))
	if found_view.hold(Input.is_anything_pressed() and not around.has_menu(), mine, delta):
		Session.ask("skip_finding")
	if found_view.held > 0.0:
		hold_ring.show_at(found_view.ring_at(), found_view.held)
	else:
		hold_ring.stop()
	found_view.show_scene(mine)


func _put_finding_away() -> void:
	if found_view.visible:
		found_view.put_away()
		hold_ring.stop()
	_finder_look.put_away()


# It's struck three with someone still away. Whatever I was doing, I've dropped, unless I'm in bed. If it isn't me they've come for,
# I'm told who's being brought home.
func _finding_starts(scenes: Array) -> void:
	found_view.start()
	_town_folk.go_home()
	# What it was warning me of has happened.
	around.news.clear()
	if Finding.scene_of(Session.state, Session.me).is_empty():
		for line: String in FoundWords.bringing(scenes):
			around.news.say(line, 9.0)
	if Session.state.people[Session.me].asleep:
		return
	_let_go_of_it_all()


# I've passed out, so whatever I was in the middle of is over.
func _let_go_of_it_all() -> void:
	end_talk()
	map.close()
	if build_mode.is_on:
		build_mode.close()
	put_off_panel()
	close_wheel(false)
	hands.stop()
	hands.let_go()
	mine_hands.let_go()


# How bad the bar over the hotbar says too long in the dark has got, in words.
func _warn_of_gloom(mark: float) -> void:
	if folks.is_out():
		return
	var is_last := mark == Gloom.WARNS_AT
	around.news.say(Gloom.LAST_WARNING if is_last else Gloom.STUMBLING if mark == Gloom.STUMBLES_FROM else Gloom.first_time(Session.state, Session.me), 9.0, News.WARNING)
	if is_last:
		_sounds.play("boobook", 2.5)


# Someone's passed out from the dark of the mine. Only whoever's there, and on their feet, can help.
func _heard_passed_out(change: Dictionary) -> void:
	if change.by == Session.me:
		around.news.clear()
		_let_go_of_it_all()
		_is_out_in_dark = true
		around.news.say((Gloom.WAIT_FOR_FRIEND if change.can_wait else Gloom.PASSED_OUT).replace("{key}", Keys.cap("use_facing")), Gloom.WAITS_AT_MOST)
	elif folks.place == Mine.IN_MINE and not folks.is_out():
		var far := steps_to_friend(change.by)
		around.news.say(Gloom.FRIEND_IS_OUT % [change.by, far] if far < Mine.FAR else Gloom.FRIEND_IS_OUT_FAR % change.by, 12.0, News.WARNING)
		Sounds.hear_at("thud", change.at, 1.0)


# And is up again, woken where they lay or walked out to the yard.
func _heard_came_to(change: Dictionary) -> void:
	var is_out: bool = change.get("is_in_yard", false)
	if change.by == Session.me:
		_up_from_the_dark()
		around.news.say(Gloom.WALKED_OUT if is_out else Gloom.LIT_UP if change.woken_by == "" else Gloom.WOKEN % change.woken_by, 9.0)
	elif folks.place == Mine.IN_MINE and not folks.is_out():
		if is_out:
			around.news.say(Gloom.THEY_WERE_WALKED_OUT % change.by, 7.0)
		elif change.woken_by == Session.me:
			around.news.say(Gloom.WOKE_THEM % change.by, 7.0)


# What I'd eat now: {"slot", "item"}, or {}. A plate in my hands comes before what's picked on the hotbar, and its slot's -1. On my feet it's
# never one I'm bringing to a customer.
func _food() -> Dictionary:
	var plates := Plates.dishes(Session.state.people[Session.me])
	if not folks.is_seated():
		for order: Dictionary in Session.state.get("meal_orders", {}).values():
			if order.by == Session.me:
				plates.erase(order.dish)
	if not plates.is_empty():
		return {"slot": -1, "item": plates[0]}
	var item := "" if hands.is_off_hand else _held_item()
	return {"slot": hands.slot, "item": item} if Energy.kind_of(item) != "" else {}


# The tap or sink I could have a drink at from here, or the tank to fill my bottle at, or 0.
func _drink_from(kinds: Array = Pipes.TAPS) -> int:
	if folks.is_away() or folks.is_seated():
		return 0
	for id: int in Session.state.builds:
		var build: Dictionary = Session.state.builds[id]
		if build.what in kinds and build.left <= 0 and Water.fills_cans(Session.state, id) and hands.why_not_reach(build) == "":
			return id
	return 0


func _eat_or_drink() -> void:
	if panel != null or hands.mode != "" or build_mode.is_on or folks.is_larking() or folks.holding_up() != "":
		return
	var food := _food()
	if not food.is_empty():
		Session.ask("eat", food)
		return
	# A tap or a sink beside me, then the tank to fill my bottle at, then what's in it.
	var from := _drink_from()
	var me: Dictionary = Session.state.people[Session.me]
	var tank := _drink_from([Water.TANK]) if from == 0 and Water.has_room(me) else 0
	if not Energy.is_on(Session.state):
		hands.said.emit(Energy.OFF)
	elif tank != 0:
		Session.ask("fill_bottle", {"id": tank})
	elif from != 0 or Water.sips(me) > 0:
		Session.ask("drink", {"id": from})
	elif Water.has_bottle(me):
		hands.said.emit(Watering.BOTTLE_EMPTY)
	else:
		hands.said.emit(Energy.NOTHING_TO_EAT)


# The line over the hotbar, with what eating or drinking would do for me after it. A plate's only for me once I'm sitting down or getting
# worn, or it'd say so of every meal I carry out.
func _with_food(line: Array, seconds: float) -> Array:
	_until_drink_look -= seconds
	if panel != null or talk != null or map.visible or hands.mode != "" or build_mode.is_on or folks.is_asleep() or folks.is_out() or folks.is_riding() \
			or folks.is_larking() or folks.holding_up() != "" or _to_bed != null or not Energy.is_on(Session.state) or Keys.cap("eat") == "":
		return line
	var food := _food()
	if not food.is_empty():
		var is_for_me: bool = food.slot >= 0 or folks.is_seated() or Energy.of(Session.state, Session.me).now < EnergyBar.HUNGRY_UNDER
		return line + [Keys.part("eat"), {"words": Energy.words(Session.state, Session.me, food.item)}] if is_for_me else line
	var me: Dictionary = Session.state.people[Session.me]
	var sips := Water.sips(me)
	if _until_drink_look <= 0.0:
		_until_drink_look = DRINK_LOOKS_EVERY
		_drinks_at = _drink_from()
		_fills_at = _drink_from([Water.TANK]) if _drinks_at == 0 and Water.has_room(me) else 0
	if _drinks_at != 0:
		return line + [Keys.part("eat"), {"words": DRINK_AND_FILL if Water.has_room(me) else Energy.DRINK}]
	if _fills_at != 0:
		return line + [Keys.part("eat"), {"words": FILL_BOTTLE}]
	# From the bottle only while it's in my hand, or I'm having a rest or getting worn, or it'd be there all day.
	var one := Energy.of(Session.state, Session.me)
	var wants: bool = folks.held == Things.BOTTLE or one.boost <= 1.0 and (folks.is_seated() or one.now < EnergyBar.HUNGRY_UNDER)
	return line + [Keys.part("eat"), {"words": SIPS % [Energy.DRINK, sips]}] if sips > 0 and wants else line


# Someone's had something to eat or drink, or two of us are eating together.
func _heard_food(change: Dictionary) -> void:
	var is_me: bool = change.by == Session.me
	if change.do == "ate_together":
		if is_me:
			around.news.say(Energy.TOGETHER_WORDS % change.with, 6.0)
		return
	folks.reach_for(change.by)
	if change.do == "eaten" and change.maker != "":
		var item := Things.some(change.item, 1).trim_prefix("1 ")
		if is_me:
			around.news.say(Energy.ATE_THEIRS % [change.maker, item], 5.0)
		elif change.maker == Session.me:
			around.news.say(Energy.ATE_YOURS % [change.by, item], 5.0)


# However it was I got up, even with nothing said about it, as when I'm taken home.
func _up_from_the_dark() -> void:
	_is_out_in_dark = false
	around.news.clear()
	hud.gloom.snap(Gloom.of(Session.state, Session.me))


# How many steps' walk it is to each tile round a friend who's passed out in the dark (see Mine.steps_from), or {} if they haven't.
func steps_round(friend: String) -> Dictionary:
	var person: Dictionary = Session.state.people[friend]
	if not Rescue.is_from_dark(person):
		return {}
	var now := [person.out.at, Mine.floors, Mine.which]
	if _steps_round.get(friend, {}).get("for") != now:
		_steps_round[friend] = {"for": now, "steps": Mine.steps_from(Vector2i(person.out.at.floor()), Gloom.COMES_FROM)}
	return _steps_round[friend].steps


# How far it is for me to walk to them, or Mine.FAR if I'm not down in the tunnels or it's too far to go.
func steps_to_friend(friend: String) -> int:
	return steps_round(friend).get(Vector2i(folks.spot.floor()), Mine.FAR) if Mine.is_underground(folks.spot) else Mine.FAR


# Wal, telling me about the mine: a talk like any other, once he's walked up to the rocks and I'm not in the middle of something. If I leave it
# halfway that's enough of it. If it strikes three it stops too, but the host turns mine_told down by then, so he tells me again next time.
func _step_wal(delta: float) -> void:
	if Homestead.where_of(Session.state, Session.me) != Mine.IN_MINE or Finding.is_on(Session.state):
		_stop_wal()
		_wal.put_away()
		return
	if not mine_hands.is_in():
		return
	if _wal_talk != 0:
		if not _is_with_wal():
			_stop_wal()
		else:
			_wal.is_at_rocks = talk.line_now().get("at_rocks", false)
	elif _wal.is_ready(folks.spot) and panel == null and talk == null and around.arrival == null and _wheel == null and not map.visible \
			and around.showing == "" and not around.has_menu() and not around.notice.visible and not _is_down():
		mine_hands.let_go()
		start_talk(_wal.lines(), false, Looks.filled(WalScene.LOOK))
		_wal_talk = talk.get_instance_id()
	_wal.step(delta, folks.spot)


func _is_with_wal() -> bool:
	return talk != null and talk.get_instance_id() == _wal_talk


# Whether there was any more of it to hear.
func _stop_wal() -> bool:
	if _is_with_wal():
		end_talk()
	_wal_talk = 0
	if not _wal.is_telling():
		return false
	_wal.stop_telling()
	Session.ask("mine_told")
	return true


# What Session says.

func _on_joined(spot: Vector2, facing: float) -> void:
	# Dots are for what opened while playing this game.
	BuildTray.dots.clear()
	guide_card.forget()
	deeds_card.forget()
	_nudges.start_again()
	empty()
	# Everyone joins at the stop, with the camera where I keep it.
	_draw_stop()
	screen.turn_to(_wanted_turn)
	_draw_whole_place()
	folks.enter(spot, facing)
	around.arrive()
	found_view.start()
	_orders_are_old = true


# Whether the stop's on screen: I'm there, or in the cab leaving it or coming back. Otherwise it's the town or the mine.
func is_at_stop() -> bool:
	return folks.place == Town.STOP


# Everything at the stop drawn afresh from Session.state, as on joining and on coming home.
func _draw_stop() -> void:
	var state := Session.state
	_soil_tiles = -1
	shown = state
	for part in _stop_parts():
		part.visible = true
	# Parked cars are never in the road's news, only in the land. After empty(), which takes everything off the road.
	_highway.show_parked(state.get("in_spaces", {}), state.builds)
	if _around_number != state.number:
		_around_number = state.number
		_wild.grow_around(state.number)
	_wild.show_all(state.wild)
	_fields.show_all(state.soil, state.day, state)
	_builds.show_all(state.builds)
	_strings.show_all(state)
	_signs_are_old = true
	_walls_are_old = false
	_land_sounds.clear()
	_houses.show_all(state)
	_turf.show_all()
	_keep_goods_clear()
	hands.pieces_changed()
	_wishes.show_all(state.wanted)
	_move_looks.show_all(state)
	_no_parking.show_marks(state.get("no_parking", {}))
	_orders_are_old = true


# All of the place that's on the map, drawn once where nobody sees it: behind the loading screen, or in the cab's black. The first time
# everything's drawn takes a moment, and it'd be as the map opened.
func _draw_whole_place() -> void:
	var where := folks.place
	if where == Mine.IN_MINE:
		map.paint_ahead(folks.spot)
		return
	screen.rests = false
	screen.look_from_above(BigMap.whole_tile(where, get_window().size), BigMap.TURNS[where])
	var middle := BigMap.area_of(where).get_center()
	screen.look_at_spot(Vector3(middle.x, EYE_HEIGHT, middle.y))
	screen.ready_indoor_rain()
	RenderingServer.force_draw(false)
	screen.look_from_above(0.0)


# What's only at the stop, hidden while I'm in town or the mine.
func _stop_parts() -> Array:
	return [_land, _turf, _wild, _fields, _strings, _wishes, _move_looks, _highway, _no_parking]


# I've come to the stop, town or the mine: whatever I was at puts itself away, and the place is drawn by the stop's own Houses
# and Builds, with the town's ground and people round it in town, and MineLook in the mine.
func show_place(where: String) -> void:
	places_shown += 1
	build_mode.close()
	map.close()
	close_panel()
	close_wheel(false)
	end_talk()
	hands.stop()
	_to_bed = null
	_picking_post = ""
	worker.take_over()
	_radios.stop_all()
	_hiding.clear()
	_overlay.clear()
	forget_cabs_at(_cabs_seen, where)
	if where != Town.IN_TOWN:
		_leave_town()
	if where != Mine.IN_MINE:
		_leave_mine()
	if where == Town.STOP:
		_draw_stop()
	else:
		for part in _stop_parts():
			part.visible = false
		_highway.clear()
		shown = Mine.layout() if where == Mine.IN_MINE else Town.layout()
		_houses.show_all(shown)
		_builds.show_all(shown.builds)
		_land_sounds.clear()
	if where == Town.IN_TOWN:
		_town.show_street(Town.street())
		_town.dress_up(Christmas.is_on(Session.state))
		_town_folk.arrive()
	elif where == Mine.IN_MINE:
		_mine_turn = Mine.TURN
		_mine_look.arrive([_mine_spot()])
		_dig_look.visible = true
	_houses.look_in_front()
	screen.turn_to(_shown_turn())
	_draw_whole_place()
	_look_at_middle()


func _leave_town() -> void:
	_town.visible = false
	_town_folk.leave()


func _leave_mine() -> void:
	_mine_look.leave()
	_dig_look.visible = false
	if _sky.underground > 0.0:
		_sky.underground = 0.0
		_sky.step(0.0)
	screen.edge_people([], 0.0)
	_radios.music.go_under(false, false)
	mine_hands.let_go()


# What I'd seen of the cabs in a place, from before I was last away from it: where each was heading and when it would clear,
# which only the place's own frames bring up to date. Anything kept by a cab and a time (with "@"), such as my own ride's, stays.
static func forget_cabs_at(seen: Dictionary, where: String) -> void:
	for key: String in seen.keys():
		if not "@" in key and ":%s:" % where in key:
			seen.erase(key)


# The camera's turn, as shown: the one I keep for the stop, half a turn round in town, or the mine's own.
func _shown_turn() -> int:
	if folks.place == Mine.IN_MINE:
		return _mine_turn
	return posmod(_wanted_turn + (TOWN_TURN if folks.place == Town.IN_TOWN else 0), Iso.TURNS)


# In town, once a frame: the neon, the verandahs over me, the town's people about their day and the keepers saying hello, and
# boots on the town's ground. may_make is whether a shape may be made this frame. Once the shops shut, no hello hangs on.
func _step_town(delta: float, may_make: bool) -> void:
	_town.dress_up(Christmas.is_on(Session.state))
	_town.step(folks.spot, _sky.lamps(), map.lifts_roofs())
	for hello in _town_folk.step(delta, folks.spot, CabLook.view_now(Session.state, _since_clock), may_make):
		_overlay.say_over(hello[0], hello[1])
	if not Town.is_open(Session.state.hour):
		for id in TownFolk.KEEPERS:
			_overlay.forget(id)
	_land_sounds.step_in_town(delta, _weather, _shut)


# In the mine, once a frame.
func _step_mine(delta: float) -> void:
	_step_mine_dark(delta)
	_step_mine_marks()


# The rock, how dark it is where I am, a faint line round everyone in it, and what's heard. The first time I'm in the dark I'm told
# there's a setting for it.
func _step_mine_dark(delta: float) -> void:
	var me := _mine_spot()
	var others := folks.places()
	others.erase(Session.me)
	# Whoever's come to find me's one of us too.
	var finder := _finder_look.beam()
	var us: Array = [me] + ([] if finder.is_empty() else [finder.at]) + others.values()
	_mine_look.step(delta, us)
	_mine_look.shine(me, folks.facing, Session.state.people[Session.me].get("light_on", false))
	var dark := _mine_look.underground
	screen.edge_people(us, dark)
	var is_under := Mine.is_underground(me)
	_radios.music.go_under(is_under, is_under and MineLook.is_past_lamps(folks.spot))
	_land_sounds.step_in_mine(delta, Session.state.hour, _weather, dark)
	if dark >= 1.0 and not _has_looked_told:
		_has_looked_told = true
		if not _sky.is_brighter and not ViewSettings.load_told_of_dark(settings_path):
			ViewSettings.save_told_of_dark(settings_path)
			around.news.say(TOO_DARK, 8.0)


# The tile of rock I mean, or where the lantern in my hand would go.
func _step_mine_marks() -> void:
	var marks := mine_hands.marks()
	_dig_look.show_mark(marks[0], marks[1])
	var landing := mine_hands.landing_mark()
	_mine_look.landings.show_ghost(landing[0], landing[1])


# A swing of mine's landed on the rock. My friends' come with the host's word that they have.
func _on_struck(what: Dictionary, is_hard: bool) -> void:
	if is_hard:
		_dig_look.clang(what.cell, what.side)
	else:
		_dig_look.hit(what.cell, what.side, Mine.kind(what.cell), Session.state.mine.hits.get(what.cell, 0))
	_mine_look.fallen.shake(what.cell)


# What's happened at the mine that everyone's told, wherever they are, or that's only for me.
func _mine_news(change: Dictionary) -> void:
	var is_there := folks.place == Mine.IN_MINE
	var by := "You" if change.get("by", "") == Session.me else str(change.get("by", ""))
	match change.get("did", ""):
		"dig":
			if is_there and Mine.is_fallen(change.key) and change.value == Picks.CRACKED:
				around.news.say(DigHands.CRACKED, 7.0)
		"dug":
			if change.get("opens", false):
				around.news.say(DigHands.MINE_OPEN, 9.0)
			elif is_there and change.get("was", Hill.FLOOR) == Hill.FALLEN and not Mine.mouth().all(Mine.is_floor):
				around.news.say(DigHands.ROCKS_LEFT[Mine.mouth().filter(Mine.is_fallen).size()], 6.0)
		"lamp":
			if is_there:
				Sounds.hear_at("put_wood", Mine.MOUTH_LAMP, 0.7, 1.4)
				folks.reach_for(change.by)
		"cart":
			if is_there:
				Sounds.hear_at("crumble", Rect2(Mine.CART).get_center(), 0.5, 1.4)
				folks.reach_for(change.by)
				if by != "You":
					around.news.say(DigHands.CART_EMPTIED % by, 5.0)
		"metal":
			if change.key == Metals.IRON:
				around.news.say(Metals.HOME % by, 10.0)
			elif change.key == Metals.PICKAXE:
				around.news.say(Metals.MADE, 9.0)
		"coal":
			if is_there:
				_mine_look.coal.hop()
				Sounds.hear_at("put_stone", Vector2(change.value.at) + Vector2.ONE * 0.5, 0.5, 1.2)
				if change.has("paid"):
					around.news.say(CoalCart.IS_FULL % CoalCart.LUMPS, 5.0)
				elif change.by == Session.me:
					_overlay.float_up(CoalCart.ITEM, "%d of %d" % [change.value.in, CoalCart.HOLDS], Vector2(change.value.at) + Vector2.ONE * 0.5)
		"landing":
			around.news.say(Landings.BUILT % [by, Landings.steps_in(Session.state, change.key)], 8.0)
			if is_there:
				folks.reach_for(change.by)
		"gets_in":
			if is_there:
				folks.reach_for(change.by)
		"sets_off":
			if is_there:
				Sounds.hear_at("ore_cart", Landings.cart_at(Session.state, change.key), 1.0)
		"winding":
			around.news.say(Winding.FOUND % [by, Mine.steps_out(change.value.at)], 12.0)
		"wheel":
			if is_there and change.by != Session.me:
				folks.reach_for(change.by)
			if is_there and change.lamp:
				_overlay.float_up(Lanterns.ITEM, Winding.LAMP_UP % [Winding.lamps_up(change.value), Winding.LAMPS], Winding.middle_of(change.value.at))
		"wound":
			around.news.say(Winding.WORKS, 10.0)
		"left":
			around.news.say(CrewHook.YOU_LEFT if by == "You" else CrewHook.LEFT % [change.by, Picks.metal(change.item)], 6.0)
			if is_there:
				folks.reach_for(change.by)
		"had":
			if by == "You":
				around.news.say(CrewHook.IS_YOURS, 6.0)
			if is_there:
				folks.reach_for(change.by)
		"lent":
			var loan: Dictionary = change.value
			if loan.by == Session.me:
				around.news.say(CrewHook.TOOK % loan.of, 8.0)
			elif is_there:
				around.news.say(CrewHook.FRIEND_TOOK % [loan.by, loan.of], 5.0)
			if is_there:
				folks.reach_for(loan.by)
		"back":
			if change.from == Session.me and change.is_owner_here:
				around.news.say(CrewHook.BACK_HOME % change.of, 8.0)
			elif is_there and not change.is_owner_here:
				around.news.say(CrewHook.IS_BACK % change.of, 5.0)


# The hill's been dug, or a lantern's been lit, gone up or come down.
func _hill_changed(change: Dictionary) -> void:
	_mine_look.heard(change)
	if folks.place != Mine.IN_MINE or not change.has("by"):
		return
	if change.has("gone") and change.breaks_in > 0:
		_dig_look.broke_into(Rect2(Deposits.tiles(change.gone, change.was)).get_center())
		around.news.say(DigHands.broke_in(change.by, change.breaks_in, change.into), 6.0)
	if not change.has("key"):
		return
	var cell: Vector2i = change.key
	if change.did in ["dig", "dug"] and change.by != Session.me:
		folks.land(change.by)
		var spot: Variant = folks.spot_of(change.by)
		if change.did == "dig" and spot != null:
			_dig_look.hit(cell, DigLook.side_from(cell, spot), Mine.kind(cell), change.value)
			_mine_look.fallen.shake(cell)
	if change.did == "dug":
		_dig_look.dug(cell, change.was, change.breaks_in)
		if change.breaks_in > 0:
			around.news.say(DigHands.broke_in(change.by, change.breaks_in, change.into), 6.0)
	elif change.did in ["hung", "taken", "lit"]:
		folks.reach_for(change.by)


# While my light's lit I face what the mouse is on, rock or ground, standing or walking. With the mouse on anything else I stay facing
# the way I was, and after a moment of that, walking turns me as it does without a light. With the wedges out I face the deposit. In the
# mine without a light, I still turn to the mouse, but only standing.
func _aim_light(delta: float) -> void:
	folks.has_light_out = not panel is WedgeStrip and _can_aim_light()
	var lit_spot: Variant = _light_spot() if folks.has_light_out else null
	_off_spot_for = 0.0 if lit_spot != null else _off_spot_for + delta
	folks.aims_light = folks.has_light_out and _off_spot_for < OFF_SPOT_SECONDS
	if panel is WedgeStrip:
		folks.look_towards(MineHands.middle_of(panel.first), delta)
		_strike_wedges(delta)
	elif folks.has_light_out:
		# What I'm swinging at, or picking by hand, turns me itself.
		if lit_spot != null and folks.work == "" and not hands.is_at_it:
			folks.aim_at(lit_spot, delta)
	elif folks.place == Mine.IN_MINE and folks.can_walk() and folks.walking_keys() == Vector2.ZERO and folks.work == "" and _has_mouse() and get_viewport().gui_get_hovered_control() == null:
		folks.look_towards(_mine_look.under(screen.line_through(_pointer)), delta)


# Where the mouse points my light, or null while it's on something that isn't there to be lit: a panel, the hotbar, a list, me, or the
# ground right by my feet.
func _light_spot() -> Variant:
	if not _has_mouse() or get_viewport().gui_get_hovered_control() != null:
		return null
	var is_in_mine := folks.place == Mine.IN_MINE
	var at: Vector2 = _mine_look.under(screen.line_through(_pointer)) if is_in_mine else hands.ground_under.call(_pointer)
	# Close to a wall I'm drawn over part of it, and rock behind me is still what's pointed at.
	if hands.is_on_me() and not (is_in_mine and Mine.is_rock(Vector2i(at.floor()))):
		return null
	return at if at.distance_to(folks.spot) > Folks.AIMS_NEAR else null


# With my light out, F is for what I point at, or else for what I walked up to. Another thing has to be there two looks running before
# it takes over, so a sweep of the mouse flashes nothing up. F and its hint both go by folks.f_way, so they always agree.
func _pick_f_way(delta: float) -> void:
	if not folks.has_light_out:
		folks.f_way = folks.facing
		_f_next = []
		return
	_until_f_look -= delta
	# Holding F, it stays what it went down on, wherever the mouse goes.
	if _until_f_look > 0.0 or panel != null or not f_hold.is_empty():
		return
	_until_f_look = F_LOOKS_EVERY
	var was := folks.f_way
	var now := _f_finds(was)
	var pointed := now if is_equal_approx(was, folks.facing) else _f_finds(folks.facing)
	var way := folks.facing
	var next := pointed
	if not _is_ahead(pointed, folks.facing):
		var walked := _f_finds(folks.walked)
		if _is_ahead(walked, folks.walked) or pointed.is_empty() and not walked.is_empty():
			way = folks.walked
			next = walked
	folks.f_way = way if now.is_empty() or next == now or next == _f_next else was
	_f_next = next


# What F would be for with me facing this way: [what, which], or [] for nothing. What's in the mine goes by my light alone.
func _f_finds(way: float) -> Array:
	folks.f_way = way
	var customer := _customer_to_serve()
	if customer != 0:
		return ["customer", customer]
	if hands.can_hop_in():
		return ["cab", 0]
	var in_town := town_hands.target()
	if in_town.has("cab"):
		return ["rank", 0]
	if in_town.has("display"):
		return ["display", in_town.display]
	var seat := hands.seat_beside()
	var id := seat if seat != 0 else hands.usable()
	return ["build", id] if id != 0 else []


# Whether that's really in front of someone facing this way, and not just near enough to reach: a step that way gets me closer to it.
func _is_ahead(found: Array, way: float) -> bool:
	if found.is_empty():
		return false
	var step := folks.spot + Vector2.from_angle(way) * TownHands.AHEAD
	match found[0]:
		"build":
			var box := Plot.box_of(Session.state.builds[found[1]])
			return box.far_from(step) <= box.far_from(folks.spot)
		"display":
			var area := Town.area_of(Town.layout().builds[found[1]])
			return Plot.far_from(step, area) <= Plot.far_from(folks.spot, area)
		"rank":
			return Taxi.rank_box().far_from(Town.to_sim(step)) <= Taxi.rank_box().far_from(Town.to_sim(folks.spot))
	return true


# Whether my light's lit and nothing I'm doing says which way I face: a seat, bed, a friend over my head, or being over theirs.
func _can_aim_light() -> bool:
	var me: Dictionary = Session.state.people[Session.me]
	if not me.get("light_on", false) or not Homestead.has_flashlight(me):
		return false
	return not build_mode.is_on and not worker.is_working() and _to_bed == null and not folks.is_seated() \
		and not folks.is_asleep() and not folks.is_riding() and not Larks.is_busy(Session.state, Session.me)


# While I'm striking wedges, my character's at it with a hammer, for everyone to see, and it comes down as mine does.
func _strike_wedges(delta: float) -> void:
	if not panel.is_busy():
		return
	folks.work = Things.HAMMER
	folks.pace = Digging.BLOW_EVERY
	if panel.since_blow() <= delta:
		folks.land_mine()


# Something's open to build: everyone's told, and its tab gets a dot until someone looks. Nodes of the tree that open, and
# a new chapter, are said too.
func _heard_unlock(change: Dictionary) -> void:
	tray.heard_unlock(change.news)
	var nodes: Array = change.get("nodes", []).filter(func(node): return not node in change.get("free", []))
	if not nodes.is_empty() and not change.get("quiet", false):
		around.news.say("Research done: %s" % Things.names(nodes.map(func(node): return Unlocks.node_name(node))), 6.0)
	var named := []
	# An older stop may have one as big as that already.
	var has_bigger: bool = Water.CORRUGATED in change.news and not Water.next_size(Session.state).is_empty()
	for what: String in change.news:
		if what == Water.CORRUGATED and not has_bigger:
			continue
		var name := PieceKinds.shape_name(what)
		if not name in named:
			named.append(name)
	if named.size() == 1:
		around.news.say("%s %s open now" % [named[0], "are" if named[0].ends_with("s") else "is"], 6.0)
	elif not named.is_empty():
		around.news.say("Open now: %s" % Things.names(named), 6.0)
	if has_bigger:
		around.news.say(BIGGER_TANK, 6.0)
	if change.chapter > change.from:
		around.news.say("%s begins" % Unlocks.chapter_name(change.chapter), 8.0)
		# Not with that many already, from before there was a limit.
		if not Staff.is_full(Session.state):
			around.news.say("There's room for %d on staff now" % Staff.most(Session.state), 6.0)


# A deed reached a tier, and everyone's told what it paid the stop.
func _heard_tiers(change: Dictionary) -> void:
	var deeds: Array = change.tiers.keys()
	var paid := "%d point%s to spend in Research" % [change.paid, "" if change.paid == 1 else "s"]
	if deeds.size() == 1:
		var tiers: Array = Unlocks.TIERS.get(deeds[0], ["", []])[1]
		var at: int = clampi(change.tiers[deeds[0]], 1, maxi(tiers.size(), 1))
		around.news.say("%s: %s" % [Unlocks.asks(Session.state, [deeds[0], tiers[at - 1]]) if not tiers.is_empty() else deeds[0], paid], 6.0)
	else:
		around.news.say("%d deeds done: %s" % [deeds.size(), paid], 6.0)


# Someone else has put points in or taken them out. Research done says it by itself.
func _heard_chip(change: Dictionary) -> void:
	if change.by == Session.me or Session.state.nodes.has(change.node) or Unlocks.chipped_in(Session.state, change.node) >= Unlocks.cost(change.node):
		return
	var many := absi(change.many)
	around.news.say((PUT_IN if change.many > 0 else TOOK_OUT) % [change.by, many, "" if many == 1 else "s", Unlocks.node_name(change.node)], 5.0)


func _on_changed(change: Dictionary) -> void:
	if change.do == "clock":
		_since_clock = 0.0
	# I've been sent somewhere: into the cab, to town or home. I'm put down where I landed, and the place changes on screen,
	# unless the ride's already drawn it (see _show_cab).
	if change.do == "person" and change.get("name") == Session.me and Session.state.people.has(Session.me):
		var me: Dictionary = Session.state.people[Session.me]
		if me.get("moves", 0) != folks.moves:
			var was := folks.place
			var landed: Vector2 = me.landed if me.get("landed") is Vector2 else folks.to_sent(folks.spot)
			folks.go_to_place(Homestead.where_of(Session.state, Session.me), landed, me.get("moves", 0))
			if folks.place != was:
				show_place(folks.place)
			elif was == Mine.IN_MINE and not _was_in_cab:
				_come_out_of_cart()
	var is_here := is_at_stop()
	if change.do == "tutorial":
		var words := guide_card.heard(change)
		if words != "":
			around.news.say(words, 4.0)
	if change.do == "farmer":
		_heard_farmer(change)
	if change.do == "passerby" and change.has("name"):
		around.news.say(PASSERBY_HERE % Names.first_of(change.name), 7.0, News.INFO)
	if change.do == "unlock" and _nudges.opened() != "":
		around.news.say(Perks.pick_words(Session.state, Whose.id_of(Session.state, Session.me)), 8.0)
	if change.do == "unlock":
		_heard_unlock(change)
	if change.do == "cleared_plans" and Session.me in change.whose:
		var many: int = change.whose[Session.me]
		around.news.say("%s cancelled %s" % [change.by, "a plan of yours" if many == 1 else "%d of your plans" % many], 4.0)
	if change.do == "tiers":
		_heard_tiers(change)
	if change.do == "chip":
		_heard_chip(change)
	if change.do in ["deeds", "build", "piece", "unlock", "tiers", "chip", "points", "seen", "crew_days"] or change.do == "mine" and change.field == "heard":
		tray.deeds_changed()
		_alerts_are_old = true
	if change.do in ["seeds_low", "morning"]:
		_alerts_are_old = true
	# Only what the selection card reads: what can take away what's picked out, moves, and me, for reach.
	if change.do in Hands.TAKES_AWAY or change.do == "person" and change.get("name") == Session.me:
		_card_is_old = true
	_tray_is_old = true
	worker.heard(change, build_mode.is_on)
	Hands.heard(change)
	if change.do == "placed" and change.get("is_new", false) or change.do == "tap" and change.is_last:
		_till_up(change.id)
		_pile_up(change.id)
	if is_here:
		_land_sounds.hear(change)
		_move_looks.heard(change, Session.state)
	if drag.waits and change.do == "person" and change.name == Session.me:
		drag.settle_after_glide()
	if change.do in ["meal_order", "meal_orders"]:
		_orders_are_old = true
	if change.do == "mine" and folks.place == Mine.IN_MINE:
		if change.get("did", "") in ["strike", "collect", "collected"]:
			folks.land(change.by)
	if change.do == "finding" and not change.scenes.is_empty():
		_finding_starts(change.scenes)
	if change.do == "mine":
		_mine_news(change)
		_hill_changed(change)
		mine_hands.heard(change)
	if is_here and change.do in IN_PICTURE:
		_stop_picture.change()
	# While I'm away, what only draws the stop waits until I'm home (see _draw_stop): each kind in STOP_DRAWN is skipped. Any other
	# kind below that touches the stop's drawing or its spots checks is_here itself.
	if is_here or not change.do in STOP_DRAWN or _is_town_talk(change):
		match change.do:
			"wild":
				_wild.change(change.cell)
				_turf.changed([change.cell])
				folks.ground_changed()
			"soil":
				_fields.change(change.cell)
				_turf.changed([change.cell])
				_houses.ground_changed()
				_soil_tiles = Session.state.soil.size()
			"garden":
				var soils: Dictionary = change.soil
				for cell: Vector2i in soils:
					_fields.change(cell)
				_turf.changed(soils.keys())
				# Watering and picking leave the same tiles dug.
				if _soil_tiles != Session.state.soil.size():
					_houses.ground_changed()
				_soil_tiles = Session.state.soil.size()
				# Rain or a sprinkler changed how full they are.
				var tanks: Dictionary = change.tanks
				for id: int in tanks:
					_builds.change(id)
			"rain":
				_builds.change(change.id)
			"tended":
				if change.by != Session.me or not change.does in Farming.DIGS:
					folks.reach_for(change.by)
				if change.by == Session.me:
					_float_goods(change.gives, Vector2(change.cell) + Vector2.ONE * 0.5, change.by, true, change.get("grades", {}))
			# A row watered, or a can filled or poured out. The ground and the tank have their own changes.
			"watered", "poured":
				folks.reach_for(change.by)
			"eaten", "drank", "ate_together":
				_heard_food(change)
			"ordered":
				var business: Dictionary = Pages.BUSINESSES[change.from]
				if change.get("staff", false):
					around.news.say("Staff ordered seeds: $%d" % change.paid, 5.0)
				elif change.by != Session.me:
					around.news.say("%s ordered from %s for $%d" % [change.by, business.name, change.paid], 5.0)
				# The morning card says so itself, and this would be behind it.
				elif around.showing != "morning":
					around.news.say("%s: %s" % [business.short, business.righto], 5.0)
			"called_off":
				around.news.say("The order from %s is off. $%d came back" % [Pages.BUSINESSES[change.from].name, change.paid], 5.0)
			"knocked":
				if change.by == Session.me:
					end_talk()
					close_panel()
					close_wheel(false)
					hands.stop()
				else:
					around.news.say("%s got hit by a car! An ambulance is coming" % change.by, 6.0, News.WARNING)
			"passed_out":
				_heard_passed_out(change)
			"came_to":
				_heard_came_to(change)
			"nudged":
				if change.name == Session.me:
					folks.nudge(change.to)
			"lark":
				if change.what == "up" and Session.me in [change.name, change.by]:
					end_talk()
					close_panel()
					close_wheel(false)
					map.close()
					hands.stop()
					take_over()
					_to_bed = null
					_has_let_go = false
					_wriggled = 0.0
			"came_round":
				if change.paid > 0:
					_overlay.float_up("coin", "-$%d" % change.paid, change.at)
				if change.by == Session.me:
					start_talk(Chats.call_out(change.get("talk", 0), change.paid, change.get("is_again", false)), false)
				elif change.paid > 0:
					around.news.say("%s is all right. The ambulance cost $%d" % [change.by, change.paid], 5.0)
			"delivered":
				var buyers: Array = change.get("buyers", [])
				var came := "The things from town for %s are here" % TownWords.names(buyers) if change.from == TownTrade.FROM and not buyers.is_empty() else "Your delivery from %s is here" % Pages.BUSINESSES[change.from].name
				around.news.say("%s. Click the pallet by the highway to unpack it" % came, 8.0)
			"water_came":
				_heard_water(change)
			"bigger_tank":
				if Session.state.builds.has(change.id):
					around.news.say("%s put in a %s" % ["You" if change.by == Session.me else change.by, Water.tank_name(Session.state.builds[change.id]).to_lower()], 5.0)
			"woke":
				if change.name == Session.me:
					around.news.say("You're up. It's %s" % Day.words(change.hour), 5.0)
			"taxi":
				_heard_taxi(change)
			"put_off":
				around.news.say(change.why, 8.0, News.WARNING)
			"no_parking":
				_no_parking.show_marks(Session.state.no_parking)
			"in_space":
				_highway.show_parked(Session.state.in_spaces, Session.state.builds)
			"build":
				_soil_tiles = -1
				# It goes on top of any soil there.
				if change.build != null:
					for cell in Plot.cells_of(change.build):
						_fields.change(cell)
				var under := _builds.cells_under(change.id)
				var was_pile := _builds.is_pile(change.id)
				_builds.change(change.id)
				# Not every time something's put on a shelf.
				if _builds.cells_under(change.id) != under:
					_turf.changed(under + _builds.cells_under(change.id))
					_goods_are_old = _goods_are_old or was_pile or _builds.is_pile(change.id)
				_strings.post_changed(change.id)
				_signs_are_old = true
				folks.build_changed(change.id, change.build)
				if panel != null and panel.get("id") == change.id and change.build == null:
					close_panel()
			"string":
				_strings.change(change.id)
				hands.string_changed(change.id)
			"piece":
				_soil_tiles = -1
				if change.get("moved", false):
					_walls_are_old = true
				else:
					_houses.change()
					_strings.walls_changed()
				if Edges.is_cell(change.at):
					_fields.change(Edges.cell_of(change.at))
					_turf.changed([Edges.cell_of(change.at)])
				hands.pieces_changed()
				# A floor's in nobody's way.
				if Edges.is_edge(change.at):
					folks.ground_changed()
			"plans":
				_houses.change()
			"rest_open", "called", "sign_letters", "promotes", "promo_lit":
				_signs_are_old = true
			"zone", "zone_name", "zone_cells", "kept_out", "field", "field_name", "field_grows", "field_stand_in", "field_cells":
				var line := zone_line(change, Session.me)
				if line != "":
					around.news.say(line, 4.0)
			"present":
				var line := present_line(change, Session.me)
				if line != "":
					around.news.say(line, 5.0)
				if change.did == "open" and change.who == Session.me and is_at_stop():
					_overlay.float_up(change.item, "+%d" % change.many, folks.spot)
				if is_at_stop():
					folks.reach_for(change.who)
			"late_christmas":
				around.news.say((Christmas.CALLED % [change.by, Seasons.words(change.day)]) if change.day > 0 else Christmas.CALLED_OFF % change.by, 6.0)
			"seed_orders":
				if change.by != Session.me:
					around.news.say(("%s let staff order seeds" if change.is_on else "%s stopped staff ordering seeds") % change.by, 4.0)
			"till_changed":
				var line := till_line(change, Session.me)
				if line != "":
					around.news.say(line, 4.0)
			"till_named":
				if change.by != Session.me:
					around.news.say("%s renamed %s to %s" % [change.by, change.from, change.to], 4.0)
			"shop":
				_signs_are_old = true
				if change.by != Session.me:
					around.news.say("%s %s the whole stop" % [change.by, "closed" if change.is_closed else "opened"], 4.0)
			"wanted":
				_wishes.change(change.id)
			"roof", "unroof":
				# The rain does or doesn't reach the soil under it now.
				var cells: Array = change.cells
				for cell: Vector2i in cells:
					_fields.change(cell)
				# A roof that went with a planned move was nobody's work just now.
				if change.get("moved", false):
					_walls_are_old = true
				else:
					_houses.change()
					folks.reach_for(change.by)
					_float_goods(change.gives, Vector2(change.at) + Vector2.ONE * 0.5, change.by)
			"piece_removed":
				folks.reach_for(change.by)
				_float_goods(change.gives, Edges.middle(change.at), change.by)
			"person":
				folks.change(change.name)
			# Whatever was kept under the old name goes. The next change about them shows them again.
			"renamed":
				folks.forget(change.from)
				_hiding.forget(change.from)
				_overlay.forget(change.from)
				if talk != null:
					talk.renamed(change.from, change.to)
			"hit":
				_show_hit(change)
			"tap":
				folks.land(change.by)
				_builds.tap(change.id)
			"move_tap":
				folks.land(change.by)
			"move_off":
				around.news.say(Shifting.OFF % change.of, 5.0, News.WARNING)
			"started":
				if change.id == 0:
					folks.reach_for(change.by)
				elif Session.state.builds.has(change.id):
					folks.craft(change.by, change.item, Plot.middle_of(Session.state.builds[change.id]))
			"made":
				_show_made(change)
				if panel is BenchStrip:
					panel.made(change)
				folks.please(change.who)
			"oven":
				folks.reach_for(change.by)
				# Whoever put it in hears how it went too.
				if change.did == "take" and Session.me in [change.by, change.get("in_by", "")]:
					_overlay.float_up(change.item, "+%d%s" % [change.many, Trades.after(change.get("grade", 0))], change.at, -1, true, change.by == Session.me)
			"milled":
				folks.reach_for(change.by)
				if panel is MillStrip and change.id == panel.id and change.by == Session.me:
					panel.milled()
			"scrap_left":
				if change.is_first:
					around.news.say(Scrap.LEFT % [Scrap.KINDS[change.kind].some, change.from], 5.0)
			"scrapped":
				folks.reach_for(change.by)
				if change.by == Session.me:
					_overlay.float_up(change.item, "+%d" % change.many, change.at, -1, true, true)
					if panel is ScrapStrip and change.id == panel.id:
						panel.scrapped(change.n, change.many)
			"furnace":
				if change.did in ["load", "take", "break"]:
					folks.reach_for(change.by)
				elif change.did == "pour":
					var whose := Miners.poured_words(Session.state, change)
					if whose != "":
						_overlay.float_up(change.item, whose, change.at)
				if change.by == Session.me:
					if change.did in ["take", "break"]:
						_overlay.float_up(change.item, "+%d" % change.many, change.at, -1, true, true)
					if panel is FurnaceStrip and change.id == panel.id:
						panel.worked(change.did, change.many)
					if change.did == "break":
						var after := Sharpening.after(Session.state, Session.me, change.item)
						if panel is FurnaceStrip and change.id == panel.id:
							panel.say(after, 8.0)
						else:
							around.news.say(after, 6.0)
			"sharpened":
				folks.please(change.by)
				if change.by == Session.me:
					_overlay.float_up(change.item, "Sharp!", change.at)
					if panel is AnvilStrip and change.id == panel.id:
						panel.sharpened(change.item)
				else:
					around.news.say(Sharpening.DONE % [change.by, Bronze.a_tool(change.item)], 5.0)
			"shaped":
				folks.reach_for(change.by)
				if change.by == Session.me:
					_overlay.float_up(change.item, "+%d" % change.many, change.at, -1, true, true)
					if panel is PrepStrip and change.id == panel.id:
						panel.pastry_made(change.item, change.many)
			"found_pastry":
				var pairing := Pastries.parts_of(change.item)
				around.news.say("%s found a %s: %s" % [change.by, "loved pairing" if Pastries.pairing(pairing.shape, pairing.fillings) == Pastries.LOVED else "classic pairing",
					Things.ITEMS[change.item].one], 5.0)
				if panel is PrepStrip:
					panel.pastry.refresh()
			"placed", "hung":
				folks.reach_for(change.by)
				if change.do == "hung":
					hands.string_hung(change)
			"sale":
				# Someone who put nothing in the honesty box gets no coin.
				var tip: int = change.get("tip", 0)
				if change.paid > tip:
					_overlay.float_up("coin", "+$%d" % (change.paid - tip), change.at)
				if tip > 0:
					_overlay.float_up("coin", "+$%d tip" % tip, change.at)
				if is_here:
					folks.please_near(change.at)
			"says":
				_overlay.say_over(change.id, change.words)
			"nadine":
				_hear_of_nadine(change)
			"chat":
				if change.by == Session.me:
					start_talk(change.lines, false, _highway.look_of(change.id), change.id)
			"call":
				if change.by == Session.me:
					start_talk(change.lines, false, Known.look_of(Session.state, change.id, Phone._kind_of(Session.state, change.id)))
					# Finishing the call puts me back on the phone, after the talk has gone. Being called away doesn't.
					talk.finished.connect(func(): toggle_phone(PhonePanel.CONTACTS))
			"drove_by":
				if change.by == Session.me:
					var words := Phone.DROVE_BY_PARK if change.get("why", "") == "park" else Phone.DROVE_BY
					around.news.say(words % RestTalk.name_of(Session.state, change.id), 5.0)
			"contact":
				if change.by == Session.me and not change.contact.is_empty():
					around.news.say("%s's number is in your phone." % RestTalk.name_of(Session.state, change.id), 5.0)
			"chat_line":
				var head: Variant = _highway.above(change.id)
				if change.by != Session.me and head != null and folks.spot.distance_to(Vector2(head.x, head.z)) <= RestTalk.HEARS_WITHIN:
					_overlay.say_over(change.by if change.is_me else change.id, change.words)
			"staff":
				if change.staff.is_empty():
					around.news.say("%s isn't working here any more." % change.name, 5.0)
				elif change.get("is_new", false):
					around.news.say("%s works here now. Click the Help Wanted sign to set the job and hours." % change.name, 6.0)
			"chat_gone":
				if change.by == Session.me and _chat_id == change.id:
					end_talk()
			"prepping":
				if change.name == Session.me and change.get("why", "") != "":
					around.news.say(change.why, 5.0, News.WARNING)
			"made_dish":
				if change.by == Session.me:
					_overlay.float_up(change.dish, "+%d%s" % [change.many, Trades.after(change.get("grade", 0))], Plot.middle_of(Session.state.builds[change.id]) if Session.state.builds.has(change.id) else folks.spot)
					if panel is PrepStrip and change.id == panel.id:
						panel.made(change.dish, change.many, change.get("grade", 0))
			"fried":
				if Session.me in [change.down_by, change.lifted_by] and change.has("grade"):
					_overlay.float_up(change.dish, "+%d%s" % [change.many, Trades.after(change.grade)], change.at)
			"miner":
				if change.has("went"):
					var went: Array = change.went.keys().map(func(item: String) -> String: return Things.some(item, change.went[item]))
					around.news.say(Miners.SENT % ["You" if change.by == Session.me else change.by, Things.names(went)], 6.0)
			"staff_skill":
				for area: String in change.ups:
					around.news.say(Skills.up_words(Session.state, change.name, area, Skills.step_at(change.skill[area])), 7.0, News.INFO)
			"showed":
				if not change.to.is_empty() and change.player == Whose.id_of(Session.state, Session.me):
					around.news.say(Skills.SAW % [Things.names(change.to.map(func(name): return Names.first_of(name))), Promotion.said_words(change.dish)], 7.0, News.INFO)
			"trade", "further":
				if change.has("up") and change.player == Whose.id_of(Session.state, Session.me):
					around.news.say((Trades.up_words(change.trade, change.up) + " " + _nudges.went_up(change.up)).strip_edges(), 8.0, News.INFO)
			"emptied":
				var box: Vector2 = Plot.middle_of(Session.state.builds[change.id]) if Session.state.builds.has(change.id) else folks.spot
				if change.money > 0:
					_overlay.float_up("coin", "+$%d" % change.money, box)
				if change.by == Session.me:
					for note in change.notes:
						around.news.say("A note in the box: \"%s\"" % note, 8.0)
				elif change.money > 0:
					around.news.say("%s emptied the %s: $%d" % [change.by, Things.BUILDS[change.what].name.to_lower(), change.money], 5.0)
			"removed":
				folks.reach_for(change.by)
				_float_goods(change.gives, Plot.middle_of(change), change.by)
			"morning":
				hud.energy.forget()
				close_panel()
				close_wheel(false)
				end_talk()
				hands.stop()
				_sky.clear()
				_weather.clear()
				_darkness = 1.0
				_trip_from.clear()
	if is_here and change.do == "morning":
		_wild.grew()
	if is_here and change.do in ["build", "wild"]:
		_houses.look_in_front()
	# Whose crop the road sign says it is can change with these.
	if change.do in ["perks", "renamed", "player", "morning"]:
		_signs_are_old = true
	if panel is StoragePanel and panel.is_other_pile():
		open_build(panel.id)
	elif panel is StockpilePanel and change.do in ["build", "wanted", "person"]:
		panel.refresh()
		# A plan may be up now, so goods can go in it.
		if panel is StockpilePanel:
			_mark_piles(panel)
	elif panel is BusinessPanel:
		panel.refresh_for(change)
	elif panel is BuyCard and change.do == "town" or panel is WedgeStrip and change.do == "mine" or panel is PresentsPanel and change.do == "present":
		panel.refresh()
	elif panel != null and panel.has_method("refresh") and change.do in ["build", "person", "keep", "shop", "plans", "piece", "work", "roof", "unroof", "order", "money", "prepping", "hands_on", "staff", "staff_skill", "showed", "unpaid", "zone", "zone_name", "zone_cells", "kept_out", "trade"] or panel is TankPanel and change.do in ["rain", "garden", "pipes", "clock", "soil"]:
		panel.refresh()


# What's said of a present, or "". What's in one is only said once it's opened.
static func present_line(change: Dictionary, me: String) -> String:
	match change.did:
		"wrap":
			var to: String = change.present.to
			return "" if change.who == me else Christmas.FOR_YOU % change.who if to == me else Christmas.SENT % [change.who, to]
		"open":
			var what := Things.some(change.item, change.many)
			var from: String = Christmas.THE_TOWN if change.by == "" else "you" if change.by == me else change.by
			return (Christmas.OPENED_MINE % [what, from]) if change.who == me else Christmas.OPENED % [change.who, what, from]
	return ""


# The carter's been. What the tank had no room for went back.
func _heard_water(change: Dictionary) -> void:
	if change.many > 0 and is_at_stop() and Session.state.builds.has(change.id):
		_overlay.float_up("water", "+%d" % change.many, Plot.middle_of(Session.state.builds[change.id]))
	var came := "%s put %d in the tank" % [Pages.BUSINESSES[Pages.WATER].short.trim_suffix("'s"), change.many] if change.many > 0 else "The tank was full when the water came"
	around.news.say(came + (". $%d came back for what didn't fit" % change.back if change.back > 0 else ""), 6.0)


const TREE_HINT := "Presents"
const FIREWORKS_ON := "The fireworks have started, over the town."
const PRESENT_HINT := "There's a present here for you"
const FARMER_HERE := "%s from the farm up the road is here with something for you."
const PASSERBY_HERE := "%s has pulled in and wants a word."
const FARMER_GAVE := "%s gave %s %s."


# The farmer's here, or has given someone what they brought.
func _heard_farmer(change: Dictionary) -> void:
	if change.has("name"):
		around.news.say(FARMER_HERE % Names.first_of(change.name), 7.0, News.INFO)
	if change.has("gives"):
		if is_at_stop():
			_float_goods(change.gives, _spot_of(change.by), change.by)
		around.news.say(FARMER_GAVE % ["The farmer", "you" if change.by == Session.me else change.by, Things.names(change.gives.keys().map(func(item): return Things.some(item, change.gives[item])))], 7.0)


# What Wal's cabs say to me, where I am, and as friends get home to the stop, what each brought back. See TownWords.taxi.
func _heard_taxi(change: Dictionary) -> void:
	var where := Homestead.where_of(Session.state, Session.me)
	var words := TownWords.taxi(change, Session.me, where)
	if words != "":
		around.news.say(words, 6.0, News.INFO)
	if Session.me in change.get("tells", []):
		around.news.say(TownWords.OF_MINE, 9.0, News.INFO)
	elif change.get("wal", "") != "" and Session.me in change.riders:
		around.news.say(TownWords.WAL % change.wal, WAL_FOR, News.INFO)
	match change.what:
		"in_town":
			for name in change.riders:
				_trip_from[name] = _trip_of(name).duplicate(true)
		"there":
			if Session.me in change.riders and not Session.state.people[Session.me].get("knows_mine", false):
				_wal.start(MineState.is_open(Session.state))
		"home":
			if where != Town.STOP:
				return
			var friends: Array = change.riders.filter(func(name): return name != Session.me)
			var trips := {}
			for name in friends:
				trips[name] = this_trip(name)
			for line in TownWords.home_lines(friends, trips, change.get("from", {})):
				around.news.say(line, 8.0)


# What a friend's bought in town since they last got there: {carried, coming}, each {item: count}. If any count's gone down
# since, the trips were reset overnight, so it's the whole trip.
func this_trip(name: String) -> Dictionary:
	var trip := _trip_of(name)
	var from: Dictionary = _trip_from.get(name, {"carried": {}, "coming": {}})
	for key in trip:
		for item in from.get(key, {}):
			if from[key][item] > trip[key].get(item, 0):
				return trip
	var out := {"carried": {}, "coming": {}}
	for key in trip:
		for item in trip[key]:
			var many: int = trip[key][item] - from.get(key, {}).get(item, 0)
			if many > 0:
				out[key][item] = many
	return out


# A friend's trip today, {carried, coming}, each {item: count}, or both empty for none.
func _trip_of(name: String) -> Dictionary:
	var trip: Dictionary = Session.state.get("town", {}).get("trips", {}).get(name, {})
	return {"carried": trip.get("carried", {}), "coming": trip.get("coming", {})}


# What everyone else hears once someone's closed Y, for each till they changed there. Nothing for my own.
static func till_line(change: Dictionary, me: String) -> String:
	if change.by == me:
		return ""
	if change.get("called", "") != "":
		return "%s changed %s" % [change.by, change.called]
	return "%s changed the %s's %s" % [change.by, change.name, Tills.kind_word(change.what)]


# What everyone else hears of a zone or field someone changed, read from the change, as it may be gone. Nothing for one that
# changed by itself.
static func zone_line(change: Dictionary, me: String) -> String:
	if not change.get("says", false) or change.by == me:
		return ""
	var words := "%s changed %s"
	if change.do in ["zone", "field"]:
		words = "%s deleted %s" if change[change.do] == null else "%s made %s"
	return words % [change.by, change.name]


func _show_hit(hit: Dictionary) -> void:
	folks.land(hit.by)
	var middle := Vector2(hit.cell) + Vector2.ONE * 0.5
	if hit.is_last:
		_wild.fall(hit.cell, hit.what, middle - _spot_of(hit.by))
	else:
		_wild.shake(hit.cell)
	_wild.chips(hit.cell, hit.what)
	if hit.by == Session.me:
		for one in floats_of(hit):
			_overlay.float_up(one[0], "+%d" % one[1], one[2], one[3], true, one[2] == Vector2(hit.cell) + Vector2.ONE * 0.5)


# What floats up when something's cut down: [[item, many, from, step]]. What went in my hands rises from where it stood, and
# what didn't fit from the pile it went on. The tree and the piles are only a tile apart, so then each is a step above the
# last, or they'd cover each other. Otherwise step is -1, to stack like anything else.
static func floats_of(hit: Dictionary) -> Array:
	var in_hand: Dictionary = hit.gives.duplicate()
	var spilled := []
	for one: Dictionary in hit.get("spilled", []):
		in_hand[one.item] -= one.many
		spilled.append([one.item, one.many, Vector2(one.cell) + Vector2.ONE * 0.5])
	var out := []
	for item in in_hand:
		if in_hand[item] > 0:
			out.append([item, in_hand[item], Vector2(hit.cell) + Vector2.ONE * 0.5])
	out += spilled
	for i in out.size():
		out[i].append(i if not spilled.is_empty() else -1)
	return out


func _show_made(made: Dictionary) -> void:
	if made.who is int and Session.state.builds.has(made.who):
		# The strip shows what I'm making itself.
		if not (panel is BenchStrip and panel.id == made.who):
			_overlay.float_more(made.item, made.many, Plot.middle_of(Session.state.builds[made.who]))
	elif made.who is String and made.who == Session.me:
		_overlay.float_up(made.item, "+%d" % made.many, folks.spot, -1, is_at_stop(), true)
	if made.is_last and made.by == Session.me and made.who is int:
		var ready: int = Session.state.work.get(made.who, {}).get("ready", {}).get(made.item, 0)
		around.news.say("Your %s %s" % [Things.ITEMS[made.item].name.to_lower(), "are at the workbench. There's no storage for them" if ready > 0 else "are in storage"], 4.0, News.WARNING if ready > 0 else News.INFO)


# grades is {how good: how many} when it's all one item and there's more to say than how many.
func _float_goods(gives: Dictionary, at: Vector2, by: String, is_stop := true, grades := {}) -> void:
	for item in gives:
		for grade: int in grades if not grades.is_empty() else {0: gives[item]}:
			_overlay.float_up(item, "+%d%s" % [grades.get(grade, gives[item]), Trades.after(grade)], at, -1, is_stop, by == Session.me)


func _spot_of(player: String) -> Vector2:
	var places := folks.name_places()
	return Vector2(places[player].x, places[player].z) if places.has(player) else folks.spot


# Panels.

func _open_bin(id: int) -> void:
	var bin := BinPanel.new(id)
	bin.drag_with(drag)
	_open(bin)
	drag.targets = _slot_targets() + bin.drag_targets()


# What's in my hand, right clicked into a bin. Anything dear opens it to ask.
func _bin_held(id: int, slot: int, many: int) -> void:
	var stack: Variant = Session.my_bar()[slot]
	if stack == null:
		return
	if Bin.is_dear(stack.item, mini(many, Bag.count(Session.my_bar(), stack.item))):
		_open_bin(id)
		if panel is BinPanel:
			panel.asks_first("bar", slot, many)
	else:
		Session.ask("bin_put", {"id": id, "list": "bar", "slot": slot, "many": many, "item": stack.item})


func _open_presents(id: int) -> void:
	_open(PresentsPanel.new(id, func() -> int: return hands.slot))


# many is how much of a pile to pick up.
func open_build(id: int, many := Clicks.of_stack(Things.STACK, false)) -> void:
	var build: Dictionary = Session.state.builds[id]
	if Things.is_pile(build.what):
		Session.ask("fetch", {"id": id, "slot": 0, "many": many})
	elif many == Things.STACK and not plates_going_in(Session.state.people[Session.me], build).is_empty():
		Session.ask("put_plates", {"id": id})
	elif build.what == Things.BLANK_PILE:
		_open_piles([id], true)
	elif build.has("slots"):
		var storage := StoragePanel.new(id)
		storage.set_up.connect(_set_up)
		storage.change_pile.connect(func(pile): _open_piles([pile], true))
		storage.drag_with(drag)
		_open(storage)
		drag.targets = _slot_targets() + storage.drag_targets()
	elif build.what == "sign":
		open_business(BusinessPanel.SIGN)
	elif build.what == Mailbox.WHAT:
		var paper := PaperPanel.new(id)
		paper.presents.connect(_open_presents.bind(id))
		_open(paper)
	elif build.what == Christmas.TREE:
		_open_presents(id)
	elif build.what == Sharpening.ANVIL and _is_for_sharpening(id):
		_use_anvil(id)
	elif Things.BUILDS[build.what].get("makes", false):
		if Making.has_work(Session.state, id):
			open_bench(id)
		else:
			open_crafting(id)
	elif Hands.is_seat(build):
		sit_on(id, true)
	elif is_new_box(Session.state, id):
		_open_sell(id)
	elif build.what in ["donation_box", Tills.BOX]:
		Session.ask("empty_box", {"id": id})
	elif build.what == Bin.WHAT:
		# What's gone off goes straight in, and there's nothing to ask about.
		if Homestead.has_waste(Session.state.people[Session.me]):
			Session.ask("bin", {"id": id})
		else:
			_open_bin(id)
	elif build.what == "fryer":
		# Shift as the button went down fills the basket.
		_use_fryer(id, Clicks.at_press() >= 100, false)
	elif build.what == "prep_table":
		_open_prep(id)
	elif build.what == "oven":
		_use_oven(id)
	elif build.what == "hand_mill":
		_open(MillStrip.new(id, _sounds.play))
	elif build.what == Scrap.BAY:
		var why := Scrap.why_not(Session.state, id, Session.me)
		if why == "" and _is_seated():
			why = Homestead.GET_UP_FIRST
		if why == "":
			_open(ScrapStrip.new(id, _sounds.play, _has_friend_at.bind(id)))
		else:
			around.news.say(why, 4.0)
	elif build.what == Smelting.FURNACE:
		_use_furnace(id)
	elif build.what == "menu_board":
		# Its meal's chosen on its till's card in Y. A till in no shop has none.
		var till := Promotion.till_of(Session.state, id)
		var why := Promotion.why_no_pick(Session.state, id)
		if till != 0 and why != "":
			around.news.say(why, 4.0)
			return
		var zone := Zones.zone_of(Session.state, till if till != 0 else id)
		open_business(BusinessPanel.COUNTERS, zone if zone != 0 else BusinessPanel.zone_for(Session.state, Plot.middle_of(build)))
		if panel is BusinessPanel and till != 0:
			panel.go_to(till)
	elif Parking.is_bay(build.what):
		_open(ParkingPanel.new(id))
	elif Dishes.spot_for(Session.state, id) != 0 and _asks_what_to_sell(Dishes.spot_for(Session.state, id)):
		_open_sell(Dishes.spot_for(Session.state, id))
	elif Dishes.spot_for(Session.state, id) != 0:
		Session.ask("serve", {"id": Dishes.spot_for(Session.state, id)})
	elif build.what == "help_wanted":
		open_business(BusinessPanel.STAFF)
	elif RadioDial.is_radio(build.what):
		_open(RadioPanel.new(id, _radios.status_of, _radios.song_of))
	elif build.what in Pipes.TAKERS and not Pipes.is_joined(Session.state, id):
		Session.ask("join_up", {"ids": [id]})
	elif build.what in Hands.WATER_FROM and _has_can():
		Session.ask("fill", {"id": id, "slot": hands.slot})
	elif build.what in Hands.WATER_FROM and _fills_bottle():
		Session.ask("fill_bottle", {"id": id})
	elif build.what in Pipes.TAPS:
		Session.ask("drink", {"id": id})
	elif build.what == Water.TANK:
		var tank := TankPanel.new(id, hands.has_of)
		tank.rings.connect(ring_for_water)
		_open(tank)
	else:
		ask_to_sleep(id)


# The phone, on the water carter's page.
func ring_for_water() -> void:
	close_panel()
	toggle_phone(PhonePanel.DELIVERY)
	if panel is PhonePanel and panel.delivery() != null:
		panel.delivery().go_to(Pages.WATER)


# A watering can's in my hand, not the hammer.
func _has_can() -> bool:
	return folks.held in Things.CANS


# Whether my water bottle's in my hand with room in it. A full one's put aside, for a drink or a look at the tank.
func _fills_bottle() -> bool:
	return folks.held == Things.BOTTLE and Water.has_room(Session.state.people[Session.me])


func sit_on(id: int, is_by_mouse: bool) -> void:
	Session.ask("sit", {"id": id, "place": hands.place_on(id, is_by_mouse)})


# For the building under the pointer.
func open_roofs(at: Vector2i) -> void:
	hands.stop()
	var card := RoofCard.new(at, _houses, hands.has_of)
	card.closed.connect(close_roofs)
	tray.show_roof_card(card)
	_sounds.play("open_up")


# Whatever was only being shown comes off the building too.
func close_roofs() -> void:
	if tray.roof_card == null:
		return
	tray.show_roof_card(null)
	_houses.preview = {}
	hands.roof_shut_at = Time.get_ticks_msec()
	_sounds.play("shut")


# Walking away from the building closes it.
func _step_roof_card() -> void:
	var card := tray.roof_card
	if card != null and Plot.far_from(folks.spot, Rect2i(card.at, Vector2i.ONE)) > Homestead.BUILD_REACH * 2.0:
		close_roofs()
	hands.roof_for = tray.roof_card.cells if tray.roof_card != null else {}


# Not under a roof, unless I'm in it.
func can_see(at: Vector2) -> bool:
	return _houses.can_point_at(Vector2i(at.floor()))


# Everyone waiting in a queue: {id: [item, left, of]}.
func queue_rings() -> Dictionary:
	return _highway.rings


# What one of the town's own says, which is only ever heard there.
func _is_town_talk(change: Dictionary) -> bool:
	return change.do == "says" and change.id is String and change.id.begins_with("town:")


# Where to write over a visitor, or a friend by name, or null once they've gone.
func above_speaker(who: Variant) -> Variant:
	if who is int:
		return _highway.above(who) if is_at_stop() else null
	if who is String and who.begins_with("town:"):
		return _town_folk.above(who)
	if who is String and who == FINDER:
		return _finder_look.above()
	return folks.name_places().get(who)


# Whether a click could be for a visitor. Never from the cab.
func _may_click_people() -> bool:
	return panel == null and talk == null and hands.mode == "" and _has_mouse() and not folks.is_asleep() and is_at_stop() and not folks.is_away()


# The customer under the mouse waiting for a dish I'm holding, if I'm near enough to hand it over, or 0. far is set when they're
# too far. It comes before a chat, and before whoever else is in front of them at the same table.
func _diner_at_pointer(far := []) -> int:
	var orders: Dictionary = Session.state.get("meal_orders", {})
	if orders.is_empty() or build_mode.is_on or not _may_click_people():
		return 0
	var me: Dictionary = Session.state.people.get(Session.me, {})
	# Each as {person: id}. With only a cold one, a click just says so, where it'd be a chat otherwise.
	var near := {}
	var cold := {}
	var too_far := {}
	for id: int in orders:
		var person := _highway.person_of(id)
		if person == null or order_ask(Session.state, Session.me, id) != "bring":
			continue
		var is_near := _is_near(person, Homestead.REACH)
		if Service.in_hand(me, orders[id].dish) > 0:
			(near if is_near else too_far)[person] = id
		elif is_near and _highway.is_sitting(id):
			cold[person] = id
	for ids: Dictionary in [near, cold]:
		var under := hands.person_at_pointer(ids.keys())
		if under != null:
			return ids[under]
	var under := hands.person_at_pointer(too_far.keys())
	if under != null:
		far.append(too_far[under])
	return 0


func _is_near(person: Person, within: float) -> bool:
	return folks.spot.distance_to(Vector2(person.position.x, person.position.z)) <= within


# The traveller sitting down under the mouse, if I'm near enough to chat, or 0. far is set when they're too far. Never from the
# cab, even as it drives off past them. In build mode a click's for what's built, so only for someone who's come to see us.
func _chat_with(far := []) -> int:
	if not _may_click_people():
		return 0
	var person := hands.person_at_pointer(_highway.everyone())
	var id := _highway.sitter_id(person) if person != null else 0
	if build_mode.is_on and not id in [Session.state.get("applicant", {}).get("id", 0), Farmer.waiting_id(Session.state), Passerby.waiting_id(Session.state), Nadine.waiting_id(Session.state)]:
		return 0
	if id != 0 and not _is_near(person, RestTalk.CHATS_WITHIN):
		far.append(id)
		return 0
	return id


# The friend under the mouse, if I'm right beside them and could pick them up, or "". Not while I'm working, or setting
# something down: a friend beside me at the same tree isn't who I'm swinging at.
func _friend_beside() -> String:
	if panel != null or talk != null or hands.mode != "" or build_mode.is_on or map.visible or not _has_mouse() or not is_at_stop() or folks.is_away() or folks.is_asleep() or folks.is_seated():
		return ""
	if not Larks.are_on(Session.state) or Larks.is_busy(Session.state, Session.me) or hands.is_setting_down() or Time.get_ticks_msec() - _worked_at < WORKING_MSEC:
		return ""
	var here := {}
	for name in Session.people_here():
		var person := folks.person_of(name)
		if name != Session.me and person != null and folks.spot.distance_to(Vector2(person.position.x, person.position.z)) <= Larks.REACH:
			here[person] = name
	var person := hands.person_at_pointer(here.keys())
	if person == null or hands.has_something_here():
		return ""
	var one: Dictionary = Session.state.people[here[person]]
	return "" if one.asleep or Rescue.is_out(one) or not Larks.of(one).is_empty() else here[person]


# Over someone's head, any key held for a second gets me down, even with the menu open. It has to be pressed after I went up,
# so running along doesn't count.
func _wriggle(delta: float) -> void:
	var is_held := Session.is_in() and Larks.held_by(Session.state.people[Session.me]) != ""
	var is_down := is_held and Input.is_anything_pressed()
	_has_let_go = _has_let_go or not is_down
	if is_down and _has_let_go:
		_wriggled += minf(delta, 0.1)
		if _wriggled >= Larks.WRIGGLES:
			Session.ask("wriggle")
			_wriggled = 0.0
	else:
		_wriggled = 0.0
	if _wriggled > 0.0:
		var me := folks.person_of(Session.me)
		hold_ring.show_at(screen.on_screen(me.above_head() + Vector3.UP * 0.7), _wriggled / Larks.WRIGGLES)
		_shows_wriggle = true
	elif _shows_wriggle:
		hold_ring.stop()
		_shows_wriggle = false


func is_indoors() -> bool:
	return not _houses.inside.is_empty()


# Someone under a roof isn't looked for, or trees and walls would go thin for nothing.
func _in_the_open(people: Dictionary) -> Dictionary:
	var out := {}
	for player in people:
		var middle := Hiding.middle_of(people[player])
		if _houses.can_point_at(Vector2i(floori(middle.x), floori(middle.z))) or player == Session.me:
			out[player] = people[player]
	return out


# Hired help: who, what and when.
func _pick_post() -> void:
	var one: Dictionary = Session.state.get("staff", {}).get(_picking_post, {})
	if not one.get("job", "") in ["counter", "prep"]:
		_picking_post = ""
		return
	var id := hands.build_at_pointer(Staff.POSTS[one.job]) if not one.is_empty() else 0
	# A bell on a counter is the counter.
	if id != 0 and one.job == "counter":
		id = Dishes.spot_for(Session.state, id)
	if id != 0:
		Session.ask("staff_set", {"name": _picking_post, "fields": {"post": id}})
		_picking_post = ""
		_sounds.play("tick")


# The phone key (Tab or P) opens it where I left it, on the same page. app opens it at the top of that app, or goes to it if
# it's open.
func toggle_phone(app := "") -> void:
	if panel is PhonePanel and app != "" and panel.app != app:
		panel.show_app(app)
	elif panel is PhonePanel:
		close_panel()
	elif not folks.is_asleep():
		hands.stop()
		_open(PhonePanel.new(app, false) if app != "" else PhonePanel.new(PhonePanel.last_app, true))


# The world's Set up: the phone, sideways on Storage, with that one picked.
func _set_up(id: int) -> void:
	close_panel()
	toggle_phone(PhonePanel.STORAGE)
	if panel is PhonePanel and panel.storage() != null:
		panel.storage().pick([id])


# A "Research:" card in the build tray: the phone, on that node of the stop's tree.
func _show_node(node: String) -> void:
	if not (panel is PhonePanel and panel.app == PhonePanel.TREE):
		toggle_phone(PhonePanel.TREE)
	if panel is PhonePanel and panel.tree() != null:
		panel.tree().go_to(node)


# The Storage or Farming app, while it's open on the phone, or null. Both have a map.
func _app_with_map() -> Control:
	if not panel is PhonePanel:
		return null
	return panel.farming() if panel.farming() != null else panel.storage()


func _phone_map() -> StorageMap:
	var app := _app_with_map()
	return app.map if app != null else null


# While either's open, WASD looks round its map and I stay put, unless the M map or build mode has the keys. The keys
# come back by themselves once the app's gone.
func _keep_phone_map() -> void:
	var looking := _phone_map()
	if looking == null:
		return
	_app_with_map().spots_from = _storage_spots
	if map.visible or build_mode.is_on:
		folks.keys.give_back(looking)
	else:
		folks.keys.take(looking)
	looking.has_keys = folks.keys.are_free_but(looking)


# The map that's open on the phone, of any of the apps that draw on the stop's picture, or null.
func _map_on_phone() -> MapView:
	var out: MapView = _phone_map()
	if out == null and panel is PhonePanel and panel.parking() != null:
		out = panel.parking().map
	return out


# The picture of the stop those maps draw on, taken as one opens or is zoomed, and again when something that shows has changed. In town or
# the mine the stop isn't drawn, so there's none, and they draw their flat plan. It's before _show_night, which puts the lamps back.
func _keep_stop_picture(delta: float) -> void:
	var looking := _map_on_phone()
	if looking == null or not is_at_stop() or _is_drawing_land:
		_stop_picture.forget()
		return
	_stop_picture.until_taken -= delta
	if _stop_picture.dots != looking.picture_dots() or _stop_picture.until_taken <= 0.0:
		_take_stop_picture(looking.picture_dots())
		looking.queue_redraw()


# The world's dressed as the M map has it, a clear midday with the roofs off, and with nobody about, as they'd be left standing in the
# picture. It's put back before anyone sees. Nothing here takes any time, so nothing that's easing along or part way through jumps.
func _take_stop_picture(dots: int) -> void:
	var light := _sky.look_midday(_stop_picture.TURN)
	_houses.open_for_picture()
	var thin := Blocks.thin
	Blocks.go_thin([])
	_land.soak(0.0)
	Blocks.blades().set_shader_parameter("low_sun", 0.0)
	_no_night()
	var shows: Array[Node3D] = [_land, _wild, _fields, _strings, _wishes, _move_looks, _no_parking, _builds, _houses, _sky]
	var was := {}
	for part in screen.world.get_children():
		if part is Node3D and not part is Camera3D and part.visible != (part in shows):
			was[part] = part.visible
			part.visible = not part.visible
	screen.take_from_above(_stop_picture, dots)
	for part: Node3D in was:
		part.visible = was[part]
	Blocks.go_thin(thin)
	_houses.close_after_picture()
	_sky.put_back(light)
	# After the sky, as how much the rain dims goes by its hour.
	_land.soak(0.0 if map.shows_world() else _weather.ground * _sky.rain_dims())
	Blocks.blades().set_shader_parameter("low_sun", 0.0 if map.shows_world() else SkyLight.low_sun(Session.state.hour))


# Everyone here and every staff walker, for the Storage and Farming maps' dots.
func _storage_spots() -> Array:
	var out: Array = folks.all_places().values() if is_at_stop() else []
	for one: Dictionary in Session.state.get("staff", {}).values() if is_at_stop() else []:
		var above: Variant = _highway.above(one.get("look", 0))
		if above is Vector3:
			out.append(Vector2(above.x, above.z))
	return out


# The backpack key and the Craft key open one menu, with crafting folded away or showing. With it open, the key for what's
# showing closes it, and the other one switches.
func toggle_character() -> void:
	if panel is CharacterPanel and not panel.shows_crafting:
		close_panel()
	else:
		open_character()


func toggle_crafting() -> void:
	if crafting() != null:
		close_panel()
	else:
		open_crafting()


func open_character() -> void:
	_open_menu(false)


# What I can make here: by hand, and at a workbench if I'm beside one. at is the one I clicked, if I did.
func open_crafting(at := 0) -> void:
	hands.bench_clicked = at
	var why := why_no_crafting()
	if why != "":
		hands.said.emit(why)
		return
	_open_menu(true)
	if at != 0 and crafting() != null:
		crafting().pick_for(Session.state.builds[at].what)


# Getting on with what's queued at a bench by hand, or the crafting menu when there's no place at it.
func open_bench(id: int) -> void:
	var why := Benches.why_not(Session.state, id, Session.me)
	if why == "" and _is_seated():
		why = Homestead.GET_UP_FIRST
	if why != "":
		around.news.say(why, 4.0)
		if crafting() == null:
			open_crafting(id)
		return
	_open(BenchStrip.new(id, _sounds.play))
	if panel is BenchStrip:
		panel.wants_more.connect(func(): open_crafting(id))


# Whether clicking an anvil is to sharpen something: what's queued there comes first, unless the rough tool's in my hand.
func _is_for_sharpening(id: int) -> bool:
	var rough := Sharpening.next_for(Session.state.people[Session.me], _held_item())
	return rough != "" and (rough == _held_item() or not Making.has_work(Session.state, id))


# Crafting's only for the stop, and the mine, where it's only by hand: another lantern, say.
func why_no_crafting() -> String:
	if not folks.is_away() or mine_hands.is_in():
		return ""
	return Homestead.IN_THE_CAB if folks.is_riding() else Homestead.AWAY


# The crafting side of the menu, while it's showing, or null.
func crafting() -> CraftPanel:
	return panel.crafting if panel is CharacterPanel and panel.shows_crafting else null


# Folding crafting away or bringing it back keeps the same menu, so what's picked stays picked.
func _open_menu(with_crafting: bool) -> void:
	hands.stop()
	if panel is CharacterPanel:
		panel.shows_crafting = with_crafting
		_sounds.play("tick")
		return
	var me := CharacterPanel.new(folks, hands)
	me.shows_crafting = with_crafting
	me.crafting.bench_queue.goes_to_work.connect(open_bench)
	me.fold_pressed.connect(func(): _open_menu(false) if me.shows_crafting else open_crafting())
	me.pack_row.drag_started.connect(func(slot): drag.start("pack", me.pack_row, slot))
	me.pack_row.quick_clicked.connect(func(slot): _send_across("pack", slot))
	_open(me)
	drag.targets = _slot_targets() + [{"list": "pack", "row": me.pack_row}, {"list": "back", "slot": me.back_slot}]


# Y opens the business, and closes it again.
func toggle_business() -> void:
	if panel is BusinessPanel:
		close_panel()
	elif panel is SellPanel and panel.is_edit:
		_close_sell()
	else:
		open_business()


# The business, at a tab, on a zone: by itself on the zone I'm in or the nearest, as BusinessPanel.zone_for has it.
func open_business(open_tab := "", open_zone := -1) -> void:
	if folks.is_asleep():
		return
	hands.stop()
	# Away, it opens on the first zone: where I stand in town is no zone of the stop's.
	var zone := open_zone if open_zone != -1 else BusinessPanel.zone_for(Session.state, folks.spot) if is_at_stop() and not folks.is_away() else 0
	var business := BusinessPanel.new(open_tab, zone)
	business.outline.connect(func(ids):
		if not folks.is_away():
			hands.show_outlines(ids))
	# Show me where: Y closes, and the next click on the land picks where someone on staff works. Not from away.
	business.pick.connect(func(name):
		if folks.is_away():
			hands.said.emit(Homestead.AWAY)
			return
		close_panel()
		_picking_post = name)
	business.rename_till.connect(_rename_till)
	business.rename_zone.connect(_rename_zone)
	business.edit_till.connect(_edit_till)
	_open(business)


# Asks what a till's to be called. Left empty, it goes back to its number. Left as it was, nothing's sent, as a friend may have
# renamed it since.
func _rename_till(id: int) -> void:
	if not Session.state.builds.has(id):
		return
	var numbered := Tills.numbered(Session.state, id)
	var was := Tills.name_of(Session.state, id)
	around.notice.ask("What do you want to call it? Leave it empty for %s." % numbered, was, Tills.NAME_LETTERS, {
		"Rename": func():
			if around.notice.typed() != was:
				Session.ask("till_name", {"id": id, "called": around.notice.typed()}),
		"Back": func(): pass})


# The same for a shop, as the Storage app does. It always has a name.
func _rename_zone(id: int) -> void:
	if not Session.state.get("zones", {}).has(id):
		return
	var was: String = Session.state.zones[id].name
	around.notice.ask("What do you want to call this shop?", was, Zones.NAME_LETTERS, {
		"Rename": func():
			var typed := Looks.tidy(around.notice.typed(), Zones.NAME_LETTERS)
			if typed != "" and typed != was:
				Session.ask("zone", {"do": "rename", "id": id, "name": typed}),
		"Back": func(): pass})


# Where a dragged stack can go without the backpack's menu open: the hotbar and the Off hand.
func _slot_targets() -> Array:
	return [{"list": "bar", "row": hud.bar}, {"list": "off", "row": hud.off_hand}]


# Let go over a slot: the host's asked, and the picture waits there until it says how it went.
func _on_dropped(from_list: String, from: int, to_list: String, to: int, item: String) -> void:
	_drop_asks += 1
	var is_asked := false
	if to_list == "back":
		is_asked = Session.ask("wear_pack", {"list": from_list, "slot": from, "item": item})
	elif to_list == "store" and panel is BinPanel:
		# Dear things glide home while it asks.
		is_asked = not panel.asks_first(from_list, from, drag.many()) and Session.ask("bin_put", {"id": panel.id, "slot": from, "many": drag.many(), "list": from_list, "item": item}, DRAG_TAG)
	elif from_list == "store" and panel is BinPanel:
		is_asked = Session.ask("bin_take", {"id": panel.id, "slot": from, "many": drag.many(), "to_list": to_list, "to": to, "item": item}, DRAG_TAG)
	elif to_list == "store":
		if panel is StockpilePanel:
			panel.putting = item
		is_asked = (panel is StoragePanel or panel is StockpilePanel) and Session.ask("store", {"id": panel.id, "slot": from, "many": drag.many(), "list": from_list, "item": item}, DRAG_TAG)
	elif from_list == "store":
		is_asked = panel is StoragePanel and Session.ask("fetch", {"id": panel.id, "slot": from, "many": drag.many(), "to_list": to_list, "to": to, "item": item}, DRAG_TAG)
	else:
		is_asked = Session.ask("carry_move", {"from_list": from_list, "from": from, "to_list": to_list, "to": to, "item": item})
	if not is_asked:
		_drop_asks -= 1
		drag.refuse()


func _hear_drop(action: String, why: String) -> void:
	if not action in ["carry_move", "wear_pack", "carry_send", "store", "fetch", "bin_put", "bin_take"] or _drop_asks == 0:
		return
	if action in ["store", "fetch", "bin_put", "bin_take"] and Session.answer_tag != DRAG_TAG:
		return
	_drop_asks -= 1
	if _drop_asks > 0 or not drag.state in ["gliding", "held"]:
		return
	if why != "":
		drag.refuse()
	# The host's own changes are already here.
	elif Session.is_host():
		drag.settle_after_glide()
	else:
		drag.wait_for_change()


# Shift or Ctrl + click with the backpack's menu open: the stack flies to the other list.
func _send_across(list: String, slot: int) -> void:
	var me := panel as CharacterPanel
	var from: SlotRow = hud.bar if list == "bar" else me.pack_row
	var to: SlotRow = me.pack_row if list == "bar" else hud.bar
	var stack: Variant = from.slots[slot]
	# One picture at a time: the last one goes, and only the newest answer is acted on.
	if stack == null or drag.state == "dragging":
		return
	drag.settle()
	var lands := Carry.landing(Session.state.people[Session.me], "pack" if list == "bar" else "bar", stack.item, Bag.stamp_of(stack))
	if lands != -1:
		drag.send(list, from, slot, to, lands)
	_drop_asks += 1
	if not Session.ask("carry_send", {"list": list, "slot": slot, "item": stack.item}):
		_drop_asks -= 1
		drag.refuse()


# Conversations.

func open_wheel() -> void:
	hands.let_go()
	_wheel = MoodWheel.new(Session.state.people[Session.me].look)
	_wheel.pointed.connect(func(_mood): _sounds.play("tick"))
	_wheel.picked.connect(func(mood): start_talk(Chats.BY_MOOD[mood]))
	add_child(_wheel)
	move_child(_wheel, around.get_index())


func close_wheel(is_picking: bool) -> void:
	if _wheel == null:
		return
	var wheel := _wheel
	_wheel = null
	if is_picking:
		wheel.let_go()
	wheel.queue_free()


# other is how a traveller looks, and chat_id who they are.
func start_talk(lines: Array, is_practice := true, other := {}, chat_id := 0) -> void:
	take_over()
	map.close()
	end_talk()
	close_panel()
	hands.stop()
	talk = Talk.new(Session.state.people[Session.me].look, Session.me, lines, other)
	talk.is_practice = is_practice
	_chat_id = chat_id
	if chat_id != 0:
		talk.waits_for = RestTalk.WAITS_FOR
		var say_it := func():
			var line: Dictionary = talk.line_now()
			if line.has("says"):
				Session.ask("said", {"id": chat_id, "words": line.says, "is_me": line.who == Chats.ME})
		talk.turned.connect(say_it)
		talk.turned.connect(_turn_to_page)
		talk.chose.connect(func(does):
			if does == "hire":
				Session.ask("hire", {"id": chat_id})
			elif does == "swap":
				Session.ask("swap_numbers", {"id": chat_id})
			elif does == "take_produce":
				Session.ask("take_produce", {"id": chat_id})
			elif does == NadineLines.SHOW:
				Session.ask("nadines_page"))
		# The first line came before anyone was listening.
		say_it.call()
	talk.finished.connect(_finish_talk)
	talk.spoke.connect(func(_who): _sounds.play("pencil"))
	_sounds.play("open_up")
	add_child(talk)
	move_child(talk, around.get_index())
	folks.keys.take(talk)


func end_talk() -> void:
	if _chat_id != 0:
		Session.ask("chat_over", {"id": _chat_id})
		_chat_id = 0
	if talk != null:
		folks.keys.give_back(talk)
		talk.queue_free()
		talk = null
	# Cut off just as she showed me the page: it's on my phone.
	if _page_waits:
		_page_waits = false
		around.news.say(NadineLines.IN_THE_BOOK, 12.0)


# It's all been said, or I've had enough of it.
func _finish_talk() -> void:
	var is_shown := _page_waits
	_page_waits = false
	end_talk()
	if is_shown:
		_open_nadines_page()


# Nadine's page is to open once I've read what she says as she shows it to me.
var _page_waits := false


func _hear_of_nadine(change: Dictionary) -> void:
	if change.get("calls", false):
		around.news.say(NadineLines.HERE, 9.0)
	if change.get("names", "") == Session.me:
		around.news.say(NadineLines.NAMED, 12.0)
	if Session.me in change.get("shows", []):
		var is_asked: bool = panel is PhonePanel and panel.app == PhonePanel.TRADES
		if talk != null and _chat_id == Nadine.ID:
			_page_waits = true
		elif is_asked:
			_open_nadines_page()
			panel.closed.connect(func(): toggle_phone(PhonePanel.TRADES))
		elif panel == null and talk == null and hands.mode == "" and around.arrival == null and _wheel == null and not map.visible and not build_mode.is_on \
				and around.showing == "" and not around.has_menu() and not around.notice.visible and not _is_down() and not folks.is_asleep():
			_open_nadines_page()
		else:
			around.news.say(NadineLines.IN_THE_BOOK, 12.0)
	elif change.get("tells", false):
		around.news.say(NadineLines.IN_THE_BOOK, 12.0)


# It comes after a line of hers, not mine.
func _turn_to_page() -> void:
	if _page_waits and talk.said_last != Chats.ME:
		_open_nadines_page()


func _open_nadines_page() -> void:
	_page_waits = false
	if not Session.is_in():
		return
	_open(NadinesPage.new())
	if talk != null:
		talk.is_behind = true


# A prep table's strip, with its dishes and pastry on the one list.
func _open_prep(id: int) -> void:
	_open(PrepStrip.new(id, _sounds.play))


const CHOOSE_SELLS := "Sells nothing yet. Click to choose"
const CHOOSE_PILE := "Nothing goes in it yet. Click to choose what will"


# An honesty box with nothing on its list and nothing in it, so a click asks what it sells and not to empty it.
static func is_new_box(state: Dictionary, id: int) -> bool:
	var build: Dictionary = state.builds.get(id, {})
	return Tills.is_box(build) and build.left <= 0 and build.get("coins", 0) == 0 and build.get("notes", []).is_empty() \
		and Tills.is_blank(state, id) and Zones.zone_of(state, id) != 0


# A counter or bell with nothing on its list and nobody at it.
func _asks_what_to_sell(id: int) -> bool:
	var build: Dictionary = Session.state.builds.get(id, {})
	return not build.is_empty() and build.get("waiting", 0) == 0 and build.get("ticket") == null and Tills.is_blank(Session.state, id) \
		and Zones.zone_of(Session.state, id) != 0


# Something's been put up. If it's a till of mine with nothing on its list, I'm asked what it sells.
func _till_up(id: int) -> void:
	var build: Dictionary = Session.state.builds.get(id, {})
	if not build.is_empty() and build.left <= 0 and build.get("by", "") == Session.me and Tills.is_till(Session.state, build) and Tills.is_blank(Session.state, id):
		_new_tills[id] = 0.0


# Asks what my new tills sell, once there's nothing else in the way: straight away in build mode, where my character works on
# behind it, and otherwise once their jobs are done. Whatever's had its list set, or gone, isn't asked about.
func _ask_new_tills(delta: float) -> void:
	_since_click = 0.0 if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) else _since_click + delta
	for id: int in _new_tills.keys():
		if not Session.state.builds.has(id) or not Tills.is_blank(Session.state, id):
			_new_tills.erase(id)
		elif Zones.zone_of(Session.state, id) == 0:
			_new_tills[id] += delta
			if _new_tills[id] > ZONE_WITHIN:
				_new_tills.erase(id)
		elif panel is SellPanel:
			if panel.takes(id):
				_new_tills.erase(id)
				panel.add(id)
		elif panel == null and _can_ask():
			_new_tills.erase(id)
			_open_sell(id)


# A stockpile of mine that's just gone up with nothing chosen for it.
func _pile_up(id: int) -> void:
	var build: Dictionary = Session.state.builds.get(id, {})
	if build.get("what", "") == Things.BLANK_PILE and build.left <= 0 and build.get("by", "") == Session.me:
		_new_piles[id] = true


# Asks what goes in my new stockpiles, when a new till would be asked about, and one after the other, as each may be for
# something else. It waits until I've stood still a moment, and one that's out of sight waits until I'm back by it. Closing
# it leaves the rest as they are too: clicking one asks again.
func _ask_new_piles(delta: float) -> void:
	_stood_for = _stood_for + delta if folks.spot.is_equal_approx(_stood_at) else 0.0
	_stood_at = folks.spot
	for id: int in _new_piles.keys():
		if Session.state.builds.get(id, {}).get("what", "") != Things.BLANK_PILE or panel is StockpilePanel and id in panel.ids:
			_new_piles.erase(id)
	if panel is StockpilePanel:
		panel.waiting = _new_piles.keys()
	elif panel == null and not _new_piles.is_empty() and _stood_for >= STANDS_FOR and _can_ask():
		var seen := _new_piles.keys().filter(func(id): return _room_over_bar().has_point(_pile_on_screen(id).get_center()))
		if not seen.is_empty():
			_open_piles([seen[0]])
			if panel is StockpilePanel:
				panel.is_new = true


# What goes in these stockpiles, or plans for them. One clicked on itself opens as storage does once that's chosen.
func _open_piles(ids: Array, then_opens := false) -> void:
	var choosing := StockpilePanel.new(ids)
	choosing.settled.connect(func():
		var pile: int = choosing.id
		for one: int in choosing.asking():
			_new_piles.erase(one)
		close_panel()
		if then_opens and pile in ids and Session.state.builds.get(pile, {}).get("what", Things.BLANK_PILE) != Things.BLANK_PILE:
			open_build(pile))
	choosing.asks_others.connect(_mark_piles.bind(choosing))
	_open(choosing)
	_mark_piles(choosing)


# Outlines what it's asking about, and lets goods be dragged onto it once there's somewhere for them to go.
func _mark_piles(choosing: StockpilePanel) -> void:
	if panel == choosing:
		drag.targets = _slot_targets() + choosing.drag_targets()
		hands.show_outlines(choosing.asking())


# Where a stockpile, or a plan for one, is in the window, up to the top of its pegs.
func _pile_on_screen(id: int) -> Rect2:
	var build: Dictionary = Session.state.builds.get(id, Session.state.wanted.get(id, {}))
	if build.is_empty():
		return Rect2()
	var area := Rect2(Plot.area(build))
	var out := Rect2(screen.on_screen(Vector3(area.position.x, 0.0, area.position.y)), Vector2.ZERO)
	for corner: Vector2 in [area.position, area.end, Vector2(area.position.x, area.end.y), Vector2(area.end.x, area.position.y)]:
		for high: float in [0.0, BuildLook.PEGS_HIGH]:
			out = out.expand(screen.on_screen(Vector3(corner.x, high, corner.y)))
	return out


# The window down to the hotbar, or to the tray in build mode.
func _room_over_bar() -> Rect2:
	return Rect2(Vector2.ZERO, Vector2(size.x, minf(hud.top_of_bar(), size.y - tray.height()) if build_mode.is_on else hud.top_of_bar()))


# Closes whatever's open. New stockpiles it was asking about are asked about again, once I'm back by them.
func put_off_panel() -> void:
	var again: Array = panel.ids if panel is StockpilePanel and panel.is_new else []
	close_panel()
	for id: int in again:
		_pile_up(id)


# Asking about stockpiles goes to whichever side of them has room, so it's plain which they are. The view never moves for
# it. It stays where it is until they'd be under it, as when I walk, and closes once I've walked out of sight of them all. In
# build mode the view goes where I like, so it stays open there.
func _place_beside_piles() -> void:
	var choosing: StockpilePanel = panel
	var in_view := _room_over_bar() if build_mode.is_on else Rect2(Vector2.ZERO, size)
	var seen := choosing.asking().map(_pile_on_screen).filter(func(at): return at.intersects(in_view))
	if seen.is_empty() and not build_mode.is_on:
		put_off_panel()
		return
	if seen.is_empty():
		if not choosing.is_placed:
			choosing.position = ((in_view.size - choosing.size) / 2.0).round().max(Vector2.ZERO)
		return
	var first: Rect2 = seen[0]
	var all: Rect2 = seen.reduce(func(sum, at): return sum.merge(at), first)
	var is_clear := func(clear_of: Rect2) -> bool:
		return Rect2(Vector2.ZERO, size).encloses(choosing.get_rect()) and not choosing.get_rect().intersects(clear_of)
	if choosing.is_placed and (is_clear.call(all) or choosing.is_over_some and is_clear.call(first)):
		return
	choosing.is_placed = true
	# Clear of all of them if it can be, and at least of the first. Over the tray only if there's no other room.
	for clear_of: Rect2 in [all, first]:
		choosing.is_over_some = clear_of != all
		for room: Rect2 in [_room_over_bar(), Rect2(Vector2.ZERO, size)]:
			for is_narrow: bool in [false, true]:
				choosing.is_narrow = is_narrow
				choosing.reset_size()
				var at := beside(choosing.size, clear_of.grow(Hud.GAP), room.grow(-Hud.MARGIN))
				if at != Vector2.INF:
					choosing.position = at
					return
	# No room at all: the far side of the window.
	choosing.position = Vector2(size.x - choosing.size.x if first.get_center().x < size.x / 2.0 else 0.0, maxf(0.0, (size.y - choosing.size.y) / 2.0)).round()


# Where something this big goes to be clear of a place and still in the room: in the middle of the side that has the most
# to spare. INF if it doesn't fit on any.
static func beside(what: Vector2, clear_of: Rect2, room: Rect2) -> Vector2:
	var best := Vector2.INF
	var most := -1.0
	var from := clear_of.position.clamp(room.position, room.end)
	var to := clear_of.end.clamp(room.position, room.end)
	for free: Rect2 in [Rect2(room.position, Vector2(from.x - room.position.x, room.size.y)), Rect2(to.x, room.position.y, room.end.x - to.x, room.size.y),
			Rect2(room.position, Vector2(room.size.x, from.y - room.position.y)), Rect2(room.position.x, to.y, room.size.x, room.end.y - to.y)]:
		var spare := minf(free.size.x - what.x, free.size.y - what.y)
		if spare >= 0.0 and spare > most:
			most = spare
			best = (free.position + (free.size - what) / 2.0).round()
	return best


# Closed without choosing: the rest that were waiting aren't asked about either.
func _close_pile() -> void:
	_new_piles.clear()
	close_panel()


func _open_sell(id: int) -> void:
	_open(SellPanel.new(id))


# Y's Edit. Y comes back to the same till once it's done.
func _edit_till(id: int) -> void:
	_open(SellPanel.new(id, true))


func _close_sell() -> void:
	var is_edit: bool = panel.is_edit
	var till: int = panel.ids[0]
	var is_there: bool = Session.state.builds.has(till)
	var zone: int = Zones.zone_of(Session.state, till) if is_there else panel.zone
	close_panel()
	if is_edit:
		open_business(BusinessPanel.COUNTERS, zone)
		if panel is BusinessPanel and is_there:
			panel.go_to(till)


func _can_ask() -> bool:
	if not is_at_stop() or folks.is_away() or folks.is_asleep() or folks.is_out() or _is_down() or map.visible or talk != null or _wheel != null:
		return false
	if around.arrival != null or around.has_menu() or around.showing != "" or around.notice.visible:
		return false
	if hands.is_dragging() or _since_click == 0.0:
		return false
	# Nor over a roof that's being chosen.
	return build_mode.is_on and tray.roof_card == null and _since_click > CLICKS_OVER or not build_mode.is_on and worker.jobs.list.is_empty()


func _open(with: ChunkyPanel) -> void:
	take_over()
	close_panel()
	close_roofs()
	panel = with
	panel.connect("closed", _close_sell if panel is SellPanel else _close_pile if panel is StockpilePanel else close_panel)
	_sounds.play("store_open" if panel is StoragePanel or panel is BinPanel else "open_up")
	add_child(panel)
	# On the host, what it asked for as it opened may have been refused already, and that shuts it.
	if panel != null:
		move_child(panel, around.get_index())


func close_panel() -> void:
	if panel is BusinessPanel or panel is StockpilePanel:
		hands.show_outlines([])
	if panel is CharacterPanel or panel is StoragePanel or panel is StockpilePanel or panel is BinPanel:
		drag.settle()
		drag.targets = _slot_targets()
	if panel is PhonePanel or panel is ScrapStrip or panel is FurnaceStrip or panel is AnvilStrip or panel is BenchStrip or panel is WedgeStrip:
		panel.put_away()
	if panel is NadinesPage and talk != null:
		talk.is_behind = false
	if panel != null:
		_sounds.play("store_close" if panel is StoragePanel or panel is BinPanel else "shut")
		panel.queue_free()
		panel = null


# The price tags over the displays in the shop I'm standing in, for Overlay. None anywhere else, nor over a display under a
# roof that's still on.
func price_tags() -> Array:
	return seen_tags(_town_folk.tags_in(Town.shop_at(folks.spot)), can_see) if folks.place == Town.IN_TOWN else []


# The tags whose display's middle can be seen.
static func seen_tags(tags: Array, can_see_it: Callable) -> Array:
	return tags.filter(func(tag): return can_see_it.call(tag.cell))


# A closer look at what's on a display in town, to buy it.
func look_closer(display: int) -> void:
	var card := BuyCard.new(display)
	# Asked, it waits for the host's answer. Not asked at all, Buy can be pressed again, as a new ask.
	card.wants.connect(func(which: int, deliver: bool):
		var args := {"display": which, "deliver": deliver, "many": card.many, "ask": card.ask}
		if not Session.ask("buy", args, buy_tag(which, card.ask)):
			card.stop_waiting()
			card.is_asking = false
			card.buy_button.disabled = false)
	_open(card)


# What a buy from a display is tagged with, so its answer goes to that display's card, for that ask, only.
static func buy_tag(display: int, ask: int) -> String:
	return "buy:%d:%d" % [display, ask]


# The host's answer to Buy. Bought, the price of as many as were bought goes up off me as money paid does, and the card
# closes.
func _heard_buy(why: String) -> void:
	if why == "":
		_overlay.float_up("coin", "-$%d" % panel.paid, folks.spot, -1, false)
	panel.hear(why)


# The card sits in the third of the screen away from me and the display, so it never covers me, what I'm looking at or a
# friend beside me, and above the hotbar, or the cab's strip while it shows. Which side is chosen as it opens, and kept. It
# closes once I walk off, the cab takes me, or I'm anywhere but town.
func _place_buy_card() -> void:
	if folks.place != Town.IN_TOWN or RideView.cab_of(Session.state, Session.me) != "" \
			or not TownHands.can_keep_looking(Session.state, Session.me, folks.spot, panel.display):
		close_panel()
		return
	var card: BuyCard = panel
	if card.side == 0:
		var shown_at := Rect2(Town.area_of(Town.layout().builds[card.display])).get_center()
		var me := screen.on_screen(Vector3(folks.spot.x, 0.0, folks.spot.y)).x
		var it := screen.on_screen(Vector3(shown_at.x, 0.0, shown_at.y)).x
		card.side = 1 if (me + it) / 2.0 <= size.x / 2.0 else -1
	card.position = buy_card_at(card.size, size, _panel_bottom(), card.side)


# How far down a panel may go: to the hotbar, or the cab's strip while it shows.
func _panel_bottom() -> float:
	return cab_strip.position.y - Hud.GAP if cab_strip.visible else hud.top_of_bar()


# Where the BuyCard goes on a screen this big, with the room above bottom: centred in the third on side (1 right, -1 left),
# kept on the screen, and halfway down the room.
static func buy_card_at(card: Vector2, screen_size: Vector2, bottom: float, side: int) -> Vector2:
	var middle := screen_size.x * (5.0 / 6.0 if side > 0 else 1.0 / 6.0)
	var x := clampf(middle - card.x / 2.0, Hud.MARGIN, maxf(Hud.MARGIN, screen_size.x - card.x - Hud.MARGIN))
	return Vector2(roundf(x), maxf(0.0, roundf((bottom - card.y) / 2.0)))


# Building stays to the left, so there's land to look at. Walking away from storage, or whatever else a
# panel's for, closes it.
func _place_panel() -> void:
	if panel == null:
		hud.make_way(0.0)
		return
	if panel is PrepStrip or panel is MillStrip or panel is ScrapStrip or panel is FurnaceStrip or panel is AnvilStrip or panel is BenchStrip:
		_place_strip()
		return
	if panel is CartPanel:
		_place_cart()
		return
	if panel is WedgeStrip:
		_place_wedges()
		return
	# A sideways phone goes under the clock in the corner, so it never covers it.
	var top := hud.corner().end.y if panel is PhonePanel and panel.is_sideways else 0.0
	var room := Vector2(size.x, hud.top_of_bar() - top)
	if panel is PhonePanel:
		panel.room = room - Vector2.ONE * Hud.MARGIN
	if panel is BusinessPanel or panel is SellPanel or panel is PresentsPanel:
		panel.room = room - Vector2.ONE * Hud.MARGIN * 2.0
	if panel is CharacterPanel:
		_place_menu()
		return
	panel.reset_size()
	if panel is StockpilePanel:
		hud.make_way(0.0)
		_place_beside_piles()
		return
	panel.position = ((room - panel.size) / 2.0).round().max(Vector2.ZERO) + Vector2(0.0, top)
	hud.make_way(0.0)
	# Y works from anywhere, so walking never closes it. Nor does it take Nadine's page away.
	if panel is BusinessPanel or panel is SellPanel or panel is NadinesPage:
		return
	# Asking about taking down sits over the land above the tray. It stops if build mode closes or
	# nothing's picked out.
	if panel is TakeDownPanel or panel is ClearPlansPanel:
		if not build_mode.is_on or panel is TakeDownPanel and not hands.has_selection():
			close_panel()
			return
		var land := Vector2(size.x, size.y - tray.height())
		panel.position = ((land - panel.size) / 2.0).round().max(Vector2.ZERO)
		return
	if panel is PhonePanel:
		return
	if panel is BuyCard:
		_place_buy_card()
		return
	# Asking about a bed stops once it's gone or I've walked off. One I'd walk over to is out of reach already.
	if panel is SleepPanel:
		var is_gone: bool = panel.bed != 0 and not Session.state.builds.has(panel.bed)
		if is_gone or panel.is_over_there and folks.spot.distance_to(panel.asked_at) > 1.0:
			close_panel()
		elif panel.bed != 0 and not panel.is_over_there and Plot.far_from(folks.spot, Plot.area(Session.state.builds[panel.bed])) > Homestead.REACH + 0.4:
			close_panel()
		return
	if Plot.far_from(folks.spot, Plot.area(Session.state.builds[panel.id])) > Homestead.REACH + 0.4:
		close_panel()


# My backpack and crafting go under the clock and what I'm making, and above the hotbar, which stacks are dragged to. The top
# left corner stays put as crafting folds away and comes back, and as more's made, so what's under the mouse never moves.
func _place_menu() -> void:
	hud.make_way(0.0)
	var top := hud.corner().end.y + Hud.GAP
	# In a narrow window the Phone button's over the end of the hotbar.
	var bottom := minf(_panel_bottom(), hud.phone_button().get_global_rect().position.y) - Hud.GAP
	# News comes up over the hotbar, and the menu stops short of it unless the window's too small for both.
	bottom = minf(bottom, maxf(_panel_bottom() - News.high_with(2), top + panel.least_high()))
	var whole := Rect2(Hud.MARGIN, top, size.x - Hud.MARGIN * 2.0, bottom - top)
	var space := whole
	# In the middle, unless the guide's there. Then it's only as far over as it takes to clear that.
	if guide_card.visible:
		space = space.grow_side(SIDE_LEFT, space.position.x - guide_card.get_global_rect().end.x - Hud.GAP)
	panel.why_not = why_no_crafting()
	_put_menu(space)
	var over: float = panel.position.x + panel.size.x - (size.x - Hud.MARGIN)
	if not guide_card.visible or over <= 0.5:
		return
	# In a small window the card gets narrower first. If that's not enough, it goes, and the menu's back in the middle.
	if guide_card.at_most > GuideCard.LEAST:
		guide_card.at_most = maxf(floorf(guide_card.size.x - over), GuideCard.LEAST)
	else:
		guide_card.visible = false
		_put_menu(whole)


func _put_menu(space: Rect2) -> void:
	panel.room = space.size
	var most: Vector2 = panel.fullest()
	panel.position = Vector2(maxf((size.x - most.x) / 2.0, space.position.x), space.position.y + (space.size.y - most.y) / 2.0).round()
	panel.at_most = space.end.y - panel.position.y
	panel.reset_size()


# Making food goes along the bottom, so the counter and the road stay in view. Walking off closes it, which frees the table
# before the host notices I've gone.
func _place_strip() -> void:
	if not Session.state.builds.has(panel.id) or Plot.far_from(folks.spot, Plot.area(Session.state.builds[panel.id])) > Homestead.REACH + 0.4:
		close_panel()
		return
	_sit_strip(MillStrip.WIDE if panel is MillStrip else ScrapStrip.WIDE if panel is ScrapStrip or panel is FurnaceStrip or panel is AnvilStrip or panel is BenchStrip else PrepStrip.WIDE)


# Whether a strip for working by hand is along the bottom, for the news to go over.
func has_strip() -> bool:
	return panel is PrepStrip or panel is MillStrip or panel is ScrapStrip or panel is FurnaceStrip or panel is AnvilStrip or panel is BenchStrip or panel is WedgeStrip


# In the ore cart from the one beside me: straight there if there's only one other place, or if a friend's getting in it already. It asks which if there's more, or if
# I've something to send up.
func ride_from(from: Vector2i) -> void:
	var state := Session.state
	if from == Mine.NOWHERE or Session.me in state.mine.ride.get(from, {}).get("by", []):
		return
	var stops := Landings.stops(state)
	if stops.size() < 2:
		around.news.say(Landings.NO_LANDINGS, 9.0)
	elif state.mine.ride.has(from):
		Session.ask("cart_ride", {"to": state.mine.ride[from].to})
	elif stops.size() == 2 and not CartPanel.can_send(state, from):
		Session.ask("cart_ride", {"to": stops[0] if from == stops[1] else stops[1]})
	else:
		_open(CartPanel.new(from))
		panel.picked.connect(func(to: Vector2i) -> void:
			close_panel()
			Session.ask("cart_ride", {"to": to}))
		panel.sent.connect(func() -> void:
			close_panel()
			Session.ask("ore_send"))


# It closes once I've walked off, or a friend's picked where to.
func _place_cart() -> void:
	if not mine_hands.is_in() or Landings.at(Session.state, folks.spot, Landings.GETS_IN + 0.4) != panel.from or Session.state.mine.ride.has(panel.from):
		close_panel()
		return
	panel.reset_size()
	panel.position = ((size - panel.size) / 2.0).round()


# Where the ore cart I'm in's off to, from when it goes till I'm there, or NOWHERE.
func _cart_goes_to() -> Vector2i:
	var rides: Dictionary = Session.state.get("mine", {}).get("ride", {})
	for from: Vector2i in rides:
		if rides[from].goes and Session.me in rides[from].by and folks.place == Mine.IN_MINE:
			return rides[from].to
	return Mine.NOWHERE


# Where I am in the mine. In Wal's cab it's where that stops, as till I'm out of it I'm still down as where I got in at the stop.
func _mine_spot() -> Vector2:
	return Mine.RANK if folks.is_riding() else folks.spot


# Out of the ore cart, somewhere else in the mine: all of what's drawn is of there, before the black lifts.
func _come_out_of_cart() -> void:
	mine_hands.let_go()
	close_panel()
	_hiding.clear()
	_mine_look.arrive([folks.spot])
	_look_at_middle()
	_sounds.play("moved")


# The wedges, for the deposit I'm at. It closes once I walk off, or I'm not in the mine any more.
func open_wedges(first: Vector2i) -> void:
	_open(WedgeStrip.new(first, _sounds.play, mine_hands.people))


func _place_wedges() -> void:
	if not mine_hands.is_in() or Mine.deposit_at(panel.first) != panel.first or Mine.far_from_deposit(folks.spot, panel.first) > Homestead.REACH + 0.4:
		close_panel()
		return
	_sit_strip(WedgeStrip.WIDE)


# A strip, along the bottom above the hotbar.
func _sit_strip(wide: float) -> void:
	panel.custom_minimum_size.x = minf(size.x - Hud.MARGIN * 2.0, wide)
	panel.reset_size()
	panel.position = Vector2((size.x - panel.size.x) / 2.0, hud.top_of_bar() - panel.size.y - Hud.MARGIN).round()
	hud.make_way(0.0)


# While I'm making food by hand, my character chops at the table, for everyone to see.
func _chop_while_prepping() -> void:
	var is_prepping: bool = Session.state.get("prepping", {}).get(Session.me, {}).get("by_hand", false)
	if is_prepping and folks.work in ["", "knife"]:
		folks.work = "knife"
		folks.pace = KNIFE_PACE
	elif not is_prepping and folks.work == "knife":
		folks.work = ""


# While I turn a hand mill's handle, what I'm doing says which way, and every PC turns that mill's top stone with it.
func _turn_mill() -> void:
	var way := 0.0
	if panel is MillStrip and panel.stone.is_turning():
		way = panel.stone.way()
	if way != 0.0 and (folks.work == "" or folks.work in Messages.MILLING):
		folks.work = Messages.MILLING[0] if way > 0.0 else Messages.MILLING[1]
	elif way == 0.0 and folks.work in Messages.MILLING:
		folks.work = ""


# While I'm taking scrap apart, working a furnace, tapping at an anvil or making something at a bench, my character's at it too, for everyone to see.
func _work_metal() -> void:
	var doing := ""
	if panel is ScrapStrip and panel.is_busy():
		doing = "spanner"
	elif panel is FurnaceStrip and panel.is_busy():
		doing = "bellows"
	elif panel is AnvilStrip and panel.is_busy():
		doing = "mallet"
	elif panel is BenchStrip:
		doing = panel.doing()
	if doing != "" and (folks.work == "" or folks.work in Messages.METAL):
		folks.work = doing
		folks.pace = panel.pace() if panel is BenchStrip else METAL_PACE
	elif doing == "" and folks.work in Messages.METAL:
		folks.work = ""


# The same in the mine: with the Off hand picked, my light, and with it out in the dark, how to get it back.
func _what_in_the_mine() -> Array:
	var me: Dictionary = Session.state.people[Session.me]
	var is_lit: bool = me.get("light_on", false)
	if hands.is_off_hand and Homestead.has_flashlight(me):
		return [{"words": LIGHT_HINT % ("off" if is_lit else "on")}]
	# The way home can wait till Wal's done, unless I've gone in without him.
	var is_waiting := _wal.is_telling() and not Mine.is_underground(folks.spot)
	var hint := [] if is_waiting and mine_hands.can_hop_in() else mine_hands.hint()
	if is_waiting:
		return hint + [Keys.part("stop"), {"words": WalScene.SKIPS}]
	if hint.is_empty() and not is_lit and Mine.is_underground(folks.spot):
		if not Homestead.has_flashlight(me):
			return [{"words": LIGHT_IN_BAG if Carry.count(me, "flashlight") > 0 else NEEDS_LIGHT}]
		return [Keys.part("off_hand"), {"words": "then click: light on"}]
	return hint


# What I can do right now, for the line above the hotbar.
func _what_now() -> Array:
	var state := Session.state
	if mine_hands.is_in():
		return _what_in_the_mine() if panel == null and not map.visible else []
	# Nothing to do at the stop from town or the cab, so no hint about it. At the rank, F hops in.
	if folks.is_away():
		return town_hands.hint() if panel == null and not map.visible else []
	if state.people[Session.me].asleep:
		var here := Session.people_here()
		var asleep := here.filter(func(name): return state.people[name].asleep).size()
		var wake := Homestead.wake_of(state.people[Session.me])
		var words := "Asleep until %s" % Day.words(wake) if wake > 0.0 else "Good night"
		if here.size() > 1:
			words = "%d of %d asleep" % [asleep, here.size()] + (", you until %s" % Day.words(wake) if wake > 0.0 else "")
			# Why the night isn't going any faster.
			var still_out := TownWords.still_out(state) if state.hour >= Day.CAN_SLEEP_FROM and not Finding.is_on(state) else ""
			if still_out != "":
				words += ". " + still_out.trim_suffix(".")
		if Finding.is_on(state):
			return [{"words": words}]
		return [{"words": words}, Keys.part("sleep"), {"words": "Get up"}]
	var held_by := Larks.held_by(state.people[Session.me])
	if held_by != "":
		return [{"words": "%s has you! Hold any key to wriggle free" % held_by}]
	if folks.is_larking():
		return []
	if folks.holding_up() != "":
		return [{"words": "Click to throw %s. Right click to put them down" % folks.holding_up()}]
	if _to_bed != null:
		return [{"words": "Going to bed"}, {"key": "Esc"}, {"words": "Stop"}]
	if folks.is_seated() and hands.mode == "" and panel == null and not map.visible:
		return [{"words": "Walk to get up"}, Keys.part("craft"), {"words": "Craft"}]
	if hands.mode == Hands.HANGING:
		var words := hands.note if hands.note != "" else "Click the next post or wall" if hands.is_hanging_from() else Hands.HOOK_HINT
		var undo := [Keys.part("undo_string"), {"words": "Undo"}] if hands.can_undo() else []
		return [{"words": words}, {"key": "Ctrl"}, {"words": "Same start"}] + undo + [{"key": "Esc"}, {"words": "Stop"}]
	if hands.mode == Hands.DRAWING:
		var other := Hands.other_kind(hands.what)
		var parts := [{"words": Things.PIECES[hands.what].name}]
		if hands.what == "door":
			parts += [Keys.part("turn"), {"words": "Opens another way"}]
		if other != hands.what:
			parts += [Keys.part("turn"), {"words": Things.PIECES[other].name.get_slice(" ", 0)}]
		return parts + [{"key": "Esc"}, {"words": "Stop"}]
	# Dragging one build's ghost to plan its move.
	if hands.mode == Hands.MOVING:
		var why_not := hands.why_not_put() if state.builds.has(hands.moving) else ""
		return [{"words": "Let go where it goes" if why_not == "" else why_not}] + _turns() + _tilts() + [{"key": "Esc"}, {"words": "Put it back"}]
	if hands.mode == Hands.PLACING:
		var why := hands.why_not()
		if hands.would_plan():
			var short := Carpentry.still_needs(Things.BUILDS[hands.what].cost, hands.has_of)
			why = "%s You can still plan it" % short if short != "" else "%s, as a plan" % hands.name_to_place()
		return [{"words": hands.name_to_place() if why == "" else why}] + _turns() + _tilts() + [{"key": "Esc"}, {"words": "Stop"}]
	# Nothing's done from the map, so nothing else is offered there.
	if map.visible:
		return [Keys.part("build_mode"), {"words": "Build mode"}] if is_at_stop() else []
	if _picking_post != "":
		var one: Dictionary = Session.state.get("staff", {}).get(_picking_post, {})
		if one.is_empty() or not one.job in ["counter", "prep"]:
			_picking_post = ""
		else:
			return [{"words": "Click the %s %s will work at" % ["counter or bell" if one.job == "counter" else "prep table", _picking_post]}, {"key": "Esc"}, {"words": "Cancel"}]
	# Facing Wal's cab at the stand, F hops in before anything else it would do, so the hint says so before a chat or setting
	# something down, as F does.
	if panel == null and hands.can_hop_in():
		return [Keys.part("use_facing"), {"words": TownHands.HOP_IN}]
	var far_diner := []
	var diner := _diner_at_pointer(far_diner)
	if diner != 0:
		return order_hint(state, Session.me, diner, true)
	if not far_diner.is_empty() and _customer_to_serve() == 0:
		return [{"words": "Go closer to hand over the %s" % dish_name(state.meal_orders[far_diner[0]].dish)}]
	var far := []
	var chat := _chat_with(far)
	if chat != 0 and chat == Session.state.get("applicant", {}).get("id", 0):
		return [{"words": "Click to talk to %s about work" % RestTalk.name_of(Session.state, chat)}]
	if chat != 0 and chat in [Farmer.waiting_id(Session.state), Passerby.waiting_id(Session.state)]:
		return [{"words": "Click to talk to %s" % RestTalk.name_of(Session.state, chat)}]
	if chat != 0:
		var waits_for: String = state.get("meal_orders", {}).get(chat, {}).get("dish", "")
		var first := [] if waits_for == "" else [{"words": "%s." % (WAITING_FOR % dish_name(waits_for))}]
		return first + [{"words": "Click to chat with %s" % RestTalk.name_of(Session.state, chat)}]
	if not far.is_empty() and _customer_to_serve() == 0:
		return [{"words": "Go closer to chat with %s" % RestTalk.name_of(Session.state, far[0])}]
	var friend := _friend_beside()
	if friend != "":
		return [{"words": "Click to pick up %s" % friend}]
	# Something made already, in my hand, that goes down as it is.
	if hands.is_setting_down():
		var why := hands.why_not_set_down()
		return [{"words": "Click to set it down" if why == "" else why}, Keys.part("turn"), {"words": "Turn"}] + _tilts()
	# A waiting customer in front of me that F does something for comes before a seat or anything to use, as F does. One
	# F does nothing for is only said once there's nothing else for F to do.
	var customer := _customer_ahead()
	if customer != 0 and order_ask(state, Session.me, customer) != "":
		return order_hint(state, Session.me, customer)
	if panel == null and hands.seat_beside() != 0:
		var is_ours: bool = state.builds[hands.seat_beside()].get("is_private", false)
		return [Keys.part("use_facing"), {"words": "Sit down"}, Keys.part("backpack"), {"words": "Backpack"}, Keys.part("private_seat"), {"words": "Let visitors sit here" if is_ours else "Keep it just for us"}]
	if panel == null and hands.usable() != 0:
		var build: Dictionary = state.builds[hands.usable()]
		if build.what == "pallet":
			return [Keys.part("use_facing"), {"words": "Open"}, Keys.part("use_facing", true), {"words": "Take everything"}]
		# A fridge with a dish in it is for plates; with only other food, it reads like a crate. A hotbox the same, while it has a
		# hot one to take: with only dried food, it reads like storage. Plates go back only where they're kept.
		var going := plates_going_in(state.people[Session.me], build)
		var to_take: bool = build.get("slots", []).any(func(slot): return slot != null and Dishes.is_dish(slot.item)) if build.what == "fridge" \
				else Dishes.HOT.any(func(dish): return Hot.hot_count(build.get("slots", []), dish) > 0) if build.what == "hotbox" else false
		if build.what in Kitchen.PLATES_FROM and (not going.is_empty() or to_take):
			return [{"words": "Click to take a plate"}] + ([Keys.part("use_facing"), {"words": "Put the plates back"}] if not going.is_empty() else [])
		if Things.is_pile(build.what):
			return [Keys.part("use_facing"), {"words": "Pick up %s" % Things.some(build.slots[0].item, build.slots[0].count)}]
		if build.what == Things.BLANK_PILE:
			return [{"words": CHOOSE_PILE}]
		if Things.is_stockpile(build.what):
			var is_empty: bool = Bag.count(build.slots, Things.piled_in(build.what)) == 0
			return [{"words": Things.BUILDS[build.what].name + (", empty" if is_empty else "")}, Keys.part("use_facing"), {"words": "Open"}, Keys.part("use_facing", true), {"words": "Put it all in"}]
		if build.has("slots"):
			return [Keys.part("use_facing"), {"words": "Open"}, Keys.part("use_facing", true), {"words": "Take everything" if StoragePanel.is_for_taking(build) else "Put in what matches"}]
		if build.what == Sharpening.ANVIL and _is_for_sharpening(hands.usable()):
			return [{"words": Sharpening.words(state, hands.usable(), Session.me, _held_item(), FurnaceStrip.has.bind(build))}]
		if Things.BUILDS[build.what].get("makes", false):
			return [{"words": "Click to work at it" if Making.has_work(state, hands.usable()) else "Click to open"}]
		if build.what == "prep_table":
			return [{"words": "Click to make food"}]
		if build.what == "hand_mill":
			return [{"words": "Click to mill wheat into flour"}]
		if build.what == Scrap.BAY:
			var why := Scrap.why_not(state, hands.usable(), Session.me)
			return [{"words": why if why != "" else Scrap.CLICK}]
		if build.what == Smelting.FURNACE:
			var by := Homestead.hands_on_by(state, hands.usable())
			var is_theirs: bool = by not in ["", Session.me] and Smelting.cool_ones(build, Ages.cook_now) <= 0 and not (Smelting.is_cast_cool(build, Ages.cook_now) and Smelting.casting(build).by == Session.me)
			return [{"words": Smelting.ON_IT % by if is_theirs else _words_for_furnace(hands.usable())}]
		if build.what == "oven":
			var held_now := _held_item()
			var carried := Baking.carries(state.people[Session.me])
			return [{"words": Baking.words(build, Baking.next(build, held_now, carried, Ages.cook_now), held_now, carried, Ages.cook_now,
				_bakers_clock())}]
		if build.what == "menu_board":
			var why := Promotion.why_no_pick(state, hands.usable())
			return [{"words": why if why != "" else BOARD_HINT}]
		if build.what == "help_wanted":
			return [{"words": "Click to see who works here"}]
		var serves := Dishes.spot_for(state, hands.usable())
		if serves != 0:
			# A bell on a counter is the counter.
			build = state.builds[serves]
			return _away_first(state, build, _serving_hint(state, serves, build))
		if Parking.is_bay(build.what):
			return [{"words": "Click to choose who parks here"}]
		if build.what in ["donation_box", Tills.BOX]:
			if is_new_box(state, hands.usable()):
				return _away_first(state, build, [{"words": CHOOSE_SELLS}])
			var emptying := [{"words": "Nothing in it yet"}]
			if build.get("coins", 0) > 0:
				emptying = [{"words": "$%d in it. Click to empty it" % build.coins}]
			elif not build.get("notes", []).is_empty():
				emptying = [{"words": "Click to read the notes"}]
			return _away_first(state, build, emptying) if build.what == Tills.BOX else emptying
		if build.what == "bin":
			if Homestead.has_waste(state.people[Session.me]):
				return [{"words": "Click to throw out rotten, burnt or cold food you carry"}]
			var throws: Variant = hands.in_hand()
			return [Keys.part("use_facing"), {"words": "Look in the bin"}] + ([{"words": BIN_HINT}] if throws != null and not Hands.stays_with_me(throws.item) else [])
		if build.what == "fryer":
			var held := _held_item()
			var next := Frying.next(build, held, Fryers.carries(state.people[Session.me]), Ages.cook_now)
			return fryer_words(build, next, state.people[Session.me], held, Ages.cook_now,
				_nudges.clock() if Perks.has(state, Whose.id_of(state, Session.me), Trades.COOK, Perks.CLOCK) else -1.0)
		if RadioDial.is_radio(build.what):
			return [Keys.part("use_facing"), {"words": "Tune the radio"}]
		if build.what == "tank" and _has_can():
			# Only tank water goes back in, so there's nothing to pour with only pond water in the can.
			var me: Dictionary = Session.state.people.get(Session.me, {})
			var can_pour: bool = int(me.get("water", 0)) > int(me.get("pond", 0))
			return [{"words": "Click to fill the can"}, Keys.part("use_facing"), {"words": "Pour it in"}] if can_pour else [{"words": "Click to fill the can"}]
		if build.what in Hands.WATER_FROM and _fills_bottle() and Pipes.has_water(state, build):
			return [{"words": "Click to fill your water bottle"}]
		if build.what == "tank":
			var words := "Click to see the tank. %d of %d" % [Water.level(state), Water.holds(build)]
			return [{"words": words if Water.next_size(state).is_empty() else words + ". You can make it bigger"}]
		if build.what in Pipes.TAKERS and not Pipes.has_water(state, build):
			return [{"words": "Not joined to the tank. Click to join it up"}]
		if build.what in Hands.WATER_FROM:
			return [{"words": "Click to fill the can"}]
		if build.what == "sign":
			return [Keys.part("use_facing"), {"words": SIGN_HINT}] + ([{"words": BusinessPanel.CLOSED}] if state.is_closed else [])
		if build.what == Mailbox.WHAT:
			return [Keys.part("use_facing"), {"words": PRESENT_HINT if Christmas.has_one(state, Session.me) else "Read the paper"}]
		if build.what == Christmas.TREE:
			return [Keys.part("use_facing"), {"words": PRESENT_HINT if Christmas.has_one(state, Session.me) else TREE_HINT}]
		return [Keys.part("use_facing"), {"words": "Sleep here"}]
	if customer != 0:
		return order_hint(state, Session.me, customer)
	if panel == null and hands.can_put_down() and not hands.has_put_down:
		return [{"words": "Right click the ground to put it down"}]
	# The Off hand picked, with the flashlight in it: a click lights it.
	var me: Dictionary = state.people[Session.me]
	var off: Variant = me.get("off_hand")
	if panel == null and hands.is_off_hand and off != null and off.item == "flashlight":
		return [{"words": LIGHT_HINT % ("off" if me.get("light_on", false) else "on")}]
	# Standing in a zone with nothing else open, Y is its business.
	var zone := Zones.zone_at(state, Vector2i(folks.spot.floor()))
	if (panel == null or panel is BusinessPanel) and zone != 0 and state.zones.has(zone):
		return [Keys.part("business"), {"words": state.zones[zone].name}] + ([{"words": BusinessPanel.CLOSED}] if state.is_closed else [])
	return []


# A till's own name comes first. One outside every zone sells nothing, and Y can't show it, so its hint says so next.
static func _away_first(state: Dictionary, till: Dictionary, line: Array) -> Array:
	var away := Zones.not_in_a_shop(state, till)
	var called := Tills.given_name(till)
	return ([{"words": called + ":"}] if called != "" else []) + ([{"words": away}] if away != "" else []) + line


# What a counter or bell says on hover: how to serve, or why I can't.
func _serving_hint(state: Dictionary, serves: int, build: Dictionary) -> Array:
	var ticket: Variant = build.get("ticket")
	var shut: String = Tills.why_shown_closed(state, serves)
	# Whoever's already queueing is still served, so the closed words only fit when nobody's waiting.
	var is_idle: bool = build.get("waiting", 0) == 0 and ticket == null
	if not is_idle:
		shut = ""
	if _asks_what_to_sell(serves):
		return [{"words": CHOOSE_SELLS}]
	if not Dishes.can_serve_from(state, build, folks.spot):
		return [{"words": "Stand behind it to serve" if shut == "" else shut}]
	if ticket == null:
		return [{"words": "Open. Nobody's waiting" if shut == "" else shut}]
	if ticket.has("item"):
		return [Keys.part("use_facing"), {"words": "Serve %s" % Things.some(ticket.item, ticket.many)}]
	if ticket.get("order", false):
		return taking_hint(ticket)
	return wants_words(state, Session.me, ticket.dish)


# At a till that takes orders, with an order ticket: take it, or with its dish Out of it there, say so.
static func taking_hint(ticket: Dictionary) -> Array:
	if ticket.get("out", false):
		return [{"words": OUT_HERE}, Keys.part("use_facing"), {"words": SAY_OUT}]
	return [Keys.part("use_facing"), {"words": TAKE_ORDER}]


# Whether I'm behind a counter or bell with a ticket: F there is for the till, whoever's in front of me.
func _at_ticket() -> bool:
	var usable := hands.usable()
	var serves := Dishes.spot_for(Session.state, usable) if usable != 0 else 0
	if serves == 0:
		return false
	var build: Dictionary = Session.state.builds[serves]
	return build.get("ticket") != null and Dishes.can_serve_from(Session.state, build, folks.spot)


# The waiting customer in front of me (customer_ahead), with no panel open, nothing in my hands' way and no till's ticket
# before me, or 0. spots is {id: {at}}, or null for where they are on the road now. The till's looked for (through every
# build) only with someone in front of me.
func _customer_ahead(spots: Variant = null) -> int:
	var orders: Dictionary = Session.state.get("meal_orders", {})
	if orders.is_empty() or panel != null or hands.mode != "" or folks.is_seated():
		return 0
	var id := customer_ahead(Session.state, folks.spot, folks.f_faces(), _highway.spots_of(orders.keys()) if spots == null else spots)
	return 0 if id == 0 or _at_ticket() else id


# The customer in front of me that F does something for (order_ask), or 0.
func _customer_to_serve(spots: Variant = null) -> int:
	# The customers are at the stop, so none's in front of me in town or the cab.
	if folks.is_away():
		return 0
	var id := _customer_ahead(spots)
	return id if id != 0 and order_ask(Session.state, Session.me, id) != "" else 0


# The nearest customer waiting for food (in state.meal_orders) within CUSTOMER_REACH of me and CUSTOMER_CONE of the way I
# face, or 0. spots is {id: {at}}.
static func customer_ahead(state: Dictionary, at: Vector2, facing: float, spots: Dictionary) -> int:
	var orders: Dictionary = state.get("meal_orders", {})
	var out := 0
	var best := INF
	for id in spots:
		if not orders.has(id):
			continue
		var there: Vector2 = spots[id].at
		var far := at.distance_to(there)
		if far > CUSTOMER_REACH or far >= best or far > 0.0 and absf(angle_difference(facing, (there - at).angle())) > CUSTOMER_CONE:
			continue
		best = far
		out = id
	return out


# What F asks of the host for a waiting customer: "bring" them the dish in my hands, "tell" them their dish is Out of it,
# or "" for nothing. A plate I could bring comes first: holding it, it isn't out.
static func order_ask(state: Dictionary, me: String, id: int) -> String:
	var order: Dictionary = state.get("meal_orders", {}).get(id, {})
	if order.is_empty():
		return ""
	var person: Dictionary = state.people.get(me, {})
	if Service.in_hand(person, order.dish) > 0:
		return "bring"
	if order.state == MealOrders.OUT and order.by == "":
		return "tell"
	return "bring" if order.dish in Plates.dishes(person) else ""


# The hint over a waiting customer in front of me: say we're out of it, hand over the dish, or what they're waiting for.
# by_click is for one under the mouse.
static func order_hint(state: Dictionary, me: String, id: int, by_click := false) -> Array:
	var order: Dictionary = state.meal_orders[id]
	var one := dish_name(order.dish)
	match order_ask(state, me, id):
		"tell":
			return [Keys.part("use_facing"), {"words": SAY_OUT}]
		"bring":
			var person: Dictionary = state.people[me]
			if Dishes.is_hot(order.dish) and Kitchen.soonest_cold(person.get("plates", []), order.dish) == -1:
				return [{"words": Kitchen.COLD_PLATE}]
			return [{"words": "Click to hand over the %s" % one}] if by_click else [Keys.part("use_facing"), {"words": HAND_OVER % one}]
	return [{"words": WAITING_FOR % one}]


# A dish's name for a hint, in lower case: "garden salad", "bag of hot chips".
static func dish_name(dish: String) -> String:
	return Things.ITEMS[dish].one.to_lower()


# What the tray's holding card says I'm holding: what I'm drawing, placing or hanging, or the build whose ghost I'm dragging
# to plan its move, so its keys show; or "" for nothing.
func _holding() -> String:
	if hands.mode in [Hands.DRAWING, Hands.PLACING, Hands.HANGING, Hands.MOVING]:
		return hands.what
	return ""


# In build mode, on the holding card: how to turn what I'm placing or dragging to plan its move, and, for what can go
# anywhere, place it freely.
func _placing_keys() -> Array:
	if hands.mode == Hands.DRAWING and hands.what == "door":
		return [Keys.part("turn"), {"words": "Opens another way"}]
	if hands.mode in [Hands.DRAWING, Hands.PLACING] and PieceKinds.kinds_of(hands.what).size() > 1:
		return [Keys.part("next_kind"), {"words": "Kind"}]
	if not hands.mode in [Hands.PLACING, Hands.MOVING]:
		return []
	return _turns() + _tilts()


# What Turn does to what I'm placing: a lamp on a wall goes to the wall's other side, and one hung from a roof has no front.
func _turns() -> Array:
	match Hung.from(hands.what):
		"roof":
			return []
		"wall":
			return [Keys.part("turn"), {"words": "Other side"}]
	return [Keys.part("turn"), {"words": "Turn"}]


func _tilts() -> Array:
	if not hands.can_tilt():
		return []
	return [{"words": "or hold it to spin"}, Keys.part("place_freely"), {"words": "Line it up" if hands.is_off_grid else "Place freely"}]


# What's pressed.

func _on_slot_clicked(slot: int, is_right: bool) -> void:
	if _is_in_the_cab():
		return
	if panel is StoragePanel or panel is StockpilePanel or panel is BinPanel:
		panel.put_in(slot, is_right)
	else:
		take_over()
		hands.pick_slot(slot)


# Z or the Sleep button. Pressed again while it's asking, it means yes, and on my way to bed it means stop.
func sleep() -> void:
	if folks.is_away() and not folks.is_asleep():
		hands.said.emit(Homestead.IN_THE_CAB if folks.is_riding() else Homestead.AWAY)
		return
	take_over()
	if _to_bed != null:
		_to_bed = null
	elif panel is SleepPanel:
		_go_to_sleep(panel.bed, 0.0)
	else:
		ask_to_sleep(0)


# Whatever I'm doing carries on unless I say yes, in case it was a mistake.
func ask_to_sleep(bed: int) -> void:
	var state := Session.state
	# Someone's in that bed, and the host says so.
	if bed != 0 and state.people.values().any(func(person): return person.get("bed", 0) == bed):
		Session.ask("lie_down", {"bed": bed})
		return
	# Z with a bed nearby means that bed.
	var found := ToBed.nearest(state, folks.spot, folks.blocked()) if bed == 0 else {}
	var asking := SleepPanel.new(found.get("bed", bed), folks.spot if not found.is_empty() else null)
	_open(asking)
	if not found.is_empty():
		hands.point_out(found.bed)
	asking.sure.connect(_go_to_sleep)
	asking.taken.connect(func(): around.news.say(Homestead.TAKEN, 4.0))


# wake is the hour to get up today, or 0 for in the morning.
func _go_to_sleep(bed: int, wake: float) -> void:
	close_panel()
	hands.stop()
	_wakes_at = wake
	if bed != 0 and Session.state.builds.has(bed) and hands.why_not_reach(Session.state.builds[bed]) != "":
		_head_for_bed([], bed)
		return
	Session.ask("lie_down", {"bed": bed, "wake": wake})


# Off to the bed I said yes to, or else the nearest free one, unless there isn't one any more.
func _head_for_bed(skip: Array, wanted := 0, says_taken := true) -> void:
	var found := ToBed.nearest(Session.state, folks.spot, folks.blocked(), skip, wanted) if wanted != 0 else {}
	if found.is_empty():
		found = ToBed.nearest(Session.state, folks.spot, folks.blocked(), skip)
	if found.is_empty():
		_to_bed = null
		if says_taken:
			around.news.say(Homestead.TAKEN, 4.0)
		return
	folks.get_up()
	_to_bed = ToBed.new(found)
	_to_bed.skip = skip


# A step nearer my bed, once a frame. Anything I do myself stops it, and so does anything that happens to me.
func _walk_to_bed(seconds: float) -> void:
	if _to_bed == null:
		return
	var me: Dictionary = Session.state.people[Session.me]
	var is_moving := Input.get_vector("move_left", "move_right", "move_up", "move_down") != Vector2.ZERO
	if me.asleep or Rescue.is_out(me) or not folks.keys.are_free() or is_moving or panel != null or map.visible:
		_to_bed = null
		return
	# Someone got in first, even as I got there, or it's gone or been moved.
	if not ToBed.is_free_bed(Session.state, _to_bed.bed):
		# The host says so already, if I'd asked for it.
		var says_taken: bool = Session.state.builds.has(_to_bed.bed) and not _to_bed.has_asked
		_head_for_bed(_to_bed.skip + [_to_bed.bed], 0, says_taken)
		return
	if _to_bed.has_moved(Session.state):
		_head_for_bed(_to_bed.skip, _to_bed.bed, false)
		return
	if not _to_bed.is_there():
		var step := minf(seconds, Folks.LONGEST_STEP)
		var was := folks.spot
		folks.spot = Walking.round_vehicles(was, _to_bed.step(was, step, folks.blocked()), step, folks.vehicles.call(), folks.blocked())
		folks.facing = lerp_angle(folks.facing, _to_bed.facing, 1.0 - exp(-Folks.TURN_SPEED * seconds))
	# There, even if I was beside it already. Then the host lets me in, or someone else was first, or it's taking too long.
	if _to_bed.is_there() and not _to_bed.has_asked:
		_to_bed.has_asked = true
		Session.ask("lie_down", {"bed": _to_bed.bed, "wake": _wakes_at})
	elif _to_bed.is_there():
		_to_bed.waited += seconds
		if _to_bed.waited > ToBed.WAITS:
			_to_bed = null
	elif _to_bed.is_stuck() and not _to_bed.has_looked_again:
		_head_for_bed(_to_bed.skip, _to_bed.bed, false)
		if _to_bed != null:
			_to_bed.has_looked_again = true
	elif _to_bed.is_stuck():
		_to_bed = null


# I'm doing something myself, so out of build mode my character stops working through the list till I'm next in build
# mode. In build mode nothing I do stops it.
func take_over() -> void:
	if worker != null and not build_mode.is_on:
		worker.take_over()


# Wherever the mouse is, even over a panel.
func _input(event: InputEvent) -> void:
	# Anything from me says I'm still here, so my character keeps working.
	if event is InputEventKey or event is InputEventMouse:
		worker.touched()
	if _my_eyes.hear(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouse:
		_pointer = event.position
	# Wherever the pointer goes, even over the tray, a right drag in build mode pans.
	if event is InputEventMouseMotion:
		build_mode.slide_right(event.position, event.button_mask & MOUSE_BUTTON_MASK_RIGHT != 0)
	if event.is_action_released("turn"):
		_stop_spinning()
	if event.is_action_released("use_facing"):
		let_go_of_f()
	if event is InputEventMouseButton and event.pressed:
		Clicks.remember()
	if event.is_action_released("expressions"):
		close_wheel(true)
	# A mouse button given an action does it as its key would, even with the pointer over a panel.
	if event is InputEventMouseButton and _takes_button(event):
		get_viewport().set_input_as_handled()
		if event.pressed:
			_route(event)


# The middle button and the two side ones, when they're one of the actions heard here. The big map and the storage map
# keep the middle button to drag, and a chat hears Use ahead and Use facing itself.
func _takes_button(event: InputEventMouseButton) -> bool:
	if not event.button_index in [MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2] or not _is_listening():
		return false
	if event.button_index == MOUSE_BUTTON_MIDDLE and (map.visible or _phone_map() != null):
		return false
	var action := Keys.action_for(event, _places())
	return action != "" and not (talk != null and action in ["use_ahead", "use_facing", "stop"])


# Where the keys are heard now.
func _places() -> Array:
	if build_mode.is_on:
		return [Keys.BUILD]
	if map.visible:
		return [Keys.MAP]
	return [Keys.ON_FOOT]


func _is_listening() -> bool:
	return Session.is_in() and not around.has_menu() and not around.notice.visible


# The mouse goes back to what it was holding, or that would jump to wherever it's got to.
func _stop_spinning() -> void:
	var back: Variant = hands.stop_spinning()
	if back != null:
		_pointer = back
		if moves_mouse:
			get_viewport().warp_mouse(back)


func _unhandled_input(event: InputEvent) -> void:
	# Asking about taking down, or clearing plans, hears its own keys first.
	if (panel is TakeDownPanel or panel is ClearPlansPanel) and event is InputEventKey and panel.hear_key(event):
		get_viewport().set_input_as_handled()
		return
	if folks.is_larking() and event.is_pressed() and not event.is_echo():
		_has_let_go = true
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		# Over someone's head Esc's any key too, unless there's a menu to close.
		if (folks.is_larking() or found_view.visible) and not around.has_menu():
			return
		# Placing from the map stops first, and the map closes with the next one.
		if _to_bed != null:
			_to_bed = null
		# Over build mode, it goes before anything there does.
		elif panel is SellPanel and not around.has_menu():
			_close_sell()
		elif panel is StockpilePanel and not around.has_menu():
			_close_pile()
		elif build_mode.is_on and not around.has_menu() and hands.is_dragging():
			hands.call_off_drag()
		elif build_mode.is_on and not around.has_menu() and hands.has_selection():
			hands.clear_selection()
		# The roof card, then Roof, then build mode.
		elif build_mode.is_on and not around.has_menu() and tray.roof_card != null:
			close_roofs()
		elif build_mode.is_on and not around.has_menu():
			build_mode.back()
		elif map.visible and hands.mode != "":
			hands.stop()
		elif map.visible:
			map.close()
		elif _picking_post != "":
			_picking_post = ""
		elif panel is SleepPanel:
			close_panel()
		elif panel is NadinesPage and not around.has_menu():
			panel.closed.emit()
		elif hands.mode != "" and not around.has_menu():
			hands.stop()
		# Esc is Back on the phone, and only puts it away from the home screen.
		elif panel is PhonePanel and panel.app != PhonePanel.HOME:
			panel.go_back()
		elif panel != null:
			close_panel()
		else:
			around.press_esc()
		return
	if not _is_listening():
		return
	if event is InputEventMouseButton:
		_hear_mouse(event)
	elif event is InputEventKey and event.pressed and not event.echo:
		_route(event)


# A key, or a mouse button given an action, to whoever has the keys now.
func _route(event: InputEvent) -> void:
	if not _is_listening():
		return
	# Over someone's head, any key's only for getting down. See _wriggle.
	if folks.is_larking():
		return
	# Ctrl+Z is undo to people, so it comes first, wherever I am, and never does what's on Z: it takes back the string I've
	# just hung, or nothing. It's the key printed Z, whatever keyboard.
	if event is InputEventKey and event.ctrl_pressed and event.keycode == KEY_Z:
		if hands.mode == Hands.HANGING and folks.keys.are_free():
			hands.undo_hanging()
		return
	# Take down given a mouse button: asked about taking down, the button says yes, as Del would.
	if panel is TakeDownPanel and event is InputEventMouseButton and event.is_action_pressed("delete_picked"):
		panel.sure.emit()
		return
	if build_mode.is_on:
		if folks.keys.are_free_but(build_mode) and event.is_action_pressed("delete_picked") and hands.has_selection():
			hands.delete_selection()
		elif folks.keys.are_free_but(build_mode):
			build_mode.hear_key(event)
	elif map.visible:
		if folks.keys.are_free_but(map):
			_hear_map_key(event)
	elif _phone_map() != null:
		# Only walking is the map's: the phone and the rest still work.
		if folks.keys.are_free_but(_phone_map()):
			_hear_key(event)
	elif folks.keys.are_free():
		_hear_key(event)


func _hear_mouse(event: InputEventMouseButton) -> void:
	# In first person it only gets here while the console's open, and then it's not for the land either.
	if _my_eyes.is_shown():
		return
	# Doing something else instead of going to bed.
	if event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
		_to_bed = null
	if event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		take_over()
	if event.ctrl_pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if event.pressed:
			screen.zoom(1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
		return
	# Over someone's head, any button's only for getting down, as any key is.
	if folks.is_larking():
		return
	match event.button_index:
		MOUSE_BUTTON_LEFT:
			if _picking_post != "" and event.pressed:
				_pick_post()
				return
			if folks.holding_up() != "":
				if event.pressed and _hands_free():
					var towards: Vector2 = hands.ground_under.call(_pointer) - folks.spot
					Session.ask("throw_friend", {"way": towards.angle() if towards.length() > 0.1 else folks.facing})
				return
			var diner := _diner_at_pointer() if event.pressed else 0
			var is_second := event.pressed and Time.get_ticks_msec() - _handed_at < SECOND_CLICK_MSEC
			if diner != 0 and not (is_second and diner == _handed_to):
				_handed_at = Time.get_ticks_msec()
				_handed_to = diner
				Session.ask("bring", {"id": diner})
				return
			# The second click of a double click isn't for a chat.
			if is_second:
				return
			var chat := _chat_with() if event.pressed else 0
			if chat != 0:
				Session.ask("chat", {"id": chat})
				return
			var friend := _friend_beside() if event.pressed else ""
			if friend != "":
				Session.ask("pick_up_friend", {"who": friend})
				return
			if mine_hands.is_in():
				_press_in_the_mine(event.pressed)
				return
			hands.press(event.pressed)
		MOUSE_BUTTON_RIGHT:
			# In build mode dragging pans the camera, so a click there counts as I let go, if it was never a drag.
			if build_mode.is_on and event.pressed:
				build_mode.press_right(event.position)
			elif build_mode.is_on and build_mode.let_go_right() or not build_mode.is_on and event.pressed:
				_right_click()
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN when build_mode.is_on:
			# Not over the tray or the jobs list: a list that's scrolled as far as it goes lets the wheel through.
			if event.pressed and _hands_free():
				screen.zoom(1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
		# A list in a panel that's scrolled as far as it goes lets the wheel through: over the panel, it's not for the hotbar.
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN when panel != null and panel.get_global_rect().has_point(_pointer):
			pass
		MOUSE_BUTTON_WHEEL_UP:
			if event.pressed and not _is_in_the_cab():
				take_over()
				hands.pick_next(-1)
		MOUSE_BUTTON_WHEEL_DOWN:
			if event.pressed and not _is_in_the_cab():
				take_over()
				hands.pick_next(1)


# The left button in the mine: with the Off hand picked it's my light, whatever else is in my hands. Otherwise it's for the rock.
func _press_in_the_mine(is_down: bool) -> void:
	if is_down and not _hands_free():
		return
	if is_down and hands.is_off_hand:
		Session.ask("light")
	else:
		mine_hands.press(is_down)


# Drops what's picked, or puts what's in my hand in storage or on the ground. In build mode it cancels a plan instead, and
# never lets go of what I'm carrying: a click that just misses a plan would.
func _right_click() -> void:
	if folks.holding_up() != "":
		Session.ask("put_down_friend")
		return
	# Mid-drag in build mode, it calls the drag off, as Esc does, so a move is never planned where the button happened to be.
	if build_mode.is_on and hands.is_dragging():
		hands.call_off_drag()
		_stopped_at = Time.get_ticks_msec()
	elif hands.mode != "":
		hands.stop()
		_stopped_at = Time.get_ticks_msec()
	elif tray.roof_card != null:
		close_roofs()
		_stopped_at = Time.get_ticks_msec()
	elif Time.get_ticks_msec() - _stopped_at < SECOND_CLICK_MSEC:
		pass
	elif build_mode.is_on:
		if _hands_free():
			hands.cancel_at_pointer()
	elif panel == null and not folks.is_asleep():
		hands.put_in_at_pointer()


# The sleep key, but not with Ctrl: on some keyboards that's where Ctrl+Z is, and undo never goes to bed.
func _is_sleep(event: InputEvent) -> bool:
	return event.is_action_pressed("sleep") and not (event is InputEventKey and event.ctrl_pressed)


func _hear_key(event: InputEvent) -> void:
	# Nothing's done while someone's being found.
	if Finding.is_on(Session.state):
		return
	if _is_out_in_dark:
		if event.is_action_pressed("use_facing"):
			Session.ask("walk_me_out")
		return
	if folks.is_asleep():
		if _is_sleep(event):
			Session.ask("get_up")
		return
	# Any key but the Camera ones, or Ctrl, Shift and Alt by themselves, stops me going to bed. Sleep only does that.
	var is_looking: bool = event is InputEventKey and (event.physical_keycode in [KEY_CTRL, KEY_SHIFT, KEY_ALT, KEY_META] or Keys.is_camera(event))
	if _to_bed != null and not is_looking:
		_to_bed = null
		if event.is_action_pressed("sleep"):
			return
	# Back one screen on the phone, ahead of Undo a string on the same key.
	if panel is PhonePanel and event.is_action_pressed("phone_back"):
		panel.go_back()
		return
	# Takes back the string I've just hung, and never goes to bed.
	if hands.mode == Hands.HANGING and event.is_action_pressed("undo_string"):
		hands.undo_hanging()
		return
	if _is_refused_away(event):
		return
	# Winds the time to wake up at, unless I've put something of my own on that key.
	if panel is SleepPanel and Keys.action_for(event, _places()) == "" and panel.hear_key(event):
		return
	if event.is_action_pressed("backpack"):
		toggle_character()
	elif event.is_action_pressed("craft"):
		toggle_crafting()
	elif event.is_action_pressed("use_facing"):
		take_over()
		# A waiting customer in front of me I can tell or hand a dish to comes first, unless I'm at a till with a ticket. Then a
		# seat right beside me: it's only beside me when there's nothing closer to use.
		var customer := _customer_to_serve()
		if panel is StoragePanel:
			f_hold = {"id": panel.id, "held": 0.0, "in_panel": true}
		# Wal's cab, at the stand facing it or at the rank, comes before anything else.
		elif panel == null and (hands.can_hop_in() or town_hands.can_hop_in() or mine_hands.can_hop_in()):
			Session.ask("taxi_hop_in")
		elif customer != 0:
			Session.ask(order_ask(Session.state, Session.me, customer), {"id": customer})
		# In town, the display I'm facing: a closer look, to buy what's on it.
		elif panel == null and town_hands.display() != 0:
			look_closer(town_hands.display())
		elif panel == null and mine_hands.use():
			pass
		elif panel == null and hands.mode == "" and not folks.is_seated() and hands.seat_beside() != 0:
			sit_on(hands.seat_beside(), false)
		elif panel != null:
			close_panel()
		elif hands.usable() != 0:
			if Session.state.builds[hands.usable()].what in Kitchen.PLATES_FROM:
				open_build(hands.usable(), Things.STACK)
			elif Session.state.builds[hands.usable()].what == "fryer":
				_use_fryer(hands.usable(), false, true)
			elif Session.state.builds[hands.usable()].what == "oven":
				_use_oven(hands.usable())
			elif Session.state.builds[hands.usable()].what == "tank" and _has_can():
				Session.ask("pour", {"id": hands.usable(), "slot": hands.slot})
			elif _can_hold_f_at(Session.state.builds[hands.usable()]):
				f_hold = {"id": hands.usable(), "held": 0.0, "in_panel": false}
			else:
				open_build(hands.usable(), Things.STACK)
		else:
			hands.point_out_front()
	elif event.is_action_pressed("turn"):
		hands.start_spinning()
	elif event.is_action_pressed("place_freely"):
		if hands.can_tilt():
			hands.toggle_grid()
	elif event.is_action_pressed("private_seat"):
		# Whether visitors may sit there.
		var seat := hands.seat_beside()
		if seat != 0 and panel == null:
			Session.ask("private", {"id": seat, "is_private": not Session.state.builds[seat].get("is_private", false)})
	elif event.is_action_pressed("build_mode"):
		build_mode.toggle()
	elif event.is_action_pressed("map"):
		toggle_map()
	elif event.is_action_pressed("phone"):
		toggle_phone()
	elif event.is_action_pressed("business"):
		toggle_business()
	elif event.is_action_pressed("eat"):
		_eat_or_drink()
	elif event.is_action_pressed("stop"):
		# In the mine it's my hands it stops, and he can wait.
		if Mine.is_underground(folks.spot) and Homestead.where_of(Session.state, Session.me) == Mine.IN_MINE or not _stop_wal():
			hands.stop()
	elif event.is_action_pressed("sleep"):
		if _is_sleep(event):
			sleep()
	elif event.is_action_pressed("turn_left"):
		turn_camera(-1)
	elif event.is_action_pressed("turn_right"):
		turn_camera(1)
	elif event.is_action_pressed("zoom_out"):
		screen.zoom(-1)
	elif event.is_action_pressed("zoom_in"):
		screen.zoom(1)
	elif event.is_action_pressed("expressions"):
		open_wheel_if_free()
	elif event.is_action_pressed("off_hand"):
		take_over()
		hands.pick_off_hand()
	elif _hotbar_slot(event) >= 0:
		take_over()
		hands.pick_slot(_hotbar_slot(event))


# In the cab, my hands are on my lap: the hotbar and the Off hand say so, as their keys do.
func _is_in_the_cab() -> bool:
	if not folks.is_riding():
		return false
	hands.said.emit(Homestead.IN_THE_CAB)
	return true


# Away from the stop, what only works there says why not, and in the cab only the phone, the backpack, Y and the camera do
# anything. Whether it was refused.
func _is_refused_away(event: InputEvent) -> bool:
	if not folks.is_away():
		return false
	if folks.is_riding():
		if CAB_KEYS.any(func(action): return event.is_action_pressed(action)):
			return false
		if CAB_REFUSES.any(func(action): return event.is_action_pressed(action)) or _hotbar_slot(event) >= 0:
			hands.said.emit(Homestead.IN_THE_CAB)
		return true
	# What's in a bag can be made into something down the mine too.
	if event.is_action_pressed("craft") and mine_hands.is_in():
		return false
	if STOP_KEYS.any(func(action): return event.is_action_pressed(action)) or _is_sleep(event):
		hands.said.emit(Homestead.AWAY)
		return true
	return false


# While the map's open, WASD looks around it, so only these do anything. The hotbar still works.
func _hear_map_key(event: InputEvent) -> void:
	if event.is_action_pressed("map"):
		toggle_map()
	elif event.is_action_pressed("build_mode"):
		if folks.is_away():
			hands.said.emit(Homestead.AWAY)
		else:
			map.close()
			build_mode.open()
	elif event.is_action_pressed("off_hand"):
		take_over()
		hands.pick_off_hand()
	elif _hotbar_slot(event) >= 0:
		take_over()
		hands.pick_slot(_hotbar_slot(event))


# Which hotbar slot it picks, or -1.
func _hotbar_slot(event: InputEvent) -> int:
	for slot in Things.BAR:
		if event.is_action_pressed("hotbar_%d" % (slot + 1)):
			return slot
	return -1


# The expressions wheel, while my hands are free on the land and I'm awake.
func open_wheel_if_free() -> void:
	if panel == null and _has_mouse() and not folks.is_asleep():
		open_wheel()


# What a counter with a ticket for this dish says to me: serve it if I have one to serve, else where it's kept. A hot dish is
# only served hot.
static func wants_words(state: Dictionary, me: String, dish: String) -> Array:
	var person: Dictionary = state.people[me]
	var has_it: bool = dish in Plates.dishes(person)
	if has_it and Dishes.is_hot(dish) and Kitchen.soonest_cold(person.get("plates", []), dish) == -1:
		return [{"words": Kitchen.COLD_PLATE}]
	if has_it:
		return [Keys.part("use_facing"), {"words": "Serve the %s" % Things.ITEMS[dish].one}]
	var kept: Array = Dishes.plates_in(dish)
	return [{"words": "Wants a %s. It's in the %s" % [Things.ITEMS[dish].one, kept[0] if not kept.is_empty() else "fridge"]}]


# One click at a fryer, or F with lower: the one step Frying.next gives for what I'm holding and carrying, or with lower and
# food in a raised basket, lowering it. Waiting, or with nothing to do, it only says why. The host is told the step I saw and
# how many actions the fryer had had, so a friend's click in between isn't done twice.
func _use_fryer(id: int, all: bool, lower: bool) -> void:
	var build: Variant = Session.state.builds.get(id)
	if not build is Dictionary or build.what != "fryer":
		return
	var basket: Dictionary = build.get("basket", {})
	var does := Frying.next(build, _held_item(), Fryers.carries(Session.state.people[Session.me]), Ages.cook_now)
	if lower and not Frying.is_down(basket) and basket.get("count", 0) > 0 and build.get("hanging", {}).get("count", 0) <= 0:
		does = "lower"
	if does in ["wait", "nothing"]:
		around.news.say(Frying.waiting_words(build, Ages.cook_now), 4.0)
		return
	Session.ask("fry", {"id": id, "does": does, "all": all, "slot": hands.slot, "seen": int(build.get("acts", 0)), "now": Ages.cook_now})


# One click or F at an oven: the one step Baking.next gives, put in or take out, said with the oven's action count I saw, so
# a friend's click in between isn't done twice. While it bakes, or with nothing to put in, it only says why.
func _use_oven(id: int) -> void:
	var build: Variant = Session.state.builds.get(id)
	if not build is Dictionary or build.what != "oven":
		return
	var carried := Baking.carries(Session.state.people[Session.me])
	var does := Baking.next(build, _held_item(), carried, Ages.cook_now)
	if does in ["wait", "nothing"]:
		around.news.say(Baking.words(build, does, _held_item(), carried, Ages.cook_now, _bakers_clock()), 4.0)
		return
	Session.ask("bake", {"id": id, "does": does, "slot": hands.slot, "seen": int(build.get("acts", 0)), "now": Ages.cook_now})


# Cool bars come out first, by the same click. Then it's whichever part is next, if I can do any of it and nobody's there.
func _use_furnace(id: int) -> void:
	var build: Dictionary = Session.state.builds[id]
	var has_cool := Smelting.cool_ones(build, Ages.cook_now) > 0
	if has_cool:
		Session.ask("furnace_take", {"id": id})
		build = Session.state.builds[id]
	elif Smelting.is_cast_cool(build, Ages.cook_now) and Smelting.casting(build).by == Session.me:
		_break_out(id)
		return
	# A friend's cool tool can be taken from the strip, and never keeps anyone from using the furnace.
	var has_theirs := Smelting.is_cast_cool(build, Ages.cook_now)
	var by := Homestead.hands_on_by(Session.state, id)
	var next := Smelting.next(build)
	var why := ""
	if by not in ["", Session.me]:
		why = Smelting.ON_IT % by
	elif _is_seated():
		why = Homestead.GET_UP_FIRST
	elif not has_theirs and (next == "load" and Smelting.why_not_start(build, FurnaceStrip.has.bind(build)) != "" or next == "wait" and not has_cool):
		why = Smelting.words(build, FurnaceStrip.has.bind(build), Ages.cook_now, Session.me)
	if why == "":
		var strip := FurnaceStrip.new(id, _sounds.play)
		strip.breaks_out.connect(_break_out.bind(id))
		_open(strip)
	elif not has_cool:
		around.news.say(why, 4.0)


# The tool in Bert's mould comes out. If it's someone else's, I'm asked first.
func _break_out(id: int) -> void:
	var casting := Smelting.casting(Session.state.builds.get(id, {}))
	if casting.is_empty():
		return
	if casting.by == Session.me:
		_ask_break(id, false)
		return
	around.notice.say(Smelting.IS_THEIRS % [casting.by, Smelting.tool_word(casting.item)], {
		"Leave it": func(): pass,
		"Take it": _ask_break.bind(id, true)}, 0)


# Through the strip while it's open, so it can say why not.
func _ask_break(id: int, is_sure: bool) -> void:
	if panel is FurnaceStrip and panel.id == id:
		panel.break_out(is_sure)
	else:
		Session.ask("furnace_break", {"id": id, "sure": is_sure})


# With a rough tool on me that I haven't got in bronze already, and nobody there. Otherwise it says why not.
func _use_anvil(id: int) -> void:
	var me: Dictionary = Session.state.people[Session.me]
	var item := Sharpening.next_for(me, _held_item())
	var by := Homestead.hands_on_by(Session.state, id)
	var count := FurnaceStrip.has.bind(Session.state.builds[id])
	if by not in ["", Session.me] or item == "" or Sharpening.why_not_at(Session.state, id, Session.me, item, count) != "":
		around.news.say(Sharpening.words(Session.state, id, Session.me, _held_item(), count), 4.0)
	elif _is_seated():
		around.news.say(Homestead.GET_UP_FIRST, 4.0)
	else:
		_open(AnvilStrip.new(id, item, _sounds.play))


# What the hint over a furnace says.
func _words_for_furnace(id: int) -> String:
	var now := Time.get_ticks_msec()
	if _furnace_words.get("id", 0) != id or now >= _furnace_words.until:
		var build: Dictionary = Session.state.builds[id]
		_furnace_words = {"id": id, "until": now + FURNACE_WORDS_MSEC, "words": Smelting.words(build, FurnaceStrip.has.bind(build), Ages.cook_now, Session.me)}
	return _furnace_words.words


# Whether the host has me sitting down, or getting up and not all the way there yet.
func _is_seated() -> bool:
	return not Session.state.people[Session.me].get("seat", {}).is_empty()


# Whether a friend's awake and close enough to work at this.
func _has_friend_at(id: int) -> bool:
	var build: Variant = Session.state.builds.get(id)
	if not build is Dictionary:
		return false
	var places := folks.places()
	return places.keys().any(func(name): return name != Session.me and not Session.state.people.get(name, {}).get("asleep", false) \
		and Plot.far_from(places[name], Plot.area(build)) <= Homestead.REACH + Homestead.REACH_SLACK)


# Each oven that's just baked, smells done or burnt is told once, on every PC alike, from the stamps (see Baking.crossed).
func _hear_ovens() -> void:
	var now := FryerLook.steady(Ages.cook_now, _ovens_at)
	if _ovens_at >= 0.0:
		for one in Baking.crossed(Session.state, _builds.ovens, _ovens_at, now):
			var oven: Dictionary = Session.state.builds[one[0]]
			var at := Plot.middle_of(oven)
			var makes: String = Baking.BAKES.get(oven.tray.get("food", ""), {}).get("makes", "loaves")
			match one[1]:
				Baking.DONE:
					_overlay.float_up(makes, "Baked!", at)
				Baking.SMELLS:
					around.news.say("Something smells done in the oven. Get it out before it burns", 5.0)
					_overlay.float_up(makes, "Done!", at)
				Baking.BURNT:
					around.news.say("The %s in the oven have burnt. Take them out for the bin" % Things.ITEMS[makes].name.to_lower(), 5.0, News.WARNING)
					_overlay.float_up(Ages.BURNT, "Burnt!", at)
		for id in Smelting.just_cooled(Session.state, _builds.furnaces, _ovens_at, now):
			_overlay.float_up(Smelting.bars_of(Session.state.builds[id]), "Cool!", Plot.middle_of(Session.state.builds[id]))
		# Whoever poured them may be anywhere at the stop by now.
		if Homestead.where_of(Session.state, Session.me) == Town.STOP and Smelting.is_theirs_cool(Session.state, _builds.furnaces, Session.me, _ovens_at, now):
			around.news.say(Smelting.YOURS_ARE_COOL, 5.0)
		for id in Smelting.casts_cooled(Session.state, _builds.furnaces, _ovens_at, now):
			var casting: Dictionary = Session.state.builds[id].casting
			_overlay.float_up(casting.item, "Cool!", Plot.middle_of(Session.state.builds[id]))
			if casting.by == Session.me and Homestead.where_of(Session.state, Session.me) == Town.STOP:
				around.news.say(Smelting.YOURS_IS_COOL % Smelting.tool_word(casting.item), 5.0)
	_ovens_at = now


# What's in the hand's slot of my hotbar, or "".
func _held_item() -> String:
	var bar: Array = Session.state.people[Session.me].bar
	var slot: Variant = bar[hands.slot] if hands.slot >= 0 and hands.slot < bar.size() else null
	return slot.item if slot != null else ""


# The time an oven's words go by for me, or -1 without the Baker's clock.
func _bakers_clock() -> float:
	return _nudges.clock() if Perks.has(Session.state, Whose.id_of(Session.state, Session.me), Trades.BAKER, Perks.BAKERS_CLOCK) else -1.0


# Over each fryer with a basket I lowered and each oven with a tray I put in, how long it's got: [{at, words}]. Only with the Cook's clock
# and the Baker's (Perks).
func cook_clocks() -> Array:
	var state := Session.state
	var me := Whose.id_of(state, Session.me)
	var out := []
	for id in _builds.ovens if Perks.has(state, me, Trades.BAKER, Perks.BAKERS_CLOCK) else []:
		var oven: Variant = state.builds.get(id)
		if oven is Dictionary and oven.left <= 0 and oven.get("tray", {}).get("in_by", "") == Session.me:
			var left := Baking.left_words(oven.tray, _nudges.clock())
			if left != "":
				out.append({"at": Plot.middle_of(oven), "words": left.left(1).to_upper() + left.substr(1)})
	for id in _builds.fryers if Perks.has(state, me, Trades.COOK, Perks.CLOCK) else []:
		var build: Variant = state.builds.get(id)
		if build is Dictionary and build.left <= 0 and build.get("basket", {}).get("down_by", "") == Session.me:
			var words := Frying.clock_words(build.basket, _nudges.clock())
			if words != "":
				out.append({"at": Plot.middle_of(build), "words": words})
	return out


# What hovering over a fryer says, for the step Frying.next gives. While there's more to put in, F lowers what's in. clock is the steady
# cook clock for whoever can tell how long it's got (Perks.CLOCK), or -1.
static func fryer_words(fryer: Dictionary, next: String, person: Dictionary, held: String, now: float, clock := -1.0) -> Array:
	var basket: Dictionary = fryer.get("basket", {})
	if clock >= 0.0 and next in ["shake", "lift"] and Frying.left_words(basket, clock) != "":
		return [{"words": "Click to %s the basket, %s" % [next, Frying.left_words(basket, clock)]}]
	if clock >= 0.0 and next == "wait" and Frying.clock_words(basket, clock) != "":
		return [{"words": "Cooking. %s" % Frying.clock_words(basket, clock)}]
	match next:
		"put_in":
			var food := Frying.food_to_put(held, Fryers.carries(person), basket)
			var out := [{"words": "Click to put in %s. Shift fills the basket" % Things.some(food, 1)}]
			if basket.get("count", 0) > 0:
				out += [Keys.part("use_facing"), {"words": "Lower the basket"}]
			return out
		"lower", "shake", "lift":
			return [{"words": "Click to %s the basket" % next}]
		"take":
			var hanging: Dictionary = fryer.hanging
			if Ages.is_waste(hanging.item):
				return [{"words": "Click to take the %s" % ("burnt food" if hanging.item == Ages.BURNT else "rotten food")}]
			var room: int = Dishes.PLATES - person.get("plates", []).size()
			if room <= 0:
				return [{"words": Dishes.HANDS_FULL}]
			var some := Things.some(hanging.item, mini(room, hanging.count))
			# Gone cold, a batch never went in a hotbox, so none will take it back: it's for the bin.
			if float(hanging.get("cold_at", 0.0)) <= now:
				return [{"words": "Click to take %s. %s" % [some.replace(" hot ", " "), Hot.CANT_SERVE]}]
			return [{"words": "Click to take %s" % some}]
	return [{"words": Frying.waiting_words(fryer, now)}]


# The plates in my hands this fridge or hotbox keeps: what F, or a click, would put back. [] anywhere else.
static func plates_going_in(person: Dictionary, build: Dictionary) -> Array:
	if not build.get("what", "") in Kitchen.PLATES_FROM:
		return []
	return Plates.dishes(person).filter(func(dish): return Storing.wants(build, dish))


# Storage and pallets, but not piles, which F picks up.
static func _can_hold_f_at(build: Dictionary) -> bool:
	return build.has("slots") and (not Things.is_loose(build.what) or build.what == "pallet") and build.what != Things.BLANK_PILE


# Let go before it's full, it's a tap: what's faced opens, or what's open closes.
func let_go_of_f() -> void:
	if f_hold.is_empty():
		return
	var was := f_hold
	var is_there := _is_f_still_at()
	_call_off_f()
	if not is_there:
		return
	if was.has("done"):
		return
	if was.in_panel:
		close_panel()
	else:
		open_build(was.id, Things.STACK)


# The ring fills while F's held, and when it's full things go in. Anything else happening calls it off.
# A slow frame counts for no more than this, so a tap stays a tap.
func _keep_holding_f(delta: float) -> void:
	if f_hold.is_empty():
		return
	if not _is_f_still_at():
		var was := f_hold
		_call_off_f()
		# Storage taken down or walled off on the way: on to the next, if I'm still standing there holding it.
		if was.has("done") and _is_still_holding_here(was):
			var next := next_storage_near(was.carry, was.done + [was.id])
			if next != -1:
				f_hold = was.merged({"id": next, "held": 0.0, "done": was.done + [was.id]}, true)
		return
	var id: int = f_hold.id
	f_hold.held += minf(delta, 0.1)
	if f_hold.held < HOLD_F_SECONDS:
		var middle := Plot.middle_of(Session.state.builds[id])
		var at_panel: bool = f_hold.in_panel and not f_hold.has("done")
		hold_ring.show_at(panel.hold_point() if at_panel else screen.on_screen(Vector3(middle.x, 1.2, middle.y)), f_hold.held / HOLD_F_SECONDS)
		return
	var was := f_hold
	_call_off_f()
	if Session.state.builds[id].what == "pallet":
		StoragePanel.put_away(id)
		return
	# What I'll have left, worked out here, because what the host says comes back a moment later.
	var carry: Dictionary = was.get("carry", Carry.copy(Session.state.people[Session.me]))
	var done: Array = was.get("done", []) + [id]
	# Storage holding F's been at is full of what I still carry, whatever the land says yet, so it's no home for it.
	var no_home := Homestead.with_no_home(Session.state, folks.spot, folks.blocked(), carry, done)
	var after := Homestead.after_putting_in(carry, Session.state.builds[id], no_home)
	var next := next_storage_near(after if not after.is_empty() else carry, done)
	if not after.is_empty():
		Session.ask("store_matching_near" if was.has("done") else "store_matching", {"id": id})
	elif not was.has("done") and next == -1:
		# Nothing anywhere: the storage I'm at says why.
		StoragePanel.put_away(id)
	if next != -1:
		f_hold = {"id": next, "held": 0.0, "in_panel": was.in_panel, "done": done, "carry": after if not after.is_empty() else carry, "first": was.get("first", id),
				"spot": was.get("spot", folks.spot)}


# The closest storage that holding F carries on to, that'd take some of what I'm carrying, or -1. Storage holding F's
# already been at is full of anything I still carry, so it's no home for it (Homestead.with_no_home), whatever the land
# says yet.
func next_storage_near(carry: Dictionary, done: Array) -> int:
	var best := -1
	var least := INF
	var around := folks.blocked()
	for id in Session.state.builds:
		var build: Dictionary = Session.state.builds[id]
		if id in done or not Homestead.is_near_storage(folks.spot, build, around) or Homestead.after_putting_in(carry, build, Homestead.with_no_home(Session.state, folks.spot, around, carry, done + [id])).is_empty():
			continue
		var far := Plot.far_from(folks.spot, Plot.area(build))
		if far < least:
			least = far
			best = id
	return best


# Whether what F went down at is still what it'd act on.
func _is_f_still_at() -> bool:
	var id: int = f_hold.id
	if not (Session.is_in() and Session.state.builds.has(id) and folks.keys.are_free()):
		return false
	if f_hold.has("done"):
		return _is_still_holding_here(f_hold) and Homestead.is_near_storage(folks.spot, Session.state.builds[id], folks.blocked())
	if f_hold.in_panel:
		return panel is StoragePanel and panel.id == id
	return panel == null and hands.usable() == id


# Carrying on to storage nearby, from where I started it, with the same storage open or none.
func _is_still_holding_here(held: Dictionary) -> bool:
	if not (Session.is_in() and folks.keys.are_free()) or folks.spot.distance_to(held.spot) > F_HOLD_MOVES:
		return false
	return (panel is StoragePanel and panel.id == held.first) if held.in_panel else panel == null


func _call_off_f() -> void:
	f_hold = {}
	hold_ring.stop()


# I stand still while it's open. It works wherever I am but in the cab.
func toggle_map() -> void:
	take_over()
	if map.visible:
		map.close()
	elif Session.is_in() and not folks.is_riding():
		hands.stop()
		hands.let_go()
		mine_hands.let_go()
		map.open(folks.place, folks.spot)
		folks.keys.take(map)
		_show_for_map()
		_sounds.play("open_up")


# What's on the screen over the map, for nobody on it to be hidden under.
func _boxes_over_map() -> Array[Rect2]:
	var out := hud.boxes()
	out.append_array(around.news.boxes())
	# A panel that was open stays open, over it.
	for one: Control in [cab_strip, job_sheet, panel]:
		if one != null and one.is_visible_in_tree():
			out.append(one.get_global_rect())
	return out


# The stop's map and town's are the world itself, from straight above on a clear midday, and the mine's is painted over it. Nothing about the
# world is changed for it that isn't set again every frame, so nothing can be left behind, and this puts it all right at once, as the map
# opens and as it closes, however it closes: a paused game would stay as it was, and a frame could show half of each.
func _show_for_map() -> void:
	screen.is_covered = map.visible and not map.shows_world()
	screen.is_held = false
	_hide_under_map()
	_aim_for_map()
	# The light goes straight there, not round by way of the morning.
	_sky.clear()
	_houses.open_all = build_mode.is_on or map.lifts_roofs()
	if Session.is_in():
		_light_world(0.0)
		# So long that every roof and wall is where it's going, not on its way there.
		_houses.step(AT_ONCE, folks.spot, folks.spots() + ([] if is_at_stop() else _town_folk.spots()), _sky.daylight(), _highway.at_doors() if is_at_stop() else {})
		_show_weather()
		_show_night()


# The map has its own names, and it's never dim for my being tired.
func _hide_under_map() -> void:
	for layer in [_overlay, _tiredness]:
		layer.visible = Session.is_in() and not map.visible


# Straight above the map's own spot while it shows the world, or the camera I play with.
func _aim_for_map() -> void:
	screen.look_from_above(map.tile if map.shows_world() else 0.0, map.turn())


# The sun and the sky, and how wet the ground is: as they are, or as they'd be on a clear midday.
func _light_world(seconds: float) -> void:
	var is_map := map.shows_world()
	_sky.underground = 0.0 if is_map else _mine_look.underground
	_sky.wet = 0.0 if is_map else maxf(_weather.wet, _weather.cloud)
	_sky.storm = 0.0 if is_map else _weather.storm
	_show_season()
	_mist.lie(_season.mist if folks.place != Mine.IN_MINE and not is_map else 0.0, fposmod(Session.state.hour, 24.0), _sky.wet, _bitumen(), _land if is_at_stop() else null)
	_sky.map_turn = map.turn() if is_map else -1
	_sky.show_hour(BigMap.MIDDAY if is_map else Session.state.hour)
	_sky.step(seconds)
	screen.wash(_sky.wash())
	for ground in [_land, _town, _mine_look]:
		ground.soak(0.0 if is_map else _weather.ground * _sky.rain_dims())
	Blocks.blades().set_shader_parameter("low_sun", 0.0 if is_map else SkyLight.low_sun(Session.state.hour))
	Turf.paint().set_shader_parameter("soaked", 0.0 if is_map else _weather.ground * _sky.rain_dims())


# How far down the place its road's two edges are, in tiles.
func _bitumen() -> Vector2:
	return Vector2(Plot.ROAD_FROM, Plot.ROAD_TO) if is_at_stop() else Vector2(Town.BITUMEN.position.y, Town.BITUMEN.end.y)


# The land's colours for the time of year, and the fire danger. They only change with the day, which turns while everyone's asleep, or with
# the host's switch for the fire danger.
func _show_season() -> void:
	var now := Vector3i(Session.state.day, mini(Seasons.began(Session.state), int(Session.state.day) + 1), int(FireDanger.is_on(Session.state)))
	if now != _season_of:
		_season_of = now
		_put_season(SeasonLook.of(now.x, now.y))
		_sky.haze = FireDanger.haze(Session.state, now.x)
		_land.fire_sign.show_day(Session.state, now.x)


func _put_season(look: Dictionary) -> void:
	_season = look
	SeasonLook.show(look)
	_stop_picture.change()
	_sky.crisp = look.crisp
	_sky.rain_lifts = look.rain_lifts
	_land_sounds.cicadas = look.cicadas


# New Year's Eve's, or a late Christmas's, over the town. They're out of sight from under a roof or down the mine, where only the bangs come through.
func _step_fireworks(delta: float) -> void:
	var gone := Christmas.fireworks(Session.state)
	if gone >= 0.0 and not _fireworks_told:
		around.news.say(FIREWORKS_ON, 6.0)
	_fireworks_told = gone >= 0.0
	_fireworks.visible = not map.shows_world() and not build_mode.is_on and _shut < 0.5 and _mine_look.underground < 0.5 and not folks.is_riding()
	_fireworks.step(delta, gone, _middle(), screen.camera_facing(), screen.half_seen())


func _fireworks_heard() -> float:
	return WeatherView.thunder_heard(1.0, _shut) * (1.0 - _mine_look.underground)


# The rain and the lightning. There's none on the map.
func _show_weather() -> void:
	var shown_here := 0.0 if map.shows_world() else 1.0 - _mine_look.underground
	screen.rain(WeatherView.rain_shown(_weather.wet) * shown_here, WeatherView.rain_density(_weather.heavy))
	_houses.rain = Vector2(_weather.wet, _weather.heavy) * shown_here
	_builds.is_raining = _houses.rain.x > 0.0
	screen.lightning(WeatherView.flash_shown(_weather.flash, _weather.storm, _shut) * shown_here)


# Eighths of a turn, 1 for E: a corner view, then straight on to a side, then the next corner. The last picture is held for a
# moment first, and what's in the way is looked at again.
func turn_camera(by: int) -> void:
	if _is_drawing_land:
		return
	# From above, a quarter at a time, so the tiles stay square to the screen.
	if screen.is_square():
		by *= 2
	if _is_turning:
		_turns_waiting = clampi(_turns_waiting + by, -Iso.TURNS / 2, Iso.TURNS / 2)
		return
	_is_turning = true
	var was := Iso.turn
	# Turning in the mine is only for as long as I'm in it, and never kept.
	var is_mines := folks.place == Mine.IN_MINE
	# The stop's turn, as I keep it, and what it'll be: whatever place is shown by the end.
	var kept := posmod(_wanted_turn + by, Iso.TURNS)
	var drawn := places_shown
	var gone := 0.0
	# Everything else that goes by the turn (walking, what's cut away, which way people face) changes halfway, when the
	# view is nearer the new one.
	while gone < TURN_SECONDS:
		await get_tree().process_frame
		# Loading lays everything out for one turn itself, and puts the wanted one back after.
		if _is_drawing_land or not is_inside_tree():
			_is_turning = false
			_turns_waiting = 0
			return
		# The place changed under the cab's black: the turn's done at once, as the new place is shown.
		if places_shown != drawn:
			_turns_waiting = 0
			break
		gone += get_process_delta_time()
		var much := smoothstep(0.0, 1.0, minf(gone / TURN_SECONDS, 1.0))
		if much >= 0.5 and Iso.turn == was:
			Iso.turn = posmod(was + by, Iso.TURNS)
			_hiding.clear()
		screen.glide(was + by * much)
		_look_at_middle()
	if is_mines and places_shown == drawn:
		_mine_turn = posmod(was + by, Iso.TURNS)
	elif not is_mines:
		# Kept as the stop's turn, however it's shown here.
		_wanted_turn = kept
	screen.turn_to(_shown_turn())
	_look_at_middle()
	if not is_mines:
		ViewSettings.save_turn(_wanted_turn, settings_path)
	_is_turning = false
	if _turns_waiting != 0:
		var next := signi(_turns_waiting)
		_turns_waiting -= next
		turn_camera(next)


# Towards top-down while build mode wants it, and back the rest of the time, smoothly, like turning.
func _tip_camera(seconds: float) -> void:
	var wanted := 1.0 if build_mode.is_on and build_mode.top_down else 0.0
	if _tipped == wanted:
		return
	_tipped = move_toward(_tipped, wanted, seconds / TIP_SECONDS)
	screen.tip(smoothstep(0.0, 1.0, _tipped))


func _look_at_middle() -> void:
	if _my_eyes.is_shown():
		_my_eyes.look()
		return
	_aim_for_map()
	var middle := _middle()
	screen.look_at_spot(Vector3(middle.x, EYE_HEIGHT, middle.y))


# How much of everything I have to build with: what I carry, and the storage near me.
func tray_counts() -> Callable:
	return func(item): return Homestead.has_of(Session.state, Session.me, folks.spot, item) if Session.is_in() else 0


# Where the camera looks, on the ground.
func _middle() -> Vector2:
	if map.shows_world():
		return map.looks_at()
	var arrival := around.arrival
	if arrival != null:
		return arrival.eye
	if _ride_eye.is_finite():
		return _ride_eye
	return build_mode.eye if build_mode.is_on else folks.spot


# From the Night row and Brighter underground. The Esc menu stops the game in solo, so the land is lit again here, or nothing would
# change until the menu shut. A step of no time leaves the clock and the weather where they are.
func set_night_brightness(brightness: float, is_brighter_underground := false) -> void:
	_sky.night_brightness = brightness
	_sky.is_brighter = is_brighter_underground
	if Session.is_in():
		_sky.step(0.0)


# Every lamp that was lit when lights_shown() last looked, and how many lights there were with everything else.
var _lamps := []
var _many_lights := 0


# The nearest lights that can show on screen, with the pools grown as the night closes in. See DUSK_SHARE. Down the mine they're in full
# whatever the hour.
func lights_shown() -> Array:
	var middle := _middle()
	var share := lerpf(lerpf(DUSK_SHARE, 1.0, _sky.dark()), 1.0, _mine_look.underground)
	_lamps = _builds.lights() + _town.lights()
	var lights := _lamps + flashlights() + _lanterns_in_hand() + _mine_look.lights() + _fireworks.lights()
	_many_lights = lights.size()
	for light in lights:
		light["color"] *= share
	if screen.is_first_person:
		return LampList.nearest(lights, Vector3(middle.x, EYE_HEIGHT, middle.y))
	return LampList.shown(lights, Vector3(middle.x, EYE_HEIGHT, middle.y), screen.camera_facing(), screen.half_seen())


# Everyone's lit flashlight: a pool on the ground a few steps the way they face, or up to the wall in front, and a glow
# where they stand. From the dark of the mine it's a beam instead of a pool, one turning into the other as I step in or out.
# From the yard, nobody inside the hill lights any of it. Underground they come before any lantern, so nobody's beam is ever dropped.
func flashlights() -> Array:
	var dark := _mine_look.underground
	var out := []
	for name: String in Session.state.people:
		var person: Dictionary = Session.state.people[name]
		var spot: Variant = folks.spot_of(name)
		if not person.get("here", false) or not person.get("light_on", false) or not Homestead.has_flashlight(person) or spot == null:
			continue
		if folks.place == Mine.IN_MINE and dark <= 0.0 and Mine.is_underground(spot):
			continue
		var beam_of := _beam_from(spot, Vector2.from_angle(folks.person_of(name).aim()))
		if name == Session.me:
			for light: Dictionary in beam_of:
				light.color *= _my_light_left()
		out.append_array(beam_of)
	var beam := _finder_look.beam()
	if not beam.is_empty() and (folks.place != Mine.IN_MINE or dark > 0.0 or not Mine.is_underground(beam.at)):
		out.append_array(_beam_from(beam.at, beam.way))
	return out


# Every mine lantern in somebody's hands down in the dark, on its way to be hung.
func _lanterns_in_hand() -> Array:
	var dark := _mine_look.underground
	if folks.place != Mine.IN_MINE or dark <= 0.0:
		return []
	var places := folks.places()
	return places.keys().filter(func(name: String) -> bool: return folks.heard_of(name).get("held", "") == Lanterns.ITEM and Mine.is_underground(places[name])) \
		.map(func(name: String) -> Dictionary: return LanternLook.in_hand(places[name], dark * (_my_light_left() if name == Session.me else 1.0)))


# How much of my own light I see by, as the dark gets to me: it dims a little, and slowly comes and goes. It's only how it looks. What it finds on a lump of
# ore is as ever, and friends see it whole.
func _my_light_left() -> float:
	var felt := Gloom.felt(Gloom.of(Session.state, Session.me))
	if felt <= 0.0:
		return 1.0
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU / DIMS_EVERY)
	return 1.0 - minf(felt * DIMS_BY, 1.0) * lerpf(DIMS.x, DIMS.y, pulse)


# One lit flashlight's lights, from a spot, pointing a way.
func _beam_from(spot: Vector2, way: Vector2) -> Array:
	var dark := _mine_look.underground
	var out := []
	var ahead := Houses.short_of_wall(_builds.shown.call(), spot, spot + way * FLASHLIGHT_AHEAD)
	if dark < 1.0:
		out.append({"at": Vector3(ahead.x, 0.3, ahead.y), "reach": FLASHLIGHT_REACH, "color": FLASHLIGHT_COLOR * (1.0 - dark)})
	if dark > 0.0:
		out.append({"at": Vector3(spot.x, BEAM_HIGH, spot.y), "reach": BEAM_REACH, "color": BEAM_COLOR * dark, "way": way, "wide": BEAM_WIDE, "comes_first": true})
	out.append({"at": Vector3(spot.x, 0.9, spot.y), "reach": FLASHLIGHT_GLOW, "color": FLASHLIGHT_COLOR * 0.35, "comes_first": dark > 0.0})
	return out


# The strings of lights nearest the middle of the screen, dimmed at dusk as the lamps are.
func strings_shown() -> Array:
	var middle := _middle()
	var share := lerpf(DUSK_SHARE, 1.0, _sky.dark())
	var strings := _strings.lit_strings() if is_at_stop() else []
	for string in strings:
		string.lit *= share
	if screen.is_first_person:
		return StringList.nearest(strings, Vector3(middle.x, EYE_HEIGHT, middle.y))
	return StringList.shown(strings, Vector3(middle.x, EYE_HEIGHT, middle.y), screen.camera_facing(), screen.half_seen())


# The lights nearest the middle of the screen, and the sky's light the night took, for every shader. See night.gdshaderinc.
func _show_night() -> void:
	var lights := lights_shown()
	var spot := Vector3(_middle().x, EYE_HEIGHT, _middle().y)
	var windows := _houses.light_windows(_lamps, LampList.MOST - _many_lights, spot, get_process_delta_time())
	if not screen.is_first_person:
		windows = LampList.in_view(windows, spot, screen.camera_facing(), screen.half_seen())
	# The lamps come first, so if there are ever too many it's a window's that's left out.
	LampList.show(lights + windows)
	_mine_look.lanterns.show_lit(lights)
	StringList.show(strings_shown())
	var open := 1.0 - _mine_look.underground
	var taken := _sky.taken() * (open * (minf(ROOM_AT_NIGHT * lerpf(0.75, 1.25, _sky.night_brightness), 1.0) if is_at_stop() else 1.0))
	RenderingServer.global_shader_parameter_set("night_floor", open * _sky.dark() * SkyLight.NIGHT_FLOOR * lerpf(0.75, 1.25, _sky.night_brightness))
	RenderingServer.global_shader_parameter_set("indoor_night", Vector3(taken.r, taken.g, taken.b))


# No lamps, and none of the night, for every shader. _show_night puts it back.
func _no_night() -> void:
	LampList.show([])
	StringList.show([])
	RenderingServer.global_shader_parameter_set("night_floor", 0.0)
	RenderingServer.global_shader_parameter_set("indoor_night", Vector3.ZERO)


# Dark once everyone's asleep, then light again in the morning.
func _darken(seconds: float) -> void:
	if _is_out_in_dark and not Rescue.is_from_dark(Session.state.people[Session.me]):
		_up_from_the_dark()
	var is_out_cold := folks.is_out() and not Rescue.is_late(Session.state.people[Session.me])
	var is_night_over := Session.people_here().all(func(name): return Session.state.people[name].asleep) and not folks.is_getting_into_bed()
	_darkness = move_toward(_darkness, 1.0 if is_night_over else 0.0, seconds / DAWN_SECONDS)
	_out = move_toward(_out, 1.0, seconds / OUT_SECONDS.x) if is_out_cold else move_toward(_out, 0.0, seconds / OUT_SECONDS.y)
	_night.color.a = maxf(smoothstep(0.0, 1.0, _darkness), smoothstep(0.0, 1.0, _out))


# Whether I'm out cold, or up while someone's being found: nothing of mine shows.
func _is_down() -> bool:
	return _out >= 0.5 or Session.is_in() and Finding.is_on(Session.state) and not Session.state.people[Session.me].asleep


# A second copy on one PC needs its own folder, because the host tells people apart by what's in it. Any other option is
# for try_out.gd.
func _start_from(options: Dictionary) -> void:
	get_window().title = Brand.NAME
	WindowSize.fit(get_window())
	if options.has("copy"):
		Session.folder = "user://copy_%d/" % options.copy.to_int()
		DirAccess.make_dir_recursive_absolute(Session.folder)
		options.erase("copy")
	if not options.is_empty() and ResourceLoader.exists(TRY_OUT):
		add_child(load(TRY_OUT).new(self, options))
	else:
		load_game(around.open)
