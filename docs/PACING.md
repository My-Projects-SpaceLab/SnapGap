# Pacing plan (DRAFT v1, 2026-11-29)

> **Update (session 6):** the live stage table and the 15 track patterns are in `game/scripts/tuning.gd` (`STAGES`, `PATTERNS`) and explained in `docs/DECISIONS.md` D29–D34. This page keeps the long-term phase plan (wood, red brick, steel, coin bricks, path-end sections).

v0 put the hard section near 10k. Owner: hard parts can start from 2k, 4k or 5k, as long as there are **gaps to breathe**. Distances below are starting guesses and will be tuned from playtests.

## Core rule: introduce → hold → tighten → next
One new thing at a time. Hold it so the player learns it. Tighten it. Only then the next thing. Speed always rises smoothly.

## Breathers = a speed dip, not easy content (D15)
- Content does **not** go back to easy/medium. The mix stays the same.
- Speed eases down 5% over ~1 s, holds ~10 s, eases back over ~3 s.
- Why it is safe: hole time is measured in **metres of running**, so when speed dips every timing window widens on its own. The chain stays correct.
- After each hard stretch; spacing tuned in playtests (start: every ~60–90 s of play).

## Skill tiers (survive window = time between smash and crush)
T1 slow ≥ 900 ms · T2 good 600–900 · T3 average 450–600 · T4 above avg 330–450 · T5 perfect < 330. Guesses; checked by `tools/chain_check.py`.

## Phases

**Phase A: learn the basics (0 → ~2,000 m)**
1. Walls only: small/short and big/tall, wide spacing (T1).
2. Hurdles (left = jump) (T1).
3. Gaps between land pieces (T1 → T2).
4. Walls, hurdles and gaps mixed (T2).

**Phase B: risk layer (~2,000 → ~5,000 m)**
5. **Coin bricks above:** short floating bricks (1–2 s long) with coins. Jump up for coins = risk (landing, next wall comes fast). Staying low = safe, fewer coins.
6. **Gaps below with up and down:** the player chooses to go up onto bricks or stay on the ground over gaps.
7. **Holes in raised brick walls** (not always).
8. **Jump holes on brick** (D14): throw while in the air, the hole appears at your height.
9. New wall materials slot in here one at a time: wood (thick), then red brick (fast snap), then steel (read the gap).
Hard stretches can start anywhere from ~2k, always followed by a breather.

**Phase C: everything mixed (~5,000 → ~8,000 m)**
10. All pieces mixed; combos start to matter (T4 → T5).
11. Wood jump holes appear only here: the math says they are nearly impossible at slow speed (see below).

**Phase D: end of the path (~8,000 m+)**
12. **Short path-end sections:** the ground ends for 10–20 s. Only floating bricks, up and down, jump holes. Then the ground comes back.
13. These repeat with breathers in between; only speed keeps creeping up.

## Why this is engaging (design notes)
- **Greed is the core:** late throw = more points, too late = smash. Jump for coins = more coins, bad landing = death. Every risk is optional and visible.
- **Choice every few seconds:** high (coins, risk) or low (safe). Throw now (safe, low points) or wait (Perfect).
- **Tension → release:** hard stretch → speed dip → hard stretch. The player feels the relief without being told.
- **Every death is the player's own fault:** all dangers visible ≥ 1.2 s ahead. Death type tells you what went wrong (crush vs stuck vs bonk).

## Jump-hole math (from `tools/chain_check.py`)
When the runner may touch the wall after take-off to fit through an air hole (1.4 m hole, 0.86 m hitbox):

| Speed | Brick, high jump | Brick, hop | Wood, high jump | Wood, hop |
| --- | --- | --- | --- | --- |
| 6 m/s | 272 ms window | 176 ms | 82 ms | 10 ms (unfair) |
| 9 m/s | 410 ms | 266 ms | 190 ms | 118 ms |
| 12 m/s | 546 ms | 354 ms | 264 ms | 172 ms |

So: **brick jump holes are fair from the start; wood jump holes only from high speed.** Jump holes get *easier* as speed rises, because you cross the wall faster. That balances the rest of the game getting harder.
