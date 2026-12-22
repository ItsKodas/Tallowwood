# Music for the mine

*A brief for the mine in [the mine and metal design](2026-12-22-mine-and-metal-design.md), 22 December 2026. The owner has
made three songs, and picked how each loops and where it plays. *Crystal Caverns* and *Deep Sonar* are in the game, in the mine and on the
radio. *Weightless Wonder* waits for the glow-worm chamber.*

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

| | *Crystal Caverns* | *Deep Sonar* |
|---|---|---|
| Sound | The fuller of the two | Deeper, with less in the middle and top |
| Length | 2:08 | 1:58 |
| Speed | About 110 beats a minute | About 111.5 |
| Plays to, then jumps back to | **90.081 s, then 55.300 s** (join B) | **105.704 s, then 41.120 s** (join A) |
| The part that repeats | 35 seconds, 16 bars | 65 seconds, 30 bars |
| Dark version | Approved by the owner: "Yes, use it" | Approved by the owner: "Yes, use it" |

The last 8 beats before each jump blend into the 8 beats before the point it goes back to, as the other songs' loops do. The
owner heard these as `crystal-caverns-join-B.wav` and `deep-sonar-join-A.wav`. To the sample, at 48,000 a second, those clips play to
4,323,906 and go back to 2,654,400, blending over 208,979, and to 5,073,816, back to 1,973,759, over 206,636. The game's files are cut there.

The loop in *Crystal Caverns* is short, about six times round in a five-minute visit. The owner was given five-minute clips of it
and of a longer one, and said "Keep B".

**Where they play:** anywhere in the mine but the glow-worm chamber, at random. The owner: "I think the songs can just be random where they play for
now."

**Each song is heard two ways,** which gives the design its two moods:

- **By the lanterns:** the song as it is.
- **In the dark:** the same recording, muffled and about 5 dB quieter, as if it's coming down the tunnel. Curious, never
  horror. The low beat is still in it, which the owner accepted.

A song and its dark version are exactly in time, so they can fade into each other anywhere. The dark versions need the same
loop, blended at the same points.

**The files** are in the main checkout and stay out of git, like the other originals. The songs are in `music/originals/`. The
dark versions, the clips and `make-dark.py`, which makes the dark versions, are in `music/sketches/crystal-mine/`.

### The glow-worm chamber's song: *Weightless Wonder*

Made by the owner on 22 December 2026, kept as `music/originals/Weightless Wonder.wav`. 3 minutes 8 seconds and about 85 beats
a minute, so it's the longest and slowest. It speeds up very slightly as it goes, so its loop blends over 4 beats, not 8.

**Its loop:** the owner picked join A. It plays to **146.192 seconds, then jumps back to 50.100**, so 96 seconds repeat. The clip is
`weightless-wonder-join-A.wav`.

**Where it plays:** only in the glow-worm chamber, the owner's choice ("Glow-worms only"). Suggested: the other music fades down on
the way in, and this one starts from the top when the last light goes off and the glow-worms show. It fades out again when a
light comes on or you leave.

It has no dark version in the game, as it only plays with the lights off. One was made before this was settled
(`weightless-wonder-dark.wav`) and can be ignored.

## How it should play

- **Which version you hear goes by where you stand,** on each player's own PC. Suggested rule: the dark version starts past the
  last hung lantern in a tunnel, or past the mouth's lamp if it has none yet. The black gaps between lanterns don't count, and nor do flashlights, or the music would keep
  changing as people walk. The fade takes about 8 seconds, as in `crystal-caverns-dark-to-lanterns.wav`.
- **So people digging mostly hear the dark version,** because the working end never has a lantern. Walking back out is when the
  full song comes in.
- **In the game now,** with no lanterns to hang yet, the full song plays as far in as the mouth's lamp shines, and the dark version
  takes over past that (`MineLook.is_past_lamps`).
- **The yard** is outside, so it keeps the outside music.
- **A song and its dark version play together the whole time,** and only their volumes change. Starting one as the other fades
  would put them out of step, which is what `Music` does with songs today.
- **Which song is on** can use the shuffle the game already has. Every PC gets the same order for the day, so friends
  usually hear the same song, though not at the same point in it. It starts each visit that day with the same one and moves on
  after six minutes, so it's mostly one song a day.
  The songs run at different speeds, so going from one to the other is an ordinary fade.
- **Change to and from the mine's music straight away.** Today `Music` waits for a rain, storm or clearing song to play right
  through before leaving it, which would let storm music follow people underground.
- Add the mine's mood and the chamber's last in `MOODS`: a mood's place in that list feeds the shuffle, so putting them earlier
  would change the other songs' order in every save.
- **Volume:** all three are louder than the game's 17 songs. Bring each to about -19 LUFS, and turn its dark version down by the same amount.
- Leave room for drips, footsteps and hammers. The ring of a wedge must always be easy to hear over the music.
- `SONGS` is also the list radios pick from, so the dark versions shouldn't be ordinary entries in it. The songs can be, but a
  name on the radio can be 12 characters at most. "Deep Sonar" fits. "Crystal Caverns" and "Weightless Wonder" don't, so they need short ones.

## Ready-to-use descriptions

For making a replacement or another version. Always instrumental. **Name an instrument for every part** rather than only
listing what to leave out: anything left open gets filled in, and it's often strings or guitar.

### *Crystal Caverns*

The owner loved the feel of an earlier version of this, which had harp and strings in it, but it sounded muddy and later ones had
too many strings. This is the cleaner one, with every part named. Neither is confirmed as the exact prompt that made the song.

```text
awe-inspiring spacey crystal cavern instrumental, lead melody on smooth glass marimba, rolling arpeggios on soft vibraphone, sparkling accents on clear FM bells, chords on mellow electric piano, background of silky airy synth pad, bassline on smooth round sine bass, rhythm on soft shaker and light hand percussion, clean delay echoes, floating, mysterious, wondrous, polished clear mix, flowing steady pace, E lydian, 110 bpm
```

- **Leave out:** vocals, strings, guitar, distortion, 8-bit, muddy
- **Length:** two to three minutes, at a steady volume, with no big build or ending, so there's somewhere to loop.

### *Deep Sonar*

The spacey satellite prompt, which its name fits. It isn't confirmed as the exact one.

```text
spacey underground cavern instrumental, soft sonar pings echoing into the distance, gentle satellite signal blips as a rhythmic pattern, lead melody on smooth round sine synth, glassy bell accents, slow drifting orbital pad, warm electric piano chords, deep smooth sub bass, rhythm on soft muted kick, light clicks and shaker, faint radio shimmer, memorable rising melody, weightless, lonely, mysterious, wondrous, clean modern production, crisp clear mix, long clean delay echoes, steady floating groove, D lydian, 108 bpm
```

- **Leave out:** vocals, strings, guitar, distortion, 8-bit, buzzy synth, muddy
- **Length:** two to three minutes, at a steady volume.

### *Weightless Wonder*

The glow-worm chamber prompt, which its name and speed fit. It isn't confirmed as the exact one.

```text
awe-inspiring glowing cavern instrumental, tiny twinkling celesta notes appearing one by one, lead melody on soft round glass synth, slow blooming airy synth pad, gentle kalimba pattern, warm electric piano chords, smooth deep sine bass, rhythm on very soft shaker and water-drop clicks, starry, weightless, hushed, breathtaking, clean modern production, crisp clear mix, long clean delay echoes, gentle steady pulse, E flat lydian, 84 bpm
```

- **Leave out:** vocals, strings, guitar, drums, distortion, 8-bit, muddy, christmas, lullaby
- **Length:** two to three minutes, at a steady volume.

## Still the owner's to decide

- **A short radio name for *Weightless Wonder*,** 12 characters at most, if it's ever to be on the radio. Suggested: "Weightless".
  *Crystal Caverns* is "Crystals" there.
- **Silence in the dark:** suggested, letting the music drop out for a minute or so now and then, which also rests the loops.
- **The wet lower level:** the same songs for now. It can have its own when that level is built.

## What to avoid

Horror, jump scares, choirs, big drums, clanging metal (it would hide the wedges and hammers), didgeridoo (the mine design
takes care not to borrow from Aboriginal culture), and asking for a named artist's or another game's style.
