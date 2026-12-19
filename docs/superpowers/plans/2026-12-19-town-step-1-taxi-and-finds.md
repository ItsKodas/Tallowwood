# Tallowwood, the town, step 1: Wal's Cabs, the main street, Lorna's and Bert's. Implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Anyone at the stop rings Wal's Cabs on the phone. Friends hop in, ride ten seconds together and step out on
Tallowwood's main street. In Lorna's Signs & Neon and Bert's Old Wares they find things you can't order: neon, painted
boards and one-off road-heritage finds. Small things come home in your bag; big things come on tomorrow's free town
pallet. The stop keeps running while you're away, everyone is home by about 5:15 pm, and friends at the stop see who went
and what came back.

**Architecture:**
- **One world, two places.** Each person gets `where`: `"stop"`, `"riding"` or `"town"`. Everyone connected stays `here`,
  so the clock never stops (`Homestead.tick` returns early when nobody is here, homestead.gd:2296). Only people at the
  stop count for anything at the stop (`Homestead.at_stop()`).
- **Far off in the host's eyes.** The host keeps town players at `Town.OFFSET` (1,000 cells along) plus their place in
  the town, and riders at `Town.RIDING`. Every reach, serving, pallet and blocking check is then simply too far, and the
  host refuses stop actions from anyone who isn't there.
- **Drawn in its own frame.** A PC whose player is in town hides the stop's world nodes and shows `TownView`. TownView
  draws the town at local cells 0..`Town.SIZE`, inside `Plot.SIZE`, so the indoor and roof shader maps (houses.gd:103-106,
  sized to `Plot.SIZE` from 0) still cover it. `Folks` is the one boundary: it adds or takes away `Town.OFFSET` between
  what's drawn and what's sent.
- **The town is fixed data** (`Town.layout()`) in the stop's own format (`floors`, `walls`, `roofs`, `builds`), never in
  the shared state. TownView draws it with its own `Houses` and `Builds`. Only the town's lasting facts are in state:
  `state.town` (Bert's shelves, who found what, today's trips).
- **The cab** is game-time data in `state.taxi`: one cab to town, one home. At the stop it's a parked `Traffic` vehicle
  of a new kind, `"taxi"`, as the ambulance waits (rescue.gd:89-151). At the town rank it's a prop that's always there.
- **Town things are ordinary items** with build kinds that carry `"item"` (as the radio and bell do, things.gd:171, 216),
  so they're set down at the stop from the hotbar. They have no price and aren't in `Things.GOODS`, so they can never be
  sold.

**Tech Stack:** Godot 4.8, GDScript, gl_compatibility. Tests run headless with `tests/run.gd`.

**Spec:** `docs/superpowers/specs/2026-12-16-town-design.md` (approved 16 December 2026). Read its new section,
"Settled on 19 December 2026": the owner's calls, and the parts that Business Management changes, win over older lines.
This plan is the spec's step 1, "first the taxi, a bare street, the sign writer and the second-hand shop, using today's
people". Steps 2 and 3 are outlined at the end.

**Depends on:** Business Management step 1 (`docs/superpowers/specs/2026-12-19-business-management-design.md`, branch
`claude/business-management`, not approved when this was written). The owner chose to build the town after it. If its
step 1 isn't on `main` when building starts, stop and ask the owner. This plan names what to check once it's in: the
Business app gone from the phone, `Staff.MOST` = 4, and how tills' lists choose what they may sell.

**Where to work:**
- A fresh worktree from `main`, made when building starts. Never commit to `main`, merge or push.
- Paths below are relative to the worktree's `game/` folder.
- Before the first run, write a git-excluded `game/override.cfg` with:
  - `[application] config/custom_user_dir_name="Godot/app_userdata/Plan Ahead town"`
  - `[debug] file_logging/enable_file_logging=false`
  - `[display] window/size/no_focus=true`
- Tests run from `game/`, always under `timeout`:
  `timeout 900 godot_console --headless --path . -s tests/run.gd -- res://tests/<file>.gd`.
  - After adding a `class_name`, first run `timeout 300 godot_console --headless --path . --import`.
  - The whole suite is the same command without the file. Run it before each task's commit.
- Game windows go on the side monitor: `--position 4640,90`.
- Commit the `.gd.uid` file Godot makes beside each new script.
- Reference photos never go in git.

## Global Constraints

- **The host decides everything.**
  - Requests go through `Session.ask` → `Homestead.request`.
  - State changes go through `change()` and the static `Homestead.apply`.
  - New news-only changes (`taxi`, `back_from_town`, `town_bought`) are change kinds `apply` ignores, as `delivered` is.
- **Three places, one word each:** `Town.STOP := "stop"`, `Town.RIDING := "riding"`, `Town.IN_TOWN := "town"`. A person
  with no `where` is at the stop.
- **Numbers (owner's or spec's unless marked):**
  - **Fare:** `Taxi.FARE := 10`, a cab each way however many are in it.
  - **When it runs:**
    - Ringing for town from `Taxi.RINGS_FROM := 8.5` until `Taxi.RINGS_UNTIL := 16.0`.
    - The last cab home, `Taxi.LAST_HOME := 17.0`, takes everyone still in town.
  - **Times, in game hours.** A game minute is a real second (`Day.SECONDS_AN_HOUR` 60), so they read as real seconds too:
    - `Taxi.COMES := 5.0 / 60.0`
    - `Taxi.WAITS := 30.0 / 60.0`
    - `Taxi.HOLDS := 15.0 / 60.0` for each "Coming!" (*my call*)
    - `Taxi.HOLDS_AT_MOST := 90.0 / 60.0` after it pulls up (*my call*)
    - `Taxi.WARNS := 10.0 / 60.0`
    - `Taxi.RIDE := 10.0 / 60.0`
    - `Taxi.LEAVES_BY := 16.25`: the latest a cab leaves for town, so nobody arrives after 4:35 pm (*my call*)
    - `Taxi.DROPS_OFF := 3.0 / 60.0`: how long the cab home stays at the stand once it has dropped people off (*my call*)
  - **Where the cab waits:** `Taxi.STAND := Vector2(Plot.SIZE.x + 1.0, Plot.LAYBY)`.
    - The cab is 3 tiles long, from x 87.5 to 90.5. Roadside spots stop at x 84 (`spots_for` clamps to 4..`SIZE.x`-4), and
      a car parked there ends at 85.5.
    - So it never takes a diner's spot, a bay or the truck's place (*my call*, from the spec's "verge at the end of your
      land").
  - **Shops:** open from `Town.OPENS := 9.0` to `Town.SHUTS := 17.0`.
  - **Bert's shelves:**
    - `TownStock.SHOWS := 6` on show at a time.
    - `TownStock.CHANGES_EVERY := 3` days, `TownStock.CHANGES := 2` swapped each time (spec: "a couple change every few
      days").
  - **The town pallet:**
    - It comes the next morning at `TownStock.PALLET_HOUR := 8.0`, free.
    - It's one order per day, up to `Pages.STACKS` (8).
    - It never counts towards `Pages.MOST_ORDERS`.
  - **Drivers noticing finds:** `Traffic.NOTICES_FIND := 0.35`, the chance a driver getting up remarks on a find near
    their seat instead of the usual remark (*my call*).
  - **Prices** are in Task 2's table, *my calls* for the balance reviewers.
- **The frame.**
  - `Town.SIZE := Vector2i(64, 40)` local cells.
  - The host's town is `Town.OFFSET := Vector2(1000.0, 0.0)` plus local.
  - Riders are kept at `Town.RIDING_SPOT := Vector2(-500.0, 0.0)`.
- **Town things count the same, and only once** (spec, "What town things do"):
  - A town build may carry `"counts_as"`: `"string_lights"`, `"lantern"` or `"planter"`, or nothing.
  - At most one town build counts near any seat: the nearest.
  - Nothing in town adds a kind to `Rest.WORTH`, draws a driver, changes patience or pay, or can be sold or promoted.
- **No real brands, places used respectfully.**
  - No peak names. The mile post says BRISBANE.
  - Town and shop names exactly: "Tallowwood", "Wal's Cabs", "Lorna's Signs & Neon", "Bert's Old Wares".
- **Words.**
  - Every word in the game is pixel text, in Australian English.
  - Nothing overflows at 1090×617.
  - The exact copy is in each task.
- **Saves.**
  - `SAVE_FORMAT` stays 4. New fields are filled in by `Homestead._init`, and old saves load with a fresh town.
  - Nobody is ever saved in town or riding.
  - `state.taxi` is emptied on load and at the end of the day.
  - `state.town` lasts.
- **Names.** Anything new holding a player's name goes into `People.rename`: `state.town.found[*].by`,
  `state.town.trips` keys, `state.taxi.*.by` and `riders`, and town orders' `buyers`. `test_rename`'s sweep must pass.
- **A stop nobody leaves plays exactly as before.** Every existing test passes unchanged, apart from tests that assert
  the full list of `Traffic.LENGTHS` keys or the phone's apps. Those gain `"taxi"` and the Taxi app.

## Review Focus

1. **A place message that arrives after the place changed.**
   - A friend's client sends one more stop position after the host has put them in the cab.
   - The host drops it, rather than clamping it into the wrong place, so nobody flashes at the stop or lands in town on
     the wrong tile.
   - Pinned in Task 3: `test_stale_place_is_dropped`.
2. **The day ends, the host saves or quits, or a friend drops out, with people in town or riding.**
   - Everyone is back at the stop, the cab is gone, and nobody is charged twice.
   - What they carried follows the usual rule for someone away.
   - Pinned in Task 3 (`test_saved_in_town_loads_at_stop`, `test_leaving_in_town`) and Task 4
     (`test_end_of_day_brings_everyone_home`).
3. **Money runs short.**
   - Ringing needs the fare.
   - The cab home never strands anyone: it takes what's there, down to nothing.
   - Pinned in Task 4: `test_home_fare_never_strands`.
4. **Two friends buy the same one-off find in the same tick.**
   - The first gets it. The second hears "Someone's just bought that." and isn't charged.
   - Pinned in Task 5: `test_one_find_two_buyers`.
5. **Joining midway while friends are in town, or while the cab waits.**
   - The joiner arrives at the stop.
   - They see the waiting cab and its prompt, and the note "Sam and Jo are in town. Ring Wal's Cabs on your phone to join
     them."
   - Pinned in Task 11: `test_join_while_friends_in_town`.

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
  - `Town.SHOPS := {"lornas": {name, short, rect: Rect2i, keeper: String, hello: String}, "berts": {...}}`.
  - `static func layout() -> Dictionary`, cached: `{floors, walls, roofs, builds, wild: {}, soil: {}, plans: {},
    wanted: {}, strings: {}}`. Builds are keyed from 1, their own numbering, never the stop's. Display builds carry
    `{"shop": key, "shows": item}` (Lorna's) or `{"shop": "berts", "slot": int}` (Bert's).
  - `static func blocked() -> Obstacles`, cached: `Plot.blocked(layout())`.
  - `static func to_sim(local: Vector2) -> Vector2` and `static func to_local(sim: Vector2) -> Vector2`.
  - `static func is_town_spot(sim: Vector2) -> bool`: within `Rect2(OFFSET, SIZE)`.
  - `static func clamp_town(sim: Vector2) -> Vector2`: into that rect.
  - `static func displays(shop: String) -> Array[int]`: ids of the display builds in that shop, in slot order for Bert's.
  - `static func shop_at(local: Vector2) -> String`: the shop whose rect holds that spot, or "".
  - `static func is_open(hour: float) -> bool`: `OPENS <= hour and hour < SHUTS`.

The look, within these rules:
- **The street:** one main street running along x.
  - Bitumen on rows y 18..23.
  - Concrete footpaths on y 16..17 (north) and y 24..25 (south). These are new floor pieces in `Things.PIECES`,
    `"footpath"` and `"bitumen"`, which nothing at the stop can build (no `"in"` menu entry).
- **Shopfronts on the north side** (spec: verandahs on timber posts, painted signs, big front windows, corrugated iron):
  - Their front walls run along y 16 with glass windows and a door.
  - Each has a verandah: roof cells over y 16..17 on a row of new `"verandah_post"` builds at y 17.
  - If `Roofs` won't roof cells with no walls around them, draw the verandah as a TownView prop instead, and say so in the
    task's report.
- **The two shops:**
  - **Lorna's:** `Rect2i(18, 8, 8, 8)`, keeper "Lorna", hello "Morning! Have a look around, love."
  - **Bert's:** `Rect2i(28, 7, 10, 9)`, keeper "Bert", hello "G'day. Everything's got a story. Ask me."
- **Other shopfronts are closed facades**, with no door that opens: a bank, a newsagent and a haberdasher at
  `Rect2i(4, 8, 12, 8)`, `Rect2i(40, 8, 8, 8)` and `Rect2i(50, 8, 10, 8)`.
  - The newsagent's window has a lit neon kookaburra (spec: "a neon sign in the window of a shopfront you can't go
    into").
  - Painted words on facades are pixel textures, never real brands.
  - Step 2 opens three of them as Ray's, Col's and Dot's, so keep their rects.
- **The south side:** a few closed buildings and two side lanes for looks.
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
	# From every arrival spot, a walker (Walking.step towards it, blocked by Town.blocked()) gets within Homestead.REACH of
	# the front of every display and both counters, through the shop's door.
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
  - Walls are edge pieces (`Edges.between`); floors are `{what, drew: "", built: ""}`.
  - Use `Pieces.goes_at` rules, but not `Plot.is_land`, because the town is never land.
  - Add the new pieces and builds to `Things` with no `"in"`, so build mode never offers them. The stop's
    `Things.BUILDS` checks must ignore any kind with `"town_only": true`.
- [ ] **Step 4:** Run `test_town_layout.gd` and the whole suite. Expect PASS, apart from the Bert/Lorna test until Task 2.
- [ ] **Step 5: Commit** "Town: Tallowwood's main street as fixed data, in its own frame".

---

### Task 2: What Lorna and Bert sell

**Files:**
- Create: `rules/town_stock.gd` (`class_name TownStock`).
- Modify: `rules/things.gd` (items and builds), `rules/rest.gd` (counts_as, one town thing a seat).
- Test: `tests/test_town_stock.gd`.

**Interfaces:**
- Produces:
  - `TownStock.LORNAS: Array[String]`: Lorna's items, in display order.
  - `TownStock.FINDS: Array[String]`: the 12 one-offs, pool order.
  - `TownStock.ORDINARY: Array[String]`: the 3 repeatable pieces.
  - `TownStock.ABOUT := {item: {price: int, line: String, the: String, big: bool}}`. `line` is the one line about where
    it came from (finds and ordinary only). `the` is "the old bowser".
  - `static func is_town(item: String) -> bool`
  - `static func is_big(item: String) -> bool`
  - `static func is_find(item: String) -> bool`
  - `static func shop_of(item: String) -> String`
  - `static func price(item: String) -> int`
  - Every town item is in `Things.ITEMS` with `"stack": 1` and `"tags": ["Town"]`.
  - Each has a build kind in `Things.BUILDS` with `"item": id`, `"town": true`, an optional `"counts_as"`, and seats or a
    light where the table says.
  - Town items join `Things.STORABLE` (they can be kept), never `Things.GOODS`.
  - `Rest.around()` returns at most one town build: the nearest, counted as its `counts_as`. Town builds with no
    `counts_as` aren't returned.

| Item id | Name | Shop | Price | Big | Counts as | Line |
|---|---|---|---|---|---|---|
| `neon_open` | Neon OPEN sign | Lorna's | 60 | no | string_lights | Lit while you're open, dark when you're shut. |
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
| `find_bus_bench` | Bus-stop bench | Bert's | 70 | yes | seat | Sat outside the general store till the bus stopped coming. |
| `find_drum_planter` | Oil-drum planter | Bert's | 50 | yes | planter | Painted by the kids at the old school in '83. |
| `find_kero_lamp` | Kerosene lamp | Bert's | 45 | no | lantern | Lit a farmhouse kitchen before the power came through. |
| `find_rail_lamp` | Railway lamp | Bert's | 55 | no | lantern | Swung on the platform when the line still ran to the coast. |
| `find_tractor_seat` | Tractor-seat stool | Bert's | 40 | no | seat | A dairy farmer's milking stool, made from his old tractor. |
| `find_cream_can` | Cream can | Bert's | 35 | no | – | Left at the farm gate for the cream truck every morning. |
| `find_road_map` | Framed road map | Bert's | 40 | no | – | The old highway before the motorway, from a servo window. |
| `find_servo_clock` | Servo clock | Bert's | 50 | no | – | Kept time over a counter for forty years. Still a bit slow. |
| `find_esky` | Old metal esky | Bert's | 35 | no | – | Went to every cricket match in the district. |
| `old_milk_crate` | Milk crate | Bert's | 10 | no | – | There's always one more milk crate. |
| `old_enamel_jug` | Enamel jug | Bert's | 15 | no | – | Chipped, but it pours. |
| `old_kero_tin` | Kero tin | Bert's | 10 | no | – | Empty. Bert checked. |

- "seat" means the build has `"seats"`, as the bench and stump do (things.gd:200, rest.gd:29 `SITS`). It adds a seat, not
  a `WORTH` kind.
- `neon_open` lights only while `state.is_closed` is false. The other neon and both lamps light at night, as the lantern
  does.
- `counts_as` adds nothing to `Rest.WORTH` and gives no `Rest.PRAISE` (nobody built it).

- [ ] **Step 1: Write the failing tests**

```gdscript
func test_town_things_can_never_be_sold(t):
	for item in TownStock.LORNAS + TownStock.FINDS + TownStock.ORDINARY:
		t.ok(not item in Things.GOODS, item)
		t.ok(not Things.ITEMS[item].has("price") and not Things.ITEMS[item].has("on_sign"), item)
		t.eq(Things.ITEMS[item].tags, ["Town"])
		t.ok(item in Things.STORABLE, item)
		t.eq(Things.BUILDS[item].item, item)  # a town item's build kind has the same id, as the radio's does

func test_twelve_finds_and_three_ordinary(t):
	t.eq(TownStock.FINDS.size(), 12)
	t.eq(TownStock.ORDINARY.size(), 3)
	for item in TownStock.FINDS + TownStock.ORDINARY:
		t.ok(TownStock.ABOUT[item].line != "", item)

func test_a_town_thing_counts_as_what_it_looks_like(t):
	# A bench and a neon star beside it, at night: the star counts as string_lights, 0.6.
	...
	t.near(Rest.score(state, seat, 21.0), 0.6, 0.001)

func test_only_one_town_thing_counts_near_a_seat(t):
	# A drum planter and a kero lamp near one bench, by day: only the nearer counts.
	...
	t.ok(Rest.score(state, seat, 12.0) < Rest.GOOD)

func test_town_things_alone_never_make_a_good_spot(t):
	# Every town build within reach of one seat, day and night: below Rest.GOOD.
	...

func test_boards_and_bowser_count_for_nothing(t):
	# Only a bowser and a WELCOME board near a seat: Rest.around is empty.
	...
```

- [ ] **Step 2:** Run. Expect FAIL.
- [ ] **Step 3: Implement.**
  - Add the items, builds, `TownStock` and the `Rest.around` rule.
  - Town builds are 1×1, apart from the bowser, the bus bench and the boards (2×1).
  - The neon goes on a wall or window ledge the way the radio rides a table: copy `wireless`'s `"rides"` rules.
- [ ] **Step 4:** Run `test_town_stock.gd`, `test_town_layout.gd` and the whole suite. Expect PASS.
- [ ] **Step 5:** **After Business Management:** find where a till's list takes items (its `till_sells` request). If it
  accepts anything outside `Things.GOODS` and the dishes, add `TownStock.is_town(item)` → refuse with "That's not for
  sale.", plus a test. The road sign's promoted things come from tills' lists, so that covers them too.
- [ ] **Step 6: Commit** "Town: Lorna's neon and boards, Bert's finds, counted as what they look like, once".

---

### Task 3: Where everyone is

**Files:**
- Modify: `sim/homestead.gd`, `net/session.gd`, `sim/traffic.gd` (listeners, queues), `rules/people.gd`.
- Test: `tests/test_where.gd`; existing `tests/test_rename.gd` extended.

**Interfaces:**
- Consumes: `Town` (Task 1).
- Produces:
  - `static func Homestead.where_of(in_state: Dictionary, name: String) -> String`, with "" read as `Town.STOP`.
  - `func Homestead.at_stop() -> Array`: names here and at the stop.
  - `func Homestead.in_town() -> Array`: names here, in town or riding.
  - `func Homestead.send_to(name: String, where: String, spot: Vector2) -> void`: sets
    `person.where = where`, `person.landed = spot` (sim coords), and `_spots[name] = spot`. Clients move their own figure
    to `landed` when their `where` changes. On the host, Session sets `_places[name].position` to `landed` when it hears
    that `person` change, so the next places broadcast is right.
  - `Homestead.ANYWHERE: Array[String]`: actions allowed from town or a cab.
  - `Homestead.AWAY := "You're not at the stop."` and `Homestead.IN_THE_CAB := "You're in the cab."`

Rules:
- **`at_stop()` replaces `people_here()` wherever the stop is meant:**
  - `more_hands()` (homestead.gd:2503)
  - `spots_here()` (:659)
  - the players passed to `crowd.players_at` (:2304-2308)
  - `Traffic._listeners` (traffic.gd:526) and the bell's "player behind the counter" (traffic.gd:404-408)
- **`people_here()` stays everywhere else:** the clock gate (:2296), sleep and fast-forward, `end_day`'s sore and
  passed-out (nobody is in town by then).
- **`ANYWHERE`:** `carry_move`, `carry_send`, `wear_pack`, `shift`, `light`, `order`, `cancel_order`, `zone`,
  `zone_paint`, `not_for_sale`, `put_in_zone`, `private`, `takes`, `paste_takes`, `keep`, `let_go`, `staff_set`,
  `drop_contact`, `ring`, `offer_work`, `parking`, `no_parking`, `chat_over`.
  - Phone and setup things only.
  - **After Business Management,** add its "from anywhere" requests (its Y screen's) to this list.
- **The gate in `_request`,** after the asleep check:
  - Someone in town may use `ANYWHERE` plus Task 4's and Task 5's town actions. Anything else gets `AWAY`.
  - A rider may use `ANYWHERE` plus `taxi_go` and `taxi_hop_out`. Anything else gets `IN_THE_CAB`.
- **Session's place messages:**
  - In `_hear_player`, a place is checked against the sender's `where`:
    - **At the stop:** clamp as now.
    - **In town:** drop it unless `Town.is_town_spot`, then `Town.clamp_town` it.
    - **Riding:** drop it.
  - The host's own `move()` follows the same rule.
  - A dropped place is not stood, and `player_moved` is not emitted for it.
- **Coming back:**
  - `_let_in` and `arrive` always set `where = STOP`.
  - A saved `_places` position that's in town or at `RIDING_SPOT` becomes the player's `START_SPOTS` spot.
  - `go_away` sets `where = STOP` (they're away, and back at the stop next time, without the fare home).
- **On load:** `Homestead._init` sets every person's `where` to `STOP`, erases `landed`, and empties `state.taxi`.

- [ ] **Step 1: Write the failing tests** (`extends "res://tests/helper.gd"` style, two players SAM and JO)

```gdscript
func test_friends_in_town_dont_make_the_stop_busier(t):
	land.send_to(JO, Town.IN_TOWN, Town.to_sim(Town.ARRIVES[1]))
	t.near(land.more_hands(), 1.0, 0.001)
	t.eq(land.at_stop(), [SAM])
	t.eq(land.people_here().size(), 2)

func test_the_clock_runs_with_everyone_in_town(t):
	for name in [SAM, JO]: land.send_to(name, Town.IN_TOWN, Town.to_sim(Town.ARRIVES[0]))
	var hour: float = land.state.hour
	land.tick(60.0)
	t.near(land.state.hour, hour + 1.0, 0.01)

func test_town_refuses_stop_actions(t):
	land.send_to(JO, Town.IN_TOWN, Town.to_sim(Town.ARRIVES[1]))
	t.eq(land.request(JO, "swing", {"slot": 0, "cells": []}), Homestead.AWAY)
	t.eq(land.request(JO, "order", {"from": "seeds", "goods": {"radish_seeds": 1}, "way": "standard"}), "")

func test_riders_refuse_stop_actions(t):
	land.send_to(JO, Town.RIDING, Town.RIDING_SPOT)
	t.eq(land.request(JO, "store", {"id": crate, "slot": 0, "many": 1}), Homestead.IN_THE_CAB)

func test_no_counter_is_served_from_town(t):
	# JO's town spot, minus OFFSET, is exactly behind the stop's counter: the bell still rings, and serve fails.
	...

func test_pallet_drops_where_a_town_friend_would_be(t):
	# A town spot whose local x, y equal a free roadside tile: Orders.place_by still uses that tile.
	...

func test_stale_place_is_dropped(t):
	# Two sessions (playing_together.gd): JO's client sends a stop place after the host put JO in the cab.
	# The host's spot for JO stays Town.RIDING_SPOT, and no player_moved is heard for it.
	...

func test_saved_in_town_loads_at_stop(t):
	# Save with JO in town and the cab waiting; load: JO's where is "stop", state.taxi is empty, JO's place is a START_SPOT.
	...

func test_leaving_in_town(t):
	# JO drops out in town: here false, where "stop". At day's end JO's carried things go to storage (report.stored_for).
	...
```

Extend `test_rename` so `state.town.found`, `state.town.trips`, `state.taxi` and a town order's `buyers` are all
renamed.

- [ ] **Step 2:** Run. Expect FAIL.
- [ ] **Step 3:** Implement the functions, the gate, the session rules and the rename entries.
- [ ] **Step 4:** Run `test_where.gd`, `test_rename.gd`, `test_session.gd` and the whole suite. Expect PASS.
- [ ] **Step 5: Commit** "Town: three places, and only the stop's people count at the stop".

---

### Task 4: Wal's Cabs

**Files:**
- Create: `sim/taxi.gd` (`class_name Taxi`, held by `Homestead` as `taxi`, stepped in `tick` after `phone`).
- Modify: `sim/homestead.gd` (requests, `_init`, `end_day`), `sim/traffic.gd` (`LENGTHS` gains `"taxi": 3.0` at the
  end, `AT_WORK` gains `"taxi"`).
- Test: `tests/test_taxi.gd`.

**Interfaces:**
- Consumes: `Homestead.send_to`, `at_stop`, `in_town` (Task 3); `Town` (Task 1).
- Produces:
  - **`state.taxi = {"out": cab, "home": cab}`**, each `{}` when there's none. A cab is
    `{by: String, doing: "coming"|"waiting"|"going", at: float, until: float, warned: bool, riders: Array}`.
    - `at` is `Pages.now()` when the cab arrives, or when the ride ends.
    - `until` is when it leaves.
    - `riders` are names, in the order they got in.
  - `Taxi.ring(name: String) -> String`: request `"ring_taxi"`, at the stop only.
  - `Taxi.hop_in(name: String) -> String`: request `"taxi_hop_in"`. At the stop, within `Homestead.REACH +
    Homestead.REACH_SLACK` of the cab at `STAND`. In town, near `Town.RANK`.
  - `Taxi.hop_out(name: String) -> String`: request `"taxi_hop_out"`, while the cab is waiting.
  - `Taxi.coming(name: String) -> String`: request `"taxi_coming"`, anyone at the stop while the out cab waits.
  - `Taxi.go(name: String) -> String`: request `"taxi_go"`. Only the cab's `by`, who must be in it.
  - `Taxi.step(seconds: float) -> void`
  - `static func Taxi.home_spot(i: int) -> Vector2`: the i-th landing spot on the verge beside the stand, inside the land.
  - `Taxi.who_is_in_town(in_state: Dictionary) -> Array` (static)
  - News changes:
    - `{"do": "taxi", "what": "coming"|"here"|"leaving"|"left"|"in_town"|"home", "by": name, "riders": [...]}`
    - `{"do": "taxi_cab", "cab": "out"|"home", "taxi": cab}`: the state change, applied as `state.taxi[cab] = taxi`.

The life of a cab to town:
1. **`ring`:**
   - Refused outside `RINGS_FROM..RINGS_UNTIL`: "Wal's runs to town from 8:30 am to 4 pm."
   - Refused while there's an out cab: "Wal's already on the way." or "Wal's cab is waiting by the road."
   - Refused when `state.money < FARE`: `Orders.TOO_DEAR`.
   - Refused while `awaits_start`.
   - Otherwise the out cab is `{by, doing: "coming", at: now + COMES}`, plus news `coming`.
   - It takes no contact slot and isn't the day's call (spec).
2. **Pulling up:** on ringing, `traffic.add(true, "taxi")` is merged to pull in at `STAND.x` (the ambulance's way,
   rescue.gd:89-101). When it parks, or at `at` if it's still short (then force-parked), the cab is `doing: "waiting"`,
   with `until = now + WAITS`, plus news `here`.
3. **While it waits:**
   - `hop_in` sends the person to `RIDING` at `RIDING_SPOT` and adds them to `riders`.
   - `hop_out` sends them back to the stop beside the stand.
   - `coming` sets `until = min(max(until, now + HOLDS), at + HOLDS_AT_MOST, LEAVES_BY)`.
   - `go` sets `until = now + WARNS` and `warned = true`, plus news `leaving`.
   - If `by` hops out, `by` passes to the first rider left.
4. **At `until`, with riders:**
   - The fare is paid (as `Orders._pay`).
   - The vehicle's `doing` becomes `Traffic.LEAVING`.
   - The cab is `doing: "going"`, `at = now + RIDE`, plus news `left`.
5. **At `until`, with none:** the vehicle leaves, the cab is emptied, and there's no fare.
6. **When the ride ends:**
   - Each rider is sent to `IN_TOWN` at `Town.to_sim(Town.ARRIVES[i])`, in rider order.
   - `state.town.trips[name] = {"carried": [], "coming": []}` for each rider.
   - The out cab is emptied, plus news `in_town`.

The cab home:
- `hop_in` in town makes the home cab `{by: first rider, doing: "waiting", until: now + WAITS}` if there's none.
  The same `hop_in`, `hop_out`, `go` and `coming` rules apply: town players press "Coming!" there.
- **At `until`:**
  - The fare is `mini(FARE, state.money)`, never below 0.
  - The cab is `going`, `at = now + RIDE`.
- **When the ride ends:**
  - Each rider is sent to `STOP` at `Taxi.home_spot(i)`: on the verge beside the stand, freed with `Walking.way_out`.
  - A `"taxi"` vehicle is added parked at the stand and leaves after `DROPS_OFF`.
  - News `home`, which Task 7 turns into "back from town".
- **At `LAST_HOME`:**
  - Everyone in town who isn't riding goes into a home cab that leaves at once, with news
    `{"what": "last", ...}`: "Better get you back before the trucks."
  - A home cab already waiting leaves now.
- **`end_day` and load:** anyone still riding or in town is sent to the stop at `home_spot`, the cab vehicle goes with
  the traffic, and `state.taxi` is emptied.

- [ ] **Step 1: Write the failing tests**

```gdscript
func test_ring_and_ride_to_town(t):
	land.state.hour = 9.0
	t.eq(land.request(SAM, "ring_taxi", {}), "")
	pass_time(6.0)  # this file's helper: land.tick(0.1) in a loop. COMES is five game minutes, five seconds at speed 1
	t.eq(land.state.taxi.out.doing, "waiting")
	t.ok(land.traffic.vehicles.any(func(v): return v.kind == "taxi" and v.doing == Traffic.PARKED))
	land.stand(SAM, Taxi.home_spot(0))
	t.eq(land.request(SAM, "taxi_hop_in", {}), "")
	t.eq(Homestead.where_of(land.state, SAM), Town.RIDING)
	var money: int = land.state.money
	t.eq(land.request(SAM, "taxi_go", {}), "")
	pass_time(11.0)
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

func test_coming_holds_it_but_not_forever(t):
	# Presses every 10 s: it leaves by HOLDS_AT_MOST after pulling up, and never after LEAVES_BY.
	...

func test_lets_go_warns_first(t):
	# After go, the cab leaves WARNS later, not at once. A friend who hops in during the warning rides too.
	...

func test_empty_cab_costs_nothing(t):
	...

func test_only_whoever_rang_says_go(t):
	t.eq(land.request(JO, "taxi_go", {}), Taxi.NOT_YOURS)
	# ...then SAM hops out, and JO, the first rider left, may.

func test_cab_home_from_the_rank(t):
	# Both in town: JO hops in at the rank, SAM presses coming, JO goes. After WARNS + RIDE, both are at the stop on the
	# verge, one fare is paid, and state.taxi.home is empty.
	...

func test_last_cab_home_takes_everyone(t):
	# 16:59 with SAM in town and JO riding home: at 17:00 SAM is put in a cab at once. By 17:15 both are at the stop.
	...

func test_home_fare_never_strands(t):
	land.change({"do": "money", "money": 4})
	# ...the cab home still goes, money ends at 0, never below.

func test_end_of_day_brings_everyone_home(t):
	# JO in town, SAM riding: end_day() sends both to the stop and empties state.taxi.
	...

func test_taxi_stand_never_takes_a_spot(t):
	# Every Traffic.spots_for() stop's car, parked, ends short of the cab's back at STAND.x - LENGTHS.taxi / 2.
	...
```

- [ ] **Step 2:** Run. Expect FAIL.
- [ ] **Step 3: Implement `sim/taxi.gd`.**
  - Messages: `NOT_RUNNING := "Wal's runs to town from 8:30 am to 4 pm."`, `ON_ITS_WAY := "Wal's already on the
    way."`, `WAITING := "Wal's cab is waiting by the road."`, `NOT_YOURS := "Whoever rang Wal says when to go."`,
    `NO_CAB := "There's no cab to get into."`, `TOO_FAR_CAB := Homestead.TOO_FAR`.
  - Requests in `_request`: `ring_taxi`, `taxi_hop_in`, `taxi_hop_out`, `taxi_coming`, `taxi_go`, all with no args.
  - Town players may use `taxi_hop_in`, `taxi_hop_out`, `taxi_coming` and `taxi_go`.
- [ ] **Step 4:** Run `test_taxi.gd`, `test_where.gd`, `test_traffic*.gd`, `test_rescue.gd` and the whole suite. Expect
  PASS.
- [ ] **Step 5: Commit** "Town: Wal's Cabs, $10 a cab each way, to town and home again".

---

### Task 5: Buying in town, and the town pallet

**Files:**
- Create: `sim/town_trade.gd` (`class_name TownTrade`, held by `Homestead` as `town_trade`).
- Modify: `sim/homestead.gd` (request `"buy"`; `_init` fills `state.town`), `rules/pages.gd` (a hidden `"town"`
  business), `sim/orders.gd` (town orders don't count or cancel), `view/panels/phone/delivery_app.gd` (skips hidden).
- Test: `tests/test_town_trade.gd`.

**Interfaces:**
- Consumes: `Town.layout()`, `Town.displays`, `TownStock` (Tasks 1-2); `where_of` (Task 3).
- Produces:
  - **`state.town = {shown: Array, found: {item: {by, day}}, changes_on: int, trips: {name: {carried: [items],
    coming: [items]}}}`.**
    - `shown` has `TownStock.SHOWS` entries, one per Bert's slot: a find or ordinary item, or "" for a sold slot until the
      next change.
  - `TownTrade.buy(name: String, display: int, deliver: bool) -> String`: request `"buy"` with
    `{"display": int, "deliver": bool}`.
  - `static func TownTrade.on_display(in_state: Dictionary, display: int) -> String`: the item there now, or "".
  - `Pages.BUSINESSES["town"] = {"name": "From town", "short": "Town", "hidden": true, "sells": {}, "standard":
    {"days": 1, "hour": TownStock.PALLET_HOUR, "fee": 0}, "express": {"days": 1, "hour": TownStock.PALLET_HOUR,
    "fee": 0}}`
  - Today's town order: `{from: "town", goods, paid, by: first buyer, buyers: [names], due, is_out: false}`. There's at
    most one with `from == "town"` and `due` tomorrow.
  - News: `{"do": "town_bought", "by": name, "item": item, "is_coming": bool}`.

`buy`, in order:
1. **The buyer:** must be in town. Otherwise `Homestead.AWAY`.
2. **The display:** `display` must be in `Town.layout().builds` as a display. Otherwise `NONSENSE`.
3. **Reach:** the buyer's local spot (`Town.to_local(spot)`) within `Homestead.REACH + REACH_SLACK` of it. Otherwise
   `Homestead.TOO_FAR`.
4. **Opening hours:** the shop is open, else "%s is shut. Opens at 9." with the keeper's name.
5. **Stock:** `on_display` isn't "". Otherwise `SOLD := "Someone's just bought that."`
6. **Money:** at least the price. Otherwise `Orders.TOO_DEAR`.
7. **Small, and not `deliver`:** `Carry.put`. If it doesn't fit, return
   `FULL := "No room in your bag. Put it on tomorrow's town pallet?"` without paying.
8. **Big, or `deliver`:** add it to today's town order, made if there's none. If that would pass `Pages.STACKS`, return
   `PALLET_FULL := "That's tomorrow's town pallet full. Come back another day."`
9. **Paying:** pay as `Orders._pay`.
   - A find goes into `found` with `{by: name, day}`, and its `shown` slot becomes "". Ordinary pieces stay shown.
   - Add it to `trips[name].carried` or `.coming`, plus `town_bought` news.
- **The pallet:**
  - `Orders.order` and `cancel` refuse `from == "town"` with `NONSENSE`.
  - `MOST_ORDERS` counts orders whose `from` isn't `"town"`.
  - `Orders.unload` copies `buyers` onto the pallet build as `from_town`.

- [ ] **Step 1: Write the failing tests**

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
	# SAM and JO both buy big things: one order, buyers [SAM, JO]. Unloaded, the pallet's from_town is [SAM, JO].
	...

func test_buying_from_the_stop_is_refused(t):
	t.eq(land.request(SAM, "buy", {"display": star, "deliver": false}), Homestead.AWAY)
```

- [ ] **Step 2:** Run. Expect FAIL.
- [ ] **Step 3:** Implement `TownTrade`, the hidden business and the order rules.
- [ ] **Step 4:** Run `test_town_trade.gd`, `test_orders*.gd`, `test_delivery*.gd` and the whole suite. Expect PASS.
- [ ] **Step 5: Commit** "Town: buy what you find, carry it home or get it on tomorrow's free town pallet".

---

### Task 6: Bert's shelves change, and never run dry

**Files:**
- Modify: `sim/town_trade.gd`, `sim/homestead.gd` (`end_day` calls `town_trade.morning()`; `_init` fills new and old
  saves).
- Test: `tests/test_berts.gd`.

**Interfaces:**
- Consumes: `state.town` (Task 5).
- Produces:
  - `TownTrade.morning() -> Array`: called in `end_day` before the report. Returns the finds newly on show.
  - `static func TownTrade.fresh_shelves(found: Dictionary, luck: RandomNumberGenerator) -> Array`: six slots for a new
    or old save.
  - The morning report gains `"at_berts": [items]` when anything new is on show.

Rules:
- **A new or old save:** `shown` = up to six unfound finds, from `TownStock.FINDS` in a shuffled order. Any slots left
  get ordinary pieces, in turn. `changes_on = day + CHANGES_EVERY`.
- **On `changes_on`:**
  - `CHANGES` slots are refilled with finds that are neither found nor shown. Sold ("") slots go first, then the
    longest-shown finds.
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
	# Days 1..3: no change. End of day 3: exactly 2 slots differ, and at_berts names them.
	...

func test_never_runs_dry(t):
	# Mark 11 of 12 found: the shelves show 1 find and 5 ordinary pieces. Mark all 12: 6 ordinary.
	...

func test_old_save_gets_fresh_shelves(t):
	# A state without "town": Homestead._init fills it, six on show, nothing found.
	...
```

- [ ] **Step 2:** Run. Expect FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run `test_berts.gd`, `test_town_trade.gd` and the whole suite. Expect PASS.
- [ ] **Step 5: Commit** "Town: Bert's shelves change every few days and fill with odds and ends".

---

### Task 7: Who went, what came back, and who found it

**Files:**
- Modify: `rules/rest.gd` (find remarks), `sim/traffic.gd` (`_get_up`), `view/main.gd` (`_on_changed` cases),
  `view/panels/morning_card.gd` (the Bert's line), the selection card text for town builds and town pallets.
- Create: `rules/town_words.gd` (`class_name TownWords`: every line below as a static function, so tests check text
  without a window).
- Test: `tests/test_town_words.gd`.

**Interfaces:**
- Consumes: the news from Tasks 4-6; `state.town.found`.
- Produces:
  - `static func TownWords.taxi(change: Dictionary, me: String) -> String`. Lines, with `%s` names joined by
    `TownWords.names()` ("Sam", "Sam and Jo", "Sam, Jo and Kim"):
    - `coming`: "%s rang Wal's Cabs. The cab's on its way."
    - `here`: "Wal's cab is here for town. Hop in?"
    - `leaving`: "Wal's leaving for town in 10 seconds."
    - `left`: "%s went to town."
    - `last`: "Better get you back before the trucks."
    - The rider's own `in_town` and `home` have no line: the ride card says it.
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
  - `static func Rest.find_remark(in_state: Dictionary, at: Vector2, luck: RandomNumberGenerator) -> String`:
    - For a finished find build within `Rest.WITHIN`, one of:
      - "Who found the {thing}?"
      - "{by} found the {thing}? Good eye."
      - "Haven't seen {thing_a} like that since I was a kid."
    - `{thing}` is `TownStock.ABOUT[item].the` without "the ". `thing_a` is "an old bowser".
    - "" when there's no find nearby.
- **In `_get_up`:** with chance `NOTICES_FIND`, a non-empty `find_remark` is said instead of `Rest.remark`. It adds
  nothing to `today.praised` (spec: a remark with no numbers behind it).
- **Where each line shows (Main `_on_changed`):**
  - `taxi` lines show through `around.news.say` to players at the stop. `here` lasts until the cab goes.
  - `back` shows to everyone at the stop.
  - The `delivered` line for `from == "town"` uses `TownWords.pallet(change.buyers)` + ". Click the pallet by the road
    to unpack it".

- [ ] **Step 1: Write the failing tests**

```gdscript
func test_names_read_naturally(t):
	t.eq(TownWords.names(["Sam"]), "Sam")
	t.eq(TownWords.names(["Sam", "Jo", "Kim"]), "Sam, Jo and Kim")

func test_back_from_town(t):
	t.eq(TownWords.back("Koda", {"carried": ["neon_star"], "coming": ["find_bowser"]}),
		"Koda's back from town with a neon star. An old bowser's coming tomorrow.")
	t.eq(TownWords.back("Koda", {"carried": [], "coming": []}), "Koda's back from town.")

func test_drivers_ask_who_found_it(t):
	# A finished find_bowser found by SAM beside a bench: find_remark is one of the three, with "old bowser" and "Sam".
	...

func test_finds_add_no_praise(t):
	# A visitor gets up beside the bowser 50 times: today.praised has no new entry for SAM from it.
	...

func test_every_town_line_fits(t):
	# Each line with the longest player name (Homestead.PLACE_LETTERS letters) fits News at 1090×617.
	...
```

- [ ] **Step 2:** Run. Expect FAIL.
- [ ] **Step 3:** Implement. The selection card shows `found_by` under a find's name, and `from_town` on a town pallet.
- [ ] **Step 4:** Run `test_town_words.gd`, `test_rest*.gd` and the whole suite. Expect PASS.
- [ ] **Step 5: Commit** "Town: who went, what came back, and drivers asking who found it".

---

### Task 8: The Taxi app, the cab and the prompts

**Files:**
- Create: `view/panels/phone/taxi_app.gd` (`class_name TaxiApp`), `view/town/taxi_prompt.gd` (`class_name TaxiPrompt`),
  `view/town/cab_panel.gd` (`class_name CabPanel`).
- Modify: `view/panels/phone/phone_panel.gd` (`APPS` gains `TAXI: {"name": "Taxi", "icon": "taxi"}`, a match arm),
  `view/screen/icon_pictures.gd` (a `taxi` icon), `view/vehicle_look.gd` (`_taxi` builder and constants),
  `view/main.gd`, `view/folks.gd` (riders aren't drawn).
- Test: `tests/test_taxi_view.gd`.

**Interfaces:**
- Consumes: `state.taxi`, `Taxi.who_is_in_town`, the requests (Task 4).
- Produces:
  - **The Taxi app:**
    - Top: "Wal's Cabs" and "To Tallowwood, $10 a cab."
    - One big button: **Ring Wal**, greyed with the reason when it can't (the request's own words).
    - The cab's state: "On its way", "Waiting by the road: 0:22", "On the road to town".
    - "In town: Sam, Jo", or "Nobody's in town." The spec put this on the Business app, which goes with Business
      Management.
  - **`TaxiPrompt`:** a small pixel-text strip over the hotbar for players at the stop while the out cab waits.
    - "Wal's cab is here for town. Hop in? 0:22" with a **Coming!** button, which sends `taxi_coming`.
    - The countdown is worked out from `state.hour` and `until` on each PC.
    - F at the cab is the usual hold-F hint: "[F] Hop in".
  - **`CabPanel`:** for riders while their cab waits, at the stop or at the rank.
    - "In Wal's cab: Sam, Jo. Leaving in 0:22", with **Let's go** (only for `by`) and **Hop out**.
    - After `go`: "Leaving now…" and no buttons.
  - **`VehicleLook._taxi`:** a cream sedan with a darker stripe and a roof light reading TAXI in pixel letters. No firm
    livery, no real brand.

- [ ] **Step 1: Write the failing tests** (panel logic as plain functions on each class)

```gdscript
func test_app_says_whats_happening(t):
	t.eq(TaxiApp.status({"out": {"doing": "waiting", "until": 9.5}, "home": {}}, 9.0 + 8.0 / 60.0), "Waiting by the road: 0:22")
	t.eq(TaxiApp.in_town_line(["Sam", "Jo"]), "In town: Sam and Jo")
	t.eq(TaxiApp.in_town_line([]), "Nobody's in town.")

func test_only_whoever_rang_sees_lets_go(t):
	t.ok(CabPanel.shows_go({"by": "Sam", "riders": ["Sam", "Jo"]}, "Sam"))
	t.ok(not CabPanel.shows_go({"by": "Sam", "riders": ["Sam", "Jo"]}, "Jo"))

func test_prompt_only_at_the_stop_while_it_waits(t):
	...
```

- [ ] **Step 2:** Run. Expect FAIL.
- [ ] **Step 3:** Implement.
  - **After Business Management,** confirm the phone has no Business app; if it still does, leave it be.
  - Riders aren't drawn on any PC: `Folks.change` skips `where != STOP` at the stop.
- [ ] **Step 4:** Run the test, the phone tests and the whole suite. Expect PASS.
- [ ] **Step 5: In a game window, see it working:**
  - Ring Wal, watch the cab pull up at the stand, and hop in.
  - See the panel, press Let's go, and see the cab drive off.
  - Take pictures with a try-out script in the scratchpad, as `characters-try_out.gd` in the notes folder does.
- [ ] **Step 6: Commit** "Town: ring Wal on the phone, hop in, and say when to go".

---

### Task 9: Going there: the ride, the town on screen, and walking in it

**Files:**
- Create:
  - `view/town/ride_card.gd` (`class_name RideCard`)
  - `view/town/town_view.gd` (`class_name TownView`, a Node3D)
  - `view/town/town_ground.gd` (`class_name TownGround`)
  - `view/town/keepers.gd` (`class_name Keepers`): Lorna and Bert behind their counters.
- Modify: `view/main.gd`, `view/folks.gd`, `view/hands.gd` (stands down in town), `view/radio/radios.gd` (stop radios
  silent in town).
- Test: `tests/test_town_view.gd`, a headless check of the logic. The picture is checked in a window.

**Interfaces:**
- Consumes: `Town` (Task 1), `where` and `landed` (Task 3), the cab (Task 4).
- Produces:
  - `Folks.place: String` (`Town.STOP` or `Town.IN_TOWN`).
  - `Folks.to_sent(spot: Vector2) -> Vector2` and `Folks.to_drawn(sim: Vector2) -> Vector2`, which add or take away
    `Town.OFFSET` in town.
  - `Folks.blocked()` returns `Town.blocked()` in town.
  - Folks draws only players whose `where` matches its `place`.
  - `Main.show_place(where: String) -> void`: the only way the screen switches.
    - **To `IN_TOWN`:**
      - `empty()`'s panel and build-mode closing.
      - Hide `Main._stop_world()`: `_wild, _fields, _builds, _strings, _houses, _wishes, _move_looks, _crosses,
        _highway, _no_parking, _car_parks, _land`.
      - Stop stepping them, and silence `_radios` and `_land_sounds`.
      - `town_view.show_town(local_spot, facing)`.
    - **To `STOP`:** the reverse, then `_houses.show_all(Session.state)` to put the stop's indoor and roof maps back.
  - `Main._on_changed` still applies every change to the hidden stop, so coming home needs no rejoin.
  - `TownView`:
    - `show_town(at: Vector2, facing: float)`, `hide_town()` and `step(seconds, hour)`.
    - Its own `Houses` (with `show_all(Town.layout())`), `Builds` (`show_all(Town.layout().builds)`), `TownGround`, and its
      own `Hiding` made as Main makes it, so shop insides show when you walk in.
    - The rank cab as a parked `VehicleLook` of kind `"taxi"`, and the TALLOWWOOD sign.
    - Price tags over displays: "$45", or "Sold".
    - The item on each display, drawn with its build look (Task 10).
  - `RideCard`: full screen, about 10 s, shown while `where == RIDING` and the cab is `going`.
    - A dithered dusk-palette scene: gum trunks sliding past in two layers, the TALLOWWOOD sign passing near the end of
      the ride to town, and a line of pixel text, "Wal's Cabs. Next stop: Tallowwood." (home: "Wal's Cabs. Back to the
      stop.").
    - The game's own music plays through `Music` at the radio's level while it shows. The driver isn't seen.
    - It closes when `where` becomes `IN_TOWN` or `STOP`, and `show_place` runs under it.
  - **In town, Hands stands down.** Tools, swinging, build mode (B), the map (M), crafting (C), storage panels and the
    Last Table are off, with `Homestead.AWAY` as the hint where a key is pressed. Walking, the phone, the backpack (I),
    Esc and F still work. F is Task 10's.
  - **Keepers:**
    - Two `Person` figures in fixed looks of the existing kinds (no new art), standing behind their counters.
    - They face whoever is nearest.
    - Their hello (Task 1) is said over their head once per visit, when you walk in.

- [ ] **Step 1: Write the failing tests**

```gdscript
func test_folks_sends_town_spots_far_off(t):
	var folks := Folks.new()
	folks.place = Town.IN_TOWN
	t.eq(folks.to_sent(Vector2(20.0, 17.0)), Town.to_sim(Vector2(20.0, 17.0)))
	t.eq(folks.to_drawn(Town.to_sim(Vector2(20.0, 17.0))), Vector2(20.0, 17.0))
	folks.free()

func test_folks_draws_only_my_place(t):
	# JO in town, SAM at the stop: a Folks in town draws JO, and one at the stop draws SAM.
	...

func test_hands_stand_down_in_town(t):
	# A swing or a build key in town asks nothing of the session.
	...
```

- [ ] **Step 2:** Run. Expect FAIL.
- [ ] **Step 3:** Implement.
  - TownView uses the same lamp and string-light globals as the stop (`LampList.show`, `StringList.show`), set from the
    town's lights while it's showing.
  - On the way home, `show_place(STOP)` runs under the ride card, so the stop's own lights come back.
- [ ] **Step 4:** Run `test_town_view.gd`, `test_folks*.gd`, `test_hands*.gd` and the whole suite. Expect PASS.
- [ ] **Step 5: In a game window, see it working:**
  - Ride to town and walk the street: verandahs, shop windows, the TALLOWWOOD sign and the rank cab.
  - Go into Lorna's and Bert's: their insides show and the keepers say hello.
  - Ride home, and see the stop exactly as it was, with the clock still moving.
  - Take pictures at dusk light and midday.
- [ ] **Step 6: Commit** "Town: ride to Tallowwood, walk the main street, and come home".

---

### Task 10: Looking closer, buying, and the things themselves

**Files:**
- Create: `view/town/buy_card.gd` (`class_name BuyCard`), `view/town/town_hands.gd` (`class_name TownHands`),
  `view/town/town_things_look.gd` (`class_name TownThingsLook`).
- Modify: `view/build_look.gd` (town builds draw through `TownThingsLook`), `view/builds.gd` (town lights: neon glow and
  lamps), `view/screen/icon_pictures.gd` (an icon for each town item), `view/main.gd`.
- Test: `tests/test_buy_card.gd`, `tests/test_town_looks.gd`.

**Interfaces:**
- Consumes: `TownTrade.on_display`, `TownStock.ABOUT`, the `buy` request and its words (Task 5).
- Produces:
  - **`TownHands.step(...)`:** in town, picks the display, cab or keeper in front of me within `Homestead.REACH`.
    - The F hint: "[F] Look closer", "[F] Hop in" or "[F] Say g'day".
    - F on a display opens the BuyCard. F on the rank cab asks `taxi_hop_in`. F on a keeper says their hello again.
  - **`BuyCard`,** a pixel-text panel in the middle of the screen:
    - the item's icon, large;
    - its name;
    - Bert's things: its line ("Off a servo that shut in '78.");
    - the price;
    - "Fits in your bag", or "Comes on tomorrow's town pallet, free";
    - **Buy** and **Leave it**.
    - After a `FULL` answer, the Buy button becomes **Put it on the pallet**, which asks again with `deliver: true`.
    - Other answers show in the card's red line.
    - A one-off ends with "One of a kind. Once it's gone, it's gone."
  - **`TownThingsLook.make(item: String) -> Node3D`:** each of the 23 town items in the One Dusk look (low-poly, drawn at
    low resolution, dithered). The same model is used on Bert's display and at the stop.
    - Neon is emissive tube shapes on a dark backing, pink or blue.
    - The boards are painted timber on two legs.
    - The bowser is a tall rounded pump with a glass globe.
    - Lamps carry a warm light at night.

- [ ] **Step 1: Write the failing tests**

```gdscript
func test_card_reads_right(t):
	var lines := BuyCard.lines_for("find_bowser")
	t.eq(lines, ["Old bowser", "Off a servo that shut in '78.", "$150", "Comes on tomorrow's town pallet, free", "One of a kind. Once it's gone, it's gone."])

func test_full_bag_turns_buy_into_pallet(t):
	t.eq(BuyCard.button_after(TownTrade.FULL), "Put it on the pallet")

func test_every_town_item_has_a_look_and_icon(t):
	for item in TownStock.LORNAS + TownStock.FINDS + TownStock.ORDINARY:
		var node := TownThingsLook.make(item)
		t.ok(node != null and node.get_child_count() > 0, item)
		node.free()
		t.ok(IconPictures.has(item), item)
```

- [ ] **Step 2:** Run. Expect FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run the tests and the whole suite. Expect PASS.
- [ ] **Step 5: In a game window, see it working:**
  - Buy a neon star (into the bar) and the bowser (to the pallet).
  - Ride home and set the star on a window ledge: it glows at night.
  - Next morning, open the town pallet and set the bowser down: its card says "Found by" the buyer.
  - Take pictures of every item at the stop and on Bert's shelves.
  - Show the owner the pictures before the task counts as done.
- [ ] **Step 6: Commit** "Town: look closer, buy it, and see it at the stop".

---

### Task 11: Ten friends, joining midway, old saves, and the record

**Files:**
- Test: `tests/test_town_together.gd` (two and three sessions via `playing_together.gd`).
- Modify: `view/around/around.gd` (`arrive()` says who's in town); `CHANGELOG.md`; `docs/game-plan.md` (Part 4: the
  stress test gains "five at the stop, five in town, host in town").

**Interfaces:**
- Consumes: everything above.

- [ ] **Step 1: Write the failing tests**

```gdscript
func test_join_while_friends_in_town(t):
	# Host SAM and JO in town, cab waiting at the stand. KIM joins: arrives at a START_SPOT (where "stop"), sees the
	# waiting cab in traffic, and around's news says "Sam and Jo are in town. Ring Wal's Cabs on your phone to join them."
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

func test_old_save_plays_the_same(t):
	# A state as saved before this step (no town, no where, no taxi) loads: state.town filled, everyone at the stop, no taxi,
	# and six phone orders still allowed.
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
  - One rides to town while the other serves at the stop, then the rider comes home.
  - Check the notes, the "back from town" line, and the Taxi app's "In town" on both.
- [ ] **Step 6: Commit** "Town: tested with friends joining midway, and old saves".

---

## Later steps (outline only, planned when step 1 is played)

**Step 2: Ray's, Col's and Dot's in person.**
- Three of the closed facades open, with insides and keepers (the phone's voices, now with faces).
- **What they sell:**
  - They sell their phone stock (`Pages.BUSINESSES[...].sells`) at the same prices, carried home with no fee.
  - Their town-only things:
    - Ray's valve radio, as a radio with a look of its own.
    - Col's camp chair (a seat), bunting (string lights) and canvas awning (counts for nothing).
    - Dot's potted plants (planters).
  - At most one counts near a seat, as in Task 2. The finds pool grows to about 20.
- **Checks for that step's reviewers:**
  - Phone things bought in town never go on the town pallet. They all fit a bag, so the town is never the free way
    round the 8-stack pallet.
  - The delivery-fee saving against the $20 round trip: going alone saves at most $38 over three shops, so it pays only
    when you go for finds too.

**Step 3: Townsfolk and the lived-in street.**
- About eight townsfolk from the livelier-people looks.
  - They walk, window-shop, chat in pairs and sit on benches.
  - They're simulated only while someone is in town, and sent only to PCs in town.
  - The number goes up only as far as testing on the slowest PC allows.
- Things on show around the street: bunting across it, a local in one of Col's chairs.
- Shopkeepers remember orders and name who placed them ("Your mate Jo got the radio off me").
- The finds pool reaches 30.
- The stress test's "five at the stop, five in town" case runs here.

## Self-review notes

- **Spec coverage:** taxi (Task 4), street and look (Tasks 1 and 9), Lorna's and Bert's (Tasks 2, 5, 6 and 10), what town
  things do (Task 2), bringing it home and the free pallet (Task 5), everyone sees what came back (Task 7), while you're
  away and three states (Task 3), joining, leaving and saves (Tasks 3 and 11), and finds noticed (Task 7).
- **Left to later steps, as the spec orders:** Ray's, Col's and Dot's; townsfolk; things on show beyond the one neon
  window; and shopkeepers remembering orders.
- **Changed from the spec, recorded in its 19 December section:**
  - The radio mention of Bert's becomes a morning-card line.
  - "Who's in town" moves to the Taxi app.
