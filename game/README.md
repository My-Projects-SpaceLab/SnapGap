# SnapGap — Godot project (prototype, week 1)

Open this `game/` folder in **Godot 4.7 or newer** (owner uses 4.7.2) (Project Manager → Import → pick `game/project.godot`) and press **F5**.

## Controls
| Action | Touch, Mode A (split, default) | Touch, Mode B (buttons) | Keyboard / mouse |
| --- | --- | --- | --- |
| Jump (hold = higher, release = fall) | Left side | JUMP button | Space / W / ↑, or hold left mouse button on the left half |
| Throw hole | Right side | THROW button | D / → / Enter, or **right mouse button** (works while holding left = jump) |
| Pause / settings | II button top-right | same | Esc |
| Retry | Tap after death | same | R |
| Debug numbers on/off | Pause menu | same | F3 |

Mode A ignores touches in the middle 12% of the screen (pause menu: 10 / 12 / 15 / 0%).
Mode B: pause menu → MOVE / RESIZE BUTTONS → drag a button to move it, drag its yellow corner to resize.

## What's in this build
- Speed 7.5 → 13 m/s (start = your 2D sample). Every run starts from standing and speeds up; speed never jumps (max 3 m/s per second). Breathers = 5% speed dip for ~10 s every 450 m.
- Magic hole: targets the next wall within 8 m, opens in 0.12 s (contact before that = TOO LATE), shrinks top-down in its last 0.25 s and crushes for real.
- Early / Good / Perfect grades with combo, freeze frame, near-miss slow-mo.
- Brick and glass walls, hurdles, gaps (fall = death).
- Track built from 15 authored patterns (double, triple, slalom, hop→hole, leap→hole, air hole, bridge…) with variety rules: no repeats, no long wall-only streaks, rest alternates short/long.
- Stages: Warm-up (0) → Leaps (150) → Rhythm (350) → Air holes (600) → Bridges (900) → Faster (1,300) → Expert (2,000).
- Jump: tap = 0.86 m quick hop; hold longer = higher, up to 1.56 m; letting go rounds the jump off (Mario-style). No double jump.
- Air holes: jump at the coach's "JUMP + HOLD", keep holding, throw at "THROW!". Every piece is checked by `tools/sim.py`.
- Holes: the outline appears at your click; the black locks your height 0.12 s later. Perfect = biggest room. Low throws make a floor hole (protection), less forgiving each stage. Air room 1.0 → 0.5 m by stage. Coins show the height; coach until you pass 3; BULLSEYE +10 for dead centre.
- Coins, generated sound effects, particles, squash/stretch, speed lines, screen shake on death.
- First-run tutorial: 3 walls, 3 hurdles. Each piece has its own 3 s run-up; a fail rewinds to that run-up only. After "YOU'RE READY!" the run carries on with no reset. Replay from the pause menu.
- Debug line at the bottom: speed, metres, stage, how long a brick hole stays open, windows, your last throw in ms.

## What to test and tell me
1. Does a tap feel instant (jump and throw)? Any delay on the phone?
2. Hold vs tap jump: does releasing drop you at the right moment? Does a tap still clear a hurdle?
3. Throw timing: watch the "last: PERFECT 182ms" debug numbers. Do the windows feel fair?
4. Crush: when you die, did it feel like your fault?
5. Jump holes from 2,200 m: possible? too easy / too hard?
6. Tutorial: clear without reading text? Rewind OK?
7. Any error in Godot's Output / Debugger panel: copy the red line and send it to me.

Autopilot (keyboard): **B** on/off, **N** change skill (Beginner → Average → Good → Pro → Ace → Machine), **M** batch test: every skill plays 8 runs at 4× speed and the table appears on the start screen and in Godot's Output panel.

Testing shortcut (keyboard): on the start or death screen press **1–7** to begin at stage 1–7 (1 = Warm-up, 2 = Leaps at 150 m, 3 = Rhythm at 350, 4 = Air holes at 600, 5 = Bridges at 900, 6 = Faster at 1,300, 7 = Expert at 2,000). Score from these runs still counts toward BEST, so ignore BEST while testing.
