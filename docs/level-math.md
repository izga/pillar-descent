# Slippycake: Level Math

The rules that generate levels, written like the par sheet of a slot game. The numbers live in `scripts/data/level_math.gd`. The geometry lives in `scripts/data/level_generator.gd`.

## The idea

| Slot game | Slippycake |
|---|---|
| Symbol | Card: one layer with one clear job |
| Symbol weight | How often a card is dealt |
| Return to player | Target win: share of first tries a clumsy test player wins |
| Volatility | Whether risk is spread evenly, or calm with sharp peaks |
| Seed | Level number. The same number always gives the same level |

One difference matters: the level is dealt before play starts, and nothing is rolled during a run. The player always loses to something visible.

## Formulas

Every card has a risk *p*, the chance that the test player ends the run on it.

```text
win chance   P = (1 - p1) x (1 - p2) x ... x (1 - pn)
cost         c = -100 x ln(1 - p)
budget       B = -100 x ln(target win)
```

Costs add up, so building a level means dealing cards until the total is close to the budget.

- Target 80% win gives a budget of 22: about two chilli gates.
- Target 50% win gives a budget of 69: about six gates.

## Difficulty curve

Levels come in teeth of five. Each tooth has its own shape, and the whole curve rises slowly.

| Step in the tooth | Role | Target win at the start | Target win far in |
|---|---|---:|---:|
| 1 | Warm-up | 94% | 66% |
| 2 | Normal | 88% | 52% |
| 3 | Twist | 93% | 59% |
| 4 | Peak | 80% | 36% |
| 5 | Treat | 95% | 74% |

```text
rise(level)   = 1 - e^(-(level - 1) / 16)
target(level) = start + (far - start) x rise(level)
heat(level)   = 0.8 x rise(level) + step offset     (between 0 and 1)
layers        = (11 to 27, following rise) x step length
```

**Heat** makes the same card tighter: narrower gaps (104° down to 66°) and wider spikes.

So a level is not always harder than the one before. It always has a different target. A study of generated puzzle levels used the same saw shape, [rising for five levels and dropping at the sixth, and saw it in data from 975 players](https://ar5iv.labs.arxiv.org/html/1905.06379).

## Cards: the job of every tile

A special tile is only placed when it changes what the player should do.

| Card | What is there | What the player decides | From level | Cost at heat 0 / 0.5 / 1 |
|---|---|---|---:|---|
| **Drop** | Gap almost under Plop | Keep still, or fix the aim to keep the chain | 1 | 0 / 0 / 0 |
| **Turn** | Gap to one side | A rest: turn at your own pace | 1 | 0 / 0 / 0 |
| **Slide** | Slope leading into a gap | Use the shortcut and leave it fast | 3 | 0 / 0 / 0 |
| **Roof** | Two slopes back to back | Coins on the spiked side, or the calm side | 5 | 0 / 0 / 0 |
| **Gate** | Spikes on the short way | Go the long way, marked with coins | 6 | 6.6 / 10.6 / 12.2 |
| **Hop** | Jelly between two walls of spikes | Bounce, then turn while in the air | 9 | 1.0 / 1.0 / 1.3 |
| **Door** | Closed ring with one biscuit | Find the biscuit and break through | 12 | 0 / 0 / 0 |
| **Hurry** | Spikes under the hole above | Turn before landing | 14 | 4.9 / 7.0 / 14.6 |

What each tile is for:

- **Spikes** guard the short way, wait behind a gap for players who overshoot, or sit under a hole. They are never random decoration.
- **Jelly** is only used where spikes block both sides. Bouncing is the only way over.
- **Biscuits** are only used where there is no gap. One in three lies right under Plop, so a chain can crunch straight on.
- **Slopes** always lead into a gap.

The zero costs are real measurements, not blanks. Those cards set the rhythm; gates and quick turns carry the danger. Real players will probably lose some runs on jelly, because the test player always knows how hops work.

## Dealing a level

1. Take the target win, budget, heat and number of layers from the level number.
2. Pick the **lead card**, which gives the level its character. Leads come from a shuffled bag, like lottery balls drawn without putting them back. Neighbours never share one. A new card always leads its first level.
3. Draw a volatility between 1.5 and 6. Low spreads the risk, high gives calm stretches with sharp peaks.
4. Deal the cards one by one:

```text
need    = budget left / cards left
weight  = base weight x (4 if lead) x (e^(-((cost - need) / volatility)^2 / 2) + 0.02)
```

5. Deal 24 hands and keep the one closest to the budget that shows the lead card often enough.
6. Compare its mix of cards with the previous level. If less than 20% is different, deal again.
7. Build the pieces and check them against the level rules.

| Card | Drop | Turn | Gate | Hurry | Slide | Roof | Hop | Door |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Base weight | 26 | 16 | 16 | 9 | 12 | 6 | 9 | 9 |

### What may follow what

- A level starts with Drop or Turn. It never ends with Hurry, Slide, Roof or Hop.
- At most four Drops in a row, and two of any other card.
- Hurry only comes after Turn, so there is always time to see it.
- Slide and Roof never follow Slide or Hop. Hop never follows Hop or Hurry.
- After a Roof only Turn or Door may follow, because Plop can leave on either side.

## Levels 1 to 30

"Measured" is the share of 40 runs won by the clumsy test player. With 40 runs, a difference of up to about 15 points can be chance.

| Level | Lead | Layers | Budget | Target win | Measured |
|---:|---|---:|---:|---:|---:|
| 1 | Free fall | 10 | 6 | 94% | 100% |
| 2 | Turns | 13 | 15 | 86% | 100% |
| 3 | Slides | 13 | 12 | 89% | 100% |
| 4 | Free fall | 14 | 32 | 72% | 100% |
| 5 | Slides | 13 | 10 | 90% | 100% |
| 6 | Chilli gates | 15 | 15 | 86% | 80% |
| 7 | Slides | 18 | 26 | 77% | 67% |
| 8 | Free fall | 15 | 21 | 81% | 80% |
| 9 | Jelly hops | 20 | 47 | 63% | 60% |
| 10 | Slides | 16 | 15 | 86% | 77% |
| 11 | Jelly hops | 19 | 21 | 81% | 87% |
| 12 | Biscuit doors | 21 | 36 | 70% | 70% |
| 13 | Slides | 18 | 29 | 75% | 70% |
| 14 | Quick turns | 23 | 59 | 56% | 65% |
| 15 | Free fall | 19 | 19 | 83% | 87% |
| 16 | Jelly hops | 20 | 26 | 77% | 77% |
| 17 | Chilli gates | 23 | 43 | 65% | 57% |
| 18 | Slides | 20 | 35 | 71% | 72% |
| 19 | Biscuit doors | 25 | 69 | 50% | 52% |
| 20 | Quick turns | 22 | 22 | 80% | 65% |
| 21 | Free fall | 21 | 30 | 74% | 67% |
| 22 | Slides | 25 | 48 | 62% | 45% |
| 23 | Biscuit doors | 20 | 39 | 68% | 70% |
| 24 | Jelly hops | 27 | 77 | 46% | 55% |
| 25 | Chilli gates | 21 | 24 | 79% | 72% |
| 26 | Quick turns | 25 | 33 | 72% | 67% |
| 27 | Slides | 25 | 53 | 59% | 55% |
| 28 | Biscuit doors | 23 | 43 | 65% | 52% |
| 29 | Free fall | 27 | 83 | 44% | 42% |
| 30 | Jelly hops | 22 | 26 | 77% | 67% |

From level 6 on, the measured rate is on average 6 points from the target, and 17 at most.

Levels 1 to 5 have no spikes, so the test player always wins them. They teach turning and slopes. That is a choice: to make them harder, lower `FIRST` for the Gate card.

## Slope rules

1. **Plop never goes up a slope.** His speed is measured on the slope's own surface, so turning the rod the wrong way cannot carry him.
2. **Turning against the slope brakes** him to 0.7 m/s. Turning with it speeds him up, to at most 4.2 m/s.
3. **Slopes pull 2.2 times harder** than plain gravity would, because the slopes are gentle.
4. **Leaving at 2.6 m/s or more is a smooth slide:** +10 points.
5. After leaving, he stays ahead of the slope's end, so a fast turn cannot scoop him back up.

The settings are in the Slope group of `scenes/ball/ball.tscn`.

The approach follows two sources: [gravity along the slope with a little friction and a speed limit](https://wiki.ncot.uk/Game%20Development/Movement/Slopes/), and Tiny Wings, where [the player controls how much speed a slope gives](https://soyouwannagame.dev/watch/hill-diving/).

## Shop

| Shelf | Items to buy | Prices | Whole shelf |
|---|---:|---|---:|
| Hats | 15 | 40 to 900 | 5,710 |
| Flavours (Plop's colours) | 8 | 60 to 1,000 | 2,800 |
| Trails | 7 | 70 to 850 | 2,630 |

- A win pays about 50 coins, so everything takes roughly 220 wins.
- Owning a full shelf pays 250 coins once.
- Nothing in the shop changes how Plop moves or scores.

### Is more than one kind of item good for engagement?

Probably yes, if the shelves are different and progress is visible.

- Collections suit casual games when they [show what is owned and missing, and reward completing a set](https://www.gamerefinery.com/attracting-and-retaining-players-with-collection-systems/). That is why each shelf shows "2 of 15" and pays a bonus.
- Meta advises developers to [offer variety, make equipped items visible in play and give several paths of progress](https://developers.meta.com/vr/resources/monetization-tips-iap/). A hat, a colour and a trail can be worn together and are all visible while falling.
- Collectible albums grew [from 20% to 70% of the top 100 grossing games](https://www.blog.udonis.co/mobile-marketing/mobile-games/hybrid-casual-games).

This is industry advice, not a controlled test. Looks also matter less in a game nobody else watches. Check with testers whether they open the shop a second time before adding more.

## Checking and tuning

Run from the project folder on Windows:

```powershell
$godot = "C:\Godot\Godot_v4.8-stable_win64.exe"
& $godot --headless --fixed-fps 60 --path . res://tests/playtest.tscn --log-file rules.log -- rules
& $godot --headless --fixed-fps 60 --path . res://tests/playtest.tscn --log-file cards.log -- calibrate
& $godot --headless --fixed-fps 60 --path . res://tests/playtest.tscn --log-file wins.log -- measure
```

| Command | What it does |
|---|---|
| `rules` | Checks slopes, 300 levels and the shop |
| `calibrate` | Measures the cost of every card. Add names, such as `calibrate gate hop`, for only those |
| `measure` | Win rate per level. Add numbers, such as `measure 14 15`, for only those |

| To get | Change in `level_math.gd` |
|---|---|
| Harder or easier levels overall | `WIN_START` and `WIN_END` |
| A faster climb | Lower `RISE` |
| More of one tile | Its number in `WEIGHT` |
| A tile earlier or later | Its number in `FIRST` |

After changing the shape of a card, run `calibrate`, copy the new costs into `COST`, and save the levels again with `bake_levels.gd`. This overwrites levels edited by hand.

**The test player is not a person.** Its win rate is good for comparing levels, but [a bot's pass rate is not a human pass rate](https://github.com/Scouten2/LevelDesignSkill/blob/4f1e0ca6420619bc9d5ba7a10bfffe2b5c69ae76/skills/level-design/references/genre-casual-mobile.md). Once people play it, compare their first-try wins with the targets and scale `WIN_START` and `WIN_END`.
