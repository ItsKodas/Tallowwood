// The game's nine research trees, as they're being planned. A step needs the one above it in its branch, and often one from
// another branch as well. Those are always from a row further up, so a tree can't get stuck.
export type Step = {
  name: string;
  opens: string;
  // What you can build, make or do once it's researched. See pictures.ts.
  gives: string[];
  needs?: string;
  // What it can take the place of. Nobody has to: the old one keeps working.
  replaces?: string[];
  // "game" is a step in the game's own tree now. "loose" is in the game, but not something that's researched yet.
  // "part" is when only some of it's in the game, and now says which.
  at?: "game" | "loose" | "part";
  now?: string[];
};
export type Branch = { name: string; icon: string; steps: Step[] };
// walls is what its buildings can be made of. benches are the things it unlocks that only work inside one of those.
export type Chapter = { name: string; trades: string; place: string; walls: [string, string]; benches: string[]; last: string; branches: Branch[] };

export const CHAPTERS: Chapter[] = [
  {
    name: "The Stall",
    trades: "Grower, Cook, Sheddie, Yard Boss, Miner",
    place: "Tallowwood and the old mine. Copper, then bronze.",
    walls: ["Timber", "stone"],
    benches: [],
    last: "Save up for the paddock next door",
    branches: [
      {
        name: "Shop",
        icon: "sign",
        steps: [
          { name: "Service", opens: "Bell", gives: ["Service bell"], at: "game" },
          { name: "Shelves", opens: "Shop shelves", gives: ["Shelves"], at: "game" },
          { name: "Menus", opens: "Menu boards", gives: ["Menu board"], needs: "Counter", at: "game" },
          { name: "Tips", opens: "Tip box and radio", gives: ["Donation box", "Radio"], needs: "Seating", at: "game" },
        ],
      },
      {
        name: "Staff",
        icon: "contacts",
        steps: [
          { name: "1st hire", opens: "Help Wanted sign, room for one", gives: ["Help Wanted sign", "First worker"], at: "loose" },
          { name: "2nd hire", opens: "Room for two", gives: ["Second worker"], needs: "Service", at: "loose" },
          { name: "3rd hire", opens: "Room for three", gives: ["Third worker"], needs: "Shelves", at: "loose" },
          { name: "4th hire", opens: "Room for four", gives: ["Fourth worker"], needs: "Beds", at: "loose" },
        ],
      },
      {
        name: "Kitchen",
        icon: "fruit_cup",
        steps: [
          { name: "Cooking", opens: "Prep table, fridge", gives: ["Prep table", "Fridge", "Serving window", "Garden salad", "Salad sandwich", "Pumpkin wrap"], at: "game" },
          { name: "Counter", opens: "Serve over a counter", gives: ["Counter"], at: "game" },
          { name: "Frying", opens: "Chips and wings", gives: ["Deep fryer", "Cut chips", "Hot chips", "Chicken wings"], needs: "Fields", at: "game" },
          { name: "Warming", opens: "Small hotbox", gives: ["Hotbox"], needs: "Menus", at: "game" },
          { name: "Grill", opens: "Barbecue", gives: ["Barbecue"], needs: "Seating", at: "game" },
        ],
      },
      {
        name: "Bakery",
        icon: "loaves",
        steps: [
          { name: "Milling", opens: "Grind flour", gives: ["Hand mill", "Flour"], at: "game" },
          { name: "Baking", opens: "Brick oven, bread", gives: ["Brick oven", "Bread"], needs: "Cooking", at: "game" },
          { name: "Pastries", opens: "Pies, sausage rolls", gives: ["Butter dough", "Plain dough", "Pies", "Pasties", "Sausage rolls"], needs: "Counter", at: "loose" },
        ],
      },
      {
        name: "Garden",
        icon: "watering_can",
        steps: [
          { name: "Water", opens: "Sprinkler, bigger tank", gives: ["Sprinkler", "Corrugated tank"], at: "game" },
          { name: "Fields", opens: "Mark out crops", gives: ["Marked-out crops", "Farming app"], at: "loose" },
          { name: "Fruit", opens: "Strawberries, pineapples", gives: ["Strawberry runners", "Strawberries", "Pineapple tops", "Pineapples", "Fruit cup"], needs: "Fences", at: "loose" },
          { name: "Flowers", opens: "Planters, birdbath", gives: ["Flower box", "Birdbath"], needs: "Seating", at: "game" },
          { name: "Ponds", opens: "Garden ponds", gives: ["Pond"], needs: "Paving", at: "game" },
        ],
      },
      {
        name: "Metal",
        icon: "copper_bars",
        steps: [
          { name: "Scrap", opens: "Pull junk apart (after the mine trip)", gives: ["Scrap bay", "Copper bits", "Tin bits"], at: "game" },
          { name: "Copper", opens: "Lamps, cans, shelves", gives: ["Furnace", "Copper bars", "Copper lamp post", "Copper watering can", "Copper shelves", "Wide sprinkler", "Mine lantern"], needs: "Milling", at: "game" },
          { name: "Bronze", opens: "Tools that get you into the mine", gives: ["Anvil", "Pickaxe mould", "Axe mould", "Scythe mould", "Bronze pickaxe", "Bronze axe", "Bronze scythe"], needs: "Fences", at: "loose" },
          { name: "Roofing", opens: "Copper roofs", gives: ["Copper sheets", "Copper roof"], needs: "Water", at: "game" },
        ],
      },
      {
        name: "Yard",
        icon: "path",
        steps: [
          { name: "Fences", opens: "Rail fences", gives: ["Rail fence"], at: "game" },
          { name: "Parking", opens: "Gravel roads, car spaces", gives: ["Gravel road", "Car space"], at: "game" },
          { name: "Lights", opens: "Lamps and lanterns", gives: ["Wooden post", "Lantern post", "Hanging lamp", "Wall lamp"], needs: "Windows", at: "game" },
          { name: "Paving", opens: "Stone paths, low walls", gives: ["Stone path", "Low stone wall"], needs: "Fields", at: "game" },
          { name: "Trucks", opens: "Long bays", gives: ["Long bay"], needs: "3rd hire", at: "game" },
          { name: "Decks", opens: "Timber decks", gives: ["Boardwalk"], needs: "Picnics", at: "game" },
        ],
      },
      {
        name: "Comfort",
        icon: "camp_chair",
        steps: [
          { name: "Windows", opens: "Timber and glass", gives: ["Timber window", "Stone window", "Timber glass window", "Stone glass window"], at: "game" },
          { name: "Seating", opens: "Log benches", gives: ["Log bench"], at: "game" },
          { name: "Beds", opens: "A proper sleep", gives: ["Bed"], needs: "1st hire", at: "game" },
          { name: "Picnics", opens: "Picnic tables", gives: ["Picnic table", "Park bench"], needs: "Counter", at: "game" },
          { name: "Festive", opens: "String lights", gives: ["String lights", "Christmas lights"], needs: "Lights", at: "game" },
          { name: "Cricket", opens: "A hit after closing", gives: ["Bat and ball", "Stumps", "Scoreboard"], needs: "Fences" },
        ],
      },
    ],
  },
  {
    name: "The Paddock",
    trades: "Cow Cocky, Drover, Blacksmith",
    place: "The saleyards. Iron.",
    walls: ["Split slabs", "corrugated iron"],
    benches: ["Butter churn", "Cheese press", "Butcher's block", "Mincer", "Curing rack", "Blacksmith's forge"],
    last: "Win a ribbon at the local show. The locals start asking for somewhere to sit and eat",
    branches: [
      {
        name: "Chooks",
        icon: "wheat",
        steps: [
          { name: "Coop", opens: "Chooks and eggs", gives: ["Chook coop", "Chooks", "Eggs", "Egg basket"] },
          { name: "Feed", opens: "Grain and scraps", gives: ["Feed trough", "Chook feed", "Scrap bucket"] },
          { name: "Free range", opens: "They eat garden pests", gives: ["Chook hatch", "Rooster", "Pest patrol"], needs: "Gates" },
          { name: "Chicks", opens: "Raise your own", gives: ["Brooder lamp", "Chicks", "New breeds"], needs: "Hay" },
          { name: "Ducks", opens: "Duck eggs, and a pond", gives: ["Ducks", "Duck eggs", "Duck house"], needs: "Troughs" },
        ],
      },
      {
        name: "Cattle",
        icon: "find_cream_can",
        steps: [
          { name: "First cow", opens: "Milk her by hand", gives: ["Milking cow", "Milking stool", "Milk pail"] },
          { name: "Habits", opens: "Moods and favourites", gives: ["Cow bell", "Salt lick", "Cow brush"] },
          { name: "The mob", opens: "Follow the lead cow, clear land", gives: ["More cows", "Lead cow", "Cleared paddock"], needs: "Gates" },
          { name: "Calves", opens: "Bottle feeding", gives: ["Calves", "Feeding bottle", "Calf pen"], needs: "Milk" },
          { name: "Show cattle", opens: "Brush, train, judge", gives: ["Show halter", "Judging ring", "Show ribbon"], needs: "Dog" },
        ],
      },
      {
        name: "Land",
        icon: "fence",
        steps: [
          { name: "Gates", opens: "Gates, cattle grids", gives: ["Farm gate", "Cattle grid", "Wire fence"] },
          { name: "Troughs", opens: "Water for the mob", gives: ["Water trough", "Windmill"] },
          { name: "Hay", opens: "Cut, bale, store", gives: ["Hay bales", "Hay shed", "Pitchfork"], needs: "Slab roofs" },
          { name: "Beehives", opens: "Honey and wax", gives: ["Beehive", "Honey", "Beeswax", "Bee veil"], needs: "Smoking" },
          { name: "Back paddock", opens: "More land", gives: ["Back paddock", "Dam", "Track to it"], needs: "The mob" },
        ],
      },
      {
        name: "Dairy",
        icon: "butter",
        steps: [
          { name: "Milk", opens: "Bottles, milk can", gives: ["Milk bottles", "Milk can", "Flavoured milk"] },
          { name: "Butter", opens: "Churn and cream", gives: ["Butter churn", "Churned butter", "Cream"] },
          { name: "Soft cheese", opens: "Ready in a day", gives: ["Cheese press", "Cheesecloth", "Soft cheese"], needs: "Habits" },
          { name: "Cellar", opens: "Aged cheese wheels", gives: ["Cheese cellar", "Cheese shelves", "Cheddar wheel", "Blue cheese"], needs: "Iron tools" },
          { name: "Yoghurt", opens: "Sweetened with honey", gives: ["Yoghurt pot", "Honey yoghurt", "Fruit yoghurt"], needs: "Beehives" },
        ],
      },
      {
        name: "Smokehouse",
        icon: "flame",
        steps: [
          { name: "Meat", opens: "Or mushrooms and veg, if you switch meat off", gives: ["Butcher's block", "Saleyards meat", "Mushroom logs"] },
          { name: "Sausages", opens: "Mince and season", gives: ["Mincer", "Beef sausages", "Veggie sausages", "Sausage sizzle"] },
          { name: "Smoking", opens: "Choose your wood", gives: ["Smokehouse", "Gum smoke", "Wattle smoke"], needs: "Pigs" },
          { name: "Curing", opens: "Bacon, or smoked cheese", gives: ["Curing rack", "Bacon", "Ham", "Smoked cheese"], needs: "Iron tools" },
          { name: "Roasts", opens: "Big weekend joints", gives: ["Roasting spit", "Roast beef", "Roast pork", "Roast pumpkin"], needs: "Ironwork" },
        ],
      },
      {
        name: "Animals",
        icon: "find_wagon_wheel",
        steps: [
          { name: "Sheep", opens: "Shear for wool", gives: ["Sheep", "Shears", "Wool"] },
          { name: "Pigs", opens: "Turn scraps to use", gives: ["Pigs", "Pig pen", "Slop trough"] },
          { name: "Dog", opens: "Rounds up the mob", gives: ["Working dog", "Kennel", "Dog whistle"], needs: "Feed" },
          { name: "Horse", opens: "Ride it", gives: ["Horse", "Stable", "Saddle"], needs: "Hay" },
          { name: "Dog trials", opens: "Race your friends' dogs", gives: ["Trial course", "Starting flag", "Trials trophy"], needs: "The mob" },
        ],
      },
      {
        name: "Iron",
        icon: "hammer",
        steps: [
          { name: "Deep shafts", opens: "Iron further down", gives: ["Iron ore", "Pit props", "Ore cart"], at: "part", now: ["Iron ore", "Ore cart"] },
          { name: "Forge", opens: "Bellows and charcoal", gives: ["Blacksmith's forge", "Bellows", "Charcoal", "Iron bars"], at: "part", now: ["Blacksmith's forge", "Charcoal", "Iron bars"] },
          { name: "Iron tools", opens: "The next set up", gives: ["Iron pickaxe", "Iron axe", "Iron scythe"], needs: "Troughs", replaces: ["Bronze pickaxe", "Bronze axe", "Bronze scythe"], at: "part", now: ["Iron pickaxe"] },
          { name: "Ironwork", opens: "Hinges, gates, shoes", gives: ["Iron hinges", "Iron gate", "Horseshoes", "Iron nails"], needs: "The mob", replaces: ["Farm gate"] },
          { name: "Ornaments", opens: "Weathervanes, signs", gives: ["Weathervane", "Hanging sign", "Iron lamp"], needs: "Horse" },
        ],
      },
      {
        name: "Walls and roofs",
        icon: "bricks",
        steps: [
          { name: "Split slabs", opens: "Free with the chapter", gives: ["Slab wall", "Slab window", "Barn door", "Slab floor"] },
          { name: "Slab roofs", opens: "Long wooden shakes", gives: ["Broken-back roof", "Hayloft roof"], needs: "First cow" },
          { name: "Corrugated iron", opens: "Rolled at your forge", gives: ["Iron wall", "Prop-up window", "Sliding iron door", "Cobbled floor"], needs: "Forge" },
          { name: "Iron roofs", opens: "Wavy sheets", gives: ["Round hayshed roof", "Woolshed roof"], needs: "Hay" },
        ],
      },
    ],
  },
  {
    name: "The Café",
    trades: "Baker, Glassblower",
    place: "The fruit farms. Glass.",
    walls: ["Painted boards", "shop tiles"],
    benches: ["Coffee machine", "Bean roaster", "Stove", "Mixing bowl", "Rolling machine", "Icing bench", "Slow pot", "Microwave", "Ice cream churn", "Glass furnace"],
    last: "Host a wedding. The guests want to take your food home",
    branches: [
      {
        name: "Coffee",
        icon: "find_thermos",
        steps: [
          { name: "Machine", opens: "Grind and pull shots", gives: ["Coffee machine", "Coffee grinder", "Coffee cups", "Short black"] },
          { name: "Milk coffee", opens: "Uses paddock milk", gives: ["Milk jug", "Flat white", "Cappuccino", "Hot chocolate"] },
          { name: "Iced drinks", opens: "For hot days", gives: ["Iced coffee", "Milkshake", "Fruit frappe"], needs: "Freezer" },
          { name: "Beans", opens: "A regular brings you a plant", gives: ["Coffee plant", "Coffee beans", "Bean roaster"], needs: "Stories" },
          { name: "House blend", opens: "Your own mix, by the jar", gives: ["Blend jars", "Your own blend", "Tasting table"], needs: "Jars" },
        ],
      },
      {
        name: "Stove",
        icon: "hotbox",
        steps: [
          { name: "Stove top", opens: "Eggs and soups", gives: ["Stove", "Frying pan", "Fried eggs", "Pumpkin soup"] },
          { name: "Breakfast", opens: "Rolls, and the big one", gives: ["Sausage and egg roll", "Big breakfast", "Pancakes"] },
          { name: "Sauces", opens: "Simmer and balance", gives: ["Saucepan", "Tomato sauce", "Gravy", "Chilli relish"], needs: "Glassblowing" },
          { name: "Slow pots", opens: "On all day", gives: ["Slow pot", "Beef stew", "Veggie curry"], needs: "Frozen meals" },
          { name: "Signatures", opens: "Dishes with your name on", gives: ["Recipe card", "Your own dish", "Bronze plaque"], needs: "Bake-offs" },
        ],
      },
      {
        name: "Bakery",
        icon: "pastry_pie",
        steps: [
          { name: "Sourdough", opens: "Keep a starter", gives: ["Sourdough starter", "Sourdough loaf", "Proving basket"] },
          { name: "Cakes", opens: "Lamingtons, sponge", gives: ["Mixing bowl", "Lamingtons", "Sponge cake", "Cake tin"] },
          { name: "Scones", opens: "Jam and cream", gives: ["Scones", "Jam", "Whipped cream"], needs: "Milk coffee" },
          { name: "Fine pastry", opens: "Croissants, tarts", gives: ["Rolling machine", "Croissants", "Fruit tarts", "Vanilla slice"], needs: "Ice cream" },
          { name: "Big cakes", opens: "Tiers for parties", gives: ["Tiered cake", "Icing bench", "Birthday cake"], needs: "Stories" },
        ],
      },
      {
        name: "Cold",
        icon: "find_cooler",
        steps: [
          { name: "Freezer", opens: "Food keeps for weeks", gives: ["Chest freezer", "Ice trays", "Frozen fruit"] },
          { name: "Ice cream", opens: "Churn flavours", gives: ["Ice cream churn", "Vanilla ice cream", "Strawberry ice cream", "Honey ice cream"] },
          { name: "Frozen meals", opens: "Cook ahead", gives: ["Meal trays", "Frozen pies", "Frozen stew"], needs: "Breakfast" },
          { name: "Microwave", opens: "Heat them fast", gives: ["Microwave", "Hot frozen meals"], needs: "Sauces" },
          { name: "Cake cabinet", opens: "Shows off the cakes", gives: ["Cake cabinet", "Cake stand", "Price cards"], needs: "Big windows" },
        ],
      },
      {
        name: "Dining room",
        icon: "crockery",
        steps: [
          { name: "Café tables", opens: "Eat inside", gives: ["Café table", "Café chair", "High stool"] },
          { name: "Table numbers", opens: "Order, then sit", gives: ["Table numbers", "Order pad", "Serving tray"] },
          { name: "House style", opens: "Colours and cloths", gives: ["Colour cards", "Tablecloths", "Wall pictures"], needs: "First names" },
          { name: "Reading nook", opens: "People stay longer", gives: ["Bookshelf", "Armchair", "Reading lamp"], needs: "Stories" },
          { name: "Verandah", opens: "Seats with a view", gives: ["Verandah roof", "Verandah posts", "Rocking chair"], needs: "Big windows" },
        ],
      },
      {
        name: "Regulars",
        icon: "contacts",
        steps: [
          { name: "The Usual", opens: "Remember their orders", gives: ["Regulars", "Usuals list", "Their own mug"] },
          { name: "First names", opens: "They learn yours", gives: ["Name tags", "Names in the book"] },
          { name: "Stories", opens: "Theirs, over many visits", gives: ["Regulars' stories", "Photo wall", "Regulars' gifts"], needs: "Table numbers" },
          { name: "Bake-offs", opens: "Regulars judge you", gives: ["Judging table", "Score cards", "Bake-off ribbon"], needs: "Scones" },
          { name: "Big Nights", opens: "Booked parties", gives: ["Party bookings", "Party table", "Streamers", "Fairy lights"], needs: "Slow pots" },
        ],
      },
      {
        name: "Glass",
        icon: "glass",
        steps: [
          { name: "Sand", opens: "Dig and wash it", gives: ["Sand pit", "Sand sieve", "Clean sand"] },
          { name: "Glassblowing", opens: "Hands-on shaping", gives: ["Glass furnace", "Blowpipe", "Your own glass", "Drinking glasses"] },
          { name: "Jars", opens: "For jam and honey", gives: ["Glass jars", "Jam jars", "Honey jars"], needs: "Stove top" },
          { name: "Big windows", opens: "Shopfront glass", gives: ["Shopfront window", "Glass door", "Skylight"], needs: "Shop tiles", replaces: ["Timber glass window", "Stone glass window"] },
          { name: "Coloured glass", opens: "Lamps and panels", gives: ["Coloured lamp", "Stained glass panel", "Glass vase"], needs: "Reading nook" },
        ],
      },
      {
        name: "Walls and roofs",
        icon: "bricks",
        steps: [
          { name: "Painted boards", opens: "Free with the chapter", gives: ["Painted wall", "Sash window", "Panel door", "Polished floorboards"] },
          { name: "Painted roofs", opens: "Painted iron, fancy trims", gives: ["Pyramid roof", "Fretwork gable"], needs: "Café tables" },
          { name: "Shop tiles", opens: "Shiny, like an old milk bar", gives: ["Tiled wall", "Curved corner window", "Tiled doorway", "Chequered floor"], needs: "Glassblowing" },
          { name: "Shopfront roofs", opens: "Hidden behind a tall front", gives: ["Stepped front", "Striped awning front"], needs: "House style" },
        ],
      },
    ],
  },
  {
    name: "The General Store",
    trades: "Shopkeeper, Printer, Tailor, Potter",
    place: "The city markets. Cloth and gold.",
    walls: ["Red brick", "moulded plaster"],
    benches: ["Spinning wheel", "Loom", "Sewing machine", "Cobbler's bench", "Printing press", "Shirt press", "Bookbinding bench", "Pottery wheel", "Stone cutter", "Ring bench"],
    last: "Sell out at Christmas. Everyone wants a bowser out the front",
    branches: [
      {
        name: "Groceries",
        icon: "find_fruit_crate",
        steps: [
          { name: "Fresh aisle", opens: "A proper shop, with all that you grow", gives: ["Shop counter", "Till", "Produce bins", "Scales"], replaces: ["Your stall"] },
          { name: "Dry goods", opens: "Flour, and tea from the city markets", gives: ["Flour bin", "Tea", "Sugar", "Scoops"] },
          { name: "Deli", opens: "Cheese and smallgoods", gives: ["Deli counter", "Meat slicer", "Smallgoods", "Olives"], needs: "Print bench" },
          { name: "Checkouts", opens: "Trolleys and lanes", gives: ["Checkout lane", "Trolleys", "Shopping baskets"], needs: "Workwear", replaces: ["Shop counter"] },
          { name: "Big store", opens: "Room for it all", gives: ["Timber trusses", "Long aisles", "Aisle signs"], needs: "Grand roofs" },
        ],
      },
      {
        name: "Clothes",
        icon: "bunting",
        steps: [
          { name: "Loom", opens: "Wool into cloth", gives: ["Spinning wheel", "Loom", "Wool cloth"] },
          { name: "Sewing", opens: "Cut and stitch", gives: ["Sewing machine", "Thread", "Shirts", "Skirts"] },
          { name: "Workwear", opens: "For tradies", gives: ["Work shirt", "Overalls", "High-vis vest"], needs: "Your mark" },
          { name: "Hats and boots", opens: "Leather and felt", gives: ["Felt hat", "Leather boots", "Cobbler's bench"], needs: "Auctions" },
          { name: "Fitting room", opens: "Players wear it too", gives: ["Fitting room", "Long mirror", "Clothes rack"], needs: "Shirts" },
        ],
      },
      {
        name: "Printing",
        icon: "pencil",
        steps: [
          { name: "Print bench", opens: "Labels and cards", gives: ["Printing press", "Ink", "Labels", "Greeting cards"] },
          { name: "Your mark", opens: "Drawn by each player", gives: ["Drawing board", "Your own stamp", "Your logo"] },
          { name: "Posters", opens: "Pull in a crowd", gives: ["Poster frame", "Sale poster", "Event poster"], needs: "Cards" },
          { name: "Shirts", opens: "Show real events", gives: ["Shirt press", "Printed shirts", "Team shirts"], needs: "Workwear" },
          { name: "Books", opens: "Your stop's story", gives: ["Bookbinding bench", "Your stop's book", "Photo album"], needs: "Mail orders" },
        ],
      },
      {
        name: "Gifts",
        icon: "find_tin_truck",
        steps: [
          { name: "Candles", opens: "From tallow or beeswax", gives: ["Candle mould", "Plain candles", "Beeswax candles"] },
          { name: "Soap", opens: "Scents from flowers", gives: ["Soap mould", "Flower soap", "Bath salts"] },
          { name: "Pottery", opens: "Out of your brick kiln", gives: ["Pottery wheel", "Ground glazes", "Glazed mugs", "Glazed bowls"], needs: "Red brick" },
          { name: "Toys", opens: "Wooden trucks, dolls", gives: ["Toy truck", "Rag doll", "Wooden blocks", "Spinning top"], needs: "Sewing" },
          { name: "Souvenirs", opens: "Snow globes, magnets", gives: ["Snow globe", "Fridge magnets", "Key rings", "Toy roo"], needs: "Thunder eggs" },
        ],
      },
      {
        name: "Home",
        icon: "old_picture_frame",
        steps: [
          { name: "Furniture", opens: "Made to order", gives: ["Order book", "Dining table", "Wardrobe", "Chest of drawers"] },
          { name: "Cushions", opens: "Cloth and wool", gives: ["Cushions", "Rugs", "Curtains"], needs: "Loom" },
          { name: "Lighting", opens: "Your glass and metal", gives: ["Glass pendant", "Bronze lamp", "Table lamp"], needs: "Candles" },
          { name: "Nursery", opens: "Plants in pots", gives: ["Potted fern", "Potted frangipani", "Potting bench", "Garden pots"], needs: "Pottery" },
          { name: "Showroom", opens: "Rooms on display", gives: ["Display room", "Price tags", "Picture frames"], needs: "Toys" },
        ],
      },
      {
        name: "Jewellery",
        icon: "egg_half",
        steps: [
          { name: "Gold", opens: "Pan crushed quartz, melt it", gives: ["Quartz", "Gold pan", "Sluice box", "Gold flecks", "Gold bar"] },
          { name: "Stones", opens: "Cut and polish", gives: ["Stone cutter", "Polished stones", "Polished quartz"] },
          { name: "Thunder eggs", opens: "Sliced and set", gives: ["Sliced thunder egg", "Thunder egg pendant", "Thunder egg bookends"], needs: "Second-hand" },
          { name: "Rings", opens: "Made to order", gives: ["Ring bench", "Gold ring", "Engagement ring"], needs: "Auctions" },
          { name: "Display", opens: "Locked glass cases", gives: ["Glass display case", "Velvet stand", "Case lock"], needs: "Checkouts" },
        ],
      },
      {
        name: "Trading",
        icon: "coin",
        steps: [
          { name: "Second-hand", opens: "Odd finds", gives: ["Second-hand shelf", "Old teapot", "Old typewriter", "Mystery box"] },
          { name: "Cards", opens: "Rewards for regulars", gives: ["Loyalty cards", "Card punch", "Free coffee"] },
          { name: "Auctions", opens: "Run them live", gives: ["Auction stand", "Gavel", "Bidding paddles"], needs: "Your mark" },
          { name: "Mail orders", opens: "Post parcels", gives: ["Parcels", "Mail bag", "Catalogue"], needs: "Posters" },
          { name: "Market stalls", opens: "Others sell here", gives: ["Market stall", "Stall awning", "Visiting sellers"], needs: "Checkouts" },
        ],
      },
      {
        name: "Walls and roofs",
        icon: "bricks",
        steps: [
          { name: "Red brick", opens: "Free with the chapter", gives: ["Brick kiln", "Red brick wall", "Arched window", "Shop door", "Herringbone floor"] },
          { name: "Brick roofs", opens: "Orange clay tiles", gives: ["Dutch gable", "Curved front with your name"], needs: "Print bench" },
          { name: "Moulded plaster", opens: "Like a grand old city store", gives: ["Plaster wall", "Bay window", "Double doors", "Pattern timber floor"], needs: "Your mark" },
          { name: "Grand roofs", opens: "Patterned slate", gives: ["Attic roof", "Corner dome"], needs: "Pottery" },
        ],
      },
    ],
  },
  {
    name: "The Servo",
    trades: "Radio Host",
    place: "The freight depot. Steel.",
    walls: ["Concrete", "enamel panels"],
    benches: ["Welder", "Ice machine", "Coffee urn"],
    last: "Get through a long weekend without running dry. Some of the cars won't start again",
    branches: [
      {
        name: "Fuel",
        icon: "find_bowser",
        steps: [
          { name: "Old tank", opens: "Dig it up, clean it", gives: ["Buried tank", "Fuel drum", "Fuel dipstick"] },
          { name: "Bowsers", opens: "Petrol for cars", gives: ["Petrol bowser", "Petrol", "Fuel nozzle"] },
          { name: "Price board", opens: "Set your prices", gives: ["Price board", "Price numbers"], needs: "Road radio" },
          { name: "Diesel", opens: "Fast pumps for trucks", gives: ["Diesel bowser", "Diesel", "Truck lane"], needs: "Showers" },
          { name: "Canopy", opens: "Big lit roof", gives: ["Servo canopy", "Canopy lights", "Lit sign"], needs: "Panel roofs" },
        ],
      },
      {
        name: "Hotbox",
        icon: "hotbox",
        steps: [
          { name: "Eight slots", opens: "Argue what goes in", gives: ["Big hotbox", "Paper bags", "Tongs"], replaces: ["Hotbox"] },
          { name: "Savouries", opens: "Dim sims, savs", gives: ["Dim sims", "Saveloys", "Potato cakes", "Sauce sachets"] },
          { name: "Night sales", opens: "Sells while you sleep", gives: ["Night window", "Night light", "Sales sheet"], needs: "Bowsers" },
          { name: "Night shift", opens: "Someone on till dawn", gives: ["Night worker", "Night roster", "Coffee urn"], needs: "Requests" },
          { name: "Meal deals", opens: "Pair food and drink", gives: ["Deal board", "Pie and drink", "Chips and drink"], needs: "Drinks" },
        ],
      },
      {
        name: "Shelves",
        icon: "shop",
        steps: [
          { name: "Road snacks", opens: "Quick things for the drive", gives: ["Snack rack", "Packet chips", "Lollies", "Beef jerky"] },
          { name: "Drinks", opens: "Cold fridges", gives: ["Drinks fridge", "Soft drink", "Water", "Bottled iced coffee"] },
          { name: "Travel gear", opens: "Sunscreen, brollies", gives: ["Sunscreen", "Umbrella", "Sunnies", "Road map"], needs: "Calendar" },
          { name: "Camping", opens: "Tents and fishing", gives: ["Tent", "Sleeping bag", "Fishing rod", "Bait"], needs: "Showers" },
          { name: "Car bits", opens: "Oil and wipers", gives: ["Engine oil", "Wiper blades", "Spare bulb", "Jerry can"], needs: "Diesel" },
        ],
      },
      {
        name: "Orders",
        icon: "crate",
        steps: [
          { name: "Order truck", opens: "Ten crates a trip", gives: ["Delivery truck", "Order form", "Crate"] },
          { name: "Calendar", opens: "Weekends and holidays ahead", gives: ["Wall calendar", "Long weekends marked"] },
          { name: "The Punt", opens: "One gamble a truck", gives: ["Mystery crate", "Punt tally"], needs: "Your station" },
          { name: "Asked For", opens: "Odd requests", gives: ["Request list", "Odd item", "Thank-you note"], needs: "Travel gear" },
          { name: "Second truck", opens: "Twice the crates", gives: ["Second delivery truck", "Unloading dock", "Hand trolley"], needs: "Sheet steel" },
        ],
      },
      {
        name: "Radio",
        icon: "wireless",
        steps: [
          { name: "Road radio", opens: "Hear who's coming", gives: ["Two-way radio", "Aerial"] },
          { name: "Your station", opens: "Pick songs, change who pulls in", gives: ["Radio desk", "Microphone", "Record crate", "Radio mast"] },
          { name: "Requests", opens: "Take calls live", gives: ["Studio phone", "Caller list", "On-air light"], needs: "Steel tools" },
          { name: "Adverts", opens: "Shift old stock", gives: ["Advert script", "Sale tags"], needs: "The Punt" },
          { name: "Long weekends", opens: "Huge crowds", gives: ["Overflow parking", "Crowd fence", "Portable toilets"], needs: "Asked For" },
        ],
      },
      {
        name: "Comforts",
        icon: "find_water_bag",
        steps: [
          { name: "Toilets", opens: "Clean ones draw cars", gives: ["Toilet block", "Sink", "Hand dryer"] },
          { name: "Air and water", opens: "Free, so they stop", gives: ["Air hose", "Water tap", "Windscreen squeegee"] },
          { name: "Showers", opens: "For truckies", gives: ["Shower room", "Towels", "Shower tokens"], needs: "Bowsers" },
          { name: "Ice machine", opens: "Bags of ice", gives: ["Ice machine", "Bags of ice", "Cooler"], needs: "Night sales" },
          { name: "Lounge", opens: "Drivers rest here", gives: ["Lounge chair", "Television", "Drivers' lockers"], needs: "Night shift" },
        ],
      },
      {
        name: "Steel",
        icon: "tin_bits",
        steps: [
          { name: "Truck springs", opens: "Steel from scrap", gives: ["Truck spring", "Steel bars", "Quench tank"] },
          { name: "Steel tools", opens: "The next set up", gives: ["Steel pickaxe", "Steel axe", "Steel scythe"], replaces: ["Iron pickaxe", "Iron axe", "Iron scythe"] },
          { name: "Girders", opens: "Wide roofs, no posts", gives: ["Steel girder", "Wide roof", "Welder"], needs: "Order truck" },
          { name: "Sheet steel", opens: "Benches and shelves", gives: ["Steel sheet", "Steel bench", "Steel shelves"], needs: "Drinks" },
          { name: "Big tanks", opens: "Store much more", gives: ["Big fuel tank", "Concrete water tank", "Tank gauge"], needs: "Diesel", replaces: ["Buried tank"] },
        ],
      },
      {
        name: "Walls and roofs",
        icon: "bricks",
        steps: [
          { name: "Concrete", opens: "Free with the chapter", gives: ["Cement mixer", "Concrete wall", "Long window", "Steel door", "Concrete floor"] },
          { name: "Concrete roofs", opens: "Thick, with steel inside", gives: ["Flat slab roof", "Zigzag roof"], needs: "Truck springs" },
          { name: "Enamel panels", opens: "Glossy white with a stripe", gives: ["Enamel wall", "Strip window", "Automatic doors", "Speckled floor"], needs: "Steel tools" },
          { name: "Panel roofs", opens: "Lit up at night", gives: ["Lit box roof", "Wing roof"], needs: "Girders" },
        ],
      },
    ],
  },
  {
    name: "The Garage",
    trades: "Mechanic, Towie",
    place: "The wreckers. Machine parts.",
    walls: ["Ribbed steel", "wreck panels"],
    benches: ["Engine stand", "Lathe", "Power mill"],
    last: "Get a wreck running. The first thing it hauls home is an old pub's bar",
    branches: [
      {
        name: "Repairs",
        icon: "hammer",
        steps: [
          { name: "Workshop", opens: "Pit and hoist", gives: ["Oil trap", "Hoist", "Service pit", "Tool chest"] },
          { name: "Finding faults", opens: "Listen and look", gives: ["Torch", "Stethoscope", "Fault sheet"] },
          { name: "Proper fixes", opens: "Work out why it broke", gives: ["Spanner set", "New hoses", "Repair log"], needs: "Parts shelf" },
          { name: "Panel beating", opens: "Dents and paint", gives: ["Panel hammer", "Spray gun", "Car paint"], needs: "Car wash" },
          { name: "Engines", opens: "Full rebuilds", gives: ["Engine stand", "Engine crane", "Rebuilt engine"], needs: "Wreck yard" },
        ],
      },
      {
        name: "Towing",
        icon: "truck",
        steps: [
          { name: "Breakdowns", opens: "Calls on the radio", gives: ["Breakdown calls", "Callout map"] },
          { name: "Tow truck", opens: "Bring them in", gives: ["Tow truck", "Tow hook", "Flashing light"] },
          { name: "Roadside", opens: "Fix it out there", gives: ["Roadside kit", "Jump leads", "Warning triangle"], needs: "Finding faults" },
          { name: "Wreck yard", opens: "Strip for parts", gives: ["Wreck bays", "Stripped parts", "Old hubcap"], needs: "Trailer" },
          { name: "Paddock bombs", opens: "Race old wrecks", gives: ["Paddock bomb", "Dirt track", "Chequered flag"], needs: "Tyres" },
        ],
      },
      {
        name: "Your ute",
        icon: "ute",
        steps: [
          { name: "Old ute", opens: "Fix it and drive", gives: ["Your own ute", "Ute keys", "Fuel can"] },
          { name: "Paint", opens: "Colours and stripes", gives: ["Paint tins", "Stripes", "Number plates"] },
          { name: "Trailer", opens: "Haul big loads", gives: ["Trailer", "Tie-down straps", "Load cover"], needs: "Tow truck" },
          { name: "Town runs", opens: "Sell in Tallowwood", gives: ["Market crates", "Town stall", "Delivery list"], needs: "Proper fixes" },
          { name: "Second ute", opens: "One each way", gives: ["Second ute", "Second set of keys"], needs: "Panel beating" },
        ],
      },
      {
        name: "Power",
        icon: "find_traffic_light",
        steps: [
          { name: "Generator", opens: "Petrol power for big machines", gives: ["Generator", "Power leads"] },
          { name: "Wiring", opens: "Lights and switches", gives: ["Light switch", "Power point", "Ceiling light", "Ceiling fan"], replaces: ["Hanging lamp", "Wall lamp"] },
          { name: "Solar", opens: "Free by day", gives: ["Solar panel", "Sun meter"], needs: "Shed roofs" },
          { name: "Batteries", opens: "Stored for night", gives: ["Battery bank", "Charge gauge"], needs: "Roadside", replaces: ["Generator"] },
          { name: "Backup", opens: "Rides out storms", gives: ["Storm switch", "Emergency lights"], needs: "Milker" },
        ],
      },
      {
        name: "Machines",
        icon: "find_tractor_seat",
        steps: [
          { name: "Pump", opens: "Waters whole fields", gives: ["Water pump", "Steel water tower", "Field sprayer"], replaces: ["Sprinkler", "Wide sprinkler"] },
          { name: "Tractor", opens: "Plough and harvest", gives: ["Tractor", "Plough", "Harvester"], replaces: ["Steel scythe"] },
          { name: "Power mill", opens: "Flour by the sack", gives: ["Power mill", "Flour sacks"], needs: "Wiring", replaces: ["Hand mill"] },
          { name: "Milker", opens: "Milks the mob", gives: ["Milking machine", "Milk tank"], needs: "Solar", replaces: ["Milk pail"] },
          { name: "Hoppers", opens: "Feed other machines", gives: ["Hopper", "Chute", "Feeder"], needs: "Batteries" },
        ],
      },
      {
        name: "Parts",
        icon: "find_truck_grille",
        steps: [
          { name: "Parts shelf", opens: "Sell the common ones", gives: ["Parts shelf", "Spark plugs", "Filters", "Fan belts"] },
          { name: "Lathe", opens: "Turn your own", gives: ["Lathe", "Bolts", "Bushes"] },
          { name: "Castings", opens: "Gears and pulleys", gives: ["Casting moulds", "Gears", "Pulleys"], needs: "Tractor" },
          { name: "Tyres", opens: "Patch and fit", gives: ["Tyre rack", "Patch kit", "Wheel balancer"], needs: "Roadside" },
          { name: "Rare orders", opens: "Old truck parts", gives: ["Parts catalogue", "Rare part", "Chrome grille"], needs: "Town runs" },
        ],
      },
      {
        name: "Yard",
        icon: "parking",
        steps: [
          { name: "Asphalt", opens: "Roads that match the highway", gives: ["Asphalt road", "Give way line", "Stop line", "Speed hump"], replaces: ["Gravel road"], at: "part", now: ["Asphalt road", "Give way line", "Stop line"] },
          { name: "Car wash", opens: "Clean while they eat", gives: ["Car wash bay", "Buckets and sponges", "Wax"] },
          { name: "Truck wash", opens: "Bigger brushes", gives: ["Truck wash bay", "Big brushes", "Water gun"], needs: "Pump" },
          { name: "Charging", opens: "Electric cars stay longer", gives: ["Car charger", "Charging bay"], needs: "Solar" },
          { name: "Road trains", opens: "Huge bays", gives: ["Road train bay", "Road trains", "Turning circle"], needs: "Tyres" },
        ],
      },
      {
        name: "Walls and roofs",
        icon: "bricks",
        steps: [
          { name: "Ribbed steel", opens: "Free with the chapter", gives: ["Ribbed steel wall", "High window", "Roller door", "Painted concrete floor"] },
          { name: "Shed roofs", opens: "Big and simple", gives: ["Spinning vent roof", "Skylight roof"], needs: "Workshop" },
          { name: "Wreck panels", opens: "Old car doors and bonnets", gives: ["Car door wall", "Windscreen window", "Tailgate door", "Checker plate floor"], needs: "Tow truck" },
          { name: "Wreck roofs", opens: "Whatever fits", gives: ["Bonnet roof", "Old bus roof"], needs: "Trailer" },
        ],
      },
    ],
  },
  {
    name: "The Pub",
    trades: "Quizmaster, Brewer, Muso",
    place: "The old sawmill. Hardwood.",
    walls: ["Sandstone", "hardwood frame"],
    benches: ["Brewing kettle", "Fruit press", "Joiner's bench"],
    last: "Fill the house on opening night. There aren't enough beds to go round",
    branches: [
      {
        name: "Bistro",
        icon: "crockery",
        steps: [
          { name: "Table orders", opens: "Carry pad and plates", gives: ["Waiter's pad", "Pub table", "Stacked plates"] },
          { name: "Classics", opens: "Parmy, steak, chips", gives: ["Chicken parmy", "Eggplant parmy", "Steak and chips", "Schnitzel"] },
          { name: "Courses", opens: "Entree to dessert", gives: ["Garlic bread", "Soup of the day", "Sticky date pudding", "Pavlova"], needs: "Soft drinks" },
          { name: "Sunday roast", opens: "A weekly crowd", gives: ["Sunday roast", "Carving board", "Gravy boat"], needs: "Beer garden" },
          { name: "Banquets", opens: "Whole long tables", gives: ["Banquet table", "Shared platters", "Candelabra"], needs: "Upstairs" },
        ],
      },
      {
        name: "Bar",
        icon: "old_cordial_bottle",
        steps: [
          { name: "Taps", opens: "Pour it right", gives: ["Beer taps", "Pub glasses", "Bar counter", "Coasters"] },
          { name: "Soft drinks", opens: "Lemonade, spiders", gives: ["Lemonade", "Ice cream spider", "Cordial"] },
          { name: "Cellar", opens: "Keep kegs cold", gives: ["Pub cellar", "Kegs", "Cellar cooler"], needs: "Ginger beer" },
          { name: "Cocktails", opens: "Mixed from the garden", gives: ["Cocktail shaker", "Fruit cocktail", "No-alcohol cocktail"], needs: "Cider" },
          { name: "Happy hour", opens: "Early crowds", gives: ["Happy hour board", "Bar bell", "Bar snacks"], needs: "Dance floor" },
        ],
      },
      {
        name: "Brewing",
        icon: "wheat",
        steps: [
          { name: "Ginger beer", opens: "Ready in days", gives: ["Ginger", "Ginger beer", "Swing-top bottles"] },
          { name: "Beer", opens: "Grain and hops", gives: ["Brewing kettle", "Hop vines", "Pale ale", "Dark ale"] },
          { name: "Cider", opens: "From orchard fruit", gives: ["Apple trees", "Fruit press", "Cider"], needs: "Joinery" },
          { name: "Barrels", opens: "Ages for weeks", gives: ["Oak barrels", "Barrel rack", "Aged ale"], needs: "Cellar" },
          { name: "House brews", opens: "Named by you", gives: ["Your own brew", "Brew labels", "Tasting paddle"], needs: "Contests" },
        ],
      },
      {
        name: "Stage",
        icon: "note",
        steps: [
          { name: "Jukebox", opens: "Your radio songs", gives: ["Jukebox", "Record sleeves"] },
          { name: "Instruments", opens: "Pick one up and play", gives: ["Guitar", "Piano", "Drum kit", "Harmonica"] },
          { name: "Your band", opens: "Play together", gives: ["Stage", "Microphone stand", "Set list"], needs: "Raffles" },
          { name: "Dance floor", opens: "Moves tables aside", gives: ["Dance floor", "Mirror ball", "Coloured lights"], needs: "Joinery" },
          { name: "Big gig", opens: "Your own posters fill the car park", gives: ["Outdoor stage", "Speakers", "Tickets", "Gig poster"], needs: "Back rooms" },
        ],
      },
      {
        name: "Games",
        icon: "coin",
        steps: [
          { name: "Darts and pool", opens: "Players can play", gives: ["Dartboard", "Pool table", "Cues"] },
          { name: "Raffles", opens: "Win a meat tray", gives: ["Raffle tickets", "Raffle drum", "Meat tray"] },
          { name: "Trivia", opens: "About your own stop", gives: ["Trivia cards", "Buzzers", "Trivia board"], needs: "Classics" },
          { name: "Contests", opens: "Pie eating, arm wrestling", gives: ["Contest table", "Pie eating contest", "Champion's belt"], needs: "Courses" },
          { name: "Pokies", opens: "Can be switched off", gives: ["Pokies", "Off switch"], needs: "Cocktails" },
        ],
      },
      {
        name: "The building",
        icon: "house",
        steps: [
          { name: "Old bar", opens: "Rescue and restore", gives: ["Old bar", "Brass rail", "Restored bar stools"] },
          { name: "Fireplace", opens: "Warm winter nights", gives: ["Fireplace", "Wood basket", "Hearth rug"] },
          { name: "Beer garden", opens: "Tables under lights", gives: ["Garden tables", "Shade umbrella", "Festoon lights"], needs: "Joinery" },
          { name: "Back rooms", opens: "Four simple beds", gives: ["Four back rooms", "Wash basin", "Room keys"], needs: "Cellar" },
          { name: "Balcony", opens: "Looks over the road", gives: ["Balcony", "Iron lace railing", "Balcony table"], needs: "Upstairs" },
        ],
      },
      {
        name: "Timber",
        icon: "planks",
        steps: [
          { name: "Sawmill", opens: "Cut hardwood", gives: ["Hardwood logs", "Hardwood planks", "Mill saw"] },
          { name: "Joinery", opens: "Fits without nails", gives: ["Joiner's bench", "Hand plane", "Jointed frame"] },
          { name: "Carving", opens: "Signs and posts", gives: ["Carving tools", "Carved sign", "Carved post"], needs: "Fireplace" },
          { name: "Upstairs", opens: "Second floors", gives: ["Stairs", "Upper floor", "Upstairs railing"], needs: "Hardwood frame" },
          { name: "Fine work", opens: "The best furniture", gives: ["Fine table", "Fine chair", "Grandfather clock"], needs: "Barrels" },
        ],
      },
      {
        name: "Walls and roofs",
        icon: "bricks",
        steps: [
          { name: "Sandstone", opens: "Free with the chapter", gives: ["Sandstone wall", "Stone arch window", "Studded door", "Flagstone floor"] },
          { name: "Stone roofs", opens: "Grey slate", gives: ["Steep slate roof", "Chimney roof"], needs: "Old bar" },
          { name: "Hardwood frame", opens: "Dark beams, pale walls", gives: ["Beam wall", "Leadlight window", "Swing doors", "Polished hardwood floor"], needs: "Joinery" },
          { name: "Pub roofs", opens: "Deep shade all round", gives: ["Curved verandah roof", "Corner turret"], needs: "Carving" },
        ],
      },
    ],
  },
  {
    name: "The Motel",
    trades: "Motel Keeper, Fisho",
    place: "The coast. Tiles and pipes.",
    walls: ["Breeze blocks", "crazy stone"],
    benches: ["Washing tub"],
    last: "Fill every room for the holidays. The guests all want your food by the box",
    branches: [
      {
        name: "Rooms",
        icon: "bed",
        steps: [
          { name: "First rooms", opens: "Keys and beds", gives: ["Motel room", "Double bed", "Room key", "Room number"], replaces: ["Four back rooms"] },
          { name: "Thin walls", opens: "Who sleeps by whom", gives: ["Wall padding", "Quiet sign", "Snore chart"] },
          { name: "Family rooms", opens: "Bunks and cots", gives: ["Bunk bed", "Cot", "Toy box"], needs: "Bathrooms" },
          { name: "Suites", opens: "The best room there is", gives: ["King bed", "Spa bath", "Minibar"], needs: "Hot water" },
          { name: "Themed rooms", opens: "Design your own", gives: ["Theme sets", "Feature wall", "Novelty lamp"], needs: "Crazy stone" },
        ],
      },
      {
        name: "Upkeep",
        icon: "tea_towels",
        steps: [
          { name: "Linen", opens: "Make every bed, in your own cloth", gives: ["Sheets", "Pillows", "Linen shelf"] },
          { name: "Laundry", opens: "Wash and line dry", gives: ["Washing tub", "Clothes line", "Laundry basket"] },
          { name: "Cleaning cart", opens: "Room to room", gives: ["Cleaning cart", "Feather duster", "Little soaps"], needs: "Bookings" },
          { name: "Cleaners", opens: "Staff do the rounds", gives: ["Cleaner job", "Cleaning roster", "Cleaner's apron"], needs: "Family rooms" },
          { name: "Lost property", opens: "Find the owner", gives: ["Lost property box", "Lost suitcase", "Left-behind letters"], needs: "Reviews" },
        ],
      },
      {
        name: "Plumbing",
        icon: "find_hand_pump",
        steps: [
          { name: "Pipes", opens: "Hot and cold in every room", gives: ["Copper pipes", "Tap", "Drain"] },
          { name: "Bathrooms", opens: "One for each room", gives: ["Bath", "Shower screen", "Basin", "Mirror"] },
          { name: "Hot water", opens: "Boiler, then solar", gives: ["Boiler", "Solar water heater", "Hot tap"], needs: "Laundry" },
          { name: "Tiles", opens: "Fire your own", gives: ["Tile kiln", "Wall tiles", "Patterned tiles"], needs: "Beach day" },
          { name: "Fountains", opens: "Purely for show", gives: ["Garden fountain", "Wall fountain", "Wishing pool"], needs: "Mini golf" },
        ],
      },
      {
        name: "Mornings",
        icon: "sun",
        steps: [
          { name: "Trays", opens: "Breakfast at the door", gives: ["Breakfast tray", "Toast rack", "Teapot", "Door hatch"] },
          { name: "Buffet", opens: "Feeds everyone", gives: ["Buffet table", "Cereal jars", "Juice jug", "Hot trays"] },
          { name: "Wake-ups", opens: "4:30 for truckies", gives: ["Alarm clock", "Wake-up list", "Door knocker"], needs: "Thin walls" },
          { name: "Lunch boxes", opens: "For the road", gives: ["Lunch tin", "Packed lunch", "Thermos"], needs: "Fishing comps" },
          { name: "Late checkout", opens: "Lazy Sundays", gives: ["Do not disturb sign", "Late breakfast"], needs: "Cleaners" },
        ],
      },
      {
        name: "Outdoors",
        icon: "pot_frangipani",
        steps: [
          { name: "Caravans", opens: "Powered sites", gives: ["Caravan site", "Power pole", "Caravans"] },
          { name: "Camp kitchen", opens: "Guests cook", gives: ["Camp stove", "Shared sink", "Long table"] },
          { name: "Playground", opens: "Families stay longer", gives: ["Slide", "Swings", "Climbing frame", "Sandpit"], needs: "Bookings" },
          { name: "Mini golf", opens: "Build each hole", gives: ["Mini golf holes", "Putters", "Windmill hole", "Score card"], needs: "Family rooms" },
          { name: "Pool", opens: "Dig it, tile it", gives: ["Swimming pool", "Pool ladder", "Sun lounge", "Pool toys"], needs: "Tiles" },
        ],
      },
      {
        name: "Trips",
        icon: "old_fishing_reel",
        steps: [
          { name: "Beach day", opens: "Your first coast visit", gives: ["Coast trip", "Beach towel", "Sandcastle", "Shells"] },
          { name: "Fishing", opens: "Rods, the jetty, seafood", gives: ["Sea rod", "Tackle box", "Jetty", "Fresh fish"] },
          { name: "Fishing comps", opens: "Biggest catch wins", gives: ["Weigh-in scales", "Catch board", "Fishing trophy"], needs: "Camp kitchen" },
          { name: "Boat trips", opens: "Whales in winter", gives: ["Boat tickets", "Life jackets", "Whale watching"], needs: "Wake-ups" },
          { name: "Tour bus", opens: "Guests come too", gives: ["Tour bus", "Tour map", "Guide's flag"], needs: "Lunch boxes" },
        ],
      },
      {
        name: "Front desk",
        icon: "book",
        steps: [
          { name: "Guest book", opens: "What they said", gives: ["Front desk", "Guest book", "Desk bell"] },
          { name: "Bookings", opens: "Plan the week", gives: ["Bookings calendar", "Key rack", "Vacancy sign"] },
          { name: "Postcards", opens: "Sent home, bring more", gives: ["Postcard rack", "Stamps", "Post box"], needs: "Beach day" },
          { name: "Reviews", opens: "Shape your crowd", gives: ["Review board", "Star rating"], needs: "Cleaning cart" },
          { name: "Peak season", opens: "Prices and queues", gives: ["Room rates", "Queue ropes", "Spare beds"], needs: "Suites" },
        ],
      },
      {
        name: "Walls and roofs",
        icon: "bricks",
        steps: [
          { name: "Breeze blocks", opens: "Free with the chapter", gives: ["Breeze block wall", "Block screen", "Sliding glass door", "Motel carpet"] },
          { name: "Motel roofs", opens: "Low and wide", gives: ["Butterfly roof", "Wide flat roof"], needs: "First rooms" },
          { name: "Crazy stone", opens: "Odd flat stones, fitted by eye", gives: ["Crazy stone wall", "Picture window", "Bright front door", "Crazy stone floor"], needs: "Camp kitchen" },
          { name: "Seaside roofs", opens: "You'd stop to take a photo", gives: ["A-frame roof", "Shell roof"], needs: "Postcards" },
        ],
      },
    ],
  },
  {
    name: "The Cannery",
    trades: "Foreman, Tinkerer",
    place: "The port. Tinplate.",
    walls: ["Riveted plate", "pressed tin"],
    benches: ["Copper kettle", "Pressure cooker", "Capper", "Can filler", "Bottle filler", "Tin bath", "Can press", "Lid sealer", "Label machine", "Test bench"],
    last: "Fill an order for the whole state. Then keep going",
    branches: [
      {
        name: "Canning",
        icon: "find_lunch_tin",
        steps: [
          { name: "Big kettles", opens: "Copper, for batches", gives: ["Copper kettle", "Stirring paddle", "Steam pipe"] },
          { name: "Tinned fruit", opens: "Pineapple first", gives: ["Tinned pineapple", "Tinned strawberries", "Fruit corer"], needs: "Tinplate" },
          { name: "Soups", opens: "Your café recipes", gives: ["Tinned pumpkin soup", "Tinned soup of the day"], needs: "Can press" },
          { name: "Stews", opens: "From paddock and stove", gives: ["Tinned beef stew", "Tinned veggie curry", "Pressure cooker"], needs: "Lids" },
          { name: "Ready meals", opens: "Whole dinners", gives: ["Tinned dinner", "Camp meal", "Meal box"], needs: "Control room" },
        ],
      },
      {
        name: "Bottling",
        icon: "old_cordial_bottle",
        steps: [
          { name: "Bottle line", opens: "Uses your glass", gives: ["Bottle rack", "Bottle washer", "Capper"] },
          { name: "Cordials", opens: "Fruit and sugar", gives: ["Pineapple cordial", "Strawberry cordial", "Cordial label"] },
          { name: "Sauces", opens: "Your best one", gives: ["Bottled tomato sauce", "Bottled relish", "Barbecue sauce"], needs: "Test kitchen" },
          { name: "Brews", opens: "The pub's drinks", gives: ["Bottled ginger beer", "Bottled ale", "Six-pack"], needs: "Sorters" },
          { name: "Hampers", opens: "A bit of everything", gives: ["Gift hamper", "Ribbon", "Christmas hamper"], needs: "Awards" },
        ],
      },
      {
        name: "Machines",
        icon: "find_wagon_wheel",
        steps: [
          { name: "Belts", opens: "Move it along", gives: ["Conveyor belt", "Belt corner", "Belt lift"] },
          { name: "Fillers", opens: "Measure and pour", gives: ["Can filler", "Bottle filler", "Measuring dial"] },
          { name: "Sorters", opens: "Split by kind", gives: ["Sorter", "Sorting gate", "Reject bin"], needs: "Tinned fruit" },
          { name: "Control room", opens: "Run it from one spot", gives: ["Control desk", "Big lever", "Warning bell"], needs: "Foreman" },
          { name: "Contraptions", opens: "Wild ones, just because", gives: ["Marble run", "Giant hand", "Whistle organ"], needs: "Tours" },
        ],
      },
      {
        name: "Tin",
        icon: "old_kero_tin",
        steps: [
          { name: "Tinplate", opens: "Steel dipped in tin", gives: ["Tin bath", "Tinplate sheets", "Handmade cans"] },
          { name: "Can press", opens: "Stamp your own", gives: ["Can press", "Empty cans"], replaces: ["Handmade cans"] },
          { name: "Lids", opens: "Seals that hold", gives: ["Can lids", "Lid sealer", "Seal tester"], needs: "Fillers" },
          { name: "Recycling", opens: "Old cans come back", gives: ["Can return bin", "Can crusher", "Melted tin"], needs: "Own trucks" },
          { name: "Fancy tins", opens: "Collectors want them", gives: ["Biscuit tin", "Christmas tin", "Numbered tin"], needs: "Awards" },
        ],
      },
      {
        name: "Brand",
        icon: "sign",
        steps: [
          { name: "Labels", opens: "From your print bench", gives: ["Label machine", "Your can label", "Glue pot"] },
          { name: "Test kitchen", opens: "Try new mixes", gives: ["Test bench", "Taste testers", "Recipe file"] },
          { name: "Adverts", opens: "On your radio", gives: ["Jingle", "Radio advert", "Billboard"], needs: "Cordials" },
          { name: "Awards", opens: "Judged each year", gives: ["Award ribbon", "Trophy cabinet", "Winner's sticker"], needs: "Soups" },
          { name: "Famous range", opens: "Everyone knows it", gives: ["Famous range stand", "Collector's set"], needs: "Brews" },
        ],
      },
      {
        name: "Freight",
        icon: "truck",
        steps: [
          { name: "Crates", opens: "Pack and stack", gives: ["Packing crates", "Pallet", "Straps"] },
          { name: "Loading bays", opens: "Several trucks", gives: ["Loading dock", "Loading ramp", "Forklift"] },
          { name: "Own trucks", opens: "Your name on them", gives: ["Your own truck", "Painted doors", "Delivery map"], needs: "Labels" },
          { name: "Rail siding", opens: "Loads by train", gives: ["Rail track", "Goods train", "Loading crane"], needs: "Adverts" },
          { name: "Exports", opens: "Ships from the port", gives: ["Shipping container", "Export papers", "Port trip"], needs: "Stews" },
        ],
      },
      {
        name: "Crew",
        icon: "contacts",
        steps: [
          { name: "Shifts", opens: "Day and night", gives: ["Time clock", "Shift roster", "Crew uniforms"] },
          { name: "Canteen", opens: "Fed by your café", gives: ["Canteen", "Canteen tables", "Tea urn"] },
          { name: "Foreman", opens: "Runs a line", gives: ["Foreman job", "Clipboard", "Hard hat"], needs: "Loading bays" },
          { name: "Tours", opens: "Motel guests visit", gives: ["Viewing walkway", "Tour guide", "Free samples"], needs: "Pressed tin" },
          { name: "Big orders", opens: "They never stop", gives: ["Order board", "State order", "Order of the month"], needs: "Rail siding" },
        ],
      },
      {
        name: "Walls and roofs",
        icon: "bricks",
        steps: [
          { name: "Riveted plate", opens: "Free with the chapter", gives: ["Riveted wall", "Factory window", "Big sliding door", "Grate floor"] },
          { name: "Factory roofs", opens: "Glass to let the day in", gives: ["Sawtooth roof", "Raised glass roof"], needs: "Belts" },
          { name: "Pressed tin", opens: "Your own pattern, off the can press", gives: ["Pressed tin wall", "Porthole window", "Tin door", "Pressed tin floor"], needs: "Can press" },
          { name: "Tin roofs", opens: "Shaped like your cans", gives: ["Can lid roof", "Ribbed barrel roof"], needs: "Lids" },
        ],
      },
    ],
  },
];

export type Placed = Step & { branch: number; row: number; after?: string };

// Every step by its name, with where it is. It stops at a link that can't work.
export function placed(chapter: Chapter): Map<string, Placed> {
  const all = new Map<string, Placed>();
  chapter.branches.forEach((branch, at) =>
    branch.steps.forEach((step, row) => {
      if (all.has(step.name)) throw new Error(`${chapter.name} has two steps called ${step.name}`);
      all.set(step.name, { ...step, branch: at, row, after: branch.steps[row - 1]?.name });
    }),
  );
  for (const step of all.values()) {
    if (!step.needs) continue;
    const other = all.get(step.needs);
    if (!other || other.branch === step.branch || other.row >= step.row) throw new Error(`${chapter.name}: ${step.name} can't need ${step.needs}`);
  }
  return all;
}

// Everything a step takes, itself included.
export function takes(all: Map<string, Placed>, name: string, got = new Set<string>()): Set<string> {
  const step = all.get(name);
  if (!step || got.has(name)) return got;
  got.add(name);
  if (step.after) takes(all, step.after, got);
  if (step.needs) takes(all, step.needs, got);
  return got;
}
