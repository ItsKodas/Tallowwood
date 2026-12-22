# The Dark Tunnel and Splitting Rock: Implementation Plan

> **For agentic workers:** built with superpowers:subagent-driven-development. The owner's rules replace that skill's testing
> steps: see Global Constraints.

**Goal:** The owner can step into a pitch-black tunnel with a flashlight, find a slab by its light, split it with wedges and
carry copper ore out, to judge whether it's fun before the rest of the mine is built.

**Architecture:** The game knows two places today, the stop and the town, by name, all through the code. A table of places
comes first, and the mine is its third row. The mine's shape is fixed data every PC has (`rules/mine.gd`), as the town's is.
Slabs are in the shared state, and the host decides every blow (`rules/slabs.gd`, `sim/digging.gd`). The dark is one number on
each PC, `underground`, that every shader reads, with a map of the rock that lights can't cross.

**Spec:** `docs/superpowers/specs/2026-12-22-mine-and-metal-design.md` (approved), section 3, and step 2 of Build order.

## What's in this part, and what isn't

In: the yard, the mouth, one way in that forks to two working ends, the dark, the flashlight underground, splitting slabs
alone or together, copper ore, the 12 lumps a day.

Not yet, and nothing in the game may mention them: the lease, the cab and map, headings moving forward, props, lanterns,
the ore cart, the crushing block, Glenys, the glow-worms, the mine's songs, the mining deed. **The only way in is the console**, so nobody
finds a half-built mine by playing. Ore has no use yet.

## Global Constraints

- Owner's rule: **write and run no tests.** Check that the project imports with no errors, from `game/`:
  `timeout 100 godot_console --headless --path . --import --audio-driver Dummy`, twice when a `class_name` is added. An
  existing test whose expectation this changes is edited, unrun, and named in the report.
- Throwaway scripts and pictures are fine, never committed. Windows go on `--screen 1`, silent, never take keyboard focus and
  never turn the camera. `game/override.cfg` stays as it is and is never committed.
- The sim is host-only. Clients use `Session.ask(action, args)`. The host checks every argument's type, reach and stock.
- One to ten players, joining midway, walking off or dropping out. Old saves load as they are.
- **Above ground nothing looks or runs any differently.** The stop and town are drawn just as before, and what's only for
  underground costs nothing there.
- Skill saves time. The most it adds is the third lump of a clean split. Ore is never lost or doubled.
- Ore is never sold, by anyone to anyone, and never on the road sign.
- Never frightening: no monsters, jumps, cave-ins or injuries. Nothing found is anyone's heritage: plain rock, old rails.
- All words in the game are pixel text, short and plain, in Australian English.
- Every sound that tells you something has something to see that says the same.
- Match the code round it: comments that say why, typed GDScript, the file's own line endings. Commit each task. Never push,
  never `git stash`.

## Review Focus

- Two people on one slab: both strike at once with lag, one leaves halfway, one's bag is full, one's at the day's limit.
- Opening the phone or a picture of a build underground: it's not left dark afterwards.
- Someone in the mine when the day ends, when they disconnect, when they reconnect, when the host reloads: they're back at the
  stop, with their things.
- A spot sent from the stop, town or the mine, arriving while they're somewhere else: dropped.
- The light: any way it leaks through rock, a slab whose crack can't be lit from where you can stand, a black screen with no
  way to see at all, and anything left dark after coming out, going to the title or loading another game.
- An action meant for one place asked for from another: refused.

## Names everything shares

| Thing | Name | Numbers |
|---|---|---|
| Place | `Mine.IN_MINE` = `"mine"` | `Mine.OFFSET` = (2000, 0), `Mine.SIZE` = (56, 44) |
| Ore | item `copper_ore`, "Copper ore", one "lump of copper ore" | stack 20, tag Building, storable |
| A day's limit | `Slabs.A_DAY` | 12 lumps a player, by `Unlocks.player_of` |
| A slab pays | `Slabs.CLEAN`, `Slabs.SHORT` | 3 lumps, or 2 if it snapped short, and 1 stone either way |
| Console | `mine`, `mine everyone`, `mine fresh`, `home`, `home everyone` | the host only |

---

### Task 1: Places, the mine's shape, and somewhere for the other two to plug in (first, alone)

**Files:** create `rules/places.gd`, `rules/mine.gd`, `rules/slabs.gd` (names and empty shape only), `sim/digging.gd`,
`view/mine/mine_hands.gd`, `view/mine/mine_look.gd`, `view/mine/slab_look.gd`, `view/panels/wedge_strip.gd` (these last three do
next to nothing yet). Change `rules/town.gd`, `rules/people.gd`, `rules/things.gd`, `sim/homestead.gd`, `sim/taxi.gd`,
`sim/console_commands.gd`, `net/session.gd`, `view/folks.gd`, `view/hands.gd`, `view/main.gd`, `view/screen/hud.gd`,
`view/around/around.gd`, `view/panels/phone/taxi_app.gd`, `view/town/cab_look.gd`, `view/goods_look.gd`, `view/icon_pictures.gd`.

**Places**
- [ ] `Places` is a table by name: offset, size, whether a sent spot is in it, `blocked()`, where people arrive, and what's allowed
  there on top of `ANYWHERE`. Stop, riding, town and mine are its rows. A place it doesn't know allows nothing, and a person
  whose `where` is unknown is at the stop.
- [ ] Every check that asks "town, or else the stop?" goes through it. Known: `Homestead._request` and `where_of`;
  `Session._is_where_now` and the start spot on rejoining; `Folks.blocked`, `is_here`, `to_sent`, `to_drawn`, `go_to_place`;
  `Main.show_place`, `_shown_turn`, `_process` into `_step_town`, `_what_now`, the F chain, `empty`, and `Builds.shown`;
  `CabLook.found`. `not is_at_stop()` means "in town" in several of them. Search for the rest.
- [ ] Cabs stay town's alone. `Taxi.who_is_in_town` splits into who's away from the stop (the day's end) and who's in town or
  riding (`around.gd`, `taxi_app.gd`), so nobody in the mine is said to be in town, and no cab waits for them.
- [ ] Every action of the mine's first checks `where_of(state, name) == Mine.IN_MINE`, as `TownTrade.buy` does for town.

**The shape**
- [ ] `Mine`, in local cells: a yard about 16 by 10 in daylight, the timbered mouth, a drift two to three tiles wide running in
  about 12 with one bend, then a fork to two chambers, each about 8 by 7.
  - `is_floor(cell)`, `is_rock(cell)`, `is_underground(spot)` (past the mouth), `blocked() -> Obstacles` (with a ring round
    the edge as town's has), `layout()` (every key the stop's drawing expects, as `Town._make`), `ARRIVES` (ten spots in the yard),
    `MOUTH_LAMP`, `RAILS` (cells, from the mouth to both chambers), `SIGNPOST`, `clear_line(from, to) -> bool`.
  - `FACES: Array[Dictionary]`, three in each chamber: `{"at", "out", "end"}`. `at` is the middle of the slab's foot against the
    wall, `out` the way it faces, `end` the chamber, 0 or 1. Each can be stood at from in front and from **both** sides at 60 degrees off
    square, two tiles away, with a clear line and a person's width to spare. **None faces away from the camera** at `Mine.TURN`.
  - Prove it with a throwaway script, and print the shape as text in the report.
- [ ] The mine always opens at `Mine.TURN`, whatever I keep for the stop. Turning there is forgotten when I leave, and never saved
  as the stop's.
- [ ] `state.mine` is filled in for old saves. `Homestead.apply` has one change, `{"do": "mine", ...}`, for everything in it.
  `Digging` has `request`, `step`, `let_go`, `forget` and `end_of_day`, called from the right places. `send_to` calls
  `digging.let_go(name)` as anyone leaves the mine. `People.rename` covers every name in `state.mine`.
- [ ] `copper_ore` goes at the end of `_ITEMS`, in `Things.METAL`, with a pile and a picture. It has no price, so it's never sold.

**The light someone carries**
- [ ] `Homestead.has_light(state, name)`: a flashlight in the Off hand, or being in the mine. Nothing's stored for the loan and
  it's never an item. `light_on` stays the one switch. The host turns it on as someone passes the mouth going in, and off as they
  leave if they've none of their own. `_light`, `Main.flashlights()`, `Folks._off_hand_of`, the HUD, the hint and the click all go by
  `has_light`. The click and key work in the mine, whatever else the Off hand has, plates too.
- [ ] **I can aim it.** In the mine, standing still, I turn to face the mouse, smoothly. Walking, I face where I walk, as ever. With the
  strip open I keep facing the slab. Facing is sent already.

**Getting there**
- [ ] Console, the host's: `mine` sends the host to the yard and `mine everyone` everyone at the stop, but nobody asleep, knocked out, in a
  lark, holding plates or on a job by hand, and it says who it left. `home` and `home everyone` only move people who are in the mine.
  `mine fresh` clears today's lumps for everyone and puts a new slab on every face. Help says the mine isn't finished.
- [ ] `MineHands`, wired to the hint, F and the click as `TownHands` is. In the yard, F at the signpost, "Head home" (action
  `mine_home`), takes anyone back to the stop. Friends have no console, so nobody's ever stuck.
- [ ] `Main` adds `MineLook` and `SlabLook`, steps them in `_step_mine()`, and opens and closes `WedgeStrip`. Draw the mine as plainly
  as you like: a floor, and blocks for rock.

### Task 2: The dark (after Task 1, in its own worktree)

**Owns:** every shader, `view/mine/mine_look.gd`, `view/mine/mine_ground.gdshader`, `view/sky.gd`, `view/lamp_list.gd`, `view/sparks.gd`,
`view/build_shot.gd`, `view/pixel_screen.gd`, `view/land_sounds.gd`, `view/music.gd`, the settings, `project.godot`. In `view/main.gd`,
only `lights_shown`, `flashlights`, `_show_night`, the weather and `_step_mine`'s dark. In `view/folks.gd`, only the outlines.

- [ ] One number, `underground`, 0 to 1, a shader global. It eases to 1 over about 0.6 seconds as I step past the mouth, and back.
  It's 0 at once whenever I change place, leave the game or go to the title (`Main.empty`).
- [ ] At 1 there's no light but lamps: no sun, moon, sky, fill, `night_floor`, `lift` or `indoor_night`, and no rain, lightning,
  sunbeams or clouds. Lamps shine in full whatever the hour, the mouth's by day too. What glows without being lit (chips off a
  pickaxe, marks) is dimmed to suit. Night brightness makes no difference.
- [ ] Pictures drawn in a world of their own (`BuildShot` and the like) take no notice of `underground`: they're made once and kept.
- [ ] **Rock stops light.** A shader global map of the mine's rock, one dot a cell. While `underground` is over 0, a light only
  reaches a spot if the line between them crosses no rock. Step off along the face's own normal, about 0.3 of a tile, before
  walking the map, or a face lit from the side goes black. Drawn rock stays within 0.2 of its cell's edge. A beam's walk starts
  at the person's middle. Check reach, then the beam's angle, then walk, at most 12 cells. Nobody walks it above ground, where
  the lights of anyone underground aren't listed at all.
- [ ] **The flashlight's a beam underground:** the way the person faces, about 5.5 tiles long and 50 degrees wide, soft at the edges in the
  same stepped dots, plus a small glow round them. LampList gets a third row for which way and how wide, where nothing means all round.
  The far side of a chamber stays black. Above ground it's exactly as it is now.
- [ ] Friends, and I, always show as a faint outline with the name, even in the black. The finished picture has 16 steps to a
  colour, so anything under about 1/16 is black: the outline and "Brighter underground" must both be over that.
- [ ] The look: rough rock about two tiles high in the game's chunky blocks and dusk colours, darker as it goes in, timber at
  the mouth, rusty rails. Rock between me and the camera is cut to a low stub, worked out again at each camera turn, so the
  floor and the faces can always be seen. Uncut rock is plain black from above. From the yard the hill hides the
  tunnels, and from inside the yard's dark but for the mouth's lamp.
- [ ] Settings, beside Night brightness: "Brighter underground", off to begin with. It lifts the black a little. The first time I go in:
  "Too dark? Settings has Brighter underground."
- [ ] Sounds underground: no rain, traffic, birds or crickets, stone footsteps, and a drip now and then (write its maker in the
  same way as the others in `sounds/make-sounds.py`, at the end of the file). The music fades right down, and comes back.
- [ ] Pictures at the default zoom and 1280x720: the yard by day and night, just inside, the fork, each chamber with the flashlight on
  and off, two people with crossing beams, at all four main camera turns. And the stop at night, before and after, the same.

### Task 3: Splitting a slab (after Task 1, in its own worktree, beside Task 2)

**Owns:** `rules/slabs.gd`, `sim/digging.gd`, `rules/people.gd`, `view/panels/wedge_strip.gd`, `view/panels/wedge_board.gd`, `view/mine/slab_look.gd`,
`view/mine/mine_hands.gd`, and its own sounds in `sounds/make-sounds.py`, put before the lines Task 2 adds at the end. In `view/main.gd`,
only the strip and `_step_mine`'s slabs. No shaders.

`state.mine = {"slabs": {face: slab}, "took": {player: {"day", "lumps"}}, "owed": {name: lumps}, "on": {name: face}}`. A slab is
`{"n", "loose", "chalked", "wedges", "groans", "is_down", "is_short", "left", "by", "back_at"}`. Its crack, how many wedges it wants, which spots are
hollow and what each needs come from `n` and the land's number, the same on every PC. `on` is never saved. `Slabs.drop_bad` clears
anything that makes no sense on loading. `took` drops other days.

- [ ] Every slab action carries the slab's `n`, and one for a slab that's gone is refused quietly.
- [ ] **1. Clear:** three swings of a pickaxe knock the loose rock off the face.
- [ ] **2. Read by light.** The crack runs in two stretches, sometimes three. Each only shows when a light falls across it from **its own side**,
  left or right: somebody's lit light within 5 tiles, facing within 45 degrees of the slab, a clear line, 45 to 85 degrees off square.
  Between 30 and 45 it shows faintly, so moving the right way helps. F or a click chalks what's showing ("Mark the crack"), and it stays
  for everyone. Alone you cross over. With a friend on the other side it all shows at once.
  - `Slabs.raked(state, people, face) -> {"left": 0 to 1, "right": 0 to 1}` is the one rule for the drawing and the host. `people` is
    `{name: {"at", "facing"}}` in the mine's own cells. The host allows 10 degrees and 0.9 tiles more.
  - Lit wrongly, the hint says: "No crack from here. Try your light from the side." It stops once I've chalked two slabs.
  - Copper shows as pale, twinkling flecks as well as green, so it's found without telling colours apart.
- [ ] **3. Set the wedges, in a strip** like the furnace's, along the bottom, the slab's face large and the crack across it. Six to seven
  spots are marked. Drag along the crack and each rings or knocks as I pass: a clean ring and a bright ripple is solid, a dull knock
  and a puff of dust is hollow. Click a solid spot to set a wedge. Three to five are wanted. One in a hollow jams, and takes three
  clicks to work loose. While a friend rakes the slab, the hollows show as dark gaps with no tapping.
- [ ] **4. Strike them.** A click is a light blow, worth 1. A heavy one is worth 3: hold for 0.4 seconds, or right click. Each wedge
  needs 4 to 7. Every wedge starts the same height and sits flush at its need, with three marks on its side for the last three
  blows' worth, its note rising as it goes. At its need it sings and shines, and stays so.
  - The slab groans, with short cracks everyone sees, if a blow goes past a wedge's need, or leaves it 4 or more ahead of a
    neighbour that isn't singing. The second groan snaps it short.
  - All singing: it splits clean, with a crash and dust. Nobody can be under it or hurt.
  - At most one blow a person every 0.5 seconds, with slack for lag. A blow says how deep its sender saw the wedge. If a friend's
    blow got in first and this one would now go wrong, it does nothing. Two honest strikers never snap a slab by lag.
  - **Up to two people work one slab, in any order,** so neither waits on someone who's gone quiet. Each sees the other's blows. The host
    lets go of anyone who closes the strip, leaves, drops out, steps out of reach or does nothing for 20 seconds. A third person's told:
    "Sam and Alex are on it. Hold your light on it from the side to share it."
- [ ] **5. Break it up:** four swings of the pickaxe.
- [ ] **Paid** on the last swing, in full, 3 lumps or 2 and a stone, to everyone who cleared, chalked, set, struck or broke it up, or raked it for the
  last blow, each up to their own 12 a day (by `Unlocks.player_of`, or the name when that's empty). Anyone at their limit still helps and
  gets nothing, said before they start: "You've got your 12 for today. This one's for the others."
- [ ] What doesn't fit, or belongs to someone who's gone, is `owed` to them, and goes in their bag as soon as they're in the game
  with room for it. It's said once: "No room for 2 lumps. They're yours when you've got space." A stone that doesn't fit isn't given.
- [ ] A cleared face gets a new slab 30 seconds later on the cook clock, with a rumble. Two faces of the three in each chamber start full.
  One chamber's slabs have few hollows, the other's more.
- [ ] Aim for about 60 seconds the first time and 35 to 50 with practice, alone. Don't pad it with clicks.
- [ ] A throwaway script plays 20,000 slabs each way: one at a time and heavy only should nearly always snap, careful light blows
  never, and heavy then light be quickest by about a third. Report the numbers.
- [ ] New sounds: a wedge's ring that goes up in pitch, a dull knock, a groan, the split.
- [ ] Pictures of the strip at 1280x720 and 1090x617, at each stage. Slabs in the dark wait for Task 4.

### Task 4: Join, review, fix, try

- [ ] Join both lanes. Pictures of a slab: unlit, lit square on with no crack, lit from each side, chalked, wedged, down and broken.
- [ ] One reviewer for code, multiplayer and saves. One for the feel, the dark and the words. One plays it through with two real
  processes. Fix what's real, and have the fixes checked.
- [ ] Merge into local main, open the game for the owner on a spare save, and ask one thing: is it fun? Tell them about `mine fresh`,
  which parts need a friend, and that a visit's length comes later, with the tunnels moving forward.
