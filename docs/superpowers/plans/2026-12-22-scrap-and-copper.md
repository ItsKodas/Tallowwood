# Scrap and Copper Implementation Plan

> **For agentic workers:** built with superpowers:subagent-driven-development, one fresh builder per task. The owner's rules
> replace that skill's testing steps: see Global Constraints.

**Goal:** Drivers leave copper scrap, the crew takes it apart, melts it and pours bars, and bars make new things for any stop.

**Architecture:** Rules that every PC works out alike go in `rules/` (`scrap.gd`, `smelting.gd`), what the host does in `sim/`
(`scrapping.gd`, `furnaces.gd`), and the hands-on strips in `view/panels/`, all copied in shape from the hand mill and oven
(`rules/baking.gd`, `sim/ovens.gd`, `view/panels/mill_strip.gd`). Builds carry their own state. Nothing ticks over the network.

**Tech Stack:** Godot 4.8, GDScript, in `game/`.

**Spec:** `docs/superpowers/specs/2026-12-22-mine-and-metal-design.md` (approved), sections 4 to 8 and step 1 of Build order.

## Global Constraints

- Owner's rule: **write and run no tests.** Check only that the project imports with no errors, from `game/`:
  `timeout 100 godot_console --headless --path . --import --audio-driver Dummy`, twice when a `class_name` is added. An
  existing test whose expectation this changes is edited, unrun, and named in the report.
- Throwaway scripts and pictures are fine, in the scratchpad, never committed. Windows go on `--screen 1`, silent, and never
  turn the camera. `game/override.cfg` must be there and never committed.
- The sim is host-only. Clients use `Session.ask(action, args)`, and the host checks every argument's type, reach and stock.
- Works for one to ten players, with someone joining midway, walking off or dropping out. Old saves load as they are.
- **No build that exists today gains metal in its cost.**
- Bits, bars and sheets: never sold to drivers, never on the road sign, never sold by phone or in town.
- Metal never counts as "made" for the Making deeds (`today.made`).
- Skill saves time. It never adds or loses metal.
- All words in the game are pixel text, short and plain, in Australian English. Nothing says "coming soon", and nothing
  mentions the mine, the lease or steel yet.
- Match the code round it: comments that say why, typed GDScript, the file's own line endings.
- Commit each task on its branch. Never push, never `git stash`.

## Review Focus

- Two people at one scrap piece or one furnace: the second is told who's on it, and nobody loses or doubles metal.
- Someone closes the strip, walks off or disconnects halfway: the piece or pot is as they left it and free for the next.
- A full bag: refused with a reason, and the bits or bars stay where they are.
- A furnace or bay taken down, moved or saved with things in it: nothing vanishes. Refuse as the oven does.
- An old save, and one with a copper roof laid before today: loads, looks right, and points already earned don't drop.

## Names everything shares

| Thing | Id | Numbers |
|---|---|---|
| Copper bits | `copper_bits` | stack 20 |
| Copper bars | `copper_bars` | stack 20 |
| Copper sheets | `copper_sheets` | stack 20. Workbench recipe: 1 bar gives 2 |
| Copper watering can | `copper_can` | Workbench recipe: 1 bar, 1 plank. Holds 20 tiles |
| Scrap bay | `scrap_bay` | wood 4, planks 2. Size 2x2. Making tab |
| Furnace | `furnace` | bricks 12, stone 4. Size 2x1. Making tab |
| Copper shelves | `tall_shelves` | 2 bars, planks 8. As `shelves`, with 16 slots |
| Wide sprinkler | `wide_sprinkler` | 2 bars, stone 2. 40 tiles: every one within 4 steps |
| Copper lamp post | `copper_lamp` | 1 bar, glass 1, wood 1 |
| Research node | `metal_1` | "Copper", chapter 3, cost 18, after `making_1` and `making_4` |

---

### Task 1: Items, Research and deeds

**Files:** Modify `game/rules/things.gd`, `game/rules/unlocks.gd`, `game/view/panels/phone/tree_map.gd`,
`game/view/panels/phone/tree_app.gd`, `game/view/screen/icon_pictures.gd`, `game/view/goods_look.gd`, `game/sim/making.gd`.

**Produces:** the four item ids above; `Things.METAL := ["copper_bits", "copper_bars", "copper_sheets"]`; `metal_1`; branch
`metal`; deeds `mined`, `scrapped`, `poured` (from `today` keys of the same names) and `metal` (standing builds whose cost has
anything in `Things.METAL`); `Unlocks.HIDDEN_DEEDS := ["mined"]`.

- [ ] Add the items at the end of `_ITEMS`, in this order: bits, bars, sheets, can. Make them storable, in no goods list.
- [ ] Add both recipes. A recipe for something in `Things.METAL`, or `copper_can`, adds nothing to `today.made`.
- [ ] Add the branch, last in `BRANCHES`, with a copper colour and icon in `TreeMap`.
- [ ] `THINGS` gets `scrap_bay`, `furnace`, `tall_shelves`, `copper_lamp`, `copper_sheets` and `copper_can` on `metal_1`, and
  `wide_sprinkler` as `{"node": "metal_1", "also": "garden_2"}`: open once the stop has both. Handle `also` everywhere `node`
  decides what opens (`newly_open`, `for_tree`, `for_old`), and don't let it stop the node being counted as whole. Some of
  these are items and not builds, so `thing_name` and the Research page's pictures must cope.
- [ ] The builds don't exist until later tasks: add their `BUILDS` rows here, with costs from the table and plain box looks, so
  nothing refers to a missing id. Later tasks replace the looks.
- [ ] Tiers, all in business "Metal": `mined` [12, 60, 200, 600, 1500], `scrapped` [3, 15, 45, 120, 300] counted in bits,
  `poured` [1, 5, 15, 40, 100], `metal` [1, 3, 6, 10, 16]. Each then pays 25. `metal` is in `STANDING`, so it pays at dawn.
  `next_deed` never offers a hidden one.
- [ ] Look at the Research page with seven branches at the phone's upright and sideways sizes, and fix what doesn't fit.

### Task 2: The scrap bay

**Files:** Create `game/rules/scrap.gd`, `game/sim/scrapping.gd`, `game/view/panels/scrap_strip.gd`. Modify
`game/sim/traffic.gd`, `game/sim/homestead.gd`, `game/view/main.gd`, `game/view/build_look.gd`, `game/view/builds.gd`,
`game/view/hands.gd`, `game/net/messages.gd` if a new pose is needed.

**Produces:** `state.hands_on := {name: {"id": build id, "piece": piece number or -1}}`, one place for who's working at what,
with `Homestead.hands_on_by(id, piece) -> String`. Task 3 uses it. It's cleared for someone who stops, goes out of reach,
goes to town, sleeps or leaves, and is never saved.

- [ ] A bay carries `scrap: [{"n", "kind", "bits", "from"}]`, `n` never used twice. Kinds: `radiator` (2 or 3 bits), `pipe`
  (1 or 2), `wiring` (1).
- [ ] As a driver who stopped goes back to their car, a 40% chance of leaving a piece, if a finished bay stands. The stop gets
  `Scrap.a_day(crew) := clampi(2 + crew, 3, 6)` bits a day however many bays it has, by `Unlocks.crew`. A piece never goes past
  what's left of the day. Nothing comes while all bays together hold two days' worth. The day's count must survive a save and
  reload, so reloading never gives more.
- [ ] `from` is said in words: a driver's own name if they have one ("off Baz's old truck"), or else what they drive ("off a
  caravan"). A small piece of news says something was left, at most once a day.
- [ ] The bay shows each piece lying on it, by kind, up to six, with the SCRAP WANTED sign.
- [ ] Clicking a bay opens `ScrapStrip`, along the bottom like the mill's. Opening asks `scrap_start {id}`, which gives the
  first piece nobody's on. Three short parts, 10 to 20 seconds a piece: hold each bolt and drag it round until it drops,
  drag the copper off the frame along its length, then flick each bit into the copper tray and each bit of rust into the
  other. Wrong tray: it bounces back. A radiator has four bolts, a pipe two, and wiring has none and is stripped instead.
- [ ] Finishing asks `scrap_done {id, n}`. The host checks they're on it and that at least 4 seconds have gone by, gives the
  bits (bag, then storage in reach, as the mill does), removes the piece and adds the bits to `today.scrapped`. The strip goes
  on to the next piece by itself.
- [ ] A bay with scrap on it can't be taken down. Say to take the scrap apart first.

### Task 3: The furnace

**Files:** Create `game/rules/smelting.gd`, `game/sim/furnaces.gd`, `game/view/panels/furnace_strip.gd`. Modify the same shared
files as Task 2, and `game/view/land_sounds.gd`.

**Uses:** `state.hands_on` from Task 2.

- [ ] `Smelting.MELTS := {"copper_bits": "copper_bars"}`, `NEEDS := 3` to a bar, `MOST := 4` bars, 1 wood a bar.
- [ ] A furnace carries `pot: {} or {"item", "bars", "melted": 0 to 4}` and `moulds: [cook clock each is cool at]`, up to 4.
- [ ] One person at a time. Clicking opens `FurnaceStrip` on whichever part is next. Bars that are cool are taken first, by the
  same click.
- [ ] **Load:** 3, 6, 9 or 12 bits, as many as they have to begin with. `furnace_load {id, bars}`.
- [ ] **Bellows:** hold and let go to pump. The glow runs from dull red through orange to white, and falls by itself. In the
  orange band it melts, outside it nothing does. Each quarter asks `furnace_melt {id}`, no sooner than 2 seconds after the
  last. About 15 seconds done well. `melted` stays if they leave, for hours or overnight.
- [ ] **Pour:** drag to tilt the pot over one mould at a time. Steady fills it, too steep spills, and a spill runs back into the
  pot. Each full mould asks `furnace_pour {id}`, no sooner than 1 second after the last, and adds 1 to `today.poured`.
- [ ] A mould is cool after 60 on the cook clock, a game hour, worked out on each PC. All are cool by dawn.
- [ ] The next load can be melted while bars cool, and pours once there are empty moulds.
- [ ] In the world: the mouth glows while there's something in the pot, moulds go from orange to copper as they cool, and the
  hint says what a click does next, or how long the bars have to go. The glow is not one of the lamps in `LampList`.
- [ ] It can't be taken down or moved with anything in the pot or moulds.

### Task 4: The fryer and hotbox are built

**Files:** Modify `game/rules/things.gd`, `game/rules/pages.gd`, `game/sim/homestead.gd`, `game/sim/carpentry.gd`,
`game/view/screen/build_tray.gd`, `game/view/panels/phone/delivery_app.gd`, looks and icons for the two new things.

- [ ] Fryer: bricks 8, planks 4, glass 1. Hotbox: planks 8, bricks 4, glass 3. Four hits each. That's within a few dollars of
  the $60 and $80 they cost now. Keep `item`, so taken down they come back as the fryer or hotbox. Remove `is_ordered` and
  everything that asked it.
- [ ] They're built, planned and moved like any other build, and still set down from someone's hands for nothing.
- [ ] Orders on the way, ones in bags and ones standing all still work.
- [ ] Hillcrest sells `crockery` ($12, a stack of plates and cups) and `tea_towels` ($8, a rail of them), for looks, set down
  from the hands on tables and ledges as the small town things are. New words for Hillcrest that don't promise fryers.
- [ ] Find every line that tells players to order either one and put it right.

### Task 5: Copper things

**Files:** Modify `game/rules/water.gd`, `game/sim/watering.gd`, `game/sim/farming.gd`, `game/sim/farmhands.gd`,
`game/view/hands.gd`, `game/view/screen/slot_row.gd`, `game/view/builds.gd`, `game/view/build_look.gd`,
`game/view/person_look.gd`, `game/rules/rest.gd`.

- [ ] `Things.CANS := ["watering_can", "copper_can"]`, used wherever the watering can alone was looked for, but not in the
  guide's step that asks for the first one to be made.
- [ ] `Water.can_holds(person) -> int`: 20 with a copper can anywhere they carry it, or else 10. It replaces `CAN_HOLDS` as the
  limit. Dropping the copper can leaves at most 10 in the other. Farmhands stay at 10.
- [ ] `Water.sprinkles(what) -> Array[Vector2i]`: today's 12, or 40 for the wide one, nearest first. The marks in build mode
  show the right ones.
- [ ] Tall shelves work wherever `shelves` does, in stocking, zones, tills and the storage panel, with 16 slots showing.
- [ ] The copper lamp counts as a lantern near a seat, comes on when lanterns do, and reaches half as far again.
- [ ] Looks for all four, copper and clearly not the old ones.

### Task 6: Copper roofing

**Files:** Modify `game/rules/roofs.gd`, `game/sim/carpentry.gd`, `game/sim/homestead.gd`, `game/view/houses.gd`,
`game/view/roof_look.gd`, `game/view/panels/roof_panel.gd`.

- [ ] `COVERS` gains `"copper_sheets": "Copper"`, one sheet a tile, paid and refunded as the others are.
- [ ] A copper tile keeps `laid`, the day it went on. Changing the shape of a roof keeps the day of tiles that were copper
  already. A roof with none, or a silly one, counts as laid today.
- [ ] `Roofs.age(tile, day) -> int`, 0 to 3, a step every 5 days: bright, brown, brown going green, green. The colour goes by it,
  and roofs are drawn again on a new day only if one changed. A roof with mixed ages is still one shape with no gap.
- [ ] The panel offers copper once Research has opened it or they have any sheets, and still fits.

### Task 7: Review, look and merge

- [ ] Merge the two lanes, import, and read the whole diff.
- [ ] A fresh reviewer who built none of it checks the diff against this plan, the design and the Review Focus list.
- [ ] Fix what's real, and have the fixes checked.
- [ ] Take pictures: the bay with scrap, both strips, the furnace lit, all copper things, a roof at each age, the Research page.
- [ ] Play the whole chain by script on a throwaway save, from scrap left to a lamp built, with a save and reload halfway.
- [ ] Merge into local main, remove the worktrees, tell the owner what the reviewer found.

## Order

Task 1 first. Then two lanes in their own worktrees: **A** (`claude/scrap-copper`) builds 2 then 3, and **B**
(`claude/scrap-copper-b`) builds 4, 5 then 6. Task 7 brings them together.
