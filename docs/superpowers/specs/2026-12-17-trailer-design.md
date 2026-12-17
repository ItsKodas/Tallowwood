# Early Access trailer: design

17 December 2026. Steam needs a gameplay trailer before Tallowwood (app 5902640) can go into Early Access, and the store page has none yet.

## What it's for

Someone who watches it should come away feeling that Tallowwood is **a cozy co-op game to lose hours in with mates**. Those are the owner's words, and every shot and line of text is judged against them:

- **Cozy:** warm light, gentle pace, string lights, rain on the roof, nobody in a hurry.
- **Co-op:** several players' characters doing things together, close enough to see they're people, not dots.
- **Lose hours:** time visibly slipping by, days going past, the place growing while you weren't counting.

## Decided by the owner

- **90 seconds.**
- **Filmed entirely inside the game, from a script:** the camera, the scenes, the on-screen text and the music all come from the game. No editing of loose clips. DaVinci Resolve (or ffmpeg) only turns the recording into the file Steam takes.
- **Music: "Storms Rolling In"** (`music/originals/Storms Rolling In.wav`, the owner's own song, "Storm Front" in the game). 3:05 long, about 92 beats a minute (a beat is about 0.65 s).
- **Story: "one evening that turns into many"** (option 3 of the three below).
- **Film it now,** with what's on main today (0.4.2 and the fixes since). Car parks step 2 and livelier people step 2 aren't in yet, so cars park along the road and crowds are as they are now. The trailer gets filmed again once those land, which the script makes cheap.

## Approaches considered

1. **One day, start to finish.** Mates arrive at first light, work, the dusk rush, night under the lights. Simple and cozy, but one day doesn't say "lose hours".
2. **The place grows.** A time-lapse over many days from bare roadside to busy truck stop. Says "lose hours", but the mates are small and far off, so it's weak on cozy and co-op.
3. **One evening that turns into many (chosen).** A slow, close opening with the mates at work, then the music's big part takes over: days fly past, the place grows, the dusk rush gets busier, and it ends with everyone sheltering from a storm under the lights. It covers all three words and matches the song's name.

How it's made was also weighed: scripted in the game (chosen) against filmed clips edited in Resolve. Scripting wins because the on-screen words must be the game's own pixel lettering (a standing rule: all words in the game are pixelated), because camera moves and timing are code that can be tested, and because the trailer can be filmed again as Early Access updates land.

## The trailer, shot by shot

Times are in the trailer. These are proposals; the owner approves the design, and the builder may nudge any time by a beat or two to land cuts on the music.

| Time | What's on screen | Text |
|---|---|---|
| 0:00–0:05 | First light over the Glass House Mountains: the title screen's own mountains scene, with no title, sign or buttons. | |
| 0:05–0:10 | Cut to the game: the empty roadside and bush. The mates walk onto the land. | Grab your mates |
| 0:10–0:18 | Close: clearing bush together. One swings a scythe, one chops a tree, one hoes a row. | Clear the bush. Plant. Build. |
| 0:18–0:30 | A little stall goes up: walls, a roof, a prep table, a counter, a sign, and a barbecue out front for travellers. | Open a roadside stall |
| 0:30–0:40 | The first dusk. A car pulls in. One mate makes food at the prep table while another serves at the counter; the driver grills at the barbecue. The music swells to the cut. | |
| 0:40–1:00 | **The big part.** Days fly past in a time-lapse: light and shadows sweeping round, the light turning gold, blue, then morning again, the place growing a step each day, more drivers each dusk. | Lose track of the days |
| 1:00–1:12 | A busy dusk rush, close again: every mate making food or serving, cars and trucks parked up, travellers at the barbecue. | Feed the dusk rush |
| 1:12–1:22 | The storm rolls in: clouds darken, rain and lightning come. Everyone under the roof, string lights on, the bush grey outside. | Wait out the storm together |
| 1:22–1:30 | The storm scene holds as the name comes up: the TALLOWWOOD wordmark, then "Early Access". The music ends. | TALLOWWOOD / Early Access |

**What players do, as the game has it:** players make food at a prep table and serve it at a counter or serving window. The barbecue is for travellers, who grill on it themselves. No shot shows a player cooking on the barbecue.

**The camera (my call):** only views a player gets: the game's own angle, its eight turns and the glide between them, and zoom. Moves are slow sideways drifts and the occasional turn, never a hold partway between two turns, which isn't a view players have and may shimmer in the pixel look.

**The mountains (my call):** the play camera looks down at the land and never shows the horizon, so the mountains appear only in the opening, using the title screen's own scene, which is already traced from the owner's photo. They're not laid behind the play view, which would be a view players never see. The storm and end shots are in the game, without mountains.

**The time-lapse (my call):** with no sky in view, days passing show as light and shadows sweeping round and the colour going from day to gold to night to dawn, plus the place growing between days. The owner judges whether it reads as "days fly past" on the first cut.

**The mates:** four characters, a mix of male and female, each with their own look from the character creator, so they read as four different people. Four fits "mates" and the game's tuning for four to six; the text never names a player count.

**On-screen text:** short lines in the game's pixel lettering (the same lettering as the title sign and the rest of the game), cream on a soft dark band or straight over the picture, fading in on a beat and out before the next line. No other text: no button prompts, no UI. The hotbar, guide and other HUD are hidden throughout.

**The end card:** the TALLOWWOOD wordmark as on the title screen (`Wordmark`/`TitleSign`), then "Early Access" under it. The owner may want a different last line, such as "Wishlist on Steam"; see the open points.

## The music cut

The song is too long, so the trailer plays two pieces of it, joined on a beat:

- **0:00–0:40 in the trailer:** the song's quiet opening, from 0:00 to about 0:40.
- **0:40–1:30 in the trailer:** the song from about 1:45, just after its dip at 1:42, so its loudest stretch (2:00–2:30) carries the time-lapse, the rush and the storm.
- **The end:** a gentle fade over the last two to three seconds, unless a natural phrase end falls at 1:30.

The exact join points are the builder's to pick: on a bar line (four beats, about 2.6 s), matching the song's loudness either side so the join isn't heard, with a short crossfade if needed. The owner listens to the cut before any filming.

## Sound

The music is the main sound. The game's own sounds stay in, quieter: rain on the roof and thunder in the storm, the barbecue, the scythe. The trailer does its own music, so the game's music player is off.

## How it's made

- **A trailer script in `game/tools/`.** The export already leaves `tools/` out, so players never get it. It builds the scenes much like the kits that rendered the Steam pictures: hosts a game in a test save folder, places what each scene needs, puts the characters to work, sets the clock and the weather, and moves the camera.
- **Godot's movie mode** records picture and sound together at a fixed 60 frames a second, 1920 by 1080, so nothing stutters however slowly a frame renders.
- **The final file:** the recording is turned into an MP4 (H.264, 1920x1080) that Steam takes, with ffmpeg or Resolve.
- **Test saves stay in their own folder**, never the owner's saves.
- **Nothing in the game changes for the trailer.** If a scene needs something the game can't do, the builder raises it rather than adding it to the game.

## Easy to change as the game grows (owner's ask)

The owner wants the trailer easy to edit as content lands: swapping a shot for something new, changing a line of text, or retiming. So:

- **One shot list, read like a script.** A single file lists the shots in order. Each entry gives how long the shot runs (in bars of the song, so cuts stay on the beat when shots are moved or swapped), which scene it films, the camera move, and its line of text, if any. Changing the trailer's order, timing or words means editing that list and nothing else.
- **Each scene on its own.** Every scene (the clearing, the stall going up, the dusk rush, the storm and so on) is its own small piece that sets up the land, the mates and the weather for that shot. Adding a shot for new content means writing one new scene and adding one line to the list. Scenes don't depend on each other, so one can change without breaking the rest.
- **The music cut in one place.** The two join points and the fade are named values beside the shot list, so a different cut or song is a small change.
- **Quick previews.** The trailer can play in a window in real time, from any shot onwards, to check timing and framing without recording. One shot can be recorded on its own.
- **One command to film the lot,** producing the final MP4.
- **A short how-to** beside it: how to add a shot, change text, retime, preview and film.
- **It keeps working as the game changes.** A test builds every scene headless and checks it sets up without errors, so a game change that breaks the trailer is caught by the normal test run rather than on the next filming day.

## Goals

- A 90-second, 1080p trailer Steam accepts, which shows real in-game scenes.
- Anyone watching feels "cozy co-op game to lose hours in with mates".
- It can be filmed again later with one command, as the game changes.
- Adding, swapping, retiming or rewording a shot is a small, local edit.

## Non-goals

- Real play footage from the owner and friends. It could be added in Resolve later, but isn't part of this.
- Fancy editing: wipes, effects, animated graphics beyond text fading in and out.
- A second, shorter cut or other languages.

## Anti-goals: a failure even if it works

- **Busy or frantic:** fast cuts, shaking camera, text flashing up every second. It must feel cozy.
- **A lonely game:** long shots of one character, or the mates as distant dots.
- **Promising what isn't in the game.** Everything on screen must be something players can do now. No pub, regulars, trades or floods, which are still plans.
- **Looking like another game's trailer.** Shared genre ideas (a farm, a day turning to night) are fine; copying another trailer's shots, text or structure is not.
- **Non-pixel text or a stuck-on look.**

## Left to the builder

- Exact framing, camera paths and timings within each shot, landing cuts on beats.
- How the time-lapse shows the place growing: pre-built stages swapped in, or the clock run fast.
- Which characters do what, and their looks.
- Where on the land it's filmed.
- Adding the four mates as fake players from the script, as the Steam pictures script (`docs/branding/steam/steam_shots.gd`) does.
- Using `game/music/storms-rolling-in.ogg` or the original WAV for the cut, whichever sounds better.

## Still to settle with the owner

- **The last line under the name (my call until the owner says otherwise):** "Early Access". Alternatives are "Coming soon to Early Access" or "Wishlist on Steam".
- **The AI note on Steam:** a trailer scripted and cut with AI help is store material Steam's AI disclosure covers. The owner words any change to the note before the trailer goes on the store.

## Review

Per the project's rule, before it counts as done: fresh reviewers watch the finished trailer for pacing, the three words, anything it promises that isn't in the game, and likeness to other games' trailers. The owner watches each cut and decides.
