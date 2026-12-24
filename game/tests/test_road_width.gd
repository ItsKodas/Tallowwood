extends "res://tests/helper.gd"

# WildLand.around(7) beyond the new tree line and to either side of the land, from before the road was widened, without WAL_WAITED.
const WIDE_BUSH_7 := 4225316373
# Bare while Wal's cab waited up by the land, before he pulled up just off the road.
const WAL_WAITED := Rect2i(-10, 0, 10, 1)

# The highway: each lane as wide as a lane of a two-way driveway, and widened away from the land, so the roadside, the car
# parks and everything on this side stay where they were.


func test_each_lane_is_as_wide_as_a_two_way_driveways(t):
	t.eq(Plot.ROAD_LINES, LaneMap.TWO_WAY / 2.0, "edge line to middle line, the same as a driveway lane")
	t.eq(Plot.NEAR_LANE, Plot.ROAD_MIDDLE + Plot.ROAD_LINES / 2.0, "the near lane down its middle")
	t.eq(Plot.FAR_LANE, Plot.ROAD_MIDDLE - Plot.ROAD_LINES / 2.0, "and the far one")


# The near edge, the roadside strip and where drivers pull over are where they were. It widens away from the land.
func test_it_widens_away_from_the_land(t):
	t.eq([Plot.ROAD_TO, Plot.ROAD_EDGE, Plot.LAYBY], [-2.9, -2.85, -1.75], "this side as it was")
	t.near(Plot.ROAD_TO - (Plot.ROAD_MIDDLE + Plot.ROAD_LINES), 0.35, "the same strip of tar outside the near line")
	t.near((Plot.ROAD_MIDDLE - Plot.ROAD_LINES) - Plot.ROAD_FROM, 0.35, "and outside the far one")


# Players can still cross to the far side, and nothing grows on the road or the verge across it.
func test_the_far_side_is_still_there(t):
	t.ok(-Plot.WANDERS < Plot.ROAD_FROM - 1.0, "I can walk across to the grass: %s" % Plot.WANDERS)
	t.ok(-WildLand.THINGS_OFF_THE_ROAD < Plot.ROAD_FROM - 1.0, "nothing grows on the far verge")
	var wild := WildLand.around(7)
	for cell: Vector2i in wild:
		if cell.y < 0 and cell.y >= floori(Plot.ROAD_FROM) - 1:
			t.ok(false, "%s grows at %s, on the road" % [wild[cell], cell])
			break


# The bush across the road is rolled as it always was, so a game's bush doesn't change past the new verge.
func test_the_bush_beyond_stays_as_it_was(t):
	var wild := WildLand.around(7)
	var deep := {}
	for cell: Vector2i in wild:
		if (cell.y < -17 or cell.y >= 0) and not WAL_WAITED.has_point(cell):
			deep[cell] = wild[cell]
	t.eq(deep.hash(), WIDE_BUSH_7, "the same bush, rolled the same: %d" % deep.hash())


# The ground and the map paint the road from Plot.
func test_the_ground_and_map_paint_the_same_road(t):
	var land := Land.new()
	var ground: ShaderMaterial = land._material
	t.eq([ground.get_shader_parameter("road_from"), ground.get_shader_parameter("road_to"), ground.get_shader_parameter("road_middle"), ground.get_shader_parameter("road_lines")], [Plot.ROAD_FROM, Plot.ROAD_TO, Plot.ROAD_MIDDLE, Plot.ROAD_LINES], "the ground")
	land.free()
	t.eq(ParkingMap.FROM, floorf(Plot.ROAD_FROM) - 1.0, "the parking map shows the far side of the road")


# Drivers keep left for a turn off the road: over on the land side of the near lane by the time they turn, and back to its
# middle a little after coming out. Cars just passing stay in the middle.
func test_cars_keep_left_to_turn(t):
	var turns := Traffic.ROLLS_ON["car"] + Traffic.TURNS_IN["car"]
	t.near(Traffic.across("car", -1, Traffic.PULLING_IN, 20.0, 20.0 + turns), Plot.TURNS_FROM, "on the land side as it turns in")
	t.near(Traffic.across("car", -1, Traffic.PULLING_IN, 20.0, 20.0 + turns + Traffic.KEEPS_LEFT + 1.0), Plot.NEAR_LANE, "in the middle well before")
	t.near(Traffic.across("car", -1, Traffic.DRIVING, 20.0, 20.0), Plot.TURNS_FROM, "at a car park's turn")
	t.near(Traffic.across("car", -1, Traffic.DRIVING, 20.0, 20.0 + Traffic.KEEPS_LEFT + 1.0), Plot.NEAR_LANE, "in the middle well before it")
	t.near(Traffic.across("car", -1, Traffic.DRIVING, 20.0, 20.5, false, Traffic.CAME_OUT), Plot.TURNS_FROM, "just out, and drawn a little behind, still on the land side")
	t.near(Traffic.across("car", -1, Traffic.DRIVING, 20.0, 20.0 - Traffic.KEEPS_LEFT - 1.0, false, Traffic.CAME_OUT), Plot.NEAR_LANE, "and back in the middle after it")
	t.near(Traffic.across("car", -1, Traffic.DRIVING, Traffic.NO_SPOT, 0.4), Plot.NEAR_LANE, "a car just passing stays in the middle")
	var out := Traffic.STRAIGHT_OUT + Traffic.TURNS_OUT["car"]
	t.near(Traffic.across("car", -1, Traffic.LEAVING, 20.0, 20.0 - out), Plot.TURNS_FROM, "pulled out to the land side")
	t.near(Plot.NEAR_LANE - Plot.TURNS_FROM, -0.8, "which is where the near lane was, so turns are as they were")
	t.ok(Plot.TURNS_FROM - Traffic.HALF_WIDE > Plot.ROAD_MIDDLE and Plot.TURNS_FROM + Traffic.HALF_WIDE < Plot.ROAD_TO, "and the car's still in its lane")


# A joined player sees a car just out of a car park drawn a little behind where it is, catching up. Its keeping left goes
# by where it is, so it's drawn easing back to the lane's middle smoothly, not swung across and back.
func test_a_car_drawn_late_keeps_left_by_where_it_is(t):
	var one := {"x": 23.0, "way": -1.0, "speed": 5.0, "late": 0.6, "doing": Traffic.DRIVING, "spot": 20.0, "bay": 0}
	t.near(Highway.steers_at(one), 20.0, "a car back on the road goes by where it is, ahead of where it's drawn")
	one.bay = 7
	t.near(Highway.steers_at(one), 23.0, "and one booked into a car park by where it's drawn, as it's meant to be late")
	one.merge({"bay": 0, "doing": Traffic.PULLING_IN})
	t.near(Highway.steers_at(one), 23.0, "and one pulling in by where it's drawn")
