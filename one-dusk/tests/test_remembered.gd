# What someone typed and picked last time.

var folder := "user://test_remembered_%d/" % OS.get_process_id()


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(folder)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		DirAccess.remove_absolute(folder + Remembered.FILE)
		DirAccess.remove_absolute(folder)

func write(text: String) -> void:
	var file := FileAccess.open(folder + Remembered.FILE, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func test_everything_comes_back(t):
	var look := {"name": "Zoë", "color": "purple", "hat": "straw", "pronoun": "she"}
	Remembered.save(folder, look, "26.12.34.56")
	t.eq(Remembered.read(folder), {"look": look, "address": "26.12.34.56"}, "all of it")
	Remembered.save(folder, look.merged({"name": ""}, true), "")
	t.eq(Remembered.read(folder).look.name, "", "an empty name stays empty, so it asks for one")

func test_the_first_time(t):
	var first := Remembered.read(folder)
	t.eq([first.look.name, first.address], ["", ""], "nothing typed")
	t.eq(Looks.clean(first.look).merged({"name": ""}, true), first.look, "and something to wear")

# The connection test kept a name, a color and an address in the same file.
func test_what_the_connection_test_kept(t):
	write("[last_time]\n\nname=\"Sam\"\ncolor=\"green\"\naddress=\"26.1.2.3\"\n")
	t.eq(Remembered.read(folder), {"look": {"name": "Sam", "color": "green", "hat": "none", "pronoun": "they"}, "address": "26.1.2.3"}, "still there")

func test_nonsense_in_the_file(t):
	write("[last_time]\n\nname=7\ncolor=\"tartan\"\nhat=[]\naddress=99\n")
	var read := Remembered.read(folder)
	t.eq([read.look.name, read.look.color, read.look.hat, read.address], ["", "red", "none", "99"], "tidied")
