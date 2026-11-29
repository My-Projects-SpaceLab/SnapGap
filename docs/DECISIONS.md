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

## D07 — Jump = hold to rise, release to fall, at any moment (2026-11-29, owner)
- **Decision:** holding the jump touch keeps rising (up to the high-jump limit). Releasing at any instant starts the fall right away. Each finger is tracked by its own id, so lifting the throw finger never affects the jump.
- **Fixes:** the sample's two-finger bug (`docs/analysis/sample_review.md` #1).

## D08 — Mode B buttons movable and resizable; Mode A has a middle dead zone (2026-11-29, owner)
- **Mode B:** player can drag and resize the jump and throw buttons (saved per device).
- **Mode A:** the middle ~12% of the screen width (range 10–15%, to tune) ignores touches.
- Extends D03.

## D09 — The snap shrink crushes for real (2026-11-29, owner; replaces TIMING_CHAIN finding 4)
- **Decision:** the hole shrinks with its bottom staying on the floor and its top coming down. When its height drops below the 0.86 m hitbox while you are inside, you are crushed. A millisecond late = crushed. That is the game.
- **Math:** contact happens 96 ms into the 0.25 s shrink, so 154 ms before the final snap. `tools/chain_check.py` now uses this.
- **Rejected:** shrink as a visual-only warning (my earlier suggestion). It removes the tension the game is about.

## D10 — Slow pacing over ~10,000 m: introduce → hold → tighten → next (2026-11-29, owner)
- **Decision:** replace the GDD zone plan (everything by ~1,600 m) with `docs/PACING.md`. One new thing at a time, held constant, then tightened, then the next.
- **Evidence:** with the real crush, the GDD numbers demand expert timing on wood and red brick by 800 m (survive window 271 ms).

## D11 — Scoring windows follow the stages, and Perfect never kills (2026-11-29, owner left this to us)
- **Decision:** Perfect / Good windows change only on "tighten" steps, never while something is being introduced. The Perfect window always sits fully inside the survive window, so a Perfect throw can never crush. The checker enforces this.
- **Combos:** asked for only once the player reaches the T5 stage (owner: "combinations are good once you hit it").

## D12 — Upgrades are secondary (2026-11-29, owner)
- **Decision:** first fix the rules so a player of each skill tier reaches a known distance. Only after that, decide if upgrades should change any timing.

## D13 — First-run tutorial with rewind (2026-11-29, owner)
- **Decision:** only on first load/install: 3 hole walls, then 3 hurdles, each failure rewinds ~8 s and replays; then "YOU'RE READY!" and the real run. Later runs start on a random seed. Details: `docs/TUTORIAL.md`.
- **Replaces:** the GDD tutorial (150 m at 70% with rings, no retry loop).

## D14 — Jump holes: the hole appears at the runner's height (2026-11-29, owner)
- **Decision:** throwing while airborne puts the hole at the runner's predicted height at the wall (assuming the current hold/release stays). The whole hitbox path through the wall must fit in the 1.4 m hole, or the runner hits the top/bottom edge.
- **Math:** brick jump holes are fair at all speeds; wood ones only at high speed (`docs/PACING.md`).
- **Other option:** hole at the height at the moment of tapping. Simpler, but the runner has already moved by the time it reaches the wall, so it feels unfair. Awaiting owner confirmation.

## D15 — Breathers are speed dips, not easy content (2026-11-29, owner)
- **Decision:** speed −5% for ~10 s, then back up. The content mix does not get easier. Hard stretches may start from ~2k.
- **Replaces:** GDD "Breather chunks" (glass + coins only).

## D16 — Different death per material (2026-11-29, owner)
- **Decision:** each wall material has its own death: e.g. brick/red = crushed (squash), wood = stuck (jammed in), steel = bonk. Final list decided with art and sound.

## D17 — Path-end sections from ~8k (2026-11-29, owner)
- **Decision:** ground disappears for 10–20 s; only floating bricks, up/down and jump holes; then ground returns. See `docs/PACING.md` phase D.

## D18 — Jump hole = your height at the tap, plus shrinking extra room (2026-11-29, owner; replaces the D14 "predicted height" idea)
- **Decision:** throwing while in the air (feet above 0.30 m) makes the hole at the runner's height at the moment of the tap, with 0.45 m extra above the head and below the feet. From a later stage that extra room shrinks: to 0 over 2 s (from 2,200 m), then over 1 s (from 3,500 m). Too slow = stuck / hit / crushed.
- **Why:** it is a "trick" the player learns later; at first it is generous, then it asks for speed.
- **Rejected:** predicted height at the wall (my suggestion). The owner's version makes the player's timing matter more.

## D19 — Tutorial replays only the failed piece (2026-11-29, owner)

## D20 — Falling off the end of a path = death (2026-11-29, owner)

## D21 — Jump release detail (2026-11-29, my interpretation of D07)
- **Decision:** releasing the jump cuts upward speed to 2.0 m/s, so the fall starts right away. A tap always gives at least 0.10 s of rise (about 0.8 m), so a quick tap still clears a 0.5 m hurdle.
- **Why:** a pure "release = instant fall" would make a tap only a few cm high. Both numbers are in `game/scripts/tuning.gd` for tuning.

## D22 — Input judged on the next physics tick (2026-11-29)
- **Decision:** touches are acted on at the next 120 Hz physics tick (≤ 8.3 ms later), with agile event flushing on and input accumulation off. A Perfect can be off by at most one tick.
- **Other option:** timestamp each touch and correct for the delay. Godot 4 events carry no timestamp, so the correction would be a guess. Revisit if testers feel lag.

## D23 — Prototype draws everything in code (2026-11-29)
- **Decision:** one scene, one script (`game/scripts/main.gd`) draws grey boxes and HUD with `_draw()`. No art, no extra scenes yet.
- **Why:** fastest to test the feel; nothing to break when art comes in (week 4).

## D24 — Target Godot 4.7 (2026-11-29, owner's laptop has 4.7.2)
- **Decision:** the project is marked for Godot 4.7 so it opens without the upgrade warning. Code uses only features from 4.3 and later.
