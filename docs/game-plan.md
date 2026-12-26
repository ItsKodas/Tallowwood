# Tallowwood: The Game Plan

*Rewritten on 25 December 2026 to match the game as it is and where it's heading. The first plan, approved by the owner on 14 December 2026, is [kept in the repo's history](https://github.com/ItsKodas/Tallowwood/blob/d360e09c/docs/game-plan.md). The game was called Plan Ahead, then Dusk One, before it was Tallowwood. The project folder is still called Plan Ahead.*

**How to read this**

- **Part 1** is what the owner has decided. Ask before changing it.
- **Part 2** is what's in the game now.
- **Part 3** is where it's going. Unless it says approved, it's a direction and can change.
- **Parts 4 to 6** are how it's made, what could go wrong, and what's still open.

[What's in the docs folder](README.md) lists every design and whether it's built.

## The game in one minute

You and your friends start with an axe, a pickaxe, a scythe and a run-down shack on wild land beside an old Queensland highway. You clear the bush, grow food, build, and sell to whoever pulls in. Bit by bit it grows from a roadside stall into a truck stop people drive out of their way for, and then into something much bigger.

What you run is up to you. A fruit stall, a bakery, a hot chip window and a full restaurant can all pay their way, and so can a bit of everything. There's a town up the road and an old mine in the hills. Traffic peaks at dusk, and that's when you find out whether you made enough.

> **What makes it ours:** it's a whole place you build and run with your friends, on a road that feels like home, and the people who pull in should know which one of you made the pie.

---

## Part 1: What the owner has decided

### The feeling

- A game you and your friends can get lost in. It works solo too.
- Like Stardew Valley: simple from the outside, insanely deep on the inside. The depth comes from the craft, the people and the business.
- What the owner loves in Eco is the collaboration. What they hate is **waiting for people to be online**, and **people racing ahead and finishing things without the rest**.
- **Any path is the point.** Every food and every made thing has to work for whatever business a group picks: a shelf, a menu, an honesty box, storage, or your own dinner. "Thats the love of this game."
- **Friends stay at the centre.** Each friend's own trade, regulars who remember you, and big nights that need everyone are still wanted (25 December 2026). They're mostly not built yet.
- **Trades have levels** (25 December 2026). You get better at a trade when people like what you made, and the better you are, the more they like it. How carefully you do the hands-on part counts too: your level limits how good your best can be. Levels bring perks, and each trade can have its own tree on the phone. This replaces the first plan's idea that good work is "different, not better". The design isn't written or approved.
- **Nobody's locked to one trade, but doing them all isn't easy.** Each extra one takes real work.
- **Staff learn too.** They get experience in what they do, and improve at it.
- **Regulars learn the players' names.** When someone's missing, hired staff cover for them at a basic level.
- **One business that keeps growing.** You add on, and replace old things only if you want to.

### The place

- Queensland, between Brisbane and the Sunshine Coast, on a made-up stretch of old highway that the motorway bypassed. Bringing the old road back to life is the story. Not the outback: coastal forest and gum trees.
- The Glass House Mountains are on the skyline of the title screen, with their real shapes and places.
- A made-up old town up the road, also called Tallowwood, reached by taxi. It's for looks, seeds, finds and basics. Nothing you need to progress is sold only there, apart from the moulds for metal tools and, if it's approved, land.
- You name your own stop. (The first plan had you naming the town, too.)
- An old copper mine at Hollow Hill, dug by hand, that gets deeper and harder as your tools get better.

### How it plays

- Isometric, on a grid. You walk a character around in it. In build mode you can plan from above, and your own character walks over and does the work.
- About ten friends, with four to six usually on at once and up to ten together. Everyone's on PC.
- Everyone shares the land and the money, and nobody has to ask before moving or spending things. Friends are trusted.
- The day waits at dawn until someone presses Start day, then runs by itself. You sleep to end it. Traffic peaks at dusk.
- One road sign opens and closes the whole place. Shops are zones you paint, and each till has its own list of what it sells.
- You open new things in Research with points everyone earns by playing. The game starts simple and shows what's still to come only as blacked-out shapes.
- Staff help out, but they mustn't play the game for you. Your chapter limits them: one, two, three, then four over today's four small chapters, however many of you play.
- Some goods are ordered in and re-sold, not made by you.
- Local character in the details: a hotbox, thongs and stubbies, a wheelie bin, and one day an old pub with pokies that customers use and players can too.

### Where it goes

- **Nine chapters, each with its own big research tree,** in this order: The Stall, The Paddock, The Café, The General Store, The Servo, The Garage, The Pub, The Motel, The Cannery. Everything in the game today is about the size of the first. The Cannery is the end game for now, and you can keep playing after it. This replaces the first plan's goal of finishing one year.
- **The branches of a tree need each other,** so nobody can go all in on one and leave the rest.
- **Each chapter has its own building materials and roofs,** and that chapter's benches belong in its buildings.
- **You'll start on less land and buy more in chunks,** well past the size of today's plot, on both sides. How it works isn't approved yet.
- **Gold is only for jewellery in The General Store,** so panning waits until then.
- New trades and fun things are welcome, well past the first eleven.

### How it looks and sounds

- **Chunky, dithered pixels and a warm Queensland dusk.** Never finer. All words in the game are pixel text.
- Male and Female are shown as icons, and each has its own body. No clothes are locked to either.
- The words in the game are plain Australian English.
- The music is the owner's.

### How it's made

- Claude builds it. The owner directs it, plays it and decides.
- Everything is run by reviewers for scope, balance, bad ideas, closeness to other games, multiplayer and correctness. The rules are in [CLAUDE.md](../CLAUDE.md).
- Steam early access is planned for 1 February 2027, at $5. The project's docs are public.

---

## Part 2: What's in the game now

This is version 0.17.0, the newest release, unless it says otherwise. [The changelog](../game/CHANGELOG.md) has the detail, and [the code map](code-map.md) says how it's built.

### A day at the stop

An hour in the game is a real minute. The day starts at 6 am, you can sleep from 8 pm, and at 3 am you pass out. So a day is 14 to 21 minutes, plus however long you spend on the morning card, which shows how yesterday went. Alone, opening the menu pauses it.

| | What you do |
|---|---|
| **Clear and gather** | Chop gums, break rocks, cut grass and turn the ground into garden beds. The plot is 88 by 68 tiles |
| **Grow** | Twelve crops, from radishes in two days to pineapples in eight, each planted in its own seasons, with watering, sprinklers, ponds and soil that wears away when it's left. Fields can be marked out on the phone for staff |
| **Cook and bake** | Salads, sandwiches and wraps made by hand at a prep table, a deep fryer, a hotbox, a hand mill, and a brick oven for bread, pies, pasties and sausage rolls with your own fillings. Food ages, and rots |
| **Build** | Rooms with real insides, piece by piece, in timber or stone: floors, walls, doors, serving windows, roofs with gutters, lights and furniture. An oven under a roof gets a chimney. You can plan it before you've got the materials |
| **Make** | Planks, bricks, gravel, charcoal and tools at a workbench, forge or anvil, by hand: drag a saw, swing a hammer or pump the bellows, as fast as you like up to a top. Faster wears you out more. Just being there does it slowly, staff can do it, and with nobody there it stops |
| **Roads** | Gravel, then asphalt with painted lines and a give way or stop line, joined up to the highway |
| **Water** | One tank, filled by rain off the roofs, with free underground pipes to taps, sinks and sprinklers. Everyone starts with a water bottle |
| **Sell** | Shop zones, counters, bells and honesty boxes. Drivers buy goods or order meals, sit, eat and tip. The road sign promotes three things and each menu board one |
| **Run it** | What each till sells, stock to keep back, storage rules, staff jobs, car parks with lanes and bays, and a money page: a graph of the last two weeks, and what each thing sold made after what it cost |
| **Hire** | Staff who serve, prep, stock, farm, or do whatever's needed. They get quicker at what they do, and in time a cook makes Good food of any dish one of you has made Good |
| **Take a break** | Chopping, digging, building, farming and working fast at a bench wear you out, and worn out you swing and walk slower, but never stop. Sitting down gets it back, and faster after something to eat or drink. Lunch with a friend lasts longer. Only a good night's sleep fixes everything, and a night on the ground leaves you groggy till 10 am. The host can turn it off for the save |

### Beyond the stop

- **The town.** Wal's Cabs takes you to Tallowwood's main street: seeds, camping gear, radios, neon signs, and thirty one-off finds at Bert's. Locals stroll, chat and shelter from the rain.
- **The year.** Autumn, winter, spring and summer, thirty days each, starting in autumn. Winter's the dry, with wattle and misty mornings. Summer starts hot and ends in the wet. The Calendar app on your phone shows what's on, what you can plant and what's coming. A crop that's in the ground always finishes, and drivers lean to food that suits the weather. What can't be made for lack of a crop comes off a menu and goes back on by itself, and the morning card offers one order for what's about to run out. Not released yet.
- **The wind.** Some days are dead calm and about one in ten blows hard, with storms on top of that. Trees, crops and smoke lean with it, gusts roll across the long grass, and leaves come off the trees. Walking through long grass leaves a trail behind you. New grass takes six mornings to grow to its full length, but cutting it gives the same at any length. For now the wind only changes what you see and hear. Each player can turn it down or off in Settings. Not released yet.
- **Christmas.** From Summer 12 to New Year's Eve the town has a tree, lights, wreaths and Santa hats, and Bert sells trees, wreaths and tinsel. Wrap anything for a friend and leave it under your tree: they can open it from day 25, and it waits for good if they're away. The town leaves one for everybody who's ever played there, even someone who first turns up after the day. Kerr's has fruit mince for pies all summer. There are fireworks at midnight on New Year's Eve, and the next morning says what the crew did that year. If somebody missed it, the crew can call a late one from the calendar. Not released yet.
- **The mailbox and The Tallowwood Times,** the town's paper. It tells you what's new and what your crew's been up to. Cabs and deliveries come to the mailbox.
- **The mine.** Crack the way in with a bronze pickaxe, then dig your own tunnels in the pitch dark. What you dig stays dug. Copper comes in lumps you split with wedges, and some are thunder eggs. Iron is further in, and past it The Rust, harder red rock that needs an iron pickaxe and has coal in it. Landings and an ore cart save the walk.
- **Too long in the dark.** In the mine's dark you walk slower, then stumble and dig slower, and in the end pass out. A light in your hands only slows that down. A lantern you've hung clears your head in seconds, and a friend can wake you.
- **Metal.** Take scrap apart, work the furnace, pour copper and bronze by hand, work iron hot at a forge, and sharpen your own tools. A spare hoe or watering can is made at the anvil.
- **The people.** Locals, farmers, tradies, truckers and travellers, each with their own clothes, walk and talk. You can have a yarn with whoever's resting, and swap numbers with a few. Customers, staff, the townsfolk and Wal all have plenty to say, to you and to each other. If it's about the weather, the time or the place, it's true, and nobody says the same thing again for a good while.
- **They know who did it.** Food, bread and crops remember who made or planted them. Now and then a driver thanks someone by name for what they cooked, grew, served or built, and friends' food takes turns going out.
- **They come back.** Some customers return a day to three later in the same vehicle. They get to know each friend separately, say who they are, use your name the third time and have a usual by the fifth. Everyone gets at least one, cook or not. When you join, a card tells you what people had of yours while you were away.
- **Nadine.** The first regular with a story of her own. She writes up every good feed on the run, and comes six times or more, a step of the story each real day at most. Whoever's near hears it, and she fills in whoever missed a step. It ends with a page in her book with a line for everyone who plays, which stays on the phone under Trades.
- **Cooks, Bakers, Growers and Miners get better.** Prep, frying, baking and crops come out Plain, Good or Ripper, by how careful you were and your level in the trade. A crop's care is whether it went dry and how long it stood ripe, and it belongs to whoever planted it. Whoever grew what's in a meal, or baked its bread, learns from it and gets thanked too, and wheat counts when what's baked from it sells. One thing sold only teaches you one trade. People tip for Good and Ripper and are likelier to come back, and you learn as they buy, from friends' customers too. At six of the levels you pick a perk in the Trades app on your phone, such as hearing when your basket wants a shake, knowing the moment your tray's done, or your name on a menu board. A Miner's is how evenly the wedges went in, and they learn when ore they dug is poured into bars or a tool, whoever pours it, or when a thunder egg they split sells. Anyone can get to level 5 in all four. Past that you say which you're taking further, and each after the first costs more.

### Playing together

One person hosts, and friends join through Steam, Discord or a join code. Anyone can do any job. What the stop does earns it research points, and anyone can spend them. A character is the same person in every save. A new stop comes with a guide to the first few days, which the crew does together. The first person's tools and seeds are in a crate by the old shack, and friends come with their own tools.

### Research today

One tree with seven branches (Shop, Kitchen, Garden, Making, Yard, Comfort and Metal), split over four small chapters: A patch of dirt, The roadside stall, The truck stop and The Café. The last one is only a finish line so far: there's nothing new in it. The nine big chapters in Part 3 will replace these.

---

## Part 3: Where it's going

### Friends at the centre

*The owner wants all three. The design is [approved](superpowers/specs/2026-12-25-trades-and-regulars-design.md), and its steps up to the Baker are built, and the Grower and Miner after them: drivers know who made or grew what they bought, some of them come back, Cooks, Bakers, Growers and Miners get better and pick perks, Nadine comes with a story, and staff learn. Where this page and the design differ, the design wins.*

The more staff and machines can do, the easier it is for "together" to slip. So this comes before most of the bigger chapters. It has three parts that feed each other:

- **Each friend's own trade.** You become a Baker by baking, and you get better at it when people like what you made. Anyone can still do any job. [The trades](trades.md) has them all.
- **Regulars.** Today a traveller you've had a yarn with might come back once to finish the story, and you can swap numbers and ring them. Other drivers now come back too, and learn each friend's name separately. The first of a few written ones is built: [Nadine](superpowers/specs/2026-12-26-nadine-design.md), whose story takes six visits and ends with everyone in her book.
- **Big nights.** Ones the crew chooses to take on, that need everyone. Saying no costs nothing.

**The rule: nobody waits, and nobody gets left behind.**

- Everyday life never needs a particular person. If the Baker isn't on, there's still something to sell.
- Work done by someone who isn't on tonight still counts, and they hear about it when they're back.
- Nothing you do together has a deadline in game days. A week there is only a couple of hours here.
- Someone who plays every night can go deeper, but can't rush the big steps through without the rest.
- **The rest going quiet can't stop you either.** If a part's still missing after a real week, a plain version gets finished without them. Solo and very small crews skip these limits.
- Two friends can share a trade. Solo, you go deep in one or two, do the others plainly, and hire a little help.
- Someone who joins late has a way to catch up. Levels make that matter more, so it has to be part of the design.
- **Staff repeat, players respond.** Staff do the routine, plainly. What's new, tricky or personal is yours.

**Ideas from the first plan worth keeping:**

- **The Usual:** after enough visits, the game stops showing a regular's order and you're expected to remember it.
- **The Empty Bay:** when a regular's overdue there's no pop-up, just an empty space.
- **Names on the receipt:** a signature dish shows who grew, baked and cooked it. It gives credit and never blame.
- **They carry messages:** "Tell whoever made the bread I drove an extra hour for it."
- **Leave each other jobs:** "Need six shelves, no rush."
- **"Wait for me":** each friend can hold one coming event, such as an opening party, until they're on.
- **The flood:** the motorway closes and everyone pours onto your road, then the creek comes up and a few of them are stuck with you for the night.

### The nine chapters

Each is a research tree of about 35 to 40 steps in up to eight branches. That's roughly 350 steps and 24 trades altogether, which is years of work for a project this size. Finishing one leads into the next. [The research page](https://tallowwood.dev/research) shows every step, and `website/lib/research.ts` is where it's kept. **It's a draft.** The order and the names of the chapters are the owner's. The steps haven't had point costs or a full review, and only what's in the game now is certain.

| | Chapter | What it brings | Where you go, and what for | Built from | How it ends |
|---|---|---|---|---|---|
| 1 | **The Stall** | Everything in the game today | Tallowwood and the old mine: copper, bronze | Timber, stone | Save up for the paddock next door |
| 2 | **The Paddock** | Chooks, cows, sheep, pigs, a dog, dairy, a smokehouse, honey | The saleyards: iron | Split slabs, corrugated iron | Win a ribbon at the local show |
| 3 | **The Café** | Coffee, a stove, cakes, a freezer, a dining room, regulars | The fruit farms: glass | Painted boards, shop tiles | Host a wedding |
| 4 | **The General Store** | Groceries, clothes, printing, gifts, furniture, jewellery | The city markets: cloth, gold | Red brick, moulded plaster | Sell out at Christmas |
| 5 | **The Servo** | Fuel, the full hotbox, an order truck, your own radio station | The freight depot: steel | Concrete, enamel panels | Get through a long weekend without running dry |
| 6 | **The Garage** | Repairs, towing, your own ute, power, farm machines | The wreckers: machine parts | Ribbed steel, wreck panels | Get a wreck running |
| 7 | **The Pub** | Table service, a bar, brewing, a stage, trivia, a few pokies | The old sawmill: hardwood | Sandstone, hardwood frame | Fill the house on opening night |
| 8 | **The Motel** | Rooms, laundry, breakfasts, caravans, trips to the beach | The coast: tiles and pipes | Breeze blocks, crazy stone | Fill every room for the holidays |
| 9 | **The Cannery** | Your own food in tins and bottles, machines, freight, a crew | The port: tinplate | Riveted plate, pressed tin | Fill an order for the whole state, then keep going |

**Rules for a chapter**

- It has to change what the older shops do, not sit beside them. If it only adds another thing to sell, it's a branch.
- New things **can** replace old ones and never have to. The old one keeps working.
- **Stop and rethink after each one.** Don't start the next if the last took far longer than it was worth, if the older shops sit empty, or if nobody's asking for another session.
- No building material is stronger than another. If it were, everything you'd already built would be a mistake.
- Meat and pokies can each be switched off for the whole save, with no reason needed.
- Playable pokies would likely mean an R18+ rating in Australia, so that has to be settled before The Pub.

### The next pieces

| Piece | Where it stands |
|---|---|
| [Trades, regulars and big nights](superpowers/specs/2026-12-25-trades-and-regulars-design.md) | Approved on 25 December 2026. Its steps up to the Baker are built. The [Grower and Miner](superpowers/specs/2026-12-26-grower-sheddie-yard-boss-miner-design.md) are approved too. Both are built, and so are [Nadine](superpowers/specs/2026-12-26-nadine-design.md), the first regular with a story, and staff who learn |
| [Energy](superpowers/specs/2026-12-26-energy-design.md) | Approved on 26 December 2026 and built. Coffee comes with The Café |
| [Working at the benches](superpowers/specs/2026-12-26-bench-work-design.md) | Asked for on 26 December 2026 and built. How fast each speed is and how much it tires you are first guesses, to change once friends have had a go |
| [Rubble, the crusher and asphalt from your own rock](superpowers/specs/2026-12-25-rubble-crushing-and-gold-design.md) | Proposed |
| New research trees for The Stall and The Paddock | To be designed properly from the draft |
| [Land to buy and an agency in town](superpowers/specs/2026-12-25-land-mailbox-and-newspaper-design.md) | Reviewed, not approved. Goes out with those trees |
| [Building materials for each chapter](superpowers/specs/2026-12-25-building-materials-design.md) | Reviewed, not approved |
| [Steel and the mine's deeper layers](superpowers/specs/2026-12-25-mine-layers-design.md) | An outline, for after friends have played The Rust |

### The story

Years ago the motorway opened and took the traffic with it. Bringing the old road back is the story of the whole game.

There's more to it than that. **It isn't written down here yet, on purpose:** parts of it will come out over time, in the game, as people play. If you're planning something that would explain the town, the mine or the people in them, ask the owner first rather than filling the gap.

### Later, and not promised

- **A grass fire,** the last piece of the year, as a rough try to see whether it's good company. The fire danger sign across the highway and the haze on bad days are in already, and the host can switch all of it off. It's in the year's [design](superpowers/specs/2026-12-26-seasons-and-calendar-design.md), approved and being built.
- Low hills on the plot that you can dig, which the owner asked for at the start. The land's flat for now.
- A week that matters: north on Friday, south on Sunday, long weekends.
- The big motorway servo as a rival. It's faster, it never closes, and it doesn't know anyone's name.
- A drive-in, and a Big Thing by the road, as every good Queensland town has.

### Rules for anything new

These came out of the first reviews and still hold for anything new.

- **Making things has to be worth it.** Bought-in goods are thin and steady. Yours earn more, for skill and time. People only need so many everyday things a day, so a wall of bought stock can't win.
- **No path wins every time.** Work the numbers out again whenever something new can be sold.
- **Big things cost days of takings,** so there's always something to save up for.
- **No game over.** A bad week never ends a save.
- **No cartoon accents, real brands or crash gore.**
- **Deliveries need somewhere to land and someone to carry them.**

---

## Part 4: How it's made

- **Godot 4.8 and GDScript.** One host runs the whole game, and everyone else sees what it sends them. [The code map](code-map.md) explains it.
- **Ten players is the limit.** Two PCs have been tried. Ten people at once hasn't, and nor has a slow PC.
- **Old saves keep working.** Each new version has to open the last one's saves with nothing lost.
- **Everyone playing together needs the same version.**
- **The world only moves while someone's playing it,** and it's on the host's PC. A shared world that anyone can host is still only an idea.
- **Each piece goes the same way:** the owner asks, it's written up and reviewed, the owner approves, it's built in its own worktree, reviewed again, and merged.
- **Each release** goes to GitHub and Steam, and [tallowwood.dev](https://tallowwood.dev) is updated with it. The steps are in [the changelog](../game/CHANGELOG.md).

### What to watch when friends play

- Does anyone end up waiting, bored or left behind?
- Do people talk about each other's work?
- Is one thing always the best thing to sell?
- **The town:** does one keen friend buy all the finds? Does anyone still ring the shops, or does everyone go in person? Does the street feel lived in?
- **Staff:** is there still plenty to do with four of them?
- **The mine:** does everyone get a go, or does one friend dig while the rest hold torches?

---

## Part 5: What could go wrong

| Risk | What we do about it |
|---|---|
| **It's too big to finish.** Nine chapters is years of work | Each chapter has to be whole on its own, with a stop to rethink after it. The Stall is already a real game, and stopping after any of them leaves one |
| **"Together" slips** as staff and machines do more | Friends at the centre comes first. Staff are limited by chapter. Every new machine has to leave players something better to do |
| One friend plays far more than the rest | Everyone earns points for what the stop does, whoever did it, and anyone can spend them, and the big steps will need several people |
| You end up waiting for someone | Nothing everyday needs a particular person |
| Running it turns into chores | Staff take the repeat work, and storage and fields run from the phone |
| Too much to learn at once | Things open bit by bit, the guide covers the first days, and the paper tells you what's new |
| Re-selling beats making | The money rules in Part 3 |
| Later chapters make early ones pointless | Nothing is replaced by force, and each new shop uses what the older ones make |
| Big stops run slowly on weaker PCs | Measured on one fast PC so far. It needs trying on a friend's old laptop |
| Shops feel the same as each other | A chapter has to bring a new kind of thing to do, not just new stock |
| It looks like another game at first glance | See below |

### Games close to ours

The first review found no game with our full mix, which only means its searches didn't turn one up. It read store pages and reviews in December 2026 and didn't play them.

| Game | What's similar | What's different |
|---|---|---|
| **Highway Service Station** (due 2027) | "Four jobs, one service station", for up to four friends | Its store page mentions no farming, regulars, or jobs that feed each other |
| **Travellers Rest** | Chop, farm, cook and host guests in co-op | A fantasy tavern with no road and one business |
| **PlateUp!** | A co-op kitchen with customers in waves | One restaurant, where ours is a whole place |
| **Rest Area Simulator**, **Highway Station Simulator** | Co-op roadside businesses, with fuel and shelves | Stock is bought, not grown or made |
| **Road Diner Simulator** (due 2027) | A co-op truckers' diner with returning guests | Kitchen only |
| **Supermarket Simulator** | Four-player ordering, shelving and pricing | Nothing is made or grown |
| **Farm to Table**, **Discounty** | Grow, cook and serve; a pixel-art shop | Solo |
| **Dinkum** | Australian co-op farming, with shops | An outback island, with no highway |
| **Eco**, **Stardew Valley** | Trades that need each other; simple but deep | Ours is one shared business by a road |

The two complaints it found most often about games like these: it turns into chores or runs out, and the people feel thin.

**How we stay our own thing**

- Never sell it as "four jobs, one truck stop". Lead with building your own place together, and with the road.
- Lean into the place. A forested Queensland highway looks nothing like a desert diner.
- Pictures and words in the game are its own. No order tickets with draining timers over a picture of the dish.
- **Protect these first if something has to be cut:** any path, the dusk rush, building it together, the mine you dig yourselves, and people who know who made the pie.

---

## Part 6: What's still open

**For the owner**

- How much of each branch should finishing a chapter need?
- **When do a chapter's big days happen?** The Paddock, The General Store, The Servo and The Motel all end on something with a date: a show, Christmas, a long weekend, the holidays. The game's getting a year, and Christmas comes in it, with a late one the crew can call. The rest can go on the calendar or be the crew's to call. Calling them fits better with friends who can't all be on.
- How the staff limits of one to four spread over the nine chapters.
- How someone who joins a late save catches up on trades and tools. (Research points are the whole stop's, so they can spend those straight away.)
- **The free download.** Steam's rules don't allow a higher price there than anywhere else, so it can't stay free on GitHub and cost $5 on Steam. This needs settling before 1 February 2027. ([The Steam page](steam-page.md#before-1-february-2027) has the detail.)
- **Country.** The Glass House Mountains are on the Country of the Jinibara and Kabi Kabi peoples, and Beerwah and Tibrogargan are sacred. You can't climb, mine or build on them in the game, we name the peoples, and we don't retell or invent their stories. The owner chose to keep the peaks in the title art without asking first. It's still worth asking those communities before the game's sold, which means before 1 February 2027. Any natural caves or glow-worms in the mine belong in the same conversation.
- The official place-names and business-name checks for "Tallowwood" and "Wal's Cabs".

**To find out by playing**

- The slowest PC it runs well on, and how it goes with six to ten people.
- Whether the mine's numbers, the food prices and the research points are right for both one player and six.
