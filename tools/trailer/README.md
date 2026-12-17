# The trailer

Tallowwood's 90-second trailer is made inside the game. A script plays shots of the real game, each with its camera move and
line of text, over a cut of "Storms Rolling In". Godot's movie mode records it, and ffmpeg turns that into the MP4 for Steam.
Nothing here goes into the game you play: the export leaves `tools/` out.

The files:

- `shots.gd`: the shot list, in order. This is the script of the trailer.
- `scenes/`: one small script for each shot, which sets up what that shot shows.
- `cut.gd`: the music: the song's tempo, where it's cut and how it fades.
- `trailer.gd` and `trailer.tscn`: the runner, which plays the shots in order.
- `stage.gd`, `place.gd`, `words.gd`: helpers for the scenes (a fresh game for each shot, the stall and rooms, the words on
  screen).
- `film.ps1`: films the lot and makes the MP4.

## Change a line of text, or how long a shot runs

Edit the shot's line in `shots.gd`:

```gdscript
{"scene": "rush", "bars": 4.0, "text": "Feed the dusk rush", "camera": {"turn": 0, "zoom": 1, "drift": Vector2(0.5, 0)}},
```

- `text` is the line on screen. `""` shows none.
- `bars` is how long it runs, in bars of the song (a bar is about 2.6 seconds). Keep it to whole or half bars, so the cuts
  land on the music.
- `camera` is where the view starts: `turn` (0 to 7, eighths of a turn round), `zoom` (0 is closest) and `drift`, how many
  tiles the view slides over the shot.

The first five shots add up to 15 bars. That's where the music jumps to its second piece, on the cut into the time-lapse. If
you change their lengths, keep them at 15 bars, or move the join in `cut.gd`.

## Swap or add a shot

1. Copy a scene in `scenes/` that's close to what you want, and give it the new shot's name, such as `scenes/market.gd`.
2. Change what it sets up in `setup` (the land, the builds, the mates, the hour, the weather) and what moves in `step`.
   Each shot starts on a fresh game, and builds everything it shows itself.
3. Add a line for it in `shots.gd`, where it should play.

To drop a shot, take its line out of `shots.gd`.

**The storm and the end go together.** The end holds the storm with no cut: `scenes/end.gd` is the storm's scene, set up
again where the storm shot left it, and it reads the storm's line in `shots.gd` for that. So keep a shot called `storm`
right before `end`, with the same turn and zoom and its drift at the same pace. If you drop or rename the storm, change
`scenes/end.gd` too. Without it, the end says so in an error and starts from the storm's own start, with a jump.

Keep each shot's camera somewhere a person could stand, all the way along its drift: the camera is the host player's spot,
and the game nudges a player out of a wall or furniture, which shows as a jump. The tests check it.

## Change the music cut

It's all in `cut.gd`, as named values:

- `FIRST_END`: where the opening piece ends (bar 15);
- `SECOND_FROM`: where the second piece picks up (bar 35);
- `CROSSFADE`: how long the two overlap at the join (two bars);
- `FADE_OUT`: how long the song fades at the end.

The song is the original WAV, `music/originals/Storms Rolling In.wav`, in the project folder beside `game/`. It isn't in
any git repository, the public game's or the project's. A new checkout or worktree needs it copied into its own
`music/originals` folder before the trailer will play, and it's worth keeping a backup of it.

## Watch it

Play it in a window in real time, from the `game` folder (the shot names are the `scene` names in `shots.gd`):

```
godot_console --path . --position 4640,90 res://tools/trailer/trailer.tscn
godot_console --path . --position 4640,90 res://tools/trailer/trailer.tscn -- --from storm
godot_console --path . --position 4640,90 res://tools/trailer/trailer.tscn -- --only rush
```

`--position 4640,90` opens the window on the side monitor of the PC the trailer was made on. On another PC, change it or
leave it out. The window takes the keyboard while it plays.

- `--from <shot>` starts at that shot and plays to the end, with the music where it would be.
- `--only <shot>` plays just that shot.

In real time a slow frame can put the music a little out of step with the picture. The film never is.

## Listen to the cut

```
godot_console --path . --position 4640,90 res://tools/trailer/trailer.tscn -- --cut-only
```

This plays just the music, over black, cut and faded as in the trailer.

## Film it

From PowerShell:

```
.\tools\trailer\film.ps1
.\tools\trailer\film.ps1 -From storm
.\tools\trailer\film.ps1 -Only rush
```

The whole trailer comes out at `game/dist/trailer/tallowwood-trailer.mp4`: 1920x1080, 60 frames a second, H.264 with AAC
sound. Part of it comes out as `tallowwood-trailer-from-storm.mp4` or `tallowwood-trailer-only-rush.mp4`. At the end it
prints where the MP4 is and how long it runs. `dist/` isn't kept in git.

Some things to know:

- It needs `godot_console`, `ffmpeg` and `ffprobe` on the PATH.
- Filming runs slower than real time, a few minutes for the whole trailer. The picture and the music still come out in step.
- The window opens on the side monitor and doesn't take the keyboard, so you can keep working. `-Position x,y` puts it
  somewhere else.
- While it films, it puts an `override.cfg` in `game/` to film at 1080p. It puts back what was there before when it's done,
  even if it fails. If it's stopped hard, check that file. It also prints Godot's process id, so a Godot left running can be
  closed.
- The pictures take about 1.5 GB while it films, and are deleted once the MP4 is made.
- It stops at the first error Godot logs while filming, and checks Godot filmed as many frames as the shots add up to, so a
  broken film never passes for a good one. What was filmed is left in `dist/trailer/` to look at.
- When it's done, the trailer takes away its own settings and save folders from Godot's user folder.

## When it breaks

`tests/test_trailer.gd` sets up every scene without a screen and checks it works: the shot list, the music cut, and what each
scene shows. It runs with the game's other tests, so a game change that breaks the trailer shows up there, not on filming
day. To run just these tests, from the `game` folder:

```
godot_console --headless --path . -s tests/run.gd -- res://tests/test_trailer.gd
```
