# Slippycake: Game Design Document

Version 3.4 (level math, slopes and shop), 28 December 2026.

| Item | Decision |
|---|---|
| Genre | Relaxed hyper-casual physics game |
| Mode | Free Fall only |
| Platform | Android first, portrait, offline-capable |
| Engine | Godot 4.8, GDScript |
| View | 2.5D: 3D assets, fixed camera tilt; the camera swings around the rod with the ball |
| Assets | Public assets, plus simple custom pieces where needed |
| Title | Slippycake. On Google Play: "Slippycake: Ball Drop Game" |

**Changed in 3.4:** levels are generated from a difficulty budget, every special tile has a job, Plop can never go up a slope, and the shop has three shelves. `docs/level-math.md` in the project has the details.

**Changed in 3.3:** the game is now called Slippycake. Its working title was Pillar Descent. Section 12 has the store name and texts. The rules and levels are unchanged.

**Changed in 3.2:** the ball is now a character called Plop, and the tower is made of cake. Hazards, jelly and biscuits are in, with 30 made levels followed by endless generated ones, clean-fall chains, close calls, hats, sound, all menus and an Android build. Pieces arrive earlier than planned, and levels are longer.

**Changed in 3.1**, after the first play sessions with the prototype: the camera follows the ball around a centred rod, the ball falls slower and barely bounces, it is no longer held at the front, and the turning rod no longer carries it. Barriers on slopes are postponed (section 15).

Numbers marked **(tune)** are starting values for the prototype. Some were adjusted after the first play sessions on a computer. None have been tested on a phone.

## 1. Concept

A ball drops from above onto a tall rod with platforms and slopes fixed to it. The player drags a thumb to rotate the whole rod, opening a route so the ball reaches the bottom.

**Hook:** you never touch the ball. You turn the world under it.

**Feeling:** calm control. The player reads the next layers, makes a smooth turn, and watches the ball roll and fall.

### Design pillars

1. **Understood in five seconds.** One gesture, one goal.
2. **Calm, not frantic.** No countdown on the level. The only time limit is for a ball that has stopped making progress, and it comes with a clear warning.
3. **Instant retry.** Under 2 seconds from fail to the next drop.
4. **Rolling matters.** Slopes and momentum set this game apart, not only falling through gaps.

### Closest competitor

Helix Jump uses the same basic input: [turn the tower so the ball drops through gaps and avoid red sections](https://helixjump.world/how-to-play/). Without a clear difference, this game will look like a copy.

| | Helix Jump | Slippycake |
|---|---|---|
| Ball | Bounces constantly | Rolls, settles and falls |
| Main skill | Timing a gap under a bounce | Steering momentum with slopes |
| Tower | [Endless, new every run](https://helixjump.world/how-to-play/) in one web version | Hand-placed levels with a visible bottom |
| Mood | Reflex and risk | Relaxed flow |

Avoid Helix Jump's signature "fall through three layers to smash the next one" rule.

## 2. Game mode

**Free Fall is the only launch mode.** Each level has predetermined platforms and slopes. The player rotates the rod while the ball moves.

**Arranged Fall is parked.** Placing pieces and then only watching delays feedback, makes retries slow, and requires an inventory and solution check for every level. It can return after launch as a "Planner" mode using the same pieces.

## 3. Core loop

1. The level opens with the rod in view and the ball held above it.
2. The ball drops after 1 second **(tune)**, or at the player's first drag.
3. The player rotates the rod. The ball rolls, drops and collects coins.
4. The ball reaches the base (win), or it touches a hazard or gets stuck (fail).
5. Win shows score and stars, then Next. Fail restarts the same level.

Target run length: 15 to 60 seconds, depending on rod length.

## 4. Controls

- Drag left or right anywhere on screen. The front of the rod follows the thumb.
- **The entire rod rotates as one piece.** Single rings never rotate separately.
- A drag across the full screen width turns the rod 180° **(tune)**.
- Maximum rotation speed is 360° per second **(tune)**.
- **The rod must always feel equally easy to turn.** The same thumb speed gives the same pace on screen, in both directions. A change of direction takes effect at once, with no leftover movement from a fast swipe.
- On release, the rod eases to a stop in about 0.15 seconds **(tune)**.
- No tilt, double-tap or second finger. Extra touches are ignored.

## 5. Rules

### Win

The ball touches the base.

### Fail

The run ends when either happens:

1. **Hazard:** the ball touches a hazard piece.
2. **Stuck:** the ball no longer has the momentum to reach the next gap, and the player does not free it in time.

Falling fast or landing hard never fails the run.

### What counts as stuck

Typical cases are a ball resting on a flat platform, or caught in a **counter-slope**: two slopes tilted towards each other that form a valley.

The ball is stuck when **either** check is true:

| Check | Condition | Catches |
|---|---|---|
| **Settled** | The ball touches a piece and moves slower than 0.15 m/s relative to it for 3 seconds without a break **(tune)** | Resting on a flat platform or at the bottom of a valley |
| **No progress** | The ball clears no new layer for 10 seconds **(tune)** | Rocking in a valley, endless bouncing, or turning the rod back and forth |

In levels 1 to 5 the limits are 5 and 15 seconds, so new players have time to learn.

**How the timers work**

- Speed is measured relative to the piece, not the screen. A ball resting on a still rod is settled. Turning the rod under it counts as movement.
- The settled timer resets when the ball moves faster than 0.15 m/s for 0.3 seconds, or clears a layer. Contact breaks shorter than 0.2 seconds do not reset it.
- The no-progress timer starts at the first contact after the drop. It resets only when the ball clears a new layer.
- Both timers stop while the game is paused, and end when the ball touches the base.

**Warning and rescue**

- For the final 2 seconds of either timer, the ball pulses and a ring around it closes.
- The player can still rotate the rod during the warning. Getting the ball rolling, or turning the rod under it, clears a settled warning. Only dropping to a new layer clears a no-progress warning.
- If time runs out, the ball fades gently and the Fail screen says "Ball stuck". A hazard fail says "Hit a hazard".

### Physics errors

If the ball leaves the lane or passes into a piece, return it to the last cleared layer without penalty and reset both timers. This is a bug safeguard, not a fail.

### Ball lane

The ball must stay visible and must not fall off the outside of a platform.

- The ball moves in a ring at a fixed distance from the rod's centre.
- It can roll all the way around the rod. The camera swings with it, so the ball never disappears behind the rod.
- **On a slope, the ball stops only at a barrier.** Otherwise it slides to the low end and drops off. Turning the rod against the slope brakes it; turning with the slope speeds it up. It never moves up.
- The player keeps rotating the rod to bring a slope or gap to the ball.
- A turning platform slides under the ball instead of carrying it. This is how a player brings a gap to a resting ball.
- The ball slows down on flat platforms and drifts little in the air, so it falls almost straight.

This works on a computer in automated tests. Test it on a phone, with people, before building content.

## 6. Rod and pieces

### Starting dimensions (tune)

| Element | Value |
|---|---|
| Rod radius | 1.0 m |
| Ball radius | 0.3 m |
| Ball lane radius | 1.6 m |
| Platform outer radius | 2.2 m |
| Distance between layers | 2.5 m |
| Gap width | 90° early, never below 45° |
| Slope | 60° to 90° wide, tilted 10° to 20° |

At the lane radius, a 45° gap is about 1.2 m wide, twice the ball's diameter.

### Pieces

Each layer is a ring of pieces with at least one gap, or one biscuit where the ring is closed. Introduce one new piece at a time.

| Piece | In the game | Behaviour | First level | Visual cue |
|---|---|---|---|---|
| Platform | Cake slice | Flat; the ball rests or rolls | 1 | Icing with sprinkles |
| Gap | Gap | Opening to the next layer | 1 | Empty space |
| Slope | Slide | Rolls the ball sideways | 3 | Own colour, tilt and white arrows |
| Hazard | Chillies | Ends the run on contact | 6 | Red spikes and an angry face |
| Bounce pad | Jelly | Throws the ball up | 9 | Ring symbol |
| Breakable tile | Biscuit | Breaks 0.4 s after contact | 12 | Cracks and chocolate chips |
| Booster | Not built | Speeds the ball along its arrow | Later | Arrow symbol |
| Sticky pad | Not built | Slows the ball, but never below 0.3 m/s | Later | Matte, dotted |

A **counter-slope** is a pattern of two slopes, not a new piece. It first appears in level 8, and both slopes use the normal slope colour. It stops the ball, so it is a barrier; the prototype levels leave it out until barriers are designed (section 15).

Hazards must differ by shape as well as colour, so colour-blind players can read them.

"Reward rail" and "risk chute" from the old concept are now level patterns built from these pieces, not separate pieces.

## 7. Levels and progression

Rod length changes from level to level and is measured in layers.

| Levels | Layers | Theme | New |
|---|---|---|---|
| 1-5 | 10-14 | Strawberry Morning | Rotation, wide gaps, slopes from 3; only a stuck ball can fail |
| 6-10 | 15-20 | Mint Lagoon | Chillies from 6, jelly from 9 |
| 11-15 | 18-23 | Blueberry Night | Biscuits from 12, quick turns from 14 |
| 16-20 | 20-25 | Caramel Sunset | |
| 21-25 | 20-27 | Neon Grape | |
| 26-30 | 22-27 | Lemon Sky | |
| 31+ | up to about 30 | Themes repeat | Generated while playing, without end |

- Levels come in groups of five: warm-up, normal, twist, peak, treat. A level is not always harder than the one before, but always different.
- Each level has a target win rate and a lead card that gives it its character.
- Difficulty comes from gap width, spike width and the choice of layers, not length alone.
- Levels 1-30 are saved files that can be edited by hand.
- **Next:** a daily tower, the same for everyone that day, with one hat piece as its prize and a streak that forgives one missed day.

### Level rules

- Every layer has a gap of at least 45°, or a biscuit as the way down.
- The low end of a slope leads to a gap, unless a barrier is intended. With the rod still, the ball must roll off by itself.
- Spikes may wait under a hole only from level 14, and only after an easy layer, so the player sees them coming.
- The ball can be freed from every platform and counter-slope by rotating the rod within the time limits.
- Do not place a hazard where a normal rescue would push the ball into it before level 21.
- The next two layers must be visible before the ball reaches them.
- A new piece first appears alone, in a safe place.
- The designer must finish every level three times in a row before it is accepted.

### Ball types

The **level** chooses how the ball behaves. The **player** chooses only its appearance. This keeps scores comparable and levels fair.

| Ball | Difference | First use |
|---|---|---|
| Standard | Balanced | Level 1 |
| Bouncy | Higher rebound | Level 25 |
| Heavy | Little bounce, breaks tiles at once | Level 35 |
| Swift | Higher top speed | After launch |
| Magnet | Attracts nearby coins | After launch |

## 8. Score and rewards

**Score = descent + completion + coins + flow + tricks**

| Part | Starting value (tune) |
|---|---|
| Descent | 10 per layer cleared |
| Completion | 100 |
| Coins | 5 each |
| Flow | From the second consecutive layer cleared without contact: 10, 20, 30, up to 50 each |
| Tricks | 25 when a bounce leads directly through a gap |
| Smooth slide | 10 for leaving a slope at speed |
| Close call | 15 for passing close to chillies without touching them |

Example: 10 layers, a win, 12 coins, and one chain of three clean layers gives 100 + 100 + 60 + 30 = **290**.

- **On a roll:** from the fourth clean layer in a row, the screen edge turns rainbow and coins count double.
- **Stars:** 1 for finishing; 2 and 3 for score targets stored in each level.
- **Unlocks:** finishing a level always unlocks the next. Stars are never a gate.
- **Coins:** buy hats (15), flavours (8) and trails (7) for Plop. Owning a full shelf pays 250 coins once. Coins never buy an advantage.
- **After any fail:** coins from that run are lost and its score is not recorded. The fail card shows how far the player got.

### Scoreboard

- **At launch, on device:** best score per level, total score and highest level.
- **Online, second step:** one leaderboard for the sum of the best level scores.
- **Service:** Google Play Games Services. A [community Godot plugin supports submitting scores and showing leaderboards](https://github.com/godot-sdk-integrations/godot-play-game-services). It needs a custom Gradle build and lists Godot 4.3+; test it with 4.8 before committing.

The game must remain fully playable without signing in.

## 9. Screens

| Screen | Contents |
|---|---|
| Home | Title, rod, Play, best score, Leaderboard, Settings |
| Game | Coins, level progress, score, Pause, stuck warning around the ball |
| Win | Score, stars, best score, Next, Retry |
| Fail | Reason (hazard or stuck), progress reached; tap anywhere to retry |
| Hats | Try on, buy and wear hats |
| Levels | All levels with their stars, grouped by theme |
| Settings | Music, sound, vibration, privacy |

**Tutorial:** level 1 shows an animated thumb until the first drag. No text windows.

## 10. Visuals and sound

### What to keep from the mockups

- Pale striped rod, coloured platforms and a bright ball that stands out.
- Simple top bar and large Play button.

### Plop and the dessert world

- Plop is always the brightest, simplest thing on screen. His face shows the game state: calm, falling, sleepy, scared, hurt or happy.
- He comments in short speech bubbles and babbles instead of speaking, so sound needs no translation.
- Failing is a joke, not a punishment: spikes make him yelp, and a stuck ball falls asleep.
- Winning drops him into a big cake, and a cherry lands on his head.
- Six themes change every five levels: Strawberry Morning, Mint Lagoon, Blueberry Night, Caramel Sunset, Neon Grape and Lemon Sky.

### What to change

- Ignore the left/right reward labels. They cover the route.
- The leaderboard belongs on Home and Win, not over the rod during play.
- Reduce glow and particles so hazards and gaps remain clear.
- The opening mockup says "Stack Horizons". The name is now Slippycake, on every screen and in the store.

### Camera

- Always looks at the rod, so **the rod stays in the centre of the screen**. The downward angle is fixed at about 20° **(tune)**.
- Glides down with the ball and swings around the rod when the ball drifts sideways. Both movements start and stop softly.
- The light swings with the camera, so the side in view is never dark.
- The ball stays about one third from the top, with roughly three layers visible below.

### Sound

Notes that rise as a chain grows, squishy landings, Plop's babble, and a music loop that gains a beat while he is on a roll. The game must work muted.

### Assets

Everything is made by the project itself: models are built by code, and `tools/make_audio.py` makes the sounds. The only outside file is the [Fredoka font](https://fonts.google.com/specimen/Fredoka), under the Open Font License. Record every new file in `assets/LICENSES.md`.

## 11. Godot implementation

### Starting from the 2.5D Starter

| Starter part | Action |
|---|---|
| Compatibility renderer, `Game` autoload, HUD, coin | Keep and adapt |
| 1280x720 landscape window | Change to 1080x1920 portrait |
| `StaticCamera` | Keep the tilt; follow the ball down and around the rod |
| `Player` (`CharacterBody3D`) and keyboard movement | Replace with the ball and drag input |
| Coin check `body is Player` | Change to `body is Ball` |
| Physics engine | Set explicitly to Jolt Physics |

[Jolt is built into Godot and is the default for new projects](https://docs.godotengine.org/en/stable/tutorials/physics/using_jolt_physics.html), but the starter does not set it explicitly.

### Scene structure

```text
Main (Node3D)
├── FollowCamera (Camera3D)
├── Light (DirectionalLight3D)
├── Rod (AnimatableBody3D)      rod.gd: drag input and rotation
│   ├── RodMesh
│   └── Layers                  built from level data
├── Ball (RigidBody3D)          ball.gd: lane, speed limit, contacts, stuck timers
├── Base (StaticBody3D)
├── LevelLoader (Node)
└── HUD (CanvasLayer)
```

The ball must **not** be a child of the rod. Godot warns that a rigid body under a [constantly moving node can behave unpredictably](https://docs.godotengine.org/en/stable/classes/class_rigidbody3d.html).

### Physics

- **Rod:** use `AnimatableBody3D`, rotated in `_physics_process()`. Its [estimated linear and angular velocity affects bodies in its path](https://docs.godotengine.org/en/stable/classes/class_animatablebody3d.html), so it can push the ball. It does not carry it, because the ball has no friction.
- **Ball:** use `RigidBody3D` with `continuous_cd` on. This [misses fewer impacts for small, fast objects](https://docs.godotengine.org/en/stable/classes/class_rigidbody3d.html).
- **Lane and speed limit:** apply in [`_integrate_forces()`, the recommended place for direct control](https://docs.godotengine.org/en/stable/classes/class_rigidbody3d.html). Do not set position or velocity from `_process()`.
- **Contacts:** enable `contact_monitor` and set `max_contacts_reported` to at least 4. The default of 0 reports nothing.
- **Stuck check:** run both timers in the physics step. Relative speed is the ball's velocity minus the rod's surface velocity at the ball's position (angular velocity × distance from the axis). Keep all limits as exported variables. Turn off `can_sleep` on the ball so the check always runs.
- **Signals:** the ball emits `stuck_warning`, `stuck_cleared` and `run_failed(reason)`. The HUD only listens.
- **Collision:** build arcs from convex wedges of 15°, or 7.5° on slopes. Make collision shapes direct children of the rod body; meshes can sit under `Layers`.
- **Performance:** keep collision and visuals active only for layers near the ball.

Prototype values **(tune)**: gravity 9.8 on pieces and 6.0 while falling, fall speed 4.5 m/s, maximum roll speed 4 m/s, ball bounce 0.05, friction 0. Slides run at 0.7 to 4.2 m/s with 2.2 times the normal pull. Braking is 2.0 per second on flat pieces and 3.0 in the air. The camera trails by about 0.3 seconds sideways and 0.2 seconds down.

### Level data

Store each level as a Godot `Resource`, so levels can be edited without changing code.

| Field | Example |
|---|---|
| `id` | 7 |
| `ball_type` | `STANDARD` |
| `theme` | `lake` |
| `settled_limit`, `progress_limit` | 3, 10 seconds |
| `star_2_score`, `star_3_score` | 260, 340 |
| `layers` | List of layers, top to bottom |

Each layer lists its pieces: `type`, `start_degrees`, `width_degrees`, `slope_degrees` and coin positions. Uncovered angles are gaps. A small checking script should reject overlaps and gaps below 45°.

Save progress in `user://save.json`, with a version number.

## 12. Android release

### Building

- Godot 4.8 can [install the Android and Java SDKs through Project > Setup Android Build](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html).
- Test with an APK on a real phone from the first milestone.
- Google Play needs an [AAB from a Gradle build, signed with a non-debug keystore](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html). Back up the keystore and password outside the project.

### Google Play requirements

| Requirement | Effect on the plan |
|---|---|
| [New apps must target Android 16 (API 36)](https://support.google.com/googleplay/android-developer/answer/11926878) | Set target SDK 36 |
| [API 37 is required from August 2027](https://developer.android.com/blog/posts/google-play-adaptive-quality-standards) | Plan an update; portrait lock will no longer hold on large screens |
| [Three foldable screenshots are required from April 2027](https://developer.android.com/blog/posts/google-play-adaptive-quality-standards) | Make the layout work on wide screens, with background filling the sides |
| [Personal accounts created after 13 November 2023 need 12 testers opted in for 14 continuous days](https://support.google.com/googleplay/android-developer/answer/14151465/) | Recruit testers before the content is finished |

### Store name and texts

| Item | Text | Length |
|---|---|---|
| Store title | Slippycake: Ball Drop Game | 26 of 30 |
| Name under the icon | Slippycake | 10 |
| Short description | Spin the cake, save the wobbly ball. A funny drop game you can play offline. | 76 of 80 |
| Package name | `com.izga.slippycake` | Can't change after the first release |

- **Brand:** always one word, with only the first letter capital: Slippycake. On the home screen it is split over two lines to fit.
- **Ball:** still called Plop inside the game. Keep Plop out of the store title, because [many apps already use it](https://play.google.com/store/search?c=apps&hl=en&gl=US&q=Plop).
- **Why this name:** it describes the ball sliding down a cake, and it is spelled as it sounds. On 27 December 2026, [Google Play in the US had no results for it](https://play.google.com/store/search?c=apps&hl=en&gl=US&q=Slippycake).
- **Search words:** "ball drop game" is a phrase Google suggests, but [its results are crowded](https://play.google.com/store/search?c=apps&hl=en&gl=US&q=ball%20drop%20game). Expect people to find the game by its name first.
- **Watch out for:** [Slappy Cakes](https://en.wikipedia.org/wiki/Slappy_Cakes), a restaurant chain with a similar name.
- **Avoid in the title:** "Helix", rankings, prices and emojis. [Google's metadata rules](https://support.google.com/googleplay/android-developer/answer/9898842) forbid the last three.

### Performance goals

- 60 FPS on a mid-range Android phone, with no visible stutter.
- Cold start under 4 seconds.
- Download under 80 MB.

## 13. Milestones

Move on only when the exit test passes.

| Milestone | Build | Exit test |
|---|---|---|
| **M0: Feel** | One 10-layer rod, ball, platforms, gaps, slopes, stuck rule, drag, restart. Grey shapes, on a phone | 4 of 5 testers understand it without help and choose to replay |
| **M1: Slice** | 10 levels, hazards, coins, score, stars, one theme, sound | Testers finish level 10; nobody blames the controls for most fails |
| **M2: Content** | 50 levels, all launch pieces and balls, skins, saves, three themes | Every level passes the level rules |
| **M3: Closed test** | AAB, store page, wide-screen layout, optional leaderboard | 14-day test complete; no known crash |
| **M4: Release** | Production build | Approved on Google Play |

### M0 test questions

1. Does the ball stay readable as the camera swings around the rod, without feeling dizzying?
2. Does the rod turn at an even pace under the ball, without jitter or tunnelling?
3. Can a player steer deliberately with slopes?
4. Do players understand why a stuck ball failed, and does it feel fair?
5. Can players bring a gap to a ball resting on a flat platform in time?
6. Does the game stay relaxing with the stuck warning?

If question 3 fails after tuning, rework slopes before making more levels. They are the main difference from Helix Jump.

## 14. Risks

| Risk | Response |
|---|---|
| Looks like a Helix Jump copy | Show slopes and rolling first in levels, icon and video |
| Ball gets stuck too often or cannot be freed | Reduce braking on flat pieces; widen gaps; lengthen the limits |
| Stuck fail feels sudden or unfair | Make the warning earlier and clearer |
| Ball fails while it still looks in motion | Adjust the speed limit; check relative speed on a real phone |
| Physics feels random | Limit speed; use low bounce and consistent angles |
| Rolling jitters over wedge joins | Smooth the arcs; use finer wedges |
| Camera swing feels dizzying | Make the sideways follow softer; lower the maximum roll speed |
| Level creation takes too long | Reuse tested layer patterns |
| Scope grows | No new mode or online feature before M1 passes |

## 15. Open decisions

| Decision | Default until decided | Decide by |
|---|---|---|
| Trademark check for "Slippycake" | Use the name; search the EU, US and Serbian registers before the store page goes public | M3 |
| Barriers that stop the ball on slopes in higher levels | None. Counter-slopes stay out; check that a ball can be freed from one before using it | M1 |
| Rules that need bounce: trick points, Bouncy and Heavy balls | Unchanged, but the standard ball now barely bounces | M1 |
| Monetisation | None in M0 and M1. No ads during a run, ever | M2 |
| Online leaderboard at launch | Local scores only | M2 |
| Play account type: personal or business | Personal, so plan for 12 testers | M1 |
| iOS version | Not planned; revisit after Android launch | After M4 |
