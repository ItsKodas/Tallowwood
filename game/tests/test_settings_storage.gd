extends RefCounted

# What the Esc menu's settings keep on this PC: the All volume, the router switch, the port, and the Full screen signal.

const ALL_FILE := "user://test_settings_all.json"
const VIEW_FILE := "user://test_settings_storage.cfg"
const FOLDER := "user://test_settings_storage/"


func test_all_volume_sets_master_bus_and_restores(t) -> void:
	DirAccess.remove_absolute(ALL_FILE)
	var all := AllVolume.new()
	all.settings_path = ALL_FILE
	all.set_volume(0.5)
	var loud := AudioServer.get_bus_volume_db(0)
	var was_muted := AudioServer.is_bus_mute(0)
	all.set_muted(true)
	var muted := AudioServer.is_bus_mute(0)
	# Always put the Master bus back, before anything can fail the test.
	AudioServer.set_bus_volume_db(0, 0.0)
	AudioServer.set_bus_mute(0, false)
	t.near(loud, linear_to_db(0.25), "half is squared")
	t.ok(not was_muted, "not muted at first")
	t.ok(muted, "muted")
	t.near(AudioServer.get_bus_volume_db(0), 0.0, "put back")
	t.ok(not AudioServer.is_bus_mute(0), "and unmuted")
	all.free()
	DirAccess.remove_absolute(ALL_FILE)


func test_all_volume_starts_full_without_a_file(t) -> void:
	DirAccess.remove_absolute(ALL_FILE)
	AudioServer.set_bus_volume_db(0, -20.0)
	var all := AllVolume.new()
	all.settings_path = ALL_FILE
	all.load_settings()
	var got := [all.volume, all.muted, AudioServer.get_bus_volume_db(0), AudioServer.is_bus_mute(0)]
	AudioServer.set_bus_volume_db(0, 0.0)
	AudioServer.set_bus_mute(0, false)
	t.eq(got[0], 1.0, "full")
	t.ok(not got[1], "not muted")
	t.near(got[2], 0.0, "the bus matches")
	t.ok(not got[3], "and is on")
	all.free()


func test_all_volume_saves_and_loads(t) -> void:
	DirAccess.remove_absolute(ALL_FILE)
	var all := AllVolume.new()
	all.settings_path = ALL_FILE
	all.volume = 0.3
	all.muted = true
	all.save_settings()
	var again := AllVolume.new()
	again.settings_path = ALL_FILE
	again.load_settings()
	var got := [again.volume, again.muted]
	AudioServer.set_bus_volume_db(0, 0.0)
	AudioServer.set_bus_mute(0, false)
	t.eq(got, [0.3, true])
	t.eq(AllVolume.SETTINGS_FILE, "user://all.json")
	all.free()
	again.free()
	DirAccess.remove_absolute(ALL_FILE)


func test_open_router_defaults_on_and_saves(t) -> void:
	DirAccess.remove_absolute(VIEW_FILE)
	t.eq(ViewSettings.load_open_router(VIEW_FILE), true, "on to start with")
	ViewSettings.save_discord(false, VIEW_FILE)
	ViewSettings.save_open_router(false, VIEW_FILE)
	t.eq(ViewSettings.load_open_router(VIEW_FILE), false, "kept off")
	t.eq(ViewSettings.load_discord(VIEW_FILE), false, "Discord is as it was")
	ViewSettings.save_open_router(true, VIEW_FILE)
	t.eq(ViewSettings.load_open_router(VIEW_FILE), true, "and on again")
	DirAccess.remove_absolute(VIEW_FILE)


func test_invite_only_defaults_on_and_saves(t) -> void:
	DirAccess.remove_absolute(VIEW_FILE)
	t.eq(ViewSettings.load_invite_only(VIEW_FILE), true, "on with nothing kept")
	ViewSettings.save_discord(false, VIEW_FILE)
	t.eq(ViewSettings.load_invite_only(VIEW_FILE), true, "and with other settings kept but not this")
	ViewSettings.save_invite_only(false, VIEW_FILE)
	t.eq([ViewSettings.load_invite_only(VIEW_FILE), ViewSettings.load_discord(VIEW_FILE)], [false, false], "kept off, and Discord as it was")
	ViewSettings.save_invite_only(true, VIEW_FILE)
	t.eq(ViewSettings.load_invite_only(VIEW_FILE), true, "and on again")
	DirAccess.remove_absolute(VIEW_FILE)


func test_save_port_keeps_the_rest(t) -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	# A name and look kept by a build from before characters: only read now, never written.
	var before := ConfigFile.new()
	before.set_value(Remembered.PART, "name", "Sam")
	before.set_value(Remembered.PART, "gender", "female")
	before.save(FOLDER + Remembered.FILE)
	Remembered.save(FOLDER, "1.2.3.4", "pw", "24680")
	Remembered.save_port(FOLDER, "24700")
	var kept := Remembered.read(FOLDER)
	DirAccess.remove_absolute(FOLDER + Remembered.FILE)
	t.eq(kept.port, "24700", "the new port")
	t.eq(kept.address, "1.2.3.4", "same address")
	t.eq(kept.password, "pw", "same password")
	t.eq(kept.look.name, "Sam", "same name")
	t.eq(kept.look.gender, "female", "same look")


func test_full_screen_says_when_it_switches(t) -> void:
	DirAccess.remove_absolute(VIEW_FILE)
	var tree := Engine.get_main_loop() as SceneTree
	var full := FullScreen.new(VIEW_FILE, false)
	# The root takes no children until the first frame.
	await tree.process_frame
	tree.root.add_child(full)
	var heard := [0]
	full.changed.connect(func(): heard[0] += 1)
	var was := full.is_full()
	full.switch()
	var now := full.is_full()
	var once: int = heard[0]
	# Back, so the test window is as it was.
	full.switch()
	full.queue_free()
	t.eq(once, 1, "said once")
	t.eq(now, not was, "flipped")
	t.eq(heard[0], 2, "and again going back")
	DirAccess.remove_absolute(VIEW_FILE)
