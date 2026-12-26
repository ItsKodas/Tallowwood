# The money graph

*26 December 2026. Approved by the owner the same day, with profit drawn as a joined line.*

**What the owner asked for:** a graph on the business page (Y) of the past several days, with profits, spending and so on. Click a day's bar and see that day's sales under it: how much of each thing sold, and the profit each made, with anything that had to be bought in taken off.

## What's there now

- Y's Today tab has four lines: money, taken today, yesterday's profit, and what staff cost today.
- The host counts a day in `Homestead.today`: how many of each thing sold and what was paid, plus orders, town, tank, ambulance and wages. In the morning it becomes `state.report`, for the morning card, and yesterday's is thrown away. Friends never get `today`.
- **Nothing remembers what stock cost.** That's the missing half. The kitchen, fryer, mill and oven already tell `StaffWorth.turned()` what went in and what came out, and every sale is one `sale` change that goes to everyone, so there are places to hook it on.

## The page

The Today tab becomes **Money**. The four lines go. The graph and the day under it say all of it, with the wages so far and what they'll be by tonight at the top, where they're seen without scrolling.

- **The graph** stays put at the top. Each day is one bar: what came in goes up in green, what went out goes down in red, and a cream line joins each day's profit across the bars, so you can see how the place is going. (The joined line was the owner's change, 26 December 2026.) Up and down say it as well as the colours do. The last stretch, to today, is dotted.
- **A day so big it would flatten the rest** (a $1,460 pile of glass) is cut off with a torn end and has its real figure written on it. If its profit is off the graph too, the line goes to the edge and ends in an arrow there, then comes back for the next day.
- **Click a day** anywhere in its column. It opens on today. Which day you're looking at is only yours, not your friends'.
- **Under it:** the day, what came in and went out, and its profit. Then one line that explains it without scrolling: "Profit on sales: $448. Everything else: -$205."
- **Then the list, which scrolls:** a line for each thing sold (how many, what was taken, what it cost, and its profit, best first), and after those, everything else that moved the money that day.
- **It always adds up.** Every line's profit, plus everything else, comes to the day's profit exactly. That's the same number as the morning card, and today's is the same as the one beside the money at the top of the screen.

## The four calls

**1. What a sold thing cost.** Its share of what was really paid, delivery included, averaged.

- For each kind of thing the game keeps how many bought ones are about, and what they cost altogether. 32 wings for $208 and a $10 delivery are $6.81 each.
- Making something moves the cost along: wings into boxes of wings, bought bread into sandwiches. A batch's cost is split evenly over what came out of it.
- What you grew, gathered or dug cost nothing. When grown and bought ones are mixed, each sale is charged the average. With 10 grown lettuces and 10 bought at $20, each one costs $10.
- It doesn't matter what day it was bought. The cost waits with the goods and comes off on the day they sell.
- It never charges one thing more than a bought one cost.
- A delivery fee is shared by price, so a pat of butter doesn't carry as much of it as a pack of wings.
- Bought wood or stone that's sold again, or crafted into something that's sold, has its cost taken off as well.

**2. Spending that belongs to no single sale** gets its own line on the day it's paid: wages, seeds, building and supplies, water, cab fares, the ambulance. It's never spread over the sales. Seeds are cheap beside what they grow, and a crop comes up days later, so a line of its own is plainer.

- **Food is stock.** Anything else bought in is "Building and supplies", flowers and wood included, even if some of it gets sold later.
- **One line joins the two halves.** Wings bought on Monday and sold on Tuesday are Monday's spending but Tuesday's cost. So a day says "Stock not used yet, -$56" with "Bought $218, used $162" beside it. When more was used than bought, it's "Stock already paid for, $75". It's in plain cream, not green or red, as it's neither earned nor lost. Without it the numbers wouldn't add up, or the profit here would disagree with the morning card.
- **Money back** from an order called off on a later day says "Money back from orders", as the morning card does, and counts as money that came in. Called off the same day, it just goes away. Orders have to start remembering the day they were placed for that.

**3. Waste** is food that rots, burns or goes in the bin, on the day it happens, at what it cost: "Food gone to waste, -$27". Food you grew yourselves cost nothing, so wasting it isn't in the money, though the morning card still counts it. Good food can be taken back out of a bin until the day ends, so what's in one only counts as wasted when the bins are emptied that night.

**4. How many days:** 14, shown and kept, with no scrolling sideways. That's about four hours of play, or a couple of evenings. Today is the last bar, labelled Now, in a chequered pattern because it isn't finished. It moves as things sell, with wages counted for the hours worked so far. Those are an estimate, as they are at the top of the screen now, and the day closes with what was really paid.

## Ways of doing it

| | What it's like | |
|---|---|---|
| **A. Money as it moves, with one line to join it up** | The day's profit is the cash it made. Each sale has its true cost | **Picked.** One profit number everywhere |
| B. Count stock only when it sells | Tidier for a bookkeeper, with no joining line | Buying $200 of wings wouldn't show as spending, and the profit would disagree with the morning card and the top of the screen |
| C. Use list prices for ingredients | Much less to build | Charges for lettuces you grew, and leaves out delivery |

## How it's built

- **`rules/books.gd`** (`Books`): `state.books` is `{today, days}`, with the last 13 finished days, so the graph is 14 with today's. A day is what sold (`{item: [many, taken, cost]}`), what came in and went out by kind, and waste. Costs are kept in whole cents and rounded only to show.
- **`sim/stock_costs.gd`** (`StockCosts`), the host's: `state.stock_costs`, `{item: {many, cents}}`, where `many` is how many of them carry a cost. It hears of goods bought (as a pallet lands), things made or crafted, sales, waste and the end of the day. It's called beside `StaffWorth`, which it doesn't change.
  - A share is worked out as if the goods were still there. Sales take them first, so they're counted back in. The count takes in plates in hands, what staff carry, fryers, ovens, benches and bins.
  - A burnt oven tray comes off the baked thing, and a burnt basket off what went in raw, since that's where each cost sits by then.
  - At night nothing carries a cost for more of an item than there still is. For food, what's gone is waste. For wood, stone and the rest it just goes, as building was already paid for on its day.
- **Over the network:** the `sale` change gets a `cost`, a `money` change says what it was `for`, and donations and waste get a small change of their own, as they happen. Emptying a money box, the nightly sweep, taking a box down and the console's money say nothing, so nothing's counted twice. Every PC adds them up in `Homestead.apply()`, and `morning` closes the day. A friend joining midway gets the lot with the land, so there's nothing extra to send.
- **Rounding:** money is whole dollars, and costs round so that the lines still add up to the day.
- **Limits:** a day keeps its 60 best sellers and puts the rest together as "Other things", so a stop with hundreds of pastry fillings can't swell the save.
- **Old saves** open as they are. The graph starts from the day it's opened, with that day's sales and spending so far, its orders and town shopping as one line each because that's all the old save knows. Stock already on the shelves counts as free, because nobody wrote down what it cost. The format number stays at 9. Each new field has a `drop_bad`, like the rest.
- **`view/panels/business/money_tab.gd`** and **`money_graph.gd`** replace `today_tab.gd`, and the Y key's tip stops saying "today's takings".

## Not in this

Changing the morning card, prices, or what staff are said to earn. Budgets, targets, or who sold what. Pages of older days.

## What the review found

One fresh reviewer checked the first draft against the code on 26 December 2026. It agreed with the direction. Everything it called a must-fix or should-fix is in the design above: donations and money boxes, late refunds, building materials counted twice, how much stock was bought, working costs out before goods leave, crafting, burnt trays, wages at bedtime, old saves, shared delivery fees, the torn bar, and a loss that wasn't explained until you scrolled.

It then checked the fixes and found four smaller things, which are in the design too: orders called off the same day, which goods count as stock, food taken back out of a bin, and "Sales made" reading as takings.

Left as it is: if there isn't enough money for everyone's wages, today's profit jumps up at bedtime, because someone leaves unpaid. The profit at the top of the screen does that already.

### Once it was built

Two fresh reviewers checked the build the same day, one on the sums, co-op and saves, and one on the page itself. Neither found a wrong sum. What they did find, and what changed:

- The page grew and shrank with its list, so the graph moved as you picked days and the next click missed. It's one height now.
- Two big days weren't both torn off, and a merely good day was. A day is torn if it's over four times the middle day's, with a gap below it, and no more than a third of them are.
- Small windows ran the numbers together, and side by side figures on torn bars overlapped.
- Tonight's wages were off the bottom of the list. They're at the top too.
- Every sale made a long list again from nothing. Rows are kept now.
- An old order for something its shop has stopped selling lost its cost, and a sold thing that's no longer in the game dropped off the page.
- Hovering a day says its profit, and hovering a name that's been cut short says all of it.

A third reviewer checked those fixes and the merge with Cook levels. It found that one fix could lose the "Other things" already there on a very busy day, that the graph still slid sideways in a tiny window, that an old order made up only of things no longer sold had no cost, and that Now could lose its label. All are fixed.

The first checks were throwaway scripts. The owner then asked for tests, so `test_books.gd` checks that a day comes to the same on the page, the morning card, the top of the screen and a friend's PC, and `test_stock_costs.gd` follows what goods cost from the truck to the sale or the bin.
