# Timing chain: how every number depends on speed

Source of truth for numbers: `tools/chain_check.py`. Change a constant there, run it, and copy the new output here.
The GDD (`docs/design/v1.0_Base.md`) values are **starting points only**. They are not fixed.

## The chain (what drives what)

```
metres run ──► speed (smooth curve, cap 12 m/s)
                 │
                 ├─► hole open time   = open metres ÷ speed   (per wall type)
                 ├─► crossing time    = (wall thickness + 0.44 hitbox) ÷ speed
                 ├─► latest safe throw = open time − crossing time   (must stay ≥ 0.40 s)
                 ├─► recharge         = 2.1 m ÷ speed (min 0.12 s, max 45% of time to next wall)
                 ├─► min wall gap     = 2.1 m + 0.40 s × speed
                 ├─► throw range time = 8 m ÷ speed
                 └─► jumpable gap     = 60% of full-jump distance at this speed
metres run ──► timing windows (Perfect / Good get tighter; Too late stays 0.12 s)
```

## Numbers at a glance (from chain_check.py, run 2026-11-29)

| Metres | Speed | Reached at | Throw range | Recharge | Min wall gap | Perfect | Good up to |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 0 | 6.00 | 0 s | 1333 ms | 350 ms | 4.50 m | 120–300 ms | 550 ms |
| 400 | 7.70 | 58 s | 1039 ms | 273 ms | 5.18 m | 120–270 | 500 |
| 800 | 8.92 | 106 s | 897 ms | 235 ms | 5.67 m | 120–270 | 500 |
| 1600 | 10.42 | 189 s | 768 ms | 202 ms | 6.27 m | 120–240 | 450 |
| 2400 | 11.19 | 262 s | 715 ms | 188 ms | 6.58 m | 120–210 | 400 |
| cap | 12.00 | never | 667 ms | 175 ms | 6.90 m | 120–210 | 400 |

Latest safe early throw (ms), **before D09** (snap-instant crush). If you throw earlier than this, the hole snaps while you are inside:

| Speed | Brick | Wood | Red brick |
| --- | --- | --- | --- |
| 6.00 | 1443 | 810 | 810 |
| 8.92 | 971 | 545 | 545 |
| 10.42 | 831 | 466 | 466 |
| 12.00 | 722 | **405** | **405** |

Jump: high jump 2.007 m / 781 ms in the air. Hop 1.003 m / 455 ms. One physics tick (120 Hz) = 8.33 ms = 5 cm at start, 10 cm at cap.

## What the numbers tell us (findings)

1. **(Before D09)** The 0.40 s safety rule held, but only by 5 ms at the cap (405 ms for wood and red). Any tuning that lowers wood/red open metres, raises thickness, or raises the cap breaks it. Run the checker after every change.
2. **Wood and red brick have exactly the same latest-safe time** at every speed (6.8 − 1.94 = 5.8 − 0.94 = 4.86 m). They feel different (long cross vs fast snap) but punish the same throw. Could be intended; worth deciding.
3. **Good throws are always safe** on every wall at every speed (latest-safe stays above the Good limit). Only Early throws on wood/red can crush. This matches the design.
4. ~~Shrink should be visual only~~ → **replaced by D09: the shrink crushes for real.** Contact is 96 ms into the shrink (154 ms before the snap). With that, the GDD numbers fail the 0.40 s rule from 800 m on wood/red (survive window 271 ms = expert). That is why pacing moved to `docs/PACING.md`.
5. **Too late = 0.12 s needs a physical reason.** Proposal: the hole takes 0.12 s to open (ripple). Contact before it is fully open = smash. That ties the rule to something the player can see.
6. **Timing windows tighten in steps** (at 400, 1200, 2400 m) while speed is smooth. To keep "everything is a chain", windows could be a smooth function of speed too. Open question.
7. **Freeze frame (0.05 / 0.08 s) must pause every game timer equally**, including hole timers and recharge, or it silently steals safety margin. All timers run on game time, never wall-clock.
8. **GDD text mismatch:** part 4 says wood has "normal open time", part 6 gives wood 6.8 m vs brick 9.6 m. The checker uses 6.8 m.
