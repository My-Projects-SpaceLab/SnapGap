# SnapGap improvement proposals (2026-11-29)

Everything I recommend changing, why, how it works, how it looks, and where the idea comes from.
Nothing here is built yet; the owner picks. Decisions already made are in `DECISIONS.md`.

## A. Jump — design it by result

| # | Change | How it works | How it looks / feels | Why (source) |
|---|---|---|---|---|
| A1 | **Tap = 0.40 s, 0.9 m** | a quick "n": up 217 ms, down 183 ms | snappy hop over hurdles, no hanging | Mario tap 350 ms, Dino 450 ms |
| A2 | **Hold = same n + 0.2 s, 1.6 m** | while held, upward speed stays full for up to 0.2 s, then the same curve down | bigger arc, still crisp | Celeste `VarJumpTime = 0.2 s`; Dino hold 567 ms |
| A3 | **Remove the apex float** | no gravity drop at the top | no "stuck in the air" look (top time 408 → ~200 ms) | Mario has none; our float was 60% longer than Mario's top |
| A4 | **Double jump: 2.3 m or drop it** | second tap in the air adds a clearly bigger second n | reaches the high brick layer and high coins | Subway `doublejump: jump limit 2` |
| A5 | Keep late-jump grace 0.10 s and early-tap memory 0.12 s | already built | no "I pressed it!" deaths | Celeste `JumpGraceTime = 0.1` |
| A6 | **Ceiling nudge 0.3 m** | clipping the corner of a floating brick slides you past it | fewer cheap deaths on bricks | Celeste `UpwardCornerCorrection = 4 px` (0.36 body) |

## B. The magic hole — when it opens, how big it is

| # | Change | How it works | How it looks / feels | Why |
|---|---|---|---|---|
| B1 | **Rule B: the hole appears at your click and locks its height after the 0.12 s ripple** | the outline shows at once; the black fills in 0.12 s later at your body height then | you see your hole immediately; it ends up where your body is | best Perfect pass rate without guessing your future path (`docs/analysis/air_hole_physics.md`) |
| B2 | **Room by grade** | Perfect 0.8 m around your body, Good 0.56 m, Early 0.36 m | a Perfect hole is visibly bigger | perfection is the skill, not a big hole (owner) |
| B3 | Small hop near a ground wall (owner to decide) | option 1: near the floor a throw always makes a normal floor hole; option 2: keep it as the player's mistake | — | owner's screenshot 2 |
| B4 | Hole preview ring on the wall before you throw (target marker) | already built as a small arrow; make it a faint ring at the height your hole would take | you learn where it will open | Mario 1-1 "teach by showing" |

## C. Track building — the placement rulebook (`docs/research/REFERENCE_GAMES.md` §4)

| # | Rule | Example | Source |
|---|---|---|---|
| C1 | **Coins in groups of 3–5**, 7 only for a full jump arc, never long chains | 3 at the top of a hurdle jump, 5 over a gap | Mario rows 1–4; Subway 7-coin curves |
| C2 | **Every coin group says one thing**: jump here / be this high / risk for reward | coins through an air hole show the height | Mario, Subway |
| C3 | **Coins on the real jump path**, centred on its top, or **on top of floating bricks** | — | Mario coins sit on block layers |
| C4 | **Two floating brick layers**: low (tap reaches it), high (hold or from the low layer) | low layer top ~1.0 m, high ~1.8 m | Mario 4th / 8th tile (74% of all blocks) |
| C5 | **~75% short gaps** (tap clears), ~25% long (hold only) | — | Mario: 76% of pits are 1–2 tiles |
| C6 | **Space after a piece = physics minimum, plus a random extra of up to 50%** | at 9 m/s after a wall: 6.6–9.9 m | Chrome Dino `maxGap = 1.5 × minGap` |
| C7 | **Never more than 2 of the same piece in a row** | — | Dino `maxObstacleDuplication: 2` |
| C8 | **Groups unlock with speed**: doubles from ~8 m/s, triples from ~9 m/s | — | Dino: cactus groups only above speed 4 / 7 |
| C9 | **Power-up about every 120–200 m**, on the harder path, never two on screen | shield on the high brick layer | Mario every 116 tiles; GDD 250 m |
| C10 | **First 3 s empty** | — | Dino `clearTime: 3000` |

## D. New pieces and combinations (Mario ideas, made ours with the hole)

| # | Piece | How it plays | Why it's fun |
|---|---|---|---|
| D1 | **Floating brick row** (low / high layer) | run on top of it or under it | choice: high = coins + risk, low = safe |
| D2 | **Steps up / down** (1 m blocks) | tap up a step, run, drop | rhythm without walls |
| D3 | **Brick wall with coins on top** | hole through (safe) or jump onto it (coins) | greed choice |
| D4 | **Punch-up brick** | throw a hole into a floating brick above you → coins drop | our version of Mario's ?-block, uses the hole |
| D5 | **Cracked floor** (GDD) | throw a hole into the floor → drop to a lower path | the GDD's own idea, nobody else has it |
| D6 | **Secret cracked wall** (GDD) | slightly different wall → bonus room | word of mouth |
| D7 | Combos: brick-row → gap → wall; step-up → air hole; double wall on a brick layer | from the pattern library (now 15, target 25) | variety without new art |

## E. Difficulty and pacing

| # | Change | Why |
|---|---|---|
| E1 | Re-tune stages with the skill-tier bots after every change; targets: BEGINNER 400 m+, AVERAGE 800 m+, GOOD 1,600 m+ | GDD part 6 targets; current model: 690 / 1,020 / 1,610 m |
| E2 | Keep speed smooth 7.5 → 13 m/s (Dino: 7.7 → 16.6 bodies/s) | matches the most played auto-runner |
| E3 | Breathers = 5% speed dip (built) | owner rule |

## F. Feel and clarity

| # | Change | How it looks |
|---|---|---|
| F1 | **More look-ahead**: runner at 20–25% of the screen (now 28%) | see walls earlier at high speed (Dino shows 92% ahead) |
| F2 | Death slow-mo replay of the last 1 s (GDD replay clip seed) | the funny crush moment |
| F3 | Music: short sections reused, slightly faster with speed / during FEVER | like SMB's "time running out" speed-up |
| F4 | Sound effects briefly take over one music channel | clear feedback (SMB does exactly this) |
| F5 | Later: walls land on the beat | Geometry Dash idea |

## G. Reasons to come back

| # | Change | Status |
|---|---|---|
| G1 | FEVER after 5 Perfects, BEST flag, "so close" | built |
| G2 | **Night flip every ~700 m** | Dino `invertDistance: 700`; cheap progress signal |
| G3 | Daily course, friend challenge link (GDD part 8) | not built |
| G4 | Secret walls, all-deaths replay (GDD) | not built |

## H. Tools and testing

| # | Tool | Status |
|---|---|---|
| H1 | Playtest bot proves every new piece before it ships (`tools/sim.py`) | built; update for A/B/D changes |
| H2 | Skill-tier report after every tuning change (`sim.py --skills`) | built |
| H3 | In-game autopilot + batch test (keys B / N / M) | built |
| H4 | APK placement extraction script (Subway etc., run on the laptop) | not written |
| H5 | Phone test: slow-motion video of a tap vs the jump (GDD touch test) | owner |

## Suggested order

1. **Build 1 — core feel:** A1–A6, B1–B2, C1–C10. Bot + skill report before testing.
2. **Build 2 — new pieces:** D1–D4 and more combinations, F1.
3. **Build 3 — come back:** G2, G3, F2, sound / music pass.
