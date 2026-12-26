# Trades, regulars and big nights

**Status: approved by the owner on 25 December 2026** ("I approve it"). Steps 0, 1a, 1b, 2a, 2b and 2c are built. It was written from a talk with the owner, read by
a builder check and three reviewers, rewritten, and checked again by two more. *(owner)* marks what the owner said or chose before
that. *(my call)* marks what I filled in. Every number not marked *(owner)* is my call, to be tuned by playing.

## Why

The first plan's big promise was "the truckers know which one of you made the pie". Staff and machines can do more and more,
and the game still can't say who made anything. The owner, asked about friends' trades, regulars and big nights: "that was a
pretty solid feature I wanted to add".

How the three parts feed each other:

1. You make something with care. Your **trade level** sets the best it can be.
2. Someone likes it. You learn from that, and they might become a **regular** who knows your name.
3. A regular who knows you asks for a **big night**, which takes everyone at once.

## What the owner decided

- Regulars and trade levels both go in. *(owner)*
- Your level limits how good your best can be. How careful you are, mini-games included, decides how close you get. *(owner)*
- You gain experience from customers liking what you made. *(owner)*
- Each trade has its own skill tree on the phone, like Research. The owner's example, for baking: a perk that tells you when
  food's ready, then a later one that shows exactly how long is left. *(owner)*
- "I definitely dont want to completely restrict a player to one trade, but also dont want it to be easy to do all trades."
  *(owner)*
- Staff have experience in particular areas too, and improve when they work in them. *(owner)*

## Goals, and what would make it a failure

**Goals**
- In one evening, a friend hears a driver say their name about something they did, whether they cook, grow, build or serve.
- What a friend makes is worth having beside what staff make, without the shop needing that friend.
- Any food or making chain can carry a trade. No path is the right one.
- It works solo, with four to six, and up to ten, with a different line-up each night.

**It has failed if**
- Something can't be made or sold because a certain friend isn't on.
- The keenest friend ends up with all the regulars, all the stories and every trade.
- Levels turn into a second income that beats everything else.
- A friend feels told off for a plain sandwich, or afraid to touch someone else's tray.
- People cook for experience, not for customers.

**Not in this design:** losing levels, food poisoning or bad reviews, ranking friends against each other, daily tasks, player
wages, and levels that raise prices.

## What's there now (checked in the code)

- Bread and pastries from our own oven carry a "made here" mark worth a $1 tip, and so do dishes made with them. Nothing
  records who made any food. Garden beds, trays, baskets and buildings do keep a name, and people resting already praise whoever
  built what they're using.
- **Two kinds of customer.** Hungry drivers order one of six dishes. Shoppers buy goods: crops, bread, pastries. More friends
  on brings more hungry drivers. It doesn't bring more shoppers, only bigger baskets.
- Hungry drivers are new faces every time. A traveller you've talked with can come back once.
- The prep table rates each cut, only in copies run from the project folder, and saves nothing (`CookTrial`).
- The fryer already judges a batch from 0 to 1 (`Frying.how_well`) and nothing uses it.
- The oven tells everyone about how many minutes are left when they hover over it, and warns the whole stop shortly before
  food burns.
- Staff do each job at one fixed speed. There are no big nights.

## Part 1: Trades

### Who did it

| What | Whose it is | How care is judged |
|---|---|---|
| Prep table dishes | Whoever packed the lot | The average of the cuts: Spot on 1, Near enough 0.6, Bit off 0 |
| Fried food | Whoever lowered the basket | See below |
| Bread and pastries | Whoever put the tray in | How soon it came out once done |
| Crops | Whoever planted them | With the Grower's design |

- **Fried:** 1.0 if it's lifted within 6 seconds of being cooked, sliding to 0.5 by the time it's overcooked, and never more
  than 0.25 after that. Chips that weren't shaken lose 0.4.
- **Baked:** 1.0 for the first 10 seconds, then falling to 0 at 30 seconds for pastries and 60 for bread.
- **Helping can't hurt.** If a friend takes your tray out or lifts your basket, it scores at least 0.7, as long as it hasn't
  overcooked, started to smell or been done for more than a minute. After that it scores what it would have for you.
- A tray left in overnight comes out Plain.
- Bought food and food from before this has no name on it and sells as it does now.

### Plain, Good or Ripper

There is no "bad". Burnt and rotten food stay as they are. Your level sets how much care each one takes:

| Level | Good needs | Ripper needs |
|---|---|---|
| 1 to 2 | 0.8 | not yet |
| 3 | 0.75 | not yet |
| 4 to 5 | 0.7 | 0.95 |
| 6 to 7 | 0.65 | 0.9 |
| 8 to 9 | 0.65 | 0.8 |
| 10 | 0.65 | 0.75 |

A beginner who takes real care makes Good food on their first night. A master who rushes still makes Plain.

**Money.** The buyer tips on the Good and Ripper things they bought, added up: 10% for Good and 25% for Ripper, to the nearest
dollar, up to $10 a customer. The rest of the basket doesn't count.
That's $1 or $2 on a meal. It's paid once, on what's sold. Good flour doesn't make dearer bread, or four 25% steps would come to
nearly two and a half times the price. The $1 home-baked tip stays.

Four friends on see about 52 hungry drivers a day. If every one were fed that's about $400 of meals, and all Ripper would add
about $105.

**What quality is really for** is regulars: better food makes someone likelier to come back, and to keep coming (Part 2).

### Experience

You learn from a **customer**, not from an item: 2 for Plain, 3 for Good and 4 for Ripper, for each customer who buys something
of yours.

- It's the same for a $3 loaf and a $45 pie, so no food is the fast way up.
- One customer counts once, however many they take. If a basket has two people's work in it, they share it.
- Food that never sells teaches nothing. That includes friends cooking for each other.
- It counts while you're away. Your pies sell on Tuesday and it's waiting for you on Thursday.
- **A bigger crew doesn't level faster.** More friends bring more hungry drivers, so what each driver teaches is divided by the
  same amount.
- **Sharing a trade is good news.** For each customer of yours that day, you also learn from one customer of each friend in the same
  trade, and it counts double if that friend is at least two levels ahead. So two Cooks each learn about as fast as one on their own would, and a
  late joiner catches up beside a master. One token tray a day teaches a token amount.
- When two friends' food is equally fresh, the one who's been served least that day goes out first.

### Levels

Ten levels in each trade. For the Cook, going from level *n* to the next takes *n* × 100: 1,000 to level 5 and 4,500 to
level 10.

**Each trade has its own number, set by measuring.** A Baker might see 5 to 36 buyers a day depending on what else is for sale
and what's on the road sign, where a solo Cook feeds about 15. One number for both would leave the Baker years behind. The aim is
the same number of evenings in every trade.

**More than one trade.** Nothing's locked. Levels 1 to 5 cost the same in every trade, so anyone can be handy at everything. Past
level 5:

| | Levels 6 to 10 cost | To level 10 in all (Cook's numbers) |
|---|---|---|
| Your first | the normal amount | 4,500 |
| Your second | half as much again | 6,250 |
| Your third | double | 8,000 |
| Your fourth | two and a half times | 9,750 |
| Your fifth | triple | 11,500 |

At level 5 the phone asks "Take this further?" and says what it will cost. Experience keeps adding up until you answer. **You can
change which one's your first until it reaches level 7,** so nobody's stuck with Cook because it was open before the trade they
really wanted. You never lose a level.

**How long that takes,** for the Cook, mostly making Good, with 7 in 10 drivers fed. A day is about 18 real minutes (it's 14 to
21, by when you sleep):

| | Level 2 | Level 5 | Level 10 | A second trade to 10 | Five trades to 10 |
|---|---|---|---|---|---|
| Solo | 40 min | 7 h | 30 h | 42 h more | 270 h |
| Four on, one Cook or two | 35 min | 6 h | 27 h | 37 h more | 240 h |
| Ten on, one Cook to four | 35 min | 6 h | 26 h | 36 h more | 235 h |

These are sums, not play. **Measure customers a day for each trade first, then set the numbers.**

### Skill trees

A new **Trades** app on the phone, drawn like Research. It lists a trade only once its work is open at your stop. Each trade
starts with six perks in three branches of two, one each at levels 2, 3, 4, 5, 7 and 9. By level 9 you have them all, so no
choice is wrong. Level 10's reward is the easiest Ripper there is.

Perks help you **notice more, do more at once, or put your name to something**. None pays money or changes a score.

| **Baker** | First | Then |
|---|---|---|
| Nose | **Nose for it:** a nudge the moment your tray's ready, wherever you are at the stop *(owner)* | **Baker's clock:** see exactly how long your tray has left *(owner)* |
| Hands | **Same again:** shape the tray you just made with one click | **Low flame:** your trays take twice as long to burn. The time for full care stays the same |
| Name | **Remembered:** see what each regular's had from you | **Your signature:** one bake carries your name on the menu board |

| **Cook** | First | Then |
|---|---|---|
| Kitchen | **What's wanted:** see what everyone in line is after, before they order, from anywhere at the stop. *(Everyone already sees the orders that have been taken)* | **Running low:** a nudge when a dish is down to its last two plates |
| Fryer | **Good ear:** a nudge when your basket needs shaking or lifting, and at 4 pm if cold food you made will go off that night, so it's some use to a Cook who never fries *(owner, 26 December)* | **Cook's clock:** see exactly how long your basket has left |
| Name | The same two as the Baker | |

A perk about something your stop hasn't opened yet is a blacked-out shape, as in Research: Cook's clock before the fryer, or
"your signature" before menu boards. Its turn waits until it can be used.

**One small thing goes, to make room for the owner's example.** Hovering over the oven tells everyone the minutes left now. That
becomes Baker's clock, and everyone else sees "Still baking", "Done" or "About to burn". The warning across the whole stop
before food burns **stays for everyone**, so a night without the Baker doesn't mean burnt trays.

### The other trades

Cook comes first, then Baker, then Grower, since every kitchen needs one. **You learn when someone uses or enjoys what you did,
never from doing it over and over.**

| Trade | Who's pleased | Care |
|---|---|---|
| Grower | Whoever buys the crop, or a prep table dish it's in. Pies and bread can't say who grew what's in them yet | Watered each day and picked on time |
| Sheddie, Yard Boss, Miner | To be designed, once Grower proves the shape | |

### Staff learn too

*(owner: staff have experience in areas and improve; the rest is my call)*

Each person on staff has a skill in four areas: **Counter, Kitchen, Stock and Garden**. They learn in the area they're working in,
by the hour, for hours in which they got something done. Someone on "Whatever's needed" learns whatever they end up doing. Five
steps: New, Learning, Handy, Solid, Old hand.

| Area | New | Old hand |
|---|---|---|
| Counter | 2.5 seconds to serve | 1.5 seconds |
| Kitchen | 45 seconds a lot, always Plain | 36 seconds a lot, and Good for any dish a player has already made Good |
| Stock and Garden | Walks at 2.1 | Walks at 2.5 |

- Old hand takes 160 hours in one area. That's 20 full working days, or about 6 real hours.
- **They learn a dish from you.** An Old hand makes Good salads because one of you did it first, and a driver might say
  "That's how Jo does it." So a friend who isn't on still gets the credit.
- **Staff never make Ripper**, and they don't have trees.
- Pay stays at $6 an hour. I'd pencilled in a rise to $8, but the extra work wouldn't cover it, so the smart move would have been
  to sack your best people.
- If they leave, their skill goes with them. The Staff tab shows it, and says so before you let someone go.
- The limit of 1, 2, 3 and 4 staff doesn't change.

## Part 2: Regulars

### Drivers who say your name

Four kinds of work get noticed, so it isn't only the Cook's night:

- **Made it:** "Is this one of Jo's?"
- **Grew it:** on crops sold as they are.
- **Served them:** whoever brought the plate or worked the till.
- **Built it:** drivers who rest already do this. It grows to cover anyone sitting down to eat, and more of what you build.

Lines are spaced out, and each friend on gets a turn before anyone's named again, so names don't turn into noise.

### Faces who come back

**Anyone who buys something a player made or grew** can be remembered, whether they ordered a meal or bought a pie off the shelf.
They come back one to three game days later in the same vehicle, trucks included. Until levels exist, everything counts as Good.

| They had | Chance they're remembered | Chance they keep coming, each visit |
|---|---|---|
| Plain | 2% | 50% |
| Good | 5% | 75% |
| Ripper | 10% | 90% |

- There's room for 6, and 2 more for each player who's been on in the last 14 real days, up to 24. Nobody's dropped because the
  room shrinks.
- **One good cook can't have them all.** *(my call, added with step 2a)* With two or more friends playing lately, cooking stops bringing
  one player more once they have half the room, or 8 if that's more.
- **Plain food isn't the server's fault.** *(my call, added with step 2a)* Someone who only knows a friend for serving or building keeps
  coming 75% of the time after Plain.
- **Everyone gets one, cook or not.** If you have no regular yet, the third person that day who buys what you made or grew, is served
  by you, or sits on something you built becomes one. A place is always found.
- **Being away doesn't cost you yours.** They can only drift off on a day when the player they know best has been on. If
  that friend hasn't been on for 14 real days, whoever they know next best counts instead.
- They come **in place of** a new customer, not on top, and only where that customer would have found something to buy. So regulars
  change who comes, not what the stop earns.

By my sums, a solo player on Good settles at about 5 faces with 2 visits a day. Four friends settle at 11 to 14 faces with 5 or
6 visits a day. People drift off and new ones turn up, so there's always a reason to keep cooking well.

**They get to know each of you separately.** On each visit they know whoever made, grew or served what they had, or built
where they sat, a little better. Third
time, they use your name. Fifth time, they have a usual: "The usual, thanks."

**When your food isn't there,** they have something else and stay cheerful: "Jo's off tonight? This one's Sam's? Not bad." Sam
gets to know them, and Jo loses nothing.

### Written regulars

Four people with a name, a vehicle and a story over about six visits, brought in one at a time. **Nadine** is first: an
interstate truckie who goes out of her way for a good feed.

- **One step of the story each real day at most.** Anyone who missed one gets a line to catch up: "Did Sam tell you about the
  gearbox?"
- **The last step waits** until half of whoever's been on in the last 14 real days is on together, or a real week has passed. Solo it
  doesn't wait.
- Anything about a player ("Tell Jo I drove an extra hour") goes to that player.
- They never name anything locked in Research, never say anything unkind about a player, and never explain the town's or the
  mine's past, which is the owner's to tell.
- No sacred names, stories, artefacts or art of the Jinibara and Kabi Kabi peoples.

### Hearing about it later

When you join, you get one short card: how many people had something of yours while you were away, and up to three things said
about you. Nothing shows if there's nothing to say. It never compares you with a friend.

## Part 3: Big nights

A regular who knows someone well asks a favour: "I've got a few mates coming through. Reckon you'd feed us?" One request waits
at a time.

- **You choose.** Saying no costs nothing. A yes waits as long as you like. There's no date.
- **Any player can start one** from the phone, for 4 pm that game day. A regular's *first* big night also needs half of whoever's
  been on in the last 14 real days to be on together, or a real week to have passed, so two keen friends can't use it up on a Tuesday.
  After that, each regular can bring one a real week, and the stop never has more than one in a real day.
- **Three sittings, from 4 pm until the last guest's fed.** The next sitting pulls in once the last one's nearly done. I expect 5
  to 6 real minutes, so it's over by about 10 pm. No other customers pull in until then. Deliveries, staff and people you've rung
  still do.

| Players on | Each sitting | Guests in all | Plates |
|---|---|---|---|
| 1 | 4 | 12 | 12 |
| 2 | 6 | 18 | 18 |
| 4 | 9 | 27 | 54 |
| 6 | 12 | 36 | 72 |
| 10 | 18 | 54 | 108 |

A sitting is as many hungry cars as the game allows at once now, and fewer if you haven't got the parking. From four players up, each
guest wants two things, from whatever you sell: two pies from a bakery, fruit and a loaf from a stall. By rough sums that's 30% to 45%
of everyone's time if it's all made on the night, and a lot less if it's made ahead. **So it may not be busy enough, above all for
ten.** Try a throwaway version before building the rest, and compare its takings with an ordinary dusk while you're there.

- **Part of it's a surprise.** The first two sittings' orders are on the phone from the moment you say yes, so you can make some ahead.
  The last one isn't known until they pull in. An absent friend can leave food for it, and gets thanked by name.
- Before it starts, the phone says if you're short of parking or need a second till.
- **They pay normal prices.** What you get is the night itself: a photo of whoever was on for the wall, and a story in the paper. If
  some guests miss out they still have a good time, and you can have another go.
- Progress is saved, so a dropped host doesn't lose the night.

This first version needs no Research. The public page's Big Nights step in The Café can then make them bigger.

## Who's on tonight

| Situation | What happens |
|---|---|
| The Baker isn't on | Anyone can bake, at their own level, with the same warning before it burns. Jo's bakes from last night still sell under Jo's name, and Jo's regulars don't drift off |
| Someone joins midway | They can do every job, they get a regular of their own that first day, and they learn fast beside a friend who's ahead |
| Two want the same trade | Each learns from the other's customers as well as their own, about as fast as one alone |
| One friend plays far more | They're further on in one or two trades, and the third costs double. They can't use up stories or first big nights alone |
| Someone never cooks | Drivers notice who served, grew and built from the first step, and they get regulars too. Their own levels come with later trades |
| Solo | Everything works, with about 15 people fed a day and big nights of 12 |

A friend who plays a quarter as much, always beside the keen one, is about level 6 when
they reach 10.

## Old saves

- Every player starts at level 1 in every trade. Food already on the shelves has no name on it. Plates in hands are turned into the
  new kind of record.
- Staff already hired start at Learning in the job they're doing.
- Anything missing from an old save starts empty. Nothing that's there changes.
- The two talks travellers have now, and phone contacts, keep working as they are.

## How it fits the code

For the builder. Checked by reading, not by running.

- **Marks on food:** `by` (a player id, or `staff:<name>`), and later `how`, rounded to tenths, go in `Bag.STAMP`. **`Bag.with_lots`
  must not join lots whose marks differ, hot food included.** Today it joins all hot food and keeps the first lot's stamp, so Sam's
  plates would become Jo's. Join a lot to any of the same maker's within `NEAR`, not only its neighbour. Past `MOST_LOTS`, join lots
  with the same maker first. Leave `same_stack` alone, or shelves fill with part stacks.
- **Whose goes out first:** `Bag.take` only takes the first lot. Choose among equally fresh lots in `plate_out` and `_take_goods`, by
  who's been served least today.
- **Plates in hands** are four parallel lists by dish name, so nothing can say which of two sandwiches was Jo's. Make them one list
  of records first.
- **Places that write a fresh stamp and would drop the marks:** `Kitchen._finish`, `plate_out`, `plate_in`, `hot_in` and
  `put_plates`; the fryer's `_put_in`, `_lift`, `hanging` and `_take`; the oven's `take`; staff `_take_plate`, `_put_back` and
  `put_plates_in`; `Homestead._bin_plates`; and picking a crop, which has no stamp at all. Stocker trips, bags and `Ageing` already keep them.
- **Names there now are character names,** on baskets, trays, soil and buildings. Turn each into a player id as the food's made. A
  farmhand's soil has "" on purpose, and dry days depend on it, so don't write a staff name there.
- **Raw pastries, wheat and flour can't carry a mark,** since they aren't food with an age. So a bake belongs to whoever put the tray
  in, and bread can't credit who grew the wheat.
- **Selling:** `Service.bring`, `Kitchen.hand_over`, `Homestead.sell_goods`, `box_sale` and the self-serve `sell` should all call one
  function that's given the shopper's id, so a customer counts once across several sales.
- **Prep care:** cuts are rated on the player's PC, so `prep_done` sends the average. The host rejects anything that isn't a real
  number, keeps it within 0 to 1, and stores it on the job, since a quick lot waits there. The marks and bigger food must be on in
  exported builds. Friends are trusted not to cheat.
- **Levels:** `state.trades`, by player id. When someone's id changes to their Steam one, move trades and what faces know, keep the
  higher experience if both have some, and note `state.was_player` (old id to new) so names on food are looked up through it. If a
  player has two characters, drivers use the one played last, which needs a last-played day on each.
- **Real days are new to the rules.** Saves only hold real time as the file's date, and "played lately" (`state.seen`) counts game days,
  about three real hours for ten. Store the real date each player was last on. If the PC's clock is ever behind a stored date, reset
  that date to now, so a wrong clock can't block a story. Setting the clock forward skips a wait, and that's fine. Pass the time in, so
  tests can set it.
- **Faces:** a new `state.faces`, added to `Known.forget_strangers`. Swap one in at `_send_hungry`, or for a shopper in `add`. **Let
  the car draw its wants as now first, and swap only if something it drew is on sale,** or a car that would have driven past becomes a
  sale. Put their usual first as `for_sign` does, with other dishes behind it. A visit only counts once they've
  bought something. Skip anyone already on the road, on staff or rung from the phone.
- **Staff:** skill lives on their entry in `state.staff`. "Got something done this hour" is a new flag. Digging, planting and watering
  need hooks for it. `Dishes.STAFF_MAKE_IN` assumes 45 seconds.
- **Overnight trays:** `Baking.after_night` only moves the time, so it has to mark the tray too.
- **Praise for builders** is in `rules/rest.gd`. Extend it, so there aren't two systems talking.
- **Big nights:** a flag of their own, checked where cars decide to eat, shop or rest. `is_closed` would turn the guests away as well.
  Staff stop restocking dishes at 7 pm, and the evening hurries once half of you are asleep, so both need an exception. Customers
  aren't saved, so save who's been fed. One guest to a car, as every shopper is now. Minibuses would touch the whole vehicle system, so they're out.

## Building it in steps

Each is its own change, reviewed and played before the next.

| | Step | Size |
|---|---|---|
| 0 | **Plates as records.** Nothing new to see | Medium |
| 1a | **They know who did it.** Names on food and crops, and drivers who say who made, grew, served or built it | Medium |
| 1b | **They come back.** Faces, and the card when you join. Everyone counts as Good until levels exist | Medium |
| 2a | **Cook levels:** Plain, Good and Ripper, experience and tips | Large |
| 2b | **The Trades app,** and the Cook's tree | Medium |
| 2c | **Baker.** First let hungry drivers order bakes at a counter, which the pastries design already wants, then measure and set its numbers | Medium |
| 3 | **Grower,** with its own design. A prep table dish that sells also credits whoever grew or baked what's in it: "on Jo's bread" | Large |
| 4 | **Nadine,** then the other three | Medium, mostly writing |
| 5 | **Staff learn** | Medium |
| 6 | **Big nights,** after a throwaway trial | Large |
| 7 | Sheddie, Yard Boss and Miner, one design each | Large each |

**The smallest piece friends would notice in one evening is 1a and 1b together:** you make lunch, and an hour later someone's
back asking for yours by name. 1a alone already has drivers saying names.

**Left out for now:** minibuses, keepsakes, a sign-up sheet for big nights, lighter written regulars, perks for friends' trays,
double batches, keeping food aside, player-made recipes, and anything that shows one friend's levels beside another's.

## Suggested changes to the public research page

Not made. `website/lib/research.ts` is the owner's to change.

- Baking is in The Stall, but the Baker is listed as a trade of The Café. Move the Baker beside the Cook.
- The Café's Regulars branch has The Usual and First names, which come free here. It could keep Stories, Bake-offs and Big Nights,
  with Big Nights making them bigger.
- The Café's Signatures ("Dishes with your name on") is also a perk here. Turn that step into something else.

## Games it's close to

From memory. Nobody looked them up for this.

- **Eco:** you specialise, and each extra specialty costs more. There, others need you before they can go on. Here nobody ever
  does. Your trade changes how good it is, not whether it exists.
- **Stardew Valley:** the nearest. Ten skill levels, perks, goods in grades, and townsfolk who warm to you. There, better quality
  mostly means a higher price. Here it mostly means someone comes back and asks for you. Don't use stars or coloured badges.
- **PlateUp! and Overcooked:** busy co-op kitchens. Our big nights are chosen, can be prepared for, and can't be failed.
- **Travellers Rest:** running an inn with guests and better food over time.

What's ours: the customer knows which friend did it, and says so to the others when that friend isn't there.

## Approaches we considered

1. **Regulars and levels together** *(what the owner asked for)*. Regulars give levels a reason, and levels give regulars
   something to notice. More to build, so it's cut into steps.
2. Regulars first, with levels much later. Smallest, but the owner wants both.
3. Levels first. Clear progress, but whoever plays most pulls ahead, and nobody in the world notices.
4. Big nights first. Best with four or more on, weakest solo.

**For more than one trade:** a hard limit of one main trade (the owner said no), no limit at all (too easy to do everything), or a
rising cost (chosen).

## What the reviewers found

A builder check and three fresh reviewers (friends and fairness, balance, and the code) read the first draft on 25 December 2026.

**Fixed**
- Pies and bread could never make a regular, and a Baker would have levelled far slower than a Cook. All four found this.
- Eight places for regulars would have filled on the first day or two and never opened again.
- Only Cooks and Bakers got noticed.
- Big nights lasted three real minutes and needed minibuses the game doesn't have.
- Two friends could level up by cooking for each other and binning it.
- A bigger crew levelled much faster, and two Cooks competed for the same customers.
- Overcooked chips could be Ripper, and fried food was nearly always perfect.
- Taking away the oven's warning punished whoever filled in for the Baker.
- The first draft counted a day as 24 real minutes.

**Fixed after the second check**
- One token tray a day would have taught you a friend's whole day, in every trade.
- Regulars would have drifted off while their friend was away.
- Someone who only builds or serves could never have got a regular.
- A careless basket became Good if a friend lifted it, and one Ripper loaf tipped on a whole basket of timber.
- "Lately" was in game days, so one long evening would have got around the rules about waiting for friends.
- Regulars would have turned cars that were driving past into sales.

**Where they disagreed**
- **Big nights:** the friends reviewer wanted 10 to 15 real minutes, the balance reviewer about 5. I went with 5 to 6, since longer
  would leave people standing about.
- **What comes after the Baker:** the friends reviewer wanted Grower before staff learning. The code reviewer was happy with the
  first order. I put Grower first.

**Not fixed, or not known**
- Real customer numbers for the Baker. Measure them before setting levels.
- Whether big nights keep ten people busy, and how their takings compare with an ordinary dusk.
- How often names can be said before it's noise.
- It's a big piece of work. Stopping after 2b would still leave something whole.

## Left to the builder

Exact words and lines, how the marks look on a food's card, layout of the Trades app within the Research app's style, how a nudge
looks and sounds, and the pacing of what drivers say.

## Settled with the approval

The owner was told that approving the design says yes to both of these.

1. The minutes left on the oven become the Baker's perk. The warning before food burns stays for everyone.
2. Staff stop at Good, and only for dishes a player has already made Good.
