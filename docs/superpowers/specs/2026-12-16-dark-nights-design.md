# Dark nights, warm lights and a flashlight

*Design, 16 December 2026. Parts marked "owner" are the owner's decisions from the brainstorm on 16 December 2026. Parts marked
"my call" were decided by Claude and can be changed. Branch `dark-nights`. A builder check and two reviewers (multiplayer, saves
and the renderer; fun, balance, scope and likeness) read the first draft. Their findings are folded in, and the three questions
they raised were answered by the owner. A fresh reviewer checked the fixes, and its findings are folded in too. **Approved by
the owner on 16 December 2026.***

## Why

The owner wants Dusk One's nights to be properly dark, so that a flashlight makes sense, and so that wandering the forest late
at night feels lovely and a bit creepy. Today a night looks like the day with a blue tint: `view/sky.gd` turns the sky light
*up* at night (`SKY_BY_NIGHT` 3.4 against 1.75 by day) so the forest stays readable. Lanterns, string lights and campfires are
one weak `OmniLight3D` each (range 6, energy 1.5) and barely show. Inside a roofed room it stays fairly bright all night.

The owner also wants every existing light to feel brighter, reach further and feel warm and cosy, and the inside of buildings
to be dark at night unless the building has its own lights, which means adding indoor lamps.

Night is a big share of play: the clock runs from 6 am to 3 am (`rules/day.gd`), so after 8 pm is about a third of each day,
and it overlaps the evening service.

## Three steps (owner)

Each step is built, reviewed, seen working, shown to the owner and committed on `dark-nights` before the next starts.

1. **Dark nights and brighter outdoor lights.** The night retune, drawn lights for lanterns, string lights and campfires (the
   engine lights on them go), halos, people and the things you work with staying readable, and a Night brightness option.
   Inside stays as bright as it is today: under a roof, the night light that step 1 takes away outdoors is given back (see
   "Step 1: the night itself"), so rooms don't go dark before there are lamps to light them.
2. **The flashlight.** The item and recipe, `off_hand` and `torch_on`, T, the beams, and the hint. The Off hand slot on the E
   screen comes once the backpack work is in `main`.
3. **Dark insides and indoor lamps.** Rooms that stop at walls, darker insides, the three lamps, window glow, and visitors
   noticing lamps. The riskiest step, so it's last.

**Start (owner):** after the `weather` branch is in `main`. Weather rewrites the same sky code (`dim()`, `ambient_for()`,
`lamps()` in `view/sky.gd`), so the night is tuned once, on top of it. Until then only this design and the build plan are
written.

## Goals

- **"Bush dark" nights (owner).** Away from any light, open ground is dim blue moonlight and paths show faintly. Trees are dark
  shapes. The forest under the trees is nearly black, so that's where you reach for the flashlight. Lights make warm islands.
- **You can always find each other (owner).** Other players always show at least a dim outline and their name, however dark.
- **The work stays readable (reviewer, my call).** The hover outline, the hammer's plan ghosts, the picked-edge mark, and the
  pixel text and markers over things aren't darkened. Piles, ripe crops, signs and the counter get the same raised night floor
  as people. Checked with a picture of serving and planting at 8 pm.
- **The clearing is a beacon (reviewer, my call).** Halos of lights show over the treetops, so from deep in the forest you can
  see which way the lit clearing is.
- **Dusk stays the warm orange it is now (my call).** The dark comes after the sun's gone, from about 7 pm, and is deepest from
  about 9 pm until the day ends at 3 am. It lifts again through the dawn as it does now. A rainy night is no darker than a clear
  one (my call), so "bush dark" is the floor.
- **A Night brightness option (reviewer, my call).** In Options, beside the other view settings: it raises the dark floor for a
  dim laptop or a friend watching a screen share. The palette and dither stay the same.
- **Brighter, bigger, warmer lights in the One Dusk look (owner).**
  - Pools in **stepped rings**: a warm bright middle, an amber ring, then an edge that breaks into the checkered dither and fades
    into the blue night. The rings are stuck to the ground like the rest of the dither, so they don't crawl as the camera moves.
  - A **lantern** lights about twice as far as now (about 10 tiles across). **String lights** light a long oval along the
    string. The **campfire** is the biggest and flickers in small steps. **Vehicle headlights** stay as they are.
  - A **chunky pixel halo** round each bulb or flame. No soft bloom.
  - Only the game's own colours. If the deep night needs a couple of extra dark blues or ambers so it doesn't go blotchy, only
    those are added, and the owner sees pictures before they count.
- **Inside is dark at night without a lamp (owner).** A roofed room at night gets only what comes in at its windows (moonlight)
  and its own lamps. With none, it's dim, never black: you can still make out the walls, the floor and people.
- **Three indoor lights (owner):**
  1. **Hanging lamp.** Hangs from the roof over one tile and lights the whole room softly.
  2. **Wall lamp.** Fixed to a wall, facing into the room. It lights a warm pool on its side of the room, and the far corners stay
     dark.
  3. **Candle.** Sits on a table-top or a floor. A small flickering pool, for a bedroom or a pub's corner.
  All three switch on by themselves when the lanterns do (owner): at dusk, and in a daytime storm as the weather work already
  does. Their light stops at the walls: it never leaks into the next room or outdoors (owner). A lit room's windows glow from
  outside (owner).
- **Visitors notice indoor lamps (reviewer, my call, reversing an earlier my call).** Indoor lamps count for comfort and talk the
  way lanterns and string lights already do in `rules/rest.gd`, so lighting a room well is rewarded and credited to whoever did
  it. That's what sets our light apart from survival games: it's part of the welcome.
- **A flashlight in an Off hand slot (owner).** The E screen gets an **Off hand** slot. With a flashlight in it, **T** switches
  it on and off (owner). It shines from your left hand wherever you're facing, and you keep it while chopping, digging and
  carrying (owner).
  - **Everyone starts with a flashlight already in their off hand (owner):** new players, friends who join midway, and everyone
    in an old save.
  - Out of the off hand it's an ordinary item that can be stored or handed to a friend (owner). Spares are made at the workbench
    (owner): 1 plank and 1 glass, 3 seconds (my call).
  - No batteries (owner).
  - **Everyone sees everyone's beam (owner).** Trees and people in a beam throw long shadows: **my own beam and the nearest few
    are real lights with shadows (owner)**, and the rest are drawn shafts without shadows. How many are real is set by
    measuring frame time with ten players at night (starting at 3, fewer if it's slow).
  - **The hint line shows "T Flashlight"** the first time it gets dark for each player (reviewer, my call).
  - **Joining or loading in after dark switches it on** if there's a flashlight in the off hand (reviewer, my call).

## Non-goals

- **Darker days.** A room with no windows stays as it is in the daytime (my call). Only nights, and storms as weather does them,
  change.
- **The title screen's light** (`view/title/title_light.gd`) stays as it is (my call).
- **Lights that need fuel, oil or batteries,** light switches, or clicking a lamp on and off (my call).
- **Other off-hand things,** like carrying a lantern. Only a flashlight fits the Off hand slot for now (my call).
- **Vehicle headlights stopping at walls.** They're real lights without shadows and already shine through walls. A truck in a
  bay may light a dark room a little. Accepted for now; checked in a step 3 picture (my call).
- **Animal eyes in the dark, sounds of the night bush,** and other creepiness beyond light and shadow. Good later ideas, not this
  project (my call).

## Anti-goals: it has failed if

- Someone can't find their way back to the clearing or find their friends at night with their flashlight off.
- Serving, building or planting at night is a squint.
- The pixel look goes smooth, blurry or blotchy: soft gradients, bloom haze, muddy dark patches, or rings that crawl when the
  camera moves.
- Lamplight leaks through a wall into the next room or outdoors.
- Lights pop on and off visibly as you walk around with 10 players and a row of lanterns.
- A friend who joins midway, or anyone in an old save, has no flashlight, or leaving and rejoining makes a free one.
- It runs noticeably slower on a modest PC with 10 players at night.
- Text overflows, or the E screen doesn't fit, at 1090x617.

## Constraints

- **Godot 4.8 with the `gl_compatibility` renderer.** Every effect has to work there. `limits/opengl/max_lights_per_object` is
  16 in `project.godot`. Engine lights don't stop at the game's thin walls. `view/pixel_screen.gd` sets
  `world.positional_shadow_atlas_size = 0`, so no spotlight casts a shadow until step 2 gives it a small atlas. In this renderer
  each shadowed light draws what it touches again, so shadowed beams are the main cost to watch.
- **The One Dusk look (owner).** `view/finish.gdshader` turns the finished picture into the game's few colours, with a checkered
  pattern between two colours that is stuck to the ground. All on-screen words are pixel text. Male and Female are shown only by
  icons, and no game text says he, she, they or them.
- **Multiplayer.** Four to six players, up to ten, any line-up, joining midway, old saves. The host decides everything
  (`sim/homestead.gd`). Clients ask with `Session.ask`. Positions and facing already go to everyone many times a second in the
  `place` message.
- **Work on other branches.** The E screen is being rebuilt on `backpack`. Things sitting on table-tops are on `buildings`
  (commit 1174b5c, `rules/tops.gd`). Rain and storms are on `weather`. This project builds on each once it's in `main`, and asks
  the owner if one isn't there when it's needed.
- The owner tests by playing. Don't spend ages testing: a few pictures and a short run in the game, then hand it over.

## Approaches considered

| | Trade-off |
|---|---|
| A. Turn up the engine's own lights for everything. | Least new code, and lanterns would throw shadows. But engine lights shine through the game's thin walls, so indoor lamps would light the grass outside and the room next door. Only about a dozen can shine at once, so with ten flashlights and a row of lanterns lights pop on and off. The rings would come only from rounding to the palette, which is hard to control. |
| B. Draw every light in the game's own shaders. | The game already does this for sunbeams through windows (`view/sunglow.gdshaderinc`, fed by `Blocks.cut_away`). Full control of rings and dither, lamps stop at walls, dozens at once, cheap for ten players. But nothing throws shadows, so the flashlight loses its long creepy tree shadows. |
| **C. A mix (owner's pick).** | Lamps, lanterns, string lights, campfires and indoor lamps are drawn in the shaders as in B. Flashlights are real engine spotlights with shadows: my own beam and the nearest few. Farther beams are drawn shafts as in B. More work than A, but it's the only one that keeps lamplight inside rooms and gives the flashlight its shadows. |

The reviewers suggested making only my own beam real, for cost and so beams side by side look alike. The owner kept "mine and
the nearest few".

## How it works

### Step 1: the night itself

The dark comes from turning down the sky and the moon (`view/day_light.gd` `KEYS` after 19.0, and `view/sky.gd`
`SKY_BY_NIGHT`, `BETWEEN_LIGHTS`, the moon's energy), on top of the weather work, not from a dark overlay, so lights and the
dither still work on top. The moon keeps casting tree shadows, which with less sky light makes the forest floor darker than the
clearing. The night sky's light is two global things: the `Environment`'s ambient light and `_fill`, a shadowless
`DirectionalLight3D` beside the camera at `ambient_energy * FILL_SHARE`. Both light rooms as much as the bush, so turning them
down would darken insides too. In step 1, the part of both that's taken away at night is added back as `EMISSION` on surfaces
under a roof and below the tops of the walls (`WALLS_TO`, 1.95), so insides look as they do today. Step 3 then turns that
added-back light down. The exact numbers are tuned from pictures at 7 pm, 9 pm and 11:30 pm, in the clearing and in the forest, and with the
Night brightness option at its lowest and highest.

How far lamps are on stays one 0-to-1 number (`lamps()` in the weather work's `view/sky.gd`), which every light follows.

### Step 1: seeing people and the work

People already have a floor on how dark they get (`lift` in `view/block.gdshaderinc`, used by `person.gdshader` and
`people.gdshaderinc`). At night people, piles, ripe crops and work stations (counters, prep tables, the workbench, the fridge) get a raised floor,
enough to read as dim shapes against the night, and names stay over people. Counters and work stations share `Blocks.matte()`
with walls and nearly everything else, so they move to a material of their own (or `vivid()`, which piles and crops already
use) rather than lifting `matte()` and brightening the whole clearing. Outline, ghost and picked shaders aren't darkened. Signs
are unshaded (`_flat` in `view/builds.gd`) and may shine like lamps in the dark; a picture decides whether they're dimmed at
night. The Night brightness option
scales that floor and the darkest the land gets.

### Step 1: drawn lights

- **The list of lights** is a small data texture, shared with every shader through a global shader uniform (global uniforms
  can't be arrays), rather than setting arrays on more than fifteen materials each frame. Each light has where it is, its kind,
  how far it reaches, how bright, which way it faces, and (from step 3) which room it's in.
- The list holds the lights nearest the middle of the screen, up to a fixed number (builder's call, around 48, measured so it
  stays cheap). Lights fade in and out at the edge of the list so nothing pops.
- **Every surface takes it:** the block, tree, roof, fine (grass, wires, bulbs, small plants), far face, person and people
  shaders add it to `EMISSION`, as `bounced()` and
  `sunglow()` are added now. `ground.gdshader` has no `EMISSION`, `lamps` or `lift` today and needs that work too.
  `seen_through.gdshader` (faded walls) lights itself from sun and sky and needs lamps added.
- **Rings:** the shader rounds each light's falloff into a few steps, and the edge of each step is broken by the same 4x4 checker
  `finish.gdshaderinc` uses, counted on the ground, so rings don't crawl. The exact steps are tuned from pictures.
- **Campfire flicker:** its brightness and reach step a little a few times a second. It doesn't need to match between PCs.
- **Halos:** each bulb and flame keeps a glow sprite (`Sparks.glow`), bigger and chunkier, in pixels, with no soft edge, drawn
  over the treetops. Only outdoor lights' halos do: an indoor lamp's halo stays behind its roof.
- The `OmniLight3D` on lanterns, string lights and campfires goes, along with `MOST_LIGHTS` in `view/builds.gd`.

### Step 2: the flashlight

- **The item:** `flashlight` in `Things.ITEMS`, one to a slot, storable, with a small pixel icon. A workbench recipe gives it.
- **Each person's state** gets `off_hand` (an item name or `""`) and `torch_on` (true or false). `Homestead._init` writes
  `off_hand: "flashlight"` into every person in an old save that has no `off_hand` field, and `arrive()` writes it for a name
  that's new. Nothing else rebuilds or guesses it, so someone who emptied their off hand never gets a free one back. The
  overnight tidy-up and "Put everything in" never touch the off hand.
- **T** asks the host to switch it on or off. The host flips `torch_on` only if there's a flashlight in the off hand. The change
  goes to everyone like any person change. Switching is rare, so this costs nothing to send.
- **Whether a beam shows** is worked out on each PC: `torch_on`, and here, and not asleep, and not out cold (`Rescue`). The host
  doesn't switch it off for sleep or knock-downs, so it's back on after waking and there's one less thing to get out of step.
- **The beam:** for me and the nearest few (see Goals), a `SpotLight3D` with shadows, from the body at hand height (not the
  animated hand, or shadow edges swim), turned in small steps like the sun (`SUN_STEP_HOURS`), pointing the way they face and
  tilted down to light the ground a few tiles ahead. For everyone else, a faint drawn cone from the drawn-lights list. Shadows
  can't fade, so a beam changing between real and drawn fades the real light's energy out before it switches, and a beam only
  becomes real once it's clearly nearer than the last real one (hysteresis), so a moving crowd doesn't make shadows flicker. `people.gdshaderinc` multiplies all light by `sunlit`, so a beam would barely light a person: only
  the sun and moon should be scaled by it.
- **Walls and beams:** walls and roofs hidden while someone's inside keep casting shadows, so a beam from outside doesn't light
  the room through them. A thin line of leak at the foot of a wall is accepted. Checked in a picture.
- **What you hold:** a small flashlight in the left hand of the person model when it's on. Two-handed tools (`Moves.TWO_HANDED`)
  still swing. The beam follows the body's facing, not the swing.
- **The Off hand slot**, once the backpack work is in `main`: in `game/view/panels/character_panel.gd` on `backpack`, `_myself()`
  builds the right-hand column as `Chunky.stack([back_slot], 6)`. The Off hand WearSlot goes in that stack, below Backpack. The
  backpack session says it fits at 1090x617 even with the 16-slot pack open. Drag targets are listed in `main.open_character()`
  via `drag.targets`, and `SlotDrag.target_at` limits the back slot to packs. The Off hand slot copies that, limited to
  flashlights. Taking it out turns it off.
- Part 1 of the game plan may need a line for T and the Off hand. The builder checks Part 1 and updates it with the owner's OK.

### Step 3: rooms

The game only knows whole buildings today (`Houses.building_of()` spreads across touching floors and ignores walls). Step 3
adds a room fill on each PC that stops at every wall piece in `state.walls`, doors and windows included, worked out again when
walls or floors change. A small picture with one dot per tile holds each tile's room number, 0 for outdoors, in a format with
room for more than 255 rooms. Its uniform needs a new name, because `room` already means "the building I'm in" in
`cutaway.gdshaderinc`. A light only reaches surfaces in its own room. A wall's surface belongs to the room on the side it faces.
Anything higher than the tops of the walls (`WALLS_TO`, 1.95, as in `cutaway.gdshaderinc`) counts as outdoors, so a hanging lamp
never lights its own roof seen from outside.

### Step 3: indoors at night

"Inside" means under a roof (`state.roofs`), not just walled in, so a walled courtyard with no roof stays outdoors. The sky's
general light is global (`Environment`), so a shader can't turn it down for one surface. Instead the night part of the sky light
moves into each shader's `EMISSION`, scaled down for surfaces under a roof. What lights a room at night is then its windows
(`_bounce()` in `view/houses.gd`, which already follows the moon) and its own lamps, over a dim floor. In the daytime nothing
changes.

**Window glow:** `glass.gdshader` is unshaded and shared by every window, so it reads the room picture and a short "lit rooms"
list to glow only where a lamp is on inside.

### Step 3: indoor lamps (new things you build)

| Thing | Where it goes | Cost (my call) |
|---|---|---|
| Hanging lamp | Over a tile that has a roof, above whatever's there | 1 plank, 1 glass (as in the buildings design) |
| Wall lamp | On the inside face of a solid wall (not a window or door), on the tile beside it | 1 plank, 1 glass |
| Candle | On a table-top, or a floor | 2 sticks (a homemade candle in a tin, so a room can be lit before anyone can buy glass) |

- They're in the B menu, in a new **Lights** group with the lantern post and string lights moved into it (my call).
- **Lantern posts are outdoor things (reviewer, my call).** They can't be placed under a roof, so they don't make the indoor
  lamps pointless. Any already under a roof in an old save stays, and lights like a candle.
- **Kept in the land's state** as `lights`, not `lamps`, because `lamps` already means brightness in the code (reviewer):
  `{cell: {"what", "side", "drew", "built"}}`. `side` is only for a wall lamp: which wall of the tile it's on. One per tile.
  `lights` is added to the old-save list in `Homestead._init` and to `start()`, and a `drop_bad_lights` like
  `Carpentry.drop_bad_plans` removes any whose wall or roof is missing in an old or edited save.
- **Candles on table-tops use the same system as radios on tables** (`rules/tops.gd` on `buildings`), so a candle moves with its
  table, and one whose table goes is handed back. If that work isn't in `main` when step 3 starts, the builder asks the owner.
- Placing, building and taking one down go through the host like every other build, and taking one down gives back what it
  cost. A wall lamp whose wall goes, or a hanging lamp whose roof goes, is given back to whoever takes the wall or roof down,
  or dropped as a pile if they've no room. That needs hooks in the wall and roof removal code.
- Each needs a small model in the blocky style and a B-menu picture.
- Indoor lamps join lanterns and string lights in `rules/rest.gd`'s comfort and talk. Rooms are only worked out on each PC,
  and `Rest.around()` counts only outdoor builds today, so the host counts an indoor lamp for seats under the same roof
  (`state.roofs`, which the host has). Diners indoors are already scored (`sim/traffic.gd`).
- **Candles live in two places**, `rules/tops.gd` on table-tops and `lights` on floors. The cleanup, comfort, window glow and the
  drawn-lights list each read both, through one helper that lists every light in the land.

## Joining midway, old saves, 4 to 10 players

- Everything about light is worked out on each PC from what's already shared (the hour, the weather, builds, `lights`, walls,
  floors, roofs, positions and facing). The only new shared things are `lights`, `off_hand` and `torch_on`, all in the state a
  joiner already receives in `welcome`.
- Ten players with flashlights on: a few real spotlights at most, plus drawn cones. Lamps are all drawn, so a big stop with
  dozens of lights is no worse than a few.
- Old saves: no `lights` means none. A person with no `off_hand` gets a flashlight, once.

## Checking it

- Tests:
  - Step 1: the drawn-lights list picks the nearest and never more than the limit, and fades rather than pops.
  - Step 2: an old save gives a flashlight; leaving and coming back doesn't give another; T is refused with nothing in the off
    hand; the overnight tidy-up leaves the off hand alone.
  - Step 3: rooms split at walls and doors; lamps place only where allowed and come back when taken down; a wall or roof going
    gives its lamp back; a lantern post can't go under a roof; bad lights in a save are dropped.
- Pictures before and after at dusk (6:30 pm) and late at night (11:30 pm), in the clearing and in the forest, serving and
  planting at 8 pm, and in step 3 inside a room with and without each lamp. Before pictures are in the shared notes folder,
  `dark-nights-shots/`. They're taken again on top of the weather work before step 1 starts.
- Seen working in the game with two players, one joining midway after dark, and a frame-time check at night with many lights
  and ten people's beams.

## Left to the builder

The exact night colours and brightness, the ring steps, how many drawn lights and real beams, the beam's angle and length, the
halo size, the lamp models, and how the light list is packed into its texture, all tuned from pictures and measuring and shown
to the owner.
