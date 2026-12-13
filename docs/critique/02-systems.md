# Critique 2: Does the system survive an optimizer?

**Verdict:** nearly one game, but with two rival ways for demand to arrive and four rival answers to what skill is worth. The tracing idea is excellent; its example numbers do not yet produce it.

*Notes cited as Craft, People, Highway, Evening. "Inferred" is my reading. Arithmetic recomputed by script; no outside facts used.*

## Ranked problems

### 1. The craft example's best recipe is "don't cook"

Craft's table arithmetic is right; its payoffs are not. 2 kg = 8 plates implies 0.25 kg a plate (inferred), and price only checks for strength 3.

| Action | Plates × price | Earns |
|---|---|---|
| Boil hill crate to 2 kg (the note's version) | 8 × 12 | 96 |
| Same, smoky, at night | 8 × 16 | 128 |
| **Hill unboiled (4 kg, 3/2/1), cheese at Rich 4** | 16 × 12 | **192** |
| **Creek to 3 kg on mixed wood, Bitter 2, at night** | 12 × 16 | **192** |
| Staff's "failure": 6 kg thin creek sauce | 24 × 4 | **96** |

With enough customers, failing earns the same as succeeding. With few customers, boiling past strength 3 still earns nothing.

- **Boiling erases the land.** On dry wood both beds give identical 6/4/2 sauce. Mixed wood (80 s green, 80 s dry) makes creek match smoky hill too. Hill only saves time.
- **Water is money.** Raw produce sells by weight: the wet bed earns 48 against 24. Overwater everything.

**Fix:**
- A crate makes a fixed 8 portions. The staff failure then earns 32 against 96.
- Boiling loses 1 Sharp point per kg driven off. Hill sauce becomes 6/3/2, creek 6/1/2. Cheese at Rich 5 needs Sharp 2.5, so hill balances and creek is heavy. Land matters again.
- Some customers crave strength 5+, others light food.
- The market pays half below strength 3.

Run a brute-force search on each ruleset before building it. Reject any where one action wins for everyone.

### 2. Cards delete the specialist

In Craft, a friend following your card gets your result, and at about 20 hours cards can say "boil *until* 2 kg." That one condition fixes the note's only example of staff failing. With a full card library, crafts are interchangeable, against the [Decided] promise that each player's craft holds the place up.

The notes also disagree: Craft gives helpers no output penalty; Evening gives them lower quality; Highway lets staff match you on routine; People gives staff gifts no player can match.

**Fix, one rule:** *anyone can repeat; only the specialist can respond.* Cards hold quantities and one weight or time condition, never taste. Crates must vary enough to need reading most days; Highway's routine being "right about four days in five" is too solved. Keep Evening's one-signature-craft cap. Cut the staff gift "knows every driver's name": it automates The Usual.

### 3. Two demand engines

Highway's tide comes regardless, and dusk always runs short of spaces. Evening's convoys are opt-in, sized to aprons and refused without penalty.

Worse, an absent player means staff cover, demand trimmed *and* cards reproducing their dish. "An absence is felt" [Decided] becomes false.

**Fix:** the road supplies a gentle base that staff can handle. The crew chooses the peak by opening spaces and booking convoys. Declining is free; accepting is a promise. Scale *volume* to crew size, never *variety*: a missing cook costs you tonight's special.

### 4. Eight minutes' warning excludes two of four professions

Noon to 18:00 is correctly 8 real minutes. But Craft's Grower works in days and its Maker in projects, and Highway's dough is for tomorrow. In 8 minutes they become porters.

**Fix:** two horizons. The Last Table shows tomorrow's likely crowd and the coming Big Night; the radio brings a *twist* ("nine, not seven"). Slow crafts prepare, fast crafts adapt.

### 5. The clocks do not fit

| Conflict | Case |
|---|---|
| Day | Highway: about 20 minutes from 5:00. Evening: 24 from 6:00 |
| Calm | Highway's only lull, 14–17, lasts 4 real minutes at Evening's speed; Evening's calm prep overlaps Highway's lunch crowd |
| Week | Evening: six days. Highway: needs Friday, Saturday and Sunday |
| Night | Evening stops at midnight. People has 2am talks and jam until dawn; Highway bakes until 2am |
| Waiting | People holds departures two game weeks; Evening's Ribbon, three |

Night matters most. If work is allowed while the clock is stopped, labour is free and Highway's pie dilemma vanishes. If not, jam night cannot happen.

**Fix:** 24 minutes, a seven-day week (about 3¼ hours), one Ribbon rule. The stopped night allows talk, planning and decorating, not production. The crew may call a **Late Night**: the clock runs to dawn and tomorrow opens late. Storms force one.

### 6. Tracing breaks at scale

Craft expects 4 to 8 live crates. Highway's late Friday sells 151 meals, about **19 crates** at 8 plates each. Its 245 sales are one every 6 seconds.

**Fix:** full tracing for **one or two signature dishes a night**; averaged house stock, run by staff, for the rest. Build one kitchen with different service rhythms, not four cooking businesses. Cut fast food first.

### 7. Money stalls early, then stops mattering

Highway's sums check out: net $39 early, $1,411 late.

- **Early stall.** If wages start near $90 (inferred), a $39-a-day stop cannot hire, so [Decided] staff cover fails in week one. **Fix:** first hires work for a bed, meals and a want, like People's hitchhiker.
- **Late hiring.** Food makes about $11 a sale after ingredients, so eight extra sales repay a worker. **Fix:** limit staff by beds and wants, not wages.

### 8. Smaller exploits

- **Sign repainting.** If free, optimizers change it every tide. Allow it only at the Last Table, with reputation lagging.
- **Jars.** Highway's preserving plus Evening's stockpiling erases freshness. Preserving should change the taste, making a different ingredient.

## Depth or just complexity?

**Keep:** dilution, contrast, smoke, shelf life, hill versus creek. Each takes a sentence and shows on a plate.

**Delay:** five woods, three clays, eight stations, and Savoury.

## One game or four?

Nearly one: *something a named friend made reaches a known person at a shared moment, and is remembered at the table.* Craft makes it, People receives it, Highway brings them, Evening gathers everyone. The business ladder drifts because it grows by adding throughput. Judge each shop by that sentence.

## Protect

1. **"Different, not better."** The best idea here.
2. **A plate that opens into who did what.**
3. **The Usual and the Empty Bay**: depth with almost no interface.
4. **Brake lights**: a lost sale you can see.
5. **The pie shortage**: the sums work, and cash cannot solve it.
6. **The storm night**: in three notes, and it uses every craft.
7. **Evening's cut-the-chain test**, run over three *consecutive* days with beds and dough carried over. Replaying one day cannot test the Grower.

## Owner's decision

Once the crew is good, should a normal night become **solved and cosy**, or should the world keep changing so mastery never finishes? This sets how powerful cards and staff can be. I would choose solved weekdays and unsolved Big Nights.
