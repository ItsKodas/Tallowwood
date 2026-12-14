func test_building_the_land_leaves_everyone_elses_luck_alone(t):
	var rolls := func(): return [randi(), randi(), randi()]
	seed(123)
	var expected: Array = rolls.call()
	seed(123)
	var land := Land.new()
	t.eq(rolls.call(), expected, "the same numbers with the land built in between")
	land.free()
	Blocks.kept.clear()
