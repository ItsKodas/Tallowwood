# Livelier people, step 3: new looks. Implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Players and strangers get the trimmed new looks: a larger build, three heights, a few eyes, noses and mouths,
glasses, new hair, five new tops and a wide-brim hat. All of them are in the character creator. Strangers wear them by kind,
and a stranger's hi-vis is fluoro. Anyone made before the update still looks exactly as they did.

**Architecture:**
- **Six new fields go at the end of `Looks.CHOICES`, with today's look as each one's first choice:** `build`, `height`,
  `eyes`, `nose`, `mouth`, `glasses`. New values go at the end of the existing lists. `Looks.clean` already gives a missing
  field its first choice, so old characters, saves and remembered people keep today's look.
- **Build and height add no shapes.**
  - A larger build is today's body made wider by scales on the torso, limbs and boots. The head stays the same size.
  - Height is one scale on the whole person.
  - So `PersonLook.SHAPED_BY` doesn't change, and nothing new is warmed for them.
- **Eyes, noses, mouths and glasses add no shapes either.** In the game every face is drawn by `FarFace` a pixel at a time,
  so they go there. The creator and chat portraits draw close-up faces with `Figure`, so they go there too. The head shape
  in the game is drawn without a face and doesn't change.
- **Only the new hair, tops and hat add shapes:** 408 today, 630 after. `every_shape()` is rewritten to list each part's
  shapes from `SHAPED_BY` alone, instead of every whole look.
- **Far faces nobody is wearing are let go.** With 81 times as many face keys, a busy night would otherwise keep making new
  ones and never free them.
- **Today's rules for a stranger are frozen.** `RestTalk.look_of(id)` keeps drawing from today's lists. A remembered person
  from an old save is dressed by it, so they look the same. `Kinds.look_of` dresses everyone else from the new wardrobe.

**Not in this step:**
- **A choice of boots.** Everyone already wears work boots, so the tradie's "work boots" are already there.
- **Glasses on the far side of the head** (the arms to the ears). In the game they'd make three times the head shapes.
  The lenses and frames show from the front, which is what reads.
- **A mirror, the slim build, dress, skirt, walking stick, eyebrows and older-face lines.** These are held back by the
  design.
- **Posing far-off people every other frame.** Posing 40 people already took 2.44 ms on the owner's PC in step 2, about
  7 ms on a weak one, which is over the design's 3 ms. That's step 2's open item, and this step mustn't make it worse.

**Calls for the owner to check:**
- **The larger build is today's body made wider:**
  - the torso by 18%;
  - the arms, legs, shoulders and hips by 12%;
  - the boots by 5%.

  There is no belly shape. It's the cheapest way to make every top and pair of pants fit. The try-out also shows a bigger
  set for comparison. **A larger player checks it before it ships,** as the design says.
- **Height scales the whole person by 5%, head included.** Shorter is 0.95 and taller is 1.05.
- **Hi-vis tape glows faintly at dusk and at night wherever the person is,** using the glow the lamps already use. Real
  tape only catches headlights, but following every headlight would cost a light per car. **Today's hi-vis gets the tape
  too, so players already in hi-vis will glow at dusk.** That's the one change to an existing look.
- **Strangers nobody has met are dressed afresh,** so the stranger who'd have stopped as id 77 now looks different. Names,
  genders and everyone remembered stay the same.
- **Only tradies wear hi-vis, in "fluoro",** a stranger-only yellow-green. Other strangers' random tops never include
  hi-vis, so fluoro means "a tradie", about one stranger in six.
- **Grey and white hair, thinning hair and most glasses come from age,** not from the random draw, so they read as older.
  Sunnies stay rare: about a third of travellers, 5% of anyone else. Older people take their hat off half the time, so their hair shows.
- **Older female strangers aren't given thinning hair,** like the beard rule today. A player can pick anything.
- **A solo player who continues an old world keeps their look in it, plus any new choices from the look they last made in
  the creator.** If they never open the creator, nothing changes until the mirror comes.
- **Sunnies stay on at night.** A look doesn't change with the time of day. Only about one stranger in ten wears them.
- **Some shapes may still be unmade when a joiner's loading screen lifts.** The bench records how many. They're made one a
  frame after that, as in step 2.
- **The creator gets a third page, Face** (eyes, nose, mouth, beard). Glasses move next to the hat on Clothes. The Body tab
  gets a new icon of a figure with its arms out.
- **The face choices are three each:**
  - eyes: almond (today's), round, hooded;
  - nose: straight (today's), broad, long;
  - lips: medium (today's), full, thin.
  They're small at the game's distance. In the creator they're easy to see.
- **Going back to an earlier version** loses the new looks for good. A tradie it remembers takes a player colour then.
  The changelog says so.

**Tech Stack:** Godot 4.8, GDScript, gl_compatibility. Tests run headless with `tests/run.gd`.

**Spec:** `D:/Projects/Plan Ahead/docs/superpowers/specs/2026-12-17-livelier-people-design.md` (approved 17 December 2026).
This plan covers its step 3, "New looks". Steps 1 and 2 are merged.

**Where to work:** a new git worktree from `main`, branch `new-looks`, made with superpowers:using-git-worktrees. Paths
below are relative to its `game/` folder.

## Global Constraints

- **The new fields and values, first choice first:**

  | Field | Choices, in order |
  |---|---|
  | `build` (new) | `regular`, `larger` |
  | `height` (new) | `middle`, `short`, `tall` |
  | `eyes` (new) | `plain`, `round`, `hooded` |
  | `nose` (new) | `plain`, `broad`, `long` |
  | `mouth` (new) | `plain`, `full`, `thin` |
  | `glasses` (new) | `none`, `plain`, `sunnies` |
  | `hair` | today's seven, then `thinning`, `short_curly` |
  | `hair_color` | today's seven, then `white` |
  | `top` | today's six, then `cardigan`, `button`, `polo`, `longsleeve`, `hivis_polo` |
  | `hat` | today's five, then `widebrim` |

  New fields go after `pants_color` in `CHOICES`, in the order above. Nothing already in a list moves.
- **Sizes:**
  - `PersonLook.LARGER := {"torso": 1.18, "limbs": 1.12, "boots": 1.05}`. Shoulders and hips spread out sideways by the
    `limbs` figure, x only; the shoulders never rise.
  - `PersonLook.TALLER := {"middle": 1.0, "short": 0.95, "tall": 1.05}`.
- **Old characters and remembered people look exactly as before:**
  - A look missing a new field gets its first choice, never a random one. This covers a saved player, a remembered
    stranger, the hand-written cast, and the look this PC remembers for its own player.
  - `RestTalk.look_of(id)` gives exactly what it gives today for the ten old fields, from a frozen copy of today's lists,
    and first choices for the new ones.
- **Names and genders never change:** the step 2 pinned names (id 1 Mel, 2 Darren, 77 Narelle, 500 Luke, 501 Bev, 123457
  Lin, 1499999 Raj) still pass. A stranger's gender is `RestTalk.look_of(id).gender`.
- **Coming back to a world after the update:** any field the world's stored look lacks is taken from the look you bring.
  A field it already has stays as stored. This holds for a joiner and for the host.
- **Strangers never wear a player colour.**
  - A stranger's hi-vis (`hivis` or `hivis_polo`) is the new colour `fluoro`.
  - `fluoro` is in `PlainLook.PEOPLE`, not in `Looks.CHOICES.color`, and at least **0.3** from every player colour
    (straight-line RGB, 0 to 1). That's twice the soft shades' gap, because fluoro is bright.
  - A player's hi-vis and hi-vis polo are in their own colour, as today.
- **Nothing is locked to Male or Female.** Every new choice can be picked by either in the creator. Female strangers
  aren't given a beard, as today, or thinning hair.
- **Strangers' numbers are deterministic:** every draw comes from a seeded `RandomNumberGenerator`, never the global
  random functions, so every PC dresses a stranger the same way.
- **Shapes:**
  - `PersonLook.SHAPED_BY` doesn't change.
  - Shapes number exactly 630 (110 chests, 432 heads, 44 arm halves, 40 leg parts, 4 boots).
  - Draw calls a person stay at today's 13, against the design's mark of 25.
- **Collision is unchanged:** the walking radius and the room someone takes up don't depend on build or height.
- **Network and saves:**
  - Nothing new is sent but the six new fields inside a player's look, which already travels whole.
  - `SAVE_FORMAT`, `Traffic.SHOPPER_FIELDS` (6) and `VEHICLE_FIELDS` (9) don't change.
- **All words are pixel text,** through the creator's existing `PickButton` names and labels. Male and Female are still
  icons only.
- **Comments** in plain English, in the code's existing voice. Anything read from a Dictionary or untyped expression gets
  an explicit type.
- **Safety, from the owner's standing rules:**
  - Test windows open on the right-hand screen with `--position 4640,90`, with a temporary `game/override.cfg` holding
    `[display]` `window/size/no_focus=true` (delete it after, never commit it).
  - Try-out scripts set `Session.folder` to a test folder before hosting.
  - Close any Godot you started by its process id, never others.
  - Never push. Commit only on the `new-looks` branch.

## Review Focus

- **Someone who played before the update sees the same character after it.** That holds in the creator, the title
  screen, the phone, every old world they rejoin or host, a friend's PC, and old saves' remembered people. Today
  `Remembered.read` fills a missing field with a random pick, and `Faces.of` crashes on a hat it doesn't know. Pinned in
  Task 1 (`test_an_old_character_keeps_todays_look`, `test_old_looks_never_change`), Task 3
  (`test_every_look_has_a_small_face`) and Task 5 (`test_known_keeps_old_entries`).
- **Coming back takes the new choices you bring, once, as a joiner and as a host.** Pinned in Task 1
  (`test_first_rejoin_takes_new_choices`, `test_later_rejoins_keep_the_world_look`,
  `test_hosting_an_old_world_takes_new_choices`).
- **A busy night doesn't keep piling up faces.** Pinned in Task 4 (`test_far_faces_nobody_wears_are_let_go`) and the
  Task 7 memory mark.
- **A tall, short or larger person still fits the world:** feet don't slide, they sit on the seat, and their parts join up.
  This holds in the creator too, after its breathing has run. Pinned in Task 2 (`test_tall_feet_stay_put`,
  `test_heights_sit_on_the_seat`, `test_larger_limbs_are_wider`, `test_creator_keeps_the_build`).
- **A friend in yellow or green hi-vis is never lost among tradies,** and the creator fits the smallest window. Pinned in
  Task 1 (`test_fluoro_stands_apart`), Task 5 (`test_only_tradies_wear_fluoro`), Task 6
  (`test_every_button_fits_the_smallest_window`), and the Task 7 dusk picture.

---

### Task 1: New choices, with today's look first

**Files:**
- Modify: `net/looks.gd`, `rules/rest_talk.gd`, `net/session.gd` (`_let_in`, `look_in`), `view/around/remembered.gd`,
  `view/around/around.gd` (`_host`), `view/around/opening.gd`, `view/plain_look.gd` (`HAIR`, `PEOPLE`)
- Create: `tests/test_looks.gd` (`extends RefCounted`, like `test_shapes.gd`)
- Test: `tests/test_looks.gd`, `tests/test_session.gd`

**Interfaces:**
- Produces:
  - `Looks.CHOICES` with the Global Constraints lists.
  - `const Looks.HIVIS := ["hivis", "hivis_polo"]`.
  - `static func Looks.filled(look: Dictionary) -> Dictionary`: gives each missing field its first choice and touches
    nothing else. It doesn't check values (a stranger's soft shade stays). It returns `look` itself when nothing is missing,
    so it costs nothing on the hot path.
  - `static func Looks.surprise(gender: String, luck: RandomNumberGenerator = null) -> Dictionary`. With no luck, it
    makes its own randomised one. Every draw, the hat included, comes from `luck`:
    - `hat` is `"none"` 0.5, otherwise one of the five real hats;
    - `glasses` is none 0.75, plain 0.15, sunnies 0.1;
    - `build` is larger 0.3;
    - `height` is a third each;
    - a female gets `beard == "none"`.
  - `static func Looks.fill_from(stored: Dictionary, brought: Dictionary) -> Dictionary`: `stored`, with each field it
    lacks taken from `brought`.
  - `func Session.stored_look_in(save: Dictionary) -> Dictionary`: my look in a save as it was saved, uncleaned, or `{}`.
    `look_in` becomes `Looks.clean(stored_look_in(save))` when that's not empty.
  - The load screen's save buttons and figure (`opening.gd:177,196`) show
    `Looks.clean(Looks.fill_from(stored_look_in(save), _last_look))`, which is what carrying on will wear.
  - `const RestTalk.TODAY`: today's ten lists, exactly as on `main` now. `RestTalk.look_of(id)` draws from them in the same
    order and then fills the new fields through `Looks.filled`.
  - `PlainLook.HAIR.white` and `PlainLook.PEOPLE.fluoro`.

- [ ] **Step 1: Record today's stranger looks.** On the untouched branch, print `RestTalk.look_of(id)` for ids 1, 2, 77,
  500, 501, 123457 and 1499999. Paste the results into `tests/test_looks.gd` as `const PINNED_LOOKS := {id: look}`.
- [ ] **Step 2: Write the failing tests** in `tests/test_looks.gd`:
  - `test_new_fields_come_last`: `Looks.CHOICES.keys()` ends with the six new fields in order. Each existing list starts
    with exactly today's values in today's order.
  - `test_old_characters_look_the_same`: `Looks.clean(look)` of a look with only the ten old fields gives each new field
    its first choice and keeps the old ten.
  - `test_filled_keeps_soft_shades`: `Looks.filled` of the ten old fields with `color: "sage"` keeps `"sage"`. A full look
    comes back as the same dictionary (`is_same`).
  - `test_old_looks_never_change`: `RestTalk.look_of(id)` matches `PINNED_LOOKS[id]` in the ten old fields, and has first
    choices in the new ones.
  - `test_an_old_character_keeps_todays_look`: write a `connection_test.cfg` under a test folder with only today's ten
    fields and a name. `Remembered.read(folder).look` has first choices in all six new fields, every time over 20 reads.
  - `test_a_first_character_is_a_surprise`: with no file, over 50 reads, at least one look has a non-first `build`,
    `height` or `glasses`.
  - `test_surprise_follows_its_luck`: for 200 seeds, two RNGs with the same seed give equal looks, even with the global
    random seeded differently in between. Over 4000 seeded looks:
    - glasses none 70–80%;
    - larger 25–35%;
    - each height 28–39%;
    - hat none 45–55%;
    - every value of every field turns up;
    - no female has a beard.
  - `test_fluoro_stands_apart`: `PlainLook.PEOPLE.fluoro` is at least 0.3 from every `Looks.CHOICES.color` colour.
  - In `tests/test_session.gd`:
    - `test_first_rejoin_takes_new_choices`: Jo has played, and the world's stored look has only the ten old fields.
      Jo rejoins bringing `glasses: "sunnies"`, `build: "larger"` and a different hat. Jo's look in the world now has
      sunnies and larger, and keeps the old hat.
    - `test_later_rejoins_keep_the_world_look`: Jo leaves and rejoins bringing `glasses: "plain"`. It stays `"sunnies"`.
    - `test_hosting_an_old_world_takes_new_choices`: Sam hosts a save whose stored look for Sam has only the ten old
      fields, bringing `glasses: "sunnies"`. Sam's look has sunnies and keeps the stored hat.
  - The existing `test_names_never_change` and `test_whoever_comes_back_looks_the_same` keep passing unchanged.
- [ ] **Step 3: Run them and watch them fail.** Copy the files into `tests_only/` (untracked, delete after), run
  `godot --headless --path . --import`, then `godot --headless --path . -s tests/run.gd -- res://tests_only`.
  Expected: FAIL on the new fields, `filled`, `fill_from`, the remembered look and the host test.
- [ ] **Step 4: Implement.**
  - `Remembered.read` starts from `Looks.surprise` only when the file holds no look. If it holds any of today's fields, it
    starts from `Looks.clean({})` and puts on what's kept.
  - `Session._let_in`, for someone coming back, uses `Looks.clean(Looks.fill_from(stored, look))` where today it uses
    `Looks.clean(stored)`.
  - `Around._host` brings `Looks.fill_from(Session.stored_look_in(save), <the remembered or creator look>)` instead of
    `look_in(save)`, so the host path does the same.
  - The builder picks `white` (pale, cooler than `grey`) and `fluoro` (a yellow-green such as `a8e01c`, meeting the 0.3
    rule).
- [ ] **Step 5: Run the tests,** then `tests/test_kinds.gd`, `tests/test_known.gd` and `tests/test_shapes.gd`.
  Expected: the new tests pass. The others should still pass, because nothing dresses with the new values yet. Any test
  that draws a look missing a field gets fixed in Task 2 through `Looks.filled`; note those tests in the ledger.
- [ ] **Step 6: Commit** "Six new look choices, with everyone's look as it was first".

### Task 2: A larger build and three heights

**Files:**
- Modify: `view/person_look.gd` (`body`, `parts`), `view/person.gd` (`wear`, `_show_pose`, the sitting and lying poses,
  `above_head`), `view/limb.gd`, `view/creator/figure.gd` (`wear`, `_body`, `_process`, `_pose`, the arms),
  `view/creator/look_shot.gd` (`show_look`), `view/talk/portrait.gd` (`wear`)
- Test: `tests/test_people_looks.gd` (create, `extends RefCounted`), `tests/test_walk_style.gd`

**Interfaces:**
- Consumes: `Looks.filled`, the new fields.
- Produces:
  - `PersonLook.LARGER`, `PersonLook.TALLER` (Global Constraints).
  - `PersonLook.body(look)` also returns `"wide": Dictionary` (the `LARGER` figures, or 1s for regular) and
    `"tall": float`. Its `shoulders.x` and `hips` are multiplied by `wide.limbs`. `shoulders.y` is unchanged.
  - `Limb.thick: float = 1.0`. It widens the side-to-side and front-to-back columns in `_aim`, every pose.
  - `PersonLook.parts`, `PersonLook.body`, `Person.wear` and `Figure.wear` read the look through `Looks.filled`.
  - LookShots always draw at middle height and regular build, so their fixed cameras stay framed and pictures drawn at
    different times agree.
  - A chat portrait (`Portrait.BUST`) draws at middle height and keeps the build. The character panel's whole view of me
    (`Portrait.WHOLE`) keeps both, since a tall figure still fits it.

- [ ] **Step 1: Write the failing tests** in `tests/test_people_looks.gd`:
  - `test_build_and_height_add_no_shapes`: the part names from `PersonLook.parts` are the same for every build and height.
  - `test_larger_limbs_are_wider`: two Persons in the tree, one `regular` and one `larger`, otherwise the same, posed
    over 3 frames. The global bases' x and z lengths are 1.18 times as long for the torso, 1.12 for each limb part and
    1.05 for each boot, all ±0.01. The y lengths are the same.
  - `test_larger_shoulders_spread_not_rise`: `body(larger).shoulders.x == body(regular).shoulders.x * 1.12`, and
    `shoulders.y` is equal.
  - `test_height_scales_everyone`: a `tall` person's `above_head().y` is 1.05 times a `middle` one's, ±0.01. A `short`
    person's is 0.95 times.
  - `test_heights_sit_on_the_seat`: short, middle and tall people sitting on the same seat have their hips' global
    height within 0.015 of each other. Lying on a bed, a tall person's head and feet stay over the bed.
  - `test_creator_keeps_the_build`: a `Figure` in the tree wearing `larger`, after two frames of breathing, has its trunk
    1.18 times as wide, its legs 1.12 and its boots 1.05, all ±0.01, and its arms 1.12 times as thick, at the wider
    shoulders.
  - `test_creator_height_keeps_the_head_on`: a `tall` Figure's head sits on its neck exactly as a `middle` one's does,
    scaled 1.05 as a whole.
  - `test_hand_written_looks_still_draw`: `Person.wear(Chats.CAST[name])` for every cast member raises nothing and gives
    regular build, middle height.
  - In `tests/test_walk_style.gd`:
    - `test_tall_feet_stay_put`: as `test_feet_stay_put`, but for a `tall` person and a `short` one, in the tree. Read
      each planted boot's global position from the node. Neither slides more than 0.01.
    - `test_larger_feet_further_apart`: standing, a larger person's boots are further apart than a regular person's.
- [ ] **Step 2: Run and watch them fail.** Expected: FAIL, no `wide` or `tall`, and parts the same width.
- [ ] **Step 3: Implement.**
  - **`Person.wear`:**
    - sets `_body.scale` to `tall`;
    - sets `_torso.scale` to `Vector3(wide.torso, 1, wide.torso)`;
    - sets each limb's `thick` to `wide.limbs`.
  - **`_show_pose` (`person.gd:647`)** widens the boots' transform by `wide.boots` in x and z every pose, because it
    overwrites the transform.
  - **Distances on the ground are divided by `tall`,** so they stay put in the scaled body. That covers the stride, feet
    apart, the side-step and the seat height in sitting (`_sits`, `person.gd:499`). Lying is the other way round: `HALF`
    is applied outside the scaled body (`person.gd:607`), so it's multiplied by `tall`.
  - **Feet apart grow with the hips:** standing `FEET_APART` and walking `Gait.APART` both get `hips - regular hips` added.
  - **`above_head`** includes the height.
  - **`Figure`** makes its own meshes, which aren't shared or warmed, and its body is one mesh of trunk, legs and boots
    (`figure.gd:249`).
    - `_body` builds each piece at its own `LARGER` width, through a new `Blocks.widen(from: int, middle: Vector3,
      by: float)`. It widens the points added since `from` about `middle`, in x and z, and fixes their normals. The
      trunk takes `torso`, each leg `limbs`, and each boot (the first two lofts of `_leg`) `boots`.
    - The legs sit at `side * LEGS_OUT * wide.limbs`, as the hips spread in the game.
    - Posed arms are `Limb`s made in `feel()`, after `wear()`, so they get `thick` there too. `Limb._aim` is static, so
      `thick` is passed in.
    - The arm positions (`build.arm.x` in `wear`, `_target` and `_pose`) spread by `wide.limbs`.
    - Height goes on the Figure node's own scale, so the head and arms stay joined.
  - **`LookShot.show_look`** sets `height` to `middle` and `build` to `regular` before wearing. **`Portrait.wear`** sets
    `height` to `middle` for a `BUST` only.
- [ ] **Step 4: Run the tests,** plus `tests/test_moves.gd`, `tests/test_walk_style.gd` and `tests/test_shapes.gd`.
  Expected: all pass.
- [ ] **Step 5: Commit** "A larger build and three heights, without a single new shape".

### Task 3: New hair, tops and hat, and tape that shines

**Files:**
- Modify: `view/creator/figure.gd` (`_hair`, `_hat`, the torso and `arm`), `view/person_look.gd` (`every_shape`),
  `view/around/faces.gd` (`HATS`)
- Test: `tests/test_people_looks.gd`, `tests/test_shapes.gd`

**Interfaces:**
- Consumes: the new values from Task 1.
- Produces:
  - `const Figure.TAPE`: today's `SHINY` with alpha `0.6`. Every hi-vis tape and strap uses it, so `shine()` lifts it at
    dusk.
  - `PersonLook.every_shape() -> Array[Dictionary]`: one entry per shape name, 630 in all, made from `SHAPED_BY` alone.
  - `Faces.HATS.widebrim`.

- [ ] **Step 1: Write the failing tests:**
  - `test_every_new_piece_has_its_own_shape`: for each new `hair`, `top` and `hat`, the part it shapes (the chest for a
    top) has vertex positions unlike every other value of that field, for both genders.
  - `test_hivis_tape_shines`: the `hivis` and `hivis_polo` chests have vertices with alpha between 0.5 and 0.7. No other
    top's chest has any vertex with alpha below 1.
  - `test_white_hair_is_its_own_colour`: `PlainLook.hair` gives different colours for `white` and `grey`, on every skin.
  - `test_every_look_has_a_small_face`: `Faces.of` raises nothing for every value of every field, against a full look.
  - In `tests/test_shapes.gd`:
    - `test_every_shape_once`: `every_shape()` has 630 entries, no name twice, and every part of
      `parts(Looks.surprise(...))` over 300 looks is among them.
    - `test_listing_every_shape_is_quick`: `every_shape()` takes under 50 ms.
    - The existing `test_shared_shapes_draw_the_same_colours` runs over the new tops and hair too. Widen its looks if it
      picks from a fixed list.
- [ ] **Step 2: Run and watch them fail.** Expected: FAIL, the new values draw as nothing or as the fallback, and
  `Faces.of` crashes on `widebrim`.
- [ ] **Step 3: Draw them in `Figure`,** in the style of what's there:
  - **`thinning`:** the low ring round the back and sides only, with no crown and no fringe, with or without a hat.
  - **`short_curly`:** smaller lumps, close to the head, in two rows, and no tall crown.
  - **`cardigan`:** long sleeves; an open front showing a `CREAM` strip down the middle; buttons.
  - **`button`:** long sleeves with cuffs, a collar, a placket of buttons, and no pocket.
  - **`polo`:** short sleeves, a soft collar, and a short placket.
  - **`longsleeve`:** today's `work` shirt with long sleeves, and two flapped pockets.
  - **`hivis_polo`:** the polo, two-tone like `hivis` (`NAVY` below the split), with one ring of `TAPE`.
  - **`widebrim`:** a straw-hat shape with a wider brim, in brown felt with a darker band, and its own tipped-back form for
    out on the land. Also add it to `Faces.HATS` as pixel rows in the same style.
  - Change `hivis`'s tape and straps from `SHINY` to `TAPE`.
  - Rewrite `every_shape` as one product per part over its own fields.
- [ ] **Step 4: Run the tests,** plus the whole `tests/test_shapes.gd`. Expected: all pass.
- [ ] **Step 5: Commit** "Two new hairstyles, five new tops and a wide-brim hat; hi-vis tape catches the dusk".

### Task 4: Eyes, noses, mouths and glasses, and letting faces go

**Files:**
- Modify: `view/far_face.gd`, `view/creator/figure.gd` (`face`, `_eye`, `_mouth`, the nose, a new `_glasses`),
  `view/highway.gd` (where a stranger is forgotten)
- Test: `tests/test_people_looks.gd`, `tests/test_highway.gd`

**Interfaces:**
- Consumes: `Looks.filled`.
- Produces:
  - `FarFace.FIELDS` adds `eyes`, `nose`, `mouth`, `glasses`. `FarFace.key_of` reads through `Looks.filled`.
  - New inks in `FarFace._make`: `F` for a frame (a mid grey-brown, never `Figure.INK`), `S` for a lens, `Q` for a lens
    glint. None of them shares a colour with `W` or `K`.
  - `static var FarFace.wearers := {}`, a count of people wearing each face key. A Person counts its key in on
    `_enter_tree` and on `wear` (counting the old one out), and out on `_exit_tree`. A key whose count reaches 0 is
    erased.
  - `static func FarFace.let_go() -> void`: erases every `"far face "` entry whose key nobody wears, whatever expression
    it is. An entry's key is everything from its first `[` (`name.substr(name.find("["))`); names with no `[` (the
    material `"far face"` and the sweat drops) are skipped. Every face of anyone still here stays, blinks included.
  - `static func Figure._glasses(blocks: Blocks, look: Dictionary) -> void`, called from `face` only when not far off.

- [ ] **Step 1: Write the failing tests:**
  - `test_head_shapes_ignore_the_face`: the head part's name is the same for every eyes, nose, mouth and glasses.
  - `test_each_face_choice_shows_close_up`: at size 3, `FarFace.of` makes different vertex colours or positions for each
    value of `eyes`, `nose`, `mouth` and `glasses`. The same goes for `Figure.face(look)`'s blocks.
  - `test_eye_choices_only_change_open_eyes`: for the `shut`, `glad` and `squint` faces, `round` and `hooded` eyes draw
    exactly what `plain` eyes draw.
  - `test_sunnies_hide_the_eyes`: with `glasses == "sunnies"`, at sizes 1 to 3, no vertex in the eye rows has the `W` or
    `K` ink, for every face in `FarFace.FACES`.
  - `test_plain_glasses_keep_the_eyes`: with `glasses == "plain"`, the pupils are still there at sizes 2 and 3, and no
    frame pixel is above the eyes at sizes 1 and 2.
  - `test_faces_need_a_key_once`: `FarFace.keys_made` goes up by one for each `wear`, as today.
  - In `tests/test_highway.gd`, `test_far_faces_nobody_wears_are_let_go`: 500 strangers with different looks come, show a
    few faces each and go. Afterwards, every `"far face "` entry in `Blocks.kept` belongs to a key someone still here
    wears.
  - `test_faces_of_people_here_stay`: someone who blinks, glances and smiles, then stays while `let_go()` runs, still has
    all those faces kept: a blink doesn't remake a mesh.
- [ ] **Step 2: Run and watch them fail.**
- [ ] **Step 3: Implement.**
  - **In `FarFace`, only for the open-eye sets (`open`, `bright`, `left`, `right`):**
    - `round` eyes make the pupil a row taller, not more white;
    - `hooded` eyes put the lid (`D`) in place of the lash row at size 3, and over half the eye at size 2.
  - **Noses and mouths, at sizes 2 and 3:** `broad` and `long` noses widen or lengthen `NOSES`. `full` and `thin` mouths
    make the lips stronger or closer to the skin, and `full` adds a soft lower row at size 3.
  - **Glasses in `FarFace`** are drawn after the eyes, as a pair:
    - plain glasses: `F` pixels at the sides and bottom of each eye at sizes 2 and 3, and one beside each eye at size 1,
      never across the top;
    - sunnies: `S` lens pixels in place of the eye rows at sizes 0 to 3, with a `Q` glint at size 3.
  - **`Highway`** calls `FarFace.let_go()` when it forgets a stranger, and `Folks` when a player leaves, at most once a
    second.
  - **In `Figure`, close up:** the same choices as boxes.
    - Round eyes have a taller pupil, and hooded ones a resting lid.
    - The broad nose is 1.45 times as wide, and the long one reaches lower.
    - Full lips are fuller, and thin ones thinner.
    - Plain glasses are two thin frames in the `F` colour, with a bridge. Sunnies are two dark lenses and a bridge.
- [ ] **Step 4: Run the tests,** plus `tests/test_manner.gd` and `tests/test_glances.gd`. Expected: all pass, apart from
  the known glances flake.
- [ ] **Step 5: Commit** "Eyes, noses, mouths and glasses, a pixel at a time, and faces nobody wears are let go".

### Task 5: Strangers wear the new wardrobe

**Files:**
- Modify: `rules/kinds.gd`
- Test: `tests/test_kinds.gd`, `tests/test_known.gd`

**Interfaces:**
- Consumes: `Looks.surprise(gender, luck)`, `Looks.HIVIS`, `PlainLook.PEOPLE.fluoro`, `RestTalk.look_of`.
- Produces:
  - `Kinds.SIGNATURE`:

    | Kind | Signature pieces |
    |---|---|
    | local | `top: [cardigan, button]`, `hat: [none]` |
    | farmer | `top: [longsleeve, flannel]`, `hat: [widebrim, straw]` |
    | tradie | `top: [hivis, hivis_polo]`, `pants: [cargo, shorts]` |
    | trucker | `top: [flannel, singlet]`, `hat: [cap]` |
    | traveller | `glasses: [sunnies, none]`, `hat: [bucket, none]` |

    The `none` in the traveller's lists halves those two pieces, to about 40% each.
  - **`const Kinds.OLD_ONLY := {"hair_color": ["grey", "white"], "hair": ["thinning"]}`.** These come only from age.
  - **`const Kinds.OLD_HAIR := {"grey": 0.4, "white": 0.35}`, `const Kinds.THINNING := 0.3` and
    `const Kinds.OLD_GLASSES := 0.6`, `const Kinds.OLD_HAT_OFF := 0.5`.** They replace `Kinds.GREY`.
  - **`Kinds.look_of(id, kind)`:**
    1. Start from `Looks.surprise(RestTalk.look_of(id).gender, luck "wardrobe")`.
    2. With the same luck, redraw any `top` in `Looks.HIVIS`, any `OLD_ONLY` value, and `glasses == "sunnies"` 50% of
       the time. A redraw is from the list without those values. This brings sunnies down to about 5%.
    3. Put on each signature piece with the `"dress"` luck and `SIGNATURE_CHANCE`, as today.
    4. Hi-vis tops get `fluoro`; every other colour goes through `SOFT`.
    5. An older person's look changes, from the `"dress"` luck after the signature draws:
       - hair is grey 0.4 or white 0.35, or else stays as it was;
       - a male's hair is `thinning` with chance 0.3;
       - a hat other than none or a cap comes off half the time, so their hair shows;
       - anyone without plain glasses gets them with chance 0.6, sunnies included.

       Worked through for each kind, farmers are the hardest case, because of their hats. About 80% of them show their
       age, and about 84% of older travellers.

- [ ] **Step 1: Write the failing tests** in `tests/test_kinds.gd`:
  - `test_only_tradies_wear_fluoro`: over 3000 ids and every kind, a look's top is in `Looks.HIVIS` only for tradies, and
    its colour is then `fluoro`. No other look has `fluoro`.
  - `test_tradies_wear_hivis`: tradies wear a hi-vis top at least 70% of the time.
  - `test_new_pieces_turn_up`: over 3000 ids across all kinds, every value of every field turns up on some stranger.
    The exception is `color`, which must be soft or fluoro.
  - `test_builds_and_heights_spread`: every kind has both builds and all three heights, for both genders and both ages.
  - `test_grey_means_older`: no stranger who isn't old has grey or white hair, or thinning hair.
  - `test_older_people_read_older`: over at least 1000 old ids for each kind, at least 75% have something you can see:
    grey or white hair, or thinning hair, under no hat or a cap (grey or white counts only on a head with hair); or plain
    glasses.
  - `test_sunnies_are_rare`: 25–45% of travellers wear sunnies, and 3–7% of everyone else who isn't old.
  - `test_female_strangers_never_thin`: no female stranger has thinning hair or a beard.
  - Replace `test_rest_is_todays` with `test_wardrobe_follows_the_number`: the same id and kind give equal looks.
    `test_gender_is_todays`, `test_names_never_change` and `test_no_stranger_wears_a_player_colour` keep passing.
  - Update `test_signature_pieces_show` and `test_older_go_grey` to the new tables. Drop `test_no_stranger_hivis`.
  - In `tests/test_known.gd`, `test_known_keeps_old_entries`: a step 2 `known` entry with only the ten old fields keeps
    them after `Known.drop_bad`, and gets first choices in the new six. Also, an entry with `color: "fluoro"` keeps it.
- [ ] **Step 2: Run and watch them fail.**
- [ ] **Step 3: Implement `Kinds.look_of`** as in Interfaces. `Known` needs no change: `drop_bad` already checks every
  `Looks.CHOICES` field and falls back to the frozen `RestTalk.look_of`.
- [ ] **Step 4: Run `tests/test_kinds.gd`, `tests/test_known.gd`, `tests/test_highway.gd` and `tests/test_traffic.gd`.**
  Expected: all pass.
- [ ] **Step 5: Commit** "Strangers wear the new wardrobe by their kind; only tradies wear fluoro, and grey means older".

### Task 6: The creator

**Files:**
- Modify: `view/creator/creator.gd`, `view/creator/look_shot.gd` (`VIEWS` needs)
- Create: `tests/test_creator.gd`

**Interfaces:**
- Consumes: everything above.
- Produces:
  - Three pages, in this order:

    | Page | Rows |
    |---|---|
    | Body | Skin, Build, Height, Hair, hair colour |
    | Face | Eyes, Nose, Mouth, Beard |
    | Clothes | Hat, Glasses, Shirt, colour, Pants, pants colour |

  - `const Creator.FACE_PAGE := "Face"`.
  - A field-to-page table replaces the `BODY if field in ["hair", "beard"] else CLOTHES` test in `_pick_shots`.
  - The words under the mouse are added to `NAMES`. Their order there is the buttons' order, so height lists short
    first.

    | Field | Words, in button order |
    |---|---|
    | build | "Medium build", "Larger build" |
    | height | "Short", "Medium height", "Tall" |
    | eyes | "Almond eyes", "Round eyes", "Hooded eyes" |
    | nose | "Straight nose", "Broad nose", "Long nose" |
    | mouth | "Medium lips", "Full lips", "Thin lips" |
    | glasses | "No glasses", "Glasses", "Sunnies" |
    | hair | "Thinning", "Short curly" |
    | hair_color | "White hair" |
    | top | "Cardigan", "Button shirt", "Polo", "Long-sleeve work shirt", "Hi-vis polo" |
    | hat | "Wide-brim hat" |

  - **The pictures:**
    - build and height buttons are drawn little figures, in the creator's `drawn()` style: a medium and a wider one, and
      a short, medium and tall one 8, 9 and 10 pixels high;
    - eyes, nose, mouth, beard and glasses buttons are `LookShot("face")` shots;
    - the Body tab's icon is a figure with its arms out, unlike any build or height picture;
    - the Face tab takes today's `FACE` icon.
  - **`LookShot.VIEWS`:** `face` and `head` need `eyes`, `nose`, `mouth` and `glasses`.

- [ ] **Step 1: Write the failing tests** in `tests/test_creator.gd`. Build a `Creator` as `Opening` does, in the real
  window resized to 740 × 620 the way `test_backpack_screen.gd:98` resizes it, at every UI size.
  - `test_every_choice_has_a_button`: every value of every `Looks.CHOICES` field has a button, except `skin` and
    `color`, which are swatches.
  - `test_every_button_fits_the_smallest_window`: on each page, every button's rect lies inside the window, with the
    page shown.
  - `test_choosing_shows_it`: pressing "Larger build" makes `creator.look.build == "larger"`, and two frames later the
    figure's torso is wider. Pressing "Sunnies" sets `glasses`.
  - `test_an_old_look_opens`: a `starts_as` look with only the ten old fields opens without error, with every new field
    on its first choice.
- [ ] **Step 2: Run and watch them fail.**
- [ ] **Step 3: Implement.**
  - **Rows of more than six pictures wrap onto two lines,** so Hair (9) and Shirt (11) fit. The colour swatch rows don't
    wrap.
  - **The starting look** goes through `Looks.clean`.
  - **If the Clothes page doesn't fit** at the smallest window, Glasses moves to the Face page, under Beard. That's
    decided once while building, in the field-to-page table too, so its pictures are drawn on the page they're on.
- [ ] **Step 4: Run the tests,** plus the full suite in the background (about 6 minutes). Expected: all pass, apart from
  the known flakes (the car-park timing tests, `test_leaving_tips_back`, `test_build_clicks` and the glances flake), each
  passing when run alone.
- [ ] **Step 5: Commit** "The creator has a Face page, and every new look on it".

### Task 7: Measure it, see it working, and the changelog

**Files:**
- Modify: `tests/bench_people_body.gd`, `CHANGELOG.md`

- [ ] **Step 1: Bench** on the owner's PC.
  - **Set up the bench:**
    - give the crowds the new looks (random through `Looks.surprise`, and strangers through `Kinds`);
    - in the memory run, give each stranger about 60 frames and a few faces;
    - read video memory (`Performance.RENDER_VIDEO_MEM_USED`) as well as static memory.
  - **Pass marks.** No number may be more than 10% worse than step 2's:

    | Check | Step 2, owner's PC (ledger, 17 Dec) | Step 3's mark, owner's PC |
    |---|---|---|
    | 20+6, slowest 1% | 3.9 ms | as step 2, +10% |
    | 40+10, slowest 1% | 9.1 ms | as step 2, +10% |
    | Posing 40 | 2.44 ms | as step 2, +10% |
    | Host average | 1.204 ms | as step 2, +10% |
    | A car pulling in | 0.65 ms (3.30 ms with a shape to make) | as step 2, +10% |
    | Cold join | at most 10.85 ms a frame | as step 2, +10% |
    | Making every shape | 1052 ms | under 1.75 s |
    | Memory, second hour, static plus video | — | grows under 10 MB |
    | Draw calls a person | 13 | 13 |

  - **Take the median of three runs** for each number, since the slowest frames vary from run to run.
  - **Also record** how many shapes are still unmade when a joiner's loading screen lifts.
  - **Write all the numbers in the ledger.** Tell the owner they're from the owner's PC; a weak PC is about three times
    slower.
- [ ] **Step 2: See it in the game.** Use a try-out script, a test folder, the right-hand screen and no focus. Take
  pictures of:
  - each creator page, at the smallest window and at full size;
  - a short, middle and tall person, medium and larger, side by side: standing, walking, sitting at a table, lying in
    bed and carrying a box. Repeat with a bigger larger build (torso 1.26, limbs 1.18) for the owner to compare;
  - **at dusk, a friend in yellow hi-vis and one in green hi-vis among tradies in fluoro,** and the tape indoors;
  - close-ups of faces with each eye, nose, mouth and glasses choice, facing and three-quarter turned, at the game's
    distance and close;
  - the chat portrait of a cast member, which looks as before;
  - the phone's contacts with a farmer in a wide-brim hat.

  Look at them yourself, and send the owner the crowd, dusk, larger-build and creator pictures.
- [ ] **Step 3: Changelog,** under the 0.4.2 heading, in the file's voice:
  - "New looks: a larger build, three heights, eyes, noses, mouths, glasses, two hairstyles, white hair, five new tops and a
    wide-brim hat, for you and for everyone who stops."
  - "Tradies wear fluoro hi-vis, and hi-vis tape catches the light at dusk, yours too."
  - "Going back to an earlier version loses the new looks for good, and a tradie you've met there swaps their fluoro for
    one of our colours."
- [ ] **Step 4: Run the full suite** in the background. Expected: as in Task 6.
- [ ] **Step 5: Commit** "Measured and seen: the new looks".
