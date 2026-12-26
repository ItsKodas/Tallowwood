// The facts the pages share, so each is only written once.
export const SITE = {
  url: "https://tallowwood.dev",
  name: "Tallowwood",
  tagline: "Turn a patch of Queensland bush into a truck stop with your friends.",
  description:
    "Tallowwood is a co-op truck stop game for up to ten friends, or just you. Clear the bush, grow and bake the food, put up the shop a wall at a time, dig your own mine, and feed whoever pulls in off an old Queensland highway.",
  maker: "Koda",
  github: "https://github.com/ItsKodas/Tallowwood",
  releases: "https://github.com/ItsKodas/Tallowwood/releases",
  // Always the newest one, with its notes and its zip. It's where Play now goes.
  newest: "https://github.com/ItsKodas/Tallowwood/releases/latest",
  steamId: 5902640,
  steam: "https://store.steampowered.com/app/5902640",
  // What Steam's page was last known to be, for when Steam can't be asked: hidden, coming or out. Change it at each step.
  steamKnown: "hidden",
  steamDate: "2027-02-01",
  steamDay: "1 February 2027",
  players: 10,
  country: "The Glass House Mountains are on the Country of the Jinibara and Kabi Kabi peoples.",
} as const;

export const PAGES = [
  { href: "/", name: "Home" },
  { href: "/roadmap", name: "Roadmap" },
  { href: "/research", name: "Research" },
  { href: "/whats-new", name: "What's new" },
] as const;

export const at = (path: string) => (path === "/" ? SITE.url : SITE.url + path);

// How a page looks when it's shared. A page that says any of it has to say all of it.
export const sharing = (page: { title: string; description: string; url: string }) => ({
  type: "website" as const,
  siteName: SITE.name,
  locale: "en_AU",
  images: [
    {
      url: "/share.png",
      width: 1200,
      height: 630,
      alt: "The Tallowwood title screen: the last sun on the Glass House Mountains, with trucks and cars driving home on the highway below.",
    },
  ],
  ...page,
});

// The game version the pictures of it are from, and which trailer it is. Browsers and Cloudflare keep those for a day, so change
// these whenever they change, or people keep seeing the old ones.
const FILMED = "0.17.0";
const TRAILER_CUT = 3;
export const shot = (name: string) => `/shots/${name}.webp?v=${FILMED}`;
export const TRAILER = `/video/tallowwood-trailer.mp4?v=cut${TRAILER_CUT}`;
