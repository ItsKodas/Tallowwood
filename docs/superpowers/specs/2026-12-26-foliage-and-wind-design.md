# Wind, and plants that move in it

*Asked for by the owner on 26 December 2026. They've seen a demo of it (branch `claude/foliage-demo`) and called it "absolutely incredible", apart from the trodden circle, which was made smaller. This is the design for the real game. Two critics read the first draft, and this is the version with their fixes in: see the end. Approved by the owner on 26 December 2026.*

## What the owner asked for

> its super static, the only thing changing is the lighting, all the trees, grass and bushes don't move one bit though. Could you create some demos of overhauled foliage, different lengths of grass (could actually grow over time) swaying trees and stuff.
>
> The grass should probably move the most, i know theres wind sounds, if we added leaves falling in the wind (with the wing) and some wind gust animations too. Then the grass could somewhat flex with it. Then when the character walks through long grass, it actually moves the grass out the way and leaves behind a little trail.
>
> the trees with orange spheres look way too much like fruit, i think they are supposed to represent our acacia tree?

> the wind can vary day to day and a bit throughout the day like its own weather cycle, some days can be very calm, others very windy

> only issue i have is with the grass folding down when people are standing on it, the circular diameter is way too large

## The idea in one line

**The land's alive: there's a wind with its own days, and everything that grows moves in it.** It's all for looking at and listening to. Nothing is easier or harder because it's windy.

## How it works today

- Trees, bushes and grass are drawn once and never move, apart from a shake when they're hit.
- Cutting long grass or weeds gives one grass. 160 new plants come up each night on bare ground (more with more friends), full size at once. New land has about 1,740 tiles of grass and weeds, out of 5,984.
- Weather is worked out from the save's number and the day, so every PC agrees and nothing's sent.
- One wind-in-the-leaves sound plays at the same loudness all day. A storm has its own wind sound.
- The seasons work (built, not merged yet) recolours the ground and plants through the year, and paints blossom over the wattles we have now, so they're yellow in winter.

## What you'd see

### The wind

- **Each day has its own,** and how likely each kind is goes by the season:

| Days in 100 | Nearly still | A breeze | Windy | Blowing hard |
|---|---|---|---|---|
| Autumn | 12 | 60 | 20 | 8 |
| Winter | 20 | 60 | 15 | 5 |
| Spring | 5 | 50 | 28 | 17 |
| Summer | 6 | 54 | 28 | 12 |

  That's calmest in winter and windiest from spring, as it is at Beerburrum, going by a summary of the Bureau's averages (the page itself couldn't be opened). The numbers are first guesses. Over a year about one day in ten blows hard.
- **It changes through the day:** quiet at dawn and strongest from late morning to mid-afternoon, with lulls on the way. **It eases off from 4 pm and is never more than a breeze from 5:30,** so the dusk rush stays easy to read, and stays quiet overnight.
- **The weather comes first.** Before a storm it goes still as the sky greys, then the first gust hits just ahead of the rain and it blows hard until the storm's gone. Storms are over by 5 pm, unless the host's called one up, and then it blows as long as it lasts. Rainy days are at least breezy, and so are days when the fire danger is Extreme, apart from that lull before a storm.
- **It comes from a different way on different days,** from four that read well on screen. It only turns overnight.
- **Gusts** roll across the land in fronts, with a few faint streaks. The leaves you hear get louder as one goes over, and the storm's wind does the same.

### What moves

| | |
|---|---|
| **Long grass** | The most. It bends right over in a gust, and pales as it does |
| **Weeds, flowers, crops** | Less than grass. Crops sway a little, so a garden doesn't look frozen beside a moving paddock |
| **Bushes, saplings, tree tops** | Lean, rock and flutter. Trunks hardly move. The town's jacarandas do too |
| **Smoke** | From chimneys and campfires. It leans the way the wind's going, or it'd look wrong beside bent grass |
| **Leaves** | Come off trees in gusts and tumble along the ground. Wattles in bloom drop gold fluff |
| **Short grass** | New: a thin cover of short blades over open ground, thicker in some places. It's only drawn. It isn't a thing on the tile, and never has to be cut. At the stop and the bush around it only |

Plants move on your land, in the bush around it, in town and on the hill by the mine. Nothing blows underground or indoors.

### Walking through it

- Grass is pushed aside about as wide as the person (0.84 of a tile, as in the demo now), and flattened under their feet. It stands back up over about 26 seconds, so there's a narrow path behind you.
- It happens for everybody walking near what you're looking at: friends, staff and customers. In town and at the mine too.
- It stays down under somebody standing still.
- Each PC draws its own trails from where it can already see people, so nothing's sent. If you've just joined, there are no old trails to see.

### Growing grass

- What comes up overnight starts as short shoots and gets longer each morning, until it's full length on the sixth day. Weeds do the same. **Wildflowers are in flower from the first morning,** so you can always tell one from grass.
- You'll mostly see it on land you've cleared and left. New land and old saves start full grown.
- Full-grown grass is longer in some places than others, as in the demo.
- **Cutting it gives one grass at any length.** That's how it is now, so nobody has to wait for it to grow. If long grass gave two, new land would hand out up to 1,740 more grass, at $1 each on the sign, and the best thing to do would be to leave everything alone.

### Wattles

- The orange balls go. A wattle **in bloom** is the demo's "full bloom": the whole top covered in gold.
- That's **late autumn and winter**, with a little left in spring, as the seasons design already has it. The rest of the year it's a green tree, a bluer green than a gum, with a shape of its own.

### If your PC struggles, or you don't like the movement

A new row in Settings, under Game: **Grass and wind**.

| | |
|---|---|
| **Full** | Everything here |
| **Less** | No short grass, half the blades, fewer leaves, no streaks, and gentler gusts |
| **Still** | As light as Less, with no movement, trails or leaves at all. For anyone the movement bothers |

It's each person's own choice and changes nothing for anyone else.

## Approaches

**How plants move**

1. **On the graphics card (picked).** The demo works this way. Each point of a plant works out its own lean from the wind. It doesn't matter how many there are to the processor, which already has the whole stop to run.
2. **A few drawn pictures for each plant, swapped in turn.** Closest to hand-made pixel art, and cheap. But gusts couldn't roll across, grass couldn't part around feet, and the demo already looks right.
3. **Move each plant from the game's code.** Easiest to write. Thousands of plants a frame is far too slow.

**Where the wind comes from**

1. **Worked out from the save's number, the day, the hour and the weather (picked).** Same on every PC, nothing sent, nothing saved, and it agrees with the storms.
2. **The host rolls it and sends it.** Needed only if wind did something, and it doesn't.

**Growing grass**

1. **Remember the day each new plant came up, until it's full grown (picked).** About 300 small entries in a save playing alone, and up to about 1,500 with ten friends, and they go as the plants grow up.
2. **Only for show, worked out from the tile.** Nothing to save, but the grass you cut yesterday could be back at full length today.
3. **Every tile has a real length you can mow,** with short grass as a thing too. A lawn to look after is a chore nobody asked for.

## Rules it has to keep

- **Chunky pixels, never finer.** Blades are drawn at the game's dot size like everything else.
- **You can always find things.** Dropped goods, the guide's marks, build outlines and ripe crops have to show through or above long grass. Each gets looked at in the tallest grass before this counts as done.
- **It has to run.** On the owner's PC the demo took 1 to 2 ms more a frame at the widest view over packed grass, from about 8. That didn't count trails for staff and customers. The real one has to stay within 2 ms on Full in a full car park with ten people, and close to today's game on Less. The computer's and the graphics card's time are measured apart, old and new in the same run, with the slowest 1% as well.
- **No hitches.** Laying floors or clearing land only remakes the short grass near it, a piece at a time.
- **Pausing stops it,** as it does the rain.

## With friends

- Everyone has the same wind, on the same day, coming the same way. Exactly when a gust goes over may differ a little between PCs.
- Growing grass is the only thing that's shared. Each PC already hears about every plant that comes up and knows the day, so nothing new is sent. It goes in the save, and to anyone who joins.

## Old saves

Everything standing in an old save is full grown. Nothing else changes, and the weather and rain stay exactly as they were.

## How it's built

It starts from the game once the seasons are merged, as both change the same plants. The demo's code is a guide, not something to merge.

| Step | What's in it | Size |
|---|---|---|
| **1. Wind and trees** | The wind's days, gusts and sounds. Gums, wattles, bushes and saplings at the stop, and the setting | Medium |
| **2. Grass** | New long grass, weeds and flowers that bend, crops, and the tufts by walls and beds | Medium |
| **3. Town and the mine's hill** | They share the plants, so the new ones show up there as steps 1 and 2 go in. This finishes and checks them | Small |
| **4. Trails, leaves and short grass** | Parting and trails, falling leaves, streaks, smoke, and short grass last | Medium |
| **5. Growing** | Shoots that get longer each morning, and the save | Small |

Each is measured before the next starts. Short grass is the first thing to go if it costs too much. Steps 1 to 4 go out together, and growing can follow if it isn't ready.

**Left for later:** washing, flags and string lights in the wind, people talking about how windy it is, worn tracks where everyone always walks, fire that spreads with the wind (that's the fire trial's to ask for), a windmill, and leaves that pile up to be raked.

## What's ours

Wind you can see, and grass that bends and parts, are in plenty of games: *Ghost of Tsushima*, *Breath of the Wild*, and *Stardew Valley*'s windy days. Those are shared ideas, and none of the code or art is theirs. The demo's wind streaks curl over at the end, which is close to *The Wind Waker*, so ours will be plain lines. What makes ours look like ours is the dithered pixels, the straw of a dry winter, gums dropping leaves, and wattle going off in gold.

## What could go wrong

| Risk | What we do about it |
|---|---|
| Slow on an older PC | The setting. It's still only been measured on one fast PC, and needs a friend's old laptop |
| Too busy to look at for hours | Most days are gentle, and it's never more than a breeze through the dusk rush |
| Things get lost in the grass | Each kind of mark is checked in the tallest grass |
| Short grass covers the season's wildflowers and bare patches | It leaves bare patches bare, takes the ground's own colour, and thins out where the flowers are |
| It makes someone feel sick | Still |

## For the owner to decide

1. **Is about one day in ten blowing hard right?** It's more in spring, and storms come on top of it.
2. **Cutting gives one grass at any length,** so growing is only for looks?
3. **For now the wind changes nothing you do,** only what you see and hear? The fire trial could still ask for fire that spreads with it.

## For whoever builds it

Paths are under `game/`, on the seasons branch.

**Wind**
- `rules/wind.gd`: `Wind.at(state, hour) -> {force, way}`, all static, from `state.number`, `state.day`, the season, `FireDanger.level` and `Weather.now(state, hour)`, so forced weather works. The lull is before the day's first storm spell, from `Weather.on(state, day)`, not from cloud alone, as it's grey for two hours afterwards too. Rain in the evening is a breeze at most. It uses the same kind of seeded `RandomNumberGenerator` as `weather.gd`, not engine `hash()`. Before `Seasons.began`, use autumn's row. Weather's own rolls and `RECIPE` don't change. The force eases towards what the rule says, so a corrected clock never jumps.
- `view/breeze.gd` keeps its own clock, which only stops when the game's paused. Not `land_clock`: it wraps each hour, and old trails would come back.
- **Never multiply the clock by something that changes,** such as the gust. The phase runs away and trees buzz after a few minutes. Gusts change how far things move, not how fast.

**Plants**
- This renderer draws a MultiMesh black if it has custom data without colours.
- Blade height is measured from the plant's own foot, or grass on the mine's hill swings wildly. That's needed in step 2, and the plants there have to look right with no per-plant data.
- The wattle's gold is in its mesh, with the seasons deciding how much shows. At 0 all of it does, so `SeasonLook`'s `TODAY`, `AUTUMN` and the default in `project.godot` go to -1, `LATE_AUTUMN` climbs from there, and `WINTER` stops at 0, or it'd paint the leaves yellow as well.
- Blossom tufts are picked from where a leaf is before it sways, plus the tree's own place, or they crawl. Jacarandas too.
- Take out the demo's own drying to straw, as `in_season` does that. Check gusts and trodden grass against winter's straw first, where they could go white.
- `fall()` in `wild_land.gd` hangs a tree from a turning holder, which moves its origin and so its luck: no sway while it falls.
- The picked outline grows a mesh along its normals, which flat blades don't have. Grass, weeds and flowers get a mark on the tile instead.
- `Houses` draws plants again as holes (`shapes_on`). Leave grass, weeds and flowers out, and give the rest the same sway. `Hiding`'s test (`before`) keeps to the still shape.
- The setting is a shader global that hides half the blades, as town, hill and yard are built once and never remade. Step 1 puts the row in, and each step after joins it.

**Trails**
- One picture for the place I'm in, moving with the view, cleared when I travel, and fed only by people there. Town and mine cells start from 0 like the plot's, so a shared one would show the stop's trails in town.
- Smoke: `Sparks.smoke` has one fixed drift now.
- Ready-made stamps, only walkers near the view, and at most about 12 uploads a second.

**Short grass**
- A drawn layer in 12-tile pieces, like `WildLand`, remade when `wild`, floors, soil, builds or roads change in one. Its colour needs `ground.gdshader`'s two noise pictures and `grass_today`. Town and the hill have ground shaders of their own, so it's left out there.

**Growing**
- `apply`'s "wild" change writes `to.sprouted[cell] = to.day` for grass and weeds, and erases it with the plant. That runs before the day turns, so age is `day - sprouted - 1`.
- `apply`'s "morning" drops any that are full grown, so clients do too. `Main`'s "morning" has to update the length of everything in `sprouted`, as nothing else touches those pieces.
- No `SAVE_FORMAT` change. A missing one is `{}`. Add it to `_is_usable` in `session.gd` and the moved fields in `old_land.gd`. The trailer tools place grass with `change`, so they need full-grown grass.

Settings follow `NightRow` in `settings_panel.gd`.

## What the critics found

Two fresh critics read the first draft, one as a friend in the crew and one against the code. Both thought it was worth building, and liked that nothing's sent, that there's no lawn to mow, and that there's a Still setting.

| What they found | What changed |
|---|---|
| It said the wind drops for the dusk rush, but the numbers had it at four fifths | Never more than a breeze from 5:30 |
| The wind ignored the seasons | Its own chances for each one, and Extreme fire days are never still |
| A new wildflower would look like grass for days, and flowers are worth three times as much | They flower from the first morning |
| Leaning grass beside smoke going straight up looks wrong | Smoke leans too |
| The Still setting might have been slower than Less | It's at least as light |
| Trees would buzz after a few minutes, which a short film can't show | Fixed in the demo, and a rule for the build |
| Trails from the stop would have shown up in town | A picture for each place |
| Trails for a full car park were never measured | Cheaper ones, and that's now the test |
| Wattles would have been gold in autumn too | They're green until the end of it |
| Shoots wouldn't have grown on screen | The morning updates them |
| The first step was too big | Five steps, each measured |

Nothing was turned down. The code critic then checked these fixes, and found two places where the wind's rules disagreed: an Extreme fire day with a storm on it, and a storm the host calls up at night. Both are settled above, and nobody's checked that last round.
