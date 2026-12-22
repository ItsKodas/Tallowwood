# Music for the mine

*A brief for the mine in [the mine and metal design](2026-12-22-mine-and-metal-design.md), 22 December 2026. The owner has
picked the song, its loop and the dark version by ear. Nothing here is in the game yet: the mine comes after scrap and
copper, and has only its sounds until then.*

## What the owner wants

The feel is **an underground place full of wonder**: awe, crystals catching the light, a bit of mystery, a clean and spacey
sound, and a decent pace. In the owner's words about the crystal prompt: "thats it, thats the feel i want."

| Tried | The owner's answer |
|---|---|
| Slow, warm folk | "way too slow and happy" |
| A creepy cave with a low bassoon and breathy flute | "way too haunted", but "hitting the right melodys" |
| Mostly guitar | "not a big fan of only guitar" |
| Violins and other strings | "way too much strings" |
| Buzzy synths | "too much of a buzzy 8bit synth"; wants "a clean sound, more spacey" |

## The songs

**One song, heard two ways.** Both are the same recording, so they are always in time and can fade into each other anywhere.

| | Lanterns | Dark |
|---|---|---|
| Song | *Crystal Caverns*, as it is | The same song, muffled and quieter, as if it's coming down the tunnel |
| Mood | Wonder, moving along | The same place with the light gone. Curious, never horror |
| File | `music/originals/Crystal Caverns.wav` | `music/sketches/crystal-mine/crystal-caverns-dark.wav` |
| Made by | The owner | `music/sketches/crystal-mine/make-dark.py`, from the song |
| Picked | By the owner | By the owner: "Yes, use it" |

Both folders are in the main checkout and stay out of git, like the other originals.

- **Length:** 2 minutes 8 seconds. **Speed:** about 110 beats a minute.
- **Loop:** the owner picked join B by ear. It plays from the start to **90.081 seconds, then jumps back to 55.300**, 16 bars
  earlier. The last 8 beats before the jump blend into the 8 beats before 55.300, as the other songs' loops do.
  `crystal-caverns-join-B.wav` is the join they heard. The dark version needs the same blend at the same points.
- **The part that repeats is 35 seconds,** and the last 37 seconds of the song are never heard. If it grates over a
  five-minute visit, join A goes from 113.493 back to 22.100, with a small lift in volume at the join.
- The low beat is still in the dark version. The owner accepted it as it is.

### A second song: *Deep Sonar*

Made by the owner on 22 December 2026, kept as `music/originals/Deep Sonar.wav`. 1 minute 58 seconds, about 111.5 beats a
minute, very steady, with a deeper sound than *Crystal Caverns*. Where it plays and which loop it uses aren't picked yet. The
two songs run at slightly different speeds, so they can't play together like the two versions of *Crystal Caverns*. Going
from one to the other needs an ordinary fade.

## How it should play

- Which one you hear goes by **where you stand**: full song by the lanterns, dark version away from them, on each player's own
  PC. The owner has heard an 8-second fade in `crystal-caverns-dark-to-lanterns.wav`.
- **Both play together the whole time,** and only their volumes change. Starting one when the other fades would put them out
  of step, and that is what `Music` does with songs today.
- The dark version is about 5 dB quieter than the full one. Keep that gap when setting the volume. The full song is louder than
  the game's other songs, so turn both down by the same amount, until the full one sits at about -19 LUFS.
- Leave room for drips, footsteps and hammers. The ring of a wedge going in must always be easy to hear over the music.
- `SONGS` is also the list radios pick from, so the dark version shouldn't be an ordinary entry in it. *Crystal Caverns* can be.

## Ready-to-use descriptions

For making a replacement or another version. Always instrumental. **Name an instrument for every part** rather than only
listing what to leave out: anything left open gets filled in, and it's often strings or guitar.

### The full song

The prompt the owner said had the right feel. It isn't confirmed as the exact one that made *Crystal Caverns*.

```text
awe-inspiring crystal cavern instrumental, shimmering glass bells, rolling harp and vibraphone arpeggios, resonant handpan rhythm, deep round bass, wide warm string swells, soaring simple melody, sparkling, vast, mysterious, wondrous, spacious reverb, flowing steady pace, E lydian, 110 bpm
```

It came out muddy and washed out at first, so this is the cleaner one with every part named:

```text
awe-inspiring spacey crystal cavern instrumental, lead melody on smooth glass marimba, rolling arpeggios on soft vibraphone, sparkling accents on clear FM bells, chords on mellow electric piano, background of silky airy synth pad, bassline on smooth round sine bass, rhythm on soft shaker and light hand percussion, clean delay echoes, floating, mysterious, wondrous, polished clear mix, flowing steady pace, E lydian, 110 bpm
```

- **Leave out:** vocals, strings, guitar, distortion, 8-bit, muddy
- **Length:** two to three minutes, at a steady volume, with no big build or ending, so there's somewhere to loop.

### The dark, if it's ever made as its own song

Make it as a new version of *Crystal Caverns*, so it keeps the tune, and measure that it stays in time.

```text
sparse mysterious underground cavern instrumental, lead melody fragments on soft distant glass bells, slow deep sine bass pulse, low dark airy synth pad, occasional soft sonar pings, rhythm on quiet muted heartbeat kick and a few wooden clicks, long gaps between phrases, minimal, lonely, curious, slightly on edge, clean modern production, crisp clear mix, clean delay echoes, steady unhurried pulse, 110 bpm
```

- **Leave out:** vocals, strings, guitar, full drums, distortion, 8-bit, muddy, horror
- **Length and loop:** exactly as long as the full song, with the same loop points.

## Still the owner's to decide

These are Claude's suggestions, not agreed yet.

- **The glow-worm chamber:** no song of its own. When every light goes off and the glow-worms show, the music fades right
  down and leaves the drips, so the quiet is the special part.
- **Silence in the dark:** let the music drop out for a minute or so now and then, which also gives the short loop a rest.
- **The wet lower level:** its own song later, when that level is built. The spacey satellite idea the owner raised would suit
  it: sonar pings, soft signal blips and a slow drifting pad.

- **Where *Deep Sonar* plays.** Claude suggests the wet lower level, which it would then be the song for.

## What to avoid

Horror, jump scares, choirs, big drums, clanging metal (it would hide the wedges and hammers), didgeridoo (the mine design
takes care not to borrow from Aboriginal culture), and asking for a named artist's or another game's style.
