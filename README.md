# Pillar Descent

A calm physics game for phones, made in Godot 4.8. A ball drops onto a tall rod with platforms and slopes. You never touch the ball: you turn the rod to open a way down.

**Status:** first playable version (milestone M0), with two 10-layer test levels. Hazards, coins, score, stars and saving also work. It has not been tried on a phone yet.

The full design is in `game doc & assets/pillar-descent-game-concept.docx`, version 3.1.

## Run it

1. Open Godot 4.8 and choose **Import**.
2. Select `project.godot` in this folder.
3. Press **F5**.

| Input | Action |
|---|---|
| Drag left or right | Turn the rod |
| Left / Right arrow | Turn the rod, for testing on a computer |
| R | Restart the level |
| Esc | Pause |

## How to play

- Reach the base to win.
- Touching a red spiked piece ends the run.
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
- **On a slope, the ball stops only at a barrier.** Otherwise it rolls to the low end and drops off. There are no barriers yet.

## Folders

```text
assets/          Sounds, models and textures (empty for now), and LICENSES.md
levels/          One .tres file per level. Edit them in the Inspector
scenes/          main, ball, rod, coin and HUD
scripts/
  autoload/      save_game.gd: progress saved on the device
  data/          Level format, dimensions, score and level rules
  game/          Rod, ball, camera, level loading and game flow
  ui/            HUD, stuck ring, stars, tutorial thumb
tests/           An automated player that checks every level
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
| Bounce | `scenes/ball/ball.tscn` | Physics Material Override | 0.05 |
| Friction | `scenes/ball/ball.tscn` | Physics Material Override, keep at 0 | 0 |
| Stuck rule | `scenes/ball/ball.tscn` | Stuck Rule group | |
| Camera swing | `scenes/main.tscn` | `side_time`, higher is softer | 0.3 s |
| Camera descent | `scenes/main.tscn` | `fall_time`, higher is softer | 0.2 s |
| Camera tilt and distance | `scenes/main.tscn` | `pitch_degrees`, `distance` | 20°, 15.5 m |
| Stuck time limits, star targets | `levels/level_XX.tres` | `settled_limit`, `progress_limit`, `star_2_score`, `star_3_score` | per level |
| Sizes and layer spacing | `scripts/data/rod_spec.gd` | | |

If turning still feels uneven, raise `air_braking` and `flat_braking` first.

## Add a level

1. Duplicate `levels/level_02.tres` as `levels/level_03.tres`. Numbers must have no gaps.
2. Set `id` to 3 and edit the layers. Any angle without a piece is a gap.
3. Run it. Broken level rules appear as warnings in the Debugger.

Angles are degrees around the rod. 0 faces the camera when the level starts, and positive angles go right. A positive slope rolls the ball right.

The raised end of a slope must be next to a gap or another raised end. Otherwise it becomes a wall that shoves the ball sideways.

The low end of a slope should lead to a gap. If two slopes meet at their low ends, they form a valley that stops the ball. Levels 1 and 2 have none.

## Run the tests

```powershell
C:\Godot\Godot_v4.8-stable_win64.exe --headless --fixed-fps 60 --path . res://tests/playtest.tscn --log-file playtest.log
```

The result is at the end of `playtest.log`: `ALL PASSED`, or the number of failures. The tests check that:

- every level follows the level rules and can be finished
- the ball rolls off every slope while the rod is still
- the rod stays centred and the ball stays in view
- a fast-spinning rod never pushes a piece into the ball

They cannot tell you whether the game feels good.

## Next steps

1. Install the Android build tools with **Project > Setup Android Build**, then try level 1 on a real phone.
2. Answer the six M0 questions in section 13 of the design document. Tune before adding levels.
3. Decide how barriers stop the ball on slopes in higher levels.
4. For M1: ten real levels, sound, and Home and Settings screens.

Levels 1 and 2 are test rods, so they use some pieces earlier than the design allows. Replace them in M1.
