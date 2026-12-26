# tallowwood.dev

The website for the game: a home page with a download, a roadmap, and what's new. It's a Next.js app that stands on its own in
this folder.

    npm install
    npm run dev

- The words are in `lib/words.ts`, and the facts the pages share are in `lib/site.ts`.
- The newest version, its size and every release's notes are read from GitHub's releases every ten minutes. If GitHub can't be
  reached, the last good pages stay up. While it's being built or worked on, they come from `content/changelog.md` instead, a
  copy of `game/CHANGELOG.md`. Copy it again with each release.
- "Play now" goes to the newest release's page on GitHub, so each release needs its Windows zip on it.
- `/research` is the plan for the game's research trees (`lib/research.ts`). Everyone can see it, though it names things the game
  itself keeps hidden till later.
- The Steam sign is grey until Steam's page can be seen, then turns into a link by itself.

## With every release or big change

The site is updated along with the game. The version, the download, its size and the release notes change by themselves. These
don't:

**A new release**

1. In `lib/words.ts`, move what came out from "Next update" to "Out now", and fill "Next update" with what's being made now.
2. Read the rest of `lib/words.ts` against the release: the pictures' words, "Better with your mates" and the questions.
   Everything there has to be true of the version people download.
3. Copy the changelog: `cp game/CHANGELOG.md website/content/changelog.md`
4. If the look changed, make the pictures again (see "The art"). A new trailer goes in `public/video`, and its date and length
   are in `app/page.tsx`.

**When Steam's page can be seen, and when the game's out there**

The signs change by themselves. Change `steamKnown` in `lib/site.ts` too, so they don't go back if Steam's ever down.

**A big change that isn't out yet**

Put it under "Next update", or change the roadmap if the plan changed. It only goes under "Out now" once it's released.

**Either way**

Run `npm run build`, look at the pages, and commit to the branch the site is hosted from. The hosting puts it online by itself a
few minutes after it's pushed.

## Hosting

`docker-compose.yml` is for the hosting portal. Its paths start at the top of the repo:

    docker compose --project-directory . -f website/docker-compose.yml up --build

The portal follows the `website` branch, not `main`, so changes to the game don't restart the site. Work on the site in `main`
like everything else. Once `main` is on GitHub, this puts the site online a few minutes later:

    git push origin main:website

## The art

It's all the game's own, at the game's own pixel size. Don't redraw or smooth it. When the title screen changes, run these from
the top of the repo. The first two open the game in a window for a few seconds.

    godot_console --path game --screen 1 --audio-driver Dummy -s ../website/art/title.gd
    godot_console --path game --screen 1 --audio-driver Dummy -s ../website/art/stop.gd
    python website/art/art.py
    python website/art/letters.py
    python website/art/pages.py

`title.gd` takes the title screen apart and `lib/scene.ts` puts it back together in the browser. `stop.gd` takes pictures of
the trailer's scenes. `letters.py` makes the fonts from the game's letters, and needs `fonttools` and `brotli`.

Whenever `public/shots` changes, change `FILMED` in `lib/site.ts` to the new version, and for a new trailer add one to
`TRAILER_CUT`. They're kept for a day by
browsers and Cloudflare, so without that people keep seeing the old ones.

The trailer is the full one made smaller, with whole pixels kept whole:

    ffmpeg -i tallowwood-trailer-3.mp4 -vf "fps=30,scale=640:360:flags=neighbor,scale=1280:720:flags=neighbor" -c:v libx264 -crf 34 -pix_fmt yuv420p -c:a aac -b:a 112k -movflags +faststart website/public/video/tallowwood-trailer.mp4
