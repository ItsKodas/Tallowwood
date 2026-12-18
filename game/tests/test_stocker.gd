extends "res://tests/stocking_land.gd"

# The Stocker: a job with no post, who keeps the shops stocked. Here, just the job: carrying comes later.


func sign_up() -> int:
	return put("help_wanted", Vector2i(18, 7))


func test_stocker_is_a_job(t):
	t.eq(Staff.JOBS, ["counter", "prep", "stocker"], "")
	shop()
	land.change({"do": "staff", "name": "Mo", "by": SAM, "staff": {"look": 5, "job": "counter", "post": counter, "start": 8, "end": 16, "worked": 0.0}})
	t.eq(land.request(SAM, "staff_set", {"name": "Mo", "fields": {"job": "stocker"}}), "", "")
	t.eq([land.state.staff.Mo.job, land.state.staff.Mo.post], ["stocker", 0], "no post")


func test_a_stocker_has_no_post(t):
	shop()
	stocker()
	t.eq(land.request(SAM, "staff_set", {"name": "Mo", "fields": {"post": counter}}), Staff.WRONG_POST, "")
	t.eq(land.request(SAM, "staff_set", {"name": "Mo", "fields": {"post": table}}), Staff.WRONG_POST, "")


func test_a_stocker_is_one_of_the_two(t):
	shop()
	sign_up()
	land.change({"do": "staff", "name": "Other", "staff": {"look": 5, "job": "counter", "post": counter, "start": 8, "end": 16, "worked": 0.0}})
	stocker()
	land.staff._until_applicant = 0.0
	drive_staff(300.0)
	t.eq(land.state.get("applicant", {}), {}, "two on staff, nobody asks")
	land.change({"do": "staff", "name": "Other", "staff": {}})
	land.staff._until_applicant = 0.0
	drive_staff(300.0)
	t.ok(not land.state.get("applicant", {}).is_empty() or land.traffic.vehicles.any(func(one): return one.has("applying")), "with room for one, someone comes")


func test_a_stocker_parks_by_the_help_wanted_sign(t):
	shop()
	stocker()
	var car := {"staff": "Mo", "id": 901}
	t.eq(land.staff.parks_by(car), Plot.SIZE.x / 2.0, "the middle with no sign")
	var sign := sign_up()
	t.eq(land.staff.parks_by(car), Plot.middle_of(land.state.builds[sign]).x, "the sign's middle")


func test_an_idle_stocker_steps_over_to_the_help_wanted_sign(t):
	shop()
	var sign := sign_up()
	stocker("Mo", Vector2(Dishes.behind(land.state, land.state.builds[counter]).floor()) + Vector2.ONE * 0.5)
	drive_quiet(30.0)
	var walker: Dictionary = land.staff.walker_of("Mo")
	t.eq(walker.doing, "idle", "")
	t.ok(not walker.has("trip"), "no trip")
	t.ok(Plot.far_from(walker.at, Plot.area(land.state.builds[sign])) <= 1.5, "beside the sign: %s" % [walker.at])


func test_a_stocker_behind_a_counter_doesnt_stop_the_bell(t):
	shop()
	land.set_build(fridge, {"slots": [{"item": "garden_salad", "count": 5}, null, null, null]})
	stocker("Mo", Vector2(Dishes.behind(land.state, land.state.builds[counter]).floor()) + Vector2.ONE * 0.5)
	land._spots[SAM] = Vector2(30.0, 3.0)
	land.traffic.add_hungry(["garden_salad"])
	drive_staff(60.0)
	t.ok(land._changes.any(func(one): return one.do == "bell"), "the bell rings for us")


func test_the_business_app_shows_a_stocker(t):
	start([SAM])
	var was := [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = SAM
	Session.world = land
	land.state.staff = {"Mo": {"look": 7, "job": "stocker", "post": 0, "start": 9, "end": 17, "worked": 0.0}}
	var app := BusinessApp.new()
	t.ok(app.job_button("Mo", "stocker").is_main, "a button for their job")
	app.job_button("Mo", "counter").pressed.emit()
	t.eq(land.state.staff.Mo.job, "counter", "the switch goes to the counter")
	app.free()
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]


func test_the_interview_mentions_stocking(t):
	shop()
	t.eq(land.staff.interview(1)[1].says, "I can take orders at a counter, make food at a prep table or keep the shops stocked. It'd be $6 an hour, paid at the end of the day.", "")
