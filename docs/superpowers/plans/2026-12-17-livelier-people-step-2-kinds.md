# Livelier people, step 2: kinds of people, in today's clothes. Implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Every stranger is one of five kinds (local, farmer, tradie, trucker, traveller). Their vehicle and number choose the
kind. The kind gives them a signature piece or two from today's wardrobe, their range of walks and their habits. Strangers
wear softer shades than the players' eight colours. Anyone the game remembers keeps their kind and look in the save. Body
shapes are shared and each person brings only their colours, so a car pulling in costs almost nothing and memory stops
growing.

**Architecture:**
- **What a person is** is worked out the same way on every PC from their number and their vehicle's kind, as clothes are
  today:
  - `Kinds` (new, `rules/kinds.gd`) holds the five kinds' numbers, picks a kind and dresses a stranger.
  - `Moving`, `WalkStyle` and `Glances` take the kind.
- **Who the game remembers** is a new saved book, `state.known = {id: {"kind", "look"}}`:
  - It's written by one new change, `{"do": "know"}`, which the host sends when someone becomes a regular, a contact or
    staff. Every PC applies it.
  - `Known` (new, `rules/known.gd`) reads the book first and falls back to `Kinds`. It also fills the book for old saves.
- **Shapes and colours apart:** `PersonLook` keeps one mesh per shape, keyed without colours.
  - Each vertex carries a fixed colour plus how much of the person's skin, shirt, pants and hair it takes.
  - `person.gdshader` mixes in each person's four colours.
  - The weights come from building each shape three times with probe colours, so `Figure`'s drawing code barely changes.

**Not in this step:**
- **The townsfolk's own range of numbers** waits for the town, which doesn't exist yet. `Kinds.of` is what it will call.
- **"Letting go of parts nobody is wearing."** Once shapes are shared, there are only a few hundred of them, so nothing
  keeps growing.

**Calls for the owner to check:**
- **No stranger wears today's hi-vis until step 3,** because today's hi-vis takes its shirt colour, and fluoro would
  clash with a player in yellow or orange. Tradies wear work shirts and cargos meanwhile.
- **An older person's look in this step is only grey hair.** White and thinning hair and glasses come in step 3.
- **People remembered from an older save keep exactly today's look,** as the design says, so a staff member or contact
  from before the update may still wear a player colour, or hi-vis in their own colour. The plan review offered another
  way: soften only their shirt colour once, keeping their face and clothes.
- **Food customers pause and stretch a little more** than in step 1: pausing goes from 0.30 to about 0.36, and stretching
  from 0.15 to about 0.27, because more of those who come by car are locals and travellers. No sale is lost:
  - patience only counts the time today's walk would take;
  - pauses only happen while there's room to spare.

**Tech Stack:** Godot 4.8, GDScript, gl_compatibility. Tests run headless with `tests/run.gd`.

**Spec:** `D:/Projects/Plan Ahead/docs/superpowers/specs/2026-12-17-livelier-people-design.md` (approved 17 December 2026).
This plan covers only its step 2, "Kinds of people, in today's clothes". Step 1 ("Moving") is merged; step 3 (new looks) gets
its own plan.

**Where to work:** a new git worktree from `main`, branch `kinds-of-people`, made with superpowers:using-git-worktrees. Paths
below are relative to its `game/` folder.

## Global Constraints

- **The five kinds, picked within the vehicle:**

  | Vehicle | Kinds |
  |---|---|
  | `semi` | trucker |
  | `ute` | farmer 50%, tradie 50% |
  | `caravan` | traveller |
  | `car` | local 40%, traveller 30%, farmer 15%, tradie 15% |
  | `truck`, `ambulance`, anything else | local (nobody gets out of these) |

  The vehicle is still chosen first, exactly as today (`Traffic.KINDS`, `add_hungry` by `"car"`). The vehicle mix, parking
  and demand don't change.
- **Per-person numbers come from the id only,** through `RandomNumberGenerator` with `seed = hash([id, "<salt>"])` and a new
  salt for each new use (`"kind"`, `"dress"`, `"old"`). Never the global `randf()`.
- **Names and genders never change:**
  - `RestTalk.look_of(id)` and `RestTalk.name_of(id)` stay exactly as they are. They are "today's rules".
  - A stranger's gender is always `RestTalk.look_of(id).gender`.
  - Pinned names: id 1 Mel, 2 Darren, 77 Narelle, 500 Luke, 501 Bev, 123457 Lin, 1499999 Raj.
- **Players are untouched:** `Looks.CHOICES` and its lists don't change, players' looks, colours and walks stay as today, and
  so does the character creator. No new words on screen.
- **Strangers never wear a player colour:**
  - Their `color` is one of eight new soft shades: `brick`, `rust`, `mustard`, `sage`, `denim`, `mauve`, `rose`, `stone`.
  - These are added to `PlainLook.PEOPLE`, but not to `Looks.CHOICES.color`.
  - Each is at least `0.15` away (straight-line RGB, 0 to 1) from every player colour.
  - `Kinds.SOFT` maps each player colour to its soft shade, one to one.
- **No stranger wears today's `hivis` top.** Today's hi-vis is coloured by its shirt colour, and step 3 brings the two-tone
  stranger hi-vis. Until then, a stranger whose top would be `hivis` wears `work`.
- **Speeds by kind,** in cells a second, before age:

  | Kind | Speed range |
  |---|---|
  | local | 1.8–2.35 |
  | traveller | 2.0–2.4 |
  | farmer | 2.0–2.4 |
  | tradie | 2.15–2.4 |
  | trucker | 1.85–2.3 |

  - **Nobody is ever below `1.4` or above `2.4`.**
  - **Food customers (all car kinds, weighted by the car mix) average `2.1 ± 0.03`.** That's `2.107` by these numbers.
  - Staff still walk at exactly `Staff.WALK` (`2.1`), never pause and never stretch.
  - With `Traffic.lively = false`, everything is as today.
- **Age is a trait of any kind.** It decides the chance of being older:

  | Kind | Chance of being older |
  |---|---|
  | local | 0.35 |
  | traveller | 0.35 |
  | farmer | 0.2 |
  | trucker | 0.1 |
  | tradie | 0.05 |

  An older person walks one of three ways:
  - **Slower,** half of them: speed × `0.8`, never below `1.4`.
  - **A slight stoop,** 35%: walk lean + `0.06`.
  - **Brisk,** 15%: speed × `1.08`, never above `2.4`.

  Older people get grey hair 70% of the time. No other part of their look changes. Nothing about age is a joke: no extra
  bounce, roll or wobble.
- **Habits by kind:**

  | Kind | Pause chance on the way back | Stretch chance after the drive | Sitting time × |
  |---|---|---|---|
  | local | 0.45 | 0.1 | 1.2 |
  | traveller | 0.4 | 0.6 | 1 |
  | farmer | 0.3 | 0.15 | 1 |
  | trucker | 0.25 | 1.0 | 1 |
  | tradie | 0.1 | 0.15 | 0.83 |

  Across the whole vehicle mix, the average pause chance stays `0.3 ± 0.02`.
  **Sitting time × applies only to rest visitors** (`SITS_FOR`), never to anyone eating (`Dishes.EATS_FOR`): every eater
  comes by car, where locals are 40%, so it would keep seats full longer and cost the seat bonus. Rest visitors' sitting
  stays within 2% of today's across the vehicle mix. `Traffic.SITS_FOR`, `Dishes.EATS_FOR` and all patience constants keep
  their values.
- **Network and saves:**
  - `Traffic.SHOPPER_FIELDS` stays `6` and `VEHICLE_FIELDS` stays `9`.
  - The only new thing sent is the `"know"` change, and the only new thing saved is `state.known`.
  - `SAVE_FORMAT` doesn't change: an older build ignores `known`.
  - `Phone.drop_bad`'s contact shape (`{kind, day}`) and staff's `look` (an int id) don't change.
- **Draw calls stay at today's 25 a person or fewer.** Every existing test keeps passing.
- Comments in plain English, in the code's existing voice. Anything read from a Dictionary or untyped expression gets an
  explicit type.
- **Safety, from the owner's standing rules:**
  - Test windows open on the right-hand screen with `--position 4640,90`, with a temporary `game/override.cfg` holding
    `[display]` `window/size/no_focus=true` (delete it after, never commit it).
  - Try-out scripts set `Session.folder` to a test folder before hosting.
  - Close any Godot you started by its process id, never others.
  - Never push. Commit only on the `kinds-of-people` branch.

## Review Focus

- **Someone you've met never changes.** This covers a contact, a staff member and a regular. They keep the same face,
  clothes, name and kind before and after this update, after saving and loading, on a friend's PC who joins later, and
  when staff turn up for a shift by car though they were hired off a semi. Pinned in Task 4 (`test_old_save_keeps_faces`,
  `test_staff_keep_their_kind_by_car`, `test_known_reaches_every_pc`, `test_known_survives_a_reload`).
- **A friend's shirt colour never shows up on a stranger,** hats included. Pinned in Task 2 (`test_no_stranger_wears_a_player_colour`,
  `test_soft_shades_stand_apart`).
- **Players look exactly as before,** colour for colour, after shapes and colours are split. Pinned in Task 6
  (`test_shared_shapes_draw_the_same_colours`).
- **Food customers walk 2.1 on average, and sitting and pausing average as today,** so no sale is lost to the kinds. Pinned
  in Task 3 (`test_food_customers_average_today`, `test_sitting_averages_today`, `test_pausing_averages_today`).
- **A car pulling in, or a friend joining mid-rush, doesn't stutter,** and memory stops growing as strangers come and go.
  Pinned in Task 6 (`test_shapes_stop_growing`) and Task 7 (`test_one_new_person_a_frame`, and the bench).

---

### Task 1: The five kinds

**Files:**
- Create: `rules/kinds.gd`
- Test: `tests/test_kinds.gd`

**Interfaces:**
- Produces:
  - `class_name Kinds`.
  - `const ALL := {kind: {"speeds": Vector2, "old": float, "pause": float, "stretch": float, "sits": float}}` with the
    Global Constraints numbers.
  - `const IN := {vehicle_kind: {kind: weight}}`.
  - `static func of(id: int, vehicle_kind: String) -> String`, seeded `hash([id, "kind"])`.
  - `static func is_old(id: int, kind: String) -> bool`, seeded `hash([id, "old"])`.
  - `static func old_walk(id: int) -> String`, one of `"slow"`, `"stoop"`, `"brisk"`, drawn from the same `"old"` luck
    after `is_old`'s draw.

- [ ] **Step 1: Write the failing tests** in `tests/test_kinds.gd` (extends `res://tests/helper.gd`):
  - `test_semi_brings_a_trucker`: `Kinds.of(id, "semi") == "trucker"` for ids 1 to 200.
  - `test_caravan_brings_a_traveller`.
  - `test_ute_brings_farmers_and_tradies`: over 2000 ids, only those two, each 45–55%.
  - `test_car_mix`: over 4000 ids, local 36–44%, traveller 26–34%, farmer and tradie 12–18% each, and nothing else.
  - `test_at_work_is_local`: `"truck"`, `"ambulance"` and `""` give `"local"`.
  - `test_same_number_same_kind`: the same id twice gives the same kind.
  - `test_every_kind_has_both_genders_and_ages`: over 4000 car ids plus 1000 semi ids, every kind has both
    `RestTalk.look_of(id).gender` values, and both old and not old.
  - `test_old_walks`: over 3000 old ids, slow 45–55%, stoop 30–40%, brisk 10–20%.
- [ ] **Step 2: Run them and watch them fail.** Copy the file into `tests_only/`, run
  `godot --headless --path . --import`, then `godot --headless --path . -s tests/run.gd -- res://tests_only`.
  Expected: FAIL, "Kinds" not found.
- [ ] **Step 3: Write `Kinds`** with the constants above and the three functions. Each uses its own seeded luck and the
  weights in `IN`.
- [ ] **Step 4: Run the tests again.** Expected: all pass.
- [ ] **Step 5: Commit** "Five kinds of people, picked from what they drive".

### Task 2: Dressed by their kind, in softer shades

**Files:**
- Modify: `rules/kinds.gd`, `view/plain_look.gd` (`PEOPLE`)
- Test: `tests/test_kinds.gd`

**Interfaces:**
- Consumes: `Kinds.of`, `Kinds.is_old`.
- Produces:
  - `const SOFT := {player_colour: soft_shade}`.
  - `const SIGNATURE := {kind: {field: [values]}}`:

    | Kind | Signature pieces |
    |---|---|
    | local | `top: [tee, hoodie]`, `hat: [none]` |
    | farmer | `top: [work, flannel]`, `hat: [straw]` |
    | tradie | `top: [work]`, `pants: [cargo, shorts]` |
    | trucker | `top: [flannel, singlet]`, `hat: [cap]` |
    | traveller | `top: [tee]`, `hat: [bucket]` |

  - `const SIGNATURE_CHANCE := 0.8`, per field.
  - `static func look_of(id: int, kind: String) -> Dictionary`.

- [ ] **Step 1: Write the failing tests:**
  - `test_names_never_change`: the seven pinned names in Global Constraints, from `RestTalk.name_of`.
  - `test_gender_is_todays`: for ids 1 to 3000 and every kind,
    `Kinds.look_of(id, kind).gender == RestTalk.look_of(id).gender`.
  - `test_no_stranger_wears_a_player_colour`: over 3000 ids and every kind, `look.color` isn't in `Looks.CHOICES.color`,
    and `PlainLook.PEOPLE.has(look.color)`.
  - `test_soft_shades_stand_apart`: every value of `Kinds.SOFT` is at least 0.15 from every player colour, as straight-line
    distance over r, g and b.
  - `test_signature_pieces_show`: for each kind over 2000 ids, each signature field holds one of its values at least 70%
    of the time.
  - `test_no_stranger_hivis`: no look over 3000 ids and every kind has `top == "hivis"`.
  - `test_female_strangers_have_no_beard`: any female look has `beard == "none"`.
  - `test_older_go_grey`: over old ids, `hair_color == "grey"` at least 65% of the time.
  - `test_rest_is_todays`: for ids that aren't old, every field outside the kind's signature fields, `color`, `top` and
    `beard` equals `RestTalk.look_of(id)`'s.
- [ ] **Step 2: Run and watch them fail.** Expected: FAIL, no `look_of` and no `SOFT`.
- [ ] **Step 3: Implement.**
  - Add the eight soft shades to `PlainLook.PEOPLE`. The builder picks the colours: muted versions of the player colours,
    meeting the 0.15 rule.
  - `Kinds.look_of` starts from `RestTalk.look_of(id).duplicate()`, then, with a `hash([id, "dress"])` luck:
    - puts on each signature field with `SIGNATURE_CHANCE`;
    - swaps `hivis` for `work`;
    - softens `color` through `SOFT`;
    - for the old, makes hair grey 70% of the time;
    - keeps a female's beard `"none"`.
  - **A test may still fail after this:** check that no other code indexes a colour table with `Looks.CHOICES.color`
    alone. `figure.gd:333,447,511` and `faces.gd:101` read `PlainLook.PEOPLE[look.color]`, which now has the soft names.
- [ ] **Step 4: Run the tests.** Expected: all pass.
- [ ] **Step 5: Commit** "Strangers dress by their kind, in softer shades than ours".

### Task 3: Walks and habits by kind

**Files:**
- Modify: `sim/moving.gd`, `view/walk_style.gd`, `view/glances.gd`, `sim/traffic.gd` (`_send_in` around :888, `_sit_down`
  around :1122, `_head_back` around :1219), `view/highway.gd` (`_stretch_after_the_drive`, `_look_about`, `_stranger`)
- Test: `tests/test_moving_people.gd`, `tests/test_walk_style.gd`, `tests/test_glances.gd`

**Interfaces:**
- Consumes: `Kinds.ALL`, `Kinds.is_old`, `Kinds.old_walk`.
- Produces:
  - `Moving.speed_of(id: int, kind: String) -> float`.
  - `Moving.pause_of(id: int, kind: String) -> float`.
  - `Moving.stretches(id: int, kind: String) -> bool`. Its kind is now the person's kind, not the vehicle's.
  - `Moving.STRETCHES` and `SPEEDS` go; the numbers live in `Kinds.ALL`.
  - `WalkStyle.of(id: int, kind := "") -> WalkStyle`, plus `var stiff := 0.0`: seconds of walking during which stride
    × 0.85 and swing × 0.6, easing out over the last second.
  - `Glances.pick(at, facing, things, luck, kind := "")`. Each thing gets a `"what"` (`"soil"`, `"build"`, `"player"`,
    `"vehicle"`), read with `one.get("what", "")` because existing tests pass things without one. A farmer's `"soil"` is
    worth double.
  - `Glances.every(kind) -> Vector2`: `EVERY × 0.6` for a traveller, else `EVERY`.
  - `Traffic.kind_of(shopper: Dictionary) -> String`. Until Task 4 this is `Kinds.of(id, _car_of(shopper).kind)`.

- [ ] **Step 1: Write the failing tests:**
  - `test_food_customers_average_today`: over 4000 ids with `Kinds.of(id, "car")`, the mean `Moving.speed_of` is
    `2.1 ± 0.03`. Every speed of every kind over 4000 ids is between 1.4 and 2.4.
  - `test_tradies_are_brisker_than_locals`: mean tradie speed exceeds mean local speed by at least 0.15.
  - `test_pausing_averages_today`: weighted by `Traffic.KINDS` and `Kinds.IN`, the share with a pause is `0.3 ± 0.02`.
  - `test_sitting_averages_today`: weighted the same way, `Kinds.ALL[k].sits` averages `1 ± 0.02`. Also, a rest visitor who
    is a local, with a fixed `_luck`, sits 1.2 times as long as a traveller with the same `_luck`.
  - `test_eaters_sit_as_today`: with the same fixed `_luck`, an eating local and an eating tradie get exactly the same wait.
  - `test_truckers_always_stretch`: update the existing test to the new signature.
  - **Update first:** `test_highway.gd` (around :186) and `test_moving_people.gd` (around :156 and :183) look for a stretcher
    with `while not Moving.stretches(id, "car")`. Once the kind is the person's, "car" never stretches and the loop never
    ends. Change them to `Moving.stretches(id, Kinds.of(id, "car"))` before running anything, so they still find a
    stranger off a car who would stretch. Also update `tests/bench_people_body.gd` (around :59), which calls
    `Moving.speed_of(id)`.
  - `test_travellers_in_cars_stretch_often`: over car ids that are travellers, 55–65% stretch.
  - `test_staff_walk_as_always`: unchanged, and still passes.
  - `test_stoop_leans`: an old "stoop" id's `WalkStyle.lean` is 0.06 more than the same draw without the stoop.
  - `test_truckers_start_stiff`: `WalkStyle.of(id, "trucker").stiff > 0`, other kinds `0`. A Person walking with it swings
    its hands less in its first second than at its tenth.
  - `test_farmers_look_at_the_garden`: with one soil and one build thing at equal worth, both within `Glances.SEES` and
    inside the cone they see, over 1000 lucks, a
    farmer picks the soil about two thirds of the time (0.6 to 0.73) and a local about half (0.43 to 0.57).
  - `test_travellers_look_about_most`: `Glances.every("traveller").y < Glances.every("local").y`.
- [ ] **Step 2: Run them and watch them fail.**
- [ ] **Step 3: Implement.**
  - `Moving` reads `Kinds.ALL`, then applies the old walk: "slow" × 0.8 with a floor of 1.4, "brisk" × 1.08 with a cap of 2.4.
  - `Traffic` passes `kind_of(shopper)` wherever `Moving` is called. `_sit_down` multiplies its draw by
    `Kinds.ALL[kind].sits` only when it draws from `SITS_FOR`.
  - `WalkStyle.of` narrows today's ranges per kind:

    | Kind | Ranges |
    |---|---|
    | local | bounce 0.6–1.0, swing 0.5–0.9, stride 0.9–1.05 |
    | farmer | bounce 0.7–1.1, swing 0.6–1.0 |
    | tradie | stride 1.0–1.12, swing 0.9–1.3, lean 0.02–0.05 |
    | trucker | swing 0.5–0.9, stiff 8 s |
    | traveller | today's |

    A stoop adds 0.06 to lean. **With no kind (`""`), `WalkStyle.of` keeps today's ranges exactly,** so
    `test_walk_style.gd` keeps passing.
  - `Person` keeps a seconds-walking count, reset when they stop for more than 2 s, for `stiff`.
  - `Highway._stranger(id)` gets the vehicle's kind from `_vehicles.get(id)`, if there is one, and passes the person's kind
    to `WalkStyle.of`. Task 4 replaces this with `Known`.
  - `_look_about` and `_stretch_after_the_drive` use the person's kind.
- [ ] **Step 4: Run these files, then the full suite.** Expected: all pass. Fix any existing test that pinned
  `Moving.speed_of(id)` or `stretches(id, vehicle_kind)`. Record a ruling for each.
- [ ] **Step 5: Commit** "Each kind walks and lingers its own way".

### Task 4: People you've met stay the same

**Files:**
- Create: `rules/known.gd`
- Modify:
  - `sim/homestead.gd`: `apply` gets `"know"`. `_init` calls `Known.drop_bad`, then `Known.fill_old`, then
    `Known.forget_strangers`, all after `Phone.drop_bad` (around :160).
  - `sim/phone.gd`: `add_contact` around :106.
  - `sim/staff.gd`: hiring, around :454.
  - `sim/traffic.gd`: the regular chat around :483, and `kind_of`.
  - `view/highway.gd`: `_stranger`.
  - Every place a look is shown: `view/main.gd` (the "chat" and "call" talk portraits, around :697 and :700),
    `view/panels/phone/business_app.gd:98`, `view/panels/phone/contacts_app.gd:68,108`, and `view/highway.gd:352`. Calls
    of `RestTalk.name_of` stay as they are.
- Test: `tests/test_known.gd`

**Interfaces:**
- Consumes: `Kinds.of`, `Kinds.look_of`, `RestTalk.look_of`.
- Produces:
  - `class_name Known`.
  - `static func kind_of(state: Dictionary, id: int, vehicle_kind: String) -> String`.
  - `static func look_of(state: Dictionary, id: int, vehicle_kind: String) -> Dictionary`. Returns a copy, never the
    saved dictionary itself.
  - `static func entry(id: int, vehicle_kind: String) -> Dictionary`, giving `{"kind", "look"}` by today's kinds.
  - `static func remember(home: Homestead, id: int, vehicle_kind: String) -> void`. Host only; sends
    `{"do": "know", "id": id, "known": entry}` unless `state.known` already has the id.
  - `static func drop_bad(state: Dictionary) -> void`. Runs before anything reads `known`:
    - a `known` that isn't a Dictionary becomes `{}`;
    - an entry that isn't a Dictionary with a String `kind` and a Dictionary `look` goes;
    - a `kind` not in `Kinds.ALL` becomes `Kinds.of(id, "car")`;
    - every field in `Looks.CHOICES` is checked, whether or not the entry has it. A field that's missing, or whose value
      this build can't draw, takes `RestTalk.look_of(id)`'s value for that field.
      - `color` is checked only against `PlainLook.PEOPLE`, so soft shades stay.
      - Every other field is checked against `Looks.CHOICES[field]`.

    This guards against a newer build's looks, such as step 3's white hair, and against damaged saves. `Looks.clean`
    can't do this job: it would turn a soft shade back into a player colour.
  - `static func fill_old(state: Dictionary) -> void`. For every id in `regulars`, every player's `contacts` and `staff[*].look`
    with no entry, it adds `{"kind": Kinds.of(id, vehicle kind), "look": RestTalk.look_of(id)}`. That's today's rules, so
    nobody changes after the update.
    - A regular's vehicle kind is `regulars[id].get("kind", "car")`.
    - A contact's is the contact's `kind`.
    - Staff records hold no vehicle, so a staff member's is `Phone._kind_of(state, id)`: any contact with their id, else
      `"car"`.
    - Skip anything malformed: a staff `look` that isn't an int, or a regular or contact whose `kind` isn't a String.
      A `kind` that isn't a String counts as `"car"`.
  - `static func forget_strangers(state: Dictionary) -> void`. It drops entries no book refers to any more: regulars,
    contacts, staff, and phone `answers`, `coming` and `callers`.
  - `Homestead.apply "know"`: `to.get_or_add("known", {})[change.id] = change.known` if it isn't there yet.

- [ ] **Step 1: Write the failing tests** in `tests/test_known.gd`:
  - `test_a_contact_is_remembered`: after `phone.add_contact`, `state.known[id]` holds that kind and look.
  - `test_hiring_remembers`: hiring an applicant off a semi makes `known[id].kind == "trucker"`.
  - `test_staff_keep_their_kind_by_car`: that staff member's next shift arrives by `"car"`. Every reader then gives
    `"trucker"` and the remembered look: `Known.kind_of`, `Known.look_of`, `Traffic.kind_of` and the `Highway` person's
    `walk_style`.
  - `test_a_regular_is_remembered`: after a chat that makes a regular, they come back through `_bring_back` with the same
    look.
  - `test_known_reaches_every_pc`: run the `"know"` change through `Homestead.apply` into a second state dictionary, the
    way a friend's PC gets it. The entry matches.
  - `test_known_survives_a_reload`: save and load as `test_staff.gd` does. The entry is unchanged.
  - `test_old_save_keeps_faces`: a state with a contact (ute), a staff member and a regular, and no `known`.
    - After `Homestead` loads it, each one's `Known.look_of` equals `RestTalk.look_of(id)`.
    - Their kinds come from their saved vehicles.
  - `test_forgotten_strangers_go`: an entry no book mentions is dropped on load. One still in a contact stays.
  - `test_bad_known_is_mended`: an entry with an unknown kind, a hair colour this build doesn't have, and a missing
    `look` loads without a crash. Each unknown value takes today's.
  - `test_chat_portrait_matches_the_body`: on a client, the "chat" talk portrait's look equals the `Highway` person's look
    for a farmer off a ute.
  - `test_strangers_are_dressed_by_kind`: an id in no book gives `Kinds.look_of(id, Kinds.of(id, vehicle_kind))`.
  - `test_contacts_shape_unchanged`: `test_phone.gd::test_old_and_bad_saves_load` still passes untouched.
- [ ] **Step 2: Run and watch them fail.**
- [ ] **Step 3: Implement `Known` and the change.**
  - Call `Known.remember` from `add_contact`, from hiring (before `add_contact`, which may be skipped when the book is
    full), and where a regular is recorded.
  - Replace each display `RestTalk.look_of(id)` with `Known.look_of(state, id, kind)`, using the vehicle kind that code
    already knows:
    - **contacts and phone calls:** the contact's `kind`;
    - **staff:** any vehicle, since they're always remembered;
    - **"chat" talk portraits:** `Highway.vehicle_kind(id)`, a new reader giving the heard vehicle's kind, else `"car"`.
      Every PC then dresses the portrait exactly as the person sitting there.
  - `Highway._stranger` uses `Known.look_of` and `Known.kind_of` with `Session.state`. The rescue crew stays on
    `Chats.CAST`.
  - `RestTalk.name_of` stays as is.
- [ ] **Step 4: Run these files, then the full suite.** Expected: all pass.
- [ ] **Step 5: Commit** "People you've met keep their kind and their look".

### Task 5: Chat lines fit who's saying them

**Files:**
- Modify: `rules/talk_lines.gd`, `rules/rest_talk.gd` (`fits` around :47, `chat`, `again`, `remark`), `sim/traffic.gd` (:471,
  :514)
- Test: `tests/test_rest.gd`

**Interfaces:**
- Consumes: `Traffic.kind_of`.
- Produces:
  - A piece's `"when"` may now carry `"who": [kinds]`.
  - `RestTalk.fits(when, state, at, kind, who := "")` is false when `when.who` doesn't hold `who`.
  - `chat`, `again` and `remark` take `who` and pass it through.

- [ ] **Step 1: Write the failing tests:**
  - `test_lines_fit_the_kind`: for every piece in `OPENINGS`, `TOPICS`, `GOODBYES`, `REMARKS` and `AGAIN`:
    - text naming a farm word (cattle, paddock, bull, farm, crop, molasses, pickers) has `when.who == ["farmer"]`, or a list
      holding only kinds that fit;
    - text naming a trade word (site, job, boss, tools) has a `who` without farmers or locals;
    - text naming "car" has `when.kind` without `"semi"`.

    The builder reads every line and widens these word lists to what the lines actually say.
  - `test_a_trucker_never_says_the_car`: over 300 chats by a semi trucker, no line mentions "car".
  - `test_everyone_has_something_to_say`: for every vehicle and every kind it can bring, at night and by day, there's at
    least one opening, one topic and one goodbye that fit.
- [ ] **Step 2: Run and watch them fail.** Expected: `o_ute`, `t_story_bull`, `t_deck`, `r_ute_pickers`, `o_morning`,
  `t_name`, `g_any` and `r_three_oclock` fail.
- [ ] **Step 3: Tag the lines** with `who` filters, or with a new `"not_kind": [vehicle kinds]` where a line only needs
  to keep away from one vehicle (such as "car" lines from a semi). Pass `kind_of(shopper)` as `who` from `Traffic`. Don't
  reword any line.
  - `RestTalk._one_of` counts a piece twice when its `when` isn't empty (around :100). It must not count `who` or
    `not_kind`: tagging a line so it fits never makes it come up more often.
  - Add `test_tags_dont_change_odds` for that.
- [ ] **Step 4: Run `test_rest.gd`, then the full suite.** Expected: all pass.
- [ ] **Step 5: Commit** "Farmers talk farming, tradies talk work, and truckers don't talk about the car".

### Task 6: Shapes and colours apart

**Files:**
- Modify:
  - `view/plain_look.gd`: new colour readers.
  - `view/creator/figure.gd`: use them.
  - `view/person_look.gd`: shape keys, probing, `palette`, `warm`.
  - `view/blocks.gd`: `mesh` writes UV and UV2 when given weights.
  - `view/person.gdshader`: the four colours.
  - `view/person.gd`: `wear` sets the colours.
- Test: `tests/test_shapes.gd`

**Interfaces:**
- Produces:
  - `PlainLook.skin(look)`, `PlainLook.shirt(look)`, `PlainLook.pants(look)` and `PlainLook.hair(look)`, each `-> Color`.
  - `static var PlainLook.probe := {}`: when it isn't empty, the four readers return `probe.skin`, `probe.shirt`,
    `probe.pants` and `probe.hair`.
  - `PersonLook.shape_keys(look) -> Dictionary`: per part, the look fields that change its shape.

    | Part | Shape key |
    |---|---|
    | chest | gender, top, pants |
    | arm | gender, top |
    | leg | gender, pants |
    | boot | gender, side |
    | head | gender, hair, beard, hat |

  - `PersonLook.palette(look) -> Dictionary`: `{skin, shirt, pants, hair}` as Colors. `hair` is `PlainLook.hair(look)`,
    the hair colour already adjusted to stand out from the skin, never the raw `PlainLook.HAIR` entry.
  - `PersonLook.warm(budget_usec: int) -> bool`: makes not-yet-made shapes until the budget's spent. True once every shape
    any look could need is made.
  - `PersonLook.is_ready(look) -> bool`: whether every shape this look needs is made.
  - `PersonLook.make_one(look) -> void`: makes the next missing shape for this look, one shape only.
  - In `person.gdshader`: `base = COLOR.rgb + UV.x * skin + UV.y * shirt + UV2.x * pants + UV2.y * hair`, before `pow(…,
    depth)`.

- [ ] **Step 1: Check per-instance colours work here.** Tools and held plates also use `person.gdshader`, without the new
  weights, so check they still look right too. Add `instance uniform vec3 skin;` and the others to a scratch copy of
  `person.gdshader`. In a try-out on the right screen, give two people the same shape and different colours with
  `set_instance_shader_parameter`, and look.
  - If they draw right under gl_compatibility, use instance uniforms.
  - If not, give each `Person` its own `ShaderMaterial` copied from `Blocks.people()`, set as `material_override` on its
    body parts. Add those materials to the two loops in `blocks.gd` (around :150 and :177) that set `bounce` and friends,
    holding them weakly so they go with the person.

  Record which as a ruling.
- [ ] **Step 2: Write the failing tests** in `tests/test_shapes.gd`:
  - `test_shared_shapes_draw_the_same_colours`: for 60 looks covering every player colour, every soft shade, every skin,
    hair colour and pants colour, and every top, hat, hair and beard:
    - build each part the old way, colours baked;
    - build it the new way;
    - vertex positions match exactly;
    - `COLOR.rgb + UV.x*skin + UV.y*shirt + UV2.x*pants + UV2.y*hair` with that look's palette matches the old colour
      within 1/255;
    - alpha (the lamp flag) matches.
  - `test_shapes_ignore_colours`: two looks that differ only in skin, colour, pants colour and hair colour get the very
    same `Mesh` objects.
  - `test_shapes_stop_growing`: dress 600 different strangers' looks. The number of people-part entries in `Blocks.kept`
    never exceeds the full shape count, and the last 300 add none once `warm` has finished.
  - `test_warm_finishes`: calling `warm(4000)` repeatedly returns true within the expected number of calls.
- [ ] **Step 3: Run and watch them fail.**
- [ ] **Step 4: Implement.**
  - Switch `figure.gd`'s eight colour lookups (around :272, 273, 314, 333, 334, 388, 447, 448, 494, 495, 511, 517, 518, 553) to
    the readers. Leave `Figure`'s fixed colours alone.
  - Probing makes a shape by building it three times under `PlainLook.probe`:
    - **Build 0:** all four colours black. Its colours are the fixed part, A.
    - **Build 1:** skin `(1,0,0)`, shirt `(0,1,0)`, pants `(0,0,1)`, hair black. Minus A, this gives the skin, shirt and
      pants weights in r, g and b.
    - **Build 2:** hair white, the rest black. The mean of the three channels minus A is the hair weight.
    - Read the probes from `Blocks`' own float colour list, before the mesh is made. Mesh vertex colours are stored at 8
      bits and would blur the weights.
  - Assert that the three builds have the same vertex count.
  - `Blocks.mesh` takes optional weight arrays.
  - `Person.wear` sets the palette (Step 1's way).
  - `Main` calls `PersonLook.warm` a few milliseconds a frame while the loading screen shows, then about 2 ms a frame
    after it until every shape is made.
    - The call goes above `_process`'s `if not is_in: return` (around main.gd:270), or it never runs while loading.
    - `warm` stops before a shape that wouldn't fit: it keeps the time the last shape took.
    - Out of the loading screen, `Main` skips `warm` in any frame where `Highway` or `Folks` made a shape.
  - **A player who joins with a look whose shapes aren't made yet** appears once `Folks` has made them, one shape a
    frame, which is at most about six frames.
  - Task 7's queue never makes more than one missing shape a frame. Each shape costs three builds, so making a whole cold
    stranger at once would stutter worse than today.
  - **The far face and the close-up `Figure` (talk, creator) don't change.**
- [ ] **Step 5: Run `test_shapes.gd`, then the full suite.** Expected: all pass.
- [ ] **Step 6: See it in the game.** On the right screen, compare a player in each colour, and a few strangers, with a
  `main` build side by side. Expect no visible difference, at noon and at night under the string lights.
- [ ] **Step 7: Commit** "Bodies are shared shapes, and each person brings only their colours".

### Task 7: One new person a frame, and measure it

**Files:**
- Modify: `view/highway.gd` (`hear`, `step`), `tests/bench_people_body.gd`
- Test: `tests/test_highway.gd`

**Interfaces:**
- Produces: `Highway` dresses at most one new `Person` a frame.
  - Strangers heard but not yet dressed wait in a separate `_waiting := {id: {"heard_at", "first", "at", "facing", "carries",
    "sits"}}`, in the order heard. They aren't in `_shoppers`, because every reader there expects a `Person`: `carry`,
    `sit`, `_hear_grills`, `_forget`, `everyone`, `spots`, `steps`, `above` and `sitter_id`.
  - A waiting stranger's latest place and what they hold keep updating. When dressed, they move into `_shoppers` at that
    place. `_stretch_after_the_drive` then runs with the place they were first heard at.
  - A stranger is dressed only once `PersonLook.is_ready(look)`. Until then, each frame gets one `make_one(look)`.
  - Someone dressed more than `Moving.STRETCH_SECONDS` after they were first heard doesn't stretch: they're already
    walking.
  - `clear()` empties `_waiting` as well. The title screen's preview (`first_look.gd`) and `Main.empty` both call it, and
    nobody from the preview should be dressed into the real game.
  - **The queue drains with no limit** while `Main`'s `loading.is_busy` is true (Main sets `_highway.is_loading`) and on
    the first traffic news after `clear()` (a `fresh` flag). A friend's state and traffic arrive after their loading
    screen lifts, so the second rule is what lets a friend joining mid-rush see everyone at once. That one frame is the
    joining hitch the bench measures.

- [ ] **Step 1: Write the failing test** `test_one_new_person_a_frame`:
  - one `hear` with 10 new people dresses one per `step`;
  - each one is drawn at its current place once dressed;
  - a person who leaves before being dressed is never made;
  - a trucker heard at the semi's door and dressed three frames later still stretches;
  - a `Highway` told the loading screen is showing dresses all 10 in one frame, and so does one hearing its first news
    after `clear()`;
  - after `clear()`, nobody still waiting gets dressed;
  - a trucker first heard 4 seconds before being dressed doesn't stretch.
- [ ] **Step 2: Run and watch it fail.**
- [ ] **Step 3: Implement the queue.**
- [ ] **Step 4: Add to the bench:**
  - "a car pulls in": the frame a new stranger is dressed, against the frame before;
  - "memory": `OS.get_static_memory_usage()` and `Performance.TIME_PROCESS`, before and after 300 different strangers come
    and go.
- [ ] **Step 5: Run the bench** on this PC with `godot --path . -s tests/bench_people.gd --position 4640,90` and write the
  numbers into this plan's Ledger, next to the design's pass marks:
  - a car pulls in: no more than 4 ms longer;
  - posing 40: under 3 ms;
  - host: under 1 ms on average and 4 ms at most;
  - 25 draw calls a person.

  Say the weakest PC isn't measured.
- [ ] **Step 6: Run the full suite.** Expected: all pass.
- [ ] **Step 7: Commit** "One new person a frame, and the bench counts arrivals and memory".

### Task 8: See it working, and the changelog

- [ ] **Step 1: See it in the game.** Use a try-out on the right screen, with `Session.folder` set to a test folder and a
  car park so vehicles stop. Look for:
  - a trucker stretching off a semi;
  - a tradie in a work shirt and cargos striding in;
  - a slow older local with grey hair;
  - a traveller in a bucket hat looking about;
  - no stranger in a player colour.

  Then hire a stranger off a semi, save, quit, load and wait for their shift. They arrive by car with the same face. Close
  the Godot you started by its id.
- [ ] **Step 2: Add to `game/CHANGELOG.md`** under the newest version:
  - "Strangers are locals, farmers, tradies, truckers and travellers, and you can tell them apart by what they wear and
    how they walk."
  - "Strangers wear softer colours than players, so a friend never gets lost in a crowd."
  - "People you've met keep their face, even after the update."
- [ ] **Step 3: Run the full suite** and commit "Livelier people, step 2".

## Ledger

*Numbers and changes made while building go here.*

- 17 December 2026, plan review (one fresh reviewer, checked against `main`). Fixed before building:
  - sitting time by kind now applies only to rest visitors, so eaters' seats aren't held longer;
  - the farmer-and-garden test now asks for odds it can reach;
  - chat portraits on friends' PCs dress by the heard vehicle;
  - the one-a-frame queue is kept apart from dressed people, and the stretch still shows;
  - shapes keep warming after the loading screen, one cold shape a frame;
  - `state.known` is checked on load;
  - the look-showing places are listed correctly;
  - the three existing stretch tests that would loop forever are fixed first;
  - colour weights are read before 8-bit rounding;
  - every vehicle and kind still has something to say.

  For the owner: people from an older save keep today's look, player colours included; and food customers pause and
  stretch a little more.
- 17 December 2026, a second fresh reviewer checked those fixes. Nine held. Fixed after:
  - `clear()` empties the queue;
  - a late-dressed stranger doesn't stretch;
  - warming and the queue never make two cold shapes in a frame;
  - a friend joining drains the queue on their first news;
  - the rescued stretch tests still find a car stranger who stretches;
  - `known`, staff and regulars are checked for bad shapes on load;
  - tagging a chat line doesn't make it twice as likely.
