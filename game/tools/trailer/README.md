# The trailer

Tallowwood's trailer, about 78 seconds long, is made inside the game. A script plays shots of the real game, each with its camera move and
line of text, over a cut of "Busy Roadhouse at Dusk". Godot's movie mode records it, and ffmpeg turns that into the MP4 for Steam.
Nothing here goes into the game you play: the export leaves `tools/` out.

The files:

- `shots.gd`: the shot list, in order. This is the script of the trailer.
- `scenes/`: one small script for each shot, which sets up what that shot shows.
- `cut.gd`: the music: the song's tempo, where it's cut and how it fades.
- `trailer.gd` and `trailer.tscn`: the runner, which plays the shots in order.
- `stage.gd`, `place.gd`, `words.gd`: helpers for the scenes (a fresh game for each shot, buildings and customers, the
  words on screen).
- `film.ps1`: films the lot and makes the MP4.

## Change a line of text, or how long a shot runs

Edit the shot's line in `shots.gd`:

```gdscript
{"scene": "clearing", "bars": 2.5, "text": "Clear it together", "camera": {"turn": 0, "zoom": 1, "drift": Vector2(0.6, 0)}},
```

- `text` is the line on screen. `""` shows none. The same line on the next shot stays up over the cut. Change it in
  `LINES` in `tests/test_trailer.gd` too.
- `bars` is how long it runs, in bars of the song (a bar is 2.4 seconds). Keep it to whole or half bars, so the cuts
  land on the music.
- `camera` is where the view starts: `turn` (0 to 7, eighths of a turn round), `zoom` (0 is closest) and `drift`, how many
  tiles the view slides over the shot.

The song changes at set bars, and the shots are timed to it: it stops dead at bar 4 ("bush"), goes round again at bar 11
("bakery"), takes a breath at bar 19 ("sundown") and is loudest from bar 20 (the rush). If you change a shot's length, take
the same off another in the same part, or move the join in `cut.gd`. The tests check these.

## Swap or add a shot

1. Copy a scene in `scenes/` that's close to what you want, and give it the new shot's name, such as `scenes/market.gd`.
2. Change what it sets up in `setup` (the land, the builds, the mates, the hour, the weather) and what moves in `step`.
   Each shot starts on a fresh game. Set `stop` in `_init` to start from one of the game's own part-grown stops
   (`sim/presets.gd`), or leave it out for new land with the run-down shack. `Place.run_on` lets the stop trade for a while
   before the shot starts, so there are already customers.
3. Add a line for it in `shots.gd`, where it should play.

To drop a shot, take its line out of `shots.gd`.

`Place.act` walks the mates about and sets them to work, from a list of where each one is and when. Only show what players can
do: `stage.put` stops the film if the game wouldn't let you build something there, and `stage.mate` if it's work nobody's ever seen doing. Neither
checks for a mate walking through a wall or a table, so watch for that.

**The end card** comes up over the last shot: `scenes/fire.gd` says when, and `words.gd` has its two lines.

The camera is the host player's spot. At the stop, `stage.gd` lets it through walls and trees, but a spot inside a building
opens its roof, as it does in play. In town and the mine, keep it somewhere a person could stand, all the way along its drift,
or the game nudges it and the picture jumps. The tests check it.

## Change the music cut

It's all in `cut.gd`, as named values:

- `FIRST_FROM` and `FIRST_END`: the piece it opens on (bars 35 to 45);
- `SECOND_FROM`: where the second piece picks up (bar 42), so four bars are heard twice;
- `CROSSFADE`: how long the two overlap at the join (a blink, as the music is the same on both sides);
- `FADE_OUT`: how long the song fades at the end.

The song is the original WAV, `music/originals/Busy Roadhouse at Dusk.wav`, in the project folder beside `game/`. It isn't in
any git repository, the public game's or the project's. A new checkout or worktree needs it copied into its own
`music/originals` folder before the trailer will play, and it's worth keeping a backup of it.

## Watch it

Play it in a window in real time, from the `game` folder (the shot names are the `scene` names in `shots.gd`):

```
godot_console --path . --screen 1 res://tools/trailer/trailer.tscn
godot_console --path . --screen 1 res://tools/trailer/trailer.tscn -- --from sundown
godot_console --path . --screen 1 res://tools/trailer/trailer.tscn -- --only walls
```

`--screen 1` opens the window on the second monitor. The window takes the keyboard while it plays, and the sound is real. It
uses the game's own user folder: it leaves your saves and settings alone, but writes its log beside the game's. `film.ps1 -Only walls`
does none of that, so film a shot instead if you're playing on the same computer.

- `--from <shot>` starts at that shot and plays to the end, with the music where it would be.
- `--only <shot>` plays just that shot.

In real time a slow frame can put the music a little out of step with the picture. The film never is.

## Listen to the cut

```
godot_console --path . --screen 1 res://tools/trailer/trailer.tscn -- --cut-only
```

This plays just the music, over black, cut and faded as in the trailer.

## Film it

From PowerShell:

```
.\tools\trailer\film.ps1
.\tools\trailer\film.ps1 -From sundown
.\tools\trailer\film.ps1 -Only walls
```

The whole trailer comes out at `game/dist/trailer/tallowwood-trailer-2.mp4`: 1920x1080, 60 frames a second, H.264 with AAC
sound. Part of it comes out as `tallowwood-trailer-2-from-sundown.mp4` or `tallowwood-trailer-2-only-walls.mp4`, and `-Name` calls it something else. At the end it
prints where the MP4 is and how long it runs. `dist/` isn't kept in git. The first trailer was
`tallowwood-trailer.mp4`, and nothing here writes over it.

Some things to know:

- It needs `godot_console`, `ffmpeg` and `ffprobe` on the PATH.
- Filming runs slower than real time, about five minutes for the whole trailer. The picture and the music still come out in step.
- The window opens on the second monitor and doesn't take the keyboard, and nothing plays out loud, so you can keep working.
  `-Screen 0` puts it on the first.
- It films in a user folder of its own, so your saves and settings are never touched.
- It stops Godot if it's still going after 40 minutes (`-Minutes`).
- While it films, it puts an `override.cfg` in `game/` to film at 1080p. It puts back what was there before when it's done,
  even if it fails. If it's stopped hard, its own is left there, which is safe to delete, and the next run does. It also prints Godot's process id, so a Godot left running can be
  closed.
- The pictures take about 1.5 GB while it films, and are deleted once the MP4 is made.
- It stops at the first error Godot logs while filming, and checks Godot filmed as many frames as the shots add up to, so a
  broken film never passes for a good one. What was filmed is left in `dist/trailer/` to look at.
- Watch the whole film before using it, not only single shots. Some faults only show where one shot cuts to the next.

## When it breaks

`tests/test_trailer.gd` sets up every scene without a screen and plays it through: the shot list, the music cut, the cameras, and
what some of the scenes show. It runs with the game's other tests, so a game change that breaks the trailer shows up there, not on filming
day. To run just these tests, from the `game` folder:

```
godot_console --headless --path . -s tests/run.gd -- res://tests/test_trailer.gd
```
