# First-run tutorial (D13)

Runs **only on first load / first install**. Every run after it starts on a random seed with no training.

## Flow

| Step | What happens | Pass condition | On fail |
| --- | --- | --- | --- |
| 1. Holes | 3 brick walls, spaced wide. Glowing "THROW NOW" ring on the right side (or the THROW button in Mode B) at the perfect moment | 3 walls passed through a hole | Rewind ~8 s, run up to that wall again |
| 2. Jumps | 3 hurdles. "HOLD" hand on the left side (or the JUMP button) | 3 hurdles cleared | Rewind ~8 s, run up to that hurdle again |
| 3. Ready | "YOU'RE READY!" | — | — |
| 4. Real run | Normal run starts; speed now rises by distance | — | — |

## Rules
- Tutorial speed: 70% of start speed (4.2 m/s). 8 s of rewind = about 34 m of run-up.
- **Rewind, not death:** a quick rewind effect (~0.5 s, the world scrolls back), then the runner is put 8 s before the piece that was failed. No death screen, no score.
- Walls already passed stay passed (proposal; see open doubt 2 in `PROGRESS.md`).
- No text needed: rings, hand icons and the rewind itself teach the rule.
- Saved flag `tutorial_done`. A "Replay tutorial" option sits in settings.
