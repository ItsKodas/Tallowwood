# The Radio: design

Date: 16 December 2026. Status: for the owner's approval.

## What it is and why

A radio you put down at your truck stop that plays real Australian radio stations live, or the game's own music, all
with an old-radio sound to it. It is for you and your friends: the stop at dusk with Triple J on by the campfire is the
picture. It came from the owner's wish for "the way Rust's boombox does", with Australian stations, starting with
104.9 Sunshine FM and Triple J.

Success: friends leave a radio on while they work and talk, pick stations for each other, and it never stutters,
never drowns out the game, and never costs anyone who isn't near it any internet.

## What the owner decided

- **Getting one:** you can **build** one, or **order** one and **set it down** yourself.
- **An ordered radio arrives as an item you carry** (option A): it comes on the delivery pallet like any goods, you
  pick it up, and you set it down where you want it. Taking a radio down gives you the radio back to carry.
- **The radio's panel** (E on it): on or off, **choose the station**, and **volume**.
- **Game music** can be played through the radio too.
- **Everything the radio plays has a radio filter** on it, so it sounds like it's coming out of a small radio.
- **Stations:** 104.9 Sunshine FM and Triple J first, plus "a bunch of other variety, say SBS Chill and some
  classical".
- The playback picture was approved as it stands: heard near the radio and louder as you walk up, the game's music
  fading down near one, the same station for everyone, each PC streaming only when it can hear it, static and "No
  signal" with no internet, more than one radio allowed, travellers ignore it for now.

## Goals

- Radios you build, or order and set down, each with on/off, station and volume that everyone shares.
- Eleven choices on the dial: ten live stations and Game music.
- Positional sound: heard within about a dozen tiles, panned like the game's other sounds.
- The radio filter on everything a radio plays.
- No stutter: streams are fetched and decoded off the main thread.
- No internet cost for anyone who isn't in earshot of a radio that's on.

## Non-goals (for this version)

- Travellers or staff reacting to the radio.
- Typing in your own station address.
- Showing the song that's playing.
- Radios in the phone (the phone session is moving the Yellow Pages into a phone; the radio only adds a shop to the
  same list).
- A car radio, or radios in other people's vehicles.

## Anti-goals (a failure even if it works)

- The radio drowning out the game: talk, the bell, or the cash register.
- A picture that stutters when a radio comes into earshot.
- Every PC streaming every station all the time.
- A radio that only plays on the host's PC.

## The stations

All were checked live on 16 December 2026. The ABC streams come as 10-second pieces (HLS, MPEG-TS) with AAC sound;
SBS as a continuous AAC stream; Sunshine FM as continuous MP3.

| On the dial | Kind | Address |
|---|---|---|
| Triple J | ABC, HLS AAC-LC 44.1 kHz | `https://streaming.abc-cdn.net.au/audio/hls/triplejqld.m3u8?source=web` |
| Double J | ABC, HLS | `https://streaming.abc-cdn.net.au/audio/hls/doublejnsw.m3u8?source=web` |
| Triple J Unearthed | ABC, HLS | `https://streaming.abc-cdn.net.au/audio/hls/triplejunearthed.m3u8?source=web` |
| ABC Classic | ABC, HLS | `https://streaming.abc-cdn.net.au/audio/hls/classicfmnsw.m3u8?source=web` |
| ABC Classic 2 | ABC, HLS | `https://streaming.abc-cdn.net.au/audio/hls/classic2.m3u8?source=web` |
| ABC Jazz | ABC, HLS | `https://streaming.abc-cdn.net.au/audio/hls/abcjazz.m3u8?source=web` |
| ABC Country | ABC, HLS | `https://streaming.abc-cdn.net.au/audio/hls/abccountry.m3u8?source=web` |
| SBS Chill | SBS, HE-AAC 48 kHz | `http://sbs-ice.streamguys1.com/sbschill` |
| SBS PopAsia | SBS, HE-AAC 48 kHz | `https://sbs-ice.streamguys1.com/sbs-popasia-sbs-web` |
| 104.9 Sunshine FM | MP3 128k | `https://playerservices.streamtheworld.com/api/livestream-redirect/4SFM.mp3` |
| Game music | the game's own tracks | |

The station list lives in one rules file, so a dead address is a one-line change.

**The radio goes into the copies friends download** from the GitHub repo and its releases (the owner's decision, 16
December 2026), so every friend's PC plays it. The ABC, SBS and Sunshine FM should still be asked for permission
before the game is offered to anyone beyond friends.

## What the spikes proved

Two throwaway tests, outside the game, on 16 December 2026:

- **Sunshine FM (MP3):** Godot's HTTP client can't read an endless stream, so the test read the connection directly
  (`StreamPeerTCP` + `StreamPeerTLS`), cut MP3 frames, decoded 20 at a time with `AudioStreamMP3` +
  `AudioStreamPlayback.mix_audio`, and pushed the sound into an `AudioStreamGenerator`. It kept up in real time; 37 of
  38 joins were as smooth as the music itself, with no silences.
- **Triple J (AAC):** an AAC-LC decoder written in GDScript, ported from Symphonia's (MPL-2.0), with an MPEG-TS
  unpacker and an HLS fetcher. Its output matched ffmpeg's to 136 dB (float rounding), across a join between pieces,
  at the right loudness. It ran 45 seconds live with no gaps or bad frames, using about 9% of one core.
- **SBS is HE-AAC**, which adds a high-frequency layer (SBR) on top of an AAC-LC core. The plan is to play the core
  only: it lacks the top notes, which the radio filter removes anyway. Not yet tried; the build checks it first.

## Approaches considered

**How an ordered radio gets placed** (the owner chose A):

- **A. It arrives as an item you carry, and you set it down.** Needs a new "set down from your arms" step that later
  furniture and decorations can reuse.
- **B. The truck drops it already placed, and you move it with the move tool.** About half the work, but you never
  carry it, and it leads nowhere for later items.

**How Triple J is decoded** (the owner chose our own decoder):

- **Our own AAC decoder in GDScript** (chosen): nothing to install, works on any PC; the spike proved it.
- **Ship ffmpeg as a helper program:** quickest, but a separate program in the download and its licence to manage.
- **Windows' own AAC decoder through an add-on:** Windows only, rebuilt for each Godot version.

**Where the radio filter goes:** one shared "Radio" audio bus that every radio plays through (chosen), rather than
filtering each stream's sound in code. Godot's bus effects do the filtering for free.

## The design

### Getting a radio

- **Building:** "Radio" under Comforts in the build menu, costing **4 planks and 1 glass** (my call), built like any
  build. Size one tile.
- **Ordering:** a new shop in the Yellow Pages, **"Ray's Radio & Repairs"** (my call; made up, like the others),
  selling a **radio for 40** with standard delivery next morning and express in 3 hours (fees like Bev's Glass). The
  radio is a new item, `radio`, one per stack, that rides on the pallet like goods.
- **Setting down:** with a radio in your hands (picked off the pallet or out of storage), the hammer's placing outline
  appears for a radio; clicking sets it down where the outline allows, the same rules as building one (reach and
  room; like any build it can stand on a path). It is finished at once, with no building time.
- **Taking down** a radio, built or ordered, puts a radio item in your hands, not planks and glass. So you can always
  carry a radio somewhere else, and nothing can be turned into free glass.
- A radio can go anywhere a Comforts build can, inside or out.

### The radio panel

E on a radio opens a small panel, laid out like the road sign's panel:

```
 RADIO                          [ON]
 < Triple J >
 volume  - [####......] +
                               [Done]
```

- **On / Off.**
- **Station:** left and right arrows through the eleven choices, and the name in pixel text.
- **Volume:** ten steps.
- Changes go through the host (a new `tune` request) and are stored on the build, so everyone sees and hears the same
  thing, including friends who join later. Anyone in reach can change any radio, like a real radio.

### What you hear

- **Heard within 12 tiles** (my call), loudest within 2, fading smoothly in between, using the same hand-made distance
  fall-off and left/right panning as the game's other sounds. Walls muffle it the way they muffle other sounds, if they
  do; otherwise not.
- **The radio's own volume** (the knob) scales it for everyone. **Your own Radio volume** is a new slider in the
  options, next to Music and Sounds, saved on your PC only.
- **The game's background music turns off** while you can hear a radio that's on (owner, 16 December 2026). It fades
  out over a second and back in as you walk out of earshot or the radio's switched off.
- **Two radios in earshot** both play; each is placed where it stands.
- **At most two live stations stream at once on one PC** (my call, from the builder check: six radios on six stations
  would cost every nearby PC half a core). The two stations with the loudest radios where you stand play; a radio on a
  third station plays soft static until it's one of the two loudest. Game music doesn't count towards the two.
- **The radio filter**, on one shared Radio bus: cut the bass below about 300 Hz and the treble above about 4 kHz, a
  little soft distortion, and a compressor, so it sounds like a small speaker. Exact settings are tuned by ear with the
  owner.
- **Game music on the radio** plays the track the time of day calls for, the same one the background music would
  play, through the filter. Each PC plays it from its own clock; they may be a few seconds apart, which is fine.

### Streaming

- Each PC streams a station only while one of its radios that's on is within earshot, and stops 10 seconds after the
  last one goes out of earshot or off. Two radios on the same station share one stream.
- Fetching and decoding run on a background thread; the main thread only moves finished sound into the player.
- About 4 seconds of sound is kept ahead, so a slow piece doesn't cause a gap.
- **No internet, or the station doesn't answer:** that PC hears soft static from the radio, and the panel says "No
  signal". It tries again every 15 seconds while someone's in earshot. Nobody else is affected.
- Live stations are naturally a few seconds apart from one PC to another. Nobody can tell, because they hear their own.

### Multiplayer and saves

- Only the build's fields (`is_on`, `station`, `volume`, and `tuned_by`, the name of whoever last changed it, shown
  faintly on the panel) are shared, through the usual build change. No sound goes over
  the network.
- Joining midway: the fields come with the state, and your PC starts its own stream if you're in earshot.
- Old saves: radios don't exist in them, so nothing changes. A radio with missing fields counts as off, Triple J,
  volume 6.
- Four to ten players: each PC streams at most what it can hear, typically one station, about 0.1 to 0.25 megabits a
  second.

## Code shape (for the builder)

- **The internal name is `wireless`** (my call), for both the build and the item, so `radio` stays free for the CB
  radio the game plan gives the Yard Boss at midday. Players only ever see "Radio". Names in `Things` can't change once
  a save has them.
- **Branches** (my call): the radio is built on `buildings`, as now. Ray's goes into `Pages.BUSINESSES`, which the
  phone keeps as its shop list, so the merge with the phone branch is small. The setting-down step touches `hands.gd`
  and `main.gd`, which the phone and parking branches also change; whichever lands second merges.
- **A radio set down starts fresh** (my call): off, Triple J, volume 6. Carried goods don't hold settings in this game,
  and adding that for one item isn't worth it.
- `rules/radio.gd`: the station list (name, kind, address) and the radio's numbers.
- `sim/`: a `tune` request in Homestead with a reach check, storing the fields with `set_build`; `radio` in
  `Things.BUILDS` and `Things.ITEMS`; Ray's in `Pages.BUSINESSES`; setting down a carried item as a build, and taking
  a radio down giving the item back.
- `view/radio/`: the stream readers (HLS + MPEG-TS, ICY AAC, ICY MP3), the AAC decoder and its tables (kept in their
  own files under MPL-2.0 with Symphonia's notice), the background thread, the Radio bus, and the positional players.
- `view/panels/radio_panel.gd`: the panel.
- `view/music.gd`: the fade-down near a radio, and handing its current track to a radio on Game music.
- Credits: Symphonia's notice and the MPL-2.0 licence go in the game's licence file.

## Left to the builder

- How the "set down from your arms" step fits the hands code, as long as it looks and feels like placing a build.
- The radio's look: a small boxy wireless with a dial, in the game's style.
- Exact filter numbers, the static sound, and the fall-off curve, tuned by ear.
- Whether HE-AAC's core plays well enough; if not, SBS waits and the dial has nine choices.
