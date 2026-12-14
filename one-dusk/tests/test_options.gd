func test_reads_options_either_way(t):
	var options := Options.read(PackedStringArray(["--join=26.1.2.3", "--shot", "C:/a b.png", "--alone", "--name", "Jo"]))
	t.eq(options.get("join"), "26.1.2.3", "with =")
	t.eq(options.get("shot"), "C:/a b.png", "with a space")
	t.eq(options.get("alone"), "", "nothing after it")
	t.eq(options.get("name"), "Jo", "the last one")
	t.eq(Options.read(PackedStringArray()), {}, "none")
