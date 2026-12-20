# Tallowwood, the town, step 1: Wal's Cabs, the main street, Lorna's and Bert's. Implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Anyone at the stop rings Wal's Cabs on the phone. Friends hop in, ride ten seconds together and step out on
Tallowwood's main street. In Lorna's Signs & Neon and Bert's Old Wares they find things you can't order: neon, painted
boards and one-off road-heritage finds. Small things come home in your bag; big things come on tomorrow's free town
pallet. The stop keeps running while you're away, everyone is home by about 5:15 pm, and friends at the stop see who went
and what came back.

**Architecture:**
- **One world, two places.** Each person gets `where`: `"stop"`, `"riding"` or `"town"`.
  - Everyone connected stays `here`, so the clock never stops (`Homestead.tick` returns early when nobody is here,
    homestead.gd:2419).
  - `people_here()` changes meaning to "here and at the stop". The other checks at the stop, Business Management's
    included, read `person.here` plus a distance, which a far-off town or riding spot always fails, so they leave out
    friends in town too.
  - A new `connected()` (everyone here, wherever they are) drives only the clock, sleep and fast-forward.
- **Far off in the host's eyes.** The host keeps town players at `Town.OFFSET` (1,000 cells along) plus their place in
  the town, and riders at `Town.RIDING_SPOT`. Every reach, serving, pallet and blocking check is then simply too far, and
  the host refuses stop actions from anyone who isn't there.
- **One renderer, two worlds.**
  - A PC whose player is in town shows the town through the same `Houses` and `Builds` Main already has, fed
    `Town.layout()`, drawn at local cells 0..`Town.SIZE` inside `Plot.SIZE`. So the indoor, roof and lights globals
    (houses.gd:103-140) have one owner at a time.
  - While you're in town, changes to the stop still update `Session.state`, but Main doesn't redraw the stop. Coming home
    redraws it with `_draw_stop()`, the same drawing joining uses.
  - `Folks` is the one boundary: it adds or takes away `Town.OFFSET` between what's drawn and what's sent.
- **The town is fixed data** (`Town.layout()`) in the stop's own format (`floors`, `walls`, `roofs`, `builds`), never in
  the shared state. Only the town's lasting facts are in state: `state.town` (Bert's shelves, who found what, today's
  trips).
- **The cab** is game-time data in `state.taxi`. Every PC draws it from that state, at the stop and at the rank. It's never
  a `Traffic` vehicle, so it can't take anyone's spot, block a car or need traffic's per-kind tables.
- **Town things are ordinary items** with build kinds that carry `"item"` (as the radio and bell do, things.gd:171, 216),
  so they're set down at the stop from the hotbar and only that way. They have no price and aren't in `Things.GOODS`, so
  they can never be sold.

**Tech Stack:** Godot 4.8, GDScript, gl_compatibility. Tests run headless with `tests/run.gd`.

**Spec:** `docs/superpowers/specs/2026-12-16-town-design.md` (approved 16 December 2026). Read its section "Settled on
19 December 2026": the owner's calls, and the parts that Business Management changes, win over older lines. This plan is
the spec's step 1, "first the taxi, a bare street, the sign writer and the second-hand shop, using today's people". Steps 2
and 3 are outlined at the end.

**Depends on:**
- **Business Management step 1a** (tills, the Y screen, the Business app gone) and **car parks step 3** are merged into
  local main (9e46469). Step 1b (`Staff.MOST` = 4, staff zones) is wanted but doesn't block.
- Line numbers were re-checked against the code on 20 December 2026 (`.superpowers/sdd/.../recheck.md`). Deeper cooking
  isn't merged yet: re-check kitchen.gd and plate lines if it merges first.

**Where to work:**
- A fresh worktree from `main`, made when building starts. Never push.
- Paths below are relative to the worktree's `game/` folder.
- Before the first run, write a git-excluded `game/override.cfg` with:
  - `[application] config/custom_user_dir_name="Godot/app_userdata/Plan Ahead town"`
  - `[debug] file_logging/enable_file_logging=false`
  - `[display] window/size/no_focus=true`
- Tests run from `game/`, always under `timeout`:
  `timeout 900 godot_console --headless --path . -s tests/run.gd -- res://tests/<file>.gd`.
  - After adding a `class_name`, first run `timeout 300 godot_console --headless --path . --import`.
  - **Owner's rule (20 Dec 2026):** while building and fixing, run only the test files a change touches. The whole suite
    (`timeout 3000 godot_console --headless --path . -s tests/run.gd -- res://tests 2700`) runs once at the end of the step,
    before merging, after asking the owner.
- Game windows go on the side monitor: `--position 4640,90`. Try-out scripts go in the scratchpad, never in git.
- Commit the `.gd.uid` file Godot makes beside each new script.
- Reference photos never go in git.

## Global Constraints

- **The host decides everything.**
  - Requests go through `Session.ask` → `Homestead.request`.
  - State changes go through `change()` and the static `Homestead.apply`.
  - New news-only changes (`taxi`, `town_bought`) are change kinds `apply` ignores, as `delivered` is.
  - New applied changes: `{"do": "taxi_cab", "cab", "taxi"}` (Task 6) and `{"do": "town", "town": Dictionary}`, applied as
    `state.town = town` (Tasks 8 and 9). Money goes through the existing `"money"` change.
- **Three places, one word each:** `Town.STOP := "stop"`, `Town.RIDING := "riding"`, `Town.IN_TOWN := "town"`. A person
  with no `where` is at the stop.
- **One clock.** Every cab time (`at`, `until`, holds) is in `Pages.now()` units (day × 24 + hour). Hours of the day
  (`RINGS_FROM`, `LEAVES_BY`, `LAST_HOME`, …) are turned into that with `Taxi.today_at(state, hour)`.
- **Numbers (owner's or spec's unless marked):**
  - **Fare:** `Taxi.FARE := 10`, a cab each way however many are in it.
    - Paid as the cab leaves, both ways, as `mini(FARE, state.money)`: money never goes below 0, and nobody is stranded.
  - **When it runs:**
    - Ringing for town from `Taxi.RINGS_FROM := 8.5` until `Taxi.RINGS_UNTIL := 16.0`.
    - The last cab home, `Taxi.LAST_HOME := 17.0`, takes everyone still in town.
    - `Taxi.LAST_WARNING := 16.75`: town players hear "Wal's last cab goes at five." (*my call*).
  - **Times, in game hours.** A game minute is a real second (`Day.SECONDS_AN_HOUR` 60), so they read as real seconds too:
    - `Taxi.COMES := 5.0 / 60.0`
    - `Taxi.WAITS := 30.0 / 60.0`
    - `Taxi.HOLDS := 25.0 / 60.0` for each "Coming!" (*my call*: walking from the far end of the land to the cab takes
      about 25 s)
    - `Taxi.HOLDS_AT_MOST := 90.0 / 60.0` after it pulls up (*my call*)
    - `Taxi.WARNS := 10.0 / 60.0`
    - `Taxi.RIDE := 10.0 / 60.0`
    - `Taxi.LEAVES_BY := 16.25`: the latest a cab leaves for town, so nobody arrives after 4:25 pm (*my call*)
    - `Taxi.DROPS_OFF := 3.0 / 60.0`: how long the cab home stays drawn at the stand after dropping people off (*my call*)
    - `Taxi.AFTER_EMPTY := 15.0 / 60.0`: after a cab leaves empty, nobody can ring for this long (*my call*)
  - **Where the cab waits at the stop:** `Taxi.STAND := Vector2(-6.5, -0.45)`, on the verge just past the land's west
    end, facing −x. Its box, `Taxi.BOX`, is 3 long and 1.22 wide (the drawn car's width): x −8 to −5.
    - Traffic on our side drives towards x 0 (traffic.gd:1180), so cars turn in at the east end, never here.
    - It's off the layby (y −1.75), so cars and semis leaving spots 4 to 7 pass beside it, not through it.
    - Players can't walk past x 0 (`Plot.can_wander_to`, plot.gd:43; walking stops at x 0.28, walking.gd:117), so
      reach isn't a distance. `static func Taxi.at_the_stand(spot: Vector2) -> bool`: `-1.0 <= spot.x and spot.x <= 1.0
      and -2.0 <= spot.y and spot.y <= 1.5`. Both `hop_in` at the stop and Hands' "[F] Hop in" use it.
    - Hands shows "[F] Hop in", and F hops in, only when my `where` is `STOP`, the out cab is waiting, I'm
      `at_the_stand`, and I'm facing west (within 60° of −x). Then the cab comes before `usable()` in F's order
      (main.gd:1850-1870) and in the hint (main.gd:1452-1500); facing anywhere else, F works as it does now.
    - A semi leaving spot 4 clears the box by about 0.5 of a tile here (0.07 at x −4.5, 0.27 at −5.5).
    - `WildLand.grow_around` (view/wild_land.gd) grows nothing on the cab's cells.
    - (*my call*, replacing the spec's "verge at the end of your land" at the east end.)
  - **Shops:** open from `Town.OPENS := 9.0` to `Town.SHUTS := 17.0`.
  - **Bert's shelves:**
    - `TownStock.SHOWS := 6` on show at a time.
    - `TownStock.CHANGES_EVERY := 3` days, `TownStock.CHANGES := 2` swapped each time (spec: "a couple change every few
      days").
  - **The town pallet:**
    - It comes the next morning at `TownStock.PALLET_HOUR := 8.0`, free.
    - It's one order per day, up to `Pages.STACKS` (8).
    - It never counts towards `Pages.MOST_ORDERS`, and it only ever carries town items.
  - **Drivers noticing finds:** `Traffic.NOTICES_FIND := 0.35`, the chance a driver getting up remarks on a find near
    their seat when they would otherwise have given a hint or said nothing (*my call*).
  - **Prices** are in Task 2's table, *my calls*, checked by the balance reviewer.
- **The frame.**
  - `Town.SIZE := Vector2i(64, 40)` local cells.
  - The host's town is `Town.OFFSET := Vector2(1000.0, 0.0)` plus local.
  - Riders are kept at `Town.RIDING_SPOT := Vector2(-500.0, 0.0)`.
- **Town things count the same, after what friends made, and only once** (spec, "What town things do"):
  - A town build may carry `"counts_as"`: `"string_lights"`, `"lantern"` or `"planter"`, or nothing. Seats from town
    (the bus bench, the tractor-seat stool) have `"seats"` and no `counts_as`.
  - Near any seat, at most one town build counts: whichever is worth most at that hour, and only if no made build of the
    same kind is within reach of that seat.
  - A town build gives no praise to anyone, ever.
  - Nothing in town adds a kind to `Rest.WORTH`, draws a driver, changes patience or pay, or can be sold or promoted.
  - Town builds are made only by setting down the item. `_place` and the carpentry `want` refuse town kinds.
- **No real brands, places used respectfully.**
  - No peak names, and no mountains on the ride card or the town's skyline. The mile post says BRISBANE.
  - Town and shop names exactly: "Tallowwood", "Wal's Cabs", "Lorna's Signs & Neon", "Bert's Old Wares".
- **Words.**
  - Every word in the game is pixel text, in Australian English.
  - Nothing overflows at 1090×617 with ten players named with `Looks.NAME_LETTERS` (16) letters each.
  - `TownWords.names()` lists up to three names, then "and N others".
  - The exact copy is in each task.
- **Saves.**
  - `SAVE_FORMAT` stays 4. New fields are filled in by `Homestead._init`, and old saves load with a fresh town.
  - Nobody is ever saved in town or riding.
  - `state.taxi` is emptied on load and at the end of the day. `state.town.trips` is emptied at the end of the day.
  - `state.town` otherwise lasts.
- **Names.** Anything new holding a player's name goes into `People.rename`: `state.town.found[*].by`,
  `state.town.trips` keys, `state.taxi.*.by`, `riders` and `holds` keys, town orders' `buyers`, and town pallets'
  `from_town`. `test_rename`'s sweep must pass.
- **A stop nobody leaves plays exactly as before.** Existing tests pass. The only expected edits to existing tests: the
  phone's app list gains Taxi, `Storing.TAGS` gains "Town", and any test listing every build kind skips `"in": "Town"`.

## Review Focus

1. **A place message that arrives after the place changed, either way.**
   - A friend's client sends one more stop position after the host has put them in the cab, or one more town position
     after the cab home has landed them at the stop.
   - The host drops it, rather than clamping it, so nobody flashes at the land's edge or lands on the wrong tile.
   - Pinned in Task 3: `test_stale_place_is_dropped` and `test_stale_town_place_after_home_is_dropped`.
2. **The day ends, the host saves or quits, or a friend drops out, with people in town or riding.**
   - Everyone is back at the stop, the cab is gone, nobody is charged twice, and nobody offline is carried to town.
   - What they carried follows the usual rule for someone away.
   - Pinned in Task 3 (`test_saved_in_town_loads_at_stop`, `test_leaving_in_town`) and Task 6
     (`test_end_of_day_brings_everyone_home`, `test_dropping_out_in_the_cab`).
3. **Money runs short.**
   - Ringing needs the fare. Either fare takes what's there, down to nothing, never below.
   - Pinned in Task 6: `test_fares_never_go_below_zero`.
4. **Two friends buy the same one-off find in the same tick.**
   - The first gets it. The second hears "Someone's just bought that." and isn't charged.
   - Pinned in Task 8: `test_one_find_two_buyers`.
5. **Joining midway while friends are in town, or while the cab waits.**
   - The joiner arrives at the stop.
   - They see the waiting cab and its strip, and the note "Sam and Jo are in town. Ring Wal's Cabs on your phone to join
     them." (after 4 pm: "Sam and Jo are in town, back by five.").
   - Pinned in Task 12: `test_join_while_friends_in_town`.

---

### Task 1: The town's layout and frame

**Files:**
- Create: `rules/town.gd` (`class_name Town`, constants and static functions only).
- Test: `tests/test_town_layout.gd`.

**Interfaces:**
- Produces:
  - Constants: `Town.STOP`, `RIDING`, `IN_TOWN`, `SIZE`, `OFFSET`, `RIDING_SPOT`, `OPENS`, `SHUTS`, `NAME := "Tallowwood"`.
  - `Town.RANK := Vector2(12.0, 19.0)`: the cab at the town rank, facing along +x.
  - `Town.ARRIVES: Array[Vector2]`: ten local spots on the north footpath beside the rank, one per player, as
    `Plot.START_SPOTS`.
  - `Town.SHOPS := {"lornas": {name, short, rect: Rect2i, keeper: String, hellos: Array[String]}, "berts": {...}}`.
  - `static func layout() -> Dictionary`, cached: `{floors, walls, roofs, builds, wild: {}, soil: {}, plans: {},
    wanted: {}, strings: {}}`. Builds are keyed from 1,000,000, their own numbering, never the stop's. Display builds carry
    `{"shop": key, "shows": item}` (Lorna's) or `{"shop": "berts", "slot": int}` (Bert's).
  - `static func blocked() -> Obstacles`, cached: `Plot.blocked(layout())`.
  - `static func to_sim(local: Vector2) -> Vector2` and `static func to_local(sim: Vector2) -> Vector2`.
  - `static func is_town_spot(sim: Vector2) -> bool`: within `Rect2(OFFSET, SIZE)`.
  - `static func can_walk(local: Vector2) -> bool`: inside `SIZE` (the town's `Plot.can_wander_to`).
  - `static func displays(shop: String) -> Array[int]`: ids of the display builds in that shop, in slot order for Bert's.
  - `static func shop_at(local: Vector2) -> String`: the shop whose rect holds that spot, or "".
  - `static func is_open(hour: float) -> bool`: `OPENS <= hour and hour < SHUTS`.
  - `static func street() -> Dictionary`: what `TownGround` draws, which isn't in `layout()`: `{"bitumen": Rect2i,
    "footpaths": [Rect2i], "verandahs": [Rect2i], "facades": [{rect, words}], "sign": Vector2, "gums": [Vector2]}`.

The look, within these rules:
- **The street:** one main street running along x. `street()` holds it, and Task 4's `TownGround` draws it, so the stop's
  pieces never change.
  - Bitumen on rows y 18..23, with a kerb.
  - Concrete footpaths on y 16..17 (north) and y 24..25 (south).
- **Shopfronts on the north side** (spec: verandahs on timber posts, painted signs, big front windows, corrugated iron):
  - Their front walls run along y 16 with glass windows and a door: ordinary stop wall pieces in `layout()`.
  - Their roofs are ordinary roofs in `layout()`.
  - Each verandah, over y 16..17, is a `street()` rect that `TownGround` draws as posts and an iron roof of its own,
    lower than and apart from the shop's roof.
- **The two shops:**
  - **Lorna's:** `Rect2i(18, 8, 8, 8)`, keeper "Lorna", hellos "Have a look around, love.", "Mind the cords, they're
    live.", "Everything's lit up for you to see.".
  - **Bert's:** `Rect2i(28, 7, 10, 9)`, keeper "Bert", hellos "G'day. Everything's got a story.", "Have a squiz. No
    rush.", "Some of this lot's older than me.".
- **Other shopfronts are closed facades**, with no door that opens: a bank, a newsagency and a haberdasher at
  `Rect2i(4, 8, 12, 8)`, `Rect2i(40, 8, 8, 8)` and `Rect2i(50, 8, 10, 8)`.
  - Their painted words are BANK, NEWSAGENCY and HABERDASHERY, as pixel textures. No real brands.
  - The newsagency's window has a lit neon kookaburra (spec: "a neon sign in the window of a shopfront you can't go
    into").
  - Step 2 opens three of them as Ray's, Col's and Dot's, so keep their rects.
- **The south side:** the footpath, two benches (the stop's `"bench"` kind) and four gums (the stop's tree look). No
  buildings.
- **"TALLOWWOOD":** a town sign at local (2, 21), at the street's west end, where the cab comes in.
- **Bert's displays:** six display builds (new kinds `"town_table"` 2×1 and `"town_shelf"` 2×1 against a wall), slots
  0..5.
- **Lorna's displays:** one display per Lorna item, eight in all.
- **The counters:** each shop has a counter build (the stop's `"counter"` kind) with the keeper's spot behind it.

- [ ] **Step 1: Write the failing tests**

```gdscript
func test_town_fits_the_drawn_frame(t):
	var layout := Town.layout()
	t.ok(Rect2i(Vector2i.ZERO, Plot.SIZE).encloses(Rect2i(Vector2i.ZERO, Town.SIZE)), "the town fits the shader maps")
	for cell in layout.floors:
		t.ok(Rect2i(Vector2i.ZERO, Town.SIZE).has_point(cell), "floor %s inside" % cell)

func test_every_display_and_counter_can_be_walked_to(t):
	# From every arrival spot, Route.find(spot, goals, Town.blocked()) reaches within Homestead.REACH of the front of every
	# display and both counters.
	...

func test_frames_go_both_ways(t):
	var at := Vector2(20.5, 17.0)
	t.eq(Town.to_local(Town.to_sim(at)), at)
	t.ok(Town.is_town_spot(Town.to_sim(at)))
	t.ok(not Town.is_town_spot(Plot.START))
	t.ok(not Town.is_town_spot(Town.RIDING_SPOT))

func test_town_is_far_from_the_stop(t):
	# Farther than anything reaches: Homestead.PEOPLE_REACH, BUILD_REACH, USES_INDOORS_WITHIN, RadioDial's 40.
	t.ok(Town.OFFSET.x - Plot.SIZE.x - Plot.WANDERS > 100.0)

func test_bert_has_six_slots_and_lorna_a_display_each(t):
	t.eq(Town.displays("berts").size(), TownStock.SHOWS)
	t.eq(Town.displays("lornas").size(), TownStock.LORNAS.size())

func test_shops_and_hours(t):
	t.eq(Town.shop_at(Vector2(22.0, 12.0)), "lornas")
	t.eq(Town.shop_at(Vector2(22.0, 20.0)), "")
	t.ok(not Town.is_open(8.99)); t.ok(Town.is_open(9.0)); t.ok(not Town.is_open(17.0))
```

(`test_bert_has_six_slots...` uses `TownStock` from Task 2. Write it here, and it passes once Task 2 is in.)

- [ ] **Step 2:** Run `--import`, then `test_town_layout.gd`. Expect FAIL: `Town` not found.
- [ ] **Step 3: Implement `rules/town.gd`.**
  - Build `layout()` with loops over the rects above.
  - Walls are edge pieces (`Edges.between`); floors are `{what, drew: "", built: ""}` of the stop's floor kinds.
  - Use `Pieces.goes_at` rules, but not `Plot.is_land`, because the town is never land.
  - `"town_table"` and `"town_shelf"` are added to `Things.BUILDS` in Task 2 with the rest of the town kinds. Lorna's
    displays use the same two kinds.
- [ ] **Step 4:** Run `test_town_layout.gd` and the whole suite. Expect PASS, apart from the Bert/Lorna test until Task 2.
- [ ] **Step 5: Commit** "Town: Tallowwood's main street as fixed data, in its own frame".

---

### Task 2: What Lorna and Bert sell, and what it counts for

**Files:**
- Create: `rules/town_stock.gd` (`class_name TownStock`).
- Modify: `rules/things.gd` (items and builds), `rules/rest.gd` (the town rule), `rules/storing.gd` (`TAGS` gains
  "Town" at the end), `sim/homestead.gd` (`_place` and `_set_down`), `sim/carpentry.gd` (`want`).
- Test: `tests/test_town_stock.gd`.

**Interfaces:**
- Produces:
  - `TownStock.LORNAS: Array[String]`: Lorna's items, in display order.
  - `TownStock.FINDS: Array[String]`: the 12 one-offs, pool order.
  - `TownStock.ORDINARY: Array[String]`: the 3 repeatable pieces.
  - `TownStock.ABOUT := {item: {price: int, line: String, big: bool}}`. `line` is the one line about where it came from
    (finds and ordinary only).
  - `static func is_town(item: String) -> bool`, `is_big`, `is_find`, `shop_of`, `price`.
  - `static func the(item: String) -> String`: "the old bowser" (the name with its first letter lowered, then "the ").
  - `static func a(item: String) -> String`: "an old bowser", "a neon star".
  - Every town item is in `Things.ITEMS` with `"stack": 1` and `"tags": ["Town"]`.
  - Each has a build kind of the same id in `Things.BUILDS` with every field a stop build has, plus `"item": id`,
    `"in": "Town"`, an optional `"counts_as"`, and `"seats"` or a light where the table says. Build mode's menus never list
    `"Town"`.
  - Town items join `Things.STORABLE` (they can be kept), never `Things.GOODS`.
  - `static func Rest.town_counts(in_state: Dictionary, seat: Vector2, hour: float) -> Dictionary`: the one town build
    that counts near that seat as `{kind, worth}`, or `{}`.

| Item id | Name | Shop | Price | Big | Counts as | Line |
|---|---|---|---|---|---|---|
| `neon_open` | Neon OPEN sign | Lorna's | 60 | no | string_lights | |
| `neon_leaf` | Neon gum leaf | Lorna's | 45 | no | string_lights | |
| `neon_kookaburra` | Neon kookaburra | Lorna's | 45 | no | string_lights | |
| `neon_star` | Neon star | Lorna's | 45 | no | string_lights | |
| `neon_arrow` | Neon road arrow | Lorna's | 45 | no | string_lights | |
| `board_welcome` | WELCOME board | Lorna's | 35 | yes | – | |
| `board_drive_safe` | DRIVE SAFE board | Lorna's | 35 | yes | – | |
| `board_roos` | MIND THE ROOS board | Lorna's | 35 | yes | – | |
| `find_bowser` | Old bowser | Bert's | 150 | yes | – | Off a servo that shut in '78. |
| `find_enamel_sign` | Enamel SERVICE sign | Bert's | 90 | yes | – | Hung over a garage workshop on the old road. |
| `find_mile_post` | Old mile post | Bert's | 60 | yes | – | BRISBANE 38. Dug up when the road went metric. |
| `find_bus_bench` | Bus-stop bench | Bert's | 70 | yes | – (seats 2) | Sat outside the general store till the bus stopped coming. |
| `find_drum_planter` | Oil-drum planter | Bert's | 50 | yes | planter | Painted by the kids at the old school in '83. |
| `find_kero_lamp` | Kerosene lamp | Bert's | 45 | no | lantern | Lit a farmhouse kitchen before the power came through. |
| `find_rail_lamp` | Railway lamp | Bert's | 55 | no | lantern | Swung on the platform when the line still ran to the coast. |
| `find_tractor_seat` | Tractor-seat stool | Bert's | 40 | no | – (seats 1) | A dairy farmer's milking stool, made from his old tractor. |
| `find_cream_can` | Cream can | Bert's | 35 | no | – | Left at the farm gate for the cream truck every morning. |
| `find_road_map` | Framed road map | Bert's | 40 | no | – | The old highway before the motorway, from a servo window. |
| `find_servo_clock` | Servo clock | Bert's | 50 | no | – | Kept time over a counter for forty years. Still a bit slow. |
| `find_cooler` | Old tin cooler | Bert's | 35 | no | – | Went to every cricket match in the district. |
| `old_milk_crate` | Milk crate | Bert's | 10 | no | – | There's always one more milk crate. |
| `old_enamel_jug` | Enamel jug | Bert's | 15 | no | – | Chipped, but it pours. |
| `old_kero_tin` | Kero tin | Bert's | 10 | no | – | Empty. Bert checked. |

- `neon_open` lights, and counts, only while the place is open (`state.is_closed` false). The other neon and both lamps
  light, and count, at night, as the lantern does.
- Small things go on tables and window ledges the way the radio does (add their kinds to `Tops.RIDERS`, tops.gd:20, and give their builds a `"foot"`, as `wireless` has, things.gd:220). There's no
  hanging on walls.

The rule in `Rest` (where `around()` gathers what's near a seat):
1. Town builds are taken out of what `around()` returns.
2. `town_counts` picks, from town builds within `Rest.WITHIN` with a `counts_as` that's lit (or needs no light), the one
   worth most at `hour` (`Rest.WORTH[counts_as]` for that time of day), leaving out any kind a made build near the seat
   already has. Ties go to the nearer.
3. That one is added back as its `counts_as`, keeping its build id, with no `by`. `_get_up` uses the same entry.
4. `Rest.remark` and praise skip any build whose id is a town build's (`"in": "Town"`).
5. Where it stands doesn't matter: on a ledge or table, indoors or out, it counts as any build there would.
6. "Lit" means: `neon_open` while the place is open; other neon and the lamps at night only. Unlit, a town thing counts
   for nothing.

- [ ] **Step 1: Write the failing tests**

```gdscript
func test_town_things_can_never_be_sold(t):
	for item in TownStock.LORNAS + TownStock.FINDS + TownStock.ORDINARY:
		t.ok(not item in Things.GOODS, item)
		t.ok(not Things.ITEMS[item].has("price") and not Things.ITEMS[item].has("on_sign"), item)
		t.eq(Things.ITEMS[item].tags, ["Town"])
		t.ok(item in Things.STORABLE, item)
		t.eq(Things.BUILDS[item].item, item)

func test_twelve_finds_and_three_ordinary(t):
	t.eq(TownStock.FINDS.size(), 12)
	t.eq(TownStock.ORDINARY.size(), 3)
	for item in TownStock.FINDS + TownStock.ORDINARY:
		t.ok(TownStock.ABOUT[item].line != "", item)
	t.eq(TownStock.a("find_bowser"), "an old bowser")
	t.eq(TownStock.the("neon_star"), "the neon star")

func test_a_town_thing_counts_as_what_it_looks_like(t):
	# A bench and a neon star beside it, at night: the star counts as string_lights.
	...
	t.eq(Rest.town_counts(state, seat, 21.0).kind, "string_lights")

func test_only_the_best_town_thing_counts(t):
	# A bench at night with a kero lamp and a neon star within reach: only one counts, the one worth more at night.
	# Its score equals the score with that one alone.
	...

func test_by_day_the_planter_beats_a_nearer_lamp(t):
	# Kero lamp nearer the seat than the drum planter, at noon: the planter counts.
	...

func test_a_friends_flowers_come_first(t):
	# JO's flower box, JO's string lights and a drum planter near one bench, at night (a good spot from JO's things alone):
	# the planter doesn't count, and the praise line names JO.
	...

func test_town_things_alone_never_make_a_good_spot(t):
	# On bare ground, every town build within reach of one town seat, day and night: below Rest.GOOD.
	...

func test_boards_and_bowser_count_for_nothing(t):
	# Only a bowser and a WELCOME board near a seat: town_counts is empty.
	...

func test_neon_open_counts_only_while_open(t):
	...

func test_town_things_cant_be_placed_or_planned(t):
	# SAM has plenty of money and every material first, so the only reason left to refuse is the town rule.
	t.eq(land.request(SAM, "place", {"what": "find_bowser", "cell": Vector2i(10, 10), "turn": 0}), Homestead.NONSENSE)
	t.eq(land.request(SAM, "want", {"what": "neon_star", "cell": Vector2i(10, 10), "turn": 0}), Homestead.NONSENSE)

func test_setting_one_down_gives_no_credit(t):
	# SAM sets a neon star down from the hotbar: the build has by "", and Rest.remark beside it never names SAM.
	...
```

- [ ] **Step 2:** Run. Expect FAIL.
- [ ] **Step 3: Implement.**
  - Add the items, builds, `TownStock` and the `Rest` rule.
  - Town builds are 1×1, apart from the bowser, the bus bench and the boards (2×1).
  - `_place` and carpentry's `want` return `NONSENSE` for `"in": "Town"`. `_set_down` sets `by: ""` for them.
  - Update `test_storing.gd` for the new tag, and any test listing build kinds to skip `"in": "Town"`.
- [ ] **Step 4:** Run `test_town_stock.gd`, `test_town_layout.gd`, `test_storing.gd`, `test_rest.gd`, `test_strings.gd` and the
  whole suite. Expect PASS.
- [ ] **Step 5: Business Management's tills.** In `Tills.can_list` (tills.gd:39), return false for
  `TownStock.is_town(thing)`. `till_sells` then answers `Tills.NOT_SOLD_THERE` ("That can't be sold there."). Test:
  `till_sells` with `neon_star` gives `Tills.NOT_SOLD_THERE`. The road sign promotes from tills' lists, so that covers it
  too.
- [ ] **Step 6: Commit** "Town: Lorna's neon and boards, Bert's finds, counted after what friends made, and only once".

---

### Task 3: Where everyone is

**Files:**
- Modify: `sim/homestead.gd`, `net/session.gd`, `net/messages.gd`, `view/folks.gd` (the `moves` it sends),
  `sim/traffic.gd` (listeners, the bell), `rules/people.gd`.
- Test: `tests/test_where.gd`; existing `tests/test_rename.gd` extended.

**Interfaces:**
- Consumes: `Town` (Task 1).
- Produces:
  - `static func Homestead.where_of(in_state: Dictionary, name: String) -> String`, with "" read as `Town.STOP`.
  - `func Homestead.people_here() -> Array`: **now** names here and at the stop.
  - `func Homestead.connected() -> Array`: names here, wherever they are.
  - `func Homestead.in_town() -> Array`: names here, in town or riding.
  - `func Homestead.send_to(name: String, where: String, spot: Vector2) -> void`:
    - Calls `_let_go` first, before `where` changes, when leaving the stop.
    - Sets `person.where`, `person.landed = spot` (sim coords), bumps `person.moves`, and sets `_spots[name] = spot`.
  - `func Homestead._let_go(name: String) -> void`: the part of `go_away` that frees what someone holds at the stop
    (`_put_back`, `heading`, `making.put_away`, `rescue.forget`, seat, bed, `out`, and a chat they're in, as
    `traffic.chat_over`), shared by both. It leaves `_spots` and `_till_edits` alone: Y works from town and the cab, and
    `till_news` reads `_till_edits`. Only `go_away` erases them. Plates never leave
    the stop, because `hop_in` refuses while holding them.
  - `Homestead.ANYWHERE: Array[String]`: actions allowed from town or a cab.
  - `Homestead.AWAY := "You're not at the stop."` and `Homestead.IN_THE_CAB := "You're in the cab."`

Rules:
- **`Homestead.people_here()` means the stop.** Its calls on 20 December 2026:
  - Keep it (the stop): `spots_here` (homestead.gd:716), the crowd's players (:2428), `more_hands` (:2629),
    `rescue._lands_by` (rescue.gd:80), and car parks' `_people_by_square` (traffic.gd:1751).
  - Change to `connected()`: the clock gate (:2419) and the night skip (:2440). `is_fast_forward` and `is_hurrying`
    already read `person.here`, so they need no change.
  - `end_day` (:2536, :2556) keeps it, because `end_day` now starts by sending everyone home (Task 6's
    `taxi.bring_everyone_home()`, called first).
  - `Session.people_here()` (session.gd:148, :543, around.gd:362/689/725, main.gd:1419/2235, overlay.gd:149) is a
    different function and keeps meaning everyone connected.
  - Re-check the lines when building, and list each decision in the task's report.
- **`spots_here()`, `more_hands()`, the crowd's players and `Traffic._people_by_square`** use `people_here()`.
  `_listeners`, the bell, `_remark_to_neighbours`, `could_serve` and both `_is_player_at`s (staff.gd, trips.gd) read
  `person.here` with a distance, which a far-off spot always fails, so leave them. Pin it with a `could_serve` check in
  `test_friends_in_town_dont_make_the_stop_busier`.
- **`ANYWHERE`:** `carry_move`, `carry_send`, `wear_pack`, `shift`, `light`, `order`, `cancel_order`, `zone`,
  `zone_paint`, `not_for_sale`, `put_in_zone`, `private`, `takes`, `paste_takes`, `keep`, `let_go`, `staff_set`,
  `drop_contact`, `ring`, `offer_work`, `parking`, `no_parking`, `chat_over`.
  - Phone and setup things only.
  - Business Management's Y requests: `till_sells`, `till_open`, `till_news`, `open_up` (`keep`, `let_go` and
    `staff_set` are listed above).
- **The gate in `_request`,** after the asleep check:
  - Someone in town may use `ANYWHERE` plus the town's own actions (Tasks 6 and 8). Anything else gets `AWAY`.
  - A rider may use `ANYWHERE` plus `taxi_go` and `taxi_hop_out`. Anything else gets `IN_THE_CAB`.
- **Place messages carry `moves`.**
  - `Messages.KINDS.place.fields` gains `"moves": TYPE_INT` (unlisted fields are ignored).
  - `Folks.moves: int` is set from my person's `moves` (default 0) whenever Folks enters a game (`folks.enter`, on every
    join, rejoin and load, since Main is never reloaded between games), and by `go_to_place`. `Session.move`'s `moves`
    argument is `moves := 0`, and folks.gd:424 passes Folks' value, so existing callers and tests don't change.
  - On the host, a dropped place also isn't written to `_places`, so the host never flashes back for a frame.
  - The client's place message includes `"moves"`: the value Folks last applied with `go_to_place`, never the value in
    state. On the host that matters: `send_to` changes state at once, but Folks applies it only at the next
    `_tell_changes` (session.gd:409-416), so a place sent in between carries the old count and is dropped.
  - In `_hear_player`, a place whose `moves` isn't the person's current `moves` is dropped: not stood, no
    `player_moved`.
  - A place that passes is checked against `where`: at the stop it's clamped as now; in town it's dropped unless
    `Town.is_town_spot`; riding, it's dropped.
  - The host's own `move()` follows the same rules.
  - On the host, when a `person` change bumps `moves`, Session sets `_places[name].position` to `landed`, so the next
    places broadcast is right at once.
- **Coming back:**
  - `_let_in` and `arrive` always set `where = STOP`.
  - A saved `_places` position that's in town or at `RIDING_SPOT` becomes that player's own `START_SPOTS` spot, in the
    order players are let in.
  - `go_away` sets `where = STOP` (they're away, and back at the stop next time, with no fare home).
- **On load:** `Homestead._init` sets every person's `where` to `STOP`, erases `landed`, sets `moves` to 0, and empties
  `state.taxi`.
- **Traffic messages** go only to players at the stop and to riders of the out cab while it waits at the stand.

- [ ] **Step 1: Write the failing tests** (`extends "res://tests/helper.gd"` style, two players SAM and JO)

```gdscript
func test_friends_in_town_dont_make_the_stop_busier(t):
	land.send_to(JO, Town.IN_TOWN, Town.to_sim(Town.ARRIVES[1]))
	t.near(land.more_hands(), 1.0, 0.001)
	t.eq(land.people_here(), [SAM])
	t.eq(land.connected().size(), 2)

func test_the_clock_runs_with_everyone_in_town(t):
	for name in [SAM, JO]: land.send_to(name, Town.IN_TOWN, Town.to_sim(Town.ARRIVES[0]))
	var hour: float = land.state.hour
	land.tick(60.0)
	t.near(land.state.hour, hour + 1.0, 0.01)

func test_town_refuses_stop_actions(t):
	land.change({"do": "money", "money": 100})
	land.send_to(JO, Town.IN_TOWN, Town.to_sim(Town.ARRIVES[1]))
	t.eq(land.request(JO, "swing", {"slot": 0, "cells": []}), Homestead.AWAY)
	t.eq(land.request(JO, "order", {"from": "seeds", "goods": {"radish_seeds": 1}, "way": "standard"}), "")

func test_riders_refuse_stop_actions(t):
	land.send_to(JO, Town.RIDING, Town.RIDING_SPOT)
	t.eq(land.request(JO, "store", {"id": crate, "slot": 0, "many": 1}), Homestead.IN_THE_CAB)

func test_getting_in_lets_go_of_the_stop(t):
	# JO sits on a bench, then is sent riding: JO's seat is empty and the bench is free for SAM.
	...

func test_stale_place_is_dropped(t):
	# Two sessions (playing_together.gd): JO's client sends a stop place with the old moves after the host sent JO riding.
	# The host's spot for JO stays Town.RIDING_SPOT, and no player_moved is heard for it.
	...

func test_rejoin_and_reload_never_freeze_anyone(t):
	# JO rides, drops out and rejoins from a fresh client: JO's places are heard. The host rides, then loads another save:
	# the host's own moves are heard. After a rejoin, the first person change doesn't snap JO anywhere.
	...

func test_stale_town_place_after_home_is_dropped(t):
	# JO in town, then sent to the stop at (2, 1): a late town place with the old moves leaves JO at (2, 1), never at the
	# land's edge.
	...

func test_saved_in_town_loads_at_stop(t):
	# Save with JO in town; load: JO's where is "stop", state.taxi is empty, JO's place is JO's START_SPOT.
	...

func test_leaving_in_town(t):
	# JO drops out in town: here false, where "stop". At day's end JO's carried things go to storage (report.stored_for).
	...

func test_no_traffic_for_town_players(t):
	# Two sessions: JO in town hears no traffic messages; SAM at the stop does.
	...
```

Extend `test_rename` so `state.town.found`, `state.town.trips`, `state.taxi` (by, riders, holds), a town order's
`buyers` and a town pallet's `from_town` are all renamed. (The `state.taxi` and order shapes are Task 6's and Task 8's;
fill them by hand here.)

- [ ] **Step 2:** Run. Expect FAIL.
- [ ] **Step 3:** Implement the functions, the gate, the session rules and the rename entries.
- [ ] **Step 4:** Run `test_where.gd`, `test_rename.gd`, `test_session.gd` (it and `test_rename.gd` use
  `playing_together.gd`) and the whole
  suite. Expect PASS.
- [ ] **Step 5: Commit** "Town: three places, and only the stop's people count at the stop".

---

### Task 4: The town on screen, and walking in it

**Files:**
- Create: `view/town/town_ground.gd` (`class_name TownGround`), `view/town/town_folk.gd` (`class_name TownFolk`: the
  keepers and three locals).
- Modify: `view/main.gd`, `view/folks.gd`, `view/builds.gd`, `view/houses.gd` (only if a hidden-world flag is needed),
  `view/hands.gd` and the builder worker (stand down away from the stop), `view/radio/radios.gd` (stop radios silent in
  town).
- Test: `tests/test_town_view.gd`, a headless check of the logic. The picture is checked in a window.

**Interfaces:**
- Consumes: `Town` (Task 1), `where`, `landed` and `moves` (Task 3).
- Produces:
  - `Folks.place: String` (`Town.STOP` or `Town.IN_TOWN`).
  - `Folks.to_sent(spot: Vector2) -> Vector2` and `Folks.to_drawn(sim: Vector2) -> Vector2`, which add or take away
    `Town.OFFSET` in town.
  - `Folks.go_to_place(where: String, landed: Vector2, moves: int) -> void`: sets `moves`; for `STOP` or `IN_TOWN`,
    switches `place` and puts my figure at `landed` in one call, snapping, never gliding; for `RIDING`, keeps `place` and
    the camera and hides my figure. Other players whose `where` changed snap too.
  - `folks.enter` (every join, rejoin and load) sets `place = STOP` and `moves` from state before its `change(player)`
    loop. `_on_joined` hides the town and sets `shown = Session.state` directly, then calls `_draw_stop()` once, so leaving
    a game while in town never leaves the town on screen.
  - In town, `Folks.blocked()` returns `Town.blocked()` and walking is bounded by `Town.can_walk`.
  - Folks draws only players whose `where` matches its `place`. Riders are drawn nowhere.
  - `Main.shown: Dictionary`: the world being drawn, `Session.state` or `Town.layout()`. `Builds` reads ledge heights
    and the like from it, never from `Session.state` directly.
  - `Main.show_place(where: String) -> void`: the only way the screen switches.
    - **To `IN_TOWN`:**
      - `empty()`'s panel and build-mode closing.
      - Hide and stop stepping the stop-only nodes: `_wild, _fields, _strings, _wishes, _move_looks, _crosses, _highway,
        _no_parking, _car_parks, _land`, and silence `_radios` and `_land_sounds`.
      - `shown = Town.layout()`; `_houses.show_all(shown)` and `_builds.show_all(shown.builds)`; lights from the town's
        builds.
      - Show `TownGround` and `TownFolk`.
    - **To `STOP`:** hide the town, `shown = Session.state`, and `_draw_stop()`.
  - **What triggers it:** in `_on_changed`, a `person` change for me that bumps my `moves` calls
    `folks.go_to_place(where, landed, moves)`. `show_place(where)` runs only when `where` isn't `RIDING` and differs from
    `folks.place` read before that call, so hopping out of a waiting cab redraws nothing. The screen switches only when
    the ride ends.
  - **`Main._draw_stop()`** is all of main.gd:656-672 (`_on_joined`'s drawing, including `show_parked` and
    `_land_sounds.clear()`), taken out into one function. `_on_joined` and the way home both call it. The way home doesn't run `empty()`,
    `folks.enter` or `around.arrive()`, so the joining note isn't said again.
  - **Town build ids start at 1,000,000** in `Town.layout()`, so they never share an id with a stop build (main.gd:460,
    builds.gd:237 move builds by id).
  - **While away from the stop,** one check, `Main.is_at_stop()`, blanks everything from the stop:
    - `_on_changed` keeps `Session.state` up to date but skips every call that redraws the stop (`_houses.change()` at
      main.gd:333, 763, 770, 793, `_builds`, lights).
    - No floating words or coins from the stop: `came_round`, `made`, `made_dish`, `emptied`, `_float_goods`,
      `chat_line`, sale coins and drivers' words, and Business Management's queue rings and ticket marks
      (overlay.gd:252, from `Main.queue_rings()`).
    - `strings_shown()`, storm lamps by day (sky.gd:162) and the highway's spots come from the town while it's shown.
    - The per-frame visibility of `_wishes` and `_move_looks` (main.gd:380-381) is also false while away.
    - Hovering and pointing only find people in my place (hands.gd:661 checks `visible` only), and `please_near` on
      sales and `_thin_spots` skip while away.
    - `usable()`, `seat_beside()` and `bell_behind()` return nothing while away, so `_what_now()` and F never reach a stop
      build at the same cells as my town spot.
    - The host's own road (fed by a local signal, session.gd:394, main.gd:266) isn't stepped while the host is away.
  - **Hands stands down away from the stop.** Tools, swinging, build mode (B), the map (M), crafting (C), storage panels and
    are off, with `Homestead.AWAY` as the hint where a key is pressed. In town, walking, the phone, the backpack (I),
    Business (Y), Esc and F still work. Riding, only the phone, the backpack, Y and Esc work, and my figure doesn't move.
  - **Y away from the stop.** Its requests are in ANYWHERE. Away from the stop, Y opens on the first zone (not
    `BusinessPanel.zone_for(state, folks.spot)`, main.gd:1200), the zone hint (main.gd:1524-1527) is skipped, "Show me
    where" post picking (main.gd:1202-1205, 1451-1456) is refused with `Homestead.AWAY`, and till outlines
    (`hands.show_outlines`) aren't drawn.
  - `TownGround.show(street: Dictionary)`: bitumen, kerbs, footpaths, verandahs (timber posts and a low iron roof), the
    facades' painted words, the newsagency's neon kookaburra, the TALLOWWOOD sign and the gums.
  - `TownFolk`:
    - Lorna and Bert behind their counters, and three locals (one on each bench, one at the newsagency window), as
      `Person` figures in fixed looks of the existing kinds, still or seated. Drawn on each PC; nothing is sent.
    - A keeper says one of their hellos over their head when I walk into their shop, once per visit.

- [ ] **Step 1: Write the failing tests**

```gdscript
func test_folks_sends_town_spots_far_off(t):
	var folks := Folks.new()
	folks.place = Town.IN_TOWN
	t.eq(folks.to_sent(Vector2(20.0, 17.0)), Town.to_sim(Vector2(20.0, 17.0)))
	t.eq(folks.to_drawn(Town.to_sim(Vector2(20.0, 17.0))), Vector2(20.0, 17.0))
	folks.free()

func test_folks_draws_only_my_place(t):
	# JO in town, SAM at the stop: a Folks in town draws JO, and one at the stop draws SAM. A rider is drawn by neither.
	...

func test_hands_stand_down_in_town(t):
	# A swing or a build key in town asks nothing of the session.
	...

func test_leaving_in_town_shows_the_stop_next_game(t):
	# In town, leave the game, then host a new one: Folks.place is STOP and the town is hidden.
	...

func test_stop_changes_wait_while_in_town(t):
	# In town, a wall built at the stop changes Session.state but not the roof map; back at the stop, the wall is drawn.
	...
```

- [ ] **Step 2:** Run. Expect FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run `test_town_view.gd`, `test_roofs.gd`, `test_hold_f.gd`, `test_pointing.gd`,
  `test_key_actions.gd`, `test_business_panel.gd`, `test_swap_with_walking.gd`, `test_top_down.gd` and the whole suite.
  Expect PASS.
- [ ] **Step 5: In a game window, see it working.** Write a try-out script in the scratchpad that hosts alone and calls
  `send_to(me, IN_TOWN, …)` and back.
  - Walk the street: verandahs, shop windows, the TALLOWWOOD sign, the benches and the locals.
  - Go into Lorna's and Bert's: their insides show, and the keepers say hello.
  - Go back to the stop: it's exactly as it was, with the clock still moving, and a wall built meanwhile is drawn.
  - Take pictures at dusk light and midday. Time how long the switch takes, and say so in the report.
- [ ] **Step 6: Commit** "Town: the main street on screen, drawn by the stop's own renderer".

---

### Task 5: The town things themselves

**Files:**
- Create: `view/town/town_things_look.gd` (`class_name TownThingsLook`).
- Modify: `view/build_look.gd` (town builds draw through `TownThingsLook`), `view/builds.gd` (neon glow and lamps at
  night), `view/screen/icon_pictures.gd` (an icon for each town item and a `taxi` icon).
- Test: `tests/test_town_looks.gd`.

**Interfaces:**
- Consumes: `TownStock` (Task 2).
- Produces:
  - `static func TownThingsLook.make(item: String) -> Node3D`: each of the 23 town items in the One Dusk look (low-poly,
    drawn at low resolution, dithered). The same model on the town's displays and at the stop.
  - Families, one maker each:
    - **Neon:** emissive tube shapes on a dark backing, pink or blue, from one function given a shape's points.
    - **Boards:** painted timber on two legs, one model with the words as a pixel texture.
    - **Lamps:** the kero and railway lamps from one maker, with a warm light at night.
    - **The rest,** one each: bowser (tall rounded pump, glass globe), enamel sign, mile post, bus bench, drum planter,
      tractor-seat stool, cream can, framed map, servo clock, tin cooler, milk crate, enamel jug, kero tin.
  - Display builds (`town_table`, `town_shelf`) draw as plain timber.

- [ ] **Step 1: Write the failing test**

```gdscript
func test_every_town_item_has_a_look_and_icon(t):
	for item in TownStock.LORNAS + TownStock.FINDS + TownStock.ORDINARY:
		var node := TownThingsLook.make(item)
		t.ok(node != null and node.get_child_count() > 0, item)
		node.free()
		t.ok(IconPictures.PICTURES.has(item), item)
	t.ok(IconPictures.PICTURES.has("taxi"))
```

- [ ] **Step 2:** Run. Expect FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run the test and the whole suite. Expect PASS.
- [ ] **Step 5: In a game window,** set every item down at the stop with a try-out script, by day and at night. Take
  pictures, and **show the owner the pictures before the task counts as done.**
- [ ] **Step 6: Commit** "Town: neon, boards and Bert's finds, drawn in the One Dusk look".

---

### Task 6: Wal's Cabs

**Files:**
- Create: `sim/taxi.gd` (`class_name Taxi`, held by `Homestead` as `taxi`, stepped in `tick` after `phone`).
- Modify: `sim/homestead.gd` (requests, `_init`, `end_day`, `go_away`, `pay_town`, `_blank_day`, profit),
  `view/wild_land.gd` (nothing grows on cells inside `Taxi.BOX`).
- Test: `tests/test_taxi.gd`.

**Interfaces:**
- Consumes: `Homestead.send_to`, `people_here`, `in_town` (Task 3); `Town` (Task 1).
- Produces:
  - **`state.taxi = {"out": cab, "home": cab, "last": cab}`**, each `{}` when there's none. A cab is
    `{by: String, doing: "coming"|"waiting"|"going", at: float, until: float, warned: bool, riders: Array,
    holds: {name: float}}`.
    - `at` is `Pages.now()` when the cab pulls up, or when the ride ends.
    - `until` is when it leaves.
    - `riders` are names, in the order they got in.
    - `holds` are who pressed "Coming!", and until when.
  - `state.taxi.empty_until: float`: no ringing before this.
  - `static func Taxi.today_at(in_state: Dictionary, hour: float) -> float`
  - `Taxi.ring(name: String) -> String`: request `"ring_taxi"`, at the stop only.
  - `Taxi.hop_in(name: String) -> String`: request `"taxi_hop_in"`. At the stop, `at_the_stand(spot)`. In town, within
    `Homestead.REACH + REACH_SLACK` of the rank cab's box. Refused with `HANDS_HAVE_PLATES` while holding plates.
  - `Taxi.hop_out(name: String) -> String`: request `"taxi_hop_out"`, while the cab is waiting.
  - `Taxi.coming(name: String) -> String`: request `"taxi_coming"`, anyone in the cab's place while it waits.
  - `Taxi.go(name: String) -> String`: request `"taxi_go"`, by the cab's `by`, who is always a rider once anyone's in.
  - `Taxi.forget(name: String) -> void`: takes someone out of every cab (riders, holds, `by`).
  - `Taxi.bring_everyone_home() -> void`
  - `Taxi.step(seconds: float) -> void`
  - `static func Taxi.home_spot(i: int) -> Vector2`: the i-th landing spot on the land near the stand, from (1.5, 0.5)
    along x, freed with `Walking.way_out`.
  - `static func Taxi.who_is_in_town(in_state: Dictionary) -> Array`: names `here` and in town or riding.
  - News changes:
    - `{"do": "taxi", "what": "coming"|"here"|"leaving"|"left"|"in_town"|"home"|"last"|"last_warning", "cab": key,
      "by": name, "riders": [...]}`
    - `{"do": "taxi_cab", "cab": key, "taxi": cab}`: the state change, applied as `state.taxi[cab] = taxi`.

The life of a cab to town:
1. **`ring`:**
   - Refused outside `RINGS_FROM..RINGS_UNTIL`: `NOT_RUNNING`.
   - Refused while there's an out cab: `ON_ITS_WAY` or `WAITING`.
   - Refused before `empty_until`: `JUST_BEEN`.
   - Refused when `state.money < FARE`: `Orders.TOO_DEAR`.
   - Refused while `awaits_start`.
   - Otherwise the out cab is `{by, doing: "coming", at: now + COMES}`, plus news `coming`.
   - It takes no contact slot and isn't the day's call (spec).
2. **Pulling up:** at `at`, `doing: "waiting"`, `until = min(now + WAITS, today_at(LEAVES_BY))`, plus news `here`.
3. **While it waits:**
   - `hop_in` sends the person to `RIDING` at `RIDING_SPOT` and adds them to `riders`. The first to hop in becomes `by` if
     `by` isn't riding.
   - `hop_out` sends them back where the cab is: at the stop to a `home_spot`, in town to `Town.to_sim(Town.ARRIVES[i])`.
     If they were `by`, `by` passes to the first rider left.
   - `coming` sets `holds[name] = now + HOLDS`, then `until = min(max(until, holds[name]), at + HOLDS_AT_MOST,
     cap)`, where `cap` is `today_at(LEAVES_BY)` for the out cab and `today_at(LAST_HOME)` for a cab home.
   - `go`:
     - "Everyone in the cab's place" is every connected player whose `where` is the cab's place (the stop for the out cab,
       town for a home cab), plus its riders.
     - If all of them are riders, the cab leaves now.
     - Otherwise `until = max(now + WARNS, the latest hold still running)`, still under `cap`, `warned = true`, plus
       news `leaving`.
   - **When someone drops out** (`go_away` calls `forget`), they leave `riders` and `holds`, and `by` passes on.
4. **At `until`, with riders:**
   - The fare, `mini(FARE, state.money)`, is paid with `Homestead.pay_town(amount: int) -> void`
     (new, used by Task 8 too): money goes down by `amount` and `today.town` goes up by it, through `change()` (not `today.spent`, which the morning card shows as "Orders"). `_blank_day`
     (homestead.gd:319) gains `"town": 0`, and profit subtracts it (homestead.gd:2553).
   - The cab is `doing: "going"`, `at = now + RIDE`, plus news `left`.
5. **At `until`, with none:** the cab is emptied, there's no fare, and `empty_until = now + AFTER_EMPTY`.
6. **When the ride ends:**
   - Each rider still `here` is sent to `IN_TOWN` at `Town.to_sim(Town.ARRIVES[i])`, in rider order.
   - `state.town.trips[name] = {"carried": [], "coming": []}` for each.
   - The out cab is emptied, plus news `in_town`.

The cabs home:
- `hop_in` in town makes the home cab `{by: name, doing: "waiting", at: now, until: now + WAITS}` if there's none. The
  same `hop_in`, `hop_out`, `go` and `coming` rules apply, for players in town.
- **At `until`:** the fare is `mini(FARE, state.money)`; the cab is `going`, `at = now + RIDE`.
- **When the ride ends:**
  - Each rider still `here` is sent to `STOP` at `home_spot(i)`.
  - The cab stays drawn at the stand for `DROPS_OFF`, plus news `home`.
- **At `LAST_WARNING`:** news `last_warning`, to players in town.
- **From `LAST_HOME`, checked every tick:**
  - A home cab that's waiting leaves now.
  - Anyone in town who isn't riding goes into the `last` cab, which leaves at once with news `last`, and is a cab home in
    every other way.
- **`end_day` and load:** `end_day` first calls `bring_everyone_home()`: anyone still riding or in town is sent to the
  stop at `home_spot`, and `state.taxi` is emptied. On load, `_init` only empties `state.taxi`; where people stand is
  Task 3's rule (`where = STOP`, `landed` erased, `moves` 0, their `START_SPOTS` spot).

- [ ] **Step 1: Write the failing tests** (money set to 100 first in each)

```gdscript
func test_ring_and_ride_to_town(t):
	land.state.hour = 9.0
	t.eq(land.request(SAM, "ring_taxi", {}), "")
	pass_time(6.0)  # this file's helper: land.tick(0.1) in a loop. COMES is five game minutes, five seconds at speed 1
	t.eq(land.state.taxi.out.doing, "waiting")
	land.stand(SAM, Vector2(0.3, -0.45))
	t.eq(land.request(SAM, "taxi_hop_in", {}), "")
	t.eq(Homestead.where_of(land.state, SAM), Town.RIDING)
	var money: int = land.state.money
	t.eq(land.request(SAM, "taxi_go", {}), "")  # alone, so it leaves now
	pass_time(1.0)
	t.eq(land.state.money, money - Taxi.FARE)
	pass_time(11.0)
	t.eq(Homestead.where_of(land.state, SAM), Town.IN_TOWN)
	t.ok(Town.is_town_spot(land.spot_of(SAM)))

func test_one_fare_for_a_full_cab(t):
	# Six players in, one $10.
	...

func test_ringing_takes_no_contact_or_call(t):
	# After ringing the taxi, SAM can still ring a contact today, and state.contacts is unchanged.
	...

func test_taxis_only_run_in_the_day(t):
	land.state.hour = 8.4
	t.eq(land.request(SAM, "ring_taxi", {}), Taxi.NOT_RUNNING)
	land.state.hour = 16.0
	t.eq(land.request(SAM, "ring_taxi", {}), Taxi.NOT_RUNNING)

func test_times_hold_on_any_day(t):
	# On day 5 at 10 am, a "Coming!" keeps the cab waiting: it doesn't leave at once.
	...

func test_coming_holds_it_but_not_forever(t):
	# Presses every 10 s: it leaves by HOLDS_AT_MOST after pulling up, and never after LEAVES_BY.
	...

func test_lets_go_never_cuts_a_hold_short(t):
	# JO presses Coming! and SAM, in the cab, presses go 2 s later: the cab waits for JO's hold, then leaves with JO in it.
	...

func test_lets_go_warns_when_someone_could_still_come(t):
	# SAM in the cab, JO at the stop, no hold: go leaves WARNS later. A JO who hops in during the warning rides too.
	...

func test_empty_cab_costs_nothing_and_rests(t):
	# The cab waits with nobody in it: it leaves, no fare, and ringing within AFTER_EMPTY is JUST_BEEN.
	...

func test_whoever_is_in_the_cab_says_go(t):
	# SAM rings but JO hops in first: JO is by, and may say go. SAM, not in the cab, gets NOT_YOURS.
	...

func test_dropping_out_in_the_cab(t):
	# JO and SAM in the cab, JO is by and drops out: JO isn't in riders, SAM is by, and only SAM arrives in town.
	...

func test_cab_home_from_the_rank(t):
	# Both in town: JO hops in at the rank, SAM presses coming, JO goes. After the hold and RIDE, both are at the stop on
	# the land, one fare is paid, and state.taxi.home is empty.
	...

func test_cab_home_runs_after_quarter_past_four(t):
	# 16:30, JO at the rank presses Coming! while SAM waits in the home cab: it doesn't leave at once.
	...

func test_last_cab_home_takes_everyone(t):
	# 16:59 with SAM in town and JO riding home in the home cab: at 17:00 SAM goes in the last cab. By 17:15 both are home.
	...

func test_fares_never_go_below_zero(t):
	# Ring with $25, then $23 of orders before the cab leaves: the out fare takes $2, money is 0. Home from town with $4:
	# money is 0, never below.
	...

func test_end_of_day_brings_everyone_home(t):
	# JO in town, SAM riding: end_day() sends both to the stop and empties state.taxi.
	...

func test_the_stand_is_clear_of_traffic(t):
	# For every Traffic.LENGTHS kind leaving spots 4 to 7, at every x across the cab's box, its drawn body (Traffic.across,
	# with Highway's steering and pulled back wheels) misses the box by at least 0.3.
	...

func test_the_cab_can_be_reached_on_foot(t):
	# A walker heading west along y -0.45 stops where Walking stops it; there, Taxi.at_the_stand is true and taxi_hop_in
	# is "".
	...

func test_nothing_grows_under_the_cab(t):
	...
```

- [ ] **Step 2:** Run. Expect FAIL.
- [ ] **Step 3: Implement `sim/taxi.gd`.**
  - Messages:
    - `NOT_RUNNING := "Wal's runs to town from 8:30 am to 4 pm."`
    - `ON_ITS_WAY := "Wal's already on the way."`
    - `WAITING := "Wal's cab is waiting by the road."`
    - `JUST_BEEN := "Wal's only just left. Give him a minute."`
    - `NOT_YOURS := "Whoever's in the cab first says when to go."`
    - `NO_CAB := "There's no cab to get into."`
    - `HANDS_HAVE_PLATES := "Put the plates down first."`
  - Requests in `_request`: `ring_taxi`, `taxi_hop_in`, `taxi_hop_out`, `taxi_coming`, `taxi_go`, all with no args.
- [ ] **Step 4:** Run `test_taxi.gd`, `test_where.gd` and the whole suite. Expect PASS.
- [ ] **Step 5: Commit** "Town: Wal's Cabs, $10 a cab each way, to town and home again".

---

### Task 7: The cab on screen: the Taxi app, the strip and the ride

**Files:**
- Create: `view/panels/phone/taxi_app.gd` (`class_name TaxiApp`), `view/town/cab_strip.gd` (`class_name CabStrip`),
  `view/town/ride_card.gd` (`class_name RideCard`), `view/town/cab_look.gd` (`class_name CabLook`).
- Modify: `view/panels/phone/phone_panel.gd` (`APPS` gains `TAXI: {"name": "Taxi", "icon": "taxi"}`, a match arm),
  `view/main.gd`, `view/hands.gd` (F at the cab at the stop). Create `view/town/town_hands.gd` (`class_name TownHands`)
  here with only F at the rank cab (within `Homestead.REACH`, hint "[F] Hop in"); Task 11 adds the displays to it.
- Test: `tests/test_taxi_view.gd`.

**Interfaces:**
- Consumes: `state.taxi`, `Taxi.who_is_in_town`, the requests (Task 6).
- Produces:
  - **The Taxi app:**
    - Top: "Wal's Cabs" and "To Tallowwood, $10 a cab."
    - One big button: **Ring Wal**, greyed with the reason when it can't (the request's own words).
    - The cab's state: "On its way", "Waiting by the road: 0:22", "On the road to town".
    - After 3 pm: "You'd have about %d minutes in town." The minutes from arrival (now + `COMES` + `WAITS` + `RIDE`)
      to `LAST_HOME`, rounded down to 5 (a ring at 3:35 pm gives 40).
    - Countdowns show whole seconds rounded up: `ceili(snappedf(seconds_left, 0.001))`, as m:ss.
    - "In town: Sam and Jo", or "Nobody's in town." The spec put this on the Business app, which Business Management
      removes.
  - **`CabStrip`:** one small pixel-text strip over the hotbar, for whoever is in the cab's place while it waits:
    - Not in it: "Wal's cab is here for town. 0:22" with **Coming!** (sends `taxi_coming`). After pressing: "You're
      coming. 0:22".
    - In it: "In Wal's cab: Sam, Jo. Jo's coming. 0:22", with **Let's go** (only for `by`) and **Hop out**.
    - After `go`: "Leaving in 0:08…" and no Let's go.
    - The countdown is worked out from `Pages.now()` and `until` on each PC.
    - The `here` news shows only on the strip, never in News too.
  - **F at the cab** is a tap of F (the use key, not hold-F, which stores everything), with the hint "[F] Hop in", at
    the stop (Hands) and at the rank (town).
  - **`CabLook`:** a cream sedan with a darker stripe and a roof light reading TAXI in pixel letters. No firm livery, no
    real brand.
    - Drawn by each PC from `state.taxi`: at `STAND` while waiting or dropping off, and at `Town.RANK` always in town.
    - Pulling up: it rolls in along the verge from x −12 to `STAND` over its final 2 s, never on the strip or road.
      Leaving: it rolls on west along the verge and out of sight.
  - **`RideCard`:** full screen while `where == RIDING` and the cab is `going`.
    - A still, dithered dusk-palette picture: gum trunks along the road and the TALLOWWOOD sign ahead (home: the stop's
      roadside), with "Wal's Cabs. Next stop: Tallowwood." or "Wal's Cabs. Back to the stop." and the riders' names.
    - No mountains. The game's own music plays through `Music` at the radio's level. The driver isn't seen.
    - It closes when `where` becomes `IN_TOWN` or `STOP`, and `show_place` runs under it.

- [ ] **Step 1: Write the failing tests** (panel logic as plain functions on each class)

```gdscript
func test_app_says_whats_happening(t):
	var day := 3
	var state := {"day": day, "hour": 9.0 + 8.0 / 60.0, "taxi": {"out": {"doing": "waiting", "until": day * 24 + 9.5}, "home": {}, "last": {}}}
	t.eq(TaxiApp.status(state), "Waiting by the road: 0:22")
	t.eq(TaxiApp.in_town_line(["Sam", "Jo"]), "In town: Sam and Jo")
	t.eq(TaxiApp.in_town_line([]), "Nobody's in town.")

func test_only_by_sees_lets_go(t):
	t.ok(CabStrip.shows_go({"by": "Sam", "riders": ["Sam", "Jo"]}, "Sam"))
	t.ok(not CabStrip.shows_go({"by": "Sam", "riders": ["Sam", "Jo"]}, "Jo"))

func test_strip_names_whos_coming(t):
	t.eq(CabStrip.line({"by": "Sam", "riders": ["Sam"], "holds": {"Jo": 99.0}, "until": 99.0, "warned": false}, "Sam", 98.9 + 0.0), "In Wal's cab: Sam. Jo's coming. 0:06")

func test_strip_only_where_the_cab_is(t):
	# Out cab waiting: the strip shows at the stop, not in town. Home cab waiting: in town, not at the stop.
	...

func test_ten_long_names_fit(t):
	# Ten 16-letter names: the strip, the app and the ride card each fit at 1090×617.
	...
```

- [ ] **Step 2:** Run. Expect FAIL.
- [ ] **Step 3:** Implement. Confirm the phone has no Business app; if it still does, leave it be.
- [ ] **Step 4:** Run the test, the phone tests and the whole suite. Expect PASS.
- [ ] **Step 5: In a game window, see it working:**
  - Ring Wal, watch the cab pull up past the land's west end, walk to it and hop in.
  - See the strip, press Let's go, see the ride card, and arrive on the main street.
  - Hop in at the rank and ride home.
  - Take pictures.
- [ ] **Step 6: Commit** "Town: ring Wal on the phone, hop in, ride there and back".

---

### Task 8: Buying in town, and the town pallet

**Files:**
- Create: `sim/town_trade.gd` (`class_name TownTrade`, held by `Homestead` as `town_trade`).
- Modify: `sim/homestead.gd` (request `"buy"`; `_init` fills `state.town`), `rules/pages.gd` (a hidden `"town"`
  business), `sim/orders.gd` (town orders don't count or cancel; the delivered news carries `buyers`),
  `view/panels/phone/delivery_app.gd` (its business list at :57 skips `hidden`; the order count at :174 and the order
  cards at :186-199 skip `from == "town"`).
- Test: `tests/test_town_trade.gd`.

**Interfaces:**
- Consumes: `Town.layout()`, `Town.displays`, `TownStock` (Tasks 1-2); `where_of` (Task 3).
- Produces:
  - **`state.town = {shown: Array, since: Array, found: {item: {by, day}}, changes_on: int, trips: {name: {carried:
    [items], coming: [items]}}, told: bool}`.**
    - `shown` has `TownStock.SHOWS` entries, one per Bert's slot: a find or ordinary item, or "" for a sold slot until the
      next change.
    - `since` is the day each slot's item went on show.
    - `_init` fills a missing `state.town` with `TownTrade.fresh_shelves(found, day, luck)` (built here in Task 8, to
      Task 9's "A new or old save" rule) plus `changes_on = day + TownStock.CHANGES_EVERY`, `found: {}`, `trips: {}`,
      `told: false`. Task 9 adds the changes every few days and the morning note.
  - `TownTrade.buy(name: String, display: int, deliver: bool) -> String`: request `"buy"` with
    `{"display": int, "deliver": bool}`.
  - `static func TownTrade.on_display(in_state: Dictionary, display: int) -> String`: the item there now, or "".
  - `Pages.BUSINESSES["town"] := {"name": "From town", "short": "Town", "about": "", "phone": "", "righto": "",
    "icon": "taxi", "sells": {}, "hidden": true, "standard": {"days": 1, "hour": TownStock.PALLET_HOUR, "fee": 0},
    "express": {"days": 1, "hour": TownStock.PALLET_HOUR, "fee": 0}}`. `BusinessRow`, Main's `ordered` and
    `delivered` news and `Pages.due`/`Pages.fee` read these fields.
  - Today's town order: `{from: "town", goods, paid, by: first buyer, buyers: [names], due, is_out: false}`. There's at
    most one with `from == "town"` and `due` tomorrow.
  - News: `{"do": "town_bought", "by": name, "item": item, "is_coming": bool}`.
  - The `delivered` change gains `"buyers"` for a town order.

`buy`, in order:
1. **The buyer:** must be in town. Otherwise `TownTrade.NOT_IN_TOWN := "You're not in town."` (riders never get here:
   the gate answers `IN_THE_CAB`).
2. **The display:** `display` must be in `Town.layout().builds` as a display. Otherwise `NONSENSE`.
3. **Reach:** the buyer's local spot (`Town.to_local(spot)`) within `Homestead.REACH + REACH_SLACK` of it. Otherwise
   `Homestead.TOO_FAR`.
4. **Opening hours:** the shop is open, else "%s is shut. Opens at 9." with the shop's short name ("Lorna's",
   "Bert's").
5. **Stock:** `on_display` isn't "". Otherwise `SOLD := "Someone's just bought that."`
6. **Money:** at least the price. Otherwise `Orders.TOO_DEAR`.
7. **Small, and not `deliver`:** `Carry.put`. If it doesn't fit, return
   `FULL := "No room in your bag. Put it on tomorrow's town pallet?"` without paying.
8. **Big, or `deliver`:** add it to today's town order, made if there's none. If that would pass `Pages.STACKS`, return
   `PALLET_FULL := "That's tomorrow's town pallet full. Come back another day."`
9. **Paying:** `Homestead.pay_town(price)` (Task 6): money down, `today.town` up.
   - A find goes into `found` with `{by: name, day}`, and its `shown` slot becomes "". Ordinary pieces stay shown.
   - Add it to `trips[name].carried` or `.coming`, plus `town_bought` news.
- **The pallet:**
  - `Orders.order` and `cancel` refuse `from == "town"` with `NONSENSE`. Only `buy` makes town orders, and only with town
    items.
  - `MOST_ORDERS` counts orders whose `from` isn't `"town"`.
  - `Orders.unload` copies `buyers` onto the pallet build as `from_town`.

- [ ] **Step 1: Write the failing tests** (money set to 500 first)

```gdscript
func test_small_thing_goes_in_your_bag(t):
	# SAM in town at Lorna's neon_star display, 10 am: bought, $45 less, a neon_star in SAM's bar, trips[SAM].carried.
	...

func test_big_thing_comes_on_tomorrows_pallet(t):
	# The bowser: $150 less, one town order due (day + 1) * 24 + 8, free, and not counted in MOST_ORDERS.
	...

func test_full_bag_offers_the_pallet(t):
	t.eq(land.request(SAM, "buy", {"display": star, "deliver": false}), TownTrade.FULL)
	t.eq(land.state.money, before)
	t.eq(land.request(SAM, "buy", {"display": star, "deliver": true}), "")

func test_a_find_is_gone_for_good(t):
	# After SAM buys find_kero_lamp, its slot shows "" and found[find_kero_lamp].by == SAM. JO's buy is SOLD.
	...

func test_one_find_two_buyers(t):
	# SAM and JO ask for the same slot in one tick: the first gets it, the second hears SOLD and pays nothing.
	...

func test_shops_shut_outside_nine_to_five(t):
	...

func test_six_phone_orders_still_go_with_a_town_pallet(t):
	# A town order on its way, then six phone orders: all six accepted.
	...

func test_town_pallet_is_tagged_with_buyers(t):
	# SAM and JO both buy big things: one order, buyers [SAM, JO]. Delivered news has buyers; the pallet's from_town is
	# [SAM, JO].
	...

func test_phone_never_shows_the_town_order(t):
	# With a town order due: the Delivery app's orders list and its count leave it out, with no Cancel.
	...

func test_buying_from_the_stop_is_refused(t):
	t.eq(land.request(SAM, "buy", {"display": star, "deliver": false}), Homestead.AWAY)
```

- [ ] **Step 2:** Run. Expect FAIL.
- [ ] **Step 3:** Implement `TownTrade`, the hidden business and the order rules.
- [ ] **Step 4:** Run `test_town_trade.gd`, `test_orders.gd`, `test_phone.gd`, `test_phone_screens.gd` and the whole suite.
  Expect PASS.
- [ ] **Step 5: Commit** "Town: buy what you find, carry it home or get it on tomorrow's free town pallet".

---

### Task 9: Bert's shelves change, and never run dry

**Files:**
- Modify: `sim/town_trade.gd`, `sim/homestead.gd` (`end_day` calls `town_trade.morning()` and empties `trips`; `_init`
  fills new and old saves).
- Test: `tests/test_berts.gd`.

**Interfaces:**
- Consumes: `state.town` (Task 8).
- Produces:
  - `TownTrade.morning() -> Array`: called in `end_day` before the report. Returns the finds newly on show.
  - `static func TownTrade.fresh_shelves(found: Dictionary, day: int, luck: RandomNumberGenerator) -> Dictionary`:
    `{shown, since}` for a new or old save.
  - The morning report gains `"at_berts": [items]` when anything new is on show, and `"town_news": true` once per save
    (while `state.town.told` is false, then it's set).

Rules:
- **A new or old save:** `shown` = up to six unfound finds, from `TownStock.FINDS` in a shuffled order. Any slots left
  get ordinary pieces, in turn. `changes_on = day + CHANGES_EVERY`.
- **When the day that's starting is `changes_on`** (checked in `morning()`, as the day ends):
  - `CHANGES` slots are refilled with finds that are neither found nor shown. Sold ("") slots go first, then the slots
    with the oldest `since`.
  - Unsold finds taken off go back to the pool.
  - Any slot that can't get a find gets an ordinary piece.
  - Then `changes_on += CHANGES_EVERY`.
- **Between changes,** a sold slot stays "" ("Sold" on the tag), so a find is plainly gone.

- [ ] **Step 1: Write the failing tests**

```gdscript
func test_six_on_show_from_the_start(t):
	var shown: Array = land.state.town.shown
	t.eq(shown.size(), 6)
	t.eq(shown.filter(func(i): return TownStock.is_find(i)).size(), 6)

func test_a_couple_change_every_three_days(t):
	# Days 1..3: no change. End of day 3: exactly 2 slots differ, the two oldest, and at_berts names them.
	...

func test_never_runs_dry(t):
	# Mark 11 of 12 found: the shelves show 1 find and 5 ordinary pieces. Mark all 12: 6 ordinary.
	...

func test_old_save_gets_fresh_shelves_and_one_note(t):
	# A state without "town": Homestead._init fills it, six on show, nothing found. The first morning report has town_news;
	# the second doesn't.
	...

func test_trips_are_forgotten_overnight(t):
	...
```

- [ ] **Step 2:** Run. Expect FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run `test_berts.gd`, `test_town_trade.gd` and the whole suite. Expect PASS.
- [ ] **Step 5: Commit** "Town: Bert's shelves change every few days and fill with odds and ends".

---

### Task 10: Who went, what came back, and who found it

**Files:**
- Modify: `rules/rest.gd` (find remarks), `sim/traffic.gd` (`_get_up`), `view/main.gd` (`_on_changed` cases),
  `view/panels/morning_card.gd` (the Bert's line and the once-only town line), the selection card text for town builds
  and town pallets.
- Create: `rules/town_words.gd` (`class_name TownWords`: every line below as a static function, so tests check text
  without a window).
- Test: `tests/test_town_words.gd`.

**Interfaces:**
- Consumes: the news from Tasks 6, 8 and 9; `state.town.found`.
- Produces:
  - `static func TownWords.names(names: Array) -> String`: "Sam", "Sam and Jo", "Sam, Jo and Kim", "Sam, Jo, Kim and 7
    others".
  - `static func TownWords.taxi(change: Dictionary, me: String) -> String`. Lines:
    - `coming`: "%s rang Wal's Cabs. The cab's on its way."
    - `leaving`: "Wal's leaving for town in 10 seconds."
    - `left`: "%s went to town." To everyone, wherever they are, apart from the riders.
    - `last_warning`: "Wal's last cab goes at five."
    - `last`: "Better get you back before the trucks."
    - `here`, `in_town` and `home` have no line: the strip and the ride card say them.
  - `static func TownWords.back(name: String, trip: Dictionary) -> String`, for `home`, once per rider, to everyone at the
    stop:
    - "%s's back from town with a neon star."
    - "%s's back from town with a neon star. An old bowser's coming tomorrow."
    - "%s's back from town." when nothing was bought.
  - `static func TownWords.found_by(in_state: Dictionary, item: String) -> String`: "Found by Sam", or "" for a
    non-find.
  - `static func TownWords.pallet(buyers: Array) -> String`: "From town: Sam and Jo".
  - `static func TownWords.at_berts(items: Array) -> String`: "Something new at Bert's: an old bowser." (one line on the
    morning card).
  - `static func TownWords.town_news() -> String`: "Wal's Cabs runs to Tallowwood now. Ring him from your phone." (once,
    on the morning card).
  - `static func TownWords.join_note(in_town: Array, hour: float) -> String`: "Sam and Jo are in town. Ring Wal's Cabs on
    your phone to join them.", or from 4 pm "Sam and Jo are in town, back by five."
  - `static func Rest.find_remark(in_state: Dictionary, at: Vector2, luck: RandomNumberGenerator) -> String`:
    - For a finished find build within `Rest.WITHIN`, one of:
      - "Who found {the}?"
      - "{by} found {the}? Good eye."
      - "Haven't seen {a} like that since I was a kid."
    - `{the}` and `{a}` are `TownStock.the` and `TownStock.a`. `{by}` is `state.town.found[item].by`; when that person
      isn't known any more, the first line is used.
    - "" when there's no find nearby.
- **In `_get_up`:** with chance `NOTICES_FIND`, a non-empty `find_remark` is said **only when** `Rest.remark` would have
  given a hint or nothing. Praise for a friend's build is never replaced. It adds nothing to `today.praised`.
- **Where each line shows (Main `_on_changed`):**
  - `taxi` lines show through `around.news.say` to the players each names.
  - `back` shows to everyone at the stop.
  - The morning card's Orders line (`today.spent`) never had fares or town buys in it. They show as their own line from
    `today.town`, "Town: $55", when there were any.
  - The `delivered` line for `from == "town"` uses `TownWords.pallet(change.buyers)` + ". Click the pallet by the road
    to unpack it".

- [ ] **Step 1: Write the failing tests**

```gdscript
func test_names_read_naturally(t):
	t.eq(TownWords.names(["Sam"]), "Sam")
	t.eq(TownWords.names(["Sam", "Jo", "Kim"]), "Sam, Jo and Kim")
	t.eq(TownWords.names(["A", "B", "C", "D", "E"]), "A, B, C and 2 others")

func test_back_from_town(t):
	t.eq(TownWords.back("Koda", {"carried": ["neon_star"], "coming": ["find_bowser"]}),
		"Koda's back from town with a neon star. An old bowser's coming tomorrow.")
	t.eq(TownWords.back("Koda", {"carried": [], "coming": []}), "Koda's back from town.")

func test_drivers_ask_who_found_it(t):
	# A finished find_bowser found by SAM beside a bench: find_remark is one of the three, with "the old bowser" and "Sam".
	...

func test_find_remarks_never_replace_praise(t):
	# JO's planted flower box and SAM's bowser beside one bench: 200 visitors get up; every remark that would have praised
	# JO still does.
	...

func test_finds_add_no_praise(t):
	# A visitor gets up beside the bowser 50 times: today.praised has no new entry from it.
	...

func test_every_town_line_fits(t):
	# Each line with ten 16-letter names fits News at 1090×617.
	...
```

- [ ] **Step 2:** Run. Expect FAIL.
- [ ] **Step 3:** Implement. The selection card shows `found_by` under a find's name, and `from_town` on a town pallet.
- [ ] **Step 4:** Run `test_town_words.gd`, `test_rest*.gd` and the whole suite. Expect PASS.
- [ ] **Step 5: Commit** "Town: who went, what came back, and drivers asking who found it".

---

### Task 10b: The ride you can see (the owner's change, 20 December 2026)

The owner replaced the still ride card: the cab drives off up the highway with you in it, the view fades to black and back,
and the cab pulls up in the middle of town and stays there while anyone's in town. Home is the same the other way round.
See the spec's "The owner's change to the ride". The rules and timing in `sim/taxi.gd` don't change, apart from one
line in `Session`. This task is the view, plus the rank's place in `rules/town.gd`. (Reviewed 20 December; the review's
ten fixes are written in below.)

**Files:**
- Modify:
  - `rules/town.gd`: `RANK` and `ARRIVES`.
  - `view/town/cab_look.gd`: two poses, driving off, the town pull-in, parked at the rank, and the view's ride clock.
  - `view/folks.gd`: `show_ahead`.
  - `view/main.gd`: a second CabLook, the rider's camera, showing the destination under black, no second fade.
  - `net/session.gd`: `_hears_the_road` also covers riders in a going cab.
- Create: `view/town/ride_view.gd` (`class_name RideView`: the ride's phases, the fade and the black's words).
- Delete: `view/town/ride_card.gd` and its uses. Its words move to `RideView`; News sits where it did before the card.
- Test: `tests/test_ride_view.gd`. Update `tests/test_taxi_view.gd`, `tests/test_town_layout.gd` and `tests/test_town_view.gd`
  where they name the ride card or the old rank.

**Interfaces:**
- Consumes:
  - From Task 6: `state.taxi` and its news, `Taxi.RIDE`, `Taxi.is_dropping_off` and `Taxi.who_is_in_town`.
  - From Task 7: `CabLook`'s pull-up at the stand, `lane_is_clear` and `_lane_for`.
  - From Task 10: `TownWords.names`.
  - From Task 4: Main's `show_place` and `_on_changed`, and `Folks.go_to_place`.
- Produces:
  - **The rank.** `Town.RANK := Vector2(31.0, 19.0)`, facing +x, in front of Bert's. Its box spans x 29.5–32.5 and y
    18.39–19.61, clear of the verandah posts at y 17.9.
  - **`Town.ARRIVES`**, nearest first:
    - (31.0, 17.4), (30.0, 17.4), (32.0, 17.4), (29.0, 17.4), (33.0, 17.4)
    - (30.5, 16.45), (31.5, 16.45), (29.5, 16.45), (28.5, 16.45), (33.5, 16.45)

    None is within 0.4 of a verandah post (x 28.15, 30.575, 33.0, 35.425, 37.85 at y 17.9), and none is on the cell in
    front of a door ((32, 16) for Bert's, (21, 16) for Lorna's), and every two are at least `Taxi.LANDS_APART` apart (the
    rows are 0.95 apart, diagonals about 1.07), so ten friends land on ten spots. The layout test asserts all three.
  - **The view's ride clock.** `static func CabLook.view_now(state: Dictionary, since_clock: float) -> float` returns
    `Pages.now(state) + minf(since_clock, 2.0 * Homestead.CLOCK_SECONDS) / 60.0`. `since_clock` is the real seconds since
    the last `"clock"` change, as `Ages.cook_now` does it (ages.gd:46). CabLook and RideView both use it, so a joiner's cab
    and fade move smoothly between the host's once-a-second clock changes.
  - **The ride's times.** `RideView.DRIVES_OFF := 3.0`, `RideView.FADES := 0.8` and `RideView.PULLS_IN := 3.0`, all in real
    seconds. For a going cab, `since := (now - cab.until) * 60.0` and `left := (cab.at - now) * 60.0`, and they add up to
    the 10 s ride. The dark between lasts 2.4 s.
  - `static func RideView.phase(since: float, left: float) -> String` returns:
    - "off" while `since < DRIVES_OFF`;
    - "fading_out" for the next `FADES`;
    - "pulling_in" while `left < PULLS_IN`;
    - "fading_in" for the `FADES` before that;
    - "dark" in between.
  - `static func RideView.darkness(since: float, left: float) -> float` is 0 in "off" and "pulling_in", 1 in "dark", and eased
    between.
  - `static func RideView.words(cab_key: String, riders: Array) -> Array[String]` gives:
    - for "out": ["Wal's Cabs. Next stop: Tallowwood.", "In the cab: " + TownWords.names(riders)];
    - for "home" and "last": ["Wal's Cabs. Back to the stop.", …].

    They're shown in pixel text while it's dark, and fade with it. The black covers the HUD and the strip, as the card did.
    News stays on top.
  - **`static func CabLook.poses(state: Dictionary, now: float, place: String) -> Array`** returns up to two poses
    `{at, facing, key}` for the place being drawn. Main has a second CabLook to draw the second one.
    - A leaving cab:
      - It speeds up to `Traffic.CRUISE` over about 1.5 s, then holds that speed.
      - At the stop it goes along the near lane, −x. It joins the lane only if `lane_is_clear` says so when it leaves. That
        choice is made once, keyed `leaving@<until>`; otherwise the cab keeps to the verge.
      - In town it goes +x along the street.
      - It stays drawn until it's out of sight: x < −30 at the stop, x > 66 in town. That's always at least
        `DRIVES_OFF + FADES`, so the rider's camera never loses it before the black.
    - An arriving cab:
      - Its pull-in starts `PULLS_IN + FADES` (3.8 s) before it arrives, at `Traffic.CRUISE`, and eases to a stop. That
        means `CabLook.IN_SIGHT := 3.8`.
      - At the stop it comes from about x 9.5 along the near lane, with Task 7's lane guard, to `STAND`. In town it comes
        from `RANK.x - 16` along the street at `RANK.y`, facing +x, to `RANK`.
      - If the stand or the rank is taken by a waiting cab when it arrives, it stops one length behind:
        `STAND + (3.5, 0)` at the stop, `RANK - (5.0, 0)` in town (5.0 so the cab behind can swing out clear of a parked
        cab). After dropping off, it drives on.
      - The `at` it's heading for is the one the view last saw, kept in the view.
    - **Parked at the rank (empty):** while anyone not riding is in town, and no cab is waiting at, arriving at or leaving
      the rank. A cab that's still pulling away has to be out of sight first.
    - The parked cab only appears when F at the rank works (`TownHands.by_the_rank` and `hop_in`). It's never drawn while a
      home or last cab is still going.
  - `static func Folks.show_ahead(where: String) -> void`:
    - sets `place` to `where`, re-runs `change(player)` for everyone and keeps me hidden;
    - Main then calls `show_place(where)`;
    - when `where` changes on arrival, `was == place`, so `_on_changed` doesn't redraw (no second fade, no jump);
    - if the host sends the rider somewhere else instead (`bring_everyone_home`), the mismatch redraws by itself;
    - while the rider is RIDING, the host drops the positions they send in the new place's coordinates
      (`_is_where_now`). That's expected, and it's tested.
  - `Session._hears_the_road`: a rider in any going cab, out, home or last, hears the road's traffic, so the highway they
    watch is alive.

Where each player is looking:
- **A rider:**
  - During "off" and "fading_out", the camera's eye is the drawn cab's spot, added to `Main._middle()` as
    `around.arrival.eye` is.
  - At the start of "dark", Main calls `Folks.show_ahead` with the destination (town for "out", the stop for "home" and
    "last"), and the stop's full redraw happens under black.
  - During "fading_in" and "pulling_in", the eye is the arriving cab.
  - On arrival they appear on their spot beside the cab.
- **Everyone else** sees the cab drive off, or arrive, in their own place: whole, at road speed, with no fade and no
  words.
- **The music:** the game's own music plays through the radio bus from the cab leaving until it arrives, as Task 7 did.
- **Clearing up:** losing the host, quitting to the title or a rider dropping out mid-ride clears the fade, the words, the
  second cab and the music (Task 7's `_put_cab_away`).
- **Going home** comes along the near lane from the land's east end, the way our side's traffic goes, as Task 7 does
  now. In the spec's words: the way our side's traffic goes (−x, past the land's west end; up and to the right at the
  starting view), which is the owner's "north".

- [ ] **Step 1: Write the failing tests**

```gdscript
func test_the_ride_goes_off_dark_and_pulls_in(t):
	t.eq(RideView.phase(0.5, 9.5), "off")
	t.eq(RideView.phase(3.4, 6.6), "fading_out")
	t.eq(RideView.phase(5.0, 5.0), "dark")
	t.eq(RideView.phase(6.6, 3.4), "fading_in")
	t.eq(RideView.phase(8.0, 2.0), "pulling_in")
	t.eq(RideView.darkness(5.0, 5.0), 1.0)
	t.eq(RideView.darkness(1.0, 9.0), 0.0)

func test_a_joiners_cab_moves_between_clock_changes(t):
	# A joiner's Main, no clock change for 0.5 s: the pulling-in cab's x still moves.
	# CabLook.view_now(state, 0.5) > CabLook.view_now(state, 0.0); the pose's x at 0.5 differs from at 0.0 by more than 1.0.

func test_the_cab_stays_in_sight_through_the_fades(t):
	# At since 3.5 (fading_out) the leaving cab is drawn; at left 3.5 (fading_in) the arriving cab is drawn, at both places.

func test_the_cab_drives_at_road_speed(t):
	# Sampled every 0.1 s: never faster than Traffic.CRUISE * 1.05, in town and at the stop.
	# For each pair of samples: t.ok(a.at.distance_to(b.at) / 0.1 <= Traffic.CRUISE * 1.05).

func test_the_cab_pulls_in_to_the_middle_of_town(t):
	# An out cab 2 s from arriving: on the street at y RANK.y, west of RANK, facing +x; at 0 s, at RANK.

func test_one_cab_at_the_rank_at_a_time(t):
	# Friends in town (parked cab) and an out cab arriving: never two poses within 2.0 of each other; the parked one isn't
	# drawn while the out cab's pull-in is on.
	# A home cab waiting at the rank while an out cab arrives: the arriving one stops at RANK - (3.5, 0).

func test_the_rider_sees_the_town_before_stepping_out(t):
	# In a real Main: Sam rides; in "dark" Main shows the town while Sam's where is RIDING; on arrival nothing redraws.

func test_friends_at_the_stop_see_no_fade(t):
	# Jo stays at the stop while Sam rides: Jo's darkness stays 0 the whole ride, and Jo sees the cab drive off.

func test_riders_hear_the_road(t):
	# Sam in a going out cab: _hears_the_road(Sam) is true.

func test_the_ride_words_fit(t):
	# Ten 16-letter names: the black's words fit at 1090×617.
```

And in `test_town_layout.gd`: no arrival spot within 0.4 of a post, none on a cell in front of a door, every two at least
`Taxi.LANDS_APART` apart, and the rank's box clear of the posts. In `test_taxi.gd`: ten riders arriving in town land on
ten different spots.

- [ ] **Step 2:** Run. Expect FAIL.
- [ ] **Step 3:** Implement, and delete RideCard.
- [ ] **Step 4:** Run `test_ride_view.gd`, `test_taxi_view.gd`, `test_town_layout.gd`, `test_town_view.gd`, `test_taxi.gd`
  and `test_session.gd`. Under the owner's rule there's no whole suite.
- [ ] **Step 5:** In a game window with the clock running, play a whole trip there and back. Take pictures of each phase, both
  ways:
  - the cab driving off up the highway;
  - the black with its words;
  - the cab pulling in on the main street;
  - the cab parked at the rank;
  - the cab pulling up at the stand at home.

  If a second game window can be joined in the try-out, also look at a joiner's view of the pull-in.
- [ ] **Step 6: Commit** "Town: the ride you can see: off up the highway, fade, and pull up in the middle of town".

---

### Task 11: Looking closer, and buying

**Files:**
- Create: `view/town/buy_card.gd` (`class_name BuyCard`), `view/town/town_hands.gd` (`class_name TownHands`).
- Modify: `view/main.gd`, `view/town/town_folk.gd` (price tags).
- Test: `tests/test_buy_card.gd`.

**Interfaces:**
- Consumes: `TownTrade.on_display`, `TownStock.ABOUT`, the `buy` request and its words (Task 8), `TownThingsLook` (Task 5).
- Produces:
  - **The displays:** each shows its item drawn by `TownThingsLook`, with a price tag over it: "$45", or "Sold".
  - **`TownHands.step(...)`:** in town, picks the display or the rank cab in front of me within `Homestead.REACH`.
    - The F hint: "[F] Look closer" or "[F] Hop in".
    - F on a display opens the BuyCard. F on the rank cab asks `taxi_hop_in`.
  - **`BuyCard`,** a pixel-text panel in the middle of the screen:
    - the item's icon, large;
    - its name;
    - Bert's things: its line ("Off a servo that shut in '78.");
    - the price;
    - "Fits in your bag", or "Comes on tomorrow's town pallet, free";
    - "You've got $230. Tonight's wages: $96." (money, and today's staff cost, `Staff.day_cost(state)`, as Y's Today tab shows it);
    - a one-off ends with "One of a kind. Bert won't see another.";
    - **Buy** and **Leave it**.
    - After a `FULL` answer, the Buy button becomes **Put it on the pallet**, which asks again with `deliver: true`.
    - Other answers show in the card's red line.

- [ ] **Step 1: Write the failing tests**

```gdscript
func test_card_reads_right(t):
	var lines := BuyCard.lines_for("find_bowser")
	t.eq(lines, ["Old bowser", "Off a servo that shut in '78.", "$150", "Comes on tomorrow's town pallet, free", "One of a kind. Bert won't see another."])

func test_card_shows_money_and_wages(t):
	t.eq(BuyCard.money_line(230, 96), "You've got $230. Tonight's wages: $96.")

func test_full_bag_turns_buy_into_pallet(t):
	t.eq(BuyCard.button_after(TownTrade.FULL), "Put it on the pallet")
```

- [ ] **Step 2:** Run. Expect FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run the tests and the whole suite. Expect PASS.
- [ ] **Step 5: In a game window, see it working:**
  - Buy a neon star (into the bar) and the bowser (to the pallet).
  - Ride home and set the star on a window ledge: it glows at night.
  - Next morning, open the town pallet and set the bowser down: its card says "Found by" the buyer.
  - Take pictures.
- [ ] **Step 6: Commit** "Town: look closer and buy it".

---

### Task 12: Ten friends, joining midway, old saves, and the record

**Files:**
- Test: `tests/test_town_together.gd` (two and three sessions via `playing_together.gd`).
- Modify: `view/around/around.gd` (`arrive()` says who's in town); `CHANGELOG.md` (under `## Next version`);
  `docs/game-plan.md` (Part 4: the stress test gains "five at the stop, five in town, host in town"; the playtest
  checklist gains "does one keen friend buy all the finds?").

**Interfaces:**
- Consumes: everything above.

- [ ] **Step 1: Write the failing tests**

```gdscript
func test_join_while_friends_in_town(t):
	# Host SAM and JO in town, cab waiting at the stand. KIM joins: arrives at a START_SPOT (where "stop"), state.taxi.out
	# is waiting in KIM's state, and around's news says "Sam and Jo are in town. Ring Wal's Cabs on your phone to join
	# them."
	...

func test_host_in_town_runs_the_stop(t):
	# Host in town, JO at the stop: drivers come, JO is served at the counter, and the clock runs.
	...

func test_two_pcs_see_the_same_town(t):
	# Both in town: each PC's Folks draws the other in town, at the same local spot within a step.
	...

func test_ten_in_town(t):
	# Ten players ride in one cab: all arrive in town at distinct ARRIVES spots, and one fare is paid.
	...

func test_rejoining_mid_ride(t):
	# JO drops out while riding, and rejoins before the ride ends: JO is at the stop, not pulled into town.
	...

func test_old_save_plays_the_same(t):
	# A state as saved before this step (no town, no where, no taxi) loads: state.town filled, everyone at the stop, no
	# taxi, and six phone orders still allowed.
	...
```

- [ ] **Step 2:** Run. Expect FAIL where Around has no line yet. The rest should pass.
- [ ] **Step 3:** Implement the joining line and the records.
  - **CHANGELOG** (owner's voice, Australian English):
    - "Ring Wal's Cabs on your phone and ride to Tallowwood with your mates."
    - "Lorna's Signs & Neon and Bert's Old Wares sell things you can't order."
    - "Small things come home in your bag, and big things come on the next morning's town pallet."
    - "Drivers ask who found the old bowser."
- [ ] **Step 4:** Run the whole suite. Expect PASS.
- [ ] **Step 5: Two game windows, two PCs' worth:**
  - Host plus one joiner on this PC, with the joiner's window at `--position 4640,90`.
  - **The host rides to town** while the joiner serves at the stop, then the host comes home.
  - Then the joiner rides while the host stays.
  - Check the notes, the "back from town" line, and the Taxi app's "In town" on both.
- [ ] **Step 6: Commit** "Town: tested with friends joining midway, and old saves".

---

## Later steps (outline only, planned when step 1 is played)

**Step 1 isn't released to players on its own.** Twelve finds are enough to test with, but a keen crew buys them in a
few evenings. It goes out with step 2 and its bigger pool.

**Step 2: Ray's, Col's and Dot's in person.**
- Three of the closed facades open, with insides and keepers (the phone's voices, now with faces).
- **What they sell:**
  - They sell their phone stock (`Pages.BUSINESSES[...].sells`) at the same prices, carried home in your bag. Phone stock
    never goes on the town pallet.
  - Their town-only things:
    - Ray's valve radio, as a radio with a look of its own.
    - Col's camp chair (a seat), bunting (string lights) and canvas awning (counts for nothing).
    - Dot's potted plants (planters).
  - The same counting rule as Task 2. The finds pool grows to about 20.
- **Shopkeepers remember orders** and name who placed them ("Your mate Jo got the radio off me"), moved here from step 3
  because it's about these three.
- **Checks for that step's reviewers:**
  - The $20 round trip beats express from Ray's or Col's ($35) and ties Dot's ($20), and beats standard whenever two
    shops are needed. Is going to town for phone stock then always the best way to buy? If so: carrying is limited to
    what fits in your bag, and town prices for phone stock could carry a small markup.

**Step 3: Townsfolk and the lived-in street.**
- About eight townsfolk from the livelier-people looks, in place of step 1's three still locals.
  - They walk, window-shop, chat in pairs and sit on benches.
  - They're simulated only while someone is in town, and sent only to PCs in town.
  - The number goes up only as far as testing on the slowest PC allows.
- Things on show around the street: bunting across it, a local in one of Col's chairs.
- The finds pool reaches 30.
- The stress test's "five at the stop, five in town" case runs here.

## Self-review notes

- **Spec coverage:** taxi (Tasks 6 and 7), street and look (Tasks 1, 4 and 5), Lorna's and Bert's (Tasks 2, 8, 9 and
  11), what town things do (Task 2), bringing it home and the free pallet (Task 8), everyone sees what came back (Task 10),
  while you're away and three states (Task 3), joining, leaving and saves (Tasks 3, 6 and 12), and finds noticed (Task
  10).
- **Left to later steps, as the spec orders:** Ray's, Col's and Dot's; townsfolk who move; things on show beyond the one
  neon window; and shopkeepers remembering orders.
- **Changed from the spec, recorded in its 19 December section:**
  - The radio mention of Bert's becomes a morning-card line.
  - "Who's in town" moves to the Taxi app.
- **Changed from the spec in review (19 December):**
  - The cab waits past the land's west end, not the east, where cars turn in.
  - A few still locals and two benches are on the street from step 1, so it isn't empty.
  - Step 1 isn't released on its own.
- **Drop first if over time:** drivers noticing finds (Task 10), then the locals (Task 4).
