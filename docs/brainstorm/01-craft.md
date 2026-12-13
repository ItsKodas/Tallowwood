# Path 1: The Craft and the Professions

**The pitch:** every item is made of the same few properties and remembers whose hands it passed through. Nobody makes a "better" thing; they make a *different* thing the next person has to respond to.

## What other games teach

- **Quality that stops halfway kills the conversation.** In Stardew, a crop's star quality doesn't affect cooked dishes or artisan goods ([wiki](https://stardewvalleywiki.com/Crops), seen as a search excerpt; players say the same about cooking [here](https://steamcommunity.com/app/413150/discussions/0/276237094329388393)).
- **Varied materials create famous crafters.** Star Wars Galaxies rolled each resource with its own stats, and crafters with the best materials built real reputations. Its designer admits crafting still fell into grinding ([Koster](https://www.raphkoster.com/?p=25717)).
- **Hard dependence breaks small groups.** Eco players complain that one inactive person can stall a small server ([thread](https://devtrackers.gg/eco/p/632761b0-with-the-trend-of-every-update-making-a-given-profession-rely-more-and-more-on-other-players-how-much-further-is-this-going-to-go)). Vintage Story players argue that classes are too weak to matter, but that locked jobs would be unplayable for small groups ([thread](https://www.vintagestory.at/forums/topic/10584-vintage-story-wasnt-designed-with-multiplayer-at-its-core/)).
- **Automation can eat the fun.** One PlateUp reviewer enjoyed it less than coordinating roles with friends ([review](https://www.thexboxhub.com/?p=150991)). Schedule I players report nothing to do once all is automated, and that restocking is the dull part (search excerpts of Steam threads; I could not open them).
- **Depth behind a grind is hidden depth.** Travellers Rest players like changing ingredient attributes, but say progress drags until staff can be hired ([GOG reviews](https://www.gog.com/en/game/travellers_rest), search excerpts).

Everything below is my design judgement, not sourced.

## The system: seven numbers, five rules

Food has five tastes (**Sweet, Sharp, Savoury, Rich, Bitter**), a **weight** and a **shelf life**. A taste's strength is its points divided by weight in kg.

1. **Water is weight, not taste.** Adding water dilutes; removing it concentrates. Watering, drying, boiling and curing are all this rule. Wood follows it too: green timber warps and smokes, seasoned timber is stable and burns hot.
2. **Time turns tastes around a wheel.** Ripening turns Sharp into Sweet. Fermenting turns Sweet into Sharp. Ageing turns Sharp into Savoury.
3. **Fire and vessel leave a mark.** Smoke adds Bitter. Clay and stone set how steadily heat holds.
4. **A pot blends; a plate contrasts.** Pot ingredients average out. Plate ingredients answer each other: Rich needs at least half its strength in Sharp or the plate is *heavy*; Bitter needs twice its strength in Sweet or it is *harsh*.
5. **The land is rolled per save.** Your creek clay, wild yeast and hill soil have their own values. A wiki can teach the rules, not your answers.

**Scope guess:** 12 plants, 4 animal products, 5 woods, 3 clays, 8 stations, 12 customer types. No recipe list; players name their dishes.

**Keeping it usable:** one harvest is one crate with one set of values. Mixing crates averages them. Players chalk their own labels. Expect 4 to 8 live crates, not 200 stacks.

## Worked example: ground to plate

**Grower.** Same seed and compost in two beds. Both crates hold Sweet 12, Sharp 8, Savoury 4 points.

| Crate | Weight | Strength (Sweet/Sharp/Savoury) | Sold raw at 6/kg |
|---|---|---|---|
| Hill bed, dry | 4 kg | 3 / 2 / 1 | 24 |
| Creek bed, wet | 8 kg | 1.5 / 1 / 0.5 | 48 |

Each extra day on the vine turns 2 points of Sharp into Sweet and costs a day of shelf life.

**Cook.** Boil either crate down to 2 kg: 8 plates of sauce at 6 / 4 / 2. Seasoned wood drives off 1 kg in 20 seconds. Green wood takes 40, and adds 1 Bitter point per 20 seconds.

| | Seasoned wood | Green wood |
|---|---|---|
| Hill | 40 s, Bitter 0 | 80 s, **Bitter 2** (smoky) |
| Creek | 120 s, Bitter 0 | 240 s, Bitter 6 (harsh: would need Sweet 12) |

Add cheese at Rich 5. It needs Sharp 2.5; the sauce has 4, so it balances. Pick two days later and the sauce is Sweet 8, Sharp 2: now the cheesy plate is *heavy*. "Riper" was not "better".

**Host.** Prices: thin (no taste reaches 3) 4, plain or flawed 8, balanced 12, balanced and hitting a craving 16. Night drivers crave smoke (Bitter 2+); families dislike Bitter above 1. Eight smoky plates earn 128 at night, but only 64 at lunch.

**The conversation this creates:** the Host reports drivers asking for "the smoky one". The Cook traces it to the night the dry wood ran out. The Maker now keeps a green stack *on purpose*. The Grower gives the hill to the kitchen and the creek to the market stall.

**Make it visible:** any plate opens into one line per person: "Hill bed, picked early (Sam). Green oak (Jo). Boiled 80 s (Alex). Sold to a night driver (Kit)." Customers remark on causes ("bit smoky, I like it"), not stars.

## Four trades

Four, because there are up to four players. Each runs at a different **tempo**, so friends choose by temperament. Baker, brewer and mechanic are branches, not extra jobs to fill.

| | Grower (days) | Cook (minutes) | Maker (projects) | Host (seconds) |
|---|---|---|---|---|
| **Hands-on** | Dig, feed, water, taste, choose picking day, cross seeds | Chop, watch fires, taste, adjust, plate several orders | Fell, stack, saw, dig clay, fire bricks, build, fix trucks | Read arrivals, steer orders, chalk the board, run counter and pumps |
| **5 hours** | Dry beds taste stronger | Boiling down; Sharp answers Rich | Seasoning wood; which clay holds heat | Who craves what, by hour |
| **20 hours** | Crossing seeds; using last crop's leftovers in the soil | Ferments; saving bad crates; "until" cards | Ovens tuned for a dish; cellar conditions | Regulars' tastes; pacing a rush so the kitchen never jams |
| **60 hours** | A variety bred for one dish, named by you | A menu designed across seasons from this land | A smokehouse other players plan around | Creating demand: drivers detour for a plate you made famous |
| **Why others need them** | Sets what is possible | Turns crates into money | Builds everyone's instruments | Turns strangers into useful information |

The Maker must not run out of work once things are built: trucks bring daily repairs, woodpiles need rotating, and each new dish wants a different instrument.

## Pitching in, staff and solo: one tool, the card

A **card** is a method a player performed once and saved: "Hill crate, seasoned oak, boil 40 s."

- **Pitching in:** a friend following your card gets your result. No output penalty. The specialist's edge is *reading* (exact "Sharp 4" where others see "quite sharp"), running more stations at once, and improvising when the crate is wrong.
- **Staff** follow cards but never invent or adapt. New staff drift by up to 1 strength either way; training beside you narrows it. They take hauling, washing and restocking first.
- **Absence is felt, precisely.** The card says 40 s but today's crate is from the creek. Staff stop at 6 kg of thin sauce (Sweet 2) that sells for 4. Service continues, and the Cook returns to a story and a card to fix.
- **Better cards are a skill.** Early cards use times. At about 20 hours you can write conditions: "boil *until* 2 kg."
- **Solo:** practise one trade live, write cards for the others, and rotate. Fewer players means slower traffic, same rules.

So great players always beat great staff: staff repeat, players discover.

## The early hours

In hour one there are not four professions; there are about two jobs and a lot of carrying. Don't fake roles. Make it a shared expedition and let trades split off.

- **0 to 20 min: all hands.** Clear a patch together. Sawing and log-carrying go faster in pairs. The crate also holds a cooking pot and a blank sign.
- **By 10 min: first sale.** Someone paints the sign, and a driver stops for firewood or berries.
- **20 to 60 min: one fire, four uses.** It feeds the crew, sells hot drinks, dries wood and bakes the first clay.
- **1 to 3 hours: survey the land.** Everyone tastes soil, tests clay and finds wild plants, filling one shared notebook. Every map differs, so this is real four-person work. Radishes ripen overnight so the Grower isn't waiting.
- **3 to 6 hours: the market stall.** Planks, produce, hot food and a seller: all four trades needed at once.

## Risks

- **It becomes spreadsheets.** Show words and tasting first; numbers are earned by the specialist.
- **One best answer.** Rolled land, conflicting cravings, weather and seasons must keep moving it.
- **Maker and Host are thinner than Grower and Cook.** The Host leans on the people pillar; the Maker needs good truck repair.

## Proposed items I would change

1. **"Better tomatoes make better dishes."** Make it *different* tomatoes make different dishes. A quality ladder gives friends nothing to discuss.
2. **"Anyone can pitch in, just less well."** Don't penalise output. Helpers copy, specialists adapt.

## Cheapest test

Two beds, two woods, one pot, two customer types, four people, 30 minutes. If nobody says "wait, what did you do to these tomatoes?", this path is wrong.
