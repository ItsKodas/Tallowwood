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
the crushing block, Glenys, the glow-worms, the mine's songs, the mining deed. **The only way in is the console**, so nobody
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

- Two people on one slab: both strike at once, one leaves halfway, one's bag is full, one's at the day's limit.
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
| Console | `mine`, `mine everyone`, `home` | the host only |

---

### Task 1: Places, and the mine's shape (first, alone)

**Files:** create `rules/places.gd`, `rules/mine.gd`, `sim/digging.gd` (empty but for what Task 1 needs). Change
`rules/town.gd`, `sim/homestead.gd`, `sim/taxi.gd`, `net/session.gd`, `view/folks.gd`, `view/main.gd`,
`sim/console_commands.gd`, `rules/things.gd`.

- [ ] `Places` is a table by place name: `offset`, `size`, whether a sent spot is in it, `blocked()`, where people arrive, and
  the actions allowed there on top of `ANYWHERE`. The stop, riding, town and mine are its rows. A place it doesn't know allows
  nothing, and a person with an unknown `where` is at the stop.
- [ ] Every check that asks "is it town, or else the stop?" goes through it: `Homestead._request`, `where_of`,
  `Session._is_where_now`, the return to a start spot on joining, `Folks` (`blocked`, `is_here`, `to_sent`, `to_drawn`), and
  `Main.show_place`, `is_at_stop`, `_shown_turn`. **Cabs stay town's alone:** a cab never collects anyone from the mine, and
  `Taxi.who_is_in_town` splits into who's away from the stop (used at day's end) and who's in town.
- [ ] `Mine` has the fixed shape in local cells: a yard about 16 by 10 in daylight, the timbered mouth, a drift two to three
  tiles wide running in about 12 tiles with one bend, then a fork to two working ends, each a chamber about 6 by 5.
  - `Mine.is_floor(cell)`, `Mine.is_rock(cell)`, `Mine.is_underground(spot)` (past the mouth), `Mine.blocked() -> Obstacles`,
    `Mine.ARRIVES` (ten spots in the yard, `Taxi.LANDS_APART` apart), `Mine.MOUTH_LAMP`, `Mine.RAILS` (cells the rails run on,
    from the mouth to both ends), `Mine.CART` (the ore cart by the mouth, in the light).
  - `Mine.clear_line(from: Vector2, to: Vector2) -> bool`: no rock between two spots.
  - `Mine.FACES: Array[Dictionary]`, four in each chamber: `{"at": Vector2, "out": Vector2, "end": 0 or 1}`. `at` is the
    middle of the slab's foot against the wall, and `out` the way it faces. Every face can be stood at from in front, and from
    both sides at 60 degrees or more off square, two tiles away, with a clear line. **None faces away from the camera** at the
    turn the mine's first shown at. Leave free floor for four people in each chamber.
- [ ] People get there with `Homestead.send_to(name, Mine.IN_MINE, spot)`. The day's end brings them home as it does from town.
- [ ] Console: `mine` sends the host from the stop to the yard, `mine everyone` sends everyone at the stop, and `home` brings
  back whoever typed it, or everyone with `home everyone`. Its help says it's unfinished.
- [ ] In the yard, F at a signpost, "Head home", takes anyone back to the stop (action `mine_home`). Friends have no console,
  so nobody's ever stuck.
- [ ] `copper_ore` goes at the end of `_ITEMS`, as what someone holds is sent by its place there. It can be stored.
- [ ] Until Task 2 the mine may be drawn as plainly as you like.

### Task 2: The dark (after Task 1, beside Task 3)

**Files:** create `view/mine/mine_look.gd`, `view/mine/mine_ground.gdshader`. Change `view/night.gdshaderinc`,
`view/block.gdshaderinc`, `view/person.gdshader`, `view/sky.gd`, `view/lamp_list.gd`, `view/main.gd`, `view/land_sounds.gd`,
`view/view_settings.gd`, `project.godot` (shader globals).

- [ ] One number, `underground`, 0 to 1, a shader global. It eases to 1 over about 0.6 seconds as I step past the mouth, and back.
  It's 0 everywhere else, at once, whenever I change place, leave the game or go to the title.
- [ ] At 1 there is no light but lamps: no sun, moon, sky, fill, `night_floor`, `lift` or `indoor_night`, and no rain,
  lightning, sunbeams or clouds. Lamps shine in full whatever the hour. The Night brightness setting makes no difference.
- [ ] **Rock stops light.** A shader global map of the mine's rock, one dot a cell. While `underground` is over 0, a light only
  reaches a spot if the line between them crosses no rock. A wall's own face is lit by what's in front of it, so nudge the
  spot toward the light first. Keep it cheap: only lights within reach walk the map, and nobody walks it above ground.
- [ ] **The flashlight's a beam underground:** from the hand, the way I aim, about 7 tiles long and 50 degrees wide, soft at the
  edges in the same stepped dots, plus the small glow round me. LampList gets a third row for which way a light points and how
  wide, where nothing means all round. Above ground the flashlight is exactly as it is now.
- [ ] **Anyone without a flashlight is lent one there,** in the Off hand's place on screen and in their hand, never an item. It
  comes on by itself on going in. The click and key that work today's flashlight work it. It goes when they leave.
- [ ] Friends, and I, always show as a faint outline with the name, even in the black.
- [ ] The look: rough rock about two tiles high in the game's chunky blocks and dusk colours, darker as it goes in, timber at
  the mouth, rusty rails, puddles that catch the light. Rock between me and the camera is cut down to a low stub, worked out
  again at each camera turn, so the floor and the faces can always be seen. The uncut rock behind is plain black from above.
  From the yard the hill hides the tunnels. From inside, the yard is dark but for the mouth's lamp.
- [ ] An option in Settings beside Night brightness, "Brighter underground", off to begin with, that lifts the black a little.
- [ ] Sounds underground: no rain, traffic, birds or crickets. Drips now and then, stone footsteps, a little echo if the sound
  code allows it simply. The game's music fades right down while I'm underground, and comes back.
- [ ] Pictures, at the default zoom and 1280x720: the yard by day and at night, just inside, the fork, each chamber with the
  flashlight on, and off, two people with crossing beams, at all four main camera turns.

### Task 3: Splitting a slab (after Task 1, beside Task 2)

**Files:** create `rules/slabs.gd`, `view/panels/wedge_strip.gd`, `view/panels/wedge_board.gd`, `view/mine/slab_look.gd`.
Change `sim/digging.gd`, `sim/homestead.gd`, `view/hands.gd`, `view/main.gd`, `sounds/make-sounds.py`.

State: `state.mine = {"slabs": {face index: slab}, "took": {player: {"day", "lumps"}}, "cart": {name: lumps}}`. A slab is
`{"n", "loose", "chalked", "wedges", "groans", "is_down", "is_short", "left", "by"}`. How its crack runs, how many wedges it
wants, which spots are hollow and how much each wedge needs all come from `n` and the land's number, the same on every PC.
Everything is saved, and `Slabs.drop_bad` clears anything that makes no sense on loading.

- [ ] **1. Clear:** three swings of a pickaxe knock the loose rock off the face.
- [ ] **2. Read by light:** the slab juts out. Its crack is only drawn when a flashlight falls on it from the side: somebody's lit
  light within 5 tiles, a clear line, 45 to 85 degrees off square to the face. `Slabs.is_raked(state, spots, index)` is the
  one rule both the drawing and the host use, going by where people stand and not by exactly where they aim. Then F or a
  click chalks it ("Mark the crack"), and it stays marked for everyone, for good. Copper glints green in any light, so a slab
  is easy to find.
- [ ] **3. Set the wedges, in a strip** like the furnace's, along the bottom, with the slab's face large and the crack across it.
  Six to seven spots are marked along the crack. Tap one: a clean ring with a bright ripple is solid, a dull knock with a puff of
  dust is hollow. Drag or click a wedge into a solid spot. Three to five are wanted. In a hollow one it drops out at the
  first blow, which costs only time.
- [ ] **4. Strike them.** A click is a light blow, worth 1. Held for 0.4 seconds or more, a heavy one, worth 2. Each wedge needs 4
  to 7. It sinks, its note rises and the crack opens beneath it as it nears, and at its need it sings and shines.
  - Striking one that's 2 or more ahead of a neighbour loosens that neighbour by 1. So going along the line evenly is quickest.
  - Past its need, the slab groans and short cracks show, for all to see. Past it a second time, on any wedge, and it snaps short.
  - All singing: it splits clean, and comes down with a crash and dust. Nobody can be under it or hurt.
  - The host decides every blow. At most one blow a person every 0.25 seconds. **Up to two people work one slab, in any
    order** (the design had them take turns, but this way neither ever waits on someone who's gone quiet). Each sees the
    other's blows. A third is told who's on it.
- [ ] **5. Break it up:** four swings of the pickaxe, or fewer if they land on the green.
- [ ] **Paid** on the last swing, in full, to everyone who set a wedge in it or struck one, or was raking it with a light at the
  blow that brought it down, each up to their own 12 a day. Anyone at their limit still helps and gets nothing, and it's said
  before they start: "You've got your 12 for today. This one's for the others."
- [ ] Ore goes in the bag. What doesn't fit goes in the **ore cart by the mouth** under their name, and F there takes it. It's
  never lost. Someone home at the end of the day has it waiting the next time.
- [ ] A cleared face gets a new slab from behind after 30 seconds on the cook clock, with a rumble of stones. Three faces of the
  four in each chamber start full. One chamber's slabs have clear cracks, the other's have more hollows.
- [ ] Time to aim for, with practice: 60 to 90 seconds a slab alone, of which reading the light is 10 to 20.
- [ ] New sounds in `make-sounds.py`: a wedge's ring that goes up in pitch, a dull knock, a groan, the split. Only add. Don't
  change how the others are made.
- [ ] Pictures: a slab unlit, lit from the front with no crack showing, raked with it showing, chalked, with wedges in, down
  and broken. The strip at 1280x720 and 1090x617.

### Task 4: Join, review, fix, try

- [ ] Join both lanes. One reviewer for code, multiplayer and saves. One for the feel, the dark and the words. One plays it through
  with two real processes. Fix what's real, and have the fixes checked.
- [ ] Merge into local main, open the game for the owner on a spare save, and ask them one thing: is it fun?
