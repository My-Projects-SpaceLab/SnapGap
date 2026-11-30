# SnapGap — Godot project

Open this `game/` folder in **Godot 4.7 or newer** (Project Manager → Import → `game/project.godot`) and press **F5**.

## Controls
| Action | Touch, Mode A (split, default) | Touch, Mode B (buttons) | Keyboard / mouse |
| --- | --- | --- | --- |
| Jump (tap = hop, hold = higher) | left side | JUMP button | Space / W / ↑, or hold the left mouse button on the left half |
| Throw hole | right side | THROW button | D / → / Enter, or the right mouse button |
| Pause / settings | II top right | same | Esc |
| Retry | tap after a crash | same | R |
| Dev mode on / off | pause menu | same | F3 |

Mode A ignores touches in the middle 12% of the screen (pause menu: 10 / 12 / 15 / 0%). Mode B: pause → MOVE / RESIZE BUTTONS.

## What's in this build
- Speed 8.0 → 13 m/s, smooth; every run starts from standing.
- Jump: tap = 0.86 m quick hop; hold longer = higher, up to 1.56 m; letting go rounds it off.
- Hole: the outline appears at your click; the black locks your height 0.12 s later. Perfect = biggest. Low throws make a floor hole (less forgiving each stage).
- Walls, glass (needs a hole; never closes), hurdles, gaps, air holes, bridges, brick rows (run under or jump on), brick stairs, steps, brick gap.
- Power-ups (icons top right): **M** magnet, **S** shield (one crash), **A** auto-hole (you still jump), **x2** double coins.
- Coins on the real jump path and on top of bricks. BEST flag on the track.
- First-run tutorial with rewind. Every number is in `scripts/tuning.gd`.

## Coin lab
Open `scenes/coin_lab.tscn` and press **F6**. One piece, frozen, with the exact jump paths (white = full hold, grey = tap) through its coins. Left / Right = piece, Up / Down = speed, T = tap path, R = reroll. It uses the same `scripts/placement.gd` as the game.

## Dev mode (F3)
Stage names, death reasons with hole / body numbers, timing grades, debug line. Keys on the start or crash screen: **1–7** start at a stage, **B** autopilot, **N** autopilot skill, **M** batch test (every skill plays 8 runs at 4× speed; table on the start screen).

## What to test and tell me
1. Jump and speed feel. 2. Glass. 3. Bricks and steps (stage 2 = key 2, stage 3 = key 3). 4. Power-ups. 5. Coins in the lab: which ones feel wrong. 6. Any red error in Output / Debugger: screenshot it.
