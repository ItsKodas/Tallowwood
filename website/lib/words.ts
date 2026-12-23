// What the pages say. Everything about the game here is true of the newest release.
import { SITE } from "./site";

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
    words: "Floors, walls, doors, serving windows and a roof that works itself out. Plan the lot for free, then anyone in the crew can put it up.",
    alt: "Four players hammering together a small timber shop with a tiled roof, beside a road sign that reads Tallowwood.",
    side: "left",
  },
  {
    shot: "first-dusk",
    title: "Sell whatever you like",
    words: "Grow veggies, grind your own flour, bake bread and pies, or drop chips in the fryer. A fruit stall can pay its way, and so can a bakery or a burger window.",
    alt: "Dusk at the truck stop. Two players serve at the counter, someone cooks on the barbecue, and a car pulls in with its headlights on.",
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
  ["Up to ten of you on one piece of land", "Four to six is about right for a busy night. Send friends a join code and they're in."],
  ["Nobody gets one job", "Anyone can farm, cook, build or serve, and everyone's work earns points towards what the whole stop can make next."],
  ["Hire the rest", "Staff can serve, prep food, stock shelves and look after the garden, whether you're short a mate or playing on your own."],
  ["Ride into town", "Ring Wal's Cabs and take the trip together. Dot sells seeds, Col sells camp chairs, and Ray sells radios."],
] as const;

export const QUESTIONS = (release: { version: string; size: string }) =>
  [
    ["Can I play it now?", `Yes. Version ${release.version} is free to download from this page. It's an early version, so expect rough edges and big changes.`],
    ["When is it on Steam?", `Early access on Steam is planned for ${SITE.steamDay}.`],
    ["Can I play by myself?", "Yes. It works solo, you can hire staff to help, and opening the menu pauses the game when nobody else is on."],
    ["How do I play with friends?", "One of you presses Co-op, then Host, and sends the join code from the Invite friends page. Everyone needs the same version. The code has the host's internet address in it, so only send it to people you trust."],
    ["What does it run on?", `Windows, 64-bit. The download is a ${release.size} zip: unzip it and open Tallowwood.exe. There's no Mac or Linux version.`],
    ["Why does Windows warn me about it?", "The game isn't signed yet, and Windows warns about any program it hasn't seen much of. If you're happy to go on, press More info, then Run anyway."],
    ["Was AI used to make it?", "Yes. Tallowwood uses AI for its code, which also draws the pixel art and makes the sound effects, for its writing, this site's included, and for its music. I'm making it on my own and don't have the money to pay artists, musicians and writers yet. I plan to put most of what the game earns into paying them and replacing the AI-made content with their work."],
  ] as const;

export type Stop = { sign: string; intro: string; list: readonly (readonly [string, string])[]; look?: "plain" | "steam" };

export const ROAD: readonly Stop[] = [
  {
    sign: "Out now",
    intro: "All of this is in the version you can download today.",
    list: [
      ["Building", "Shops, sheds, kitchens, car parks and gardens, planned from above and put up together."],
      ["Farming", "Till it, plant it, water it from a tank and pick it before it wilts."],
      ["Cooking and baking", "A prep table, a barbecue, a deep fryer and a brick oven for bread, pies and sausage rolls."],
      ["Staff", "People to serve, prep, stock and farm when there aren't enough of you."],
      ["The town", "A cab ride away, with shops and people who sell things you can't get at home."],
      ["The tree", "Six branches of things to open up, paid for with points everyone earns by playing."],
    ],
  },
  {
    sign: "Next update",
    intro: "I'm building and testing these now.",
    list: [
      ["A copper mine", "Ride out to an old mine and dig your own tunnels by torchlight. What you dig stays dug."],
      ["Scrap and smelting", "Break down old metal, melt it and pour it yourself."],
      ["A cab that waits", "Wal stays put until you're ready to go home."],
      ["One stockpile", "A single stockpile you build once, then choose what goes in it."],
    ],
  },
  {
    sign: "Steam",
    look: "steam",
    intro: `Early access on ${SITE.steamDay}. It's the only date on this road. Everything else gets there when it's ready.`,
    list: [],
  },
  {
    sign: "After that",
    intro: "What the mine leads to.",
    list: [
      ["Copper seams", "Follow a streak of green through the rock to a proper find."],
      ["Gold panning", "Wash the rubble you dig out and see what's left in the pan."],
      ["Blacksmithing", "A forge, an anvil and a trade of its own."],
      ["More of the town", "New places to go and more reasons to make the trip."],
    ],
  },
  {
    sign: "Down the road",
    intro: "Where I'd like it to end up. These are a long way off and could change.",
    list: [
      ["A servo", "Fuel out the front and a hotbox full of pies inside."],
      ["A garage", "Fix what breaks down out on the highway."],
      ["A pub", "Meals, regulars and somewhere for the truckies to stop for the night."],
      ["Full seasons", "Storms, the wet, the mild and the dry, each with its own crowd on the road."],
    ],
  },
];
