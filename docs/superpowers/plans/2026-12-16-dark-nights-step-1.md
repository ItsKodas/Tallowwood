# Dark nights, step 1: dark nights and brighter outdoor lights. Implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** "Bush dark" nights, with lanterns, string lights and campfires drawn as big warm stepped-ring pools and chunky
halos. People and the work stay readable, insides stay as bright as today, and a Night brightness slider is added.

**Architecture:**
- **Darkness:** a new `dark` value (0 to 1) in `DayLight.KEYS` turns down the sky's ambient light and the camera fill light. What's
  taken away is given back under roofs, so insides don't change yet.
- **Drawn lights:** outdoor lights stop being engine lights. Each frame a small data texture lists the nearest lights, and one
  shared shader include (`night.gdshaderinc`) adds their stepped pools to every surface's `EMISSION`. That texture, the
  give-back amount and a roof mask are all shader globals.

**Tech Stack:** Godot 4.8, GDScript, Godot shading language, `gl_compatibility` renderer. Tests use the project's own runner
(`tests/run.gd`).

**Spec:** `docs/superpowers/specs/2026-12-16-dark-nights-design.md` (step 1 only; steps 2 and 3 get their own plans).

## Global Constraints

- Godot 4.8, `gl_compatibility`. Everything must work there; check every shader compiles by running the game, not only the
  headless tests.
- The One Dusk look: chunky pixels, the checkered dither stuck to the ground, no soft bloom or blur, no crawling rings.
- All on-screen words are pixel text (`Brush`, `Chunky`). Nothing overflows at 1090x617. No he, she, they or them in game text.
- Dusk (up to about 18.9 on the clock) must look as it does today.
- Inside a roofed building must look as it does today (step 3 changes that, not this step).
- Nothing new is shared between PCs or saved in this step. Light is worked out on each PC.
- Vehicle headlights (`view/vehicle_look.gd`) are not changed.
- Code style: the repo's own. Comments are plain English sentences. Names are plain words (`dark`, `lamps`, `taken`), not
  jargon.
- Run the whole suite with `godot --headless --path game -s tests/run.gd` from the repo folder. The baseline on this branch is
  538 passed, 1 failed (`test_radios.gd::test_radio_volume_row`, which also fails on `main`). That one failure may stay; no
  others.
- Test windows: `--position 4640,90 --audio-driver Dummy`, with an uncommitted `game/override.cfg` holding `[display]`
  `window/size/no_focus=true`. Never commit `override.cfg` or `game/tools/try_out.gd`. Stop only processes you started.

## Review Focus

1. **Many lights on screen:** a stop with 60 lanterns. Expect the nearest 48 to show, with the furthest fading out, and no
   popping as you walk. Pinned in Task 3 (`test_past_the_most_they_fade_not_pop`).
2. **Camera turned or zoomed:** the rings must not crawl when you turn (left/right arrows) or zoom (-/=). Checked in Task 6's
   picture step at two zooms and two turns.
3. **A storm in the daytime:** lamps come on (weather's `lamps()`) but the day isn't darkened, because `dark` follows the clock,
   not the storm. Pinned in Task 1 (`test_storms_light_lamps_but_dont_darken`).
4. **Night brightness at either end:** at 0 it's still not pitch black, and at 1 it's still clearly night. Pinned in Task 1
   (`test_night_brightness_keeps_it_night`).
5. **A lantern under a roof in an old save:** it still lights. Step 3 changes this. In this step an indoor lantern's pool may
   show on the ground outside the walls; that's accepted until step 3 and listed in the hand-over.

---

### Task 1: How dark it is, and the light taken away

**Files:**
- Modify: `game/view/day_light.gd` (add `"dark"` to every entry in `KEYS`)
- Modify: `game/view/sky.gd`
- Test: `game/tests/test_dark_nights.gd` (new)

**Interfaces:**
- Produces:
  - `DayLight.at(hour)` now also returns `dark: float`.
  - `SkyLight.night_left(brightness: float) -> float`: how much of the sky's light is left at full dark.
  - `SkyLight.night_brightness: float`, 0 to 1, default 0.5.
  - `SkyLight.taken() -> Color`: the sky and fill light taken away this frame, as linear colour times energy, for giving back
    under roofs.
  - `SkyLight.dark() -> float`: `light.dark` this frame.

- [ ] **Step 1: Write the failing tests** in `game/tests/test_dark_nights.gd` (`extends RefCounted`, functions take `t`, as in
  `test_fields.gd`):
  - `test_dusk_is_not_dark`: `DayLight.at(18.4).dark == 0.0` and `DayLight.at(18.9).dark == 0.0`.
  - `test_late_night_is_dark`: `DayLight.at(21.0).dark == 1.0`, `DayLight.at(23.5).dark == 1.0`, `DayLight.at(2.0).dark == 1.0`
    (the clock passes 24; `DayLight.at` wraps it).
  - `test_day_is_not_dark`: `DayLight.at(7.0).dark == 0.0` and `DayLight.at(12.0).dark == 0.0`.
  - `test_it_gets_dark_gradually`: `0.0 < DayLight.at(20.0).dark < 1.0`.
  - `test_night_brightness_keeps_it_night`: `SkyLight.night_left(0.0) > 0.0`, `SkyLight.night_left(1.0) < 1.0`, and
    `night_left` rises with brightness (check 0.0, 0.5, 1.0).
  - `test_storms_light_lamps_but_dont_darken`: a `SkyLight` with `storm = 1.0`, `show_hour(12.0)` and `step(0.0)` has
    `lamps() >= SkyLight.STORM_LAMPS` and `dark() == 0.0`.
  - `test_what_night_takes_is_given_back`: at 23.5, `taken()` is brighter than black; at 12.0 it is `Color.BLACK`.
  - `test_rain_doesnt_darken_the_night_further`: at 23.5, `ambient_for(light)` with `wet = 1.0` is the same as with
    `wet = 0.0`, within 0.01. By day, rain still dims as weather does it.

- [ ] **Step 2: Run the suite and see them fail**

  Run: `godot --headless --path game -s tests/run.gd`
  Expected: the new tests fail (no `dark` key, no `night_left`).

- [ ] **Step 3: Implement.**
  - `DayLight.KEYS`: add `"dark"`. It is `0.0` from the 7.0 entry through the 18.9 entry. It is `1.0` at the 19.6 and 22.0
    entries, so it rises over 19.0 to 19.6. Add a 21.0 entry if you need a slower rise; tune it in Task 8. The 5.0 entry is about
    0.6, so the dawn lifts it.
  - `SkyLight`:
    - Add the constants `DARKEST_LEFT` and `LIGHTEST_LEFT`. Start at 0.15 and 0.45; tune in Task 8.
    - Add `night_left(b) = lerpf(DARKEST_LEFT, LIGHTEST_LEFT, b)`.
    - In `step()`, scale the ambient energy and `_fill.light_energy` by `lerpf(1.0, night_left(night_brightness), light.dark)`.
      At full dark, undo the weather's `WET_SKY` dimming of the ambient and fill, fading in with `dark`, so a rainy night is no
      darker than a clear one. Then set `taken()` to the difference from the unscaled values: ambient colour times energy, plus fill colour times
      energy.
    - Lower `SKY_BY_NIGHT` only if pictures need it.
  - Moon: keep the moon (the `_sun` after dark) casting shadows, and tune its energy in Task 8.

- [ ] **Step 4: Run the suite and see them pass.** Expected: the new tests pass, and only the known radio failure remains.

- [ ] **Step 5: Commit:** `git add game/view/day_light.gd game/view/sky.gd game/tests/test_dark_nights.gd`,
  message "How dark the night is, and what it takes away".

### Task 2: The Night brightness slider

**Files:**
- Create: `game/view/night_brightness.gd` (`class_name NightBrightness extends Volume`)
- Create: `game/view/around/night_row.gd` (`class_name NightRow extends HBoxContainer`)
- Modify: `game/view/around/esc_menu.gd` (`_show_first()` rows, and `_init` takes the setting)
- Modify: `game/view/around/around.gd` and `game/view/main.gd`, which make and pass it, like `RadioVolume`
- Test: `game/tests/test_dark_nights.gd`

**Interfaces:**
- Consumes: `SkyLight.night_brightness` (Task 1).
- Produces:
  - `NightBrightness` uses `volume` as the brightness (default 0.5, `settings_path` `"user://night.json"`), with
    `save_settings()`, `load_settings()` and `changed` as in `Volume`. Mute is unused.
  - `NightRow.new(setting: NightBrightness)` is a `ChunkySlider` only (0 to 1, step 0.05), saving on `drag_ended`, as `MusicRow`
    does without the mute button. Tooltip: "How bright nights are".
  - Main sets `_sky.night_brightness = night.volume` on `changed` and at start.

- [ ] **Step 1: Write the failing tests:**
  - `test_night_brightness_is_kept`: set 0.8, `save_settings()` to a test path under `user://`, load a new one from it, expect
    0.8.
  - `test_a_broken_night_file_means_the_default`: write `"nonsense"` to the path, load, expect 0.5.
- [ ] **Step 2: Run the suite and see them fail.**
- [ ] **Step 3: Implement.** The row's label is `SizeRow.named("Night")` in `Chunky.row([...], 12)`, placed after the "UI size"
  row.
- [ ] **Step 4: Run the suite and see them pass.** Then open the game at 1090x617, press Esc, and check the menu fits with no
  overflow (take a picture).
- [ ] **Step 5: Commit:** "A Night brightness slider in the Esc menu".

### Task 3: The list of lights

**Files:**
- Create: `game/view/lamp_list.gd` (`class_name LampList extends RefCounted`)
- Test: `game/tests/test_dark_nights.gd`

**Interfaces:**
- Produces:
  - A light is a Dictionary `{"at": Vector3, "reach": float, "color": Color}`. `reach` is the radius in map units where the pool
    ends. `color` carries the brightness (it can be over 1).
  - `const MOST := 48` and `const FADES_OVER := 2.0`.
  - `static func nearest(lights: Array, middle: Vector3, most := MOST) -> Array` returns at most `most` lights, nearest first.
    Each gets a `"share"` from 0 to 1. Lights within `FADES_OVER` of the cutoff (the distance of the first light left out) fade
    toward 0 as they near it. With no light left out, every share is 1.
  - `static func pack(lights: Array) -> Image`: a `FORMAT_RGBAF` image `MOST` wide and 2 high. Row 0 is `at.x, at.y, at.z,
    reach`. Row 1 is `color.r * share, color.g * share, color.b * share, 0`. Unused columns are zero.
  - `static func show(lights: Array) -> void` sets the shader globals `lamp_list` (an `ImageTexture` it keeps and updates) and
    `lamp_count`.

- [ ] **Step 1: Write the failing tests:**
  - `test_the_nearest_come_first`: five lights at x = 5, 1, 3, 9, 7 around the middle (0,0,0) with `most = 3` give x = 1, 3, 5.
  - `test_never_more_than_the_most`: 60 lights with the default give 48.
  - `test_past_the_most_they_fade_not_pop`: lights at x = 1 to 60 (one apart, `most` 48): the first has share 1, the 48th has
    share below 0.6, and shares never rise going outward.
  - `test_with_room_for_all_none_fade`: 3 lights with `most` 48 all have share 1.
  - `test_packed_where_the_shader_reads`: packing one light at (2,1,3), reach 5, colour (1, 0.5, 0.25), share 1 gives
    `get_pixel(0,0) == Color(2,1,3,5)` and `get_pixel(0,1) == Color(1,0.5,0.25,0)`. The image size is `Vector2i(48, 2)`.
- [ ] **Step 2: Run the suite and see them fail.**
- [ ] **Step 3: Implement** as in Interfaces. Declare `lamp_list` (`sampler2D`) and `lamp_count` (`int`, 0) in `project.godot`
  under `[shader_globals]`, next to `to_camera`.
- [ ] **Step 4: Run the suite and see them pass.**
- [ ] **Step 5: Commit:** "The nearest lights, as a list the shaders can read".

### Task 4: Lanterns, string lights and campfires become drawn lights

**Files:**
- Modify: `game/view/builds.gd` (`_add_light`, `step`, remove `MOST_LIGHTS`, the `OmniLight3D` and `_far`, add `lights()`)
- Modify: `game/view/sparks.gd` (the halo: `glow()`, `_glowing`, `_round_fade`)
- Test: `game/tests/test_dark_nights.gd`

**Interfaces:**
- Consumes: the light Dictionary from Task 3.
- Produces:
  - `Builds.lights() -> Array` of light Dictionaries for every finished, lit lantern, string light and campfire, from the
    brightness worked out in `step()`.
  - A lantern gives one light at the lamp, reach `LANTERN_REACH = 5.0` (about 10 tiles across).
  - String lights give three lights along the string, at its two quarter points and the middle, each with reach
    `STRING_REACH = 2.6`, which together make a long oval.
  - A campfire gives one light at the fire, reach `FIRE_REACH = 6.0`. It flickers in steps: reach and brightness change by up
    to about 8% a few times a second, held between changes.
  - Colours: lantern and string lights `Color("ffb060")`, campfire `Color("ff9a48")`. Brightness is tuned in Task 8.

- [ ] **Step 1: Write the failing tests** (build a `Builds`, `show_all` a state with one finished lantern, one string light and
  one campfire, as `test_comforts.gd` does):
  - `test_lit_lights_are_listed`: after `step(0.1, 23.0, 1.0, Vector2.ZERO)`, `lights()` has 1 + 3 + 1 = 5 entries.
  - `test_unlit_lights_are_not`: after `step(0.1, 12.0, 0.0, Vector2.ZERO)`, `lights()` is empty (the campfire is out at noon).
  - `test_no_engine_lights_on_lanterns`: no `OmniLight3D` is anywhere under the `Builds` node.
  - `test_a_lantern_reaches_twice_as_far`: the lantern's reach is `5.0`.
- [ ] **Step 2: Run the suite and see them fail.**
- [ ] **Step 3: Implement.** Halos:
  - Replace `_round_fade()`'s smooth gradient with a stepped radial texture of three hard rings, drawn with nearest filtering.
  - Make the outdoor halo bigger (tune it in Task 8).
  - Set `no_depth_test = true` and a high `render_priority` on it, so it draws over the treetops. Indoor halos come in step 3,
    so for now every halo does this.
- [ ] **Step 4: Run the suite and see them pass.**
- [ ] **Step 5: Commit:** "Lanterns, string lights and campfires are drawn lights with chunky halos".

### Task 5: Where the roofs are

**Files:**
- Modify: `game/view/houses.gd`
- Test: `game/tests/test_dark_nights.gd`

**Interfaces:**
- Produces:
  - `static func roofed(state: Dictionary) -> Dictionary`: `{cell: true}` for every cell in every roof in `state.roofs`, read as
    each roof's `cells`, built or not as `rules/roofs.gd` counts it. Check `Roofs` for which roofs count as on.
  - `Houses` keeps an `Image` the size of `Plot.SIZE`, one dot per tile (`FORMAT_R8`, 1 under a roof). It sets the shader
    global `roofed` (`sampler2D`) whenever `show_all` or `change` runs.

- [ ] **Step 1: Write the failing tests:**
  - `test_roofed_cells`: a state whose `roofs` has one roof over the 4x3 cells from (25,1) is `roofed()` on exactly those 12
    cells.
  - `test_no_roofs_old_save`: a state with no `roofs` key gives `{}`.
- [ ] **Step 2: Run the suite and see them fail.**
- [ ] **Step 3: Implement.** Declare `roofed` (`sampler2D`) in `project.godot` `[shader_globals]`.
- [ ] **Step 4: Run the suite and see them pass.**
- [ ] **Step 5: Commit:** "Shaders can tell which tiles are under a roof".

### Task 6: One shader include for the night, on every surface

**Files:**
- Create: `game/view/night.gdshaderinc`
- Modify: `game/view/block.gdshader`, `tree.gdshader`, `roof.gdshader`, `fine.gdshader`, `far_face.gdshader`,
  `person.gdshader`, `ground.gdshader`, `seen_through.gdshader`
- Modify: `game/project.godot` (`[shader_globals]`: `indoor_night` `vec3`, `ground_scroll` `vec2`)
- Modify: `game/view/pixel_screen.gd` (set `ground_scroll`, where it sets `scrolled`)
- Modify: `game/view/main.gd` (each frame: `LampList.show(LampList.nearest(_builds.lights(), middle))`, using the camera's
  middle on the ground; and set `indoor_night` from `_sky.taken()`)

**Interfaces:**
- Consumes: the globals `lamp_list` and `lamp_count` (Task 3), `roofed` (Task 5), and `SkyLight.taken()` (Task 1).
- Produces, in `night.gdshaderinc`:
  - `bool under_roof(vec3 spot)`: true when the spot's tile is in `roofed` and `spot.y <= 1.95` (the same height as `WALLS_TO`
    in `indoors.gdshaderinc`). Check that it doesn't clash with that name.
  - `vec3 lamplight(vec3 spot, vec2 dot)`: the sum of every listed light's pool at `spot`. `dot` is
    `FRAGCOORD.xy + ground_scroll`, the screen pixel stuck to the ground, as `finish.gdshader` does it.
  - `vec3 night_back(vec3 spot)`: `indoor_night` under a roof, else black.

- [ ] **Step 1: Write `night.gdshaderinc`.** The pool, which the spec fixes as stepped rings with a dithered edge:

  ```glsl
  // How much of a light reaches a spot: 1 at the lamp to 0 at its reach, in RINGS steps, with each step's edge broken by the
  // same checker the finished picture uses, so rings don't crawl.
  float pool(float far, float reach, vec2 dot) {
  	float left = clamp(1.0 - far / reach, 0.0, 1.0);
  	float stepped = floor(left * RINGS + checker(dot) * EDGE) / RINGS;
  	return clamp(stepped, 0.0, 1.0) * clamp(stepped, 0.0, 1.0);
  }
  ```

  - Use `checker()` from `finish.gdshaderinc`. Include that file, or copy only `checker()` if including it would pull in the
    `nearest_color` uniform; prefer moving `checker()` into its own small include that both use.
  - Start with `RINGS = 3.0` and `EDGE = 0.6`; tune in Task 8.
  - `lamplight` reads `lamp_list` with `texelFetch` (row 0, then row 1) for `i < lamp_count`. It adds `color * pool(distance,
    reach, dot)` and gently limits the total, as `sunglow()` does, so overlapping pools don't burn out.

- [ ] **Step 2: Wire it in.** Every listed shader includes `night.gdshaderinc` and adds `ALBEDO * (lamplight(spot, FRAGCOORD.xy
  + ground_scroll) + night_back(spot))` to `EMISSION`.
  - `ground.gdshader` has no `EMISSION` today: add the line after `ALBEDO`, and work out `spot` as it already does for `at`.
  - `seen_through.gdshader` lights itself from sun and sky; add the same term to whatever it outputs.
  - `person.gdshader` gets it too, so people in a pool are lit.
- [ ] **Step 3: Run the game** with the try-out script at 23.5 (`--hour 23.5 --friend`). Expected: no `SHADER ERROR` or
  `SCRIPT ERROR` lines, and warm stepped pools round the lantern, the string lights and the campfire.
- [ ] **Step 4: Check the rings don't crawl.**
  - Take pictures at 23.5 at two zooms (`-` and `=`) and two camera turns, and look at them. Rings must sit still on the ground,
    and only their position on screen should change.
  - Take a picture inside the room (`--x 26.5 --y 2.5`) at 23.5 and compare it with `before_inside.png`. It should be about as
    bright.
- [ ] **Step 5: Run the suite.** Only the known failure is allowed.
- [ ] **Step 6: Commit:** "Lamplight drawn on every surface, in stepped rings".

### Task 7: People and the work stay readable

**Files:**
- Modify: `game/view/block.gdshaderinc` (a `night_floor` global, and per material `uniform float lifts_at_night = 0.0`)
- Modify: `game/view/blocks.gd` (add `static func work() -> ShaderMaterial`, kept as `"work"`, on `block.gdshader` with
  `VIVID`, `lifts_at_night = 1.0`; set `lifts_at_night = 1.0` on `person()`, `people()` and `vivid()`; add `work()` to the
  `light_lamps`, `go_thin` and `cut_away` lists wherever `vivid()` is)
- Modify: `game/view/build_look.gd` (counter, prep table, workbench and fridge use `Blocks.work()` where they use `matte()`)
- Modify: `game/view/main.gd` or `sky.gd` (set the global `night_floor` from `dark`)
- Modify: `game/project.godot` (`night_floor` `float` global)
- Test: `game/tests/test_dark_nights.gd`

**Interfaces:**
- Consumes: `SkyLight.dark()` (Task 1).
- Produces: `shine(color)` adds `color.rgb * night_floor * lifts_at_night`. `night_floor` is `dark * NIGHT_FLOOR`, where
  `NIGHT_FLOOR` (start at 0.12) is scaled up a little by Night brightness. Tune it in Task 8.

- [ ] **Step 1: Write the failing test:** `test_work_stations_stand_out_at_night`. For each of `counter`, `prep_table`,
  `workbench` and `fridge`, the mesh `BuildLook` makes uses `Blocks.work()` on at least one surface, and `matte()` doesn't get
  `lifts_at_night`. Use whatever accessor `test_comforts.gd` or `test_building.gd` uses to reach a build's mesh.
- [ ] **Step 2: Run the suite and see it fail.**
- [ ] **Step 3: Implement** as in Interfaces.
- [ ] **Step 4: Run the suite and see it pass.**
- [ ] **Step 5: Commit:** "People, piles, crops and work stations stay readable at night".

### Task 8: Tune it from pictures, and check the speed

**Files:**
- Modify: the tuned constants in `day_light.gd`, `sky.gd`, `night.gdshaderinc`, `builds.gd`, `sparks.gd` and `blocks.gd` only
- Modify: `game/CHANGELOG.md` (one plain-English line under the next version, as the file does it)
- Possibly modify: `game/view/palette.gd`. Only if dark areas go blotchy, add at most two dark blues or ambers, and ask the owner
  before committing that.

- [ ] **Step 1: Take the after pictures** into the scratchpad `shots/` folder with the try-out script, at:
  - dusk (18.6), 7 pm, 8 pm (serving and planting), 9 pm and 11:30 pm in the clearing;
  - 11:30 pm in the forest (`--x 8.5 --y 14.5`) and inside the room (`--x 26.5 --y 2.5`);
  - 11:30 pm at Night brightness 0 and 1.
- [ ] **Step 2: Tune until:**
  - Dusk matches `before_dusk.png`.
  - At 11:30 pm open ground is dim blue, paths show faintly, and the forest under the trees is nearly black.
  - Each lantern's pool is about 10 tiles across, in 3 visible rings with a dithered edge.
  - Jo (the friend) shows as a figure with a name in the dark.
  - The counter and piles read at 8 pm.
  - Halos show over the treetops from the forest.
  - The inside matches `before_inside.png`.
  - Signs don't glare. Dim them at night only if they do.
- [ ] **Step 3: Check the speed.** Run the try-out script with 60 lanterns placed in rows and `--friend`, and print
  `Engine.get_frames_per_second()` after 5 seconds, then without lanterns. Expected: no more than about 10% slower. If it's
  slower, lower `LampList.MOST` until it isn't, and note it.
- [ ] **Step 4: Run the suite.** Only the known failure is allowed.
- [ ] **Step 5: Commit:** "Night tuned: bush dark, warm pools, readable work".
- [ ] **Step 6: Copy the before and after pictures** into the shared notes folder `dark-nights-shots/`, and write
  `dark-nights.md` there: what changed, the test result, and what's left for steps 2 and 3. That includes an indoor lantern's
  pool showing outside the walls until step 3.
