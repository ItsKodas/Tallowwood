# Wind, and plants that move in it

*Asked for by the owner on 26 December 2026. They've seen a demo of it (branch `claude/foliage-demo`) and called it "absolutely incredible", apart from the trodden circle, which was made smaller. This is the design for the real game. Not approved yet.*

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

- **Each day has its own.** About one day in ten is nearly still, most have some breeze, and about one in seven blows hard.
- **It changes through the day:** quiet at dawn, most of it from late morning to mid-afternoon, dropping off after dark, with lulls on the way.
- **The weather comes first.** A storm blows hard while it's overhead, building as the sky greys. Rainy days are at least breezy. A misty winter morning is still.
- **It comes from a different way on different days,** from four that read well on screen. It only turns overnight.
- **Gusts** roll across the land in fronts, with a few faint streaks. The leaves you hear get louder as one goes over, and the storm's wind does the same.

### What moves

| | |
|---|---|
| **Long grass** | The most. It bends right over in a gust, and pales as it does |
| **Weeds, flowers, crops** | Less than grass. Crops sway a little, so a garden doesn't look frozen beside a moving paddock |
| **Bushes, saplings, tree tops** | Lean, rock and flutter. Trunks hardly move |
| **Leaves** | Come off trees in gusts and tumble along the ground. Wattles in bloom drop gold fluff |
| **Short grass** | New: a thin cover of short blades over open ground, thicker in some places. It's only drawn. It isn't a thing on the tile, and never has to be cut |

It happens on your land, in the bush around it, in town and in the mine's yard. Nothing blows underground or indoors.

### Walking through it

- Grass is pushed aside about as wide as the person, and flattened under their feet. It stands back up over about 26 seconds, so there's a narrow path behind you.
- It happens for everybody walking on the land: friends, staff and customers.
- It stays down under somebody standing still.
- Each PC draws its own trails from where it can already see people, so nothing's sent. If you've just joined, there are no old trails to see.

### Growing grass

- What comes up overnight starts as short shoots and gets longer each morning, until it's full length on the sixth day. Wildflowers and weeds do the same.
- Full-grown grass is longer in some places than others, as in the demo.
- **Cutting it gives one grass at any length.** That's how it is now, so nobody has to wait for it to grow. If long grass gave two, new land would hand out up to 1,740 more grass, at $1 each on the sign, and the best thing to do would be to leave everything alone.

### Wattles

- The orange balls go. A wattle **in bloom** is the demo's "full bloom": the whole top covered in gold.
- With the seasons in, that's **winter**, coming on through the end of autumn and finishing in spring. The rest of the year it's a green tree, a bluer green than a gum, with a shape of its own.
- That's what the seasons work does already, with the new tree in place of the old one.

### If your PC struggles, or you don't like the movement

A new row in Settings, under Game: **Grass and wind**.

| | |
|---|---|
| **Full** | Everything here |
| **Less** | No short grass, half the blades, fewer leaves |
| **Still** | The new plants without any movement, trails or leaves. For anyone the movement bothers |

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

1. **Remember the day each new plant came up, until it's full grown (picked).** At most about a thousand small entries in a save, and gone once they've grown.
2. **Only for show, worked out from the tile.** Nothing to save, but the grass you cut yesterday could be back at full length today.
3. **Every tile has a real length you can mow,** with short grass as a thing too. A lawn to look after is a chore nobody asked for.

## Rules it has to keep

- **Chunky pixels, never finer.** Blades are drawn at the game's dot size like everything else.
- **You can always find things.** Dropped goods, the guide's marks, build outlines and ripe crops have to show through or above long grass. Each gets looked at in the tallest grass before this counts as done.
- **It has to run.** On the owner's PC the demo took 1 to 2 ms more a frame at the widest view over packed grass, from about 8. The real one has to stay within 2 ms on Full and within half a millisecond of today's game on Less.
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
| **1. Wind and plants** | The wind's days, gusts and sounds, new grass, weeds, flowers and gums, bushes and crops that sway, the wattles, town and the mine's yard, and the setting | Large |
| **2. Trails, leaves and short grass** | Parting and trails, falling leaves, streaks, short grass over open ground | Medium |
| **3. Growing** | Shoots that grow by the morning, and the save | Small |

All three go out together.

**Left for later:** smoke, washing, flags and string lights in the wind, people talking about how windy it is, worn tracks where everyone always walks, fire that spreads with the wind (that's the fire trial's to ask for), a windmill, and leaves that pile up to be raked.

## What's ours

Grass that bends in the wind and parts around you is in plenty of games. None of the code or art is theirs. What makes ours look like ours is the dithered pixels, the straw of a dry winter, gums dropping leaves, and wattle going off in gold.

## What could go wrong

| Risk | What we do about it |
|---|---|
| Slow on an older PC | The setting. It's still only been measured on one fast PC, and needs a friend's old laptop |
| Too busy to look at for hours | Most days are gentle, and the wind drops for the dusk rush |
| Things get lost in the grass | Each kind of mark is checked in the tallest grass |
| Short grass covers the season's wildflowers and bare patches | It leaves bare patches bare and takes the ground's own colour, so it turns with it |
| It makes someone feel sick | Still |

## For the owner to decide

1. **Cutting gives one grass at any length,** so growing is only for looks?
2. **Wattles are gold in winter and green the rest of the year?**
3. **Wind changes nothing you do,** only what you see and hear?

## For whoever builds it

- `rules/wind.gd`: `Wind.at(state, hour) -> {force, way}`, all static, from `state.number`, `state.day` and `Weather.now(state, hour)`. No engine `hash()`: use the same seeded `RandomNumberGenerator` as `weather.gd`. Weather's own rolls and `RECIPE` don't change.
- `view/breeze.gd` keeps the clock, sets the shader globals (`wind`, `wind_puff`, `trodden`) and moves leaves and streaks. The clock stops when `land_clock` does. `view/wind.gdshaderinc` and `gust_at` in `breeze.gd` have to agree.
- In the demo, blades are camera-facing, and this renderer draws a MultiMesh black if it has custom data without colours.
- `season.gdshaderinc`: blades, turf, trees and bushes go through `in_season`. The wattle keeps `blooms`, and its blossom is painted over the new mesh. Turf takes `grass_today`'s colour at its foot.
- Short grass is a drawn layer in 12-tile pieces, like `WildLand`, remade when `wild`, floors, soil, builds or roads change in one. `Fields.tufts` and `WallFoot` use `wild_fine` too and should bend.
- `apply`'s "wild" change writes `to.sprouted[cell] = to.day` for grass, weeds and flowers, and erases it with the plant. Dawn drops any that are full grown. A missing `sprouted` is `{}`.
- `shapes_on`, `before` (what hides somebody) and the picked outline draw a plant's mesh again. They need the same sway, or they'll slide apart.
- Trodden picture: 6 dots a tile over the plot, half floats, only updated when somebody's moved. Try ten friends, four staff and a full car park.
- Settings follow `NightRow` in `settings_panel.gd`.
