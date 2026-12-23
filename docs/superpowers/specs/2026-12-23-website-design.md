# tallowwood.dev

The owner bought tallowwood.dev on 23 December 2026 and asked for a website for the game.

## What it's for

Someone hears about Tallowwood, opens the site, and within ten seconds knows what it is and can download it. After that it's
where friends check what's new and what's coming, and where search engines find the game.

## What the owner decided

- A Next.js site in its own folder of this repo, that runs on their Portfolio's hosting.
- It links the Steam page, has a "Play now" button that opens the newest release's page on GitHub, not a zip, and has a roadmap.
- Really good SEO.
- It looks like the game. The art is the game's own at the game's own pixel size, never redrawn finer.

## What's on it

- **Home:** the game's title screen, moving, with the download and Steam signs on it. Then the game in pictures, playing
  together, the trailer, and questions people ask, including what AI made.
- **Roadmap:** a highway down the page with a road sign for each stretch. Only Steam's early access has a date.
- **What's new:** every release's notes.

## Approaches

1. **A Next.js site that renews its pages every ten minutes (picked).** The pages are ready-made HTML, which search engines
   and phones like, and a new release or a visible Steam page shows up by itself.
2. **A plain exported site.** Simpler to host, but every release would need the site built again.
3. **Pages in the Portfolio itself.** One less thing to run, but the owner wanted it in this repo, and the game's site
   shouldn't depend on the Portfolio's releases.

For the title screen, a video would have been simpler, but it's bigger, blurs the pixels and only fits one shape of screen.
Instead `website/art/title.gd` takes the real title screen apart and `website/lib/scene.ts` puts it together in the browser.

## Calls made along the way

- Everything said to be in the game is true of the newest release. Things built but not released are under "Next update".
- The Steam sign is grey until Valve lets the page be seen, then becomes a link by itself.
- The trailer is a smaller copy, 10 MB, and is only fetched when someone presses play.
- No tracking and no cookies, so there's no banner to click away.
- The site is hosted from its own branch, `website`, because the hosting rebuilds on every new commit.

## Not in it

Accounts, comments, a mailing list, a wiki, a shop, or translations.
