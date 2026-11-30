# SnapGap improvement list (updated 2026-11-30)

What's built, what's next, how each idea plays and looks. Decisions are in `DECISIONS.md`.

## Built
| Area | What | How it plays / looks |
|---|---|---|
| Jump | tap 0.86 m / 0.40 s; hold up to 1.56 m / 0.62 s; letting go rounds the jump off; late-jump grace 0.085 s | quick hop or bigger arc, never hanging |
| Hole | outline at the click, black locks your height 0.12 s later; room by grade; floor protection that shrinks stage by stage | you see your hole at once; Perfect = biggest |
| Glass | needs a hole like a wall; its hole never closes | a breather: cut through, no crush risk |
| Placement | coin groups of 3–5 on the real jump path or on top of blocks; min space + up to 50% random; max 2 same pieces in a row; groups unlock with speed | readable rhythm, never the same twice |
| New pieces | low brick row, brick stairs (high row), step, step up, brick gap (gap too wide to jump, bricks over it), step → hole, bricks → hole | up / down, risk for coins |
| Power-ups | magnet, shield, auto-hole, double coins; one every 140–220 m on the harder path | icon + draining ring top right |
| Streak bonus | 5 Perfects in a row → 6 s of ×2 points and a small speed boost | golden runner (label only in dev mode) |
| Best flag | a flag on the track at your best distance | you see your record coming |
| Dev mode (F3) | stage names, death reasons, hole numbers, timing grades, autopilot, batch test | normal mode stays clean |
| Coin lab | one piece frozen with jump paths drawn through the coins | tune coins safely, then the game uses it |
| Bot + skill report | every piece proven; typical runs: beginner ~560 m, average ~910 m, good ~1,400 m, pro ~2,100 m | difficulty measured |

## Next (suggested order)
| # | Idea | How it plays | Why |
|---|---|---|---|
| 1 | Tune coins in the coin lab with the owner | — | owner: coins still need work |
| 2 | Punch-up brick: throw a hole into a floating brick above → coins drop | a second use of the hole | more depth from one button |
| 3 | Cracked floor: throw a hole into the floor → drop to a lower path | the design doc's own idea | nobody else has it |
| 4 | Ceiling nudge 0.3 m on brick corners | clipping a corner slides you past | fewer cheap deaths |
| 5 | Night / theme flip every ~700 m | colours change as you go | free sense of progress |
| 6 | Death replay of the last second, slow-motion | the funny crush moment | share clip seed |
| 7 | Music from short loops, slightly faster with speed | — | feel |
| 8 | Daily course and friend challenge link (design doc part 8) | same course for everyone | reasons to come back |
| 9 | Secret cracked walls, all-deaths replay | — | word of mouth |
