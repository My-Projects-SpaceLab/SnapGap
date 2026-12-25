# Review of the 2D sample (reference/hole-runner-sample/index.html)

Read on 2026-11-29. Single HTML file, canvas 900×500, about 300 lines of JS. Works as a prototype of the hole mechanic.

## Worth keeping (ideas to carry into Godot)
- **Platform layer:** one object detects itch / CrazyGames / Poki / Android and routes ads, gameplay start/stop and saving. Matches GDD part 10.
- **Seeded random (mulberry32)** and the daily seed from the date. Matches GDD "same seed = same course".
- **Jump buffer (0.12 s) and coyote time (0.08 s)**, variable jump by release.
- **Hole timer ring** over the wall and the shrink in the last 0.3 s.
- **Pause on tab hidden.**
- **Low barrier / hurdle** (yellow, 40 px tall, jump over it) with a coin arc over it, and **ground gaps** with coin arcs. Not in the GDD's v1 list; proposed for the 800–1,500 m stage in `docs/PACING.md` (awaiting owner OK).

## Against the GDD (remove or change)
| Sample has | GDD says | Action |
| --- | --- | --- |
| Drones | Never | Remove |
| Hole charges (max 6) + blue refill chips | Never; unlimited holes with recharge | Replace with recharge (2.1 m of running) |
| 3 hearts + invulnerability blink | Never; one death ends run (shield power-up only) | Remove |
| Hole life fixed 0.85 s (+upgrades) | Open time in metres per wall type | Use metres ÷ speed |
| Speed linear in pixels, `330 + 0.45 × m` | Smooth curve 6 → 12 m/s | Use the curve |
| Zones change spawn weights in steps | Chunks + waves + wall mix by distance | Rebuild as chunks |
| No timing grades | Early / Good / Perfect / Too late | Add |

## Bugs and timing problems found (so we don't repeat them)
1. **Two-finger bug:** `pointerup` from *any* finger sets `jumpHeld = false`. Releasing the throw finger cuts a held high jump short. Fix: track each finger by pointer id.
2. **Input judged on the frame, not the touch:** presses are flags read in the next `update`. With `dt` up to 33 ms, a Perfect can be lost on a slow phone. Fix: store the event timestamp and judge with it.
3. **`dt` clamp of 1/30 s:** on a slow frame the game runs in slow motion instead of catching up; feels like lag. Fix: fixed physics step (120 Hz) with an accumulator.
4. **Variable jump via velocity clamp** (`vy` capped at −260 when released) instead of two gravities. Works, but the GDD's gravity model is smoother.
5. **Crush check uses `pr.y >= GROUND − HOLE_H`** with no "jumped inside the hole" rule separate from the closing rule; deaths read the same to the player.
