// What the pages say. Everything about the game here is true of the newest release.
import { SITE } from "./site";
import type { OnSteam } from "./steam";

export const PLAYED = [
  {
    shot: "clearing",
    title: "Start with bush and an axe",
    words: "You get wild land, a run-down shack and a few tools. Clear what you need, keep the trees you like and dig a garden in the red dirt.",
    alt: "Four players in the forest beside the highway. One swings a pickaxe in a cloud of dust while another digs a garden bed.",
    side: "right",
  },
  {
    shot: "stall",
    title: "Build it a wall at a time",
    words: "Floors, walls, doors, serving windows and a roof that works itself out. Put down what you want and your character gets to work. Short on timber? It waits until you've got enough.",
    alt: "Four players hammering together a small timber shop with a tiled roof, beside a road sign that reads Tallowwood.",
    side: "left",
  },
  {
    shot: "first-dusk",
    title: "Sell whatever you like",
    words: "Start with veggies and salads, then open up a flour mill, a brick oven and a deep fryer. A fruit stall can pay its way, and so can a bakery or a hot chip window.",
    alt: "Dusk at the truck stop. Two players serve at the counter, a traveller cooks on the barbecue, and a car pulls in with its headlights on.",
    side: "right",
  },
  {
    shot: "rush",
    title: "Then the sun goes down",
    words: "Traffic peaks at dusk. Headlights turn in, the queue grows, and you find out whether you made enough that day.",
    alt: "The evening rush. String lights glow over a busy timber shop while drivers queue and cars pull in from the highway.",
    side: "left",
  },
] as const;

export const TOGETHER = [
  ["Up to ten of you on one piece of land", "Four to six is about right for a busy night. One of you hosts and sends the rest a join code."],
  ["Everyone pitches in", "Anyone can farm, cook, build or serve, and everyone's work earns points towards what the whole stop can make next."],
  ["Hire the rest", "Staff can serve, prep food, stock shelves and plant, water and pick the garden, whether you're short a mate or playing on your own."],
  ["Ride into town", "Ring Wal's Cabs and take the trip together. Dot sells seeds, Col sells camp chairs, and Ray sells radios."],
] as const;

// The home page links straight to this one.
export const INSTALL = "How do I install it?";

// size is null when GitHub couldn't be asked.
export const QUESTIONS = (release: { version: string; size: string | null; steam: OnSteam }) =>
  [
    ["Can I play it now?", `Yes. Version ${release.version} is free on GitHub, and Play now takes you there. It's an early version, so expect rough edges and big changes.`],
    [INSTALL, `Press Play now, and on GitHub, under Assets, get the zip with windows in its name${release.size ? ` (${release.size})` : ""}. The ones called Source code won't run. Unzip all of it into a new folder, keep the files together, then open Tallowwood.exe. Windows may warn you, because the game isn't signed yet. If you're happy to go on, press More info, then Run anyway.`],
    ["When is it on Steam?", release.steam === "out" ? "Now. It's in early access." : `Early access on Steam is planned for ${SITE.steamDay}.`],
    ["Can I play by myself?", "Yes. It works solo, you can hire staff to help, and opening the menu pauses the game while nobody else is in it."],
    ["How do I play with friends?", "One of you presses Co-op, then Host. Press Esc, then Invite friends, and send the join code. Everyone else presses Co-op, pastes the code and presses Join. You all need the same version. If Windows asks about the firewall, the host needs to allow it. If the host's router won't open by itself, the Invite friends page says which port to forward. The code has the host's internet address in it, so only send it to people you trust."],
    ["What does it run on?", "Windows, 64-bit. There's no Mac or Linux version."],
    ["Was AI used to make it?", "Yes. Tallowwood uses AI for its code, which also draws the pixel art and makes the sound effects, for its writing, this site's included, and for its music. I'm making it on my own and don't have the money to pay artists, musicians and writers yet. I plan to put most of what the game earns into paying them and replacing the AI-made content with their work."],
  ] as const;

export type Stop = { sign: string; intro: string; list: readonly (readonly [string, string])[]; look?: "plain" | "steam" };

export const road = (steam: OnSteam): readonly Stop[] => [
  {
    sign: "Out now",
    intro: "All of this is in the version you can download today. Some of it opens up as you play.",
    list: [
      ["Building", "Shops, sheds, kitchens and car parks, put up piece by piece, on your own or together."],
      ["Farming", "Till it, plant it, water it before it wilts and pick it when it's ripe, or mark out fields on your phone for staff to look after."],
      ["Cooking and baking", "A prep table for salads and sandwiches, a deep fryer, and a brick oven for bread, pies and sausage rolls."],
      ["Staff", "People to serve, prep, stock and farm when there aren't enough of you."],
      ["The town", "A cab ride away, with locals strolling the main street and shops that sell things you can't get at home."],
      ["A copper mine", "Get past the fallen rocks and dig your own tunnels in the pitch dark. What you dig stays dug."],
      ["Scrap and smelting", "Pull old metal apart, melt it, pour it yourself, and make bronze tools."],
      ["Signs that sell", "Put up to three things on your road sign to bring drivers in, and a meal on each menu board to tempt them."],
      ["Research", "Things to open up, paid for with points everyone earns by playing."],
    ],
  },
  {
    sign: "Next update",
    intro: "This is built, and comes with the next version.",
    list: [
      ["Cosier buildings", "Thicker walls, deeper roofs and a chimney over the oven."],
      ["Real roads", "Gravel first, then asphalt with painted lines, joined up to the highway."],
      ["A mailbox and a newspaper", "Somewhere for deliveries to turn up, and the local paper to read."],
      ["Iron", "Dig further into the hill, for when you've had your fill of copper."],
      ["Rain you can use", "It runs off your roof, down the gutters and through pipes to your sprinklers."],
    ],
  },
  {
    sign: "Steam",
    look: "steam",
    intro:
      steam === "out"
        ? "It's out in early access. The rest of this road gets there when it's ready."
        : `Early access on ${SITE.steamDay}. It's the only date on this road. Everything else gets there when it's ready.`,
    list: [],
  },
  {
    sign: "After that",
    intro: "More reasons to play it with your mates, and the start of the second chapter.",
    list: [
      ["A trade each", "Get known for your baking, your garden or your roofs. Anyone can still do any job."],
      ["Regulars", "Drivers who come back, learn your names and know who made the pie."],
      ["Big nights", "Ones you choose to take on, that need the whole crew."],
      ["The Paddock", "Chooks, cows and a dog to round them up, and more land to put them on."],
    ],
  },
  {
    sign: "Down the road",
    intro: "The plan is nine chapters, each with a tree of things to research. What's in the game now is about the size of the first. The rest are a long way off and could change, and the Research page has every step.",
    list: [
      ["The Café", "Coffee, cakes and a dining room."],
      ["The General Store", "Groceries, clothes, gifts and gold rings, a lot of it made by you."],
      ["The Servo", "Fuel out the front, a hotbox full of pies and your own radio station."],
      ["The Garage", "Fix what breaks down out on the highway, and get an old ute going."],
      ["The Pub", "Meals, music, trivia and a few beds out the back."],
      ["The Motel", "Somewhere for everyone to stay, and trips to the coast."],
      ["The Cannery", "Your own food in tins, sent all over the state."],
    ],
  },
];
