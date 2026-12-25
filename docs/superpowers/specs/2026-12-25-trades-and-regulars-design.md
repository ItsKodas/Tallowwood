# Trades, regulars and big nights

**Status: NOT APPROVED.** Written 25 December 2026 from a talk with the owner. Nothing here gets built until the owner
approves it in their own words. *(owner)* marks what the owner said or chose. *(my call)* marks what I filled in, for the
owner to change.

## Why

The first plan's big promise was "the truckers know which one of you made the pie". Staff and machines can do more and more,
and the game still can't say who made anything. The owner, asked about friends' trades, regulars and big nights: "that was a
pretty solid feature I wanted to add".

How the three parts feed each other:

1. You make something with care. Your **trade level** sets the best it can be.
2. Someone eats it and likes it. You learn from that, and they might become a **regular** who knows your name.
3. A regular who knows you all asks for a **big night**, which takes everyone's trades at once.

## What the owner decided

- Regulars and trade levels both go in. *(owner)*
- Your level limits how good your best can be. How careful you are, mini-games included, decides how close you get. *(owner)*
- You gain experience from customers liking what you made. *(owner)*
- Each trade has its own skill tree on the phone, like Research. The owner's example, for baking: a perk that tells you when
  food's ready, then a later one that shows exactly how long is left. *(owner)*
- "I definitely dont want to completely restrict a player to one trade, but also dont want it to be easy to do all trades."
  *(owner)*
- Staff have experience in particular areas too, and improve when they work in them. *(owner)*

This changes one line of the game plan's Part 2: "different, not better", with no quality ratings. The owner's newer call
wins. I haven't edited the game plan.

## Goals, and what would make it a failure

**Goals**
- In one evening, a friend hears a driver say their name about something they made.
- What a friend makes is worth having beside what staff make, without the shop needing that friend.
- Any food or making chain can carry a trade. No path is the right one.
- It works solo, with four to six, and up to ten, with a different line-up each night.

**It has failed if**
- Something can't be made or sold because a certain friend isn't on.
- The friend who plays most ends up the best at everything.
- Levels turn into a second income that beats everything else.
- A friend feels told off for a plain sandwich.
- People cook for experience, not for customers.

**Not in this design:** losing levels, food poisoning or bad reviews, ranking friends against each other, daily tasks, player
wages, and levels that raise prices.

## What's there now (checked in the code)

- Food knows it was made here (`Ages.HOME`, worth a $1 tip) but not by whom. Smoko names people for what they made.
- Drivers who come to eat are new faces every time (`Traffic.add_hungry`). A traveller you've talked with can come back once.
- The prep table rates each cut, only in copies run from the project folder, and saves nothing (`CookTrial`).
- The fryer already judges a batch from 0 to 1 (`Frying.how_well`) and nothing uses it yet.
- The oven tells everyone about how many minutes are left when they hover over it, and tells the whole stop before food burns.
- Staff do each job at one fixed speed. There are no big nights.

## Part 1: Trades

### Who made it

Food gets two new marks: **who made it** and **how well it came out**. The maker is whoever did the skilled part:

| Food | Maker | How care is judged |
|---|---|---|
| Prep table dishes | Whoever packed the lot | The average of their cuts |
| Fried food | Whoever lifted the basket | `Frying.how_well`, as now |
| Bread | Whoever put the tray in | How soon it came out once done |
| Pastries | Whoever shaped them, even if a friend bakes them | How soon the tray came out once done |

Anyone can take a tray out for a friend. It still counts as the maker's, so helping never steals credit. *(my call)*

Bought food and food from before this has no maker. Nobody is named for it and it sells as it does now.

### Plain, Good or Ripper

There is no "bad". Burnt and rotten food stay as they are. Care runs from 0 to 1, and the level sets what it takes: *(my call
on every number)*

| Level | Good needs care of | Ripper needs care of |
|---|---|---|
| 1 to 2 | 0.85 | not yet |
| 3 to 5 | 0.6 | not yet |
| 6 to 7 | 0.5 | 0.9 |
| 8 to 9 | 0.4 | 0.75 |
| 10 | 0.3 | 0.6 |

So a beginner who takes real care makes Good food on their first night, and a master who rushes still makes Plain.

**Money.** The buyer tips on the finished thing: 10% of its price for Good and 25% for Ripper, to the nearest dollar. That's
$1 and $2 on a meal, and $3 and $7 on a $28 pasty. It's paid once. Good flour doesn't make dearer bread, or four 25% steps
would come to nearly two and a half times the price. The $1 home-baked tip stays.

A stop with four friends on gets about 55 hungry drivers a day. If every one of them were fed, that's about $440 of meals,
and all Ripper would add about $110.

**What quality is really for** is regulars: better food makes a driver more likely to come back (Part 2).

### Experience

You learn from a **customer**, not from an item. Each customer who buys something you made gives you 2 for Plain, 3 for Good
and 4 for Ripper. *(my call)*

- It's the same for a $3 loaf and a $45 pie, so no food is the fast way up.
- One customer counts once for each maker in what they bought, however many they take.
- Food that never sells teaches nothing.
- It counts while you're away. Your pies sell on Tuesday and it's waiting for you on Thursday.
- When a **friend** uses something you made in their own lot (your loaves in their sandwiches), that lot counts as one
  customer for you. Using your own doesn't.

### Levels

Ten levels in each trade. Going from level *n* to the next takes *n* × 100. Level 5 takes 1,000 in all, and level 10 takes
4,500.

**More than one trade.** Nothing's locked. Levels 1 to 5 cost the same in every trade, so anyone can be handy at everything.
Past level 5 it depends on how many trades you've already taken past 5:

| | Levels 6 to 10 cost | To level 10 in all |
|---|---|---|
| Your first | the normal amount | 4,500 |
| Your second | half as much again | 6,250 |
| Your third | double | 8,000 |
| Your fourth | two and a half times | 9,750 |
| Your fifth | triple | 11,500 |

At level 5 the phone asks "Take this further?" and says what it will cost, so nobody uses up their first by accident.
Experience keeps adding up until you answer. You never lose a level.

**How long that takes.** A day is 24 real minutes. This assumes 7 in 10 hungry drivers get fed with player-made food, mostly
Good:

| | Level 2 | Level 5 | Level 10 | A second trade to 10 | Five trades to 10 |
|---|---|---|---|---|---|
| Solo | 45 min | 8 h | 34 h | 47 h more | 300 h |
| Four on, two making food | 40 min | 7 h | 31 h | 43 h more | 275 h |
| Four on, one making food | 20 min | 3 h | 15 h | 21 h more | 137 h |

These are sums, not play. The first thing to do when building is to measure customers a day for each trade, then set the 100.

**Catching up.** While a friend who's at least two levels above you in a trade is on, you learn it half as fast again. It's
called "Learning from Jo", and it makes a master good to have around instead of someone to chase. With it, a friend who plays
a quarter as much is about level 6 when the keen one reaches 10. Without it they'd be level 5.

### Skill trees

A new **Trades** app on the phone, drawn like Research. Each trade has nine perks in three branches of three. You get one
perk a level from level 2, so level 10 has them all and no choice can be a wrong one. *(my call)*

Perks help you **notice more, do more at once, or put your name to something**. None pays money or makes food better, because
the level already does that.

**Baker**

| Nose | Hands | Name |
|---|---|---|
| **Nose for it:** a nudge when your tray's ready, wherever you are at the stop *(owner)* | **Same again:** shape the tray you just made with one click | **Remembered:** see what each regular's had from you |
| **Baker's clock:** see exactly how long your tray has left *(owner)* | **Low flame:** your trays take twice as long to burn | **Put one by:** keep one aside for a regular |
| **Whole kitchen:** the same for friends' trays, so you can call it out | **Double batch:** shape two trays at once | **Your signature:** one bake carries your name on the menu |

**Cook**

| Ear | Hands | Name |
|---|---|---|
| **Good ear:** a nudge when your basket needs shaking or lifting | **Same again:** the next lot sets itself out | The same three as the Baker |
| **Cook's clock:** see exactly how long your basket has left | **Slow oil:** your baskets take twice as long to burn | |
| **Whole kitchen:** the same for friends' baskets | **Big board:** chop two lots at once | |

**What has to change for the owner's example to mean anything.** The oven gives everyone the time left and warns the whole
stop. Those become the perks. Everyone keeps the smoke, a clear "It smells done" within about 12 squares of the oven, and
plain words on hovering ("Still baking", "Done", "About to burn"). The fryer already works by watching and listening. I told
the owner this in chat and they haven't said yes or no to it, so **it's an open question**.

### The other trades

Cook and Baker come first because food already has customers. The rest each get their own short design. The rule that carries
over: **you learn when someone uses or enjoys what you did, never from doing it over and over.**

| Trade | Who's pleased | Care |
|---|---|---|
| Grower | Whoever buys the crop, or a friend who cooks with it | Watered each day and picked on time |
| Sheddie | Whoever buys or uses what you made | To be designed |
| Yard Boss | Drivers who get in, park and get out easily | To be designed |
| Miner | Whoever uses the metal | To be designed |

Later chapters' trades fit the same shape. A trade shows in the app only once its work is open at your stop, so nothing
locked in Research is ever named.

### Staff learn too

*(owner: staff have experience in areas and improve; the numbers are my call)*

Each person on staff has a skill in each area: **Counter, Kitchen, Stock and Garden**. They learn in the area they're working
in, one step for each piece of work that counts: a customer served, a lot made, a load carried in, a bed picked. Someone on
"Whatever's needed" learns whatever they end up doing, more slowly in each. Five steps: New, Learning, Handy, Good, Old hand.

| Area | New | Old hand |
|---|---|---|
| Counter | 2.5 seconds to serve | 1.5 seconds |
| Kitchen | 45 seconds a lot, always Plain | 36 seconds a lot, and Good |
| Stock and Garden | Walks at 2.1 | Walks at 2.5 |

- An Old hand takes about ten full working days, which is about four real hours.
- **Staff never make Ripper**, and they don't have trees. Good is the most they reach. A practised player makes a lot in about
  30 seconds, so a person is still quicker and can go further.
- An Old hand in any area asks $8 an hour, not $6. An Old hand in the kitchen makes about 13 lots in 8 hours, where someone
  new makes about 10 or 11.
- If they leave, their skill goes with them. The Staff tab shows skills, and says so before you let someone go.
- The limit of 1, 2, 3 and 4 staff in the first four chapters doesn't change.
- Drivers may thank staff by name, but only a player's food makes a regular.

## Part 2: Regulars

### Faces who come back

After a hungry driver eats something a player made, they may be remembered: 5% for Plain, 20% for Good, 40% for Ripper. The
stop remembers up to eight at once. They come back hungry one to three game days later, in the same car, wanting the same
thing.

They come **in place of** a new driver, not on top. So regulars change who comes, not how much the stop earns.

What they do, visit by visit:

1. First time back: "Is that one of Jo's?"
2. Third time: they know Jo's name and greet them.
3. Fifth time: they have a usual, and say "The usual, thanks."

They know each player separately. A driver can be Jo's regular and barely know Sam.

If what they came for isn't on, they pick something else and stay cheerful. If a face hasn't been back in 20 game days, their
place goes to someone new.

### Written regulars

Four people with a name, a truck and a story over about six visits, brought in one at a time. **Nadine** is first: an
interstate driver who goes out of her way for a good feed. Each is a normal hungry driver with their own lines. About eight
lighter ones follow, with a habit each and no story.

- Their story moves on with whoever is on, so nobody has to be there for it.
- Anything about a player ("Tell Jo I drove an extra hour") goes to that player.
- They never name anything locked in Research, and never say anything unkind about a player.
- No sacred names, stories, artefacts or art of the Jinibara and Kabi Kabi peoples.

### Hearing about it later

When you join, you get one short card: how many people had something of yours while you were away, and up to three things said
about you. Nothing shows if there's nothing to say. It never compares you with a friend.

## Part 3: Big nights

A regular who's been five times asks a favour: "I've got a few mates coming through. Reckon you'd feed us?"

- **You choose.** Saying no costs nothing and they'll ask again another time. A yes waits as long as you like. There's no date.
- **Any player can start it** from the phone on a day everyone's happy with. Everyone on gets a message, and it starts at 5 pm
  that day.
- **It fits who's on when it starts:** 10 guests, and 5 more for each player after the first, up to 48.

| Players on | Guests | Normal hungry drivers, 5 to 8 pm | Times as busy |
|---|---|---|---|
| 1 | 10 | 7 | 1.5 |
| 4 | 25 | 15 | 1.7 |
| 6 | 35 | 20 | 1.7 |
| 10 | 48 | 31 | 1.5 |

- **They order from what you sell.** A bakery gets a bakery order, a farm stall gets hampers. The sheet is on the phone from
  the moment you say yes, so you can make some ahead. An absent friend can leave food for it, and gets thanked by name.
- **Everyone has a part.** The sheet lists parts: make, serve, park, and set the tables. You can put your name beside one, and
  nothing stops you doing another. Staff help as usual.
- **They pay normal prices.** What you get is the night itself: a photo of whoever was on for the wall, a story in Smoko, and a
  keepsake from the regular. If some guests miss out they still have a good time, and you can have another go.
- Normal hungry drivers don't come during it, so the car park and counters only have the guests to handle. Guests arrive in
  minibuses and share bays.

Big nights stay in chapter 3, where the public research page already has them.

## Who's on tonight

| Situation | What happens |
|---|---|
| The Baker isn't on | Anyone can bake. It comes out at their own level. Jo's bakes from last night still sell under Jo's name, and regulars ask after Jo |
| Someone joins midway | They can do every job. Levels 1 to 5 are quick, and quicker beside a friend who's further on |
| Two want the same trade | Both can have it. Customers are split between them, so each learns more slowly, but they can tend each other's trays |
| One friend plays far more | They're further on in one or two trades. A third costs double. Their level helps others learn |
| Solo | Everything works. You're one maker with about 18 customers a day, and big nights are 10 guests |
| Ten on | Customers grow with players as they do now. Guests stop at 48 |

## Old saves

- Every player starts at level 1 in every trade. Food already on the shelves has no maker.
- Staff already hired start at Learning in the job they're doing.
- A save opened with nothing for trades, faces or staff skill gets empty ones.
- The two talks travellers have now keep working as they are.

## How it fits the code

For the builder. Checked by reading, not by running.

- **Marks on food:** two more keys in `Bag.STAMP`, `by` and `how`. Lots join when their ages are close (`with_lots`), so they
  must also match on these two. When a stack passes `MOST_LOTS` (8) and two lots must join, they keep the lower `how`, and
  lose `by` if it differs. `Ages.older` and `Ages.moved` build new stamps and need the same care.
- **Plates in hands** are lists by dish (`plates`, `old_plates`, `home_plates`, `warm`), and staff carry `is_home`. Both need
  the two marks as well.
- **Every way food is sold:** `Service.bring`, `Kitchen.hand_over`, `Homestead.sell_goods`, `Homestead.box_sale`, and the
  self-serve sale just above `sell_goods`. Work out makers in one shared place.
- **Prep care:** the cuts are rated on the player's own PC, so `prep_done` has to send the average. The host limits it to 0
  to 1. Friends are trusted not to cheat.
- **Levels:** `state.trades`, by player id (`Unlocks.player_of`), so a rename doesn't touch it. The mark on food uses the same
  id. Finding the name of someone who's offline needs a lookup.
- **Faces:** a new `state.faces`, not `state.regulars`, which forgets people after the second talk. Add it to
  `Known.forget_strangers`, or their looks are dropped.
- **Staff skill:** on their entry in `state.staff`, sent once a day as `days` is.
- **CookTrial** goes when real levels arrive. Its rating of cuts stays.

## Building it in steps

Each step is its own change, reviewed and played before the next.

1. **They know who made it.** Makers on food, drivers who say the name, up to eight faces who come back, and the card when you
   join. No levels yet, so every face has the same 20% chance. **This is the smallest piece friends would notice in one
   evening:** you make lunch, and an hour later someone's back asking for yours by name.
2. **Cook and Baker levels.** Plain, Good and Ripper, experience, tips, and both trees.
3. **Staff learn.**
4. **Nadine,** then the other written regulars.
5. **Grower, Sheddie, Yard Boss and Miner,** one design each.
6. **Big nights.**

**Leave out for now:** player-made recipes, the owner's later trades, regulars you can visit, gifts, and anything that shows
one friend's levels beside another's.

## Suggested changes to the public research page

Not made. `website/lib/research.ts` is the owner's to change.

- Baking is in chapter 1, but the Baker is listed as a chapter 3 trade. Move the Baker to chapter 1, beside the Cook.
- Chapter 3's Regulars branch has The Usual and First names. In this design those come free from chapter 1. Chapter 3 could
  keep Stories, Bake-offs and Big Nights, and gain two that build on them.
- Chapter 3's Signatures ("Dishes with your name on") is also a perk here. Keep one of them.

## Games it's close to

- **Eco:** you specialise, and each extra specialty costs more. There, others need you before they can go on. Here nobody ever
  does. Your trade changes how good it is, not whether it exists.
- **Stardew Valley:** quality levels on goods, skills with perks, townsfolk who warm to you. There, better quality mostly means
  a higher price. Here it mostly means someone comes back and asks for you.
- **Overcooked and PlateUp!:** busy co-op kitchens. Our big nights are chosen, can be prepared for, and can't be failed.
- **Travellers Rest:** running an inn with regular guests and better food over time.

What's ours: the customer knows which friend made it, and tells the others when that friend isn't there.

## Approaches we considered

1. **Regulars and levels together** *(what the owner asked for)*. Regulars give levels a reason, and levels give regulars
   something to notice. More to build, so it's cut into steps.
2. Regulars first, with levels much later. Smallest, but the owner wants both.
3. Levels first. Clear progress, but whoever plays most pulls ahead, and nobody in the world notices.
4. Big nights first. Best with four or more on, weakest solo.

**For more than one trade:** a hard limit of one main trade (the owner said no), no limit at all (too easy to do everything),
or a rising cost (chosen).

## Left to the builder

Exact words and lines, how the marks look on a food's card, layout of the Trades app within the Research app's style, how a
nudge looks and sounds, and pacing of what drivers say, as long as nobody hears their name so often it's noise.

## Open for the owner

1. Should the oven's time left and its warning across the stop become perks, as described above?
2. Is Good the right limit for staff?
3. Should experienced staff ask for more pay?
