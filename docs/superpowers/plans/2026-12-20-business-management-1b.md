# Business Management Step 1b (Staff) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Up to four staff, each working in one zone or Anywhere, with a new Whatever's needed job (serve, then
restock, then prep) and one staff member per till, set from Y's Staff tab.

**Architecture:** Works in is one new field on each staff entry (`works_in`, a zone id, 0 for Anywhere), read through
`Staff.works_in` so a deleted zone reads as Anywhere and old saves need no conversion. Who is working which till is
host-only walker state (`walker.till`), handed out once a step by a claim pass in `Staff.step`, so four staff on
Anywhere never all run to one queue. `Traffic.could_serve` asks `Staff.could_serve`, which counts Counter hands and free
Whatever's-needed hands. The Stocker and the new job plan through `Stocking.plan` and `Stocking.tidy` with a zone filter.
Y's Staff tab gains Works in chips and the fourth job.

**Tech Stack:** Godot 4.8, GDScript. Tests: the project's own runner, `tests/run.gd`, `func test_x(t):` with `t.eq` and
`t.ok`.

**Spec:** `docs/superpowers/specs/2026-12-19-business-management-design.md`: "Step 1b: Staff", "How a goods driver buys"
step 3 (who could serve), "For the builder" (the Whatever's needed and Works in bullets) and "Calls made for the owner
while building step 1a". Read them first. The 1a ledger `.superpowers/sdd/2026-12-19-business-management-1a/progress.md`
has the parked `could_serve` items this plan picks up. Steps 2 and 3 are out of scope.

## Global Constraints

- All in-game words are pixel text (`Chunky`/`Brush`).
- Male/Female icons only; no gendered "they" in player-facing text.
- Test runs: from `game/`, `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/<file>.gd`. A
  gitignored `game/override.cfg` sets its own user folder, turns file logging off and sets no_focus.
- The full suite runs in three background batches (a–h, i–r, s–z), one file per run; test_car_park_cars and test_traffic
  need a 900 s limit. Each batch:
  `timeout 1200 bash -c 'for f in tests/test_[a-h]*.gd; do case "$f" in *test_car_park_cars.gd|*test_traffic.gd) continue;; esac; godot_console --headless --path . -s tests/run.gd -- "$f" 300 || echo "FAILED $f"; done'`
  (then `[i-r]` and `[s-z]`), and the two slow files on their own:
  `timeout 1000 godot_console --headless --path . -s tests/run.gd -- tests/test_car_park_cars.gd 900`, the same for
  `tests/test_traffic.gd`. Known timing checks that fail under load (rerun on their own before blaming the change):
  `test_car_parks` (two "quick"), `test_shapes` (listing quick), `test_stocking` (planning quick).
- Commit `.uid` files and keep files LF.
- Never use bare git stash. Never push.
- Changelog lines go under `## Next version` in `game/CHANGELOG.md`.
- Figures, verbatim from the spec: `Staff.MOST` is **4**; $6 an hour (`Staff.WAGE`), eight hours at most
  (`Staff.LONGEST`), paid from the shared wallet at the end of the day, leaving if they can't be paid: all unchanged.
  Four staff for a full day cost $192.
- Words, verbatim: "Works in", "Anywhere", "Whatever's needed", "Counter", "Prep", "Stocker". Words the spec leaves to
  the builder (listed for the owner at the end): `Staff.FULL` "There's four working here already.", `StaffTab.WAGES`
  ending "four at most.", the Staff tab's "Job" heading and its note (Task 4).
- Works in is `state.staff[name].works_in: int`: a zone id from `state.zones`, or `Staff.ANYWHERE` (0). Missing means
  Anywhere. Always read it through `Staff.works_in(state, one)`. New hires start on Anywhere and Whatever's needed (job
  id `"needed"`). Old saves' staff keep their job and post and read as Anywhere: no conversion, no saved flag.
- Claims (`walker.till`, `walker.table`) live on walkers, on the host only: never saved, never sent.
- A player always comes first. Staff never change what's sold, open or close anything, or empty the honesty box.
- Game windows: `--position 4640,90`, no keyboard focus; test saves set their own `Session.folder`. Never turn the camera.
  Close any Godot you start by its process id.
- **Shared with the hot food session**, which is changing `kitchen.gd`, `staff.gd` around line 453, `bag.gd`,
  `carry.gd`, `pockets.gd`, `trips.gd` and `stocking.gd` on its own branch. Keep 1b's edits to those files small and
  apart, so the later merge is easy:
  - `sim/staff.gd`: only the constants at the top, `parks_by`, `step`, `_go_home`, `_work`, `_stock` (two locals and
    two arguments), `_call_back`, `_spot_at`, `hire`, `set_up`, new statics after `day_cost` (`works_in`, `zones_for`,
    `zone_shown`, `covers`, `shares_post`), two lines at the top of `_looks_again` (one plan per step, Task 3), and new functions
    appended after `packed()` at the end of the file. `_is_player_at` keeps its signature; a new `_is_player_at_build`
    sits beside it. **Never** `_counter`, `_fridge_with`, `_take_plate`, `_put_back`, `put_plates_back`, `_prep` or
    `wanted_dish` (lines 401–535).
  - `rules/stocking.gd`: only the signatures of `plan`, `_plan` and `tidy`, one filter line in `_plan`'s step 4, and
    one skip in `tidy`'s source loop. `_plan`'s `p` dict is left as it is.
  - `kitchen.gd`, `trips.gd`, `bag.gd`, `carry.gd`, `pockets.gd`: not touched.
- **Merging with `claude/deeper-cooking`** (the hot food branch, not yet on main; it may be merged in before 1b is built,
  and the plan works either way). That branch rewrites `_stock` into a list of callables (`bin_run`, `plan`, `bin_run`,
  `tidy`), turns plate returns in `_work`, `_go_home` and `_counter` into `_plate_back`, changes `_plan`'s `p` dict, and
  makes `_help` with zone 0 still do bin runs. When the two meet:
  - `_stock`'s locals `zones` and `zone` (Task 1) feed its `plan` and `tidy` callables, and both `bin_run` callables get
    the zone filter too (shop bins: only the zone's shop storage; elsewhere: only sources in the zone), so a zoned
    Stocker stays in their zone.
  - `_release` (Task 3) calls `_plate_back`, not `_put_back`, so a plate with nowhere to go becomes rotten food as theirs
    does.
  - `_work`'s put-back for a Counter hand who lost the till while holding a plate (`_put_back` in 1b) becomes
    `_plate_back` too: on that branch `_put_back` clears `carries` and returns false when the plate has nowhere to go, so
    the plate silently vanishes. The zoned Stocker's zone goes into all four `_stock` plans: both bin runs, `plan` and
    `tidy`. (A merge note at that line in `staff.gd` says the same.)
  - A Counter hand at a taken till (Task 2) calls `_help` with its own zone; never pass zone 0 to mean "don't help",
    since zone 0 now still does bin runs.
  - Whatever's needed (Task 3) restocks with `plan` only; on the merged branch, run the zoned shop `bin_run` before it,
    as a Stocker does.

## Review Focus

1. **Four staff on Whatever's needed, Anywhere, and one queue.** Exactly one goes to the till; the rest carry on
   stocking or prepping, and nobody else stands behind it. Test: `test_four_on_anywhere_send_one_to_a_queue` (Task 3).
2. **The hand working a till changes job, is let go or goes home mid-serve, carrying a plate.** The plate goes back
   where it came from, the claim ends, and another free hand (or the honesty box) takes over. A Counter hand arriving
   for their shift takes the till over. Tests: `test_a_claim_ends_with_a_new_job_or_being_let_go`,
   `test_a_counter_hand_arriving_takes_over_the_till` (Task 3).
3. **A zone deleted while staff work in it, or the till they're working taken down.** Works in reads Anywhere, the claim
   drops, no error, nothing lost. Tests: `test_a_deleted_zone_means_anywhere` (Task 1),
   `test_a_till_taken_down_drops_the_claim` (Task 3).
4. **One of us steps behind a till a Whatever's-needed hand is working.** A plate in hand is handed over first; then the
   hand steps aside out of our way and does other work, rather than waiting beside it for ever. Tests:
   `test_one_of_us_behind_the_till_sends_them_to_other_work`, `test_a_plate_in_hand_is_handed_over_first` (Task 3).
5. **Every hand is mid-lot at a prep table, or knocked-out players stand by the till.** Nobody could serve: goods buyers
   use the box, and with no box they queue and the hand comes when the lot's done. Tests:
   `test_mid_lot_they_finish_it_first` (Task 3), `test_a_knocked_out_player_could_not_serve` (Task 2).

---

### Task 1: Works in, and four staff

**Files:**
- Modify: `game/sim/staff.gd` (`MOST`, new `ANYWHERE`, `FULL` at lines 11–45; new statics `works_in`, `zones_for`,
  `zone_shown` after `day_cost`; `parks_by` 150–161; `_stock` 267–281; `hire` line 653 adds `works_in`; `set_up` 686–711)
- Modify: `game/rules/stocking.gd` (`plan` 536, `_plan` 566 and its step 4 at ~592, `tidy` 877 and its `ids` at 889–892)
- Modify tests: `game/tests/stocking_land.gd` (`stocker()` gains `works_in`; `in_zone` and `count` move here from
  `test_staff_helping.gd`), `game/tests/test_staff_helping.gd`, `test_stocker_lost.gd`, `test_stocker_trips.gd`,
  `test_tidying.gd` (drop their copies of the moved helpers), `game/tests/test_staff.gd`
  (`test_two_at_most` → `test_four_at_most`; the hiring test asserts `works_in`), `game/tests/test_phone.gd:275`
- Test: `game/tests/test_staff_works_in.gd` (new, `extends "res://tests/stocking_land.gd"`)

**Interfaces:**
- Produces (`Staff`), the names the town session uses:
  - `const MOST := 4`, `const ANYWHERE := 0`, `const FULL := "There's four working here already."`
  - `static func works_in(state: Dictionary, one: Dictionary) -> int` — `one.works_in` when it's an int and a key of
    `state.zones`, else `ANYWHERE`
  - `static func zones_for(state: Dictionary, one: Dictionary) -> Array` — `[]` (every zone) for Anywhere, else
    `[works_in]`
  - `static func zone_shown(state: Dictionary, one: Dictionary) -> int` — the zone a Counter or Prep hand's post is in
    while they have one (a bell on a counter goes by the counter), else `works_in`. The Staff tab lights this chip, and
    Task 2's `covers` goes by the post.
  - `staff_set` request field `works_in: int` (rules in Step 3); `hire` writes `"works_in": ANYWHERE`. When a `post`
    moves Works in to another zone, the staff entry also gets `moved_to: int` (that zone), for the Staff card's line
    (Task 4). It stays on the entry, and the MOVED line on the card, until the next `staff_set` for them drops it.
- Produces (`Stocking`):
  - `static func plan(state: Dictionary, from: Vector2, held: Dictionary, zones := []) -> Dictionary` — `[]` as today;
    otherwise only trips for those zones, every tier including fills. Other zones' needs still weigh in `_fewer_first`.
  - `static func tidy(state: Dictionary, from: Vector2, held: Dictionary, zone := 0) -> Dictionary` — 0 as today;
    otherwise goods are only picked up from that zone's storage. Where they go is unchanged: back-store storage set up
    for the item first, then the nearest that takes it.
- Produces (tests): `stocking_land.stocker(name := "Mo", at := Vector2(30.5, 5.5), works_in := Staff.ANYWHERE) ->
  String`, `in_zone(item: String, of_zone := zone) -> int`, `count(id: int, item: String) -> int` (the one copy:
  `test_staff_helping`, `test_stocker_lost`, `test_stocker_trips` and `test_tidying` drop theirs).

- [ ] **Step 1: Write the failing tests** in `tests/test_staff_works_in.gd`:

```gdscript
extends "res://tests/stocking_land.gd"

# Works in: a zone, or Anywhere. Four staff at most.

var other_crate := 0


# A second shop: an honesty box selling pumpkins, and a crate. Gives its zone.
func other_shop() -> int:
	var box := till_selling(["pumpkins"], Vector2i(44, 4))
	other_crate = put("crate", Vector2i(44, 7))
	var other := Zones.zone_of(land.state, box)
	assert(other != 0 and other != zone and Zones.zone_of(land.state, other_crate) == other)
	return other


func works_in(name: String, zone_id: int) -> String:
	return land.request(SAM, "staff_set", {"name": name, "fields": {"works_in": zone_id}})


func test_four_at_most(t):
	t.eq([Staff.MOST, Staff.FULL], [4, "There's four working here already."], "")


func test_old_saves_staff_keep_their_jobs_on_anywhere(t):
	shop()
	land.change({"do": "staff", "name": "Kim", "by": SAM, "staff": {"look": 901, "job": "counter", "post": counter, "start": 8, "end": 16, "worked": 0.0}})
	var save := land.saved()
	land = Homestead.new(save.state, save.today)
	var one: Dictionary = land.state.staff.Kim
	t.eq([one.job, one.post, one.has("works_in")], ["counter", counter, false], "kept as they were")
	t.eq([Staff.works_in(land.state, one), Staff.zones_for(land.state, one)], [Staff.ANYWHERE, []], "")


func test_works_in_a_zone(t):
	shop()
	var other := other_shop()
	stocker()
	t.eq(works_in("Mo", other), "", "")
	t.eq([land.state.staff.Mo.works_in, Staff.zones_for(land.state, land.state.staff.Mo)], [other, [other]], "")
	t.eq(works_in("Mo", 99), Zones.GONE, "no such zone")
	t.eq(land.request(SAM, "staff_set", {"name": "Mo", "fields": {"works_in": "Cafe"}}), Homestead.NONSENSE, "")
	t.eq(works_in("Mo", Staff.ANYWHERE), "", "")
	t.eq(Staff.works_in(land.state, land.state.staff.Mo), Staff.ANYWHERE, "")


func test_a_deleted_zone_means_anywhere(t):
	shop()
	var other := other_shop()
	stocker()
	works_in("Mo", other)
	t.eq(land.request(SAM, "zone", {"do": "delete", "id": other}), "", "")
	t.eq([Staff.works_in(land.state, land.state.staff.Mo), Staff.zones_for(land.state, land.state.staff.Mo)], [Staff.ANYWHERE, []], "")


# Works in and a Counter or Prep hand's post never disagree.
func test_works_in_follows_the_post(t):
	shop()
	var other := other_shop()
	var far_counter := put("counter", Vector2i(46, 9))
	t.eq(Zones.zone_of(land.state, far_counter), other, "in the other shop")
	worker("counter", counter)
	works_in("Kim", zone)
	t.eq(land.request(SAM, "staff_set", {"name": "Kim", "fields": {"post": far_counter}}), "", "")
	t.eq([land.state.staff.Kim.post, land.state.staff.Kim.works_in], [far_counter, other], "picking a post in another zone moves Works in")
	t.eq(land.state.staff.Kim.get("moved_to", 0), other, "for the card's line")
	works_in("Kim", zone)
	t.eq([land.state.staff.Kim.post, land.state.staff.Kim.works_in], [0, zone], "a zone without the post clears it")
	t.ok(not land.state.staff.Kim.has("moved_to"), "")
	land.request(SAM, "staff_set", {"name": "Kim", "fields": {"post": far_counter}})
	works_in("Kim", Staff.ANYWHERE)
	t.eq(land.state.staff.Kim.post, far_counter, "Anywhere keeps the post")
	t.eq(Staff.zone_shown(land.state, land.state.staff.Kim), other, "and shows the post's zone")


func test_a_stocker_in_a_zone_stocks_only_that_zone(t):
	shop()
	till_selling(["pumpkins"], Vector2i(24, 4))
	var other := other_shop()
	out_back(Vector2i(33, 8), {"pumpkins": 40})
	var from := Vector2(30.5, 5.5)
	t.eq(Stocking.plan(land.state, from, Stocking.no_holds(), [other]).get("zone", 0), other, "")
	t.eq(Stocking.plan(land.state, from, Stocking.no_holds(), [zone]).get("zone", 0), zone, "")
	stocker("Mo", from, zone)
	trip_done()
	trip_done()
	t.ok(in_zone("pumpkins") > 0, "into their zone")
	t.eq(in_zone("pumpkins", other), 0, "never the other")


func test_a_stocker_in_a_zone_tidies_only_that_zone(t):
	shop()
	other_shop()
	for id in [crate_in, other_crate]:
		land.set_build(id, {"takes": {"tags": [], "items": ["pumpkins"]}})
		fill(id, {"wood": 5})
	var from := Vector2(30.5, 5.5)
	var none := Stocking.no_holds()
	var ids := func(trip: Dictionary) -> Array: return trip.get("pickups", []).map(func(p): return p.id)
	t.eq(ids.call(Stocking.tidy(land.state, from, none, Zones.zone_of(land.state, other_crate))), [other_crate], "")
	t.eq(ids.call(Stocking.tidy(land.state, from, none, zone)), [crate_in], "")
	t.eq(ids.call(Stocking.tidy(land.state, from, none)).size(), 2, "Anywhere: both, as before")


# A zoned Stocker still puts tidied goods where the back store is set up for them, not just the nearest crate.
func test_zoned_tidying_goes_where_its_set_up_for(t):
	shop()
	land.set_build(crate_in, {"takes": {"tags": [], "items": ["pumpkins"]}})
	fill(crate_in, {"wood": 5})
	var near := out_back(Vector2i(30, 12))
	var set_up := out_back(Vector2i(60, 30))
	land.set_build(set_up, {"takes": {"tags": [], "items": ["wood"]}})
	var trip := Stocking.tidy(land.state, Vector2(30.5, 5.5), Stocking.no_holds(), zone)
	t.eq(trip.get("drops", []).map(func(d): return d.id), [set_up], "not %d, the nearest" % near)


func test_staff_in_a_zone_park_by_it(t):
	shop()
	var other := other_shop()
	stocker()
	works_in("Mo", other)
	var first: int = Tills.in_zone(land.state, other)[0]
	t.eq(land.staff.parks_by({"staff": "Mo"}), Plot.middle_of(land.state.builds[first]).x, "")
```

  In `tests/test_staff.gd`, `test_two_at_most` becomes `test_four_at_most` (three more staff added with `land.change`
  before driving; nobody else asks), and the hiring test adds `one.works_in` to its assertion, expecting
  `Staff.ANYWHERE`. In `tests/test_phone.gd:275` the staff dict has four entries. Adjust `far_counter`'s cell if
  `Zones.growth` puts it elsewhere, keeping it in `other`.
- [ ] **Step 2: Run to see them fail.** `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_staff_works_in.gd`.
  Expected: FAIL (`Staff.ANYWHERE` not found).
- [ ] **Step 3: Implement.** `set_up` handles, in this order, `job` (as today), `works_in`, `post`, then the hours.
  `works_in`: not an int → `NONSENSE`; not `ANYWHERE` and not a key of `state.zones` → `Zones.GONE`; set it, then if it
  isn't Anywhere and the post's zone differs, `post = 0`. `post` (valid as today): if `works_in(state, one)` isn't
  Anywhere and the post's zone differs, `works_in` becomes the post's zone and `moved_to` is set to it (any other
  `staff_set` drops `moved_to`). The post's zone is `Zones.zone_of(state, Dishes.spot_for(state, post))` for a Counter
  hand (a bell on a counter is the counter) and `Zones.zone_of(state, post)` for Prep; `zone_shown` uses the same rule.
  `parks_by`: with no post but a zone, the middle x of `Tills.in_zone(state, zone)[0]` when there is one; otherwise as
  today. `_stock` reads their entry and works out `var zones := zones_for(state, one)` and `var zone := works_in(state,
  one)` once at its top, then passes `zones` to `Stocking.plan` and `zone` to `Stocking.tidy` (on the deeper-cooking
  branch the same two locals feed every callable in its list; see Global Constraints). `Stocking._plan` gains
  `in_zones := []` and, in step 4's loop beside the `only` check, skips needs whose zone isn't in it when it isn't
  empty; its `p` dict is left alone. `tidy` keeps gathering `ids` as today, so `set_up` still lists the back store set
  up for each item; in the source loop, with `zone != 0`, an id whose cached `Zones.indexed_zone` isn't `zone` is skipped as a
  source after it has been added to `set_up`.
- [ ] **Step 4: Run the tests**, then `test_staff`, `test_phone`, `test_stocker`, `test_stocker_trips`,
  `test_stocker_lost`, `test_staff_helping`, `test_tidying`, `test_stocking`. Expected: PASS.
- [ ] **Step 5: Commit.**

```bash
git add game/sim/staff.gd game/rules/stocking.gd game/tests/stocking_land.gd game/tests/test_staff_helping.gd game/tests/test_stocker_lost.gd game/tests/test_stocker_trips.gd game/tests/test_tidying.gd game/tests/test_staff.gd game/tests/test_phone.gd game/tests/test_staff_works_in.gd game/tests/test_staff_works_in.gd.uid
git commit -m "Staff: Works in a zone or Anywhere, and four at most"
```

---

### Task 2: One staff member per till, and who could serve

**Files:**
- Modify: `game/sim/staff.gd` (new statics `covers`, `shares_post` after `works_in`; new `works`, `is_free`, `could_serve` appended
  after `packed()`; `_work` 236–241: a Counter hand whose till someone else works helps instead; `_call_back` 314–336:
  such a hand isn't called back to it)
- Modify: `game/sim/traffic.gd` (`could_serve` 2452–2466, `_serves_at` 575–578, the front's `is_served` 565–567)
- Modify tests: `game/tests/stocking_land.gd` (new `handy`)
- Test: `game/tests/test_staff_tills.gd` (new, `extends "res://tests/stocking_land.gd"`)

**Interfaces:**
- Consumes: Task 1's `Staff.works_in`, `Staff.ANYWHERE`.
- Produces (`Staff`):
  - `static func covers(state: Dictionary, one: Dictionary, till: int) -> bool` — whose job covers that till: a Counter
    hand whose `Dishes.spot_for(state, one.post)` is it (the post decides while there is one, whatever Works in says),
    or Whatever's needed (`"needed"`) when the till's zone isn't 0 and is their Works in (any zone for Anywhere). False
    for Prep, Stocker and honesty boxes.
  - `static func shares_post(state: Dictionary, name: String) -> String` — for a Counter hand with a real post (not 0,
    still in `state.builds`), the first Counter hand before them in `state.staff` order whose post is the same till
    (by `Dishes.spot_for`) and who is on shift now (`is_on(one, state.hour)`), else `""`. That is the hand who keeps the
    till; while they're off shift the later hand works it and `shares_post` gives `""`. Works the same on every machine,
    so the Staff card can say so (Task 4).
  - `func works(walker: Dictionary, till: int) -> bool` — the walker is working this till now: a Counter hand whose post
    is it, unless another walker here (not going home) is a Counter hand at the same till and comes earlier in
    `state.staff`; or a Whatever's-needed hand whose `walker.get("till", 0)` is it.
  - `func is_free(walker: Dictionary) -> bool` — false when their staff entry is gone (let go this step); else on shift
    (`is_on`), not `doing == "home"`, `carries == ""`, not `"fetching"`, and not in `state.prepping` (in the middle of a
    lot).
  - `func could_serve(till: int) -> bool` — some free walker who `works` it, or a free Whatever's-needed walker with no
    till of their own who `covers` it.
  - walker field `till: int` (host only; set by Task 3's claim pass, and by tests here)
- Produces (`Traffic`): `could_serve(till)` counts a player who is here, awake, not `Rescue.is_out`, has a spot
  (`home.has_spot`, then `home.spot_of`) within `SERVES_WITHIN`; otherwise `home.staff.could_serve(till)`.
  `_serves_at(walker, counter)` is `home.staff.works(walker, counter)`. At the front, a walker whose `till` is this
  counter counts as serving it wherever they are, as a helper out helping does, so the bell doesn't ring for them.
- Produces (tests): `stocking_land.handy(name := "Ash", works_in := Staff.ANYWHERE, at := Vector2(30.5, 5.5)) ->
  Dictionary` — a Whatever's-needed hand (`job "needed"`, post 0, 8 to 16) put with `land.change` and `arrived`, `wait`
  and `plan_in` 0, as `worker()` does. Gives the walker. Until Task 3 such a walker just stands idle.

- [ ] **Step 1: Write the failing tests** in `tests/test_staff_tills.gd`:

```gdscript
extends "res://tests/stocking_land.gd"

# One staff member per till, and who could come and serve it.

const AWAY := Vector2(5.5, 30.5)


func drive(seconds: float) -> void:
	drive_staff(seconds)


func test_a_knocked_out_player_could_not_serve(t):
	shop()
	land._spots[SAM] = Plot.middle_of(land.state.builds[counter]) + Vector2(1.0, 0.0)
	t.ok(land.traffic.could_serve(counter), "")
	land.state.people[SAM].out = {"since": 0.0}
	t.ok(not land.traffic.could_serve(counter), "knocked out")
	land.state.people[SAM].out = {}
	land._spots.erase(SAM)
	t.ok(not land.traffic.could_serve(counter), "no spot, and no error")


func test_whatevers_needed_in_the_zone_could_serve(t):
	shop()
	land._spots[SAM] = AWAY
	var ash := handy("Ash")
	t.ok(land.traffic.could_serve(counter), "Anywhere covers every zone's tills")
	var other := Zones.zone_of(land.state, till_selling(["pumpkins"], Vector2i(44, 4)))
	land.request(SAM, "staff_set", {"name": "Ash", "fields": {"works_in": other}})
	t.ok(not land.traffic.could_serve(counter), "works in another zone")
	land.request(SAM, "staff_set", {"name": "Ash", "fields": {"works_in": zone}})
	t.ok(land.traffic.could_serve(counter), "")
	ash.carries = "garden_salad"
	t.ok(not land.traffic.could_serve(counter), "carrying a plate")
	ash.carries = ""
	land.change({"do": "prepping", "name": "Ash", "job": {"id": table, "dish": "garden_salad", "left": 30.0, "of": 45.0}})
	t.ok(not land.traffic.could_serve(counter), "in the middle of a lot")
	land.change({"do": "prepping", "name": "Ash", "job": {}})
	ash.till = 999
	t.ok(not land.traffic.could_serve(counter), "working another till")
	ash.erase("till")
	land.state.hour = 20.0
	t.ok(not land.traffic.could_serve(counter), "off shift")


func test_a_till_someone_is_working_is_taken(t):
	shop()
	land._spots[SAM] = AWAY
	var ash := handy("Ash")
	var bo := handy("Bo")
	ash.till = counter
	t.eq([land.staff.works(ash, counter), land.staff.works(bo, counter)], [true, false], "")
	t.ok(Staff.covers(land.state, land.state.staff.Bo, counter), "Bo could, but it's Ash's")


func test_two_counter_hands_at_one_till_one_serves(t):
	shop()
	land._spots[SAM] = AWAY
	fill(crate_in, {"wood": 20})
	land.request(SAM, "till_sells", {"id": counter, "what": "wood", "is_on": true})
	land.traffic.else_roll = 0.9
	var kim := worker("counter", counter, "Kim")
	var lee := worker("counter", counter, "Lee")
	t.eq([land.staff.works(kim, counter), land.staff.works(lee, counter)], [true, false], "the first hired")
	t.eq([Staff.shares_post(land.state, "Lee"), Staff.shares_post(land.state, "Kim")], ["Kim", ""], "")
	var car := land.traffic.add(true, "car", ["wood"])
	car.many = 4
	var lee_behind := 0
	for i in int(180.0 / 0.05):
		drive(0.05)
		if lee.doing == "at_post" and Dishes.is_behind(land.state, land.state.builds[counter], lee.at):
			lee_behind += 1
		if land.state.money > 0:
			break
	t.eq([land.state.money, land.state.builds[counter].served_by], [16, "Kim"], "")
	t.eq(lee_behind, 0, "Lee never works it from behind")


func test_no_bell_for_a_till_a_hand_is_coming_to(t):
	shop()
	land._spots[SAM] = AWAY
	land.set_build(fridge, {"slots": [{"item": "garden_salad", "count": 5}, null, null, null]})
	var ash := handy("Ash")
	ash.till = counter
	land.take_changes()
	land.traffic.add_hungry(["garden_salad"])
	t.ok(drive_until(func(): return land.state.builds[counter].get("ticket") != null, 180.0), "")
	t.ok(not land.take_changes().any(func(c): return c.do == "bell"), "Ash is on it")
```

  (`Rescue.is_out` reads a non-empty `person.out`.)
- [ ] **Step 2: Run to see them fail.** `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_staff_tills.gd`.
  Expected: FAIL.
- [ ] **Step 3: Implement** the interfaces above. In `_work`, after the post check: a Counter hand who doesn't `works`
  their post's till sets `doing "idle"`, calls `_help` with the post's zone as the quiet branch of `_counter` does, and
  waits 0.5, and `_call_back` leaves such a hand on their trip (they'd only stand behind someone else's till).
  `is_served` at the front: a player who is here, `has_spot` and is behind it (today's check calls `spot_of` for a
  player with no spot yet, which crashes), or a walker who `_serves_at` it and is behind it, helping, or has it as
  `till` (and for a dish, `_has_nearby` as today). Add to `test_a_knocked_out_player_could_not_serve` a hungry driver
  reaching the front while Sam has no spot: a ticket and the bell, no error.
- [ ] **Step 4: Run the tests**, then `test_served_goods`, `test_staff`, `test_staff_helping`, `test_bell`,
  `test_kitchen`, `test_fair_queue`. Expected: PASS.
- [ ] **Step 5: Commit.** `git commit -m "Staff: one per till, and Whatever's needed hands count as someone to serve"`
  with the files above and the new test's `.uid`.

---

### Task 3: Whatever's needed

**Files:**
- Modify: `game/sim/staff.gd` (`JOBS`, `POSTS`; `step` calls the claim pass and resets `_planned`; two lines at the top
  of `_looks_again` 286–293; `_go_home`; `_work` lines 219–236;
  `_spot_at` 368–375 goes by what the post is; a new `_is_player_at_build(id, post)` beside `_is_player_at` 355–365,
  which keeps its signature and callers; `hire` 643–653; new `_claim_tills`, `_still_claims`, `_claim`, `_release`,
  `_needed`, `_table_for`, `_behind_spot` appended at the end of the file)
- Modify tests: `game/tests/stocking_land.gd` (`held_shopper` moves here from `test_staff_helping.gd`),
  `game/tests/test_staff_helping.gd`, `game/tests/test_staff.gd` (`hired()`, the hiring test)
- Test: `game/tests/test_staff_needed.gd` (new, `extends "res://tests/stocking_land.gd"`)

**Interfaces:**
- Consumes: Task 1's `works_in`, `zones_for`, `Stocking.plan(..., zones)`; Task 2's `covers`, `works`, `is_free`,
  `handy`.
- Produces (`Staff`): `const JOBS := ["needed", "counter", "prep", "stocker"]` (in the Staff tab's order);
  `POSTS["needed"] = []`. `hire` gives `{"job": "needed", "post": 0, "works_in": ANYWHERE, ...}` and no longer picks a
  counter or table. Walker fields `till: int` (the till they're working) and `table: int` (the prep table they're
  using), host only. `func _claim_tills() -> void` (called by tests for timing).
- Produces (tests): `stocking_land.held_shopper() -> Dictionary` (moved unchanged); `test_staff.hired(job :=
  "counter") -> String` — hires, then unless `job == "needed"` asks `staff_set` for that job with post `counter`, so the
  Counter tests stay Counter tests.

The claim pass and the job's order (the signatures don't settle these):

```gdscript
# Once a step, before anyone works. Claims that no longer hold go first. Then each till with someone waiting (or a ticket)
# that nobody works and none of us is behind gets the nearest free Whatever's-needed hand it's covered by, a tie to the
# earlier walker. Zones lowest first, tills lowest id first. Runs only while a Whatever's-needed hand is here.
func _claim_tills() -> void:
	var state := _home().state
	var hands := walkers.filter(func(w): return state.get("staff", {}).get(w.name, {}).get("job", "") == "needed")
	if hands.is_empty():
		return
	for walker in hands:
		if walker.get("till", 0) != 0 and not _still_claims(walker):
			_release(walker)
	var zones: Array = Zones.index(state).keys()
	zones.sort()
	for zone: int in zones:
		if zone == 0:
			continue
		for till: int in Zones.serving_in(state, zone):
			var build: Dictionary = state.builds[till]
			if build.left > 0 or build.get("waiting", 0) <= 0 and build.get("ticket") == null:
				continue
			if walkers.any(func(w): return works(w, till)) or _is_player_at_build(till, build):
				continue
			var middle := Plot.middle_of(build)
			var best: Dictionary = {}
			for walker in hands:
				if walker.get("till", 0) == 0 and is_free(walker) and covers(state, state.staff[walker.name], till) \
						and (best.is_empty() or walker.at.distance_to(middle) < best.at.distance_to(middle)):
					best = walker
			if not best.is_empty():
				_claim(best, till)
```

  - `_still_claims(walker) -> bool`: on shift, not going home, still on `"needed"`, the till still a finished serving
    spot, no other walker (not going home) a Counter hand posted at it (a Counter hand who arrives takes over, and
    Task 2's `works` already gives the till to them), and someone waiting, a ticket, or the walker carrying or fetching
    a plate. One of us behind it ends the claim only once they're not carrying or fetching a plate, so a plate already
    in hand is handed over first.
  - `_claim(walker, till)`: sets `till`, drops `table`; on a trip already going back, `trip.to` becomes the till's
    spot; on any other trip, `trips.go_back(walker, spot)`. The spot is `_behind_spot(build)`, the cell behind it that
    `_spot_at` gives a serving spot today.
  - `_release(walker)`: drops `till` and clears `way`; a plate in hand goes back (`_put_back`, or `_plate_back` once
    deeper-cooking is merged); `"fetching"` becomes `"idle"`. If the till still stands and they are behind it
    (`Dishes.is_behind(state, build, walker.at)`), they always then `_go_to(walker, _aside(spot, build))`, as a Counter
    hand steps aside today, whatever ended the claim (one of us, a Counter hand arriving, nobody left waiting), so a
    released hand with no other work and no Help Wanted sign never stays put behind it.
  - `_needed(walker, one)`, called from `_work` after the `"fetching"` check:
    1. **A till:** walk to its spot, then `doing "at_post"` and face it. Call `_counter(walker, till, build)` unchanged
       only while there's a ticket, someone waiting, or a plate in hand or being fetched; otherwise `_release` (so
       `_counter`'s quiet branch never starts a helper-sized `_help` trip for them).
    2. **In the middle of a lot:** wait it out (`wait 1.0`). They finish the lot before anything else. When the lot
       ends, drop `table` and set `plan_in = 0`, so they look for a restock before making another lot.
    3. **Every `PLANS_EVERY`** (`plan_in`): restock first: when `_looks_again`, `Stocking.plan(state, at, trips.held,
       zones_for(state, one))`, and `trips.start(walker, trip)` (a Stocker's size, never tidying). With no trip started
       (or `_looks_again` false), `table = _table_for(walker, one)`.
    4. **A table:** while `table` is still a finished prep table nobody else (staff or us) is prepping at and that's no
       Prep hand's post, walk to `_spot_at`, then `kitchen.prep` the `wanted_dish` (before `MAKES_UNTIL`), `wait 1.0`;
       with nothing wanted, drop `table`. One lot per table pick: step 2 drops it when the lot is done.
    5. Otherwise idle, and `_step_over` as a Stocker does.
  - **One plan per step.** A new `var _planned := false`, set false at the top of `step`. `_looks_again` gains two
    lines at its top: when `_planned` is already true, it sets `walker.plan_in = 0.0` and gives false without touching
    `marker`, so that hand tries again next step (0.05 s later) instead of waiting another `PLANS_EVERY`. When it gives
    true it sets `_planned = true`. Stockers, helpers and Whatever's-needed hands all plan through `_looks_again`, so at
    most one `Stocking.plan` (or `help`, or `tidy`) runs a step whatever the crew, with no change to `_stock` or `_help`
    themselves. `_needed` step 3 checks `_planned` itself before calling `_looks_again`: when another hand has already
    planned this step, it leaves `plan_in` at 0 and waits for the next step (no table pick either). Otherwise it calls
    `_looks_again`, and a false from that now only means nothing changed, so the hand goes on to `_table_for`.
  - `_table_for(walker, one) -> int`: before `MAKES_UNTIL`, finished prep tables whose `Zones.kitchen_zone` is their
    Works in (any for Anywhere), nobody prepping there, no other walker's `table`, no Prep hand's post. Sort those
    nearest first (a tie to the lower id), then call `wanted_dish` on each in that order and stop at the first that
    wants something, so it's called only as often as needed. 0 for none.
  - `_work`: line 222's put-back applies to jobs other than `"counter"` and `"needed"`; a walker whose job isn't
    `"needed"` drops `till` and `table` (`_release` when they hold a till). `_go_home` releases too.
  - `_is_player_at_build(id: int, post: Dictionary) -> bool` (new, beside `_is_player_at`, which keeps its signature and
    callers): one of us who is here and `has_spot` behind it for a serving spot, prepping at `id` for a prep table. The
    claim pass, `_still_claims` and `_needed` use it. `_spot_at` branches on `Dishes.is_serving_spot(state, post)`
    rather than the job.

- [ ] **Step 1: Write the failing tests** in `tests/test_staff_needed.gd`:

```gdscript
extends "res://tests/stocking_land.gd"

# Whatever's needed: serves anyone waiting at a till in their zone that nobody's serving, then restocks, then preps.

const AWAY := Vector2(5.5, 30.5)


func drive(seconds: float) -> void:
	drive_staff(seconds)


# The shop's counter also sells wood, 20 of it in the shop's crate, with Sam far off.
func wood_counter() -> void:
	shop()
	land._spots[SAM] = AWAY
	fill(crate_in, {"wood": 20})
	land.request(SAM, "till_sells", {"id": counter, "what": "wood", "is_on": true})
	land.traffic.else_roll = 0.9


func buyer(many := 4) -> Dictionary:
	var car := land.traffic.add(true, "car", ["wood"])
	car.many = many
	return car


func salads() -> void:
	land.set_build(fridge, {"slots": [{"item": "garden_salad", "count": 5}, null, null, null]})


func on(till: int) -> Array:
	return land.staff.walkers.filter(func(one): return one.get("till", 0) == till)


func test_they_serve_a_goods_buyer(t):
	wood_counter()
	handy("Ash")
	buyer()
	t.ok(drive_until(func(): return land.state.money > 0, 180.0), "")
	t.eq([land.state.money, land.state.builds[counter].served_by], [16, "Ash"], "")


func test_they_serve_a_dish_from_the_fridge(t):
	shop()
	land._spots[SAM] = AWAY
	salads()
	handy("Ash")
	land.traffic.add_hungry(["garden_salad"])
	t.ok(drive_until(func(): return land.today.sold.has("garden_salad"), 240.0), "")
	t.eq(land.state.builds[counter].served_by, "Ash", "")


func test_four_on_anywhere_send_one_to_a_queue(t):
	wood_counter()
	for name in ["Ash", "Bo", "Cy", "Di"]:
		handy(name)
	buyer()
	t.ok(drive_until(func(): return land.state.builds[counter].get("waiting", 0) > 0, 180.0), "")
	# Every step for 20 s, through the claim, the walk over and the serve.
	var worst := 0
	var crowded := 0
	for i in int(20.0 / 0.05):
		drive(0.05)
		worst = maxi(worst, on(counter).size())
		var behind := land.staff.walkers.filter(func(one): return Dishes.is_behind(land.state, land.state.builds[counter], one.at))
		if behind.size() > 1 or behind.any(func(one): return one.get("till", 0) != counter):
			crowded += 1
	t.eq(worst, 1, "never more than one per till")
	t.eq(crowded, 0, "nobody else behind it, at any step")
	t.ok(land.state.money > 0, "and served")


func test_called_back_from_a_trip_the_moment_someone_queues(t):
	shop()
	land._spots[SAM] = AWAY
	till_selling(["pumpkins"], Vector2i(24, 4))
	out_back(Vector2i(33, 8), {"pumpkins": 40})
	salads()
	var shopper := held_shopper()
	var ash := handy("Ash")
	t.ok(drive_until(func(): return ash.has("trip"), 10.0), "off restocking")
	land.traffic.shoppers.append(shopper)
	t.ok(drive_until(func(): return ash.get("till", 0) == counter, 1.0), "called back within a second")
	t.eq(land.staff.trips.went_back, 1, "")
	t.ok(drive_until(func(): return land.today.sold.has("garden_salad"), 120.0), "and served")
	t.eq(everywhere("pumpkins"), 40, "nothing lost on the way")


func test_with_nobody_waiting_they_restock_their_zone(t):
	shop()
	land._spots[SAM] = AWAY
	till_selling(["pumpkins"], Vector2i(24, 4))
	var other := Zones.zone_of(land.state, till_selling(["pumpkins"], Vector2i(44, 4)))
	put("crate", Vector2i(44, 7))
	out_back(Vector2i(33, 8), {"pumpkins": 40})
	handy("Ash", other)
	trip_done()
	t.ok(in_zone("pumpkins", other) > 0, "into their zone")
	t.eq(in_zone("pumpkins"), 0, "not the other")


func test_with_nothing_to_carry_they_prep_whats_wanted(t):
	shop()
	land._spots[SAM] = AWAY
	fill(crate_in, {"lettuces": 2, "tomatoes": 2, "radishes": 2})
	handy("Ash")
	t.ok(drive_until(func(): return land.state.get("prepping", {}).has("Ash"), 60.0), "at the table")
	t.ok(drive_until(func(): return Bag.count(land.state.builds[fridge].slots, "garden_salad") > 0, 240.0), "made")


func test_mid_lot_they_finish_it_first(t):
	wood_counter()
	# Beside the table, well within Dishes.STAYS_WITHIN, so Kitchen.step doesn't stop the lot.
	var cell: Vector2i = Staff.round_about(land.state.builds[table], land.in_the_way()).keys()[0]
	var ash := handy("Ash", Staff.ANYWHERE, Vector2(cell) + Vector2.ONE * 0.5)
	ash.table = table
	var lot := {"id": table, "dish": "garden_salad", "left": 600.0, "of": 600.0}
	land.change({"do": "prepping", "name": "Ash", "job": lot})
	var box := till_selling(["wood"], Vector2i(26, 8))
	buyer()
	t.ok(drive_until(func(): return land.state.builds[box].coins > 0, 180.0), "nobody could serve: the box")
	t.eq(ash.get("till", 0), 0, "")
	land.change({"do": "build", "id": box, "build": null})
	buyer()
	t.ok(drive_until(func(): return land.state.builds[counter].get("waiting", 0) > 0, 180.0), "no box: they queue anyway")
	drive(5.0)
	t.eq(ash.get("till", 0), 0, "still on the lot")
	land.change({"do": "prepping", "name": "Ash", "job": {}})
	t.ok(drive_until(func(): return land.state.builds[counter].served_by == "Ash", 120.0), "then the till")


func test_one_of_us_behind_the_till_sends_them_to_other_work(t):
	wood_counter()
	var ash := handy("Ash")
	buyer()
	t.ok(drive_until(func(): return ash.get("till", 0) == counter, 180.0), "")
	land._spots[SAM] = Dishes.behind(land.state, land.state.builds[counter])
	drive(1.0)
	t.eq(ash.get("till", 0), 0, "left to Sam")
	drive(3.0)
	t.ok(not Dishes.is_behind(land.state, land.state.builds[counter], ash.at), "stepped aside, out of Sam's way")
	t.ok(drive_until(func(): return land.state.builds[counter].get("ticket") != null, 120.0), "")
	t.eq(land.kitchen.serve(SAM, counter), "", "")


# A plate already in hand is handed over before they leave the till to us.
func test_a_plate_in_hand_is_handed_over_first(t):
	shop()
	land._spots[SAM] = AWAY
	salads()
	var ash := handy("Ash")
	land.traffic.add_hungry(["garden_salad"])
	t.ok(drive_until(func(): return ash.carries != "", 240.0), "")
	land._spots[SAM] = Dishes.behind(land.state, land.state.builds[counter])
	drive(0.5)
	t.eq(ash.get("till", 0), counter, "still theirs while carrying")
	t.ok(drive_until(func(): return land.today.sold.has("garden_salad"), 60.0), "")
	t.eq(Bag.count(land.state.builds[fridge].slots, "garden_salad"), 4, "the plate was sold, not put back")
	drive(1.0)
	t.eq(ash.get("till", 0), 0, "then left to Sam")


# A Counter hand posted at a till a Whatever's-needed hand is working takes over when they arrive.
func test_a_counter_hand_arriving_takes_over_the_till(t):
	wood_counter()
	var ash := handy("Ash")
	buyer(20)
	t.ok(drive_until(func(): return ash.get("till", 0) == counter, 180.0), "")
	var kim := worker("counter", counter, "Kim")
	drive(0.5)
	t.eq([ash.get("till", 0), land.staff.works(kim, counter), on(counter).size()], [0, true, 0], "Kim's now")
	t.ok(drive_until(func(): return land.state.builds[counter].get("served_by", "") == "Kim", 180.0), "")
	t.ok(not Dishes.is_behind(land.state, land.state.builds[counter], ash.at), "Ash isn't left behind it")


# Nobody can fill this ticket (no salad, nothing to make one from), so the driver's patience still runs out.
func test_an_unfillable_ticket_still_runs_out_of_patience(t):
	shop()
	land._spots[SAM] = AWAY
	var ash := handy("Ash")
	land.traffic.add_hungry(["garden_salad"])
	var queued := func() -> Array: return land.traffic.shoppers.filter(func(one): return one.get("counter", 0) == counter and one.has("reached"))
	t.ok(drive_until(func(): return ash.get("till", 0) == counter and not queued.call().is_empty(), 180.0), "")
	var driver: Dictionary = queued.call()[0]
	var began: float = driver.patience
	drive(10.0)
	t.ok(driver.get("patience", began) < began, "the ring drains while Ash stands there")
	t.ok(drive_until(func(): return queued.call().is_empty(), Dishes.PATIENCE + 60.0), "and they give up")


func test_a_claim_ends_with_a_new_job_or_being_let_go(t):
	for how in ["a new job", "let go"]:
		shop()
		land._spots[SAM] = AWAY
		salads()
		var ash := handy("Ash")
		var bo := handy("Bo", Staff.ANYWHERE, Vector2(40.5, 5.5))
		land.traffic.add_hungry(["garden_salad"])
		t.ok(drive_until(func(): return ash.carries != "" or bo.carries != "", 240.0), how)
		var carrier := ash if ash.carries != "" else bo
		var other := bo if carrier == ash else ash
		if how == "a new job":
			land.request(SAM, "staff_set", {"name": carrier.name, "fields": {"job": "stocker"}})
		else:
			land.request(SAM, "let_go", {"name": carrier.name})
		drive(0.5)
		t.eq([carrier.get("till", 0), carrier.carries], [0, ""], how)
		t.eq(Bag.count(land.state.builds[fridge].slots, "garden_salad"), 5, "%s: the plate went back" % how)
		t.ok(drive_until(func(): return land.today.sold.has("garden_salad"), 120.0), how)
		t.eq(land.state.builds[counter].served_by, other.name, how)


func test_a_till_taken_down_drops_the_claim(t):
	wood_counter()
	var ash := handy("Ash")
	buyer()
	t.ok(drive_until(func(): return ash.get("till", 0) == counter, 180.0), "")
	land.change({"do": "build", "id": counter, "build": null})
	drive(1.0)
	t.eq([ash.get("till", 0), everywhere("wood")], [0, 20], "")


# A guard only: nothing in 1b gives staff a way to do either, so this passes from the start. It's here so a later change
# that does gets caught.
func test_staff_never_empty_the_box_or_change_whats_sold(t):
	wood_counter()
	var box := till_selling(["wood"], Vector2i(26, 8))
	land.set_build(box, {"coins": 12})
	handy("Ash")
	handy("Bo")
	var lists := [Tills.list_of(land.state, counter), Tills.list_of(land.state, box)]
	drive(60.0)
	t.eq([land.state.builds[box].coins, land.state.is_closed], [12, false], "")
	t.eq([Tills.list_of(land.state, counter), Tills.list_of(land.state, box)], lists, "")


func test_claiming_is_quick_on_a_full_land(t):
	full_land()
	land.state.hour = 12.0
	for name in ["Ash", "Bo", "Cy", "Di"]:
		handy(name)
	for spot in Zones.serving_in(land.state, 1):
		land.set_build(spot, {"waiting": 1})
	# The best of five, so a busy PC doesn't fail it. The bar is twice the 1 ms budget. Claims are cleared before each run,
	# so every run does the full search rather than finding everything taken.
	var warm := 1 << 30
	for i in 5:
		for one in land.staff.walkers:
			one.erase("till")
		var began := Time.get_ticks_usec()
		land.staff._claim_tills()
		warm = mini(warm, Time.get_ticks_usec() - began)
	print("  claiming took %d us warm (budget 1 ms)" % warm)
	t.ok(warm < 2000, "warm under 2 ms: %d us" % warm)


# The whole of Staff.step with four Whatever's-needed hands all due to plan: the claim pass, one Stocking.plan (the
# others are turned away until the next step) and table picks. marker is reset each run, so _looks_again lets one plan
# every time rather than only the first.
func test_four_hands_step_quickly_on_a_full_land(t):
	full_land()
	land.state.hour = 12.0
	for name in ["Ash", "Bo", "Cy", "Di"]:
		handy(name)
	var warm := 1 << 30
	for i in 5:
		for one in land.staff.walkers:
			one.plan_in = 0.0
			one.marker = -1
			one.erase("table")
			land.staff.trips.put_away_now(one)
		var made: int = land.staff.trips.plans_made
		var began := Time.get_ticks_usec()
		land.staff.step(0.05)
		warm = mini(warm, Time.get_ticks_usec() - began)
		t.eq(land.staff.trips.plans_made - made, 1, "one plan a step")
	# The bar is twice the budget: 5 ms for a warm Stocking.plan (the spec's, as test_planning_is_quick_on_a_full_land
	# uses) plus 1 ms for the claim pass (test_claiming_is_quick_on_a_full_land), 6 ms in all.
	print("  four hands' step took %d us warm (budget 6 ms)" % warm)
	t.ok(warm < 12000, "warm under 12 ms: %d us" % warm)
```

  In `tests/test_staff.gd`: `hired(job := "counter")` as in Interfaces, and the hiring test becomes
  `test_new_hires_do_whatevers_needed_anywhere`: `hired("needed")`, then `[one.job, one.post, one.works_in,
  Staff.hours_of(one)] == ["needed", 0, Staff.ANYWHERE, 8]`, then with salads in the fridge and Sam away, a hungry
  driver is served by them.
- [ ] **Step 2: Run to see them fail.** `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_staff_needed.gd`.
  Expected: FAIL.
- [ ] **Step 3: Implement** as above. `step()` calls `_claim_tills()` after `trips.step(seconds)` and before the walkers
  work.
- [ ] **Step 4: Run the tests**, then `test_staff`, `test_staff_tills`, `test_staff_works_in`, `test_staff_helping`,
  `test_served_goods`, `test_stocker`, `test_stocker_trips`, `test_phone`, `test_known`, `test_kitchen`, `test_bell`.
  Where a test relied on a hire landing at the counter, set the job with `staff_set`. Expected: PASS.
- [ ] **Step 5: Run the full suite in the background**, in the batches from Global Constraints. Expected: all pass apart
  from the known timing checks.
- [ ] **Step 6: Commit.** `git commit -m "Staff: Whatever's needed serves, then restocks, then preps"` with the files
  above and the new test's `.uid`.

---

### Task 4: Y's Staff tab: Works in and the new job

**Files:**
- Modify: `game/view/panels/business/staff_tab.gd` (job and zone chips in `HFlowContainer`s, Works in, the note, words),
  `game/view/panels/business/business_panel.gd` (`refresh_for`'s zone branch also refreshes `staff_tab`),
  `game/view/main.gd` (`_pick_post` at 1087 and the picking hint at 1451: only Counter and Prep have posts)
- Modify tests: `game/tests/test_business_jobs.gd`, `game/tests/test_business_panel.gd`
  (`test_every_tab_fits_the_smallest_window`)

**Interfaces:**
- Consumes: Task 1's `works_in`, `ANYWHERE`, the `works_in` field of `staff_set`; Task 3's `JOBS`.
- Produces (`StaffTab`):
  - `const JOB_NAMES := {"needed": "Whatever's needed", "counter": "Counter", "prep": "Prep", "stocker": "Stocker"}`
  - `const WORKS_IN := "Works in"`, `const ANYWHERE := "Anywhere"`, `const JOB := "Job"`
  - `const NOTE := "Whatever's needed serves anyone waiting, then restocks, then preps. A set job does that job first, and helps out when it's quiet."`
    (the mock-up's line, without its quote marks), shown under the staff
  - `WAGES` ends "Anyone can hire or let go, four at most."
  - `func zone_button(name: String, zone: int) -> ChunkyButton` — `zone` 0 is Anywhere
  - `const MOVED := "Works in %s now, to match the post."` — under the chips while their entry has `moved_to` (the
    zone's name), so picking a post in another zone never moves Works in unseen. It stays until the next `staff_set`
    for that hand (any change to their job, zone, post or hours) drops `moved_to`; nothing else clears it.
  - `const TAKEN := "%s already works this %s. Helping out instead."` — on a Counter hand's card while
    `Staff.shares_post` names someone (that name, then "counter" or "bell"): only while the hand who keeps the till is
    on shift, and never for hands without a post.
  - Each person: face and Let go; "Works in" then a chip per zone (lowest id first, by its name) and Anywhere last, the
    lit one (`is_main`) being `Staff.zone_shown` (the post's zone while there's a post, else Works in); "Job" then the
    four jobs; Show me where (or Move) only for Counter and Prep; the MOVED or TAKEN line when it applies; the hours
    and pay as today. Pressing the lit chip asks nothing; another asks `staff_set` with `works_in` or `job`.
    `refresh()` also redraws when zone names or zones change, or when any hand comes on or goes off shift: what it
    compares is the staff entries, the zones and their names, and each hand's `Staff.is_on(one, state.hour)`, so a
    TAKEN line comes and goes with the first-hired hand's shift.

- [ ] **Step 1: Write the failing tests** in `tests/test_business_jobs.gd`, replacing
  `test_the_job_switch_has_three_choices` and `test_a_stocker_has_no_show_me_where`:

```gdscript
# A zone made and named here. Gives its id.
func zone_called(called: String) -> int:
	var id: int = land.state.next_zone
	assert(land.request(SAM, "zone", {"do": "make"}) == "")
	assert(land.request(SAM, "zone", {"do": "rename", "id": id, "name": called}) == "")
	return id


func test_the_job_switch_has_four_choices(t):
	in_session({"Mo": person("prep")})
	var app := StaffTab.new()
	t.eq(Staff.JOBS.map(func(job): return app.job_button("Mo", job).parts[0].words), ["Whatever's needed", "Counter", "Prep", "Stocker"], "")
	t.eq(Staff.JOBS.map(func(job): return app.job_button("Mo", job).is_main), [false, false, true, false], "")
	app.free()
	leave_session()


func test_works_in_is_each_zone_then_anywhere(t):
	in_session({"Mo": person("needed")})
	var cafe := zone_called("Cafe")
	var stall := zone_called("Stall")
	var app := StaffTab.new()
	var zones := [cafe, stall, Staff.ANYWHERE]
	t.eq(zones.map(func(z): return app.zone_button("Mo", z).parts[0].words), ["Cafe", "Stall", "Anywhere"], "")
	t.eq(zones.map(func(z): return app.zone_button("Mo", z).is_main), [false, false, true], "no works_in: Anywhere")
	app.zone_button("Mo", stall).pressed.emit()
	t.eq(land.state.staff.Mo.works_in, stall, "")
	app.refresh()
	t.eq(app.zone_button("Mo", stall).is_main, true, "")
	land.request(SAM, "zone", {"do": "rename", "id": stall, "name": "Market"})
	app.refresh()
	t.eq(app.zone_button("Mo", stall).parts[0].words, "Market", "follows a new name")
	land.request(SAM, "zone", {"do": "delete", "id": stall})
	app.refresh()
	t.eq([app.zone_button("Mo", stall), app.zone_button("Mo", Staff.ANYWHERE).is_main], [null, true], "a deleted zone: Anywhere")
	app.free()
	leave_session()


func test_only_counter_and_prep_have_show_me_where(t):
	in_session({"Mo": person("stocker"), "Jo": person("counter", 8), "Al": person("needed", 9), "Bea": person("prep", 10)})
	var app := StaffTab.new()
	var shown := 0
	var hidden := 0
	for button in app.find_children("*", "ChunkyButton", true, false):
		if button.parts[0].get("words", "") in ["Show me where", "Move"]:
			if button.visible:
				shown += 1
			else:
				hidden += 1
	t.eq([shown, hidden], [2, 2], "")
	t.ok(app.find_children("*", "PixelLabel", true, false).any(func(l): return l.text == StaffTab.NOTE), "the note")
	app.free()
	leave_session()


func lines_of(app: StaffTab) -> Array:
	return app.find_children("*", "PixelLabel", true, false).map(func(l): return l.text)


# The card says when picking a post moved Works in, and when someone else already works that till.
func test_the_card_says_when_works_in_moved_or_the_till_is_taken(t):
	in_session({"Jo": person("counter", 8), "Kim": person("counter", 8)})
	land.state.hour = 12.0
	var app := StaffTab.new()
	var taken := func() -> Array: return lines_of(app).filter(func(l): return l.ends_with("Helping out instead."))
	t.eq(taken.call(), [], "two Counter hands with no post share nothing")
	var till: int = land.state.next_id
	land.change({"do": "build", "id": till, "build": Plot.anywhere("counter", Vector2(12.5, 12.5), 0).merged({"left": 0, "by": SAM})})
	for name in ["Jo", "Kim"]:
		land.state.staff[name].post = till
	var stall := zone_called("Stall")
	app.refresh()
	t.eq(taken.call(), [StaffTab.TAKEN % ["Jo", "counter"]], "on Kim's card only")
	land.state.staff.Jo.end = 11
	app.refresh()
	t.eq(taken.call(), [], "Jo's off shift: Kim works it, and the card says nothing")
	land.state.staff.Jo.moved_to = stall
	app.refresh()
	t.ok(lines_of(app).has(StaffTab.MOVED % "Stall"), "")
	t.ok(not StaffTab.MOVED.contains("they") and not StaffTab.TAKEN.contains("they"), "")
	app.free()
	leave_session()
```

  `test_the_job_switch_fits` keeps its loop over UI sizes with four staff (`"needed"`, `"counter"`, `"prep"`,
  `"stocker"`) and eight zones, the longest name the rename allows, and asserts every job and zone button is whole
  (`size.x + 0.5 >= line_size.x`) and inside the tab (`button.get_global_rect()` within the staff tab's rect), in place
  of the one-row sum. In `test_business_panel.gd`'s `test_every_tab_fits_the_smallest_window`, four staff on 8-hour
  shifts (two more added, `"needed"` and `"stocker"`) and seven more zones; its Today row becomes
  `["Staff today", "$192"]`, and one card shows the MOVED line and another TAKEN, so both are checked for fit. A new
  test there, `test_the_staff_tab_follows_zone_changes`: Y open on Staff, a zone
  renamed, `panel.refresh_for({"do": "zone_name"})`, and the chip shows the new name.
- [ ] **Step 2: Run to see them fail.** `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_business_jobs.gd`.
  Expected: FAIL.
- [ ] **Step 3: Implement** the tab as in Interfaces. `main.gd`: `_pick_post` and the picking hint drop
  `_picking_post` for any job but Counter and Prep.
- [ ] **Step 4: Run the tests**, then `test_business_panel`, `test_phone_screens`, `test_pocket`, `test_stocker`.
  Expected: PASS.
- [ ] **Step 5: Commit.** `git commit -m "Staff: Y's Staff tab has Works in and Whatever's needed"`.

---

### Task 5: The owner's playtest case under Works in

The owner found that Y → Staff → Show me where for a counter hand, then clicking a bell, did nothing. 1a fixed it
(`Hands.build_at_pointer` compared window pixels with tiles). Works in now changes with the post, so check it again.

**Files:**
- Modify tests: `game/tests/test_business_panel.gd`
- Modify only if the check fails: `game/view/main.gd` (`_pick_post`), `game/sim/staff.gd` (`set_up`)
- A scratch driver script and screenshots in the scratchpad (not committed)

**Interfaces:**
- Consumes: Task 1's `set_up` rule (a post in another zone moves Works in), Task 4's tab.

- [ ] **Step 1: Write the failing test** in `tests/test_business_panel.gd`, after
  `test_show_me_where_then_a_click_on_a_counter_or_bell`, using the same set-up (`open_main`, `put_build`,
  `put_rider`, `where_buttons`, the click through `main._hear_mouse`):

```gdscript
# Mick on the counter, working in an empty zone: picking the bell on its own moves Works in to the bell's zone. Al on
# Whatever's needed has no Show me where, and a click picks nothing for Al.
func test_show_me_where_under_works_in(t):
	await open_main()
	var at := Vector2i(main.folks.spot)
	var alone := Plot.anywhere("bell", Vector2(at + Vector2i(-1, 1)) + Vector2(0.5, 0.5), 0).merged({"left": 0, "by": SAM})
	var bell: int = land.state.next_id
	land.change({"do": "build", "id": bell, "build": alone})
	t.ok(Zones.zone_of(land.state, bell) != 0, "the lone bell has a zone of its own, or this proves nothing")
	var stall: int = land.state.next_zone
	land.request(SAM, "zone", {"do": "make"})
	land.state.staff = {"Mick": {"look": 901, "job": "counter", "post": 0, "works_in": stall, "start": 9, "end": 17, "worked": 0.0},
		"Al": {"look": 902, "job": "needed", "post": 0, "start": 9, "end": 17, "worked": 0.0}}
	for change in land.take_changes():
		Session.changed.emit(change)
	await frames()
	main.open_business(BusinessPanel.STAFF)
	await frames()
	var wheres := where_buttons(main.panel).filter(func(b): return b.visible)
	t.eq(wheres.size(), 1, "Mick's only")
	wheres[0].pressed.emit()
	main._pointer = main.screen.on_screen((main._builds._drawn[bell].shape.global_transform * main._builds._drawn[bell].shape.get_aabb()).get_center())
	main.hands.step(0.016, main._pointer, true)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	main._hear_mouse(click)
	t.eq([land.state.staff.Mick.post, land.state.staff.Mick.works_in], [bell, Zones.zone_of(land.state, bell)], "picked, and Works in followed")
	click.pressed = false
	main._hear_mouse(click)
	main._picking_post = "Al"
	click.pressed = true
	main._hear_mouse(click)
	t.eq([land.state.staff.Al.post, main._picking_post], [0, ""], "nothing to pick for Al")
	await close_main()
```

- [ ] **Step 2: Run it.** `timeout 300 godot_console --headless --path . -s tests/run.gd -- tests/test_business_panel.gd`.
  Expected: PASS if Tasks 1 and 4 hold; a FAIL is a bug to fix in `_pick_post` or `set_up`, with this test proving it.
- [ ] **Step 3: See it in a game window** on the side monitor (`--position 4640,90`, 1090x617, the worktree's
  `override.cfg`, `Session.folder = "user://staff_tests/"`). A scratch driver script builds a counter with a bell on it,
  a bell on its own in a second zone, and Mick on Counter working in the first zone; then with real input events
  (`Input.parse_input_event`, mouse only, never keyboard focus) presses Y, the Staff tab, Mick's Show me where, then
  the lone bell. Screenshot Y before, the picking hint, and Y after. Expected: Mick's post is the bell, the second zone's
  Works in chip is lit, and the words are pixel text. Repeat for the bell on the counter (post is the counter).
- [ ] **Step 4: Close the game by its process id** and check no Godot is left running.
- [ ] **Step 5: Commit.** `git commit -m "Staff: Show me where re-checked under Works in"` (the test, and any fix).

---

### Task 6: Seen in the game, the changelog, and the whole suite

**Files:**
- Modify: `game/CHANGELOG.md`, `docs/superpowers/specs/2026-12-19-business-management-design.md` (a "Calls made for the
  owner while building step 1b" section, after 1a's)
- A scratch driver script and screenshots in the scratchpad (not committed)

- [ ] **Step 1: Add to `game/CHANGELOG.md` under `## Next version`**, in its voice:

```markdown
- Up to four staff now. Each works in one zone, or Anywhere, set in Business (Y) on the Staff tab.
- A new job, Whatever's needed, which new hires start on: serving anyone waiting at a counter or bell nobody's serving,
  restocking when it's quiet, and making food when there's nothing to carry.
- One staff member per counter or bell. The rest carry on with their own work, and anyone of us behind it comes first.
- A Stocker set to a zone only stocks and tidies that zone. Staff from before this work Anywhere, in the jobs they had.
```

- [ ] **Step 2: Add the calls** from "Changes from the spec" below to the spec, as 1a's were, each with its undo.
- [ ] **Step 3: Run the game** on the side monitor (`--position 4640,90`, no focus, `Session.folder =
  "user://staff_tests/"`), at 1090x617 and 1600x900, with a driver script that builds two zones (a Cafe with a counter,
  fridge, prep table and crate of produce; a Stall with an honesty box, a crate and a wood stockpile), a road sign and a
  Help Wanted sign, and four staff: two on Whatever's needed (Anywhere, and the Cafe), one Counter hand at the Cafe
  counter, and a Stocker working in the Stall. Let drivers come for a game day. Screenshot:
  - Y's Staff tab with all four: Works in chips, the four jobs, the note, nothing cut off;
  - a queue at the counter with one hand behind it and the other Whatever's-needed hand carrying stock or at the table;
  - the Stocker only ever in the Stall or the back store;
  - the Help Wanted sign with nobody asking at four staff.
  Look at every shot: the spec's words, pixel letters throughout, nothing overflows.
- [ ] **Step 4: Close the game by its process id** and check no Godot is left running.
- [ ] **Step 5: Run the full suite in the background**, in the batches from Global Constraints. Expected: all pass
  apart from the known timing checks (rerun those on their own).
- [ ] **Step 6: Commit.** `git commit -m "Staff: the changelog and the calls made for step 1b"`. Note what was seen,
  shot by shot, for the report to the owner.

---

## Changes from the spec (for the owner)

Gaps this plan fills, or small departures. Reviewers advise; the owner decides.

1. **"Anywhere means any zone, nearest first"** is read as nearest till and nearest prep table. Restocking keeps the
   trip planner's order (the zone missing the most first), so a far shop that's sold out isn't starved, and an old
   save's Stocker works exactly as before.
2. **Works in and a Counter or Prep hand's post never disagree.** Picking a post in another zone moves Works in there;
   picking a zone that doesn't hold the post clears the post (Show me where comes back). Anywhere keeps the post, and
   the tab lights the post's zone while there is a post. When picking a post moves Works in, the card says so in a
   short line.
3. **Two Counter hands posted at one till:** the one hired first serves it; the other helps carry and never serves it,
   and that hand's card says who already works it.
4. **Called back mid-lot:** a Whatever's-needed hand finishes a lot at the prep table first (the spec's "free to come"
   excludes them meanwhile); a trip is cut short at once, dropping what they carry on the way, as helpers do. A cheaper
   option the owner may prefer: stop the lot at once, as a trip is. Nothing is lost but the time spent on it, since
   the ingredients are only taken when a lot is finished (`Kitchen._finish`).
5. **Whatever's needed restocks in Stocker-sized trips** for their zone, and never tidies.
6. **One of us behind a till a Whatever's-needed hand is working:** the hand hands over a plate already in hand, then
   steps aside out of our way and goes to other work, rather than waiting beside it as a Counter hand does.
7. **A dish ticket no fridge can fill:** the Whatever's-needed hand stays at the till as a Counter hand does and the bell
   rings; they don't go and make it (step 2's Orders list covers that). The driver's patience ring still drains, so
   the queue moves on.
8. **`could_serve` no longer counts a knocked-out player** or one with no spot yet (parked from 1a's final review).
9. **New words:** "There's four working here already.", "four at most", the Staff tab's "Job" heading and its note.
   The Help Wanted interview keeps its words.
10. **Old saves:** no conversion runs; a missing `works_in` reads as Anywhere, and staff keep their jobs and posts
    (Counter hands stay Counter, not Whatever's needed).

## For the owner to decide later (not built in 1b)

Raised by the reviewers; each is a call for the owner, not for this plan.

1. **A speed handicap for hired hands** compared with us (slower walking or serving), so a full crew doesn't beat a
   group of friends at their own shop.
2. **Who may let a hand go:** today anyone can. In a group, should it be only the one who hired them, or the host?
3. **A "paid for itself?" line** on the Staff card: what they cost today beside the sales they served.
4. **Stopping a lot at once when called to a till** (the cheaper option under ruling 4) instead of finishing it first.
   It costs only the time spent on the lot: ingredients are taken when a lot finishes, so none are lost.
