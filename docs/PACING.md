# Pacing plan (DRAFT v0, 2026-11-29)

Replaces the GDD's zone plan, which introduced everything by ~1,600 m. Target: content spread over **~10,000 m**, like Subway Surfers and Temple Run 2 (whose difficulty table runs to 15,000).

## The rule: introduce → hold → tighten → next

1. **Introduce** one new thing, in a safe, slow form. Nothing else changes at the same time.
2. **Hold** it constant for a while so the player learns it and starts hitting it every time.
3. **Tighten** it (shorter hole time, closer spacing, narrower windows) to the next skill tier.
4. Only then introduce the next new thing.

Speed rises smoothly the whole time and never jumps.

## Skill tiers = how wide the survive window is

Survive window = time between "too late" (smash) and "latest safe throw" (crushed by the snap). It is measured in ms, so it can be checked automatically in `tools/chain_check.py`.

| Tier | Who survives | Survive window |
| --- | --- | --- |
| T1 slow | Anyone | ≥ 900 ms |
| T2 good | Player after a few runs | 600–900 |
| T3 average | Regular player | 450–600 |
| T4 above avg | Skilled | 330–450 |
| T5 perfect | Expert | < 330 |

Tier limits are first guesses and will be tuned from playtests.

## Draft stage table (order and distances to be confirmed)

| Metres | Step | What | Target tier |
| --- | --- | --- | --- |
| 0–150 | Intro | Tutorial at 70% speed: brick only, "THROW NOW" ring | T1 |
| 150–800 | Hold | Brick, wide spacing. Glass breathers | T1 |
| 800–1,500 | Intro + hold | Hurdle / jump pieces (if approved) | T1 |
| 1,500–2,200 | Tighten | Brick holes shorter, walls closer | T2 |
| 2,200–3,000 | Intro + hold | Wood (thick), mild open time | T2 |
| 3,000–3,800 | Tighten | Wood to normal; top path + cracked floor intro | T3 |
| 3,800–4,600 | Intro + hold | Red brick (fast snap), mild | T3 |
| 4,600–5,500 | Tighten | Red brick to normal, mixed spacing | T4 |
| 5,500–6,500 | Intro + hold | Steel (read the gap) | T4 |
| 6,500–7,500 | Intro + hold | Underground path, fork gates | T4 |
| 7,500–8,500 | Tighten | Everything mixed, combos asked for | T5 |
| 8,500–10,000+ | Endless | T5 mix; only speed creeps up | T5 |

## What changes in the numbers (next step)
- Speed curve stretched for 10k (e.g. scale 3,500 m instead of 1,200, so 12 m/s is near only after ~10,000 m).
- Each wall type's open metres becomes per stage: mild when introduced, tightened later.
- The checker will print the stage and tier for every metre band, and fail if a stage misses its target tier.
