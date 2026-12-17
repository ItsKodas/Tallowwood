# String Lights You Hang Yourself: Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the fixed two-post string light with wooden posts and strings you hang between posts and walls. Each
bulb lights its own small dot at night, and there's a twinkling Christmas kind.

**Architecture:**
- Strings live in a new shared map, `state.strings`, apart from `builds`. Hook rules and bulb positions live in a new
  `rules/strings.gd`, which the host checks and every view uses.
- The night light gets a second packed texture, `string_list`, with one entry per string. `pools()` in
  `night.gdshaderinc` finds the bulbs near each spot along each listed string.
- Hanging is a new mode in `view/hands.gd`.

**Tech Stack:** Godot 4.8, GDScript, Godot shading language. Tests use the project's own runner (`tests/run.gd`, with
`tests/helper.gd` for land tests).

**Spec:** `docs/superpowers/specs/2026-12-17-string-lights-design.md`. The owner approved it on 17 December 2026.

## Global Constraints

- Pixel text everywhere. No text overflow at a 1090x617 window. No he, she or they in game text. No real brand names.
- The host is authoritative. Clients only `Session.ask` and draw from changes.
- Old saves must keep loading.
- In tests, `main.uses_router = false` and `uses_discord = false`. Never contact api.ipify.org.
- Run tests with: `APPDATA=<scratch> godot_console --headless --path . --audio-driver Dummy -s tests/run.gd -- res://tests 300`,
  from `game/`.
- Test windows use `--position 4640,90`, with the untracked `game/override.cfg` (`window/size/no_focus=true`).
  `game/tools/try_out.gd` is never committed.
- Numbers from the spec:
  - a string is at most 8 tiles long;
  - a hook holds at most 4 strings;
  - post 1 wood; string lights 2 grass; Christmas lights 2 grass and 1 glass;
  - the post is 1.9 tall, and hooks are at 1.85;
  - sag is 0.05 for each tile, at most 0.4, and the lowest point is at least 1.45;
  - one bulb every 0.5 tiles, at least 3;
  - at most 32 strings in the shader list;
  - dots are about 0.6 tiles across, with 2 rings.
- Add a CHANGELOG line under "0.4.2 (not out yet)".

## Review Focus

1. A post or wall taken down while someone is mid-hang from it. The hanging line drops its starting hook, and the host
   refuses the later click with `GONE`. Test: `test_hanging_from_a_post_taken_down_is_refused` in Task 2.
2. A hostile or garbled `hang` (string ids, floats, a cell instead of an edge, a hook given as a dictionary) never
   reaches the state. Test: `test_bad_hooks_are_refused` in Task 2.
3. An old save whose string light stood over a doorway or across a wall still loads. That light becomes piles, and
   nobody is shut in. Test: `test_old_light_with_no_room_becomes_piles` in Task 3.
4. A post moved so that one of its strings would be too long, or cross a wall, is refused, and nothing moves. Test:
   `test_moving_a_post_keeps_or_refuses_its_strings` in Task 2.
5. A string left pointing at a missing wall, in a save edited by hand or made by an older bug, doesn't crash the
   drawing. `drop_bad` removes it on load. Test: `test_drop_bad_strings` in Task 3, and
   `test_look_skips_a_string_with_a_missing_hook` in Task 5.

---

### Task 1: The rules of hooks and strings

**Files:**
- Create: `game/rules/strings.gd`
- Modify: `game/rules/things.gd` (replace the `string_lights` entry at line 213 and add two kinds)
- Test: `game/tests/test_strings.gd`

**Interfaces:**
- Produces, in `class_name Strings`:
  - Constants: `POST := "light_post"`, `LONGEST := 8.0`, `MOST_ON_HOOK := 4`, `HOOK_HIGH := 1.85`,
    `POST_HIGH := 1.9`, `SAG_PER_TILE := 0.05`, `MOST_SAG := 0.4`, `LOWEST := 1.45`, `BULB_EVERY := 0.5`,
    `LEAST_BULBS := 3`, `HOOK_OUT := 0.1`. `HOOK_OUT` is how far a wall hook stands off the wall's face.
  - Words: `TOO_LONG := "Too long. 8 tiles at most"`, `POST_FULL := "That post is full"`,
    `WALL_FULL := "That wall is full"`, `WALL_IN_WAY := "There's a wall in the way"`,
    `OVER_PARKING := "Not over parking"`, `ALREADY := "Those two are already joined"`,
    `SAME_HOOK := "Pick a different post"`, `IN_THE_WAY := "A string of lights is in the way"`.
  - `static func is_kind(what: String) -> bool`: true for `string_lights` and `christmas_lights`.
  - `static func is_hook(state: Dictionary, hook: Variant) -> bool`: an int id of a finished `light_post`, or a
    `Vector2i` where `Edges.is_edge` holds and `state.walls[hook].built != ""`.
  - `static func flat_of(state: Dictionary, hook: Variant, toward: Vector2) -> Vector2`: the hook's spot on the map. For
    a post, `Plot.middle_of`. For a wall, the edge's middle plus `HOOK_OUT` toward `toward`.
  - `static func ends_of(state: Dictionary, string: Dictionary) -> Array`: `[Vector3, Vector3]` in world space,
    `Vector3(x, HOOK_HIGH, y)`.
  - `static func sag(length: float) -> float`: `minf(length * SAG_PER_TILE, MOST_SAG)`.
  - `static func bulbs(state: Dictionary, string: Dictionary) -> Array[Vector3]`: evenly along the string, ends
    included, on a parabola dipping by `sag`.
  - `static func on_hook(state: Dictionary, hook: Variant) -> Array[int]`: ids of strings with `from` or `to` equal to
    the hook. Compare by type and value, so post 5 and an edge never match.
  - `static func why_not_span(state: Dictionary, a: Vector2, b: Vector2, walls: Array) -> String`: length, then
    walls, then parking. `walls` lists the wall hooks that don't count.
  - `static func why_not(state: Dictionary, what: String, from: Variant, to: Variant) -> String`, in this order:
    1. `Homestead.NONSENSE` unless `is_kind(what)` and both are well formed;
    2. `Homestead.GONE` unless both `is_hook`;
    3. `SAME_HOOK`;
    4. `ALREADY`, in either order;
    5. `POST_FULL` or `WALL_FULL`;
    6. then `why_not_span`.
  - `static func crossing(state: Dictionary, edge: Vector2i) -> Array[int]`: strings whose flat line crosses that
    edge's `Edges.rect`, not counting strings hung on that edge.
  - `static func middle(state: Dictionary, string: Dictionary) -> Vector2` and
    `static func far_from(state: Dictionary, string: Dictionary, spot: Vector2) -> float`: the distance to the nearest
    point of the flat line.
- Things:
  - `"light_post": {"name": "Wooden post", "in": "Comforts", "cost": {"wood": 1}, "hits": 1, "size": Vector2i(1, 1), "foot": Vector2(0.12, 0.12), "about": "Hang string lights between posts. Each holds 4 strings."}`
  - `"string_lights": {"name": "String lights", "in": "Comforts", "cost": {"grass": 2}, "hits": 0, "size": Vector2i(1, 1), "is_string": true, "about": "Click a post or a wall, then the next. Ctrl keeps the same start."}`
  - `"christmas_lights"`: the same, named "Christmas lights", costing `{"grass": 2, "glass": 1}`, with "about"
    "Coloured bulbs that twinkle. Hang them like string lights."
  - Check that every "about" fits the build menu at 1090x617 in Task 7's picture.

- [ ] **Step 1: Write failing tests** in `test_strings.gd`:
  - `test_sag_and_bulbs`:
    - `Strings.sag(2.0) == 0.1` and `Strings.sag(10.0) == 0.4`;
    - a 4-tile string has 9 bulbs and a 0.5-tile string has 3;
    - the end bulbs sit at the hooks;
    - the middle bulb's y is `HOOK_HIGH - sag`, and every bulb's y is at least `LOWEST`.
  - `test_why_not_span`:
    - 8.0 apart is `""`, and 8.01 is `TOO_LONG`;
    - a line through a finished `timber_wall` is `WALL_IN_WAY`, unless that edge is in `walls`;
    - a line over a `parking_bay` is `OVER_PARKING`.
  - `test_why_not_hooks`:
    - an unfinished post is `GONE`, and a missing id is `GONE`;
    - the same hook twice is `SAME_HOOK`;
    - B to A after A to B is `ALREADY`;
    - a fifth string on one post is `POST_FULL`;
    - a wall that is drawn but not built is `GONE`.
  - `test_crossing`: a string passing over edge E is listed, and a string hung on E is not.
- [ ] **Step 2: Run them and see them fail.** Expected: the parser errors on `Strings`.
- [ ] **Step 3: Implement `rules/strings.gd` and the Things entries.** Use the shared constants from the Interfaces
  block. Crossing is a segment-against-`Rect2` test, flat. For parking, check every cell the line passes through,
  stepping 0.25, against builds with `Parking.is_bay(what)`.
- [ ] **Step 4: Run the tests and see them pass.**
- [ ] **Step 5: Commit** with "String rules: posts, hooks, sag, bulbs and checks".

### Task 2: The host hangs, takes down and moves

**Files:**
- Modify: `game/sim/homestead.gd`:
  - the fields list at line 136, and the new-land dictionary at line 129;
  - `apply`, adding a `"string"` case;
  - `change`, so `_in_the_way` is untouched by strings;
  - `request`, adding `"hang"` and `"unhang"`;
  - `_place` and `_take_down`;
  - `_move` and `why_not_move`.
- Modify: `game/sim/carpentry.gd`:
  - `why_not`, so a wall can't be built across a string;
  - `take_down`, so a wall's strings come down with it;
  - `_is_a_want`, so plans refuse string kinds.
- Test: `game/tests/test_strings.gd`

**Interfaces:**
- Consumes: Task 1.
- Produces:
  - Change `{"do": "string", "id": int, "string": Dictionary or null}`. `apply` sets or erases
    `state.strings[id]` and raises `next_id`.
  - News `{"do": "hung", "by", "id"}` after a hang. A take-down sends the usual `"removed"` news, with
    `"what": <kind>` and `"gives"`.
  - Request `"hang"` with `{"what": String, "from": hook, "to": hook}` returns `""` or a reason. The stored string is
    `{"what", "from", "to", "by"}`, made from the checked values.
  - Request `"unhang"` with `{"id": int}`.
  - `static func by_of(in_state: Dictionary, id: int) -> String` in Homestead: who made a build or a string.
- Reach: for `hang`, `_spots[name]` must be within `BUILD_REACH + REACH_SLACK` of `flat_of(to)`. For `unhang`, the
  same from `Strings.far_from`.

- [ ] **Step 1: Write failing tests:**
  - `test_hang_and_pay`: grass goes down by 2, `state.strings` has one with `by == SAM`, and a second land's state
    after `apply` of the changes matches.
  - `test_christmas_needs_glass`: without glass, `Homestead.NOT_ENOUGH`.
  - `test_bad_hooks_are_refused`: `from` as each of `"5"`, `5.0`, `{"post": 5}`, a cell `Vector2i(3, 3)` and a
    float vector gives `NONSENSE` or `GONE`, and `state.strings` stays empty.
  - `test_hanging_from_a_post_taken_down_is_refused`: `GONE`.
  - `test_unhang_gives_back`: the cost comes back, the string is gone, and from too far it's `TOO_FAR`.
  - `test_taking_down_a_post_takes_its_strings`:
    - the string changes come before the build change in `take_changes()`;
    - the post's cost plus each string's cost comes back;
    - with full pockets, `no_room` is returned and nothing comes down.
  - `test_wall_taken_down_takes_its_strings`.
  - `test_wall_cant_be_built_across_a_string`: `build_piece`, or `Carpentry.why_not`, gives `Strings.IN_THE_WAY`.
  - `test_moving_a_post_keeps_or_refuses_its_strings`:
    - a short move keeps the string;
    - a move that makes it 9 long is refused with `Strings.TOO_LONG`, and the post is where it was.
  - `test_string_kinds_cant_be_placed_or_planned`: `place` with `what: "string_lights"` gives `NONSENSE`, and a
    `wanted` entry of that kind is dropped by `drop_bad_plans`.
  - `test_race_for_the_last_place`: JO and SAM both hang a 4th string to a post that has 3; only the first gets it.
- [ ] **Step 2: Run them and see them fail.**
- [ ] **Step 3: Implement.**
  - `_take_down` of a `light_post`: gather `Strings.on_hook`, add their costs to `cost`, check `pockets.give`, then
    send a `string` null change for each, then the build's.
  - `Carpentry.take_down`: the same, folded into its cost, before its own piece change.
  - `_move` of a post with strings: check `Strings.why_not_span` from the new middle for each string, and refuse with
    the first reason.
- [ ] **Step 4: Run the whole suite. All pass.**
- [ ] **Step 5: Commit** with "Host: hang, unhang, strings come down with posts and walls".

### Task 3: Old saves and bad strings

**Files:**
- Modify: `game/rules/strings.gd`, adding `convert_old` and `drop_bad`.
- Modify: `game/sim/homestead.gd` `_init`:
  - call `Strings.convert_old(state)` straight after the `get_or_add` loop, before `Carpentry.drop_bad_plans`;
  - call `Strings.drop_bad(state)` after `Phone.drop_bad`.
- Test: `game/tests/test_strings.gd`

**Interfaces:**
- `static func convert_old(state: Dictionary) -> void`:
  - runs only when `state.get("strings_from_builds") != true`, and then sets it;
  - adds `state.strings` if it's missing.
  - For each old build with `what == "string_lights"`:
    - posts go at `Plot.middle_of(old) ± Vector2(1.3, 0).rotated(Plot.angle_of(old))`, as free builds
      `{"what": "light_post", "cell": Vector2i(at.floor()), "turn": roundi(angle_deg / 90) % 4, "at": at, "angle": angle_deg, "left": 0, "by": old.by}`;
    - each spot must pass `Homestead.why_not_there(state, post, [])` and `Orders.leaves_a_way(post, Plot.blocked(state))`
      with the old build removed. A spot that fails is pulled toward the middle by 0.1, up to 6 times.
    - If both posts fit, add the posts and a `string_lights` string between them, using the old build's `by`.
    - Otherwise put `{"wood": 2}` and `{"grass": 4}` in piles (`Bag.empty(1)` each) on the nearest tiles where
      `why_not_here(state, "pile", cell, 0, [])` is `""`, searching outward from the old middle.
    - Either way the old build is erased.
  - Old `wanted` entries of `string_lights` become two `light_post` wants when both spots are clear. Otherwise they're
    dropped.
- `static func drop_bad(state: Dictionary) -> void`: erases any string where `not is_kind(what)`, or a hook isn't
  `is_hook`, or `by` isn't a String, or `from == to`.

- [ ] **Step 1: Write failing tests:**
  - `test_old_light_becomes_posts_and_a_string`: lined up and turned, free at 30°, and unfinished (`left` 2). Two
    posts, one string, `by` kept.
  - `test_old_light_with_no_room_becomes_piles`: walls on both ends. Two piles hold 2 wood and 4 grass, there are no
    posts, and the land loads with no errors.
  - `test_old_plan_becomes_two_post_plans`.
  - `test_conversion_runs_once`: a second `Homestead.new` makes no new posts.
  - `test_drop_bad_strings`: a missing post, a wall edge with no wall, and a `what` of "lantern" are all dropped.
- [ ] **Step 2: Run them and see them fail.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the whole suite. All pass.**
- [ ] **Step 5: Commit** with "Old string lights become posts and a string; bad strings dropped on load".

### Task 4: Visitors count strings

**Files:**
- Modify: `game/rules/rest.gd`:
  - `around` adds strings as kind `"string_lights"`, measured from `Strings.middle`, and only when outdoors at that
    middle's cell;
  - `remark` uses `Homestead.by_of`.
- Modify: `game/sim/traffic.gd`, around line 1115: the praise count uses `Homestead.by_of`.
- Modify: `game/rules/talk_lines.gd`: one night line for `christmas_lights`, if `has` can see it. Otherwise skip the
  line.
- Test: `game/tests/test_strings.gd`

- [ ] **Step 1: Write failing tests:**
  - `test_strings_count_from_their_middle`:
    - a seat 5 from a string's middle has `string_lights` worth 0.6 at night;
    - a seat 7 from the middle but 1 from an end has none;
    - Christmas lights count as `string_lights`, and two strings give 0.6 + 0.18.
  - `test_praise_names_who_hung_them`: `remark` can return the `{by}` line with "Sam".
- [ ] **Step 2: Run them and see them fail.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run them and see them pass.**
- [ ] **Step 5: Commit** with "Visitors see strings".

### Task 5: Posts and strings on screen

**Files:**
- Create: `game/view/strings_look.gd`.
- Modify: `game/view/build_look.gd`: a `light_post` case replaces the `string_lights` one.
- Modify: `game/view/builds.gd`: remove `string_lights` from `lights()`, `_make` and `_add_light`. Remove
  `STRING_REACH`; keep `STRING_HIGH` only if something still needs it.
- Modify: `game/view/main.gd`:
  - make one `StringsLook`;
  - call `show_all` where `_builds.show_all` is called;
  - on a `"string"` change, call `strings.change(id)`;
  - on a `"build"` change for a `light_post`, call `strings.post_changed(id)`;
  - on a `"piece"` change, call `strings.walls_changed()`.
- Test: `game/tests/test_strings_look.gd`

**Interfaces:**
- `class_name StringsLook extends Node3D`:
  - `func show_all(state: Dictionary) -> void`;
  - `func change(id: int) -> void`;
  - `func post_changed(post: int) -> void`;
  - `func walls_changed() -> void`;
  - `func step(seconds: float, lamps: float, dark: float) -> void` sets `lit` like `Builds.step` does for lamps, and
    shows the halos;
  - `func lit_strings() -> Array`: for Task 6, each `{"a": Vector3, "b": Vector3, "sag": float, "bulbs": int, "kind": int, "seed": float, "lit": float}`.
    `kind` is 0 for string lights and 1 for Christmas lights. `seed` is `fposmod(id * 0.618, 1.0)`.
  - `func string_at(from: Vector3, towards: Vector3) -> int`: for pointing.
- The mesh is one `Blocks` per string:
  - wire boxes between neighbouring bulbs, in colour `2b2622`;
  - a bulb lump at each bulb point, `Blocks.lamp(color)`.
  - String lights use the colours `Paint.FLOWERS[i % 4].lerp(Paint.LAMP, 0.5)`. Christmas lights use red, green, blue
    and yellow from the palette's nearest colours.
  - Christmas bulb meshes twinkle with the same step formula as Task 6. Use a `Blocks.lamp`-style material that takes a
    per-vertex phase, or one material per phase group of 3. The builder picks whichever is simpler.
- A string with a missing hook is skipped and draws nothing.
- Post look: a 0.12 square timber post, 1.9 high, with a small `Paint.IRON` eye at the top.

- [ ] **Step 1: Write failing tests:**
  - `test_look_follows_strings`: after `show_all` with one string there's one string node; after `change` with it
    erased there are none.
  - `test_look_moves_with_its_post`: the bulb ends follow `Strings.ends_of` after the post moves.
  - `test_look_skips_a_string_with_a_missing_hook`.
  - `test_lit_strings_only_at_night`.
- [ ] **Step 2: Run them and see them fail.**
- [ ] **Step 3: Implement.** Rewrite `test_dark_nights.gd`'s `test_string_lights_lie_along_the_string` as a
  `StringsLook` test of `lit_strings()` ends. Replace the string light in its other test at line 268 with a lantern.
- [ ] **Step 4: Run the whole suite. All pass.**
- [ ] **Step 5: Commit** with "Posts and strings drawn".

### Task 6: Each bulb lights its own dot

**Files:**
- Create: `game/view/string_list.gd`.
- Modify: `game/view/night.gdshaderinc`: `pools()` adds string dots.
- Modify: `game/project.godot`: global shader params `string_list` (sampler2D) and `string_count` (int).
- Modify: `game/view/main.gd`: `_show_night` also hands over `StringList.shown(...)`, using the same dusk share and
  middle as `lights_shown`. Also `LampList.show([])` gets a matching `StringList.show([])` at line 428.
- Test: `game/tests/test_string_list.gd`

**Interfaces:**
- `class_name StringList`:
  - `const MOST := 32`, `const FADES_OVER := 2.0`, `const DOT := 0.3` (a dot's flat radius);
  - `static func in_view(strings: Array, middle: Vector3, camera: Basis, half_seen: Vector2) -> Array`: keeps a string
    when the box of `a` and `b`, grown by `DOT`, can reach the screen;
  - `static func nearest(strings: Array, middle: Vector3, most := MOST) -> Array`: ranks by the distance from `middle`
    to the nearest point on segment a–b, and adds a `share` like `LampList.nearest`;
  - `static func shown(strings, middle, camera, half_seen) -> Array`: `in_view(nearest(...))`;
  - `static func pack(strings: Array) -> Image`: `MOST` x 3, `FORMAT_RGBAF`:
    - row 0 is `(a.xyz, bulbs)`;
    - row 1 is `(b.xyz, sag)`;
    - row 2 is `(lit * share * brightness, kind, seed, 0)`;
  - `static func show(strings: Array) -> void`.
- Shader, inside the `pools()` loop over `string_count`:
  - Reject quickly when the spot's flat distance to segment a–b is more than `DOT_REACH`.
  - Otherwise `t` is the projection, and `k = round(t * (bulbs - 1))`. Add the dots of `k-1`, `k` and `k+1`:
    - each bulb is at `mix(a, b, i / (bulbs - 1))`, dipped by `sag * 4 * u * (1 - u)`;
    - the dot is `pool(flat distance, DOT_REACH, pixel)` with `RINGS` set to 2 for dots (a `dot_pool` copy);
    - it's scaled by the height fade: 1 on the ground down to 0.5 at the bulb's height.
  - Christmas lights:
    - colour by `k mod 4` (red, green, blue, yellow), mixed half with the warm `LAMP_COLOR` direction;
    - brightness steps through `{0.35, 0.7, 1.0}` using `floor(fract(TIME / period + seed + i * 0.37) * 3.0)`, with
      `period` between 3 and 5 seconds from `seed`.
  - Under-roof: `under_roof(vec3(bulb.x, min(bulb.y, ROOFED_TO - 0.01), bulb.z))`.
  - The `CROWDED` damping applies to the total as today.
  - Constants to tune in Task 8's pictures: `DOT_REACH` (start at 0.3), the brightness (start at `LAMP_COLOR * 0.5`),
    and whether a faint band is needed (start without one).

- [ ] **Step 1: Write failing tests:**
  - `test_nearest_ranks_by_nearest_point`: a long string passing the middle beats a short one 3 away, even though its
    ends are further.
  - `test_in_view_keeps_long_strings`: both ends are off screen but the middle crosses it, and it's kept.
  - `test_pack_layout`: the exact pixels of rows 0, 1 and 2 for one string.
  - `test_cutoff_fades`: with 40 strings, 32 are kept, and the last has share < 1.
- [ ] **Step 2: Run them and see them fail.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the whole suite. All pass.** The shader compiles with no errors in the log from a headless run of
  `test_dark_nights`.
- [ ] **Step 5: Commit** with "Each bulb lights its own dot; Christmas lights twinkle".

### Task 7: Hanging, and taking strings down

**Files:**
- Modify: `game/view/hands.gd`:
  - mode `HANGING := "hanging"`;
  - vars `_hang_kind: String` and `_hang_from: Variant` (null or a hook);
  - `func start_hanging(kind: String) -> void`;
  - `func _step_hanging() -> void`;
  - `func hook_at_pointer() -> Variant`;
  - the string under the pointer in `_step_taking_down`.
- Modify: `game/view/main.gd` `open_menu`: a picked kind for which `Strings.is_kind` holds goes to
  `hands.start_hanging(what)`.
- Modify: `game/view/main.gd` `_on_changed`: on a `"string"` or `"build"` change, if `_hang_from` is no longer
  `Strings.is_hook`, clear it.
- Test: `game/tests/test_hanging.gd`, in the style of `test_pointing.gd`, with a real `Main`.

**Interfaces:**
- `hook_at_pointer()`: of the hooks within `BUILD_REACH` of me, picks the one nearest the pointer on screen. For
  posts, use the post's top projected to the screen. For walls, use the hook spot at `HOOK_HIGH`. It's only a pick
  if it's within 24 screen pixels, scaled like `LEAST_GRACE`. Otherwise it's null.
- `_step_hanging()`:
  - With no `_hang_from`: rings on the hooks in reach, a bright ring on the picked one, and a click sets `_hang_from`.
  - With `_hang_from`: a ghost string from it to the picked hook, or to the ground under the pointer. Its colour is
    `MARK` or `MARK_OFF`, with `note` set to `Strings.why_not(...)` or the pay reason (`Carpentry.still_needs`).
  - Click: `Session.ask("hang", {...})`, then `_hang_from` becomes the hook clicked, unless Ctrl is held.
  - Right-click and Esc call `stop()` the same way placing does.
  - The bright ring has 4 dots below it, filled for `Strings.on_hook(...).size()`.
- Taking down: `_step_taking_down` checks `strings.string_at(...)` before builds. It wins only if no build is under
  the pointer, or the pointer is within the middle third of the string, measured flat. The whole string is marked,
  and a click sends `unhang`.

- [ ] **Step 1: Write failing tests:**
  - `test_click_click_keeps_going`: post A, post B, post C makes two strings, A–B and B–C.
  - `test_ctrl_keeps_the_start`: A, Ctrl+B, Ctrl+C makes A–B and A–C.
  - `test_right_click_stops`.
  - `test_too_long_shows_why`: `hands.note == Strings.TOO_LONG`.
  - `test_take_down_picks_the_string_in_the_middle_and_the_post_at_the_end`.
- [ ] **Step 2: Run them and see them fail.**
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the whole suite. All pass.**
- [ ] **Step 5: Commit** with "Hang strings click by click, Ctrl for fans, take them down with the hammer".

### Task 8: Pictures, speed, changelog

**Files:**
- `game/tools/try_out.gd` (untracked), with scenes:
  - `old`, the before picture;
  - `canopy`, posts round a picnic table with a web of string lights;
  - `xmas`, Christmas lights off a shopfront wall;
  - `dense`, 40 posts, 60 strings and 48 lanterns, all on screen;
  - `oldsave`, an old save with string lights loaded through `Homestead.new`.
- Modify: `game/CHANGELOG.md`.
- Modify: `game/tests/test_pointing.gd`:
  - line 168, "path under string lights": use a thin build, or a post on a path;
  - line 223, string lights by their tile: replace it with a post.

- [ ] **Step 1:** Night shots at 21:30, dry and wet, at zoom 2, of `canopy`, `xmas` and `oldsave`, plus a dusk shot
  at 18:40. Tune `DOT_REACH`, the brightness and the Christmas mix until the dots read as separate dots and nothing
  burns out. Every tuning change goes back into Task 6's constants.
- [ ] **Step 2:** Measure speed on `dense` with `RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)`.
  Take the mean of `viewport_get_measured_render_time_gpu` over 10 s, with strings and without (`StringList.show([])`
  each frame).
  - Target: under 1 ms added.
  - If it's over, set `MOST` to 24 and measure again.
  - Write the numbers in the notes.
- [ ] **Step 3:** A CHANGELOG line under "0.4.2 (not out yet)":
  "String lights now hang between wooden posts and walls, any way you like, and each bulb lights its own little patch.
  New Christmas lights twinkle. Old string lights turn into two posts and a string."
- [ ] **Step 4:** Run the whole suite. All pass.
- [ ] **Step 5: Commit** with "Pictures tuned, changelog, pointing tests follow the new posts".
