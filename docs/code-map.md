# The code map

A guide to Tallowwood's code for someone new to it. The game is a Godot 4.8 project in `game/`, written in GDScript. This
page says where things are, how one action travels between PCs, how saves work, how playing together works, and how to
work on it. It was checked against the code in December 2026. If this page and the code disagree, the code is right.

For playing the game and its credits, see `game/README.md`.

## The big idea

One PC hosts. It runs the only world, a `Homestead`. Everyone else, and the host's own hands too, only asks for things. The
host checks each request, changes the world, and sends every change to everyone. Each PC keeps its own copy of the state and
applies the same changes to it, so all the copies stay the same.

Playing alone is the same thing: you host a game with nobody else in it.

## The folders in `game/`

### `net/`: playing together, and saving

- `Session` (`session.gd`) is the one autoload, registered in `project.godot`. It holds `Session.state`, `Session.me`
  (my name in this game) and, on the host only, `Session.world` (the `Homestead`). It hosts, joins, sends requests,
  hears changes, and saves. Its signals are how the rest of the game hears what happened: `joined`, `changed`,
  `answered`, `player_moved`, `traffic_moved`, `could_not_join`, `lost_host`, `invite_only_changed`, and on the host
  `keeping_changed` (whether saving works).
- `Link` (`link.gd`) is the connection. It carries messages, notices who has gone quiet, and cuts off anyone who breaks the
  limits. It doesn't know what messages mean.
- `EnetRoute` and `SteamRoute` are the two ways messages travel: straight to an address and port, or through Steam's
  relays. `Link` treats them the same.
- `Messages` lists every kind of message, who may send it, its fields and its size limit.
- `Door` (who may come in), `JoinCode` (the join code), `Router` (UPnP and finding the public address) and `Saves`
  (writing files safely, and slot 1's token).
- `Looks` cleans up what a person looks like and their name. Anything typed or received goes through `Looks.clean()`.
- `SteamApp` is the only place that names GodotSteam's `Steam` class. `SteamWire`, `Discord` and `DiscordWire` show what
  you're doing to friends on Steam and Discord. `Updates` asks GitHub once a run whether there's a newer release.

### `rules/`: what's true on every PC

Mostly static functions and data, the same on every PC. Both the host's world and every PC's view use them.

- `Things` says what everything is: goods, tools, what grows, and what can be built. Names in it are never changed once a
  save could have them.
- `Plot` is the shape of the land. `Edges` names the places a wall or floor piece can go. `Bag` and `Carry` handle hotbars,
  backpacks and storage slots.
- `Places` is everywhere a person can be, a row each: the stop, Wal's cab, town and the mine. A person's `where` says
  which. Each has its own spot on the host's map, far from the rest, and its own list of what can be done there.
- `Seasons` says what season a day's in, how the date's written, and what can be planted then. The day itself is still
  one number that counts up from 1. `state.seasons_from` is the first day with seasons: 1 on new land, and the morning
  after it's opened for a save from before them, so rain that's already fallen stays as it was.
- Some rules work things out instead of saving or sending them. `Weather` comes from the land's number, the day and the
  season.
  `LaneMap` and `CarParkRoute` come from the roads and car spaces. `Kinds` and `Names` come from a stranger's number.
- `Known` keeps the kind and look of everyone we've met, in `state.known`, so they stay as they were.
- **Who comes back.** `FamiliarFaces` has the rules and `state.faces`: what each one drives, who they know and for what, what
  they've had and when they're due. On the host `Regulars` (`home.comers`) puts one in place of a new car that already wanted the
  same thing (`take_place`), so what the stop earns doesn't change, and settles who's remembered as each customer leaves (`left`).
  `state.last_on` is when each player last played, in real seconds, and `state.missed` what people had of theirs since, which
  `MissedCard` shows them when they join. `Faces` is something else: it draws people's portraits.
- **Nadine**, the first regular with a story. `Nadine` has the rules, `state.nadine` and her page, and `NadineLines` every word she says.
  On the host `NadineVisits` (`home.nadine`) puts her in place of a new car that wanted food (`take`), decides once she's paid whether there's a
  step to tell (`paid`), and counts a step as told by the line it's reached, whoever's near (`said`). She always has the same number,
  `Nadine.ID`, so anything that treats customers alike has to leave her out. `NadinesPage` draws the page.
- `Zones`, `Storing`, `Stocking`, `Parking`, `Roofs`, `Strings`, `Tops`, `Hung` and `Garden` are the rules for those
  systems. `Paddocks` is fields, called that because the view's `Fields` draws the soil. `Shifting` is planned moves.
- **Selling.** A till is a counter, a bell or an honesty box, and what it sells is its build's `till` (`Tills`). Only
  what's been `Discovered` can go on it. `Wanting` is who wants what, `MealOrders` the orders taken at a till that only
  takes orders, and `Rest` what makes a good seat.
- **What people say.** Every line sits in a list with what has to be true for it to be said, as a few words: `"night dry campfire"`.
  `TrueNow` knows the words, works out what's true at a spot (`facts`) and is the only check (`fits`), whoever's speaking. Something
  new to go by, such as a season, is a word in its `KNOWS` and a line in `facts`. `Said` keeps what's been said lately in `state.said`, for
  the whole crew and in the save, and picks something else (`choose`). The lines are in `CustomerLines`, `StaffLines`, `SeatLines`,
  `PhoneLines`, `TownTalk`, `CabLines`, `CallOuts` and `Whose`. `TalkLines` and `StoryLines` are longer talks with whoever's sitting, put
  together by `RestTalk`. To add a line, put it in the list with the right words beside it, or `""` if it's true any time. Never explain the
  town's or the mine's story in one. Three keep their own time instead of the crew's memory: the farmer's errand (`Farmer`), what people
  let on about the mine and scrap (`Passerby`), and the shopkeepers' hellos, which each PC remembers until it's closed.
- **Food.** `Dishes` is every dish, and where it's made (a prep table or a fryer). `Frying`, `Baking` and `Pastries` work out how a batch is going from
  when it went in, so nothing is sent while it cooks. `Ages` is when food goes off, `Hot` how long it stays hot, and
  `Bin` what's thrown out. A stack can hold lots of different ages and makers, each with its own stamp (`Bag.STAMP`).
  `Plates` is what's in someone's hands: one record a plate, the same for players and staff.
- **Food and the year.** A dish is off a till while something in it can't be planted and we've none (`Tills.still_on`), whether it's there by
  name or by Every dish, and nothing's changed on the list. Every dish also stops at what the zone's fridges can keep (`Tills.dishes_now`).
  `Wanting` leans to what suits the season (`Seasons.now`). `RunningLow` finds what the menus and the oven are about to run out of that
  can't be planted for a while, and the morning card offers one order for it, or to leave it (the `nearly_out` request, `state.left_out`). An order's only ever for what pays for itself.
  `Discovered.held` is what counts as here, staff's arms and the fryers too: `state.in_arms`, set by the host from `Staff.in_arms`, never saved.
- **Christmas.** `Christmas` (rules) has all of it, in `state.christmas`: when it's on (`is_on`), the presents, the late one a crew can call, how far
  through the fireworks it is (`fireworks`), and the year's tally for New Year's morning, which `note` keeps from the changes everybody hears.
  Presents belong to the land, not to a tree, so any finished tree or the mailbox opens them. `Gifts` (sim) checks what's asked. What a present
  held is as fresh as when it was wrapped (`Christmas.unwrapped`), unless whoever wrapped it takes it back. The town's own come from
  `town_leaves`, which `had` keeps to one a year for each player, however late they turn up. Things only sold for part of the year are in `Pages.ONLY_IN` on the phone,
  and `TownStock.CHRISTMAS` at Bert's. Pies with no filling to pick are `Pastries.MINCE`; ask `Pastries.is_a_bake`, not `is_pastry`, for
  anything off a tray.
- `FireDanger` (rules) says how bad the fire danger is each day, from the land's number, the day and its weather, so nothing's sent. The sign
  (`FireSign`), the haze (`SkyLight.haze`, and `PixelScreen.wash` over the whole picture), the words over the sign, the calendar and Spring's morning card all ask it, and all of them go with the host's
  switch (`state.fire`, on the Players page). Anything new about fire has to ask `FireDanger.is_on` too.
- **Whose it is.** Food, bread and crops carry `by`, the id of whoever made or planted them, and nothing when nobody
  knows. `Whose` turns names into ids and back: a player's id, or `staff:` and a name. A player's id is their person's
  `whose`. It isn't always the `player` the size of the crew is counted by, as whoever hosts shares the first host's points.
  `state.played_as` is the character each player played last, and `state.was_player` leads ids that have changed to the
  ones they are now. `Whose` also has what drivers say to thank someone. Two makers' food never becomes one lot under
  one name.
- **How good it is.** `Trades` has the levels, and what a player makes in a trade carries `grade` beside `by`: Plain, Good or
  Ripper, settled as it's made and never after. `state.trades` is what each player's learnt, and `state.further` the trades they're taking
  past level 5, first in front, as each after the first costs more. Till they say, they stay at 5 and what they learn waits
  (`Trades.progress`, `asks`). Care comes from the cuts (`PrepSteps.care`, sent with `prep_done`), the basket (`Frying.how_well`),
  how soon a tray came out (`Baking.how_well`), or how a crop was looked after (`Garden.care`, from `parched` and `tended` on its soil).
  A crop is whoever planted it's, whoever picks it. Staff's food and crops have none, but for an Old hand's (`Skills`). Metal has none either, as a
  Miner's grade is only in what they learn (`Miners`, see The mine).
- **Perks.** `Perks` is each trade's tree, and when its picks come. `state.perks` is what each player's picked, and the dish they've put
  their name to. `Learning` settles both when they're asked for. `TradesApp` and `PerkMap` are the app. None changes a price, a
  score or how good food is, so most of what they do is only worked out on that player's PC: `Nudges` says what's running low, when
  their basket or tray wants them, what goes off tonight and what they planted that's dry, `MorningCard.rounds` adds to a Grower's card, `OrdersList` shows who's in line, and the overlay draws the clock over
  a fryer or an oven. Low flame goes on the tray as it goes in (`Ovens`), since every PC has to know when it burns.
  Armful and long rows are the host's (`Farming.armful`, `row`): many tiles in one `garden` change, then one `tended` with `cells`.
  A name on a menu board is the host's, in `state.promo_lit`, so everyone sees the same one. A crop's goes on the road sign
  (`Promotion.sign_by`), as no board shows one.
- **Water.** Each stop has one tank. `Water.TANKS` has its sizes. `Pipes` works out what's joined to it: a pipe joins
  whatever it runs under or beside, be it the tank, a roof, a sprinkler, a tap or a sink. `state.pipes` is only the tiles that
  have one. A water bottle's drinks are the person's `sips`, not the bottle's, as a can's water is their `water`.
  `Homestead.give_bottle` gives everyone theirs once (`person.has_bottle`).
- `Mailbox` is the stop's one mailbox, where cabs and deliveries stop. It and the tank can be moved but never taken down
  (`Things.stays`).
- **Town.** `Town` is its street and shops, `TownStock` what they sell, and `Townsfolk` where its people are by the
  clock. None of it is saved but `state.town`, the facts that last.
- `Promotion` is what the road sign promotes (up to three things) and the one meal each menu board shows: what may be picked,
  which till a board is for, the words for all of it, and `lit`, which says what's on offer now and why the rest is dim.
  `state.promotes`, `state.promoted_by`, each board's `meal` and `state.promo_lit` hold it. The host's `Traffic` works
  `promo_lit` out once a second and sends it when it changes. Every PC's view only reads it.
- `Books` is the money page's days: what each thing sold took and cost, and everything else money came in or went out for.
  `state.books` is today's and the last 13. Every PC adds them up from the same changes (`sale`, `money` with its `got` or
  `spent`, `donated`, `wasted`, `morning`), so a new way to earn or spend says what kind it is, or it isn't on the page. A
  day's lines always come to its profit, which is the morning card's and the one at the top of the screen.
- `Unlocks` is what's open to build: the four chapters, the deeds and their tiers, which pay the stop points, the
  stop's tree (`NODES`) those points are put into, and the build menu's open, next and later cards. `state.open`,
  `chapter`, `deeds`, `deeds_today`, `tiers`, `nodes`, `points_used`, `chipped` and `seen` hold it, and each person's
  `player` is who plays them (a Steam ID, `local` or `pc:<code>`). Land without `open` has everything open, as tests
  have. The host's side is `Progress` in `sim/`: tiers, `chip` (many is below 0 to take some back), and `meet`, which `Session` calls as each player
  comes in. Its page is `TreeApp` on the phone, with `TreeMap` drawing the nodes and links and the − and + inside them. `PhoneAlerts` (`view/`) counts what's new
  for the red numbers on the phone and its button. The build tray's "Tree:"
  cards open it at their node.
- `Paper` is the town's paper in the mailbox: its name, the big stories that light the "!" (`BIG`, one entry each), the kinds of
  good moment, and each person's page, worked out from `state.paper` and their own `paper`. `PaperStories` has the local stories.
  The host's side is `Moments` in `sim/`, which notes the good moments from the changes going past and makes each morning's page.
- `GuideSpots` finds good free spots for what the first-days guide says to build, by the placing rules.
- `StorageReach` is what a bench, some storage or a till works with from where it stands, and how far it reaches, by the
  same rules the host goes by (`Homestead.storage_for`, `Kitchen.cooks_from`, `Kitchen.stores_for_counter`, `Tills.would_sell_from`). `Hands` marks it
  out with `ReachMarks` while one's being placed, moved or selected in build mode, and `Selection.card` says it.
- `SignLettering` is the letterings the road sign can be in (`state.sign_letters`). `SignPainter` (`view/`) draws them, as
  big as the board has room for, and in narrower or thinner letters when they don't fit. Every dot of a letter is a whole number of the screen's, so it's painted again when the
  camera zooms or turns.
- `Cold` is which food staff keep in a fridge, and the slots they leave for meals. `Harvest`, `Stocking` and `Trips` go by it. Nothing is ever moved to a fridge that whatever cooks from where it is now can't reach.
- `OldLand`, `OldRacks`, `OldShops` and `OldTanks` turn what an older save has into what there is now. See Saves below.
- `People` renames a player everywhere `state` keeps their name, field by field. See Characters below.

### `sim/`: the world, on the host

- `Homestead` (`homestead.gd`) is the world. It owns `state`, handles every request in `request()`, and makes every change
  through `change()`. Its static `apply()` is how every PC applies a change.
- It hands systems to helpers it creates in `_init`. Each runs on the host only. Any static functions in them are plain
  rules that every PC may call.
  - Building: `Carpentry`, `Shifts` (planned moves) and `Zoning`.
  - The road and customers: `Traffic`, `Crowd` (people stepping round each other), `Rescue`, `Farmer` and `Passerby`.
  - Talking: `Voices` picks every line said over someone's head, near one of us, and starts the ones nobody asked for: customers and staff
    with a word in passing, two people chatting beside each other, the townsfolk, and Wal as his cab sets off. A keeper's hello is picked
    on each PC, as only whoever walks in hears it.
  - Making and selling: `Making`, `Kitchen`, `Service` (order-only tills), `Fryers`, `Ovens` (and hand mills) and
    `Ageing`. `Thanks` hears about every sale: it says whose food goes out next, of what's as fresh, and who a driver
    thanks by name, taking turns. `Ingredients` puts one grower's
    and one baker's name on each dish as it's made (`grew` and `baked`, see `Trades.part_of`), and counts whose wheat hasn't been
    sold yet in `state.sheaves`. `Thanks` passes every sale on to `Learning`, which works out what each customer teaches and what they
    tip for good food.
  - Growing: `Farming`, `Watering` and `Fielding` (what's asked of fields).
  - Metal: `Digging`, `Scrapping`, `Furnaces`, `Anvils` and `Miners`.
  - Energy: `Energy` (`rules/energy.gd`) has every number for how work wears people out, what rest and food put back, how each night leaves them, and how much
    slower they are for it (`slowness` and `pace`, which each PC and the host both ask). `Resting` (`sim/resting.gd`) is the host's side. It counts by the
    clock, before anyone's woken by it, so naps come out right, and has it to the last bit; `state.energy` is what everyone was last told, brought up to date
    for a save. Every job calls `resting.worked` once a swing, and only when the swing did something. `state.tiring` is the host's switch, and with it off
    people are only sore, by `Energy.SORE`. `EnergyBar` (`view/screen/`) is the bar at the very bottom left, under who's here (`Main._place_people` puts that corner together, and moves the hint line off it), and the T key goes through `Main._eat_or_drink`: food first, then a tap or a sink beside me, then the tank to fill my water bottle at, then the bottle (`drink` with an id of 0).
  - Working at benches: `Benches` (`rules/benches.gd`) has the motions, speeds and what each tires you. `Benchwork` (`home.making.benches`) is the only thing on the
    host that takes anything off a bench's `left`: strokes people land, up to a top, staff there, or somebody standing by. Four times a second it tells everyone
    `left`, `pace` and `staff` for a bench when they've changed (`"do": "bench"`). `pace` and `staff` are for show and aren't saved. A place at one is in `hands_on` with
    a `piece` of `Benches.PIECE` and a `go`, a new number each time somebody takes hold, so strokes told late or twice don't count. `BenchHands`
    (`staff.bench_hands`) is staff at them. A recipe says how it's made with `motion`, or else it's hammered. `Making.has_work` is whether there's something to do, and
    `Making.is_going` whether anyone's doing it.
  - The books: `StockCosts` keeps what bought goods cost in `state.stock_costs`, and moves it along as they're cooked and made
    into things, so a sale says what it cost. Anything new that uses up, makes or sells goods calls its `turned`, `sold` or
    `wasted`, saying whether they're still there to be counted. Food that goes some other way counts as wasted that night.
  - The phone and town: `Phone`, `Orders`, `Taxi`, `TownTrade` and `Finding` (whoever's still out at 3 am is found and
    brought home).
  - People: `Staff`, `Idlers`, `Larks` (picking friends up), `Moments`, `Tutorial` and `Progress`.
- `Staff.most` is how many staff there can be: one in the first chapter, and one more each chapter up to four.
- `Skills` is what staff have learnt: hours in four areas (counter, kitchen, stock, garden), five steps, and how quick each makes them. Whatever
  gets something done tells `Staff.did`, and `Staff._learn` hands out the hours. An Old hand's food is Good if a player's in `state.showed` for
  that dish. At bedtime whoever's learnt the most is paid first (`Staff.paid_first`), and whoever
  can't be paid in full leaves. `state.unpaid` is who that'd be now, from the host.
  `StaffWorth` works out what each one makes the stop. `Doings` is what everyone's up to, in a few words.
- `Trips` walks staff through the stocking trips `Stocking` plans. `Walking` is getting about on foot round anything solid.
  `Moving` is how a stranger walks, worked out the same on every PC from their number.
- `Farmhands` waters, picks, clears and plants for staff. What to plant comes from `Planting` (rules), which works from
  the shared state alone, so every PC can ask it. Nothing's planted out of its season (`Seasons.can_plant_now`), but what's in the
  ground always finishes. A field with nothing to grow this season waits, or grows a stand-in till then (`Paddocks`). Where the harvest goes is `Harvest` (rules), which the Farming app
  asks too. `SeedOrders` works out which seeds
  are running low, on the host, into `seeds_low`: `PhoneAlerts` tells everyone and `SeedList` is the list to order from, in the Farming app.
  If staff may, it rings Dot's for them instead, but never while a pallet of theirs still stands.
  `Deliveries` (rules) says which pallets are standing, whose they are and what to call them.
- `Tutorial` is the first-days guide: its steps, each step's tasks as plain data (words, what ticks them, what to mark, a
  tip), and what's in the way. The host keeps the ticks with the step in `state.tutorial`, and a full list and a met step always
  agree. `CONTROLS` is each player's own list, kept as `knows_controls` on the person.
- `Shack.put_up` leaves a crate with the first tools and Dot's seeds in it. Whoever's first on that land starts empty-handed
  (`Homestead.arrive`). Everyone after comes with `Bag.starting_bar`, and a hoe and a can once (`state.kits`, and `has_kit` on the
  person), as those two are only made at an anvil (`Things.made_at`).
- `Pockets` is a working copy of what someone can use, so taking or giving goods either all works or changes nothing.
- `ConsoleCommands` is what the host can type in the console. It's off until it's turned on in Settings, and opens on the title screen or for
  the host. `Presets` is
  its test stops: `preset` opens a stop part way through the game, built from code, and it's never saved.

### `view/`: what each PC draws and hears

- `Main` (`main.gd`, scene `main.tscn`) is the game's scene. It passes what `Session` says to the land and the people, and
  what's pressed to my hands. It creates most of the rest.
- `Hands` is what I do: swinging tools, placing, drawing walls, taking down, using what's close. `BuildMode` is build
  mode (B). `Builder` and `Jobs` are my character's list of build jobs, on my PC only. `Drafting` draws buildings with
  the mouse. `PipeTool` draws pipes, `Selection` is what's picked out, and `MoveLooks` shows planned moves. `Keys` is
  every key and what it's set to. Ask for its actions, never for a key.
- `Folks` is the players on the land: mine walks with the keys, and the others go where `Session` says. `Builds`,
  `Land`, `Houses`, `WildLand` and `Fields` draw what's there. `Highway` draws who's on the road and who's shopping.
  `Person`, `PersonLook` and `Moves` are what a person looks like and how they move. `RoofLook`, `RoofCover` and
  `Gutters` are roofs and where the rain runs off them. `PipesLook` shows pipes through the ground while they're being
  drawn. `CarParkLook` makes the pictures `ground.gdshader` paints roads into the ground from. `PixelScreen` and `Iso`
  are the camera and the pixel look.
- `SeasonLook` is what the land looks like on each day of the year: the grass, wildflowers, wattle, jacarandas, mist and
  cicadas. It's worked out from the day and `Seasons.began`, so nothing's sent or saved, and land with no seasons gets `TODAY`, the look from
  before there were any. `Main._show_season()` hands it to every shader at once when the day turns, as the `season_` globals in
  `project.godot`. `season.gdshaderinc` reads them. A new shader that draws grass calls its `grass_today()`, not colours of its own, and one
  for plants calls `in_season()`. The ground turns a growing share of patches each morning, so each spot is one season's colours or the
  next's, never a mix. A wattle's all gold or all green, as a few gold tufts on a green one look like fruit. The finish only has so many colours, so look at a changed green in the game: a small step can
  land on orange or near black. Cream marks on the ground are lost on straw, so `corners.gdshader` gives them a dark edge while `is_straw()`.
- `Wind` (rules) says which way it's blowing and how hard at any hour. It's worked out from the land's number, the day and the weather, so
  every PC has the same and nothing's sent or saved. `Breeze` eases to it, hands it to every shader as the `wind` global, and leans the smoke.
  `wind.gdshaderinc` has the gusts and the bending. The clock in `wind.w` can run for hours, so only ever multiply it by something that never
  changes: times a gust's strength, everything shakes. `Breeze.gust_at` is the same sum in GDScript, so change both together. `LandSounds` asks `Breeze` too, so what you hear is the gust you see.
- `Blades` makes grass, weeds and flowers, and `blades.gdshader` turns each blade to the camera, so nothing outlines or hides behind them, and
  a picked one gets the square mark. A plant's length is how much taller than wide it's drawn. `Growing` (rules) keeps the day new grass came up
  in `state.sprouted` and forgets it once it's full length, and only `WildLand` looks at it. `Turf` is the short grass on open ground, which is
  only drawn: whatever covers ground or clears it has to tell `Turf.changed()` which cells, or it comes up through it. Grass is drawn short beside
  goods on the ground (`WildLand.keep_short`), or it'd hide them.
- `Trodden` is the picture of where grass has been walked on, a square of ground round the middle of the view, and `BlownLeaves` the leaves and
  streaks. Whoever walks has to be in `walkers()` in `Folks`, `Highway` or `TownFolk`, and a tree that sheds in `trees_near()`.
- Grass and wind in Settings is `Breeze.choice`. Less and Still leave out half the blades (`Blades.spare`), the trees' loose leaves
  (`WildLook.spare`) and the short grass, and on Still nothing moves. A PC with no graphics card of its own starts on Less.
- `Mist` is winter's early morning mist, gone by 8 am. Nearly all of it lies flat on the ground, under marks, string, sprouts and dropped
  goods, and it's thin on bitumen and beds. `SkyLight` makes summer days hazy and winter ones crisp, and rain in the wet less dark, but never
  touches dawn, dusk or night, which are the same all year. The town's jacarandas are `TownGround.JACARANDAS`, two of the street's gums, and a few in the bush.
- `ChristmasLook` draws the tree, what's under it, wreaths and tinsel. `TownGround.dress_up()` puts up the street's lights and tree, `TownFolk`
  its hats (the `santa` hat isn't in anyone's choices), and `Fireworks` the rockets, which stay put on the screen while the land scrolls under them.
- `GuideCard` (`panels/`) shows the guide's list in the top left, and watches for the controls being tried. `GuideMarks`
  (`screen/`) points out the next task: an arrow, a patch of ground or a pulse round a button. `KeyWords` writes sentences with
  key caps in them. Both also show deliveries waiting to be collected, guide or no guide.
- `DeedsCard` (`panels/`) takes the guide's place once it's over: the next deed for each branch, nearest done first
  (`TreeApp.nearest`), and the points the stop has to spend. Hiding it is kept in `ViewSettings`.
- `ServePulse` is the warm edge that breathes round what takes the food in my hands: the counter or bell it's ordered at, or whoever's
  waiting for it. `ServePulse.wanted()` says which, by the host's own rule for a plate (`Service.in_hand`), so a new way to hand food
  over goes in there too. It's drawn by `serve_fill.gdshader` and `serve_edge.gdshader`, put over the thing's own shapes.
- `BigMap` (`screen/`) is the map on M, at the stop, in town and in the mine. At the stop and in town it's the world
  itself: `PixelScreen.look_from_above()` points the game's camera straight down, and `Main._show_for_map()` has it a
  clear midday with the roofs on or off. All of that is worked out from `map.shows_world()` every frame and at once on
  opening and closing, so it can't be left behind. Never change the world for the map any other way. `MapMarks` puts
  everyone's place and name and the names of places on top, clear of whatever `Main._boxes_over_map()` says is over the
  map. A new box on the screen goes in there. `MineMap` paints the mine's (see The mine). `Main._draw_whole_place()`
  draws all of a place once while nobody can see it, so the map opens without a hitch.
- `MapView` is what `StorageMap`, `FieldMap` and `ParkingMap` on the phone are made from. Their ground is `StopPicture`
  (`screen/`), a still of the stop as the M map shows it with the roofs off, and a faint grid of the tiles goes over it. In
  town and the mine, where the stop isn't drawn, they show the older flat plan instead, so both have to stay right.
  `Main._take_stop_picture()` dresses the world for a clear midday with nobody about, has `PixelScreen.take_from_above()`
  draw it, and puts the world back, all inside one frame. Whatever it changes, it must put back itself. A tile is always
  whole dots (`MapView.whole_dots`), so the still's as chunky as the world. It's taken as a map opens or zooms, and two
  seconds after a change in `IN_PICTURE` or to the soil. A kind of change that shows on the ground has to be in there, and
  what's only there at night or in the rain goes on `StopPicture.NOT_AT_MIDDAY`'s layer.
- The Farming app (`FarmingApp`) is the Storage app's Zones tab with fields in the zones' place: `FieldMap` is `StorageMap` and
  `FieldsSide` is `ZonesSide`, each with a few functions of its own. A change to how zones are painted, named or deleted changes
  fields too. What it says of a field (what it gives, what's in its way) is in `FieldNotes` (`rules/`).
- The Calendar app (`CalendarApp`, with `CalendarGrid` drawing the days) shows one season at a time. What's on every year is a plain
  list in `Happenings` (`rules/`): add a line there and it's on the calendar. Deliveries come from `state.orders`, what can be planted
  from `Seasons.crops_in` and `FieldNotes.open_crops`, and tomorrow's weather and what'll be ripe only go in for a Grower with Paddock
  rounds (`CalendarApp.does_rounds`). It says nothing of either to anyone else. It only works anything out again when the day turns, a
  delivery's words would change, or one of the changes in `HEARS` comes by. A new thing on it that changes otherwise goes in there.
- The strips along the bottom are work done by hand: `PrepStrip`, `MillStrip`, `ScrapStrip`, `FurnaceStrip`,
  `AnvilStrip`, `WedgeStrip` and `BenchStrip`, each with a board or steps of its own. `BenchBoard` has all three ways of working at a bench, and draws whatever's being made.
- `Around` (`around/`) is everything around playing: the title, hosting and joining, the Esc menu, notices and news.
- Other folders: `screen/` (HUD, build tray, map), `panels/` (storage, crafting, the paper, the tank, `phone/` for the
  phone and its apps, and `business/` for the Business page on Y, where `MoneyTab` and `MoneyGraph` show the `Books`), `town/` (the street, its people, Wal's cab and
  buying), `mine/`, `title/`, `creator/` (making a character), `talk/` (conversations), `arrival/` (the first minute on
  new land) and `radio/` (the internet radio, including the AAC decoder under the MPL 2.0).
- `Music` and `Sounds` play the songs and the sounds. `AudioFiles` opens the files, and says which are missing.
  "The Journey" (Outback Journey) is kept for the land at its wildest: it opens about two storms in three, every day that
  blows hard (`Wind.blows_hard`) and one ordinary day in six, and plays right through once. The owner wants it for fires and floods too, as
  they're built.

### The rest

- `tests/`: the test runners `run.gd` and `all.gd`, the tests (`test_*.gd`), and what they share: `helper.gd` for land
  tests, ready-made land (`kitchen_land.gd` and the other `*_land.gd` files), `build_main.gd` for tests that open a
  whole `Main`, `playing_together.gd` for more than one PC, and pretend Steam and Discord (`fake_*.gd`).
  `bench_people.gd` is a speed bench, not a test, and the runner skips it.
- `tools/`: scripts run by hand. `make_icons.gd`, `make_splash.gd` and `make_license.gd` make the icon, the splash and the
  license file. `build.ps1` builds the folder and zip people download. `steam_check.gd` checks the game against the real Steam. `steam_rich_presence.vdf` is the wording Steam shows
  friends. `trailer/` makes the trailer, and has its own `README.md`.
- `addons/godotsteam/`: the GodotSteam add-on, Windows DLLs only. The game runs without it, just without Steam.
- `music/` and `sounds/`: the `.ogg` files the game plays. The sounds are made by `sounds/make-sounds.py` and
  `sounds/rain-sounds.py` in the project's top folder. The songs are the owner's. Their originals and sketches are kept
  outside git, and `music/ready/make-loops.py` makes looping copies of some of them.
- The export leaves out `tests/`, `tools/`, `dist/` and `*.md` (see `export_presets.cfg`). It leaves out `music/` and `sounds/`
  too: `tools/build.ps1` puts them beside `Tallowwood.exe` as open folders, and `AudioFiles` opens them from there. Open a
  song or sound with `AudioFiles.open()`, never `load()`, which won't find it in the real game.

## Where the state lives

`Homestead.state` is one dictionary. On the host, `Session.state` is the same dictionary. On everyone else's PC it's a copy
that arrived when they joined and changes only through `Homestead.apply()`. The comment above `var state` in
`homestead.gd` describes it. The main fields:

- `number` (the land's random number), `day`, `hour`, `money`, `place_name`, `plot_size`, `awaits_start`, `report`.
- `wild` (`{cell: what}`: trees, rocks, grass) and `dents` (hits so far).
- `builds` (`{id: build}`). A build is `{what, cell, turn, left, ...}`, where `left` is how many more hammer hits finish
  it. `next_id` numbers builds, planned builds, orders and strings of lights together.
- `people` (`{name: {look, bar, pack, asleep, here, where, ...}}`). Anyone who's ever been here stays in it, with `here`
  false while away.
- Buildings: `floors`, `walls`, `plans` (pieces only drawn so far) and `roofs`. Planned builds are in `wanted`, and
  planned moves in `moves`.
- `staff` (`{name: {look, job, post, skill, ...}}`: who we've hired, what they do and what they've learnt), `showed` (`{dish: [player ids]}`:
  who's made a Good one of each), `known`, `contacts` (whose numbers each
  player has) and `phone` (today's calls).
- `work` (crafting), `orders`, `soil`, `pipes`, `zones`, `kept_out`, `keeps`, `strings`, `no_parking`, `stop_lines`.
- `cook_clock` (what cooking and metal go by), `prepping` and `hands_on` (who's working at what), `meal_orders` and
  `discovered`.
- `town`, `taxi`, `paper`, and what's been done with the `farmer`, the `passerby` and `nadine`. What's open is under `Unlocks`
  above.
- `books` (each day's money, for Y's Money page) and `stock_costs` (what the bought goods cost).
- `fields` (what staff plant where), `used_up` (crops used on each of the last three days), `orders_seeds` (whether staff
  order seeds without asking) and `seeds_low`.
- `mine`: the hill, its layers, and everything that's been found, built and done in it. See The mine below.

**Host only:** `Session.world` and all its helpers. Also `world.today` (what today has come to, for the evening report),
where each person stands (`Homestead._spots`), the traffic itself, who's connected (`Session._peer_of`), each player's
token (`Session._tokens`), the door's password and key, and saving.

**On every PC:** `Session.state`, `Session.me`, everything in `rules/`, and the whole of `view/`. The traffic reaches
other PCs as a packed list several times a second, not as changes. One thing runs on its own on a joiner's PC:
`Making.run_down()` counts crafting timers down between the host's messages (`Session._step_player`), a bench's at the `pace` it was last said to be going.

Change `state` only through `Homestead.change()` on the host. A change made by hand is never sent, so the PCs drift
apart. `apply()` also clears some static caches, such as `LaneMap.changed()`, `Pipes.changed()`, `Parking.builds_changed()` and
`Zones.builds_changed()`, which a hand edit leaves stale. A `build` change only calls `Parking.builds_changed()` when it
changes which tiles the build's on.

## One action, end to end: build mode

This follows a click in build mode, from the mouse to every PC's screen.

**1. Opening build mode.** B reaches `Main`'s key handler, which calls `build_mode.toggle()`. `BuildMode.open()` sets
`hands.in_build`, shows the `BuildTray`, and picks the Place tool. Your character walks over and builds what you put
down, and what can't be built yet waits as a plan. The first time it opens after you join, `worker.take_up()` puts your
own unfinished plans back on your jobs.

**2. Picking.** `Main` connects the tray's signals to `BuildMode`, so a tray card calls `BuildMode.pick(what, is_piece)`.
That calls `hands.start_placing(what)`, `start_drawing()` for walls and floors, or `start_hanging()` for string lights.
`PieceKinds` says what shares a card: each wall, floor and window shape, and gravel and asphalt roads. Tab goes to the next kind.
With nothing picked from the tray, a click selects instead (`Hands._step_select()`). A drag from something built, or from
what's selected, plans a move, and a drag from the ground, a floor or a path selects a box. Shift always draws a box.
With Roof picked, a click on a building puts its `RoofCard` just above the tray, where Pipes has its `PipeCard`. Neither is
`Main.panel`, so the land still takes clicks beside them.

**3. The click.** `Main._process` calls `hands.step()` every frame, and `Main._hear_mouse` passes the left button to
`hands.press()`. `Hands.step()` sends each mode to its own step.

- Placing: `Hands._step_placing()` works out why it can't go there with `why_not()`. That uses the same static checks
  the host uses, such as `Homestead.why_not_there()` and `Homestead.can_afford()`, so the ghost and the note are right
  before anything is sent. In build mode a placement is a plan (`would_plan()`, `_plans_from_afar()`), so a click sends
  `Session.ask("want", _to)`. It first tells `worker` (the `Builder`) to expect the plan, so it becomes a job. The
  exception is a radio or bell on a table or window ledge, which sends `place` straight away. A road is dragged out, and
  goes as `place_these`.
- Taking down: Del (the `delete_picked` action) or the selection card's button calls `Hands.delete_selection()`, which
  runs `Selection.to_clear()` on what's selected. That cancels plans at once and adds `Jobs.TAKE_DOWN` jobs for the rest.
- Other things work the same way. Walls and floors are drawn by `Drafting`, which sends `plan` or `plan_these`, and
  `Builder` then sends `build_piece`. A drag that moves things sends `plan_move`, and `Builder` sends `work_move` as it
  swings. String lights send `hang`.

**4. Jobs.** `Builder` walks my character into reach and swings the hammer. As each blow lands,
`Builder._ask()` sends the request for that job, with the tag `"job:<serial>"`. A planned build sends `start`, a half
built one `hammer`, and a take-down `take_down`. Once a planned build appears on the land, `Jobs.prune()` turns its job
into a `FINISH` job, which sends `hammer`. A job that can't be done now waits, and is tried again after all the rest:

- as soon as something changes within `Jobs.NEAR` tiles of it (`Builder._changed_tiles()`);
- every 3 seconds, if it's only waiting on someone standing there, a parked car or someone carrying it, which
  `Jobs.land_why()` sees from here;
- after 3, 6, 12 and then every 24 seconds for the rest of what's seen from here, starting again when a job's done;
- after 3 seconds, then twice as long each time up to 90, if my character walked there and the host turned it down
  (`Jobs.turned_down()`), each job on its own;
- when what I'm carrying or what's in storage near it changes, if it's short of something. One I had no room for waits till
  what it gives back would fit (`Jobs.has_room()`), and still goes last.

Only what can never change (`Jobs._FOR_GOOD`) waits till build mode's opened again. Parked cars count when finding a way,
so what's behind them is left till last too, and then `Builder` tries once to squeeze past, and again only once a car near
it has gone. A long way is planned over a few frames (`Route.Planning`), so it never holds one up.

**5. The request.** `Session.ask(action, args, tag)`:

- On the host it calls `world.request(me, action, args)` straight away and emits `answered`.
- On anyone else's PC it checks the message with `Messages.fits()`, then sends a `request` message
  `{action, args, tag}` to the host. It returns false if it couldn't be sent at all.

**6. The host checks it.** The host's `Link` checks the message's kind, size and rate, then `Session._hear_player()`
calls `world.request(player, action, args)` and sends back an `answer` `{action, why, tag}`. In `Homestead._request()`:

- Someone who isn't here gets `NONSENSE`. A few actions then work whatever's going on, such as `hands_off`, `chip` and
  `guide_skip`. After those, so does someone asleep or knocked out, and everyone while someone's being found.
  `Places.why_not()` refuses what can't be done where they are, in town for one. Before the day starts, only a few
  actions work (`BEFORE_THE_DAY`).
- The mine's own actions (`Digging.ACTIONS`) go to `Digging.request()`.
- A `match` on the action checks every argument's type, with `_are()` or in the helper the request is handed to (as for
  `zone`, `heading`, and parts of `place_these` and `unplan`). Wrong types get `NONSENSE`.
- `want` goes to `Carpentry.want()`: it checks the place, clashes with other plans and how many plans you have.
- `start` goes to `Carpentry.start()`. If the plan's gone, it returns `""`. It checks you're in reach (`REACH` plus
  `REACH_SLACK`, with no wall in the way) and that you could pay, using a working copy of your goods that it never keeps.
  A blow that comes too soon (`is_too_soon`) returns `""`. Then it calls `request(name, "place", want)`.
- `Homestead._place()` checks again: reach (`BUILD_REACH` plus `REACH_SLACK`), the place, whether a planned move has it,
  and the cost. For anything that wasn't planned, it also checks that it's been opened (`Unlocks.is_open`). It pays with
  `_pay()`, then `_put_up()` gives the build a new id from `next_id` and removes any plans it clashes with, its own plan
  included.
- `take_down` goes to `Homestead._take_down()`: it checks the build is there and may be taken down, nobody else is
  carrying it, it isn't in a planned move, it's in reach, nothing's parked on it and it's empty. Then it gives back what
  it cost.

Each returns `""` if nothing was wrong, or a short reason why not, like `TOO_FAR`. `""` doesn't mean the thing was done:
a blow that came too soon, `hammer` on a finished build, `chat_over` and `said` all return `""` too. That's why `Builder`
reads the land to see what's done.

**7. The answer.** `Session.answered` always fires before the `changed` that the request caused. On the host's own PC,
`ask()` answers at once, and the changes go out on the next step. For a joiner, the host sends the answer while
`link.step()` is handling the request, before `_tell_changes()` sends the changes. So never read the result from `state`
in an answer handler. The tag isn't passed with the signal: read it from `Session.answer_tag`. `Main` sends answers tagged
`job:` to `worker.hear()`. Others go to `hands.hear_answer(why)`, which shows the reason.

**8. The change.** Everything that happens goes through `Homestead.change()`. It applies the change to the host's
`state` with `apply()`, keeps a copy to send, and lets zones follow builds. A change is a plain dictionary with `do` saying
what kind. For example:

- `{"do": "wanted", "id": 12, "want": {...}}` adds a plan, and `"want": null` removes it.
- `{"do": "build", "id": 12, "build": {...}}` puts up or changes a build, and `"build": null` takes it away.
- Some changes are only news and alter nothing, like `placed` and `removed`, so everyone hears who did what.

**9. Sending it.** Each frame, `Session._step_host()` ticks the world, then `_tell_changes()` takes the waiting changes
with `world.take_changes()`. It sends them to everyone in `changes` messages, up to 100 at a time, and emits
`Session.changed` for each on the host.

**10. Every PC hears it.** On anyone else's PC, `Session._hear_host()` gets `changes`, applies each with
`Homestead.apply(state, change)`, then emits `Session.changed`. So when `changed` fires, `state` already has the change, on
every PC. `Main._on_changed()` passes it on: `_builds.change(id)` redraws a build, and
`worker.heard()` lets my jobs see what's done. Other panels listen to `Session.changed` themselves, and the map looks at
`state` a few times a second while it's open.

### Adding a request

1. Add the action to the `match` in `Homestead._request()`, checking its arguments with `_are()`.
2. Its helper returns `""` or a reason why not.
3. It makes what happens with `change({"do": ...})`.
4. Add a case for that `do` to `Homestead.apply()`, unless it's only news.
5. Show it in `Main._on_changed()` or in a listener of `Session.changed`.
6. A new `state` field needs a default in `Homestead.start()`, a `get_or_add` or `fill_in` for older saves, and maybe a
   `SAVE_FORMAT` bump (see below).

## Saves

**Where:** in Godot's `user://` folder. `project.godot` names it `Godot/app_userdata/Plan Ahead`, so on Windows that's
`%APPDATA%\Godot\app_userdata\Plan Ahead\`. The old name stays so saves don't move when the game is renamed (see
`Brand`).

**What's in the folder:**

- `land_<time>.save`: one file per land.
- `earlier/`: the last 3 mornings of each land, kept in case an evening goes wrong, and copies of saves that couldn't be
  opened (`_unopened_`). `earlier/older/` holds mornings from before a format change.
- `characters`: the characters made on the title screen (see below). `token`: the secret of this PC's first character
  (slot 1), kept so old saves and friends' games still know them. `door`: the password and join-code key
  this PC uses when it hosts. `connection_test.cfg`: what was last typed to join, such as the
  address and password.
- Settings: `view.cfg`, `ui_size.cfg`, `keys.cfg`, `all.json`, `music.json`, `night.json`, `radio.json` and
  `sounds.json`.

A second copy on one PC, started with `-- --copy=2`, moves `Session.folder` to `user://copy_2/` (`Main._start_from`).
That moves the saves, `characters`, `token`, `door` and `connection_test.cfg`. The settings files stay in `user://`, shared by every
copy.

**How it's written:** `Saves.write()` stores the dictionary with Godot's `store_var`, to a `.new` file first, then swaps
it in only if it's whole. So a crash leaves the old save or the new one, never half of one. Only the host saves: every 2
minutes, as a new day starts, and when it leaves. A failed save tries again after 10 seconds.

**What's in a save:** `Session.save()` writes `world.saved()` plus a few fields:

- `state` (a deep copy of all of it, with anything staff are carrying put back and the mine's hill squeezed) and
  `today`.
- `format` (`SAVE_FORMAT`), `saved_at`, `tokens` (`{name: token}`) and `places` (where everyone was).

**What doesn't last:** the traffic lives in `Traffic`, not in `state`, so it isn't saved. Some of `state` is saved but
cleared when the save is opened (`Homestead._init`): `visitors_on`, `in_spaces`, `heading`, `carrying`, `rest_open`,
`applicant`, `prepping`, `hands_on`, `meal_orders`, `taxi`, `finding`, builds' `ticket`, `waiting` and `served_by`, and
the mine's swings, cart ride and borrowed pickaxes. Everyone opens at the stop, wherever they were. The weather isn't
saved: it's worked out from the land's number and the day. The exception is weather the host forces from the console,
which is kept in `state.forced_weather` and lasts until the morning.

**The format number.** `Session.SAVE_FORMAT` is 11 now, and `Session.OPENS` is 1 to 11. What each added: 2 buildings, 3
the bigger land, 4 shop zones, 5 a mine with no edge, 6 deposits in it, 7 the rocks across its way in, 8 one tank for
the whole stop and pipes, 9 the mine's layers, with iron and coal, 10 the seasons'
crops and dishes, 11 one lot of research points for the whole stop. Bump it when an older version would misread a save
from this one, and add the new number to `OPENS`. A save is always written in the current format, so once a newer
version saves it, older versions can't open it. When a save from an older format is opened, its kept mornings move to
`earlier/older/` (`_put_mornings_away`), so an older game that can't open the save doesn't carry on from one of them.

**Which versions open which saves,** from the releases:

| Version | Writes | Opens |
| --- | --- | --- |
| 0.1.0 | 1 | 1 |
| 0.3.0 to 0.4.1 | 2 | 1, 2 |
| 0.4.2 to 0.5.0 | 3 | 1 to 3 |
| 0.6.0 to 0.11.0 | 4 | 1 to 4 |
| 0.12.0 to 0.16.0 | 7 | 1 to 7 |
| 0.17.0 | 9 | 1 to 9 |
| 0.18.0 | 11 | 1 to 11 |

0.4.2 has no tag. Its release commit is `31be52f`. Tags up to 0.5.0 have `game/` as their top folder, so paths in them have no
`game/` in front: `git show v0.5.0:net/session.gd`. Later ones hold the whole project: `git show v0.6.0:game/net/session.gd`.

**Opening a save.** `Session.saves()` lists them and checks each with `_is_usable()`: the right fields and types, a known
format, and known goods and builds. A save that fails falls back to its latest usable morning, and if there's none it's
skipped. Then `Session.host()` calls `OldLand.grow()` on land from before 0.4.2. What's there (and where everyone stood)
moves along the road to the middle, and new land goes on at both ends of the road and at the back. `Homestead._init` then
fills in whatever older saves lack:

- Empty fields that are missing get `{}`.
- Most systems have a `drop_bad` function (`Zones`, `Parking`, `Unlocks`, `MineState` and so on) that drops what no
  longer makes sense. A new system's goes in `_init` with the rest.
- Others turn old data into new: `Strings.convert_old`, `Known.fill_old`, `Zones.from_old`. `OldRacks` turns wood racks into stockpiles, `OldShops` gives tills their own lists, and
  `OldTanks` makes one tank of however many there were, with pipes to all that worked.
- `Session.host()` then runs `Unlocks.for_old` and `Discovered.for_old` on a save without them, if `Session.locks` is on.
  A test that only makes a `Homestead` doesn't get those.
- `fill_in` functions add what's missing, such as `Carry.fill_in` for a backpack and `Watering.fill_in` for a can's
  water.
- A stop with no tank or no mailbox gets one where there's room (`Homestead.missing_tank`, `Mailbox.missing`). If
  there's none, it's tried again each morning.

## The mine

Wal's cab goes to Hollow Hill from the start, and the stop's first ride is free (`Taxi.fare`). It's a place of its own, as town is (`Places`): it has its own
cells, which `Mine.to_local` and `Mine.to_sim` turn to and from the land's.

- `Mine` (`rules/mine.gd`) is where everything is: the yard, the track, the mouth and the first tunnels.
  It also keeps the hill I'm in now, and answers for it: `is_floor`, `is_rock`, `can_dig`, `clear_line`, `blocked` and `way_out`.
- `Hill` (`rules/hill.gd`) is the rock, a byte a tile: floor, rock, crumbly, hard, coal, a hollow or a cavern nobody's
  broken into, or part of a deposit. It goes on for `FURTHEST` (4,096) tiles left, right and back, so it's made in
  blocks of 64 by 64, and only `Hill` knows about those. `state.mine.hill` is `{block: its rock}`. Everything else goes
  by cells, which are below 0 to the left and further back.
- The host makes a block from `state.mine.number` and the block's place once someone's within `Digging.MADE_WITHIN` of it, one at a
  time on another thread, and sends it to everyone. Nobody else makes any. Until then it reads as plain rock. Blocks are saved whole and squeezed, so a change to
  how they're made never touches one somebody's been near. `mine fresh` in the console starts a new hill.
- `Layers` (`rules/layers.gd`) is how the rock changes further in: `OLD`, the brown rock, then `RUST`, The Rust, from
  about 220 tiles out. `state.mine.layers` is a byte a tile, made once with its block, sent and saved. Iron turns up
  from `IRON_FROM` tiles out and coal seams from `COAL_FROM`. `Layers.bring_over` gives an older hill its layers, and
  only changes rock nobody's uncovered.
- `Picks` (`rules/picks.gd`) is how good each pickaxe is and what a swing's worth. A tile takes `WHOLE`, everyone's
  swings together. The Rust takes an iron pickaxe, but any pickaxe digs coal.
- **The way in starts blocked.** The mouth's three tiles are `Hill.FALLEN`, which is rock to everything but `FallenLook`
  and `HillLook`. The first few swings at one need bronze, and from `Picks.CRACKED` on any pickaxe will do.
  `MineState.is_open` is the one thing that says the mine's open: all three are floor. Loading leaves them as they were,
  but for swings, which aren't saved. `mine open` in the console clears them and `mine fresh` puts them back.
- `state.mine.opened` is set as the last rock goes and kept for good, so a hill that can't be read opens with its way in clear. The rocks spill over
  the yard tile in front of each (`Mine.is_spill`), which is solid while its rock's there, and `Mine.takes_up` is what a reach is measured to.
- `Miners` (`sim/miners.gd`) is whose ore is whose, as a count and not on the lumps. `state.miners` has what each player's dug that hasn't been
  poured yet, by how good the split was and whether it teaches double, both settled as they dig. A pot remembers how much ore went in it
  (`pot.ore`), and as each bar or tool's poured, `melted` takes that many off the counts, a lump each in turn, oldest first, and teaches
  whoever dug them. A thunder egg does the same as it sells. The Miner's perks are here too: what plans are short of, sending ore up from a
  landing's cart, the tally, and `mark` on a build.
- `NextSteps` is what the Taxi page says to do about the rocks. The host ticks steps off in `state.mine.done`. Only `metal` comes undone, if the copper's
  gone before a pickaxe is poured. `NextSteps.wants_pickaxe` is why a furnace doesn't pick bars that'd use that copper up.
- `Taxi._tell_of_mine` has Wal mention the mine once to each player on a ride to town (a person's `heard_of_mine`), while the first ride's still free.
- `Metals` (`state.mine.metals`) is what the stop's brought home. The first iron opens the iron pickaxe, and all that
  making one takes, whatever's been researched. `IronSteps` is the Taxi page's steps for it.
- `CrewHook` is the hook by the mouth. It lends a friend's better pickaxe while they're away. Outgrown ones hung
  there (`state.mine.spare`) are for anyone to take and keep. `state.mine.hook` is only who's borrowed whose. `Digging.let_go` and
  `look_at_hook` put it back, and it's never kept on loading.
- `Landings` are decks people build in the tunnels, where the ore cart stops (`CartPanel` asks where to). `Winding` is
  the old winding house, somewhere in The Rust, which everyone turns together. Once it's lit the cart stops there too.
  `CoalCart` is the cart everyone fills at a seam, and everyone who helped gets the same out of it.
- `WalScene` is what Wal says on somebody's first trip, on their own screen only. The host hears `mine_told` once it's over, and a person's
  `knows_mine` is saved. The first time, `state.mine.heard` goes on for the whole stop, for good, and until then Copper can't be researched
  (`after_mine` in `Unlocks.NODES`, asked through `MineState.has_heard`).
- `Passerby` (`sim/passerby.gd`) nudges the stop to go to the mine, then to research Copper, then to build a scrap bay: someone pulls in for a
  chat (through `Traffic` as one who's applying, as `Farmer` does), then customers near a player say a line now and then. `state.passerby` holds how
  far it's got, and it's saved.
- `HillMaker` (`rules/hill_maker.gd`) is what goes in a block: bands, deposits, caverns, old shafts and pockets. What crosses an edge is
  worked out from the edge's own number, so both sides agree and blocks come out the same in any order.
- `MineState` (`rules/mine_state.gd`) says what's in `state.mine`, applies every change to it on every PC, mends it on
  opening a save, and counts who's had how many lumps: `A_DAY` of each ore a day.
- A hill from before format 6, or one that can't be read, starts afresh, with today's lumps and owed ore as they were.
  The lanterns people had hung are on piles at the stop (`Lanterns.give_back`), and the news says so once
  (`MineState.NEW_HILL`).
- The mine used to want a lease. A save that had paid it opens with the rocks gone and the lamps lit, and everyone who's
  played there gets a bronze pickaxe in place of their copper one, once (`MineState.drop_bad`).
- `Deposits` (`rules/deposits.gd`) is the lumps of copper, iron, quartz and thunder eggs, in the rock's own bytes: the
  first tile says what kind, how big and which way round, and the rest that they're part of one. Once there's floor
  beside one it shows: `Mine.is_open` is true for its tiles, so light, a look and a reach go over it, and the pictures
  the shaders read have it as floor. `Mine.is_floor` isn't, so nobody walks on it. Quartz is the exception:
  nothing says it's there (`Mine.kind` calls it rock), and digging into it or hanging a lantern on it turns it to rock.
- **Floor never turns back into rock.** `Mine.open_up` and the drawing only mend what's round a tile that's opened, and count on it.
- `Mine.use(hill, layers)` says which hill it is, on opening a save, on being welcomed and on leaving. Forget it, and
  one game's hill shows in the next. Nothing in `Mine` goes over the whole hill after that, or it'd get slower the more
  people dig.
- `Splitting` (`rules/splitting.gd`) is how one's split: finding the crack by light, wedges, blows, groans, and what it gives. What's been done to
  each is in `state.mine.deposits`, by its first tile. A joiner gets those with the block they're in (`Session._send_hills`).
- `ThunderEggs` (`rules/thunder_eggs.gd`) is the five colourings and their items, and `EggLook` draws them on the ground, on a table and in hand.
- `Digging` (`sim/digging.gd`) is the host's side: digging, lanterns and deposits. What doesn't fit in a bag, or is for
  someone who's gone, waits in `state.mine.owed` and `owed_eggs`. What a tile's had is in `state.mine.hits`, added up
  between everyone, and isn't saved. The change that opens a tile opens the whole hollow behind it, if there's one
  (`Hill.opens`).
- `Lanterns` (`rules/lanterns.gd`) is where one can hang. `state.mine.lanterns` is `{tile of floor: which side of it, or 0 to stand}`,
  with `DARK` added for an old one that isn't lit. A new hill starts with `FIRST`, dark till somebody lights them. More can be made down there, like
  anything else that's made by hand.
- `Gloom` (`rules/gloom.gd`) is how the dark gets to people: how fast it builds, what clears it, how much it slows them, and what's said. `Gloom.is_lit`
  is the one answer to whether a spot's in the light, and it's stopped by rock as the drawn light is. The mine's music asks the lamps' half of it.
  `Fading` (`sim/fading.gd`) is the host's side: it counts, has people pass out and has them woken or walked out. `state.gloom` is
  `{name: 0 to 1}`, sent a twentieth at a time and never saved. Swings slow by it in `Homestead.swing_seconds`, which each PC and the host both ask.
  `Mine.steps_from` is how far friends have to come for someone, and the arrow to the way out points to them by it (`Overlay`). `Unsteady` (`view/unsteady.gd`) is the stumbling, `GloomBar`
  (`view/screen/`) the bar over the hotbar, and `Tiredness` the blink near the end. `Main._my_light_left` dims my own light, only on my screen.
- The benches at landings and by the mouth (`Landings.bench_at`) aren't builds. Someone on one has `person.seat` with `"id": 0` and the `stop` it's at, so
  anything that looks a seat up in `state.builds` has to look for `stop` first. `Digging` sits them down with `bench_sit`.
- `OldWorks` (`rules/old_works.gd`) is what's left in the old shafts: rails, timbers and a dark lantern, loose stones, a
  seep or roots in a pocket, and pale stone in a cavern.
  The host works it out as somebody breaks in, and it goes with the dig into `state.mine.old`, which is saved, as once a shaft's open
  the hill can't say it was one.

What draws it is in `view/mine/`:

- `MineLook` is the yard, the mouth, its lamp and the plants. `YardLook` is what was left in it: the hut, the cart, the
  long grass and the hook. `FallenLook` is the three rocks, whole and then in lumps that go one by one. `HillLook` is
  the rock and the floor, in pieces of 8 by 8 tiles, and only those round me are there. A dig puts the pieces it touches
  in a queue, and at most two are made again each frame, nearest first. Pieces left behind go one a frame, or it'd
  hitch.
- The shaders read small pictures with a dot a tile: `mine_rock` (what it's made of), `tiles` (cracks and jolts),
  `cuts`, `flecks` and `layers`. They cover `HillLook._window`, the tiles round me, from the cell `mine_from` on, and
  move along when I've gone two pieces. Off the edge it's all rock. While I'm away they aren't handed over, so `arrive`
  hands them all over again.
- `HillLook` says `put_together` and `went` for each piece, which is how `OldLook` keeps to the same ones. `LanternLook` asks `shows`.
- Rock near the camera is cut low so it never hides a tile of floor. What's cut for the yard is kept for all eight turns of the camera.
- `DigLook` is the mark on the tile I mean, which closes up as it's dug, the chips, the crumble, and the hollow sound
  and trickling grit from up to three tiles off a hollow (`Mine.hollow_near`). `LanternLook` is the lanterns, `OldLook`
  what's in the old shafts, `DepositLook` the lumps of ore, each in two halves so its crack is a real gap, with their
  wedges, how they fall open and their sounds. `LandingLook` is the ore cart, its landings and the winding house, and
  `CoalLook` the coal cart. `XrayLook` is for the console's `xray`, which shows what's hidden in the rock (`MineXray`).
- Flecks in the rock near a deposit are `Mine.flecks`. They only twinkle in my own light (`MineLook.shine`).
- There's room for `LampList.MOST` lights. People's own come first, but only those that can show. A lantern left out goes dim.
- `MineHands` is what the mouse and F do there. It asks `DigHands` about the rock: which tile I mean, and walking on into the gap while
  the button's held. The camera follows me, so what a still mouse is over slides as I walk: `DigHands` keeps what it was on till the mouse
  is moved. `Folks.walks_on` does the walking, and only while no key is down. A deposit and a lantern both in reach go by
  `MineHands.score`: whichever's more in front of me has F.
- `MineMap` (`view/screen/`) paints the map of it. While `Mine.is_shut` it knows of nothing past the rocks.
  `_opened_since` and `Mine.deposits` are all it ever asks of the hill: which tiles are open, for the blocks with more
  open than it knew of, and which deposits show. Keep it so, or the map would give away what nobody's found. Only `xray`
  shows more. It keeps a picture a block, and draws only when the map moves or something's changed.
- `Overlay` draws the "Way out" arrow. `Mine.way_out` picks a tile there's room to walk straight at, and the arrow is the way the keys
  would take me there.

## Characters

A character is made on the title screen (`Around` showing `"characters"`, drawn by `CharactersScreen`, the maker is
`Creator`) and is the same person in every save. The body and name come from the character; the clothes belong to each
save (`Looks.BODY` and `Looks.CLOTHES`, which together are `Looks.CHOICES`).

**The file.** `Characters` (`view/around/characters.gd`, static functions) keeps up to 6 (`MOST`) in `characters` in
`Session.folder`, written by `Saves.write`:

- `format` (1), `characters` (a list of `{id, token, name, look}`), `playing` (the id played as) and `retired` (tokens
  of deleted characters). `look` is the body and the first outfit, kept as stored and cleaned with `Looks.clean()` only
  when used. Unknown fields stay.
- Each write keeps the file before as `characters.old`. A damaged file is kept aside as `characters_unopened`, never
  written over, and `characters.old` is read instead. A higher `format` is read but never written.
- When characters are lost, `read` keeps saying so (`lost`) until the Characters screen has told the player
  (`Characters.said_lost`).
- **Slot 1 keeps this PC's token** (`Saves.token(folder)`), so old saves and friends' games still know them. With no
  file, it's made from `connection_test.cfg`'s name and look, or from the newest save with that token. A new character
  gets this PC's token if no character or `retired` holds it, and a fresh one (`Saves.new_token()`) otherwise. A deleted
  character's token goes to `retired`, so it still counts as this PC's.

**Tokens.** `Session.host()`, `join()` and `join_steam()` take the character's token beside the look. It goes in `hello`
and in `_tokens[me]`. `Around._playing()` reads who's played as from `Characters` on every way in to the title, New,
Co-op, Load and the Characters screen. The Load list (`Opening`) finds the one played as in each save by their token
(`Opening.look_in`), and says "New here." for a save they're new to. `Session` counts a loaded save as a game with
friends only for people whose token isn't one of this PC's (live or `retired`), so two of your characters in one save
stay closed.

**Coming back.** The body is brought, the clothes are kept (see Joining above). A character the save has never seen is
someone new there, in their first outfit, and the one this PC played before stays away with their things.

**Renaming.** Done in the maker doesn't touch saves. The next time that character arrives in a save, `_let_in` renames
them there if the name differs. `People.name_back` picks the name, or "Sam 2" if someone there has it, staff and
applicants included. `Session` moves `_tokens`, `_places` and `_peer_of`, `Homestead.rename_person` moves what the host
keeps (`today`, `_spots`...), and one `renamed` change makes `People.rename(state, from, to)` move every place in
`state` that holds that player's name. It does nothing unless `from` is a player and `to` isn't, so it's safe to apply
twice. The views forget the old name on `renamed` (`view/main.gd`), so a new view that keeps things by name needs to as well.

**Rule:** any new state field that holds a player's name, as a key or a value, must be added to `People.rename` and to
its whole-game sweep test, or a rename leaves the old name behind (crafting dropped on load, a save that won't open).
Staff and applicant names are never renamed.

## Playing together

**Hosting.** `Session.host(look, save, port, is_open, token)`, token being the character's ("" is this PC's first). A
new Co-op game hosts open, and so does a save that somebody from another PC has played in. What else you host goes by
the Invite only switch. While it's on, as it is to start with, a solo game hosts closed, so nobody can join and nothing
needs the network. With it off, whatever you host is open, and Steam and Discord friends can click Join on you. Invite
friends calls `Session.open_up()`, which opens a closed game later. Opening listens on a UDP port, 24680 unless another
is typed (`Session.PORT`), and, if Steam is on, through Steam too. Either is enough.

**The router.** `Router` asks the home router to open the port with UPnP, on a thread, and finds the public address. If
the router doesn't know the address, it asks `api.ipify.org`. If UPnP doesn't work, the Invite friends page says which
port to forward.

**Joining.** There are three ways in:

- A join code: 20 letters and digits holding the host's IPv4 address, the port and the door's key (`JoinCode`). No server
  is needed.
- An address and the host's password.
- Steam: the current invite or Join, through Steam's relays (`Session.join_steam`). An old one is refused as `STALE`.
  The host's Steam friends get in, and so does anyone who's been on that land before. With friends of friends on, anyone
  holding the invite gets in.

Discord's Join button is also handled, in `Discord` and `Around`.

**At the door:** the joiner sends `hello` `{version, token, look}`, where `token` is the character's, not this PC's, and `look` is their whole look. The host checks the version, that it isn't the host's
own PC, and that there's room (10 at most). A `hello` with a malformed token is cut off without a reason. Otherwise the
host sends `door` with some salt, and the joiner sends `knock` with proof that it knows the password, the key, or the
Steam party. The password and key are never sent. Five wrong passwords from one address means a minute's wait. At most 4
from one address can wait at the door (`MOST_AT_DOOR`), and anyone who hasn't got in after 5 seconds is cut off.

**What a joiner receives.** A `welcome` with their name, where they stand, and the whole `state`, squeezed with zstd (up
to 1 MB). The host refuses if the land is too big to send. The mine's hill can grow past any limit, so the welcome only
has the blocks round the way in, and the rest follows in `hill` messages, 32 blocks at a time, no faster than the joiner
says they've got them (`Session._send_hills`). They're sent as the hill was at the welcome. The joiner keeps back any
digging and building there that happens meanwhile, and does it in order once the last block's in. Anyone who's sent to
the mine first is sent all the rest before they hear they're there. After that the joiner gets `changes`, `places`
(everyone's position about 15 times a second) and, while they're where they'd see the road, `traffic` (about 10 times a
second). They don't get `today`. `is_new` says the host made a new person for them. A joiner whose token the host knows
comes back as the same person: the body they bring (`Looks.BODY`) replaces the save's, and the clothes the save kept
(`Looks.CLOTHES`) stay, in `Session._let_in`. A new person gets everything they bring, their first outfit. If their
character's been renamed since, they're renamed there too (`Session._rename`, `Homestead.rename_person` and one
`renamed` change), unless someone else has the name. Changes waiting at the welcome go to everyone else first, so nobody
gets a change older than their welcome.

**Versions must match exactly.** The host compares `hello.version` with its own `config/version`. Any difference is
refused with "You've got an older version", even if the joiner's is newer. `hello` and `refused` stay first in
`Messages.KINDS` so an old build can still be told it's old.

**Kicking.** The host can take a player out from the players page (`Session.kick()`). They can't come back, and nobody
new from their address can come in, till the host lets them back (`Session.let_back()`) or the game's next opened.

**Leaving and pausing.** When the host leaves, the game ends for everyone else: they get `lost_host`. The game
pauses while the host is in a menu, on the Y page or watching the arrival, and nobody else is here, even if friends could
join (`Session.is_paused`): the world tick stops. Behind the Esc menu so does whatever goes by itself (`Main.is_held`), so
shaders use `land_clock` rather than `TIME`. A friend joining starts it all again.

**Trying it on one PC.** Start a second copy with `-- --copy=2`, so it has its own characters and tokens. In the first, pick Co-op and
host. In the second, join `127.0.0.1` on port 24680 with the password shown on the first's Invite friends page.

**Limits on requests:**

- A request over 2048 bytes is refused before it's sent, and `ask()` returns false. That's why batches are
  capped: `MOST_AT_ONCE` in `Carpentry`, `Pipes` and `Storing`, and `Shifting.MOST` for moves, whose ids go as a
  `PackedInt32Array`.
- Over 30 requests a second, the host drops the extras without a word. That's one reason `Builder` asks again if no
  answer comes.
- A malformed message cuts the sender off.

**The rules the code keeps:**

- The host is the authority. Nobody else changes the world. They ask, and the host checks.
- Nothing from a player is trusted unchecked. `Messages.open()` refuses unknown kinds, kinds a player may not send,
  messages over their size limit, and anything but plain values (no objects, no typed dictionaries, at most 8 deep).
- The host's `Link` limits each kind of message per second, and cuts off anyone flooding it. Anyone quiet for 8 seconds
  is dropped.
- `Homestead._request()` checks every argument's type, and each action checks reach, cost and what's there.
- A player's position comes from their own PC. The host checks it's a real number and that it's in the place they're in,
  clamps it to the land at the stop, then uses it for reach checks. It doesn't check how fast they moved.
- Changes are plain dictionaries, applied the same way everywhere by `Homestead.apply()`.
- What can be worked out the same on every PC is worked out, not sent: weather, lanes, strangers' kinds.

Steam, Discord and `Updates` only run in an exported game (`OS.has_feature("template")`), so they're off when you run
from the editor.

## Working on it

**Opening it.** Open `game/project.godot` in Godot 4.8. The main scene is `view/main.tscn`, and `Session` is the
autoload. The commands below call Godot `godot`, as `game/CHANGELOG.md` does, and run from inside `game/`.

`Main` reads options after `--` on the command line. Only `--copy` does anything: the rest are meant for
`tools/try_out.gd`, which isn't in the repo, so they're ignored.

**After a fresh copy, or a new `class_name`.** Godot keeps its list of `class_name`s in `.godot/`, which isn't in git.
Run `godot --headless --path . --import` first, or scripts that use the new class won't load from the command line.

**Running the tests.** While building, run only the test files a change touches, one file at a time with `tests/run.gd`.
The whole suite runs once, at the end of a step before merging, and the owner is asked first.

- One file, or another folder, after `--`: `godot --headless --path . -s tests/run.gd -- res://tests/test_zones.gd`
- A second extra is a time limit in seconds. The default is 900: `-- res://tests 300`
- `--speed=skip` leaves out the speed tests, and `--speed=only` runs nothing else. `--times` prints how long each file
  took. A speed test fails when something is slow, so it's named `test_..._is_quick`, `_are_quick`, `_is_cheap` or
  `_are_cheap`, and it only means much on a quiet PC. Any other test that keeps to the clock goes in its file's
  `const RUN_ALONE := ["test_..."]`.
- The whole suite: `godot --headless --path . -s tests/all.gd`. It runs `tests/run.gd` several times at once, half the
  PC's cores to start with (`-- --shards=4` for another number), each on its share of the files. Then it runs the speed
  tests on their own. Each run gets its own user folder through `APPDATA`, and its own block of ports. How long each file
  took is kept in `%TEMP%/tallowwood-tests/timings.json`, shared by every worktree, so the next run shares the files out evenly, and a file longer than
  a fair share is split, each part taking every so many of its tests. `-- --no-speed` leaves the
  speed tests out.

What the runner does:

- It runs every `test_*` function in every `test_*.gd` file, in name order. Each test gets a checker, usually called `t`,
  with `t.eq()`, `t.near()` and `t.ok()`.
- A test fails if a check fails, if it checks nothing, or if the engine logs an error, unless the test expects it with
  `t.expect_error()`.
- It prints how many passed and failed, and exits with 1 if any failed. If time runs out, it crashes the process on
  purpose, since nothing gentler gets out of a stuck loop.

Traps:

- Between tests the runner only puts back the camera's turn, the window and `Session.wants_pause`. It also keeps the UI
  size in its own file for the whole run. A test that sets `Session.state`, `me` or `world` must put them back, as
  `build_main.gd` does.
- `t.eq` fails if the types differ, so 3 isn't 3.0. `t.near` allows 0.001 either way.
- An error expected with `t.expect_error()` that never comes fails the test.
- Land tests from `helper.gd` play at the offset `PLAYS_AT`, 22 tiles back along the road (-22, 0).
- Tests use the same `user://` folder as the game. Tests that save through `Session` should set `Session.folder` to a
  folder of their own and put it back after, as `test_prep_strip.gd` does, so they don't touch real saves.

**Making a release.** The steps are at the bottom of `game/CHANGELOG.md`, under "Making a new release". Each version's
changes go at the top of that file.

**Designs and plans.**

- `docs/game-plan.md` is the main plan. Its Part 1 holds the owner's decisions.
- `docs/superpowers/specs/` holds designs, and `docs/superpowers/plans/` the build plans made from them.
- `docs/README.md` lists every design and whether it's built, and says which folders are only history.

Plans and designs are records of what was planned at the time. Things changed as they were built and tested, so not
everything in them is in the game. The code is the truth.

## Copper, bronze and iron

- `Things.kind_of(item)` says which tool something is: a bronze pickaxe's kind is `pickaxe`. Everything that asks for a tool, and the
  work friends are sent, goes by kind (`Carry.has_tool`). The starting three keep their ids and are copper. `Things.swings(what, tool)`
  is how many swings something takes, for the host and the hands alike, and `Things.sweep_of(tool)` how far a scythe reaches.
- `ItemWords` (`rules/item_words.gd`) is what an item's for, under its name in every `SlotRow` and crafting tooltip, in
  the phone's shops and on the town's buy card. Its numbers and what each material goes into come from the rules
  (`Things.swings`, `Things.RECIPES` and so on), and it names nothing that `Unlocks` hasn't opened, so a new tool or a
  changed number needs nothing typed there.
- `Bronze` (`rules/bronze.gd`) is Bert's moulds, their price, and what one takes. The axe and scythe ones come once the mine's open
  (`MineState.is_open`). `state.town.moulds` counts the pickaxe moulds bought. The moulds' displays come after everyone's first ones in `Town.layout()` and have `shows` and
  no `slot`, so Bert's finds never land on them. `TownTrade.price` is what anything in town costs now.
- `Scrap` has tin as well as copper, and iron once some has come home from the mine. Each has a roll and a daily count
  of its own (`state.scrap_came`).
- `Forging` is for iron, which is only worked hot: with a forge near the anvil, coal or charcoal heats the tool, and a
  heat is good for a few taps. A person's `heated` is what's left of one.
- `Smelting` and `Furnaces`: a furnace's `pot` for a tool has `by`, whoever put the mould in, and `casting` is the one tool cooling in its
  mould, `{item, by, at}`. Anyone can do the melting and pouring. `furnace_break` by anyone but `by` is refused unless `sure`,
  which `Main._break_out` sends once they've said so. A furnace with a casting in it can't be moved or taken down.
- `Sharpening` and `Anvils`: the rough tool stays in the bag, and a person's `sharpened` is how many taps each has had.
  `hands_on` has the tool's `item` too, so everyone sees it on the anvil. `Anvils.tap` takes as many as could have been
  done by now, and the strip tells it again until it has them all, so a slow host loses none. The last tap puts the
  finished tool in the slot of the one it betters (`Anvils._swap`). `AnvilStrip` and `AnvilBoard` are the work itself.
