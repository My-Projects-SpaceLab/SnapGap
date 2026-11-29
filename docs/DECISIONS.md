# Decisions log

Every choice we make, with the options we did not take and why. Newest at the bottom. Never delete rows; mark them "replaced by Dxx".

## D01 — GDD is a reference, not a contract (2026-11-29)
- **Decision:** `docs/design/v1.0_Base.md` gives starting values. Distances, zones, obstacles, themes and timings can all change.
- **Why:** the owner said so; numbers must be tuned by playtest and by the timing chain (`docs/TIMING_CHAIN.md`).

## D02 — One source for all timing numbers (2026-11-29)
- **Decision:** `tools/chain_check.py` holds every speed-linked constant and checks the safety rules. The Godot project will load the same values from one config resource.
- **Other options:** numbers scattered in scripts (rejected: one change silently breaks another); spreadsheet (rejected: can't run safety checks automatically).

## D03 — Touch controls: two modes, player picks (2026-11-29)
- **Mode A, split screen (default):** touch anywhere on the left half = jump, anywhere on the right half = throw.
- **Mode B, two buttons:** visible JUMP button bottom-left and THROW button bottom-right; touches outside the buttons do nothing.
- **Same rules for both:** act on finger down; track each finger by its touch id (so releasing the throw finger never cancels a held jump); judge timing from the touch event time; jump and throw at the same moment both work.
- **Why default A:** biggest targets, no aiming, works with any grip. **Why keep B:** some players want to see where to press, and it avoids accidental taps near the middle.
- **Not yet decided:** whether Mode B buttons can be resized/moved; whether the middle of the screen gets a small dead zone in Mode A.

## D04 — Sample game is reference only (2026-11-29)
- **Decision:** `reference/hole-runner-sample/index.html` (HTML5 canvas) is kept to learn from, not to ship. The real game is Godot 4 / GDScript per the GDD.
- **Remove from it (GDD "never" list):** drones, hole charges + refill chips, 3 hearts. See `docs/analysis/sample_review.md`.

## D05 — Work split between cloud and laptop (2026-11-29)
- **Cloud (this repo):** docs, math checks, GDScript code, reviews.
- **Laptop (only when needed):** running Godot, exporting, testing on a real phone. Godot is not installed in the cloud session.

## D06 — Commit authorship (2026-11-29)
- **Decision:** commit messages carry no AI tool names or co-author lines.
