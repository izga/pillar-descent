# Slippycake

A calm physics game for phones, made in Godot 4.8. A ball drops onto a tall rod with platforms and slopes. You never touch the ball: you turn the rod to open a way down.

**Status:** version 0.3.0. 30 made levels, then endless generated ones. Plop the ball, six dessert themes, a shop with 15 hats, 8 flavours and 7 trails, music and sound, and all menus. It has not been tried on a phone yet.

The design is in `game doc & assets/slippycake-game-concept.md`, version 3.4. The Word file next to it is still version 3.3. The rules for making levels are in `docs/level-math.md`.

The game was called Pillar Descent up to version 0.2.0.

## Run it

1. Open Godot 4.8 and choose **Import**.
2. Select `project.godot` in this folder.
3. Press **F5**.

| Input | Action |
|---|---|
| Drag left or right | Turn the rod |
| Left / Right arrow | Turn the rod, for testing on a computer |
| R | Restart the level |
| Esc, or Back on Android | Pause, or close a screen |

## How to play

- Reach the base to win.
- Red chilli spikes end the run.
- Jelly throws Plop up, and is the only way over spikes on both sides. Biscuits break shortly after he lands, and are the only way down where there is no gap.
- On a slope Plop always slides down. Turn with the slope to go faster, against it to brake. Leaving fast is worth 10 points.
- Fall through layers without touching anything to build a chain worth up to 50 points a layer. From the fourth clean layer, coins count double.
- Passing close to spikes is worth 15 points.
- A ball that stops making progress is stuck. A ring closes around it for 2 seconds before the run ends.

## How it works

1. `main.gd` loads a level, and `rod.gd` builds its pieces.
2. The ball drops after 1 second, or on the first drag.
3. You turn the rod. Physics moves the ball, and `ball.gd` keeps it at a fixed distance from the rod.
4. `ball.gd` reports each cleared layer, a win or a fail. `main.gd` updates the score and tells the HUD what to show.

These rules shape the feel. Keep them when you change something:

- **The rod stays in the centre of the screen.** The camera always looks at it, and swings around it to follow the ball.
- **The rod turns at an even pace on screen.** The ball has no friction, so the rod slides under it. If the rod carried the ball, the camera would turn too, and dragging would feel slow one way and fast the other.
- **The ball is heavy but falls slowly.** Gravity is weaker only while it falls. On a piece it gets full gravity and barely bounces.
- **On a slope, the ball stops only at a barrier.** Otherwise it slides to the low end and drops off. Turning the rod can brake it, but never move it up. There are no barriers yet.

## Folders

```text
assets/          Sounds, font, app icon, and LICENSES.md
docs/            level-math.md: how levels are made and tuned
levels/          Levels 1 to 30, one .tres file each. Edit them in the Inspector
scenes/          main, ball, rod, coin and HUD
scripts/
  autoload/      save_game.gd (progress on the device), sound.gd (music, effects, vibration)
  data/          Level format, level math and generator, themes, shop, hats, Plop's lines, score rules
  game/          Rod, ball, Plop, cake slices, effects, scenery, camera and game flow
  tools/         bake_levels.gd: writes the generated levels to levels/
  ui/            All screens, buttons, icons, speech bubble, stuck ring
shaders/         Icing, candy cane, Plop's face, sky, screen wipe
tests/           Automated players, and a tool that takes pictures of the game
tools/           make_audio.py: makes every sound from code
```

## Where to tune

Select the root node of the scene and look in the Inspector. The camera is the FollowCamera node in `scenes/main.tscn`.

| To change | Open | Setting | Now |
|---|---|---|---|
| Drag distance | `scenes/rod/rod.tscn` | `degrees_per_screen` | 180 |
| Top turning speed | `scenes/rod/rod.tscn` | `max_degrees_per_second` | 360 |
| How tightly the rod follows the thumb | `scenes/rod/rod.tscn` | `follow_rate`, higher is tighter | 35 |
| Top fall speed | `scenes/ball/ball.tscn` | `fall_speed` | 4.5 m/s |
| How fast the fall builds up | `scenes/ball/ball.tscn` | `fall_gravity` | 6.0 |
| Top rolling speed | `scenes/ball/ball.tscn` | `max_roll_speed` | 4.0 m/s |
| Slowing on flat pieces | `scenes/ball/ball.tscn` | `flat_braking`, higher stops sooner | 2.0 |
| Slowing sideways in the air | `scenes/ball/ball.tscn` | `air_braking`, higher falls straighter | 3.0 |
| Slowest and fastest slide | `scenes/ball/ball.tscn` | `slide_min_speed`, `slide_max_speed` | 0.7, 4.2 m/s |
| Pull down a slope | `scenes/ball/ball.tscn` | `slide_pull` | 2.2 |
| Bounce | `scenes/ball/ball.tscn` | Physics Material Override | 0.05 |
| Friction | `scenes/ball/ball.tscn` | Physics Material Override, keep at 0 | 0 |
| Stuck rule | `scenes/ball/ball.tscn` | Stuck Rule group | |
| Camera swing | `scenes/main.tscn` | `side_time`, higher is softer | 0.26 s |
| Camera descent | `scenes/main.tscn` | `fall_time`, higher is softer | 0.2 s |
| Camera tilt and distance | `scenes/main.tscn` | `pitch_degrees`, `distance` | 20°, 13.2 m |
| Jelly bounce | `scenes/ball/ball.tscn` | `jelly_speed` | 4.7 m/s |
| Time before a biscuit breaks | `scenes/rod/rod.tscn` | `crumble_time` | 0.4 s |
| How near counts as a close call | `scenes/ball/ball.tscn` | `close_call_degrees` | 21° |
| Stuck time limits, star targets | `levels/level_XX.tres` | `settled_limit`, `progress_limit`, `star_2_score`, `star_3_score` | per level |
| Colours of each theme | `scripts/data/tower_theme.gd` | | |
| Difficulty of levels | `scripts/data/level_math.gd` | see `docs/level-math.md` | |
| Shop items and prices | `scripts/data/shop.gd`, `hats.gd` | | |
| What Plop says | `scripts/data/lines.gd` | | |
| Sizes and layer spacing | `scripts/data/rod_spec.gd` | | |

If turning still feels uneven, raise `air_braking` and `flat_braking` first.

## Levels

`level_math.gd` decides how hard each level is and which layers it gets. `level_generator.gd` turns those into pieces. Levels 1 to 30 are saved in `levels/`, so you can edit them by hand. From level 31 they are generated while you play.

To add your own, duplicate a file as `level_31.tres`, set its `id` to 31 and edit the layers. Numbers must have no gaps. Broken level rules appear as warnings in the Debugger.

After changing the generator, save the 30 levels again. **This overwrites levels edited by hand:**

```powershell
C:\Godot\Godot_v4.8-stable_win64.exe --headless --path . --script res://scripts/tools/bake_levels.gd
```

Angles are degrees around the rod. 0 faces the camera when the level starts, and positive angles go right. A positive slope rolls the ball right.

The raised end of a slope must be next to a gap or another raised end. Otherwise it becomes a wall that shoves the ball sideways.

The low end of a slope should lead to a gap. If two slopes meet at their low ends, they form a valley that stops the ball. No made level has one.

## Run the tests

```powershell
C:\Godot\Godot_v4.8-stable_win64.exe --headless --fixed-fps 60 --path . res://tests/playtest.tscn --log-file playtest.log
```

The result is at the end of `playtest.log`: `ALL PASSED`, or the number of failures. The tests check that:

- every level follows the level rules and can be finished
- the ball rolls off every slope while the rod is still
- the rod stays centred and the ball stays in view
- a fast-spinning rod never pushes a piece into the ball
- turning the rod never moves the ball up a slope
- 300 levels meet their difficulty target and differ from the one before
- the shop works and old saves keep their hats
- made and endless levels can be won, and spikes, sleep and restart work

The tests also print how often a clumsy simulated player wins each level. Add `-- quick` for fewer runs, or `-- rules` for only the rule checks. They cannot tell you whether the game feels good.

## Build for Android

1. In Godot, open **Editor > Manage Export Templates** and install the 4.8 templates.
2. Install a JDK 17 and the Android SDK (platform 36 and build tools 36.1.0). Set both paths in **Editor > Editor Settings > Export > Android**.
3. Open **Project > Export**, choose **Android** and select **Export Project**.

The package name is `com.izga.slippycake`. It can't change after the first Google Play release. Google Play also needs an AAB signed with your own release key, not the debug APK.

## Next steps

1. Play it on a real phone and answer the questions in section 13 of the design document.
2. Give it to five people without explaining anything. Note where they stop playing.
3. Add the daily tower first (design document, section 7), then boosters and sticky pads.
