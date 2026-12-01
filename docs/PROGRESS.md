# Progress log

Update at the end of every work session. Newest session on top.

## Session 30 — 2026-12-01 (lands, lava walls, gold Gappi)

**Done** (D88, D89): open-sky gaps, round holes, fewer shooting stars, sharper pictures; lands by distance (frost / purple crystal / stone + tiles), dark lava stone walls, gold Gappi unlocked at 5 crystals, test key Z for zones, clean-up notes. **Not tested in Godot yet:** owner tests.
**Next:** owner's test; store, skins in the store, ads, more todo items (TODO.md).

## Session 29 — 2026-12-01 (HD world art)

**Done** (D86, D87): smart zoom; the owner's HD art in the game: one seamless land strip with ends at gaps, walls and feet standing in the grass, sea strip, sky / hills / floating islands moving at different speeds, shooting stars, comets and meteors in the upper sky, sparkles, 6-frame coin spin, new hurdles, crumble, power-ups, bricks. Run animation a little slower. Preview `docs/scene_mock.png`. **Not tested in Godot yet** (no Godot in the build machine): the owner tests.
**Open:** violet glow behind holes if the dark sky hides them (owner decides after testing); keep or undo the zoom (owner testing); menu background picture not used yet.

## Session 28 — 2026-12-01 (challenge curve)

**Done** (D85): late-stage forgiveness down, 20 razor edge sections, 17 sections fixed for late stages, `stage_to`, holes fully dark. Curve per section (average / good / pro / ace): Rhythm 90/97/100/100, Faster 68/86/97/100, Expert 48/69/86/96, Mixer 37/61/78/95, Hard 31/56/79/95, Master 29/53/77/94. **Not tested in Godot yet.**

## Session 27 — 2026-12-01 (holes inside the wall, sharper pictures)

**Done** (D83). **Not tested in Godot yet.**

## Session 26 — 2026-12-01 (items art, hole floor rule)

**Done** (D81, D82). **Not tested in Godot yet.** Next: ground and background pictures (2.5D, to match the walls).

## Session 25 — 2026-12-01 (walls and holes art)

**Done** (D80): owner's walls (stone, wood, lava, glass, falling rock) 2.5D; holes as galaxy swirl / ring / tunnel, turning orange-red when closing. **Not tested in Godot yet.**

## Session 24 — 2026-12-01 (livelier character, owner's poses, test keys)

**Done** (D79). **Not tested in Godot yet.**

## Session 23 — 2026-12-01 (the character art)

**Done** (D78): the owner's pictures cut out, scaled, and drawn in the game for running, jumping, blowing holes, every death, passing the best, and the shield. **Not tested in Godot yet.**

**Next:** world art (walls, ground, background, sea, coins, power-ups), pictures for Gapster / Gaplord.

## Session 22 — 2026-12-01 (power-up placement, section order, fair Hard area)

**Done** (D75–D77): power-ups every 200 / 350 / 400 m in sections and patterns, random type, mercy shield after 5–7 deaths in a section, Hard area 500 m; sections in difficulty runs; intros once ever; Hard from 3,500 m with the hardest sections moved there and made fair. All 88 sections pass the perfect bot at 8 / 11 / 14 m/s with the real hole sizes.

**Human-like test now:** beginner 38%, average 64%, good 88%, pro 97% average pass per section.

**Not tested in Godot yet.** See `docs/TODO.md`.

## Session 21 — 2026-12-01 (shield)

**Owner:** keep the hard sections (players retry to win); shield as a bubble, one life against anything, then a speed drop that eases back over 35 s; how are power-ups placed?

**Done** (D74): shield bubble, saves from anything once (falls bounce you out), speed 75% easing back over 35 s.

**Not tested in Godot yet.**

## Session 20 — 2026-12-01 (speed to 14, hidden coins, fewer copies, harder sea)

**Owner:** remove sections more than 70% alike; sea harder (wider gaps, walls, hurdles, springs, jump / throw mixes); coins inside walls hidden; easy combos harder (keep ~10 easy); speed 10 by 30 s, 11 by 45 s, then up to 14; white jump lines and jump triangles only in dev mode.

**Done** (D71–D73): all of the above. 88 sections, all pass at 8 / 11 / 14 m/s.

**Human-like test (40 runs per speed, 8–14 m/s, `tools/human_test.py`):** average pass per section: beginner 39%, average 65%, good 86%, pro 94%. Hand-made 61 / 82 / 95 / 100, combos 30 / 58 / 80 / 91, sea 15 / 48 / 81 / 90. Nine sections even pros often fail (s67, s70, s72, s73, s75, s115, s134, s142, s147): to fix.

**Not tested in Godot yet.**

## Session 19 — 2026-11-30 (distance plan, the sea, combo sections)

**Owner:** how are chunks brought in by distance (glass, gap, lower gap, spring, wood, drop...) with many combinations, easy / medium / hard; crystals never came (7 Perfect too many; tested in the test bench); a sea zone at 5,000–7,000 m with platforms at sea level, crumbles, floating bricks, walls and hurdles on them, then back to land; legal question about challenge messages.

**Done** (D69–D70)
- Stages to 7,000 m+: Mixer 2,800, Hard 3,800, Sea 5,000, Master 7,000. Spring now from 600 m, wood from 900 m (owner's order).
- Sections carry difficulty (easy / medium / hard), intro and zone. A new stage plays its intro sections first, once; then its easy / medium / hard mix; more sections later in the run.
- The sea: water sections end to end over one growing water pit, splash death, water drawn with waves and land cliffs; two exit sections climb back to land at 7,000 m. Key 0 starts a test run at the sea.
- Gaps that touch count as one (game and checkers). Checker continues the sea after a water section (like the game).
- Crystals every 5 Perfect in a row; the test bench shows "+1 CRYSTAL (test: not saved)".
- `tools/combos.py`: land combo sections (s50–s72, stages 2–8, medium / hard), 12 sea sections (s80–s91), 2 sea exits (s95, s96). Faster take-off fit (coarse then fine).
- Owner: too many combos had the under-ground move, they looked alike. Now every move is picked less the more it was used, a long move at most once per combo, three under-ground variants (hurdle, crumbling floor, spring out), two new moves (hurdle + air wall, double glass). Under-ground now in 3 of 23 land combos.
- All 69 sections pass the bot at 8 / 10 / 13 m/s with every coin. Full build: about 20 minutes.
- What looked like "under-ground in every chunk" in the editor was one chunk (s22) showing over another (s60): the files are clean.
- Owner: keep everything ("we can use all"). The first combo build is back exactly as it was (s50–s78 land, s80–s91 sea, s95–s96 exits, kept as files, not rebuilt), and the balanced build is renumbered: s100–s122 land, s130–s141 sea, s145–s146 exits. 112 sections in total.

**Not tested in Godot yet.**

## Session 18 — 2026-11-30 (new pieces, creative sections, power-ups, crystals)

**Owner:** wanted NEW creative sections with new objects (not medium / hard copies; s30–s38 may stay); their own chunks have no take-offs on purpose (the player times it); chunks must join with flat ground; coins inside a wall must not move with speed; you could throw 2–3 holes ahead: stop it; power-ups: double score, shield until hit, magnet, auto hole 7 s from 1,000 m in the first game and 500 m after; timer bars; evolution by items (7 Perfect in a row = 1; new best over 1,000 m = 1, or 2 if +300 m; 30 for Gapster, 70 for Gaplord); new obstacles and walls.

**Done** (D65–D68)
- One hole at a time: only the nearest wall you have not passed can be holed.
- Coins (and power-ups) inside a wall keep their exact place in it at any speed (walls never stretch).
- 0.6 s of flat ground before every section (sections may start with a gap or a take-off before 0).
- Power-ups: double = score x2 (and coins x2); auto hole 7 s, appears from 1,000 m in the first game, 500 m after; each active power shows its name and a depleting bar (blinks near the end).
- Crystals: shards from 7 Perfect in a row and from new bests past 1,000 m; HUD bar to the next form; "+N crystals" on the death screen; saved.
- New pieces: spring pad, crumbling brick, drop wall, wood wall, red wall (game, editor pieces, generated patterns, bot checker, skill sim). Brought in by distance: spring 350 m, wood 600 m, drop 1,300 m, red 2,000 m.
- Tuned with the skill sim: wood hole 7.8 m, red 7.0 m (first tries 6.8 / 5.8 let only ~10% of average players through).
- 9 new sections s40–s48 built around the new pieces. All 32 sections pass at 8 / 10 / 13 m/s with every coin.

**Skill sim (typical run, before the wood / red tuning):** beginner 606 m, average 739 m, good 1,443 m, pro 3,319 m.

**Not tested in Godot yet.**

## Session 17 — 2026-11-30 (wide walls, speed curve, owner chunks, the character)

**Owner:** sent 5 chunks (s12–s16); walls they made 3–4 m wide did not behave like a tunnel; the hole should stay open longer on wider walls and less with speed; training: only the failed piece comes back, ~7 s before it; speed ~9 at 45 s, 10 at 60 s, 11 at 80 s; introduce other walls slowly; use their character and its evolutions (no extra powers from the art).

**Done** (D61–D64)
- Speed by distance points (`SPEED_KNOTS`): 9 m/s ≈ 45 s, 10 ≈ 60 s, 11 ≈ 80 s, 12 ≈ 150 s, 13 cap.
- Wide walls: `width_m` on a wall is real now (0.5 normal). The hole stays open longer by the run through the extra width + 1 m; inside when it closes = "STUCK INSIDE THE WALL". Generated: 3 m walls from Rhythm, 4.5 m from Bridges.
- Training: a fail goes back 7 s before the failed piece; pieces already cleared are removed.
- The owner's chunks checked: s12 passes; s13 / s15 / s16 miss a take-off before a gap or a raised hurdle; s14 has a take-off and a brick inside its 4 m wall.
- 9 new sections in their style (s30–s38: medium + hard of s13–s16, hard s12). Take-offs placed by a new auto-fit (middle of the bot's passing range). All 23 sections pass at 8 / 10 / 13 m/s with every coin.
- The character drawn in code: Gappi → Gapster (best 800 m) → Gaplord (best 2,000 m); galaxy belly glows with the combo and flares on each throw; "EVOLVED" banner. Preview: `docs/character_preview.png`.

**Skill sim (typical run):** beginner 608 m, average 903 m, good 1,824 m, pro > 4,000 m.

**Not tested in Godot yet.**

## Session 16 — 2026-11-30 (late grace, air assist, under the ground)

**Owner:** at high speed / close calls the throw is sometimes a hair too late; make passing an air hole a little easier (gravity 10–15% lighter near the wall) but timing mistakes stay the player's; gaps should end with a cliff edge, not a black screen; bricks below the ground inside gaps with obstacles; make medium / hard chunks like mine.

**Done** (D57–D60)
- Late-throw grace: up to 40 ms too late still opens just in time (no points, combo reset; dev label "JUST IN TIME").
- Air assist: gravity 12% lighter while in the air near a wall you have holed (3 m before it until through).
- Under the ground: two brick layers inside gaps (top -1.25 m, -2.5 m); fall line -3 m; cliff edge: hitting the far side of a gap below the ground = "HIT THE EDGE" (feet within 0.25 m pop up onto it).
- Gaps drawn as dark earth with cliff faces on both sides.
- Editor: gap shows its depth, guides for both under layers and the fall line, under-ground bricks are always green, take-off arcs from under the ground.
- New starters `s21_underground` (stage 2) and `s22_deep_down` (stage 4). All 14 sections pass at 8 / 10 / 13 m/s with every coin.
- Autopilot no longer jumps over a gap that has bricks inside it.
- Fixed in the section checker: it stopped before the end of long gaps / bricks.

**Skill sim (typical run):** beginner 579 m, average 797 m, good 1,594 m, pro > 4,000 m (before: 556 / 911 / 1,403 / 2,122). The grace mostly helps players who are already near perfect.

**Waiting on the owner:** their own chunk files (`game/sections/s12_*.tscn`, `s13_*.tscn`) to make medium / hard versions.

**Not tested in Godot yet.**

## Session 15 — 2026-11-30 (hand-made sections)

**Owner:** the coin lab was a frozen picture; the game feels artificial, like a demo; wants to move coins and see the runner play it; wants real game-making workflow.

**Done** (D54)
- Piece scenes + `piece.gd` (draggable, draws itself in the editor, take-off markers draw the jump path live).
- `section.gd` (grid, height guides, "Snap coins to jump paths" button, stage / weight / design speed).
- Game loads `res://sections/*.tscn`, stretches them by speed, mixes them 60/40 with patterns.
- `scenes/play_section.tscn` test bench.
- 11 starter sections (`tools/make_sections.py`), bot-checked at 8 / 10 / 13 m/s.

**Laptop access:** owner tried to share the RSE folder; this session still sees no shared folders (Claude desktop app → Settings → Claude Code → Remote Control; the page may not offer folders in every version). Fallback: a script the owner runs in RSE that exports chunk object positions to a small file.

**Not tested in Godot yet.**

## Session 14 — 2026-11-30 (Build 2)

**Owner feedback / asks:** better already; start speed 7.9–8 and smoother climb; all constants in one file; never mention reference names; coins: work in a test file first; glass needs a hole and must not auto-break; player-facing labels only in dev mode; power-ups (magnet, shield, auto-hole, double); late-jump grace 10–20% less; build Build 2.

**Done** (D46–D53)
- Speed 8.0 → 13 (smoother), runner further left for more look-ahead, late-jump grace 0.085 s.
- `tuning.gd` rewritten as the single constants file; `placement.gd` shared by game and coin lab.
- Coin lab scene (`scenes/coin_lab.tscn`, F6).
- Glass needs a hole; hole never closes. Dev mode (F3) holds all the extra labels.
- Power-ups: magnet, shield, auto-hole, double coins.
- Bricks (one-way), steps (solid, tap), 7 new patterns; bot knows them all.
- Reference names removed from code, tools and docs; research files zipped for the owner and removed from the repo.

**Errors / fixes during the build**
- Found by the bot: first step tuning (take-off 0.15 s before) put the planned jump off-centre → beginners 79%. Centre is 0.20 s → 92%.
- Found by reading the physics: fixed-length steps and stair rows were too short at high speed (you'd need to jump again before landing). Their length now grows with speed.
- Review fix: `var bx := o["x"] + 0.5` would not parse in Godot (type can't be inferred from a dictionary value) → typed.

**Not tested in Godot yet.** Owner: pull, F5 (game), F6 on `scenes/coin_lab.tscn` (coin lab).

## Session 13 — 2026-11-30 (Build 1)

**Owner decisions:** floor protection yes, but tightening stage by stage; no double jump; go with Build 1.

**Done** (D43–D45)
- New jump (tap 0.86 m / 400 ms, hold 1.56 m / 617 ms, release = heavier gravity, no float).
- Hole rule B (outline at click, height locks after the 0.12 s ripple) + room by grade + floor protection per stage.
- Placement: random extra up to 50%, max 2 same pieces in a row, groups unlocked by speed.
- Bot (`tools/sim.py`) mirrors all of it; every piece passable at 7.5–13 m/s; air placement and rooms tuned from the skill report.

**Analysed:** first try (air wall at the top, room 0.8) gave BEGINNER 23% / AVERAGE 63% on new air holes — too harsh. Sweep of placement (−0.10…+0.10 s from the top) × room (0.8 / 1.0) picked +0.05 s and 1.0 m.

**Not tested in Godot yet** (cloud has no Godot). Owner tests: `git pull`, F5, keys 4 / 5 for air holes and bridges, M for the batch test.

## Session 12 — 2026-11-29

**Owner:** find real placement / jump / timing data; coin placement is the worst part now.

**Done:** studied public game code and level data (sources kept out of the repo by owner's rule). Findings used: short coin groups on the jump path or on top of floating blocks, two floating layers, mostly short gaps, spacing = minimum + up to 50% random, max 2 of the same piece in a row, groups unlocked by speed, power-ups every ~120–200 m, first 3 s empty.

## Session 11 — 2026-11-29

**Owner:** design jumps by result (tap = quick small "n", hold = same n + ~0.2 s), show tables.

**Done:** `tools/jump_design.py` → `docs/analysis/jump_design.md`.

## Session 10 — 2026-11-29

**Owner:** our jump "is not like an arch / flat / not long distance".

**Done:** created a personal cloud environment "SnapGap" (Default unchanged) to reach reference pages. Compared our jump phase by phase: our "float at the top" lasted ~60% longer than it should and our fall was too soft; letting go cut the rise instead of rounding it. Fixed in D43.

## Session 9 — 2026-11-29

**Owner screenshots:** (1) HEAD HIT, hole 0.28–2.74 m, body 1.92–2.78 m, Perfect throw: tapped at 1.08 m while still rising. (2) STUCK on a normal ground wall in Warm-up: a small hop (1.13 m) at the throw turned a floor hole into a floating hole; landing hit its bottom.

**Proposed and rejected:** hole covering the predicted body path (reverted, never pushed). Owner: the hole appears when clicked; decide *when the black opens* from physics.

**Analysed** (`tools/air_matrix.py`, `docs/analysis/air_hole_physics.md`)
- Held jump: top 2.20 m at 617 ms; "top" phase (|vy| < 1 m/s) 450–692 ms after take-off; landing 1,025 ms.
- Rule A (current, height at click): passes only if you reach the wall near the top AND throw Perfect: at 9 m/s Perfect 40/83, Good 12/73, Early 0/18. Two precise timings at once → feels impossible.
- Rule B (height when the 0.12 s ripple finishes): Perfect 56/83, Good 23/73, Early 2/18.
- Rule C (height taken 0.12 s before contact): Perfect 50/83, Good 36/73, Early 4/18. Grade changes the size, the jump decides the height.
- Falling into a wall late in the jump (contact > 0.8 s) fails with every rule: falling too fast for the room.

**Waiting for owner:** which rule (A / B / C or other), and what a throw during a small hop near a ground wall should do.

**Jump chain check (owner asked: time, speed AND distance; compare with references)** — `tools/jump_table.py`, `docs/analysis/jump_chain.md`
- Two jump models compared: fixed TIME (jump covers more metres at speed) and fixed DISTANCE (same shape in metres).
- Ours (time model): tap 0.70 m / 358 ms, hold 2.20 m / 1,033 ms → hold is 3.1x the tap (reference 2.0x). Earlier docs said the tap was ~0.8–1.0 m; the tick simulation shows 0.70 m. Corrected here.
- Time model: the held jump grows from 7.7 m (7.5 m/s) to 13.4 m (13 m/s), so the best take-off spot before an air wall moves from 4.0 m to 7.1 m. The player cannot learn one spot.
- Distance model: jump is always 7.7 m long; best take-off spot stays 4.0–4.5 m before the wall at every speed; the jump gets quicker in time as speed rises (that is the difficulty chain).

## Session 8 — 2026-11-29

**Owner test feedback:** still failing every air hole; glass break shows a tiny hitch; long coin chains look bad; perfection should be the skill, not big holes; asked for skill-tier "agents"; asked for combos / ego boost / addiction.

**Done**
- D38 no freeze frames, short coin groups; D39 air-hole size by throw grade; D40 skill tiers (bot + in-game autopilot + batch test); D41 FEVER, BEST flag, "so close" death screen, death reason line.

**Analysed (bot, `python3 tools/sim.py --skills`)**
- Typical run length: BEGINNER ~690 m, AVERAGE ~1,020 m, GOOD ~1,610 m, PRO ~2,520 m, ACE > 4,000 m.
- First model had every tier aiming for Perfect → beginners died at 79 m. Real beginners throw early/safe; adding an `aim` per tier fixed the model.

**Open: why the owner fails every air hole while the bot passes**
- Bot = exact copy of the rules, so either the game differs from the bot (bug) or input/timing differs. The in-game autopilot (B) and the death-reason line will show which. Owner to run: B on stage 4, then M.

## Session 7 — 2026-11-29

**Owner test feedback:** coins in wrong places (even a held jump misses them), not one air hole passed, asked where speed comes from, "failing math and physics".

**Root causes found**
- Coins on a hand-drawn curve, not the real jump (D35).
- Air wall at a fixed distance behind the hurdle: a natural jump reaches the wall while still rising, before "the top" (D35).
- With a mouse, hold-jump + throw at the same time was impossible (D37).
- No test ever proved a piece was passable.

**Done**
- D35 exact held-jump path used for all coins and air pieces; D36 playtest bot `tools/sim.py`; D37 right-click throw; air coach now cues "JUMP + HOLD" at the take-off spot and "THROW!" when the wall is in the Perfect window.
- Bot results: every piece passable at every speed; ideal held jump collects every coin.

**Speed source (answer to owner)**
- Start 7.5 m/s = the 2D sample: 330 px/s with a 44 px-tall runner = 7.5 runner-heights per second. Our 1 m = runner height.
- The sample's HUD counted "metres" as 10 px (0.23 runner heights), so the sample's counter ran ~4.4× faster than ours for the same on-screen speed.

**Errors and how they were handled**
- Bot first reported only 7/11 coins on gaps: the bot stopped 3 m after the gap, before the last coins. Bot bug, fixed; game was correct.
- chain_check crashed (main() ran before jump_y was defined): moved the entry point to the end of the file.

## Session 6 — 2026-11-29

**Owner test feedback:** walls every 20–30 m with the same rhythm, once 7 walls in a row; no air hole could be passed; jump should rise, hang flat, then fall; asked for a top-designer, creative pass.

**Done**
- D30 apex hang, D31 passable air holes (room per stage, coach, coin line, BULLSEYE), D32 pattern-based track with variety rules, D33 bridge piece, D34 feel pass (coins, sound, particles, squash/stretch, shake, speed lines, pop-ups).
- Stages renamed to say what to do: Warm-up → Leaps → Rhythm → "Air holes: hold jump, throw at the top" → "Bridges" → Faster → Expert.
- `tools/chain_check.py`: apex hang + tap-height air-hole model (`air_hole_report`).

**Analysed**
- Air-hole tap window (Perfect-timed throw): 362 ms easy → 224 ms hard at 7.5 m/s; wider at higher speed.
- Bridge needs take-off ~0.5 s before the wall; the coin line starts early to show it.

**Not tested** — no Godot in the cloud (D05). Owner tests.

**Next**
- Owner feedback on patterns, air holes and feel. Then wood / red brick with their own numbers, floating coin bricks, up/down paths.

## Session 5 — 2026-11-29

**Owner test feedback (first run on Godot 4.7.2):** tutorial rewind went past cleared pieces and they looked invisible; jump too short; ~400 m of walls only; speed felt like slow motion; any speed change must be gradual.

**Fixed**
- Godot 4.7 parse error (find_target typing).
- D25 tutorial segments + rewind, D26 no sudden changes, D27 faster start / longer jump / wider look-ahead, D28 physics-based placement, D29 early variety.
- Debug line now shows how long a brick hole stays open (answer: 11 m of running → 1.47 s at 7.5 m/s, 1.13 s at 9.7 m/s; from 900 m 9.6 m → ~1.0 s at 9.2 m/s, 0.74 s at 13 m/s).
- `tools/chain_check.py` synced to the new speed and jump.

**Analysed**
- New jump-hole windows (high jump on brick): 388 ms at 7.5 m/s, 514 ms at 10, 670 ms at 13.
- Wood / red brick fail the safety rule above ~1,300 m with the GDD open metres. They are not in the game yet; they need their own numbers before they're added.

**Mistake owned**
- The tutorial layout ignored the rewind distance, and the early stages were planned in metres without checking how many seconds they last. From now on every distance is checked in seconds at the speed it is played at.

**Next**
- Owner re-tests (`git pull`). Then floating coin bricks, up/down, wood and red brick with their own tuned numbers.

## Session 4 — 2026-11-29

**Owner answers recorded:** D18 jump hole at tap height with shrinking extra room, D19 tutorial replays only the failed piece, D20 falling off a path end = death.

**Done**
- First playable Godot prototype in `game/` (see `game/README.md` for controls and the test list): smooth speed, breathers, magic hole with real crush, jump holes, grades + combo, freeze frame, near-miss slow-mo, brick / glass / hurdles / gaps, 6 stages, first-run tutorial with rewind, Mode A (split + dead zone) and Mode B (movable / resizable buttons), pause menu, saving, debug line, stage-jump keys 1–6.
- `tools/chain_check.py` speed scale synced to the game (3,500 m).

**Not tested yet**
- The project has not been run: Godot runs only on the owner's laptop (D05). The code was reviewed by hand for Godot 4.3 syntax. First run may show small errors; send them and they get fixed.

**Errors and how they were handled**
- First run on Godot 4.7.2: parser error at `main.gd:639` "Cannot use subscript operator on a base of type null" (6 errors). Cause: `find_target()` had no return type and returned `null`, so 4.7 typed every use as null. Fix: it now returns a `Dictionary` (`{}` when no wall is in range) and callers check `is_empty()`.
- Tried to download Godot into the cloud session to self-test; blocked, and the owner already has Godot. Dropped the download; owner tests instead.

**Not done yet**
- Wood, red brick, steel walls; floating coin bricks; up/down paths; path-end sections; coins/score economy; art; sound.
- Checker is not yet stage-aware (the game's per-stage open metres are not checked automatically).

**Next**
- Owner runs `game/` and reports feel + any errors.
- Fix, then tune numbers from the debug line.
- Then: floating coin bricks, up/down, wood and red brick stages.

## Session 3 — 2026-11-29

**Owner answers recorded:** D13 tutorial with rewind, D14 jump holes, D15 breathers as speed dips, D16 death per material, D17 path-end sections. Hard parts can start from ~2k.

**Done**
- `docs/TUTORIAL.md` (new): first-run flow, rewind rules.
- `docs/PACING.md` rewritten as v1: phases A–D, risk layer (coin bricks, up/down, jump holes), engagement notes.
- `tools/chain_check.py`: jump-hole math (when the runner fits through an air hole).

**Analysed**
- Jump holes get easier with speed (crossing is shorter). Brick jump holes fair from 6 m/s (272 ms window on a high jump). Wood jump hole on a hop at 6 m/s is only 10 ms, so it's unfair. Wood jump holes are only allowed in phase C.
- Hole time in metres makes speed dips automatically safe: every window widens during a dip.

**Open doubts**
1. Jump-hole height: predicted height at the wall (recommended) or height at the moment of tapping?
2. Tutorial fail: keep walls already passed (recommended) or restart all 3?
3. Path-end sections: is falling off a death, or do you land on a lower path?

**Next**
- Make the checker stage-aware for phases A–D and tune numbers to the tiers.
- Godot week 1: runner, jump (D07), ground + jump holes, crush/stuck, both control modes, tutorial loop.

## Session 2 — 2026-11-29

**Owner answers recorded:** D07 jump hold/release, D08 movable buttons + middle dead zone, D09 real shrink crush, D10 slow 10k pacing, D11 scoring windows (left to us), D12 upgrades secondary.

**Done**
- `tools/chain_check.py`: the shrink now crushes for real (contact 96 ms into the shrink); prints each wall's survive window and skill tier.
- `docs/PACING.md`: draft stage plan to ~10,000 m.

**Analysed**
- With the real crush, the GDD numbers need expert timing (271 ms window) on wood and red brick by 800 m. This confirms the pacing was far too fast.

**Errors and how they were handled**
- My earlier suggestion (shrink = visual only) went against the core of the game. Owner rejected it; D09 replaces it.

**Next**
- Owner confirms the stage order and the open doubts.
- Make the checker stage-aware (open metres per stage, stretched speed curve) and tune until every stage hits its tier.
- Then Godot week 1.

## Session 1 — 2026-11-29

**Done**
- Repo set up: GDD, research notes and the 2D sample copied in (see `docs/FILE_INDEX.md`).
- Built `tools/chain_check.py`: computes every speed-linked number and checks the safety rules.
- Reviewed the sample against the GDD (`docs/analysis/sample_review.md`).
- Logged decisions D01–D06 (`docs/DECISIONS.md`), including the two touch-control modes.

**Analysed**
- Timing chain: 0.40 s safety rule holds, but only by 5 ms at top speed for wood and red brick.
- The 0.25 s snap shrink must be visual only, or Perfect throws become deadly from ~1,600 m.
- Wood and red brick punish the exact same throw time (identical latest-safe values).
- Speed curve: 400 m at 58 s, 800 m at 106 s, 1,600 m at 189 s (fits the GDD's target death times).
- Research file: useful shapes — milestone difficulty table, weighted chunk schedule with minimum repeat distance, faster re-acceleration after revive. Study only.

**Fixing / in progress**
- Nothing in code yet.

**Not done yet**
- Godot project (needs the laptop for running; code can be written here).
- Chunks, zones, art, sound, social, ads.

**Errors and how they were handled**
- Godot is not installed in the cloud session → do math and code here, run on the laptop (D05).

**Open questions for the owner**
1. Timing windows: keep steps at 400/1200/2400 m, or make them smooth with speed?
2. Wood vs red brick: same punish time on purpose?
3. Mode B buttons: fixed or movable/resizable? Dead zone in the middle for Mode A?
4. More runner analyses (speed, spacing) are welcome; add them to `docs/research/`.

**Next**
1. Answer the open questions above.
2. Week 1 of the build order: Godot project skeleton, runner + jump physics from the chain config, magic hole (target, open, snap, crush), brick and glass, both control modes.
3. Put the chain constants into one Godot config resource, mirrored by `tools/chain_check.py`.
