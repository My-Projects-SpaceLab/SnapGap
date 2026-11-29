# SnapGap — Godot project (prototype, week 1)

Open this `game/` folder in **Godot 4.7 or newer** (owner uses 4.7.2) (Project Manager → Import → pick `game/project.godot`) and press **F5**.

## Controls
| Action | Touch, Mode A (split, default) | Touch, Mode B (buttons) | Keyboard / mouse |
| --- | --- | --- | --- |
| Jump (hold = higher, release = fall) | Left side | JUMP button | Space / W / ↑ (mouse click = touch) |
| Throw hole | Right side | THROW button | D / → / Enter |
| Pause / settings | II button top-right | same | Esc |
| Retry | Tap after death | same | R |
| Debug numbers on/off | Pause menu | same | F3 |

Mode A ignores touches in the middle 12% of the screen (pause menu: 10 / 12 / 15 / 0%).
Mode B: pause menu → MOVE / RESIZE BUTTONS → drag a button to move it, drag its yellow corner to resize.

## What's in this build
- Speed 7.5 → 13 m/s (start = your 2D sample). Every run starts from standing and speeds up; speed never jumps (max 3 m/s per second). Breathers = 5% speed dip for ~10 s every 450 m.
- Magic hole: targets the next wall within 8 m, opens in 0.12 s (contact before that = TOO LATE), shrinks top-down in its last 0.25 s and crushes for real.
- Jump holes: throw while in the air → hole at your height with extra room head-to-toe. From 2,200 m the extra room shrinks over 2 s, from 3,500 m over 1 s.
- Early / Good / Perfect grades with combo, freeze frame, near-miss slow-mo.
- Brick and glass walls, hurdles, gaps (fall = death).
- Stages: Walls + hurdles (0) → Glass + gaps (150) → Tighter (350) → Jump holes (600) → room shrinks in 2 s (900) → 1 s (1,300) → Expert (2,000).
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

Testing shortcut (keyboard): on the start or death screen press **1–7** to begin at stage 1–7 (1 = Walls + hurdles, 2 = Glass + gaps at 150 m, 3 = Tighter at 350, 4 = Jump holes at 600, 5 = room shrinks in 2 s at 900, 6 = 1 s at 1,300, 7 = Expert at 2,000). Score from these runs still counts toward BEST, so ignore BEST while testing.
