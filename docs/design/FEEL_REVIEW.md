# Why SnapGap isn't gripping yet: 5-reviewer panel (2026-12-04)

Reviewers: a hardcore mobile gamer (19), a casual teen (14), a tension/flow game designer, a player psychology expert, and a strict web-portal QA reviewer. Rules given to all of them: keep SnapGap's identity (holes + jumps, the obstacles, power-ups, shield, progression, monetization); no 1-button 20-second clone. CrazyGames rejected the game for "overall quality".

## What all 5 agree on
1. **Slow start.** 0 → 10 m/s over about 30 s on every run, so the first half-minute is dead. Start at about 8 m/s and reach 10 within 5 s; first wall around 2 s.
2. **Difficulty stops rising.** Top speed around 1,000 m, hard sections only from 3,500 m, so a good player plateaus (the owner dies at ~1,800 m every run, from boredom, not pressure). Hard sections from ~1,200 m; +0.5 m/s every 250 m with no cap; the snap window shrinks with distance.
3. **Too many safety nets.** Power-ups every 200-400 m, the free one at 1,000 m, mercy shield, Auto Hole, a 3-step Extra Life chain: death costs nothing. Keep them, but make them earned or rare and put them on the risky line; mercy shield only for struggling players (best < 600 m).
4. **No feel.** No sound, a plain-text HUD, "PERFECT" is only a number, and the snap is silent.
5. **Nothing to chase during the run.** No best line, no ghost, no near-miss signal.

## Ranked plan (kept to SnapGap's identity)
| # | Change | Emotion | Effort |
|---|---|---|---|
| 1 | Rework the curve: fast start; hard sections from ~1,200 m; +0.5 m/s per 250 m with no cap; snap window 6 m → 3.5 m by 3,000 m (red walls 3 → 2 m). Target death points: new ~500 m, average 1,200-1,800, good 2,500-3,500, 5,000+ rare | rush, mastery | LOW (tuning) |
| 2 | Instant retry: running again within ~1.5 s of death (tap anywhere); offers only from the 2nd death on | anger → retry | LOW |
| 3 | Best line + ghost: a glowing "BEST" gate on the track, a translucent ghost of your best run, "42 m to your best" | ego, rivalry | MED |
| 4 | Near-miss + death margin: last 10% of a hole = "CLOSE!" + 80 ms slow-motion + SNAP; on death a 1 s replay with "0.07 s late · 212 m from best" (feeds the brutal lines) | adrenaline, "my fault" | MED |
| 5 | Greed throws: a later throw = a tighter hole + a multiplier (Razor x2); combo x1 → x5 adds overdrive speed; a safe throw resets the combo; a broken combo shatters loudly | greed, risk | MED |
| 6 | Power-ups with risk: every 400-600 m, placed on the dangerous line; no free 1,000 m power-up; Double Score also adds speed | risk / reward | LOW-MED |
| 7 | Sound + music that escalate with speed and combo (heartbeat near death, layers on the combo) | dread, flow | MED (needs the owner's sounds) |
| 8 | Tension waves: 20-25 s build → 5-8 s spike → 3 s breather; a 15 s "Gauntlet" every 1,000 m at x3 score | rhythm | MED |
| 9 | Readable timing: first meeting with each wall type gets a short visual hint (ring); show when the hole will snap | fairness | LOW-MED |
| 10 | Quality look: HD Gappi animation, styled HUD and pop-ups, visual skippable control overlay, land in gameplay (first tap runs; menu after the first death) | first impression (portal) | MED-HIGH |

## Keep (all agree)
The hole that snaps shut and running through just before it closes; reading the wall (wood early, red late); hold-for-higher jump; the evolving galaxy bunny; the HD world.

## How to know it worked (playtest)
- Death distance varies ±40% between runs (not the same number every time).
- 70%+ of players retry within 5 s; 5+ runs per session.
- 3-6 near-misses per minute.
- Over 80% of deaths feel like "my fault".
- First real danger in under 10 s.
- A new best in about 1 of 6 runs.
