extends RefCounted

# The file of characters: up to six, slot 1 keeping this PC's token.

var _folder := ""


func _make() -> String:
	_folder = "user://test_characters_%d_%d/" % [OS.get_process_id(), Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(_folder)
	return _folder


func _remove() -> void:
	for file in DirAccess.get_files_at(_folder):
		DirAccess.remove_absolute(_folder + file)
	DirAccess.remove_absolute(_folder + Characters.FILE)
	DirAccess.remove_absolute(_folder + Characters.FILE + Characters.ASIDE)
	DirAccess.remove_absolute(_folder)
	Characters._lost.erase(_folder)


func _put(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _cfg(folder: String, name: String) -> void:
	var file := ConfigFile.new()
	if name != "":
		file.set_value(Remembered.PART, "name", name)
	file.set_value(Remembered.PART, "hair", "bun")
	file.set_value(Remembered.PART, "address", "somewhere")
	file.save(folder + Remembered.FILE)


func _look() -> Dictionary:
	return Looks.clean({"hair": "curly", "top": "flannel"})


func _hand_made(folder: String, data: Dictionary) -> void:
	Saves.write(folder + Characters.FILE, data)


func _character(name: String, look := {}) -> Dictionary:
	return {"id": Saves.new_token().left(8), "token": Saves.new_token(), "name": name, "look": look}


func test_nothing_there_means_nobody(c) -> void:
	var folder := _make()
	var data := Characters.read(folder, func(): return [])
	c.eq(data.characters, [], "no characters")
	c.eq(data.playing, "", "nobody played as")
	c.eq(Characters.playing(data), {}, "nobody")
	_remove()


func test_slot_one_from_last_time(c) -> void:
	var folder := _make()
	_cfg(folder, "Koda")
	var data := Characters.read(folder, func(): return [])
	c.eq(data.characters.size(), 1, "one")
	c.eq(data.characters[0].name, "Koda", "name")
	c.eq(data.characters[0].token, Saves.token(folder), "this PC's token")
	c.eq(data.characters[0].look.hair, "bun", "look kept")
	c.eq(Characters.playing(data).name, "Koda", "played as")
	c.ok(FileAccess.file_exists(folder + Characters.FILE), "written")
	_remove()


func test_slot_one_from_a_save_when_no_name(c) -> void:
	var folder := _make()
	_cfg(folder, "")
	var token := Saves.token(folder)
	var save := {"tokens": {"Koda": token}, "saved_at": 5, "state": {"people": {"Koda": {"look": {"hair": "bun"}}}}}
	var older := {"tokens": {"Old": token}, "saved_at": 1, "state": {"people": {"Old": {"look": {"hair": "long"}}}}}
	var data := Characters.read(folder, func(): return [older, save])
	c.eq(data.characters.size(), 1, "one")
	c.eq(data.characters[0].name, "Koda", "newest save's name")
	c.eq(data.characters[0].look.hair, "bun", "look from the save")
	c.eq(data.characters[0].token, token, "this PC's token")
	_remove()


func test_first_made_gets_this_pcs_token(c) -> void:
	var folder := _make()
	var first := Characters.add(folder, "Mia", _look())
	c.eq(first.token, Saves.token(folder), "slot 1")
	var second := Characters.add(folder, "Sam", _look())
	c.ok(second.token != first.token, "different")
	c.ok(Saves.is_token(second.token), "a token")
	_remove()


func test_at_most_six(c) -> void:
	var folder := _make()
	for n in Characters.MOST:
		c.ok(not Characters.add(folder, "P%d" % n, _look()).is_empty(), "added %d" % n)
	c.eq(Characters.add(folder, "Extra", _look()), {}, "seventh")
	var seven: Array = []
	for n in 7:
		seven.append(_character("Q%d" % n))
	_hand_made(folder, {"format": 1, "characters": seven, "playing": seven[0].id, "retired": []})
	c.eq(Characters.read(folder).characters.size(), 7, "all seven read")
	_remove()


func test_empty_names_are_never_saved(c) -> void:
	var folder := _make()
	c.eq(Characters.add(folder, "   ", _look()), {}, "blank")
	c.eq(Characters.read(folder).characters, [], "nobody")
	_remove()


func test_deleting(c) -> void:
	var folder := _make()
	var first := Characters.add(folder, "Mia", _look())
	var second := Characters.add(folder, "Sam", _look())
	Characters.play_as(folder, second.id)
	c.eq(Characters.remove(folder, second.id), OK, "removed")
	var data := Characters.read(folder)
	c.eq(data.playing, first.id, "first left is played as")
	c.ok(second.token in data.retired, "retired")
	c.eq(Characters.remove(folder, first.id), OK, "removed last")
	data = Characters.read(folder)
	c.eq(data.characters, [], "none left")
	var again := Characters.add(folder, "Nia", _look())
	c.ok(again.token != first.token, "retired PC token isn't handed out")
	c.ok(first.token in Characters.read(folder).retired, "still retired")
	_remove()


func test_damaged_file_is_kept_aside(c) -> void:
	var folder := _make()
	Characters.add(folder, "Mia", _look())
	Characters.add(folder, "Sam", _look())
	# A write keeps the file before it as .old.
	c.ok(FileAccess.file_exists(folder + Characters.FILE + ".old"), "an old copy")
	_put(folder + Characters.FILE, "garbage")
	var data := Characters.read(folder, func(): return [])
	c.eq(data.characters.size(), 1, "the old copy's characters")
	c.ok(FileAccess.file_exists(folder + "characters_unopened"), "garbage kept aside")
	c.ok(not data.lost, "not lost")
	var again := Characters.read(folder, func(): return [])
	c.eq(again.characters, data.characters, "the same again, no rebuild")
	_put(folder + Characters.FILE, "more garbage")
	Characters.read(folder, func(): return [])
	c.ok(FileAccess.file_exists(folder + "characters_unopened_2"), "second garbage kept aside")
	_put(folder + Characters.FILE, "bad")
	_put(folder + Characters.FILE + ".old", "bad")
	c.ok(Characters.read(folder, func(): return [])["lost"], "lost")
	_remove()


func test_reading_without_saves_doesnt_write(c) -> void:
	var folder := _make()
	_cfg(folder, "")
	var data := Characters.read(folder)
	c.eq(data.characters, [], "nobody without saves")
	c.ok(not FileAccess.file_exists(folder + Characters.FILE), "nothing written")
	_remove()


func test_crash_mid_write_loses_nothing(c) -> void:
	var folder := _make()
	_cfg(folder, "Cfg")
	var mine := _character("Mia", _look())
	_hand_made(folder, {"format": 1, "characters": [mine], "playing": mine.id, "retired": []})
	DirAccess.rename_absolute(folder + Characters.FILE, folder + Characters.FILE + Saves.NEW)
	var data := Characters.read(folder, func(): return [])
	c.eq(data.characters.size(), 1, "one")
	c.eq(data.characters[0].name, "Mia", "from the new file, not the cfg")
	_remove()


func test_unknown_choices_are_kept(c) -> void:
	var folder := _make()
	var mine := _character("Mia", {"hair": "mohawk", "top": "tee"})
	_hand_made(folder, {"format": 1, "characters": [mine], "playing": mine.id, "retired": [], "extra": 7})
	var data := Characters.read(folder)
	c.eq(data.characters[0].look.hair, "mohawk", "stored as it was")
	c.ok(data.characters[0].look.hair not in Looks.CHOICES.hair, "unknown")
	c.ok(Looks.clean(Characters.look_of(data.characters[0])).hair in Looks.CHOICES.hair, "clean when used")
	c.eq(Characters.look_of(data.characters[0]).name, "Mia", "name set")
	Characters.add(folder, "Sam", _look())
	data = Characters.read(folder)
	c.eq(data.characters[0].look.hair, "mohawk", "kept when written back")
	c.eq(data.get("extra"), 7, "unknown fields kept")
	_remove()


func test_newer_file_is_read_not_written(c) -> void:
	var folder := _make()
	var one := _character("Mia", _look())
	var two := _character("Sam", _look())
	_hand_made(folder, {"format": 2, "characters": [one, two], "playing": one.id, "retired": []})
	var before := FileAccess.get_file_as_bytes(folder + Characters.FILE)
	var data := Characters.read(folder)
	c.ok(data.is_newer, "newer")
	c.eq(Characters.add(folder, "New", _look()), {}, "can't add")
	c.eq(Characters.change(folder, one.id, "X", _look()), ERR_UNAUTHORIZED, "can't change")
	c.eq(Characters.remove(folder, one.id), ERR_UNAUTHORIZED, "can't remove")
	c.eq(Characters.play_as(folder, two.id), OK, "play as works")
	c.eq(Characters.read(folder).playing, two.id, "in memory")
	c.eq(FileAccess.get_file_as_bytes(folder + Characters.FILE), before, "bytes unchanged")
	_remove()


func test_bad_tokens_are_dropped(c) -> void:
	var folder := _make()
	var bad := _character("Bad")
	bad.token = "abc"
	var good := _character("Good")
	_hand_made(folder, {"format": 1, "characters": [bad, good], "playing": bad.id, "retired": []})
	var data := Characters.read(folder)
	c.eq(data.characters.size(), 1, "one")
	c.eq(data.characters[0].name, "Good", "the good one")
	c.eq(data.playing, good.id, "played as moves on")
	_remove()


func test_copies_are_separate(c) -> void:
	var one := _make()
	var one_folder := one
	var two := _make()
	Characters.add(one_folder, "Mia", _look())
	c.eq(Characters.read(one_folder).characters.size(), 1, "one has her")
	c.eq(Characters.read(two).characters, [], "two has nobody")
	for folder in [one_folder, two]:
		_folder = folder
		_remove()


func test_change_keeps_token(c) -> void:
	var folder := _make()
	var mia := Characters.add(folder, "Mia", _look())
	c.eq(Characters.change(folder, mia.id, "Mina", Looks.clean({"hair": "bun"})), OK, "changed")
	var now := Characters.playing(Characters.read(folder))
	c.eq(now.name, "Mina", "name")
	c.eq(now.look.hair, "bun", "look")
	c.eq(now.token, mia.token, "token")
	c.eq(Characters.change(folder, mia.id, "  ", _look()), ERR_INVALID_PARAMETER, "blank")
	_remove()


func test_good_old_copy_with_no_file_is_used(c) -> void:
	var folder := _make()
	Characters.add(folder, "Mia", _look())
	Characters.add(folder, "Sam", _look())
	Characters.add(folder, "Zed", _look())
	DirAccess.remove_absolute(folder + Characters.FILE)
	var data := Characters.read(folder, func(): return [])
	c.eq(data.characters.size(), 2, "the old copy's characters, no rebuild")
	c.eq(data.characters[0].name, "Mia", "first one there")
	c.eq(data.characters[1].name, "Sam", "second one there")
	c.ok(FileAccess.file_exists(folder + Characters.FILE), "put back")
	c.eq(Characters.read(folder).characters.size(), 2, "and stays")
	_remove()


func test_failed_put_back_leaves_old_copy_alone(c) -> void:
	var folder := _make()
	Characters.add(folder, "Mia", _look())
	Characters.add(folder, "Sam", _look())
	Characters.add(folder, "Zed", _look())
	DirAccess.remove_absolute(folder + Characters.FILE)
	# A folder where the file belongs: nothing can be swapped in there.
	DirAccess.make_dir_absolute(folder + Characters.FILE)
	var before := FileAccess.get_file_as_bytes(folder + Characters.FILE + Characters.OLD)
	var data := Characters.read(folder, func(): return [])
	c.eq(data.characters.size(), 2, "still the old copy's, from memory")
	Characters.add(folder, "Nia", _look())
	c.eq(FileAccess.get_file_as_bytes(folder + Characters.FILE + Characters.OLD), before, "old copy untouched")
	_remove()


# Someone who's played before, with both files damaged: slot 1 is rebuilt from the cfg and written, and the next read is
# still told they were lost, until the Characters screen has said so.
func test_lost_is_kept_until_said(c) -> void:
	var folder := _make()
	_cfg(folder, "Koda")
	_put(folder + Characters.FILE, "bad")
	_put(folder + Characters.FILE + Characters.OLD, "bad")
	var first := Characters.read(folder, func(): return [])
	c.ok(first.lost, "lost")
	c.eq(first.characters.size(), 1, "slot 1 rebuilt from the cfg")
	c.ok(not _is_damaged(folder + Characters.FILE), "and written")
	c.ok(Characters.read(folder, func(): return []).lost, "still lost on the next read, which finds a good file")
	c.ok(Characters.read(folder).lost, "and on any read")
	Characters.said_lost(folder)
	c.ok(not Characters.read(folder).lost, "not once it's been said")
	_remove()


func _is_damaged(path: String) -> bool:
	return Saves.read(path).get("characters") == null


# A damaged file that can't be kept aside is never written over, and the characters are said to be lost.
func test_damaged_file_that_cant_be_kept_aside(c) -> void:
	var folder := _make()
	_cfg(folder, "Koda")
	_put(folder + Characters.FILE, "bad")
	# A folder where the file would be kept aside, so it can't be renamed there.
	DirAccess.make_dir_absolute(folder + Characters.FILE + Characters.ASIDE)
	var before := FileAccess.get_file_as_bytes(folder + Characters.FILE)
	var data := Characters.read(folder, func(): return [])
	c.ok(data.lost, "lost")
	c.eq(FileAccess.get_file_as_bytes(folder + Characters.FILE), before, "not written over by the rebuild")
	c.eq(Characters.add(folder, "Mia", _look()), {}, "nor by adding someone")
	c.eq(FileAccess.get_file_as_bytes(folder + Characters.FILE), before, "still as it was")
	c.ok(Characters.read(folder).lost, "still lost")
	_remove()


# A cfg from before looks were kept has a name and no look: slot 1 keeps the name, with the body the newest save that
# knows this PC's token has, not a surprise.
func test_slot_one_name_without_a_look(c) -> void:
	var folder := _make()
	var file := ConfigFile.new()
	file.set_value(Remembered.PART, "name", "Koda")
	file.set_value(Remembered.PART, "pronoun", "she")
	file.save(folder + Remembered.FILE)
	var token := Saves.token(folder)
	var kept := Looks.clean({"gender": "female", "hair": "bun", "skin": Looks.CHOICES.skin[2], "top": "flannel"})
	var older := Looks.clean({"gender": "female", "hair": "long"})
	var save := {"tokens": {"Ko": token}, "saved_at": 5, "state": {"people": {"Ko": {"look": kept}}}}
	var old := {"tokens": {"Old": token}, "saved_at": 1, "state": {"people": {"Old": {"look": older}}}}
	var other := {"tokens": {"Jo": Saves.new_token()}, "saved_at": 9, "state": {"people": {"Jo": {"look": Looks.clean({"hair": "buzz"})}}}}
	var data := Characters.read(folder, func(): return [old, save, other])
	c.eq(data.characters.size(), 1, "one")
	c.eq(data.characters[0].name, "Koda", "the cfg's name")
	for field in ["gender", "hair", "skin", "top"]:
		c.eq(data.characters[0].look.get(field), kept[field], "the newest save's %s" % field)
	_remove()
	folder = _make()
	file.save(folder + Remembered.FILE)
	data = Characters.read(folder, func(): return [other])
	c.eq(data.characters[0].name, "Koda", "with no save, still the cfg's name")
	c.eq(data.characters[0].look.gender, "female", "as the cfg's she")
	_remove()
