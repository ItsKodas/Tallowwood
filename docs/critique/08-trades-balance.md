# Critique 8: Do the eleven trades balance?

**Verdict:** the food rules hold together and no rescue item wins. But four dishes solve the menu, unattended money beats most trades, and nothing has a price to spend it on.

*Computed by script unless marked **assumed** or **suspected**. My solver reproduces the Cook's "Free choice" and "Never smoke" rows exactly. I couldn't rerun the Cow Cocky's patch table: its crowds aren't in the file.*

## 1. One economy

Dollars a week after ingredients, **assuming** seven nights and everything sells.

| Source | Pub, five players | Early, three | Basis |
|---|---|---|---|
| Kitchen | 1,008 (1,344 perfect) | 308–420 | 16 diners, 75% hits (**assumed**); early: 8 diners, one dish |
| **Pokies** | **420**, no labour | – | Stated |
| Pies, one tray daily | 392 | – | Stated |
| **Hotbox full of baking** | **1,344** | – | $7 each (**assumed** for all), flour for 24 trays |
| Shelves | 168 plain, 288 best | – | Stated |
| Printed shirts | 280 | – | Stated; uses 80 of 168 weekly sales |
| Dairy | 136 | – | Stated |
| Stall, tomatoes | 168 (12 beds) | 56 (4 beds) | $16 a bed, 8 days |
| **Stall, radish** | **1,344** | **448** | Overnight crop |
| Deals | "Barely profit" | same | Stated |
| Repairs | **No dollar value** | same | Pays "1, 3, 4" |
| Rooms, bar | **No price** | – | "Under a fifth of takings" |
| MC | 0 directly | – | By design |
| Wages, power, buildings | **No cost given** | same | – |

- **Dominant:** radish, a hotbox full of baking, pokies.
- **Weak in cash:** dairy, deals, MC. Fine if they change other trades' work.
- **Unattended beats people:** pokies out-earn pies, shelves, shirts, dairy and tomatoes.

## 2. Problems, worst first

### 1. Pokies win almost every night
The MC's "$24 lost" needs two perfect $12 plates. Most of the Cook's listed dishes use three parts and clear $10, so two dinners only equal one machine's $20. At 75% hits they clear $18. Three machines cost at most $84 a week and gain up to $420 when the kitchen is busy or short-staffed. Swapping them for a stage therefore earns at most $84.

**Fix:** $10 a machine, same dinners lost. That's good for a thin crew and bad when plates are spare.

### 2. The hotbox and stall have no demand limit
- **Hotbox:** only a third slot *of one food* sells for less. Four kinds at two slots each use exactly the Baker's four trays and earn $224 overnight. The kitchen's perfect night is $192.
- **Stall:** a bed earns $16 a day on radish, $2 on tomatoes.

**Fix:** cap hotbox sales at about 12 a night, using the crowd guess's breakfast line. The stall buys 16 portions a day, at most eight of one crop.

### 3. Four dishes solve the board
There are four wants and the pub allows five dishes. One plate per want earns $188–192 from every crowd, so knowing the crowd is worth $15 a night with two dishes, $4 with three and **nothing with four**.

One routine does it: hill sauce beside smoked beef, boiled beef or cheese, plus creek tomato with pickle. Repeats cost $32 from the third night, but swapping every two nights avoids that.

**Fix:** cap the *whole* board, pies and salads included, at two dishes in the café and three in the pub, and pay $4 for a miss. The guess is then worth $23 and $6. Three is still soft, so test two.

### 4. Nothing to spend money on
No file prices a building, bed, station or wage. A cautious total is about $2,500 a week. Nobody gets stuck poor: crops regrow and nothing charges rent. Everyone ends up rich, and deals and Punts stop mattering.

**Fix:** price projects in weeks of takings (café one, pub three). Charge each *open* shop about a quarter of its takings, so a bad week corrects itself.

### 5. A third part rarely pays
Hits pay $16 with two parts or three.
- Parmy hits Mild **without the chicken**.
- Tin loaf can be dropped from all four listed dishes that pair it with two other parts. It only helps as the hot part.
- Prawns ($3 a portion) never turn a miss into a Light hit, so the Prawn Dash loses money.

**Fix:** *rushing* drivers only accept food with bread or a crust. *Hungry* ones pay $4 extra for three parts including meat or seafood.

### 6. Pies replace the Cook at dusk
Two pies, salad, and smoked toast with jam score the full $188–192 with nobody cooking. The Cook's "No cooking" row ($60–108) misses this. Pies also clear $12 plated against $7 in the hotbox, so the hotbox gets leftovers.

**Fix:** pies pay $11 everywhere. Two pies and salad then make $98–142: cover, not a replacement.

### 7. Trucks don't fit the lanes
Nose to tail needs 12 squares; lanes are nine. Four lanes hold four semis, so a night with eight truckies can't park.

**Fix:** lanes of 12 squares.

### 8. Repairs reward the wrong choice
Quick and proper fixes pay the same per minute and per visit, but quick needs no part and frees the bay. Curing the cause ends the income for one unpriced good turn.

**Fix:** set a dollar value. A second quick fix on one fault pays nothing; a cure pays extra.

### 9. Printer and Shopkeeper share one cap
Per everyday sale, shirts clear $3.50, a right Punt $2.50, plain goods $1. Extra blanks could fill the cap for $588, leaving the Shopkeeper nothing to sell.

**Fix:** blanks come only in the weekly basics crate.

## 3. Food rechecked

- **Rescue items:** with a full pantry, removing vinegar, pickle, sour cream and sour bread together changes nothing.
- **Picking day:** the Grower's table is right, if the cheese pie is boiled to 2 kg. But in 160 random pantries, sharp and middle day scored differently twice, and late never beat middle. Staff's default is already the best answer. **Fix:** the Cook's chalked dish names a day, and a match pays $2 extra.
- **Pies:** correct. **Pumpkin scones are wrong:** butter (Rich 6) and jam (Sharp 2.5) make them heavy. Cream works.
- **Cow Cocky:** tastes are correct. Bush cheese is heavy without something sharp.
- **Old ginger:** it never satisfies Smoky, because its Bitter isn't from smoke. It sweetens smoke exactly as young ginger does but puts off Mild and Light, so it's strictly worse. Counting it as smoky would make smoke unnecessary. **Fix:** pay $12, like burnt sugar; the Cook's totals don't change.
- **Two-Ender:** now 4.5/2.5/4/4/2: Smoky only, $8 to Hearty. Smoked beef and jam do the same for $2 less. **Fix:** judge each end separately. In butter crust, pie-pot beef makes a Hearty end and hill sauce a Mild one.

## 4. Other choices

| Choice | Finding |
|---|---|
| Laid fires | Everyday fires already give one low and one hard spot. Only smoke adds money, $8–32 a night. Make everyday fires one heat at a time |
| Oven and dough | Thick oven plus warm wall reaches sour from anything but sleepy dough, then stays there. Sour should tire the lump after two nights |
| Patches | Healthy: daily choice beats a rota by a stated $27 a week |
| Ordering | Twelve meat plates a night (**assumed**) need about ten of 20 weekly spaces, and beat a $20 plain crate. Put everyday meat in the Cook's basics |
| Room rows | Thin walls: all 24 orders of the example guests wake a light sleeper. Thick walls: snores and utes wake nobody. Allow one thick wall per row |

## 5. Suspected

- One firebox may make three heats impossible in a real dusk, which would ease problem 3.
- Rich crews will drop the pokies without a debate.

## Protect

1. **The seven food rules:** small and checkable.
2. **Smoke that reaches every pot.**
3. **Patches with rest days:** the best-balanced choice here.
4. **24 everyday sales a day:** copy it for the hotbox and stall.
5. **Two crocks on the oven wall,** so pickle stays scarce.
6. **Closed shops cost nothing:** it prevents a death spiral.
