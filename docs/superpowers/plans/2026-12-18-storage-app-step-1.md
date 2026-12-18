# The Storage App, Step 1 (tags, the sideways phone, storage setups): Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Every item has tags; a Storage app turns the phone sideways to show the plot from above, where anyone can see
what each storage holds and set what it takes (by tag or single item, one or many at once, with copy and paste); and
setups stop players putting in what doesn't belong.

**Architecture:**
- Tags live on `Things.ITEMS` as `tags`. A new `rules/storing.gd` (`class_name Storing`) holds every rule about setups:
  which tags a kind of storage could hold, whether a build wants an item, and how a tag click changes a setup. Host,
  views and tests all use it.
- A setup is an optional `takes: {"tags": [...], "items": [...], "by": name}` on a storage build. No `takes` means
  Anything. Two host requests change it: `takes` (one tag or item on or off, on a chunk of ids) and `paste_takes`.
- The phone gets a fifth app, `StorageApp`, with a `StorageMap` (a `MapView`, as `ParkingMap` is) and a side panel.
  `PhonePanel` turns sideways for it.

**Tech Stack:** Godot 4.8, GDScript. Tests use the project's own runner (`tests/run.gd`; `tests/helper.gd` for land
tests, `tests/kitchen_land.gd` for kitchens).

**Spec:** `docs/superpowers/specs/2026-12-18-storage-app-and-zones-design.md`, the sections "Tags" and "The Storage app
(step 1)". Approved by the owner on 18 December 2026. Steps 2 (zones) and 3 (staff carrying) get plans of their own
once this is in the game.

## Global Constraints

- Pixel text everywhere; nothing overflows at a 1090x617 window. No he, she, they or them for a person in game text.
- The host is authoritative: clients only `Session.ask` and draw from changes. Every change carries `by` where a person
  made it.
- Old saves keep loading. A save with no `takes` anywhere loads unchanged.
- Requests stay under 2048 bytes: at most `Storing.MOST_AT_ONCE := 120` ids a request (as `Carpentry.MOST_IN_A_MARK`).
- Tags, exactly (the spec's table): Raw: wood, sticks, stone, gravel, grass, flowers. Wood: wood, sticks, planks.
  Stone: stone, gravel, bricks. Building: wood, sticks, planks, stone, gravel, bricks, glass, grass. Farming: the six
  seeds, hoe, watering can. Produce: radishes, lettuces, tomatoes, strawberries, pumpkins, pineapples. Food: the six
  produce, loaves, wraps. Meal: garden_salad, salad_sandwich, pumpkin_wrap, fruit_cup. Gear: flashlight, wireless,
  bell, small_pack, day_pack, hiking_pack, hoe, watering_can.
- The sideways phone fills `Vector2(0.85, 0.8)` of the window (about 926x494 at 1090x617), turning in about 0.25 s,
  eased, no bounce. Every other app stays upright.
- Words, exactly: app name "Storage"; "Anything"; "+ Item"; "Only this"; "Copy"; "Paste"; "%d picked"; "%d can't take
  %s"; "Takes: %s"; "Set up"; refusal `Homestead.WONT_TAKE` ("That doesn't go in here.").
- Run tests from `game/`: `APPDATA=<scratch> godot_console --headless --path . --audio-driver Dummy -s tests/run.gd --
  res://tests/<file>.gd 300`. The full suite (`-- res://tests 1500`) takes 15–20 minutes: run it in the background.
- Test windows open with `--position 4640,90` and the untracked `game/override.cfg` (`window/size/no_focus=true`); test
  saves use their own `Session.folder`. Close any Godot you start by its process id.
- Add a CHANGELOG line under "Next version".

## Review Focus

1. **A setup on storage that's then taken down, moved or replaced** (a crate swapped for shelves): the `takes` goes with
   the build and nothing else reads a stale id. Test: `test_takes_follows_a_moved_crate_and_goes_with_it` in Task 2.
2. **A garbled or hostile request** (a tag that isn't one, an item that isn't storable, 500 ids, ids that are walls or
   piles, `is_on` as a string, a paste with a `by`): refused or cleaned, and nothing reaches the state. Test:
   `test_bad_takes_requests_are_refused` in Task 2.
3. **Storage set up so nothing matches what's being put away automatically** (every crate Food, then a wall comes down
   or a bench finishes planks): it still goes into storage as today, and nothing fails with "no room". Test:
   `test_put_away_falls_back_to_any_storage` in Task 4.
4. **A friend changes the same storage while I have it picked**: my panel shows their change at once and my next chip
   click adds or removes only my tag. Test: `test_panel_follows_a_friends_change` in Task 7.
5. **The window resized, or the smallest window, while the phone is sideways**: it refits to 85% by 80% and nothing in
   the side panel spills out. Test: `test_sideways_phone_fits_the_smallest_window` in Task 5.

---

### Task 1: Tags and the rules of setups

**Files:**
- Create: `game/rules/storing.gd`
- Modify: `game/rules/things.gd` (add `"tags"` to every entry in `ITEMS` that is in `STORABLE` or `Dishes.ALL`)
- Test: `game/tests/test_storing.gd`

**Interfaces:**
- Produces, in `class_name Storing`:
  - `const TAGS := ["Raw", "Wood", "Stone", "Building", "Farming", "Produce", "Food", "Meal", "Gear"]`,
    `const MOST_AT_ONCE := 120`.
  - `static func tags_of(item: String) -> Array` (from `Things.ITEMS[item].tags`, `[]` for unknown).
  - `static func items_for(what: String) -> Array`: `Things.BUILDS[what].get("only", Things.STORABLE)`, in that order
    (so a fridge gives the four dishes).
  - `static func tags_for(what: String) -> Array`: tags in `TAGS` order with at least one item in `items_for(what)`.
  - `static func can_set(what: String) -> bool`: storage that's built (`"in": "Storage"` or a fridge), not loose, not a
    stockpile.
  - `static func wants(build: Dictionary, item: String) -> bool`: `Homestead.takes(build.what, item)` and (no `takes`,
    or the item is in `takes.items`, or any of its tags is in `takes.tags`).
  - `static func is_set_for(build: Dictionary, item: String) -> bool`: it has a `takes` and `wants` the item (a setup
    chosen for it, not Anything).
  - `static func strays(build: Dictionary) -> Array`: items in its slots it doesn't want (fridges: always `[]`).
  - `static func toggled(build: Dictionary, tag: String, item: String, is_on: bool) -> Variant`: the new `takes`
    (without `by`), or `null` for Anything. Exactly one of `tag`/`item` is non-empty. A tag or item the kind can't hold
    returns the build's current `takes` unchanged. Empty tags and items means `null`.
  - `static func cleaned(takes: Variant, what: String) -> Variant`: a pasted setup with only tags in `tags_for(what)`
    and items in `items_for(what)` kept, `by` dropped; `null` if nothing is left, `takes` isn't a dictionary, or its
    `tags` or `items` isn't an Array (a String `"Food"` must not be walked letter by letter).
  - `static func is_sound(takes: Variant) -> bool`: for save checks: absent/`null`, or a dictionary of `tags` (strings
    in `TAGS`), `items` (strings in `ITEMS`) and an optional `by` string.

- [ ] **Step 1: Write the failing tests** in `test_storing.gd`:
  - `test_every_storable_item_and_dish_has_known_tags`: for each item in `Things.STORABLE + Dishes.ALL`,
    `Storing.tags_of(item)` is non-empty and every tag is in `Storing.TAGS`.
  - `test_tags_match_the_spec`: `tags_of("planks") == ["Wood", "Building"]`, `tags_of("hoe") == ["Farming", "Gear"]`,
    `tags_of("tomatoes") == ["Produce", "Food"]`, `tags_of("loaves") == ["Food"]`, `tags_of("grass") == ["Raw",
    "Building"]`, `tags_of("garden_salad") == ["Meal"]`.
  - `test_what_each_kind_can_hold`: `tags_for("wood_rack") == ["Raw", "Wood", "Building"]`;
    `tags_for("bay") == ["Raw", "Stone", "Building"]`; `tags_for("fridge") == ["Meal"]`;
    `tags_for("crate") == Storing.TAGS` minus `"Meal"`; `can_set("wood_stockpile") == false`;
    `can_set("pile") == false`; `can_set("crate") == true`; `can_set("fridge") == true`.
  - `test_wants`: a crate with no `takes` wants wood; with `{"tags": ["Food"], "items": []}` wants tomatoes and loaves
    and not wood; with `{"tags": [], "items": ["wood"]}` wants wood and not sticks.
  - `test_toggled`: Food on a bare crate gives `{"tags": ["Food"], "items": []}`; Food off that gives `null`; Wood on a
    fridge returns its `takes` unchanged; item `"tomatoes"` on gives `{"tags": [], "items": ["tomatoes"]}`.
  - `test_cleaned_and_sound`: `cleaned({"tags": ["Food", "Wood"], "items": ["tomatoes"], "by": "X"}, "wood_rack")
    == {"tags": ["Wood"], "items": []}`; `cleaned({"tags": "Food", "items": 3}, "crate") == null`;
    `is_sound({"tags": ["Nope"], "items": []}) == false`; `is_sound(null)`.
- [ ] **Step 2: Run** `-- res://tests/test_storing.gd 300`. Expected: FAIL (`Storing` not found).
- [ ] **Step 3: Add the tags to `Things.ITEMS` and write `rules/storing.gd`** with the interface above.
- [ ] **Step 4: Run the test file.** Expected: PASS.
- [ ] **Step 5: Commit** "Storage: every item has tags, and the rules of what storage takes".

### Task 2: Setups on the host, in saves and for joiners

**Files:**
- Modify: `game/sim/homestead.gd` (request dispatch near line 690; new `_set_takes` and `_paste_takes`)
- Modify: `game/net/session.gd:736` (save check)
- Test: `game/tests/test_storing_land.gd` (extends `res://tests/helper.gd`)

**Interfaces:**
- Consumes: `Storing.toggled`, `Storing.cleaned`, `Storing.can_set`, `Storing.is_sound`, `Storing.MOST_AT_ONCE`.
- Produces requests (both via `Session.ask`):
  - `"takes"` `{"ids": Array[int], "tag": String, "item": String, "is_on": bool}`.
  - `"paste_takes"` `{"ids": Array[int], "takes": Dictionary or null}`.
  Each id that `can_set` and whose setup changes gets one `set_build(id, {"takes": ...})` change, with `by` set to the
  asker inside `takes`; Anything erases the key (`set_build` merges, so write a `"build"` change with the key removed).
  Ids that can't be set are skipped silently. Neither needs reach: anyone, anywhere. Every id must be an int (as the
  mark request checks, homestead.gd near 732) and there are at most `MOST_AT_ONCE`; `_are` can't say "Dictionary or
  null", so `paste_takes` checks `takes` by hand and runs it through `Storing.cleaned`.

- [ ] **Step 1: Write the failing tests:**
  - `test_one_tag_on_many_crates`: two crates and a fridge; `takes` Food on all three; both crates have
    `{"tags": ["Food"], "items": [], "by": SAM}`, the fridge has no `takes`.
  - `test_two_friends_tags_both_stay`: Sam turns Food on, Jo turns Wood on, on the same crate: it takes both.
  - `test_paste_replaces_and_anything_clears`: paste `{"tags": ["Wood"], "items": []}`, then paste `null` erases
    `takes`.
  - `test_takes_follows_a_moved_crate_and_goes_with_it` (Review Focus 1): set Food, move the crate with the existing
    move request: still Food; take it down: no build, no error.
  - `test_bad_takes_requests_are_refused` (Review Focus 2): a tag `"Nope"`, an item `"axe"`, 121 ids, `is_on` as
    `"yes"`, a wall's id, a pile's id, a paste carrying `"by": "Jo"` from Sam: state unchanged where refused, and the
    pasted `by` is Sam's.
  - `test_the_largest_paste_fits_a_request`: 120 ids, every tag and every storable item: `Messages.fits` is true for
    the `paste_takes` request (`Session.ask` drops one that doesn't, silently).
  - `test_a_save_with_takes_loads_and_checks`: a state with `takes` passes `Session`'s save check; one with
    `{"tags": ["Nope"]}` fails it; an old save with none loads.
- [ ] **Step 2: Run** `-- res://tests/test_storing_land.gd 300`. Expected: FAIL.
- [ ] **Step 3: Implement** `_set_takes(name: String, ids: Array, tag: String, item: String, is_on: bool) -> String` and
  `_paste_takes(name: String, ids: Array, takes: Variant) -> String` in `homestead.gd`; validate with `_are` and the
  limits; add `Storing.is_sound(build.get("takes"))` to the save check.
- [ ] **Step 4: Run the test file.** Expected: PASS.
- [ ] **Step 5: Commit** "Storage: anyone can set what storage takes, one tag at a time or by pasting".

### Task 3: Putting in by hand follows setups

**Files:**
- Modify: `game/sim/homestead.gd` (`_store` near 1710, `puts_in` near 1801, so `after_putting_in` and `_store_all`
  follow)
- Modify: `game/sim/kitchen.gd` (`put_plates`, line 182)
- Test: `game/tests/test_storing_land.gd`

**Interfaces:**
- Consumes: `Storing.wants`.
- Changes: `_store` and `puts_in` use `Storing.wants(build, item)` instead of `takes(build.what, item)`.
  `Kitchen.put_plates` puts in only dishes the fridge wants; it returns `Homestead.WONT_TAKE` only when the setup
  refused something and nothing went in (a full fridge or empty hands keep today's answers). `_store_all`, when
  everything carried was refused by the setup, returns `WONT_TAKE` instead of `NOTHING_TO_STORE`.

- [ ] **Step 1: Write the failing tests:**
  - `test_a_food_crate_refuses_wood_by_hand`: Sam carries wood and tomatoes; the crate is Food; `store` of the wood slot
    returns `Homestead.WONT_TAKE`; `store_all` puts in the tomatoes and leaves the wood; carrying only wood,
    `store_all` returns `WONT_TAKE`.
  - `test_hold_f_skips_what_doesnt_go_in`: `Homestead.after_putting_in` for that crate leaves the wood carried.
  - `test_a_salad_fridge_refuses_a_wrap_plate` (extends the kitchen helper as `test_kitchen.gd` does, or set
    `plates` directly): only the salad goes in; with only a wrap, `put_plates` returns `WONT_TAKE`.
- [ ] **Step 2: Run the test file.** Expected: the new tests FAIL.
- [ ] **Step 3: Implement** the changes above.
- [ ] **Step 4: Run** the test file, then `test_hold_f.gd`, `test_homestead.gd`, `test_piles.gd`, `test_backpack.gd` and `test_kitchen.gd`. Expected: PASS.
- [ ] **Step 5: Commit** "Storage: you can't put in what storage doesn't take".

### Task 4: Putting away automatically prefers storage that wants it

**Files:**
- Modify: `game/sim/pockets.gd` (`give_what_fits`, line 51)
- Modify: `game/sim/making.gd` (`store_for` line 287, `_find_room` line 374)
- Modify: `game/sim/homestead.gd` (`_look_after_the_absent`, near 2195)
- Modify: `game/sim/kitchen.gd` (`_finish` line 89: fridges that want the dish first)
- Test: `game/tests/test_storing_land.gd`

**Interfaces:**
- Produces: `static func Storing.wanting_first(state: Dictionary, ids: Array, item: String) -> Array`: the same ids in
  three bands, each in their given order: storage set up for the item (`is_set_for`), then storage set to Anything,
  then the rest. *(After review: a nearer Anything crate shouldn't beat a further Wood crate for planks.)*
- Each site keeps its own `Homestead.takes(...)` check (what can physically go in) and walks
  `Storing.wanting_first(...)` instead of its id list.
- `Making.store_for` and `Homestead._look_after_the_absent` loop builds first and items inside; turn them round: for
  each item walk `wanting_first`, keeping one slots copy per build, then send one `set_build` per changed build.

- [ ] **Step 1: Write the failing tests:**
  - `test_planks_go_to_the_wood_crate_first`: two crates in reach of a bench, the nearer set Food, the further Wood; a
    finished batch of planks lands in the Wood crate.
  - `test_put_away_falls_back_to_any_storage` (Review Focus 3): fill Sam's bar and pack first (taking down fills the
    hotbar before storage); every crate set Food; taking down a timber wall piece puts its planks in a crate as today,
    and the crate then shows them in `Storing.strays`.
  - `test_a_set_crate_beats_a_nearer_anything_crate`: a nearer bare crate and a further Wood crate by a bench: planks go
    to the Wood crate.
  - `test_dishes_go_to_the_fridge_that_wants_them`: two fridges by a table, the nearer set to fruit cups; a garden salad
    batch goes into the other.
- [ ] **Step 2: Run the test file.** Expected: the new tests FAIL.
- [ ] **Step 3: Implement** `wanting_first` and use it at the five sites.
- [ ] **Step 4: Run** the test file, then `test_bench.gd`, `test_building.gd`, `test_kitchen.gd`, `test_walls.gd`.
  Expected: PASS.
- [ ] **Step 5: Commit** "Storage: what's made and taken down goes where it's wanted first".

### Task 5: The phone turns sideways

**Files:**
- Modify: `game/view/panels/phone/phone_panel.gd`
- Create: `game/view/panels/phone/storage_app.gd` (an empty shell here: title, Back, and a `Control` filling the screen;
  Task 7 fills it)
- Modify: `game/view/main.gd` near 1145 (`room` for a sideways phone)
- Test: `game/tests/test_phone_screens.gd`

**Interfaces:**
- Produces, in `PhonePanel`: `const STORAGE := "storage"`, an `APPS` entry
  `STORAGE: {"name": "Storage", "icon": "crate"}` (after Parking), `const WIDE_SHARE := Vector2(0.85, 0.8)`,
  `const TURN_SECONDS := 0.25`, `var is_sideways: bool` (true only while `STORAGE` is open), and
  `func storage() -> StorageApp`.
- `fit(within)` for a sideways phone sizes the whole phone to `WIDE_SHARE` of the window (`get_viewport_rect().size`),
  but never more than `within` (Main's `room`), instead of `SCREEN_WIDTH` and `TALLEST`. While sideways,
  `_holder.custom_minimum_size.x` and the `TALLEST` clamp don't apply, and the app is not inside `ChunkyScroll` (the
  wheel zooms the map, it never scrolls the screen). How it turns (tween `rotation` about the middle with the glass blank, then lay out; or a quick turn and a
  re-layout) is the builder's call; it must not draw pixel text rotated.

- [ ] **Step 1: Write the failing tests:**
  - `test_storage_turns_the_phone_sideways`: open the phone on `STORAGE` at 1090x617; after the turn, `is_sideways`,
    and its size is within 4 px of the smaller of `Vector2(1090, 617) * WIDE_SHARE` and the room it was given, and inside
    the window. Back: upright, as wide as
    before.
  - `test_sideways_phone_fits_the_smallest_window` (Review Focus 5): resize to 1090x617 while sideways, then to
    1600x900 and back: it refits each time and no child's rect leaves the phone.
  - `test_other_apps_stay_upright`: Parking, Business, Delivery, Contacts: `is_sideways == false`.
  - `test_reopening_comes_back_sideways`: close the phone with P on Storage, open it again: Storage, sideways.
- [ ] **Step 2: Run** `-- res://tests/test_phone_screens.gd 300`. Expected: the new tests FAIL.
- [ ] **Step 3: Implement** the turn and the sizing.
- [ ] **Step 4: Run** `test_phone_screens.gd` and `test_phone.gd`. Expected: PASS.
- [ ] **Step 5: Commit** "Phone: Storage turns it sideways".

### Task 6: The map of storage

**Files:**
- Create: `game/view/panels/phone/storage_map.gd`
- Test: `game/tests/test_storage_map.gd`

**Interfaces:**
- Produces, `class_name StorageMap extends MapView` (sized like `ParkingMap`: `draws_under = false`, clipped, top-left):
  - `signal picked(ids: Array)`: after a click (one id, or `[]` on bare ground), a drag box, or a Shift-click (the
    picked list with that id added or taken away).
  - `var picked_ids: Array`, set by the app, drawn with a bright outline; the storage under the pointer gets a faint one.
  - `static func storage_at(state: Dictionary, ground: Vector2) -> int`: a finished storage build that `Storing.can_set`
    or is a stockpile, under that spot, or 0.
  - `static func storage_in(state: Dictionary, box: Rect2) -> Array`: ids of such storage whose middle is in the box,
    in id order.
  - `var spots: Array` (Vector2s) set each frame by the app: everyone here and every staff walker. Main hands the app a
    `Callable` returning them (from `folks.all_places` and the staff walkers it already draws), as it does `places` for
    the M map. `func dots() -> Array` returns what was last drawn.
  - Its own `_process` and fitting (as `ParkingMap._fit_phone`), never `MapView._refit` to the whole window. WASD pans
    it; while Storage is open, Main takes the movement keys for the phone (as `folks.keys.are_free_but(map)` does for
    the M map) so I don't walk, and P and Esc still close the phone.
- Draws, over what `MapView` draws: each storage's fill as a bar by how full it is (`Bag` stacks used / slots), a mark
  on storage with `Storing.strays` not empty, and every person here and every staff walker as a dot. Starts centred on
  me, zoomed so one tile is at least 12 px; wheel zooms, WASD pans while the app is open (as the M map).

- [ ] **Step 1: Write the failing tests:**
  - `test_storage_at_and_in`: a crate, shelves, a stockpile, a pile and a sign on land; `storage_at` finds the first
    three and 0 for the pile and the sign; `storage_in` a box over the crate and shelves gives both, in id order.
  - `test_click_drag_and_shift_click_pick`: drive `_gui_input` with mouse events on a map fitted at a known scale:
    click picks one; drag picks the box; Shift-click adds and removes one; click on ground gives `[]`.
  - `test_people_and_staff_are_dots`: with `spots` for a friend and a staff walker, drawing raises no error and `dots()`
    returns both.
  - `test_wasd_pans_the_map_and_doesnt_walk_me` (a `Main` as `build_main.gd` builds): with Storage open, pressing
    `move_right` moves the map's view and leaves my spot where it was; P still closes the phone.
- [ ] **Step 2: Run** `-- res://tests/test_storage_map.gd 300`. Expected: FAIL.
- [ ] **Step 3: Implement** `storage_map.gd`.
- [ ] **Step 4: Run the test file.** Expected: PASS.
- [ ] **Step 5: Commit** "Storage app: a map of every storage, picked by click or box".

### Task 7: The side panel: contents, chips, items, copy and paste

**Files:**
- Modify: `game/view/panels/phone/storage_app.gd`
- Test: `game/tests/test_storage_app.gd`

**Interfaces:**
- Consumes: `StorageMap`, `Storing.*`, the `takes` and `paste_takes` requests.
- Produces, in `StorageApp extends VBoxContainer` (`signal back`):
  - `func pick(ids: Array) -> void` (also called by Task 8).
  - `static func chip_state(state: Dictionary, ids: Array, tag: String) -> String`: `"on"`, `"off"` or `"half"`, among
    the picked storage that could hold the tag; `"Anything"` is on when none has `takes`.
  - `static func cant_take(state: Dictionary, ids: Array, tag: String) -> int`: how many picked can't hold it
    (stockpiles count, as they hold no setup).
  - `var copied: Variant` (static, this game only, mine): set by Copy (one picked), used by Paste.
- Layout A: tabs row (only "Storage" in this step), map on the left, panel on the right (about 300 px). Panel: the name
  (or "%d picked"), the contents as stacks with counts (summed over the picked), "Takes:" with "Anything" and the chips
  from `tags_for` (the union over the picked), the single items wanted as icons, "+ Item" opening an icon grid of
  `items_for` (clicking one adds it; clicking an icon beside the chips removes it), "Only this" on a clicked stack,
  Copy (greyed unless one is picked) and Paste. A chip click sends `takes` with `is_on` true unless the chip is `"on"`;
  "Anything" sends `paste_takes` with `null`. Ids go in chunks of `Storing.MOST_AT_ONCE`. With some picked unable to
  hold a tag, the panel says "%d can't take %s" (e.g. "2 can't take Wood"). Storage with `Storing.strays` shows a line
  under its contents: "Doesn't belong: %s" (item names), the panel side of the map's mark.
  - `static func requests_for(ids: Array, body: Dictionary) -> Array`: the request bodies a click sends, one per chunk.

- [ ] **Step 1: Write the failing tests:**
  - `test_chip_states`: two crates, one Food, one Anything: Food is `"half"`, Wood `"off"`, Anything `"half"`.
  - `test_chip_click_asks_once_per_chunk`: 130 crates picked; `requests_for` gives two bodies of 120 and 10 ids with
    `"tag": "Food", "is_on": true`; on a land test, sending both sets all 130 to Food.
  - `test_strays_line`: a Food crate holding wood shows "Doesn't belong: Wood".
  - `test_copy_and_paste`: copy from a Wood crate, pick two others, Paste asks `paste_takes` with `{"tags": ["Wood"],
    "items": []}`; Copy is disabled with two picked.
  - `test_cant_take_says_how_many`: a crate and a fridge picked, Wood: "1 can't take Wood".
  - `test_panel_follows_a_friends_change` (Review Focus 4): with a crate picked, a `build` change from Jo setting Food
    redraws the chip `"on"` on the next refresh.
  - `test_panel_fits_at_1090x617`: with 8 tags and 6 item icons, no label in the panel is cut or wider than the panel.
- [ ] **Step 2: Run** `-- res://tests/test_storage_app.gd 300`. Expected: FAIL.
- [ ] **Step 3: Implement** the panel.
- [ ] **Step 4: Run the test file and `test_phone_screens.gd`.** Expected: PASS.
- [ ] **Step 5: Commit** "Storage app: see what's in storage and set what it takes, one or many at once".

### Task 8: The world's storage panel says what it takes

**Files:**
- Modify: `game/view/panels/storage_panel.gd`
- Modify: `game/view/main.gd` (where it opens the storage panel, connect `set_up`; `toggle_phone` near 957)
- Test: `game/tests/test_storage_app.gd`

**Interfaces:**
- Produces: in `StoragePanel`, a line `"Takes: %s"` (the tag names and item names joined with ", ", or "Anything") and
  a "Set up" button emitting `signal set_up(id: int)`. Main connects it where it opens the panel (as it connects
  `phone.pick`) and calls `toggle_phone(PhonePanel.STORAGE)`, then `(panel as PhonePanel).storage().pick([id])`.
  `StorageApp.pick` keeps the ids until its map is ready. Not on piles, pallets or stockpiles. The privacy switch is
  untouched in this step.

- [ ] **Step 1: Write the failing tests:** `test_world_panel_says_what_it_takes` ("Takes: Food" for a Food crate,
  "Takes: Anything" for a bare one, absent on a pallet; with eight tags and six items the line wraps inside the panel's
  300 px and nothing is cut); `test_set_up_opens_the_storage_app_on_it` (a `Main` built as
  `build_main.gd` does: pressing Set up leaves the phone open, sideways, with `picked_ids == [id]`).
- [ ] **Step 2: Run** the test file. Expected: the new tests FAIL.
- [ ] **Step 3: Implement** the line and the button.
- [ ] **Step 4: Run** the test file, `test_homestead.gd` and `test_piles.gd`. Expected: PASS.
- [ ] **Step 5: Commit** "Storage: its panel says what it takes, with a way to set it up".

### Task 9: Seen in the game, and the whole suite

**Files:**
- Modify: `game/CHANGELOG.md` (under "Next version")

- [ ] **Step 1: Add the CHANGELOG line:** the Storage app on the phone (turns sideways, the plot from above, set what
  storage takes by tag or item, many at once, copy and paste; storage refuses what it doesn't take).
- [ ] **Step 2: See it in the game** on the side monitor, test save in its own folder: open the phone, open Storage
  (watch the turn), pick a crate, set Food, box-pick three and paste, try putting wood in the Food crate, open "Set up"
  from a crate in the world, resize to 1090x617. Take screenshots of each for the owner.
- [ ] **Step 3: Run the full suite in the background.** Expected: all pass (rerun the known slow car-park and top-down
  tests on their own if they time out).
- [ ] **Step 4: Commit** "Changelog: the Storage app".
