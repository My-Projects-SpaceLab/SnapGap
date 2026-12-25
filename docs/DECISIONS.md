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

## D25 — Tutorial pieces each own a segment; rewind only to that segment (2026-11-29, owner feedback; replaces the 8 s rewind in D13)
- **Problem:** pieces were placed with fixed gaps while the rewind was a fixed 8 s, so failing hurdle 1 rewound past wall 3, and cleared pieces were drawn faded ("invisible").
- **Decision:** each tutorial piece has [3 s run-up] → [piece] → [landing / recharge room]. A fail rewinds to the start of that piece's run-up, never past a cleared piece. Nothing is faded. After "YOU'RE READY!" the run carries on from where you are (no reset, no jump in speed).

## D26 — No sudden change, ever (2026-11-29, owner)
- **Decision:** speed only moves toward its target at max +3 m/s² / −2 m/s². Every run starts from standing and speeds up. Breather dips are eased. Near-miss slow-mo eases in and out instead of cutting.
- **Kept:** freeze frames (50–80 ms on a throw) as hit feel. Easy to remove if they feel sudden.

## D27 — Faster start, longer jump (2026-11-29, owner)
- **Speed:** start 7.5 m/s (= owner's 2D sample: 330 px/s with a 44 px runner), cap 13 m/s (was 6 → 12; tutorial at 70% felt like slow motion). Tutorial now runs at full start speed.
- **Jump:** rise gravity 18 → 16.5, fall gravity 42 → 34. High jump 2.0 → 2.19 m, air time 0.78 → 0.87 s; length at 7.5 m/s = 6.6 m (was 4.7 m at 6 m/s).
- **View:** runner at 28% of the screen and 12.5 m visible height, so the 16 m ahead are 1.23 s at the 13 m/s cap (fair-warning rule ≥ 1.2 s).

## D28 — Placement comes from physics (2026-11-29, owner)
- **Decision:** free space after each piece = max(stage spacing, what physics needs):
  - after a wall: recharge distance + 0.5 s reaction × speed
  - after a hurdle / gap / hurdle-wall: 60% of a full jump (landing) + 0.5 s reaction × speed
  - gap width ≤ 60% of a full jump at that speed
  - hurdle-wall: wall at 0.18 × speed behind the hurdle, so contact lands in the jump-hole window (chain_check)

## D29 — Early variety: stages by seconds, not long distances (2026-11-29, owner)
- **Problem:** 400 m of walls only (≈ 1 min) was boring.
- **Decision:** walls + hurdles from 0 m (both were taught in the tutorial), glass + gaps at 150 m (~20 s), tighter at 350, jump holes at 600, shrinking room at 900 / 1,300, expert at 2,000. Each step lasts ~20–40 s. Breathers every 450 m.

## D30 — Apex hang (2026-11-29, owner)
- **Decision:** while holding jump, near the top (|vertical speed| < 1.0 m/s) gravity drops to 35%. You rise, float almost flat, then come down.
- **Numbers (chain_check):** height 2.24 m, air 1.04 s, within 10 cm of the top for ~306 ms. Jump length 7.8 m at 7.5 m/s.
- **Why:** owner: "jump gets elevation, a few ms flat in the air, then down". The flat moment is also what makes air holes fair.

## D31 — Air holes made passable; shrinking room moved to v2 (2026-11-29, owner)
- **Problem:** owner could not pass a single air hole. The hole sat at the tap height while the runner kept rising/falling, and nothing showed where to be.
- **Decision:** extra room above head and below feet is set per stage: 0.80 m (introduced, 600 m) → 0.65 (900) → 0.55 (1,300) → 0.45 (2,000). The room no longer shrinks over time in v1; that trick is v2.
- **Tap window for a Perfect-timed air hole (chain_check):** 362 ms (0.80 m room, 7.5 m/s) down to 224 ms (0.45 m) — easy → medium → hard.
- **Helpers:** coins line at the height to be at; an on-screen coach ("HOLD JUMP" → "THROW NOW!" at the top) until 3 air holes are passed (saved); BULLSEYE +10 when you pass within 12 cm of the hole's centre.

## D32 — Track built from authored patterns, not single random pieces (2026-11-29, owner)
- **Problem:** pieces picked one by one gave the same 20–30 m rhythm and streaks like 7 walls in a row.
- **Decision:** 15 short patterns (wall, double, triple, glass run, hop, double hop, hop→hole, hole→hop, leap, leap→hole, hole→leap, slalom, air hole, bridge, air double). Each stage has pattern weights.
- **Variety rules:** never the same pattern twice in a row; never 3 wall-only patterns in a row; rest between patterns alternates short / long (tension → release).
- **Spacing inside a pattern:** physics minimum (D28) + a small authored extra, so doubles and triples feel like rhythm, not random gaps.

## D33 — New piece: the bridge (2026-11-29)
- **Decision:** a brick wall standing in the middle of a gap. You must jump the gap and hole the wall mid-air. From 900 m.

## D34 — Game feel pass (2026-11-29, owner: "make something creative")
- Coins on every piece, tracing the jump arc or the air-hole line (they teach where to be and reward risk). Saved total.
- Sound for every action, generated in code (jump, land, throw, good, perfect rising one step per combo, snap, coin, bonk, shatter, fizz, close-call whoosh, bullseye).
- Squash on landing, stretch on take-off, running legs, dust, purple ripple when a hole opens, glass shards, red burst + small screen shake on death, speed lines above 8 m/s, grade pop-ups at the wall instead of the middle of the screen.
- No camera zoom (GDD "never" list).

## D35 — One exact jump path drives coins and air pieces (2026-11-29, owner: "you are failing math and physics")
- **Problem (my mistake):** coins sat on a hand-drawn sine curve, not on the real jump, so even a held jump missed them. The air-hole wall was placed at a fixed 0.18 × speed behind the hurdle, so a natural jump was still rising fast at the wall and "throw at the top" came too late. Nothing was tested against the real physics.
- **Decision:** `Tuning.held_path()` integrates a held jump tick by tick (120 Hz, same code order as `runner_physics`). Every placement uses it:
  - hurdle coins: a held jump whose top is over the hurdle
  - gap coins: a held jump taken when your front reaches the edge
  - air hole (hurdle + wall) and bridge: x = take-off spot; hurdle reached 0.15 s after take-off; wall touched 0.10 s after the top of the jump, while you float flat
- **Numbers (120 Hz):** held jump peak 2.20 m at 617 ms, air 1,033 ms.

## D36 — Playtest bot proves every piece before it ships (2026-11-29)
- **Decision:** `tools/sim.py` reads `tuning.gd`, replays the game's exact tick rules for each piece, tries every take-off and throw tick, and reports the windows in ms plus coins collected by the ideal jump. A piece that reports IMPOSSIBLE must be fixed.
- **Result now:** all pieces pass at 7.5–13 m/s. Air hole: take-off window 683 → 367 ms, throw window 458 → 383 ms. Bridge: take-off 317 ms, throw 458 → 383 ms. Ideal held jump collects 100% of coins on every piece.

## D37 — Mouse: right click throws (2026-11-29)
- **Why:** with a mouse you cannot hold the left button (jump) and click the right half (throw) at once, so air holes were impossible on PC with a mouse. Keyboard (Space hold + D) and two-finger touch already worked.

## D38 — No freeze frames; short coin groups (2026-11-29, owner)
- **Freeze frames removed** (FREEZE_* = 0): the owner saw a hitch when glass broke. Nothing stops the game for a frame any more.
- **Coins:** small groups on the exact jump path: 3 at the top of a hurdle jump, 5 over a gap, 5 through an air hole (they show the height to be at), 3 on the ground after a wall. No more long chains over every jump.

## D39 — Air-hole size depends on throw timing (2026-11-29, owner: "perfection, not big holes")
- **Decision:** extra room = stage room × grade factor (Perfect 1.0, Good 0.7, Early/late 0.45). Perfection is the skill.

## D40 — Skill-tier players: in the bot and in the game (2026-11-29, owner)
- **Tiers** (`tuning.gd` SKILLS): BEGINNER (±70 ms, 40 ms late, aims 0.40 s before a wall), AVERAGE (±50, 25, 0.32), GOOD (±35, 15, 0.26), PRO (±22, 8, 0.21), ACE (±12, 3, 0.19), MACHINE (0).
- **Bot** (`python3 tools/sim.py --skills`): pass rate per piece per stage + typical run length.
- **In game:** B = autopilot on/off, N = change skill, M = batch test (every skill plays 8 runs at 4× speed, capped at 3,000 m; table on the start screen and in Godot's Output). The autopilot uses the same input path as a player, so if it passes air holes and you don't, the problem is timing/controls, not the game.
- **Result (bot):** typical run length BEGINNER ~690 m, AVERAGE ~1,020 m, GOOD ~1,610 m, PRO ~2,520 m, ACE > 4,000 m. Matches GDD part 6 targets (new player 400 m, after a day 800 m+, skilled 1,600 m+). Air holes are the skill gate: BEGINNER passes 61%, GOOD 96%.

## D41 — Reasons to play again (2026-11-29, owner: "dopamine, ego boost, risk")
- **FEVER:** 5 Perfects in a row → 6 s of ×2 points and ×2 coins, +6% speed (eased), golden runner. Risk and reward at once.
- **BEST flag:** a flag stands on the track at your best distance; passing it shows NEW BEST!
- **Death screen:** "% of your best distance", "SO CLOSE!" from 85%, and why you died (hole band vs your body, throw grade).
- Not added: ghost runner (GDD "never" list).

## D43 — Jump designed by result (2026-11-30, owner: tap and hold, no double jump)
- **Decision:** take-off 9.0 m/s; light gravity (25.3) while held and rising; letting go switches to heavier gravity (45) for the rest of the rise (rounded, not a dead stop); fall gravity 45; no float at the top.
- **Result:** tap 0.86 m / 400 ms, quick tap (0.08 s) 1.13 m, half hold (0.2 s) 1.43 m, full hold 1.56 m / 617 ms. Length at 7.5 m/s: 3.0 m (tap) to 4.6 m (hold).
- **Replaces:** D27 / D30 (apex float, hard cut to 2 m/s). **Double jump dropped** (owner: tap + hold is enough).

## D44 — Hole rule B + floor protection that tightens by stage (2026-11-30, owner)
- **Rule B:** the hole appears at the click (outline at the height it would take); the black locks the runner's height when the 0.12 s ripple finishes. Room = stage room × grade (Perfect 1.0, Good 0.7, Early 0.45).
- **Floor protection:** if the feet are at or below the stage's `floor_snap` when the hole locks, the hole reaches down to the floor. `floor_snap`: 1.2 m (Warm-up, Leaps) → 1.0 (Rhythm, Air holes) → 0.8 (Bridges) → 0.7 (Faster) → 0.5 (Expert). Owner: early hops forgiven, perfection asked for step by step.
- **Air walls:** touched 0.05 s after the top of a held jump. Air room by stage: 1.0 m (introduced) → 0.8 → 0.65 → 0.5.
- **Tuned with the bot:** at introduction BEGINNER passes 45%, AVERAGE 81%, GOOD 95% of air holes. Typical run: BEGINNER 651 m, AVERAGE 914 m, GOOD 1,287 m, PRO 1,644 m.

## D45 — Placement rules C6–C8 built (2026-11-30)
- C6: between patterns, space = physics need × (1 + random 0–0.5) + the stage's alternating rest.
- C7: never 3 of the same piece in a row across patterns.
- C8: groups unlock with speed: double / double hop from 8.0 m/s, slalom 8.5, triple / air double 9.0.
- Not built yet: C4 floating brick layers, C9 power-ups (no power-ups in the game yet).

## D46 — Speed 8.0 → 13 m/s, smoother climb (2026-11-30, owner)
- **Decision:** start 8.0 m/s, `speed = 8 + 5 × (1 − e^(−m / 2200))`: 300 m 8.6, 600 m 9.2, 1,000 m 9.8, 2,000 m 11.0, cap 13.
- **View:** runner at 22% of the screen (was 28%), so 17 m ahead = 1.3 s at the cap.

## D47 — All constants in tuning.gd; placement in placement.gd (2026-11-30, owner)
- Every gameplay number lives in `game/scripts/tuning.gd` (speed, view, jump, hole, pieces, coins, power-ups, feel, tutorial, test tools). Piece / coin placement is `game/scripts/placement.gd`, shared by the game and the coin lab.

## D48 — No reference names anywhere in the project (2026-11-30, owner)
- **Decision:** never name other games or where a number came from, in code, tools or docs. Research files that named them were removed from the repo and given to the owner as a zip. Owner's design doc (`docs/design/v1.0_Base.md`) left as written until the owner decides.
- **Note:** older commits in git history still contain those files.

## D49 — Late-jump grace 0.10 → 0.085 s (2026-11-30, owner: 10–20% less)

## D50 — Glass needs a hole; the hole never closes (2026-11-30, owner)
- **Decision:** glass works like a wall: running into it without a hole = crash. A thrown hole cuts it cleanly (no blast) and never snaps shut, so glass is a breather.

## D51 — Normal mode vs dev mode (2026-11-30, owner)
- **Normal (default):** score, best, coins, PERFECT, NEW BEST, teaching cues, "SO CLOSE!", power-up icons.
- **Dev (F3):** stage names, death reasons and hole-vs-body numbers, EARLY / GOOD / TOO LATE, bullseye, streak bonus label, autopilot, debug line, test-key hints.

## D52 — Power-ups (2026-11-30, owner)
- Magnet 8 s (pulls coins within 4 m), shield (one crash; you pass through), auto-hole 6 s (holes open at the Perfect moment; jumping is still yours), double coins 10 s.
- One every 140–220 m (first after 250 m), always on the harder path: top of a held hurdle jump, on a brick row, on the high row.

## D53 — Build 2 pieces: bricks and steps (2026-11-30)
- Floating bricks are one-way (jump up through, land on top). Low row: bottom 0.95 m (you run under), top 1.25 m (a hold reaches it). High row top 2.5 m (from the low row).
- Steps are solid (side trips you), tap pieces: 0.5 m and 1.0 m; length grows with speed so there is room to land and tap again. Planned take-off 0.20 s before a step = centre of its timing window.
- Pieces: brick row, brick stairs, step, step up, brick gap (gap too wide to jump, bricks over it), step → hole, bricks → hole.
- **Bot:** all pass at 8–13 m/s. Windows: step / step up 267 ms, brick gap 300–358 ms. Typical run: BEGINNER 556 m, AVERAGE 911 m, GOOD 1,403 m, PRO 2,122 m.

## D54 — Hand-made sections, built in the Godot editor (2026-11-30, owner: "feels artificial")
- **Problem:** the whole track was generated from code and formulas, so it felt like a demo. Real games are built from short sections designed by hand in the editor, then stitched together.
- **Decision:** a section is a scene in `game/sections/` (20–40 m). You drag piece scenes from `game/scenes/pieces/` (wall, glass, hurdle, gap, brick, step, coin, power, takeoff) into it with the mouse. A take-off marker draws the real jump path live (hold white, tap grey); the Inspector button "Snap coins to jump paths" puts coins exactly on a path.
- **Speed:** sections are designed at 8 m/s; the game stretches positions by (speed / 8), so every jump, coin and gap keeps its timing at any speed. Heights never change.
- **Mix:** 60% of the track comes from sections (`SECTION_SHARE`), the rest from generated patterns; each section has `stage_from` and `weight`.
- **Test bench:** `scenes/play_section.tscn` plays one chosen section on a loop (+ / − speed, B autopilot, white jump paths).
- **Starter set:** 11 sections written by `tools/make_sections.py` from the real jump physics; a perfect-timing bot passes all of them at 8, 10 and 13 m/s and collects every coin.

## D55 — Forgiving landing + jump-spot hints (2026-11-30, owner: "it looks like I'm on the brick but I fall")
- **Problem:** the runner is drawn 0.60 m wide (and stretched on take-off) but its hitbox is 0.44 m, and landing needed an exact downward crossing of the top. What the player saw didn't match the rule.
- **Decision:** bricks and steps count 0.2 m wider on each side for landing (`LAND_GRACE_X`); feet up to 0.25 m below the top pop up onto it when near the jump's peak or falling (`LAND_SNAP_UP`, `LAND_SNAP_VY`). Same rule in the game, the editor's green / red brick outline, `tools/sim.py` and `tools/make_sections.py`.
- **Jump spots:** the player always chooses when to jump. Take-off markers guide the autopilot and coins; in stages 0–2 (and the test bench) they also show a small glowing arrow on the ground. Later stages rely on coins and shapes.
- **Editor:** take-off markers snap to the ground or the top of a brick / step; arcs start at the marker's real height; bricks show green (reachable) or red (nothing lands on it).
- **Result:** step window 267 → 317 ms, brick gap 358 → 417 ms; all 11 sections still pass at 8 / 10 / 13 m/s.

## D56 — Walls, glass and hurdles can stand on bricks and steps (2026-11-30, owner)
- **Editor:** drag a wall / glass / hurdle onto a brick or step and it snaps to its top (like take-off markers). Gaps and steps stay on the ground.
- **Game:** a raised piece only blocks where it stands; runners underneath pass. Holes are measured from the wall's foot (`base`): standing on the brick gives a normal hole from the brick's top. Throw aim and the autopilot skip walls entirely above the runner's head.
- **New starter:** `s20_high_road` (stage 2): a long brick row with a wall on it (high road, coins) and a ground wall after it (low road). Bot passes at 8 / 10 / 13 m/s.

## D57 — Air assist near a holed wall (2026-11-30, owner)
- **Decision:** while in the air, gravity is 12% lighter (`AIR_ASSIST`) when a wall you have already holed starts within 3 m ahead (`AIR_ASSIST_M`) or you are inside it. All gravity phases (hold, release, fall).
- **Why:** passing an air hole should feel possible; the timing of the throw and the jump still decides it. The editor's jump paths do not include it (they show the plain jump, so designs never rely on it).

## D58 — Late-throw grace (2026-11-30, owner: "a milli-second late at high speed")
- **Decision:** a throw up to 40 ms (`LATE_GRACE_S`) shorter than the 0.12 s ripple still opens exactly when you reach the wall. Graded "late": smallest room, no points, combo reset; dev label "JUST IN TIME". Later than that = "TOO LATE! BONK" as before.

## D59 — Under the ground (2026-11-30, owner)
- **Decision:** bricks can sit inside gaps below the ground: `BRICK_UNDER` (top -1.25 m) and `BRICK_UNDER2` (top -2.5 m). From -1.25 only a full hold climbs out (a tap hits the edge); from -2.5 you climb via the upper layer. Fall line `FALL_DEATH_Y` -3.0 m.
- **Cliff edge:** below the ground and reaching the far side of a gap = "HIT THE EDGE", unless the feet are within `LAND_SNAP_UP` of the top (pop up onto it).
- **Pieces on them:** hurdles (and take-off markers) snap onto under-ground bricks like on any brick.
- **Starters:** `s21_underground`, `s22_deep_down`.

## D60 — Gaps look like holes in the ground (2026-11-30, owner)
- **Decision:** a gap is drawn as dark earth with depth bands and a cliff face on both sides (ground ends "--|"), not as the background sky.

## D61 — Speed by distance points (2026-11-30, owner)
- **Decision:** `SPEED_KNOTS` (metres → m/s), straight lines between them: 0 → 8, 360 → 9, 500 → 10, 710 → 11, 1300 → 12, 2200 → 13. With the 3 m/s² ease that is about 9 m/s at 45 s, 10 at 60 s, 11 at 80 s. Breathers still dip it 5%.

## D62 — Wide walls (2026-11-30, owner)
- **Decision:** a wall's width is real (sections: `width_m`; generated: 3 m "wide" from Rhythm, 4.5 m "big" from Bridges). The hole is a tunnel: it stays open longer by the run through the extra width + `WIDE_OPEN_EXTRA_M` (1 m). Same margin in metres, so in seconds it gets shorter as speed grows. Inside when it closes: "STUCK INSIDE THE WALL". An air hole through a wide wall works only if the jump stays inside it.

## D63 — Training rewind (2026-11-30, owner)
- **Decision:** a fail in training goes back `TUT_REWIND_S` (7 s) before the failed piece, and the pieces already cleared are removed, so only the failed one comes again.

## D64 — The character (2026-11-30, owner's art)
- **Decision:** drawn in code (no image files yet): teal long-eared creature, two-colour eyes, galaxy belly (the holes come from it: it glows with the combo and flares on a throw), crystal on the forehead. Forms by best distance (`FORMS`): Gappi 0 m, Gapster 800 m (crystal crown), Gaplord 2,000 m (big crown, floating shards). Only the look comes from the art; no extra powers.

## D65 — One hole at a time; wall coins; joining sections (2026-11-30, owner)
- **One hole:** only the nearest wall you have not passed can be holed; pressing again before you are through it does nothing (fizz). Same in the bot checker.
- **Wall coins:** walls keep their real width at any speed, so coins and power-ups inside a wall keep their place in it; only positions between pieces stretch with speed.
- **Joining:** every section gets `SECTION_LEAD_S` (0.6 s) of flat ground before its first piece.

## D66 — Power-ups (2026-11-30, owner)
- Double = score x2 (coins x2 too). Shield = protects until you get hit once. Magnet = 8 s. Auto hole = Perfect holes by themselves for 7 s (on the ground or in a jump); appears from 1,000 m in the first game ever, from 500 m in every game after.
- HUD: each active power shows its name and a bar that empties (blinks in the last quarter).

## D67 — Evolution by crystal shards (2026-11-30, owner)
- 7 Perfect throws in a row = 1 shard. A new best distance (run of at least 1,000 m) = 1 shard, or 2 if it beats the old best by more than 300 m (the first time past 1,000 m counts as 2).
- Gapster at 30 shards, Gaplord at 70. HUD bar shows shards toward the next form. Saved.

## D68 — New pieces (2026-11-30, owner: "new obstacles and new walls")
- **Spring pad:** launches you; the rise always uses the light gravity, so the arc is always the same (peak about 2.6 m). It fires before a jump. Generated as spring + air wall just after the top of the arc (hole it while flying).
- **Crumbling brick:** falls 0.4 s after you land on it.
- **Drop wall:** waits in the sky (shadow and arrow on the ground), slams down 0.55 s before you reach it; it can be holed only after it lands.
- **Wood wall:** 1.5 m thick, its hole closes sooner (7.8 m of running after the throw): "STUCK".
- **Red wall:** its hole snaps shut fast (7.0 m): throw late.
- **Introduced by distance:** spring 350 m, wood 600 m, drop 1,300 m, red 2,000 m.
- **Sections:** s40–s48.

## D69 — The distance plan and the sea (2026-11-30, owner)
- **Stages** now run to 7,000 m and beyond: Warm-up 0, Leaps 150, Rhythm 350, Air holes 600, Bridges 900, Faster 1,300, Expert 2,000, Mixer 2,800, Hard 3,800, Sea 5,000, Master 7,000.
- **Introduce order** (owner): glass, gap, lower gap, spring, wood, drop, red. Each section has `difficulty` (easy / medium / hard) and `intro`. When the track reaches a new stage, that stage's intro sections come first, once (introduce); then the stage mixes easy / medium / hard in its own amounts (`mix`) and uses more sections later on (`sections`: 50% at the start, 85% in Hard).
- **The sea (5,000–7,000 m):** no land. Only `zone = water` sections, placed end to end; each starts and ends on a sea-level platform (`SEA_TOP` -1.0 m) so they join. Water under them (one pit, grown as they are placed). Falling into it = "SPLASH!". At 7,000 m a `water_exit` section climbs back onto land. The stage shortcut 0 starts a test run at the sea.
- **Gaps that touch count as one** (hitbox over gaps), in the game and the checkers.
- **Crystals:** 5 Perfect in a row (7 was out of reach). The test bench shows crystals but does not save them.

## D70 — Combo sections (2026-11-30, owner: "more combinations, different layouts, medium and hard")
- `tools/combos.py`: a library of small moves designed from the physics (land: wall, wide wall, glass, wood, red, drop, hop, leap, triple hurdle, spring shot, spring roof, under-ground run, crumble chain, high road, drop + hop; sea: hop, leap, floating brick, stairs up, crumble line, wall / hurdle / drop wall on a platform, spring, short-platform rhythm).
- A combo chains 2–6 moves (at least 3 different ones for medium / hard) using only pieces unlocked at its stage, with less rest for harder tiers. Every combo must pass the bot at 8, 10 and 13 m/s with every coin, or it is thrown away. Fixed seed: the same sections every time.

## D71 — Hidden wall coins; hints only in dev mode (2026-12-01, owner)
- Coins inside a wall are hidden: you see them only through the hole you make (they are still there to collect).
- The jump-spot arrows and the white jump paths show only in dev mode (F3) and the test bench, never in real play.

## D72 — Speed to 14 (2026-12-01, owner)
- Training at 8 m/s. Then 10 m/s by ~30 s, 11 by ~45 s, then +1 m/s every 200 m: 12 at 605 m, 13 at 805 m, 14 (top) at 1,005 m (~95 s). `SPEED_KNOTS`.
- Sections stretch with speed, so jumps and bricks keep their timing; every section is now checked at 8, 11 and 14 m/s.

## D73 — Fewer copies, harder combos, a harder sea (2026-12-01, owner)
- Land combos more than 70% the same as another section (same order of pieces) were removed: s53, s69, s101, s103, s105, s106, s109, s110, s112, s113, s117, s118, s121, s122. Hand-made sections were kept.
- The 14 least dense combos got 1–2 more moves (jump + throw mixes, air walls, crumbles, springs) and are medium or harder now.
- The sea was rebuilt: gaps at the edge of a jump (tap up to 3.4 m, full hold up to 5.3 m on hard), walls of every kind on platforms (normal, wide, big, wood, red, drop), hurdles on platforms, spring + air wall, and throw-then-jump / jump-then-throw / wall-hurdle-wall mixes. Sea sections more than 70% alike (pieces other than the platforms) were replaced by new distinct ones: 16 sea sections (s130–s149) and 2 exits (s150, s151). The earlier sea sets were removed.
- Combo and sea sections are now kept as files; `make_sections.py` rebuilds only the hand-made starters s01–s48. All 88 sections pass the bot at 8, 11 and 14 m/s with every coin.

## D74 — Shield (2026-12-01, owner)
- A bubble is drawn around the runner while the shield is on.
- It saves you once from anything: walls, hurdles, steps, gaps, the water, cliff edges. No time limit.
- A fall is saved by bouncing you up (and again, for up to 2 s) until you land on something; walls cannot hurt you meanwhile.
- After it is used, speed drops to 75% of the curve and eases back over 35 s (smooth, like every speed change).

## D75 — Power-up placement and mercy (2026-12-01, owner)
- The next power-up comes 200, 350 or 400 m after the last (random), on a coin spot of whatever comes next (section or pattern; a designer's power spot in a section is preferred; never a coin hidden in a wall). Random type, not "smart": it must not always be an advantage.
- Hard area (from 3,500 m): one every 500 m, 60% shields.
- Mercy: every death is counted per section (saved). After 5–7 deaths in the same section, the next time it comes a shield waits in it, once; then the count starts again.
- Sections now get power-ups too (before, combos and the sea had none).

## D76 — Order of sections (2026-12-01, owner)
- Sections come in difficulty runs picked at random: easy-easy-medium, medium-medium-hard, hard-hard-easy, medium-easy-hard-medium, easy-medium-medium, hard-medium-hard-easy, medium-medium-medium, easy-hard-medium. A difficulty the stage does not use becomes the nearest one it does.
- Intro sections play once ever (saved), so every new game starts with random easy sections, not the same 1, 2, 3.

## D77 — The Hard area from 3,500 m; fair hard sections (2026-12-01, owner)
- Hard stage from 3,500 m. The six land sections even pros failed were moved there (s67, s70, s72, s73, s75, s115).
- Found with players better than pro: those sections failed better players more, because a wall holed in the air was touched just after the top of the jump, and in the Hard stage the air hole is small. The checkers now use each stage's real hole room. Each failing wall was moved to its best spot (0.3–0.9 m). Now: beginner 1–4%, average 9–20%, good 40–75%, pro 91–100%.
- The air-wall move in the combo builder now touches the wall just before the top of the jump.
- Kept as they are (the few that need a shield or a second life): sea s134, s142, s147 (pro 32–48% at some speeds).

## D78 — The character art in the game (2026-12-01, owner's pictures)
- Source sheets in `art_source/` (the owner's generated pictures). `tools/make_sprites.py` cuts every pose out (paper, labels, arrows, stone, bricks removed: `tools/cutout.py`), puts all at one scale (one scale per sheet, from the size of the galaxy belly; run frames = 1.05 m tall), and writes `game/art/gappi/*.png` + `sprites.json` (size and anchor of each: belly centre, or feet). `tools/sprite_lineup.py` draws them all side by side to check sizes.
- In the game (`main.gd` runner_frame / draw_runner_art): run cycle (8 pictures, one per 0.55 m, so faster when you run faster), jump: push-off, rising, top (long held jump = the flying picture), falling; landing = crouch; blowing the galaxy stream when you make a hole (0.15 s); deaths: hit then dazed (no hole / too late / head hit / tripped / glass), crushed (3 pictures), stuck, falling, splash; passing your best: crouch, leap, landed, yay (0.8 s) while running on; shield: the portal picture behind Gappi.
- Gapster / Gaplord: crystals circle Gappi until they have their own pictures. If the pictures are missing, the old drawn character is used.
- The pictures are wider than the hitbox (ears, arms): the hitbox is unchanged.

## D79 — Livelier character, owner's hit poses, test keys, editor warning (2026-12-01, owner)
- The owner's own pictures are in: head hit, body hit, dazed holding the head, dazed flat. A death shows the hit (head hit for HEAD HIT, body hit for BONK / TOO LATE), then one of three dazed endings at random, with stars spinning over the head.
- Run: one picture every 0.4 m (was 0.55), plus a bounce and a small lean every step; a soft shadow under Gappi. Sprites are stored at 128 px per metre (close to their size on screen) so they shrink less and look smoother.
- Shield: the portal is drawn behind Gappi with a purple ring (the green circle was the old drawn shield).
- Dev mode (F3) test keys while playing: H shield, J auto hole, K magnet, L double score; G = +10 crystals (30 Gapster, 70 Gaplord), T = crystals back to 0.
- Editor: a hurdle less than 1.4 m after a wall (or a gap less than 1.0 m after it) is outlined red. Inside a wall's hole the ceiling is 1.4 m, so you cannot jump until you are out; the bot: a hurdle 0–0.3 m after a wall is impossible, at 1.4 m good players pass 96%.

## D80 — Wall and hole pictures, 2.5D walls (2026-12-01, owner)
- Walls from the owner's pictures (`tools/make_world.py` -> `game/art/world/`): stone with galaxy cracks (normal, wide), wood of pale trees with glowing mushrooms, lava (red wall), frosted glass, and the drop wall falls as a flaming rock, then stands as tinted stone. Tiled to any size (wood / lava use only their clean middle).
- 2.5D: every wall gets a top face and a right side face (0.22 m deep), like the owner's 3/4 pictures.
- Holes: opening = the galaxy swirl growing (while it opens you still hit the wall); open = the galaxy ring; wide walls = a tunnel with a ring at both ends; closing = the ring turns orange-red like heat while it shrinks. The picture is exactly the size of the hole the game uses, so what you see is what you can fit through.
- `tools/walls_mock.py` draws a mock screen with the same rules (`docs/walls_mock.png`).

## D81 — Item pictures (2026-12-01, owner)
- Coins turn all the way round (8 pictures). Power-up icons: magnet (U magnet), shield (teal star orb), auto hole (black-hole orb), double score (gold stars).
- Hurdles: the look tells you the jump (not random): jelly = a tap is enough, crystal = hold, thorn vine = on a raised brick / platform, lava egg = jump and hole a wall in the air right after (hurdle + air wall), black crystal = Hard area and the sea, mushroom log = hurdles right next to each other (one long hold).
- Spring: the mushroom spring; while waiting only its cap shows, level with the ground (so it never looks like a hurdle); it pops up when it throws you.
- Bricks: stepping stone for any brick up to 4 m (quick jumps); longer: floating platform or stone bridge, one style per section (never mixed in one section), sea platform in the sea. Crumbling bricks: the cracked white stone, then the breaking one when it falls. Steps: the wall stone.
- Pictures cut by `tools/make_world.py`; `tools/items_mock.py` draws them at game size (`docs/items_mock.png`).

## D82 — Hole floor, jumps after walls, stuck look, tube tunnels (2026-12-01, owner's tests)
- The floor of a hole you are inside is ground: if you made the hole in the air and fall while passing, you land on its floor and run through (feet up to 0.25 m below it step up onto it). Head hits and closing holes still kill.
- Generated patterns: a jump's take-off is at least 0.6 m after the end of the last wall (`JUMP_AFTER_WALL_M`): no more take-offs inside a wide wall's tunnel.
- Stuck in a thin wall: the wall is drawn over Gappi's legs, upper body in the hole. Dazed endings: flat asleep on the ground is now the most common.
- Holes: the ring is wider (0.8 of its height) so Gappi visibly fits; wide walls: a tube whose ends curve into the rings (no straight purple lines); the countdown ring shows only in dev mode.
- (owner, same day) Hurdle looks are not tied to a meaning: normal hurdles are jelly, crystal or black crystal at random (stable per hurdle); thorn vine on raised bricks, lava egg with an air wall, log for hurdles in a row stay.

## D83 — Holes stay inside the wall, sharper pictures (2026-12-01, owner)
- The violet ring and the black inside stay inside the wall (front face + side face): thin wall = the ring fills the wall's width; wide wall = a ring inside each end and the black between them curving into the rings. The opening swirl also stays inside. (D82's wider ring is undone: the owner meant the inner curve, not a bigger ring.)
- Shield: only the portal oval (no extra round ring).
- Dev line shows the section you are in (to report a bad section).
- Pictures drawn at a fixed size are shrunk in advance to ~120 px per metre (2x a 720p screen) with a good filter (`tools/make_world.py`): the game no longer shrinks them 5-10x on the fly, which looked grainy / soft. Some softness comes from the small source pictures themselves.

## D84 — Deaths drawn at the wall, taller hurdles, sharpened pictures (2026-12-01, owner)
- The hit is counted when the front of the hitbox touches the wall, but the picture was drawn centred on the body, so a STUCK Gappi looked outside the wall. Now: stuck in a thin wall = drawn in the hole (legs hidden in the wall); a hit / head hit / bonk = pressed against the wall's face.
- Hurdle pictures drawn taller (jelly 0.75, crystal 0.95, thorn 0.95, egg 0.92, black 0.8, log 0.8 m). The hitbox is unchanged (0.5 m).
- All pictures are sharpened after shrinking (unsharp mask on colour, alpha edge kept soft).

## D85 — Challenge curve for average to better-than-pro players (2026-12-01, owner: "ace 90, pro 75, good 60, avg 50")
- Holes are fully dark inside (no wall in their corners) with the ring as their rim (owner: "I can see space").
- Stages can override the forgiveness (`late_grace`, `air_assist`, `step_up`): Faster 30 ms / 9% / 0.2 m, Expert and later 20 ms / 6% / 0.15 m. Late stages pick hard sections more (mix) and holes close a bit sooner there (brick_open_m 9.0).
- 20 edge sections (s200-s219, stages 5-10, weight 4): one razor jump each (a gap at the edge of a jump, take-off window ~0.36 m = ~45 ms at 8 m/s) plus a throw / crumble / air move. Built by `tools/combos.py` build_edge (gaps widened until the window is that small; hold window ~ 5.9 m - gap, tap ~ 4.2 m - gap).
- A section may now end at a stage (`stage_to`): s58 and s104 only up to stage 4 (they cannot be fixed for smaller late air holes).
- Walls that a perfect player could not pass when a section comes in a later stage (smaller air holes) were moved to their best spot for every stage it can appear in: `tools/fix_late_walls.py` (also run by make_sections.py after a rebuild). 17 sections fixed.
- Measured with `tools/tune_difficulty.py` (per-section pass rate a player meets in each stage, weighted like the game picks, at that stage's speed):

```
per-section pass: average / good / pro / ace
Rhythm    from   350 m  [90, 97, 100, 100]
Bridges   from   900 m  [79, 94, 100, 100]
Faster    from  1300 m  [68, 86, 97, 100]
Expert    from  2000 m  [48, 69, 86, 96]
Mixer     from  2800 m  [37, 61, 78, 95]
Hard      from  3500 m  [31, 56, 79, 95]
Sea       from  5000 m  [40, 73, 90, 93]
Master    from  7000 m  [29, 53, 77, 94]
```
- The model cannot hit 50 / 60 / 75 / 90 at once: the razor jumps that slow pros hit average players about twice as hard. This curve is the closest fair one: gentle to ~1,300 m, then average ~30-40%, good ~55-60%, pro ~77-79%, ace ~95% per section. To be confirmed with real players.

## D86 — Smart zoom (2026-12-01, owner: "everything looks small")
- The view is 9.5 m tall at 8 m/s (everything ~30% bigger, 1.65 s of look-ahead) and zooms out smoothly to 12.5 m at 14 m/s (1.24 s, as before). 3 m under the ground always stays visible. The game is measured in metres, so jumps, sections and all tests are unchanged; only what you see changes.


## D87 — The owner's HD world art: land, sea, sky, hills, floating islands, shooting stars (2026-12-01)
- All HD pictures in `art_source/hd/` are built by `tools/make_world.py` (hurdles, crumble, power-ups, platform bricks, stepping stone, 6-frame coin spin with the side views brightened to the front coin's colour).
- **Land:** the two middle grass strips get the same grass thickness (0.6 m) and grass line as the end pieces and are joined (soft blend) into ONE strip `ground_mid.png` that repeats without a seam. Grey fog and the wavy bottoms are removed; the soil gets darker deeper down (no flat slab). Where land stops at a gap the "land stops" end is drawn, where it starts again the "land starts" end. The land picture is 4 m deep so no sky shows under it.
- **Walls stand in the grass:** the grass top is 0.15 m above the running line, a wall's front goes 0.15 m into the grass and the front of the grass is drawn again over the wall's bottom (same picture, same place, soft top). Feet also stand in the fur. Only the look changes: the physics line is the same.
- **Sea:** the owner's wave strip at the water line in sea gaps.
- **Background:** sky (moves at 3% of your speed), floating islands (30%, slowly bobbing up and down), hills (20%). The hills and islands are cut from the picture's grey sky and fog; an island that touches a hill is cut off; the small grey star painted on a hill is painted over.
- **Sky effects:** a gold shooting star, a blue comet or a meteor crosses the upper sky every 2–4.5 s and fades out (only in the top 45% of the screen). Sparkles burst on new best, crystals and evolving.
- **Gappi's run animation** is a little slower (one step every 0.5 m instead of 0.4 m); the game speed is unchanged.
- Preview: `docs/scene_mock.png` (`tools/scene_mock.py`).

## D88 — Owner's test of the HD world (2026-12-01)
- **Gaps:** the old dark "earth with lines and brown edges" in gaps is gone when the art is loaded: a gap is open sky, the land ends show the edge (sea gaps keep the water).
- **Holes:** no dark square any more. A thin wall shows a dark oval inside the ring; a wide wall shows only the round-ended tunnel with a ring at each end.
- **Shooting stars:** one every 7–13 s (was 2–4.5 s).
- **Sharper pictures:** every picture is loaded with mipmaps (smaller copies) and drawn with mipmap filtering, so pictures drawn smaller than their size stay clean. The land strip is now made from the inner parts of the two end pictures (about twice the detail of the middle strips) at 150 px per metre.
- **Colours (proposal, not in the game):** `docs/scene_compare.png` shows the idea: background dimmer and greyer, walls a warm stone colour, a soft light outline round Gappi. Owner decides.
- `s17_test` is not in the repository (the owner's own section on their computer): the floating brick in it must be moved by the owner.

## D89 — Lands by distance, lava walls, gold Gappi, zone test key (2026-12-01, owner's picks)
- **Lands (looks only, same rules):** frost 0–2000 m, purple crystal 2000–4000 m, stone with tiles 4000–7000 m (also around the sea), then the loop starts again with frost. `Tuning.LANDS` / `land_at()`. A piece of land that crosses a border is drawn in two styles (the border is exact, it does not move with the camera). Each land is built by `tools/make_world.py` (`lands()`) from `art_source/hd/land_*.webp` onto a 4 m canvas with the running surface at the same line; under the picture the land goes on in its own dark colour (`game/art/world/lands.json`). The old grass land is kept as `*_grass` (not used).
- **Walls:** the stone wall is dark rock with glowing orange lines between the stones (`lava_skin()`); top / side faces dark. **Watch:** the red wall (its hole shuts fast) is also lava rock: they may look alike; owner to check in the test.
- **Gold Gappi:** `tools/make_skins.py` makes a gold copy of every Gappi picture (fur only; belly, eyes, gem kept) in `game/art/gappi/gold/`. At 5 crystals (saved total, `Tuning.GOLD_SKIN_ITEMS`) the game says "YOU GOT GOLD GAPPI!" once and Gappi wears it. Players who already have 5+ get it at the start of their next run. Saved: `gold_unlocked`, `skin`. Dev: Y switches skin, T (dev mode) resets crystals AND gold.
- **Test key Z** (on the start / game-over screen): start at the next zone: 0 m frost → 2000 purple → 4000 tile → 5000 sea → 7000 master. The dev line shows `land:`. Keys 1–9 / 0 (stages / sea) still work.
- Repository tidy-up: listed in `docs/CLEANUP_NOTES.md`, to do in one go when the game is done (owner).

## D90 — Clarity picks, night-glow sea, no lines in the land (2026-12-01, owner's picks)
- From `docs/clarity_*.png` / `clarity_demo.mp4`: walls and hurdles **D (pop)**, platforms / crumbles **B**, power-ups / coins / springs **B**, frost land **B**, purple land **B**, stone + tile land **D**, sea **night glow + D**. Baked into the pictures by `tools/make_world.py` (`clarity()`, `CLARITY` table, `night_glow()`); same colours, only clearer.
- The soft shadow of "pop" is drawn by the game: walls (a soft dark band down-right, not for glass or falling walls) and hurdles (`soft_shadow()`).
- Land lines gone: the cut edge columns are dropped, the pieces and the repeat are blended, and the end pieces fade in on their inner side over 0.45 m with the middle strip drawn under them (`CAP_FADE_M`).
- Sea: no old blue line, no flat blue; under the picture the water goes on in its own deep colour (`lands.json: sea_deep`). The "water at the far left" was only in the preview picture, not in the game.

## D91 — Gappi clarity "B" (2026-12-01, owner's pick from docs/clarity_gappi.png)
- Every Gappi picture is made sharp + clear (B) in `tools/make_sprites.py` (same colours, crisper, a little brighter); the gold copies are made from them (`tools/make_skins.py`). Sizes and anchors unchanged.
- Sounds: `tools/make_sfx.py` + `game/sound_lab/` (test only, not in the game yet). Music: `docs/AUDIO_PROMPTS.md`.

## D92 — A little more zoom (2026-12-02, owner)
- View 9.0 m tall at 8 m/s and 11.25 m at 14 m/s (was 9.5 / 12.5): everything ~10% bigger. Gappi sits at 18% of the screen width (was 22%), so the look-ahead stays almost the same: 1.64 s at 8 m/s (was 1.65), 1.17 s at 14 m/s (was 1.24). Looks only: physics, sections and tests use metres and are unchanged.

## D93 — AI mark removed, background no longer slides back (2026-12-02, owner)
- The AI tool's small star mark (bottom-right of AI pictures) is painted out of the sky and the hills (`unmark()` in `tools/make_world.py`); it showed in gaps. Pictures cut from a white background lose it with the background. The menu pictures are cleaned the same way when they are built.
- Background "moving back for half a second": it scrolled by distance x zoom, so each small zoom change after a speed-up (thousands of metres x a tiny zoom step) slid it backwards. Now it scrolls by the distance run each frame (`bg_px`).

## D94 — Real menu screens in the game (2026-12-02, owner: "proceed with all, we change later")
- New states: `loading` (the owner's loading picture with Gappi, a little dimmer, twinkling sparkles, a loading bar; at least 1.8 s, tap skips) → `ready` = **home** (dimmer background, Gappi of your skin breathing on the frosty island, floating logo, glowing PLAY bubble, best / crystals / coins chips, glass bar: Shop, Skins, Settings, Trophies) → play. **Pause** (glass panel: Resume, Restart, Home + settings gear), **game over** (after 0.6 s: NEW BEST, distance, best, coins, crystals, dizzy Gappi with 5 stars turning round the head, Play Again, Second Life, Home), **settings** (sound, music volume, vibration, controls, middle gap / move buttons, tutorial, dev numbers, language), **skins** (dark glass cards so the skin shows; Equipped / Use / price; buy with coins).
- `scripts/menu.gd` draws them on top of the game; the buttons come from `main.gd ui_buttons()` so drawing and tapping always match. Behind pause / game over the game is blurred (`shaders/blur.gdshader`, works on the Compatibility renderer).
- Pictures: `tools/make_ui.py` → `game/art/ui/` (backgrounds dimmed 8%, AI mark removed, logo, Gappi standing per skin, dizzy Gappi without the painted star ring, jelly buttons, PLAY bubble, glass icons, lock, check). Font: Fredoka (SIL Open Font License, `game/fonts/OFL.txt`) for the whole game.
- Skins: pink (500 coins) and lilac (800 coins) made like gold (`tools/make_skins.py`). Saved: `skins_owned`, `skin`, `sound_on`, `music_vol` (no music yet), `vib_on`. Vibration on a crash.
- Not built yet (they say "coming soon"): Shop, Trophies, Second life (needs the ad plugin), other languages, music.
- The game is not drawn under a full-screen menu (saves battery).

## D95 — Skins without blue left in the fur (2026-12-02, owner: "half colour half blue")
- The old colouring changed only pale fur; the cyan outline / edge light and the stronger blue-cyan lower body stayed blue (~11% of the fur in game, ~23% on the skin cards). New `recolor()` in `tools/make_skins.py` also colours all mint / cyan fur and outline, and protects the galaxy belly, the crystal crown, the eyes (coloured pixels next to the dark eye lines), pink ears / cheeks, the mouth and (cards) the ice under the feet. Left over: ~1-2% (shine). The skin cards' edge light is in the skin's own colour. Normal Gappi is not changed (owner's B pick stays).

## D96 — One clean menu design; Gappi screen = evolution + skins; unlock popup (2026-12-02, owner)
- Design system (`tools/make_ui.py design_system()` → `game/art/ui/`): one set of line icons (back, bag, bunny, check, close, code, controls, gap, gear, globe, home, lock, move, music, pause, play, replay, sound, trophy, vibrate), primary buttons = violet → sky gradient with a soft glow and a thin light top edge (no white bar), glass buttons, iOS-style switches, round glass icon buttons. Panels: veil + fine rim + soft shadow, no shine band (that made the white line under "Best distance").
- Settings rows: icon, label, and a switch / slider / value with a small chevron. Pause: Resume (primary), Restart, Home + gear. Game over: NEW BEST badge, gold numbers, Play Again (primary), Second Life (ad), Home.
- Gappi screen (home button "Gappi"): left = the chosen skin big on a soft glow, its name, status and ONE action (Equipped / Use / Buy N coins / n of 5 crystals); right = evolution path Gappi → Gapster (30) → Gaplord (70) with a progress line and locks, then the 4 skin tiles (tap = show it big). No circle box behind Gappi.
- First time you reach 5 crystals: after that run's crash a popup shows Gold Gappi "NEW SKIN UNLOCKED" with Use / Play Again (it is no longer worn automatically).

## D97 — Standing Gappi without the ice block (2026-12-02, owner)
- The standing Gappi (home, Gappi screen, unlock popup) no longer carries the ice block from the owner's picture: below the belly the cut follows an outline of the lower body and feet traced on the picture (`STAND_LOWER` in `tools/make_ui.py`); checked zoomed in, all four skins. A soft shadow under the feet on the home island.

## D98 — Owner's HD UI kit, store upgrades, skin prices, evolution switching (2026-12-02)
- Kit from the owner's sheets (`tools/make_ui.py ui_kit()` → `game/art/ui/kit/`): 20 round icons (cut one by one, labels and AI mark left out, soft edge, sharpened), the ornate frame (nine-slice: corners keep their shape, edges stretch, middle ornaments painted out), dark / light pills (plain stretchable middle, right end = mirrored left end), switches, round rings, upgrade segment cells, progress bar with gold ends. Every panel, button, switch and icon uses them.
- Skins (look only): Gappi, Gold (5 crystals), Pink 1,000, Lilac 1,500, Cream 1,800, Peach 2,000 coins.
- Evolution: Gappi → Gapster (30 crystals) → Gaplord the king (70 crystals, or 6,000 coins: hard to earn). Any unlocked form can be picked on the Gappi screen ("playing" / "tap to play"); locked ones show a lock and what they need. Progress bar under the forms.
- Store (home → Shop): magnet, double score, auto hole. All three last 7 s at the start; upgrade levels 1–4 make them last 10 / 14 / 15 / 19 s, costing 500 / 1,000 / 1,500 / 2,500 coins. The player sees only the level cells and the price (lock when they can't afford it), never the seconds. Saved: `upgrades`, `form_sel`, `forms_bought`.

## D99 — Badges, trophies, daily challenges, surprise popups, store v2, menu fixes (2026-12-03, owner)
- **Badges** (`tools/make_badges.py` → `game/art/badges/`, 100+ HD cut-outs of the owner's sheets; text, scrolls and AI marks left out). 25 cards in `scripts/progress.gd BADGES`: Journey (Starpath, Galaxy Regular, Moon Calendar = days played, Day Streak, Crystal Crown 30/50/70), Skill (Snap Chain, Gapwalker, Perfect Pulse, Whisker Escape, Sky Slipper, Glass Whisperer, Mushroom Bounce 10/25/100/300, Crumbling Courage, Bubble Guard 10/30/75/100 from spare pictures, Thuds), Collector (Orbit Treasury, Pocketful of Comets), Secret one-time (Welcome, Pancake Club, Head Hurter, Free Paws, Ocean Heart, Lightspeed, Three Worlds, Never Give Up). Each level pays coins (100 + 75 per level, max 600; secret 300).
- **Slow reveal:** 5 cards visible at the start, more after 5 / 10 / 15 games ("New badges to discover!"); secret ones are "?" with a hint until earned.
- **Trophies screen:** tabs, cards with the badge, level stars, progress bar and the next goal; tap a card: all its levels (earned / next with progress / later as "?").
- **Daily challenges:** 5 per day, never yesterday's ones, sized to the player (about 4–8 games, growing with best distance and days played), pointed at badges the player is close to; rewards 100/100/150/150/250 + 200 for all 5. Home: the owner's scroll badge with "done / 5". Day streak bonus: 50 coins x streak (max 300) on the first game of a day.
- **Surprise popup** after the crash (before game over): turning light rays, the badge pops in with sparkles, name, level stars, coins, "Nice!" (one per reward).
- **Store v2:** Magnet, Double Score (open), Auto Hole (opens at 1,000 m), Shield (after 15 games, +3% shield chance per cell), Lucky Coins (2,000 m, +4% coins per cell). 12 cells each in 4 steps of 3; prices 1k/2k/3k/5k per cell (Auto 1.5k/3k/5k/7.5k); timed power-ups 7 s + 1 s per cell. The next cell glows (preview); no seconds shown.
- Menu fixes: bigger icons in the pause buttons, game over (Play Again + Extra Life inside the frame, Home = big icon top right, Gappi lower), gold PLAY disc without the play symbol.
- Glass: `docs/glass_options_2.png` (5 new styles, preview only, owner picks).

## D100 — Owner's test of badges / home (2026-12-03)
- Snap Chain levels 10 · 25 · 40 · 70 (was 1/5/10/15/20: too many in one game); Pocketful of Comets 100 · 200 · 350 · 500. Saved levels above what the stats reach are lowered (no free badges after a change). Chain challenge 5 + 2 x level (max 40).
- Trophy cards: text shrinks / wraps to fit its box on any screen; a "3/5 >" chip shows there are more badges inside; "Tap a badge to see all its levels" line.
- Home: Challenges button on the right under the coins, softer brightness. Panels are ONE box: the dark glass fills exactly the frame's opening.
- PLAY: shining gold, brushed gold border with 4 cyan gems, a thin shine line (no shine patch).
- Shield store box opens after 10 games or one 2,000 m run. Glass walls: owner's pick "diamond facets" (`diamond_glass()` in `tools/make_world.py`, 160x2000 px, drawn 3x and shrunk: sharp).

## D102 — Gapster and Gaplord pictures (2026-12-03, owner)
- `tools/make_forms.py` cuts the owner's Gapster / Gaplord pictures (`art_source/forms/`) from the grey background: standing, left side, back, right side, dizzy (mirrored to look left like the other game-over pose), no floor shadow or AI mark, no grey fringe, sharpened, 720 px tall → `game/art/forms/`. Every skin colour too: only the fur changes; crown, wings, galaxy, ear linings and pink pads stay.
- Used when that form is chosen: the home island (breathing), the big picture on the Gappi screen, and the game-over panel (dizzy, the turning stars stay). Running / in-game poses: later (owner).

## D103 — Owner's review: clean form cut-outs, own colours, cards, shield rules (2026-12-03)
- Gapster / Gaplord cut by the exact flat grey of the sheet (not "any light colour"): the light crystal crown, silver wings, diamond and ear/wing edges stay; grey seen through gaps (ear / arm / shoulder) goes; floor shadow gone. Checked zoomed in.
- Skins colour only Gappi. Gapster and Gaplord always show their own colours (no skin versions).
- Trophy cards: badge left with the "1/4 >" chip under it, text column on the right; every line shrinks or wraps (long names on two lines), nothing overlaps.
- The crystals circling Gappi in a run (evolution marker): dev mode only.
- Shield upgrade (not "more often" any more): cells 1–6 = gentler save (speed comes back 8%/cell faster, +0.1 s safe time/cell); cells 7–12 = +8%/cell chance the bubble holds one more hit (up to 48%). Shield icon shown in the store.
- D104: shield upgrade also makes a power-up a shield a little more often: +2% per cell (+24% full).
- D105: skins (gold at 5 crystals, the others with coins) are only for Gappi; when Gapster or Gaplord is played, the skin is not used anywhere (home, game over, in the run).
- D105: Gapster and Gaplord have their own skins (own look free; Gapster Coral 2,500 / Lime 3,000 / Sky 3,500, Gaplord Ruby 4,000 / Emerald 4,500 / Sapphire 5,000). Fur only; crown / wings / galaxy stay. The Gappi screen shows the skins of the chosen form.
- D106: form skin colouring checked zoomed in: crown / wings / diamond = connected crystal pieces (violet, Gapster's cyan, silver only beside crystal), teal shadow and fur highlights are fur; the grey glow behind Gapster's crown is removed.
- D107: checked at 4x: diamond centre and edges, wing tips and leaf glass protected (mint-tinted glass only right beside the violet crystal), mint fur shine around the diamond gets the skin colour, shine stays in the skin colour (no white patches).

## D108 — Ads (2026-12-03, owner)
- One ad system `game/scripts/ads.gd` with MODE dev / test / live (see `docs/ADS_SETUP.md`). Dev: a fake test ad inside the game. Providers by device: AdMob on phones (plugin to be installed; fake ad until then), CrazyGames / Poki SDK on the web, none on PC / Steam.
- Rewarded: Extra Life (the run goes on: nearby obstacles and gaps cleared, 2 s safe, speed eases back; the crash is not counted) and x2 Coins, each once per run. Between-runs ad: not in the first 4 runs, then at most every 4 crashes, on Play Again.

## D109 — Gapster skin clean-up (2026-12-03, owner)
- Only Gapster pictures changed (Gaplord untouched). Standing Gapster: the legs and the floor shadow are no longer coloured, and the galaxy belly is kept as drawn (an oval with a margin, so there's no skin colour at its edge).
- Dizzy Gapster: the galaxy's white-blue centre stays as drawn (it was coloured before). The left paw's pale edge is no longer cut out as floor shadow (no notch). Pink pads are kept as drawn.

## D110 — Ad flow per run, home coins ad, real AdMob calls (2026-12-03, owner)
- Game over: 1st crash: Extra Life (1 ad) and x2 Coins side by side; x2 Coins ends the offers. 2nd crash: Extra Life +50 coins (2 ads). 3rd crash: Extra Life +100 coins (2 ads), the last one. The tag under the button shows the number of ads.
- Between-runs ad: when a game starts (Play Again or Play), only if 3 games in a row had no ad of any kind, and never in the first 4 games. It is not forced at the 5th game (players who choose rewarded ads never get forced ads).
- Home: "+50 coins" for an ad, 5 a day, under the crystals, showing "N left today".
- ads.gd MODE is now "test". AdMob calls follow the Poing Studios plugin (load / show / reward / UMP consent), looked up by class name so there's no error without the plugin. The fake ad is used on PC and whenever no real ad is available. Web uses the CrazyGames / Poki SDK only when the page has it. Saved: games since the last ad, and today's home ads.

## D111 — CrazyGames and Poki ads (2026-12-03, owner)
- Two web export presets (`game/export_presets.cfg`, made by `tools/make_web_presets.py` from `game/web/*_head.html`) put the portal's SDK (CrazyGames SDK v3 / Poki SDK v2) and a helper `window.snapPortal` into the page. ads.gd only talks to the helper.
- Portal rules followed: SDK init, loading done, gameplay start/stop (state "play" vs everything else), sound muted during ads, rewarded through the portal (no reward if the ad fails), midgame / commercial break asked at every new game with the portal deciding. Thread support off.
- The helpers were tested with mocked SDKs in node. They still need a real check on the portals (CrazyGames preview, Poki Inspector).

## D112 — Home ad line, smaller challenges, counting coins, skin tiles (2026-12-03, owner)
- The number of ads is not shown anywhere (no "1 ad / 2 ads" tags, no "ad 1 / 2").
- Home: under the coins there's a simple line "+50 Coins  ▶ Watch Ad" with no box and no count. It disappears after today's 5.
- Challenges: the scroll is the size of the bottom buttons (70), under the ad line (it moves up when the line is gone).
- Coins count up when they increase: the home and menu coin chip pops and shows "+N" rising, and the game-over card's coins count up from 0 (and again after x2 Coins). Spending shows at once.
- Skins screen: the skin boxes are smaller (130 high, 142 apart) so both rows sit inside the frame. Wide pictures (Gapster) are cut to the middle in the small box.

## D113 — Extra Life coins go into the run (2026-12-03, owner)
- The +50 / +100 from the 2nd and 3rd Extra Life are added to this run's coins: you see them while playing and they count up on the next game-over card, then go home with the run. Before, they were added straight to the total (seen only at home). Lucky Coins doesn't multiply them.

## D114 — CrazyGames Data Module save and mute button (2026-12-03, owner)
- On CrazyGames the save is also kept in the player's CrazyGames account (Data Module, key "snapgap_save", the same text as the save file). When the SDK is ready the account's save is read first; if it has one, it wins, and if it's empty it gets this device's save. Nothing is sent before it has been read.
- CrazyGames' own mute button is followed (checked every 0.5 s), together with the mute during ads.
- Poki: the save stays in the browser; no portal mute.
- On the CrazyGames form: progress save = "Yes, using the Data Module"; tick "supports CrazyGames muting audio".

## D115 — CrazyGames Basic launch: no ads (2026-12-03, owner)
- CrazyGames Basic launch does not allow ads, so `adsAllowed: false` is set in `game/web/crazygames_head.html`. The game then hides Extra Life, x2 Coins and the home "+50 Coins" line, and shows no between-games ads. For Full launch: set it to true, run `tools/make_web_presets.py`, and export again.
- Picture compression and leaving the sound lab out of the export were undone (the owner didn't ask for them). Pictures stay as they were.

## D116 — Pictures compressed (2026-12-03, owner asked)
- All pictures are imported as WebP lossy at quality 0.9 (`[importer_defaults]` in project.godot). The art goes from 44 MB to about 9 MB (measured) and looks the same at 2x zoom. Needed for CrazyGames' load-time rule (under 20 s).
- Owner: re-import once (delete the .import files and the .godot folder, then open Godot).

## D117 — Test tools off for players (2026-12-03, owner)
- Exported builds (CrazyGames, Poki, Android) ignore the test keys 0-9, Z, B, N, M, F3, H J K L and G T, hide Settings "Dev numbers", and start with dev mode off. Running from the Godot editor keeps everything as before. Nothing was removed: `Tuning.DEV_TOOLS_IN_EXPORT = true` brings them back in exports. Normal keys are unchanged: Space/W/Up, D/Right/Enter, Esc, R, Y.

## D118 — Middle gap Off by default, no bar on PC (2026-12-03, owner)
- New players start with Middle gap Off (0%). Existing saves keep their own setting, which can be changed in Settings, Middle gap.
- The faint middle bar is only drawn on touch screens (phones, tablets), never on a PC.

## D119 — No middle bar drawn at all (2026-12-03, owner)
- The faint white middle bar is removed everywhere (phone and PC). The gap itself still works if a player turns it on in Settings.

## D120 — Store cover images (2026-12-03, owner)
- `store/cover_landscape_1920x1080.png`, `cover_portrait_800x1200.png` and `cover_square_800x800.png` are made by `tools/make_covers.py`. They show the home background (soft), the logo at the top, the jumping Gappi in front on its swirl (cut from `art_source/ui/gappi_jump.webp` with see-through glow edges, saved as `gappi_jump_cut.png`), and Gapster and Gaplord behind. They were checked zoomed in. The CrazyGames label corner (top left) is kept free of anything important.

## D121 — SnapGap website (2026-12-03, owner)
- `website/` (Vite + three.js) has a home page with a galaxy hero, How to play, Evolve and features, plus a Privacy Policy (EU/UK GDPR, USA CCPA/CPRA and other states, COPPA, India DPDP), Terms of Service and `app-ads.txt` (AdMob pub-1522963200705787). Contact, developer name and links live in `website/site.config.json` (placeholders until the owner fills them in). There are no cookies or trackers on the site.
- The policy says the Android app has a "privacy options" entry in Settings (needed by Google's consent rules). Still to add in the game.

## D122 — Drop wall is the owner's fire rock; site contact details (2026-12-03, owner)
- The drop wall is drawn only with the owner's flaming rock picture, both while falling and after it lands (no stone box under it). The picture keeps its true shape: the rock part is as tall as the wall and centred on it, so it is about 2 m wide while the hitbox stays the wall's width. To be checked by the owner in play.
- Website: developer Akshay Varala, contact varala07studios@gmail.com.

## D123 — AdMob plugin 5.x calls, Privacy options (2026-12-03)
- The owner installed the Poing Studios AdMob plugin **5.1** (the code was written for the 4.x README). ads.gd now follows 5.x, checked against the plugin's source:
  - the reward listener is `OnUserEarnedRewardListener.new()` with `.on_user_earned_reward` set;
  - closed / failed come from `ad.full_screen_content_callback` (coming back to the game is only a backup);
  - consent goes through `UserMessagingPlatform.consent_information.update(...)`, then `load_consent_form` → `form.show` when the status is REQUIRED.
- Settings shows **"Privacy options"** (opens Google's privacy options form) only where the law asks for it (`get_privacy_options_requirement_status() == REQUIRED`, phone with AdMob).
- The App ID is set in Project Settings → `admob/general/android/app_id` (the plugin writes it into the Android manifest at export).

## D124 — Android export preset and app icon (2026-12-03)
- `game/export_presets.cfg` now has an "Android" preset, written by `tools/make_web_presets.py` (only when there is none, so the owner's changes in Godot are kept):
  - Gradle build on, AAB format, arm64 + armeabi-v7a;
  - package `com.varala07studios.snapgap`, version 1 / 1.0.0, immersive full screen;
  - Internet + network-state permissions (ads);
  - the sound lab and web files are left out.
- The release key and passwords are kept by Godot on the owner's PC only (`.godot/export_credentials.cfg`), never in git.
- The app icon is `game/icon.png` (the same as the Play icon); `config/icon` is set in project.godot.

## D125 — In-app purchases (2026-12-03, owner)
- `game/scripts/billing.gd` uses the official "Godot Google Play Billing" plugin 3.x (BillingClient), checked against its source. The class is looked up by name, so the game runs without the plugin. In the Godot editor, Buy gives the pack at once, for testing.
- 4 one-time packs (`Tuning.PACKS`), all acknowledged, each paid out once (`packs_owned` is saved). Restore Purchases gives back what the Google account owns.
  - snapgap_starter $0.99: 1,500 coins + 5 crystals
  - snapgap_noads $2.99: No Ads + the cheapest skin you don't have + 4,000 coins
  - snapgap_evolve $4.99: the next evolution + its first skin + 8,000 coins
  - snapgap_bigpack $9.99: No Ads + 30 crystals + 2 skins + 15,000 coins
- No Ads turns off the between-games ads (saved `no_ads`); the rewarded ads stay, because they're the player's choice. Pending payments are paid out only once they're paid. Prices show in the player's own money (from Google Play).
- Shop → "Special Packs" button → the Packs screen (4 cards + Restore Purchases).

## D126 — Teen-rated ads only in SnapGap (2026-12-03, owner)
- The AdMob account's maximum ad rating stays MA (it covers all the owner's apps; Google estimated -18 to -41% revenue for T account-wide). SnapGap itself asks for ads up to **T** with `RequestConfiguration.max_ad_content_rating = "T"` and child-directed = false (13+), set before `MobileAds.initialize()`.
- Sensitive categories blocked on the account: Alcohol, Gambling, Dating, Get Rich Quick, References to Sex, Sexual & Reproductive Health, Social Casino Games, Politics, Religion.

## D127 — Phone ad rewards fixed; one "best" everywhere (2026-12-03, owner's phone test)
- On the phone, rewards were lost: the code let go of the AdMob ad object right after showing it, so the plugin's "reward earned" / "closed" messages died with it. The card stayed the same with no Extra Life and no x2. Now the ad on screen is kept until it is closed (then destroyed).
- The 2nd ad of a 2-ad reward is often still loading: wait up to 6 s for it; if none comes, the reward is given (the player already watched one). A between-runs ad that isn't ready is simply skipped.
- In-game BEST / YOU now show metres, like home and game over. Before, they showed the score (metres + bonus points): 1,400 vs 900.

## D128 — Round control buttons; a clearer jump hint (2026-12-03, owner)
- Two-button mode: the square boxes are gone. The owner's round pictures are the buttons (`art/ui/btn_jump.png` arrow, `btn_hole.png` swirl, cut along their outline so the rim gems stay), medium size (78% of the touch area). The touch area itself is unchanged and only shown while moving the buttons. The recharge ring goes around the hole button.
- Tutorial jump: one closing circle where you tap, and "JUMP!" only at the right moment (no "JUMP" then "JUMP NOW!"). The hole hint is unchanged.

## D129 — No double ads; the unlock surprise also shows on home (2026-12-03, owner)
- An ad request while another ad is still on screen or closing is ignored (no two ads from one tap). No between-games ad on the first Play after opening the app.
- A newly unlocked skin (gold Gappi) shows its "New skin unlocked" popup on the home screen too (Use / Continue). Before, it only showed at a game over, so it could be missed (for example after quitting through pause → home).

## D130 — Two crystal counts, crystal prices, previews, crystal packs (2026-12-03, owner)
- **crystals_ever** (every crystal earned by playing; never goes down) drives evolution, gold Gappi and the crown badge. **items** is the crystals you can spend. Old saves: crystals_ever starts at the old count. Bought crystals (packs) are spend-only; evolution is earned by playing (or the Evolution pack).
- Prices:
  - Gapster at 50 crystals, Gaplord at 80 (no coin price any more).
  - Gold Gappi: a surprise unlock at 10 crystals ever.
  - Cream 2,000 coins; Peach 15 crystals.
  - Gapster Sky 15 crystals; Gaplord Ruby 10, Emerald 10, Sapphire 15.
- Locked forms can be tapped to look at them: the big picture plus that form's skins, with "x / N to unlock". Their skins can't be bought until the form is unlocked. Wearing a form's skin also plays that form.
- New consumable packs: snapgap_crystals_20 ($1.99) and snapgap_crystals_50 ($3.99), consumed after paying out. Each purchase token pays once (`crystal_tokens` is saved). They're shown in a row under the 4 packs.

## D131 — Share button; the owner's 3 line boxes saved (2026-12-03, owner)
- Game over: a round Share button next to Home. Text: "I ran {m} m in SnapGap. Beat that. I dare you." (or "New best: {m} m… You can't touch this.") plus the Play Store link (`Tuning.STORE_URL`, package com.varala07studios.snapgap; it works once published).
  - Android: the phone's own share menu, through an Intent made with JavaClassWrapper (no plugin).
  - PC / web: the text is copied to the clipboard.
  - Sharing a picture card is v2 (it needs a file provider).
- Friends: no friend data and no notifications in v1. "Your friend beat you" needs a leaderboard (Google Play Games, v2).
- The owner's 3 boxes for the game-over lines are saved as `art/ui/line_bubble.png`, `line_ribbon.png` and `line_plate.png` (cut from black with soft glow). The lines themselves get built next.

## D149 — Tips, one centre text, premium home pill, Mystery Orb, smooth movement, twin walls, SO CLOSE replay (2026-12-17, owner)
- **Tips** show only before the first obstacle. The first obstacle now comes after ~4 s (`FIRST_PIECE_M` 30 m, was 16 m). A tip fades out when an obstacle is less than 1 s away.
- **One centre text at a time.** A banner waits while a short message ("NICE!") shows. The tip waits for both. The orb card hides the others while it shows.
- **Home:** the "NEXT · Starpath" goal and the news bar are premium dark-glass pills with a thin gold edge (same family as the run tip). The goal bar has a soft moving shine.
- **MADNESS = the Mystery Orb** (no meter). It appears from 1,000 m, one every 260-340 m, on a coin spot. Touch it and a random effect starts; you don't know which one until you take it. Never the same effect twice in a row.
  - Good: GOLD RUSH (coins x3, every Perfect +5 coins, 10 s), SLOW-MO (time x0.7, 7 s), AUTO PERFECT (the Auto Hole power-up, 7 s).
  - Bad, each with a 3 s warning ("IN 3, 2, 1"): SWAPPED (the jump and snap buttons and their pictures trade places, 12 s), BLACKOUT (dark; only Gappi's light plus faint outlines of walls, hurdles and gaps, 15 s), UPSIDE DOWN (the whole world flips through flat, 15 s), SUPER SPEED (time x1.3 for 7 s, then eases back over 2.5 s).
  - Spare (built, not in the draw): MIRROR RUN (the world turns left-right, 10 s). Words in a flipped world stay readable.
  - After a bad effect: "BACK TO NORMAL". A crash ends the effect.
  - Slow-mo and Super Speed change game time, so every jump keeps the same shape (fair).
  - Pictures: the owner's orbs. `orb_mystery`, `orb_goldrush`, `orb_swapped`, `orb_blackout`, `orb_upside` and `orb_speed` are cut out cleanly. `orb_slowmo` (green) and `orb_mirror` (pink) are temporary colour changes of the blue crystal. Originals are in `art_source/orb/`.
  - All numbers are in `tuning.gd` (`ORB_*`, `BLACKOUT_*`).
- **Smooth movement:** the game steps 120 times a second, but the screen draws at its own rate. Gappi and the camera are now drawn between the last two steps. Measured at 90 fps, the frame-to-frame movement varied 0.063-0.147 m before (stutter) and 0.084-0.098 m after. F3 dev line shows fps.
- **Walls side by side:** a wall that already has its hole no longer blocks the next wall. Tap SNAP twice quickly for two walls in a row, with the normal short recharge.
- **SO CLOSE replay:** the last 3 s of every run are kept. A crash just short of the record (within max(10 m, 8%), best ≥ 100 m) plays them before the card: normal speed, then slow motion for the last second, cinema bars, "SO CLOSE! / N m from your record". Tap to skip. A round replay button on the game-over card (top left, opposite Home) plays it any time.
- Checking tools: `--orb=NAME --orb-now` (start with that effect), `--skill=N` with `--shots`, `--replaytest` (record and replay in pictures).

## D150 — Orb count, calm zones, Instant Replay card, new pillar walls, new chunks (2026-12-17, owner)
- **Home NEXT line:** sits below the gold rings (not on the glow). A different real goal after every game (a random badge you have not finished, e.g. "Snap Chain 0/10 Perfects in a row"), never the same twice in a row. Hidden while a page (Settings, Store...) is open.
- **Mystery Orb count, for good and bad:** 3 = the "?" spins through the pictures ("Good or bad...?"), 2 = it shows what you got (good sound or bad sound), 1, then GO! and it starts. The count sits in its own ring on the card.
  - Times: good 10 s (Gold Rush, Slow-mo, Auto Perfect, Super Speed), bad 15 s (Swapped, Blackout, Upside Down); Mirror (spare) 12 s.
  - First orb (a taste) from 600 m, then from 1,000 m one every ~300 m (290-310). A power-up and an orb are never closer than 120 m.
  - Breathing room: the orb sits after the last obstacle of its piece, then ~3 s of calm while the count runs; ~1.5 s of calm where the effect ends.
  - Blackout: the light is Gappi's galaxy belly (a soft violet glow that breathes), reaching a little ahead.
  - Dev keys (dev build): **O** = the next orb effect right now (all of them in turn, spare too); **U** = start at 560 m (the first orb comes soon).
- **Instant Replay card** (owner's frame, `art/ui/replay_card.png`, originals in `art_source/replay_card/`): the last 3 s play inside its video window; in the slow-motion part the camera pushes in on Gappi ("SLOW MOTION x0.3"). SnapGap logo in the corner of the video. REC while it plays, CLIP at the end. Back / Play Again / Share (no fake Save). Tap the video to watch again; tap outside the card = back. The gems twinkle, a light runs round the video, gold dust drifts. The old cinema-bar overlay is kept (`draw_replay_overlay`, unused).
- **New pillar walls** (owner's 7 pictures, `art/world/pillar_*.png`, originals `art_source/walls_new/`): the base block stands on the running line, centred under the wall (both sides the same); the top and base keep their shape, the shaft stretches. Mixed per land: frost = sand/blue, vine, slime; purple = vine, slime, dark lava; tile = red brick, dark lava, sand. Lava walls = fire chain or dark lava; wood = wood and gold. Wide walls = a row of stone pillars. Glass, gold and drop walls keep their own look (they mean something). Old look: `Tuning.NEW_WALLS = false` or dev key **P**.
- Land check: every land section, every wall, both edges (with the side face), at 8 / 10 / 12 / 13 m/s: all on land (0 problems). The owner's planting code was not changed.
- **New chunks s300-s317** (`tools/make_chunks.py`, built from proven beats of the old sections plus new beats): Snap-Snap, Snap Train, Glass Beat, Spring Snap, Greed Ladder, Crumble Sprint, Fake Rest, Drop Duel, Long Gaps, Hurdle Rush, Sky Road, Wood and Lava, Galaxy Mix A-F. Tested with `--secsim`: share of passes without a crash, per autopilot skill (8 / 10.5 / 13 m/s together):

  | Chunk | Beginner | Average | Pro | Machine |
  |---|---|---|---|---|
  | s300_snap_snap | 100% | 100% | 100% | 100% |
  | s301_snap_train | 18% | 64% | 55% | 100% |
  | s302_glass_beat | 100% | 100% | 100% | 100% |
  | s303_spring_snap | 33% | 69% | 100% | 100% |
  | s304_greed_ladder | 62% | 100% | 100% | 100% |
  | s305_crumble_sprint | 0% | 0% | 92% | 100% |
  | s306_fake_rest | 73% | 95% | 100% | 100% |
  | s307_drop_duel | 55% | 73% | 100% | 100% |
  | s308_long_gaps | 91% | 100% | 100% | 100% |
  | s309_hurdle_rush | 84% | 92% | 100% | 100% |
  | s310_sky_road | 30% | 78% | 100% | 100% |
  | s311_wood_lava | 53% | 86% | 100% | 100% |
  | s312_galaxy_mix_a | 0% | 45% | 100% | 100% |
  | s313_galaxy_mix_b | 0% | 33% | 83% | 100% |
  | s314_galaxy_mix_c | 9% | 78% | 100% | 100% |
  | s315_galaxy_mix_d | 15% | 44% | 100% | 100% |
  | s316_galaxy_mix_e | 50% | 67% | 100% | 100% |
  | s317_galaxy_mix_f | 15% | 50% | 89% | 100% |
  - Beginner clears ~30% of them well, Average ~50-55%, Pro ~80%, Machine 100% (owner's aim: 30 / 50 / 65).
  - Difficulty (easy / medium / hard) comes from the Beginner numbers; each chunk starts at the first stage where all its pieces are known (springs 3, crumble / drop / wood 4, lava 6, air holes 3).
  - Beats from the "edge" sections are not reused: their jumps start past the edge and even the Machine falls there.
  - Re-running `tools/make_chunks.py` rebuilds them (then set difficulty / stage again from a new test).
- Checking tool: `godot --headless --path game -- --secsim=all|s3*|name --skill=N` plays each section on a loop at 8 / 10.5 / 13 m/s and prints passes and deaths.

## D151 — Sharp walls at speed, walls by place, ice rock, red orb, replay after the hit, still background (2026-12-17, owner)
- **Sharp at speed (most important):** the pillar pictures were ~3.4x bigger than on screen, so the game blended
  smaller copies (soft). Now: pillars resized to shaft 112 px (near screen size) + light sharpening; lossless import
  (their `.import` files are now in git); mipmap bias -0.5 (project setting) for crisper small pictures.
  Camera and every world picture (`wrect`) snap to whole REAL screen pixels (after the window stretch), so a picture
  sits on the same pixel grid each frame: no soft/sharp flicker while moving. Full-size cuts kept in `art_source/walls_new/cut_full/`.
- **Walls by place:** new pillars only on land (base 0, both borders on land, not over a pit, not in the sea).
  Bricks, bridges and the sea keep the old walls. Glass and gold walls keep their look.
- **Fire drop wall:** on land the falling wall is the fire pillar (base planted at both borders when it lands);
  elsewhere the old fire rock.
- **Wall looks come in slowly:** sand_blue + vine at the start, then slime 350 m, lava_dark 700, brick_lava 1050,
  wood_gold 1400 (newest shown more). From purple land on: each land's own mix. Loops every 7000 m.
- **Ice rock** (owner's picture, star mark removed) replaces the black crystal hurdle; `hurdle_black.png` kept.
- **Mystery Orb red** (`orb_mystery_red.png`; original kept) + red glow, chip and card while it spins.
  Orb card lower during the count (y 0.33, was 0.24).
- **Replay:** keeps recording 1.2 s after the hit (dizzy Gappi). The card waits until then. Slow motion from 1 s
  before the hit to 0.35 s after, then normal speed. Zoom-in only in the last 2 s of the video.
- **Still background:** hills, islands and sky no longer follow the camera zoom (speed, slow motion, close calls,
  restarts) or the shake. Placed as in the start view; only scroll sideways.
- **5% dimmer:** home picture, loading picture, in-game mushroom hills.
- Checking tool: `--shot-dt=X` (pictures every X s).

## D152 — HD set everywhere, flower-vine wood wall, fewer glass walls, Guide, pause on background (2026-12-17, owner)
- **Top quality on every screen (owner):** `game/art/world/hd/` holds big copies (~300 px per metre: sharp up to 4K)
  with the same names and shapes as `game/art/world/`. The game loads them on every screen, phones too
  (`art_hd()`; `--sd` = the old set, checking tool). Smaller screens use the sharp Lanczos mipmaps.
  - In hd/: all pillar walls (full cuts), ice rock, coins, crystal / thorn / egg / black hurdles, power-ups,
    old stone / lava / wood walls (`SNAPGAP_OUT=... SNAPGAP_PX=300 python3 tools/make_world.py`), and the
    blackout / gold rush / mystery (red) orbs from `art_source/orb/`.
  - Not bigger yet (the source art is already at its full size): ground, jelly, log, springs, holes, bricks,
    the swapped / speed / upside orbs (their sources have a fake grey checker background). Gappi: 128 px per metre;
    a 256 px set needs the sprite, skin, form and crown tools re-run together (next step, carefully).
- **Wood wall = flower-vine pillar** (owner's picture, `pillar_vine_bloom`); the old wood_gold pillar is kept but not used.
- **Fewer glass walls on land:** glass groups 0.35 (was 1.0); from stage 2, about half the glass walls standing on
  land in sections become normal walls (same place and width).
- **Guide** (Settings, 4th tab): one card per wall, obstacle, pick-up, power-up and the orb: picture, group,
  how it works, a small story. Ids `guide_<group>_<name>`; text in `GUIDE` (main.gd).
- **Pause:** also on Android's "app in background" (home, recent apps); the notification bar already paused.
- **Replay:** 4.5 s before the crash (was 3.0).
- **Not dimmed:** home and loading pictures back to normal (owner did not ask); the in-game hills stay 5% dimmer.
- Android version code 4, name 1.0.2 (Play needs a higher code for each upload; code 2 was already used).
- D158: code 4 was used by the owner's upload of 2026-12-17, so now code 5, name 1.0.3.
- **Wide wall = one wider pillar** (owner): no more row of 2+ pillars. The left and right sides keep their
  shape; the middle of the stone repeats, mirrored each time so no join shows. Any look can be wide now.
  `WIDE_ONE_PILLAR = false` brings back the row.

## D153 — Quick pause, screen control without buttons, Snap-Snap gap, fewer vines on purple (2026-12-18, owner)
- **Quick pause (Android):** Android tells the game nothing when the notification bar comes down, and tells it
  late for recent apps. Now, while you play, the game asks Android 10 times a second "does my window still
  have the focus?" (`android_focus_check`); no = pause at once. Home / focus-out events still pause too.
- **Controls:** screen control (left half = jump, right half = snap) stays the default. With it, no buttons
  show in play, and the "Buttons" (move / size) row shows only when Two buttons is chosen in Settings.
- **Mystery Orb:** Upside Down and Mirror Run are set aside (`ORB_SPARE`; code kept, dev key O still shows
  them). A better new effect later.
- **Guide:** the Gap card is gone; the Wide Wall card says "One wide tower".
- **Snap-Snap gap:** walls that touched (s300, s301, s306) now have a small gap you can see (0.35 m), so they
  read as 2 walls: still snap, snap. `tools/make_chunks.py` uses the same gap.
- **Purple land:** the vine pillar is rare there (1 in 10 stone walls); the wood wall there is the old wood
  picture 3 times in 4 (`PILLAR_POOL`).
- **Dev key Z** (editor only): start at the next land: frost 0, purple 1,800, tile 3,600, sea 5,000, loop 7,000
  (it still used the old 2,000 / 4,000).
- **Bot test tool:** `godot --headless --fixed-fps 120 --path game -- --batch --runs=30 --skill=3 --ts=1 --cap=8000
  [--fixspeed=12] --why` (full speed, exact; `--why` prints each crash with land, speed and section).
- **Bot runs (2026-12-18, nothing changed by them):** 30 runs per level at the real game speed:
  BEGINNER median 162 m, AVERAGE 314, GOOD 616, PRO 1,274, ACE 1,518, MACHINE 1,580 (best 3,299).
  2,000 m+: PRO 5/30, ACE 7/30, MACHINE 10/30. Most crashes of PRO / ACE / MACHINE (19, 26, 28 of 30) are in the
  "edge" sections s200-s215 (jumps from the very edge, crumbling bricks): even the perfect bot falls there.
  Fixed speeds (15 runs, MACHINE median): 8 m/s 434 m, 9: 744, 10: 1,079, 12: 1,805, 14: 1,122, 16: 354.
  Slow speeds are hard too: some jumps need speed. Owner decides what to change (speed later).

## D154 — Hole floors, sea path up at land height, 1,500 m surprise (2026-12-18, owner)
- **Hole floors:** speed, stage and wall type all cut the hole time, and together they went down to ~0.05 s
  late in a run. Now a hole is never shorter than: stone 0.25 s, lava / vine 0.15 s of early throw
  (`Tuning.HOLE_FLOOR_S`). Early in a run the holes are longer anyway (no change). Speed is not touched.
- **Sea:** the sea chunks (s130-s149) are lifted 1 m: the platforms are at land height, high above the water,
  so the path never mixes with the water colour. Fixed with it: a platform at land height over the sea now
  holds you (it counted as "no ground"); glass walls at sea stay glass.
- **Sea chunks a little better (not easier):** 7 jump marks sat just past the end of their platform (a jump
  from thin air: even the perfect bot fell). They are now on the platform; in s141 and s147 the platform is
  0.8 m longer instead. The perfect bot now passes every sea chunk.
- **1,500 m surprise (once):** the first run past 1,500 m ends with a card: header "SURPRISE - 1,500 m CLUB",
  one random statement (`Tuning.CLUB_LINES`), and a gift: +2 gold cells (+2 s) on Magnet, Double Score and
  Auto Hole, for good (shown gold in the Store: "1,500 m gift"). Saved as `club_gift`.
- **Bot runs after D154** (30 runs per level, real game speed; before -> after, median):
  BEGINNER 162 -> 177 m, AVERAGE 314 -> 335, GOOD 616 -> 1,012, PRO 1,274 -> 1,287, ACE 1,518 -> 1,522,
  MACHINE 1,580 -> 1,495. 2,000 m+: GOOD 0 -> 1, PRO 5 -> 7, ACE 7 -> 9, MACHINE 10 -> 4 (of 30).
  The edge sections s200-s215 still end most PRO / ACE / MACHINE runs (18, 29, 26 of 30): the next wall.

## D155 — Edge chunks made possible (2026-12-18, owner)
- The 20 "edge" chunks (s200-s219) had their jump mark 0.44-0.52 m past the edge: Gappi's whole body was
  already over the gap when the jump should start. Even the perfect bot never passed one (0%), and they ended
  most good runs at 1,000-2,000 m. Now each gap starts 0.15 m after the jump mark (the gap is 0.6-0.7 m shorter
  at its start; the landing side is the same). You still jump right at the edge.
- Tested on their own (each chunk on a loop at 8 / 10.5 / 13 m/s): PRO 0% -> 67% clean, MACHINE 0% -> 100%.
- **Bot runs after D155** (30 full games per level, real game speed, cap 8,000 m; median / best / past 2,000 m):
  BEGINNER 146 / 759 / 0, AVERAGE 236 / 1,368 / 0, GOOD 569 / 1,946 / 0, PRO 1,460 / 5,440 / 11,
  ACE 4,989 / 8,000 / 27, MACHINE 4,618 / 8,000 / 25 (before D155: ACE 1,522, MACHINE 1,495 median).
  Sea chunks on their own (8 / 10.5 / 13 m/s), clean passes: 10%, 31%, 61%, 84%, 97%, 95% (BEGINNER..MACHINE).
  Fixed speed 15-16 m/s from the start: every level ends by ~400 m (in a real run 16 m/s comes only after 4,500 m).

## D156 (2026-12-18): dev land key Z remembers the land
- Owner: after a death, the next run starts in the same Z land (frost / purple 1,800 / tile 3,600 / sea 5,000 / loop 7,000) until Z is pressed again. Z back to 0 m = normal runs. Dev only (`dev_ok()`), players never see it. Change: `begin()` in main.gd.

## D157 (2026-12-18): game-over lines, 6 fixed (owner OK)
- "You've done twice this" -> "You've run twice this far. Remember?"; "Today is a record day." -> "Make today a record day.";
  "You're close. I can feel it." -> "Every run gets sharper."; "Your record is within reach. Go." -> "Your record won't beat itself.";
  "The galaxy is shaking." -> "Even the stars stopped to watch."; "Gappi is pretending he didn't see that." -> "Gappi saw nothing. Promise."
- Reasons: bad English, claims the game can't prove (close / record day), weak line, "he".

## D159 (2026-12-18): Perfect effects, 22 new game-over lines, music at land borders
- Combo trail (soft copies of Gappi at combo x3+): off in real runs (`Tuning.COMBO_TRAIL = false`); dev mode (F3) still shows it. Owner decides before the closed test.
- Perfect sparkle: only at 10, 20, 30... Perfects in a row, 0.3 s (`PERFECT_SPARKLE_EVERY`, `PERFECT_SPARKLE_S`), plus a short gold orbit (1.2 s, `PERFECT_ORBIT_S`). The full 2.5 s gold orbit stays for a new best and other crystals; the 5-Perfects crystal has no orbit now.
- 22 owner-picked game-over lines added to `lines.gd` (marked "D159 owner picks").
- Music: the new land's music now starts right at the land border, even during a Gauntlet / Madness (before, their music held on until they ended: 200-400 m late). Play again / Home: the music change takes 0.3 s (`MUSIC_FADE_QUICK_S`), in a run the smooth 1.4 s blend stays. Checked with a test script: purple music at 1,800 m during a Gauntlet; restart blend 0.3 s.

## D160 (2026-12-19): music fades, speed curve, Gapster colours
- Music (owner): no fast changes. Every change is a slow 3.5 s crossfade (`MUSIC_FADE_S`, `MUSIC_FADE_QUICK_S`):
  song 1 -> 2 -> 3 in a run, Play again, Home, and back to song 1. Song 1 is not restarted each run: it goes on
  looping (`MUSIC_FRESH_RUN = false`; dev key I still switches). Checked with a test script.
- Speed (owner): 12 m/s at 450 m, 13 at 800, 14 at 1,500, 15 at 3,000, 16 at 5,000; the start (7 -> 8 -> 10.5 at 90 m)
  is the same. Old curve kept as `SPEED_KNOTS_D148`.
- New HD Gapster from the owner's 13 pictures: tested in the game (`gapster_v2`, dev key V, `tools/make_gapster_test.py`).
  Owner: the old one is better. Dropped (files still there until the owner says delete).
- Old Gapster colour fix, preview only: `tools/fur_even_skin.py` finds the fur on the teal frame and moves every
  skin's fur to the colour of its home picture (no pale / white fur, jump_1 was paler than the run in every skin).
  Crown, eyes, belly, pink ears / nose / paws untouched.
- The fur_even_skin preview was checked at 4-6x zoom: it made hard white specks (head, muzzle, hands) and tinted the
  galaxy centre on lime / coral. Not used. New way, owner: one area at a time per picture, natural, no sharpening:
  `tools/fur_fix_areas.py` + `tools/fur_fix_areas.json` (areas in teal-frame pixels; kinds: fur, blush; keep areas).
  Done so far: dizzy (dazed / crush_2 / crush_3 share it): cheeks soft blush in each skin's own blush colour,
  muzzle + forehead a little less white (still a bit lighter, like real fur), hands softer. Snow keeps white fur.
  Preview: `docs/art_refs/gapster/dizzy_white_fix.png`. Not in the game yet.
- **Bot runs after the D160 speed** (30 full games per level, cap 8,000 m; median / best / past 2,000 m; D155 median before):
  BEGINNER 208 / 729 / 0 (146), AVERAGE 290 / 1,365 / 0 (236), GOOD 1,027 / 2,220 / 1 (569), PRO 2,203 / 4,602 / 19 (1,460),
  ACE 4,014 / 8,000 / 25 (4,989), MACHINE 4,173 / 6,953 / 25 (4,618). Slower middle = longer runs for normal players.
- Owner (D160): no pink / white blush on the cheeks: plain fur. New area kinds: `cover` (cheek -> the colour of the
  fur right around it, its own light and shade kept, only part of the way darker) and `mark` (white cut marks filled in
  from the fur around: run_8 arm, jump_1 behind the head, win pose ear). All 16 different Gapster pictures have their
  areas now (ear top, back arm / shoulder, front hand, belly side, foot, cheeks, muzzle). Checked at 2x and 6-8x in
  every colour. Bug found and fixed on the way: a second cheek undid the first cheek's colour.

## D161 (2026-12-19): skin perks, Gaplord powers + his own pictures, HD upscaler
- Skin perks (owner list, `Tuning.SKIN_PERKS` + `SKIN_PERK_LINES`, shown first on the skin card):
  Pink: run starts with Auto Hole (15 s). Lilac: first Mystery Orb of a run is always good. Cream: x2 coins for the
  first 300 m. Peach: Combo Guard (one slip won't break the combo) + 1 coin per Perfect. Gold: every 10th coin is a
  gold coin worth 5, gold coin trail, run starts with Magnet (15 s). Berry: power-ups about 20% more often.
  Plum: 2 of 3 orbs good, never the worst one, bad effects 10% shorter. Snow: first 2 power-ups are Shields (you still
  grab them). Shadow: Auto Hole 20% longer + every run starts with 30 s Auto Hole. Coral: Magnet 10% longer.
  Lime: Double Score 10% longer. Words sell the perk in % (no seconds, nothing that sounds weak).
- Gaplord powers (`FORM_*` in tuning): Royal Shield (bigger, brighter, covers ears and back), Gap Sense (+0.3 s on
  every hole), +2 power-up cells, Orb Luck (70% good orbs = 20% more), Crown Aura (bad orb effects 20% shorter).
  Bot, GOOD skill, 100 runs, cap 8,000 m: Gaplord median 862 m / avg 856, normal Gappi 721 / 784.
- Gaplord's own run pictures (no Gaplord skins yet): `tools/make_gaplord_frames.py` cuts the owner's sheets
  (`art_source/gaplord_hd/orig/`) into `game/art/gappi/gaplord/` (ART_PPM 256, same eye size as Gapster).
  Run order of his sheet: `RUN_ORDER_LORD` (long step, mid, tucked, mid). Stuck cut inside the walls; hit without
  wall / burst; dizzy pictures keep their own stars (the game's spinning stars are off for those).
- HD for 2K / 4K: `tools/hd_upscale.py` (Real-ESRGAN, open source, run in the cloud; needs torch + spandrel, not in
  the game). Model `RealESRGAN_x4plus` keeps the fur; the anime model looked painted. Preview sets in
  `art_source/hd_preview/` (Gapster 2K, Gaplord 4K). Not in the game until the owner says OK.

- **D161 part 2 (owner yes):** Gapster white-spot fix in the game, all 7 colours (`tools/apply_white_fix.py`; before:
  `art_source/gapster_before_white_fix/`). Then HD: Gapster 2K, every colour (art_ppm 256, `tools/hd_upscale.py`,
  small set kept in `art_source/gapster_small_d161/`); Gaplord 4K (art_ppm 512; 256 set in `art_source/gaplord_256/`).
  Upscaler leaves a pale rim: the tool pulls the edge in 1 px. Test Gapster v2 deleted from the game with its dev key V.
- Gold (owner): no big lucky coin. Now 1.5x coins on every coin (half coins carried to the next) + Magnet at the start
  + the gold coin trail. (`lucky_every` code still works if wanted later.)
- Perk words (owner's own headings and lines): `SKIN_PERK_LINES` / `FORM_POWER_LINES` are [heading, line]; the store
  card shows a gold heading and the line under it; the picture gets smaller when the lines need the room (Gaplord 4).
  One word fix: Plum "2 out of every 3" -> "a 2 in 3 chance" (it is a chance per orb, not a fixed count).
- Gappi voice previews (NOT in the game yet, owner listens first): version 1 `tools/make_gappi_voice.py`
  (`docs/sound_previews/`), version 2 `tools/make_gappi_voice_v2.py` (`docs/sound_previews/v2/`): softer, breathy, real
  overtones, no own thump / stars. Measured against the game's sounds: hit v1 fought `bonk` 58%, happy v1 fought
  `new_best` 32%; v2 0%. If the owner says yes, the moments are: hit 0.07 s after `bonk`; dizzy 1.65 s after the crash
  (after the game-over line's ticks); fall 0.02 s, with `fall` 4 dB softer so the two do not crackle; surprise 0.34 s
  after `pass` (CLOSE!); happy 0.56 s after `new_best`, same key (G). Volumes: `VOICE_DB` in the tool.

## D162 (2026-12-25): previews only, waiting for the owner's pick (nothing in the game yet)
- Hole on the new pillar walls: the ring was a flat oval, 0.12 m wider than the wall, with the wall's corners showing
  around it. Two fitted versions (`docs/art_refs/holes/walls_now_A_B.png`): A soft portal bent to the wall's width,
  B the wall snapped open from side to side. Code ready as `docs/art_refs/holes/hole_fit_test.patch` (`hole_style` 1 / 2).
  Drawing only: the real hole size and the hit test do not change.
- Glass: new clear picture + clean blue side (`tools/make_glass_v2.py`, `glass_new` in the same patch), still about 90% solid.
- Sounds (`tools/make_sound_previews_v3.py` -> `docs/sound_previews/v3/`): Gappi voice 3 (A soft, B with a faint crystal
  ring), glass break, glass hole, badge reveal (climbs and blooms at 0.44 s, when the badge has popped in, then the tier sound).
- Song change on Play again: Midnight 135, Glass Bell 120, Meridian 124 bpm: today both drums run together for 3.5 s.
  New: the old song keeps the muffle from the crash card and melts away (3.2 s, equal power), song 1 starts at its own
  quiet opening (0-12 s, no big drums). Songs 1 and 2 are in D minor, 3 in D. Same way for the land borders.
- "Surprise" (owner): it is the badge reveal, not a Gappi sound.

## D163 (2026-12-25): fitted holes, glass for speed, calm ground, soft song change, replay with sound
- Holes (owner): Gappi = A soft portal, Gapster = B snapped open (Gaplord uses B too until the owner says otherwise). `hole_look()`,
  `draw_hole_fit`, `draw_hole_cut`. Drawing only: hole size and hits are the same. A wide wall keeps Gappi's tunnel.
- Why the eyes water (measured on recorded play): at 13 m/s everything jumps ~17 px per frame at 720p, ~25 px at 1080p. On a 60 Hz
  screen the eye smears that much, so no picture size (HD, 2K, 4K) can look sharp in motion. Frame timing is even
  (0.07 px error) and the ground does not flicker (0.08 of 255): not the cause. The rock strip had 10x the fine detail of the sky.
  Done: calm ground copies (`tools/make_calm_ground.py`, `calm_k()`: fade in 8 -> 12 m/s), bright top 13% softer, the zoom rests
  between steps (it crept every frame). Dev key X: off / on. Left: 120 Hz on phones that have it halves the smear (needs a phone test).
- Glass: only big shapes (`tools/make_glass_v3.py`) + a band of light that slides down as you come close. Old: `art_source/before_d163/`.
- Songs: another song starts at its own quiet opening and grows; the old one melts away (own low-pass per song, equal power).
  Same at land borders, Play again and Home. After MADNESS the song goes on from where it was.
- Replay video: plays its own sounds at the right moments (lower in slow motion) and keeps the run's song (it jumped to song 1).
- New short sounds (`tools/make_sounds_d163.py`): measured 4-5 sounds a second, a hole is passed ~0.25 s after opening, the card
  lands 0.65 s after a crash. Glass hole 0.17 s, voices 0.2-0.34 s, glass break 0.5 s, surprise badge 0.53 s (pulled into a hole
  backwards, silence, POP as the badge lands, then its own sound). Gappi soft voice, Gapster / Gaplord with a crystal ring.
  OFF for players until the owner says yes: dev key V, or `NEW_SOUNDS` in tuning.gd.
- Next: share the replay as a real video file with sound + link (Android, web, iPhone each need their own way; see TODO).

## D164 (2026-12-25): sharp ground back, power-ups away from walls
- Owner: the calm ground made the speed feel slower. Off again (`calm_on = false`; dev key X still shows it). The sharp ground and
  the old zoom are back.
- Laptop clarity test: window 960x540, 1366x768 and 1080p, picture setting (mipmap bias -0.5 vs 0): no difference. Movement timing
  is even. Most likely: laptop screens run at 60 Hz (phones often 90-120 Hz = half the smear), the game run from the editor drops
  frames, and a big screen fills more of the eye. Owner to check F3 (fps) on laptop vs phone.
- Power-ups: never in or within 1 m after a wall (`near_wall`). Test, 12 long tracks: before 1 of 29 at a wall, now 0 of 29.
- Coin rows: 138 checked, 10 uneven (7%): where two track pieces meet, or a 3-coin row ending at a wall. Not changed yet.

## D165 (2026-12-25): laptop smoothness test tools (dev only)
- F3 now also shows a frame graph (3 s, one bar a frame: red = a late frame = a jerk), the screen's Hz, vsync, window / full
  screen and the graphics driver. F11 = real full screen, F10 = try each vsync way. Known Godot + Windows issue: in a window,
  frame timing is often uneven; full screen or the ANGLE driver (Direct3D) is often smoother on laptop graphics.
  Owner tests on the laptop; the setting that gives no red bars becomes the default.

## D166 (2026-12-25): camera steps (dev key F9), research
- Owner's laptop test: frame timing fine (red bars only 1-2 s at the start). So the blur is the screen: a 60 Hz screen holds
  each picture 16.7 ms and the eye smears it (sample-and-hold; only more Hz or a smaller step per frame helps).
- Found in our game: the camera rounds to whole pixels (D151), so at a true step of 17.4 px it moves 17, 18, 18, 17...: an
  uneven rhythm on top of the blur. Measured (1080p, 60 fps): now 24 / 25 real px mixed; smooth = 26.4 every frame;
  even steps = 27 every frame (the zoom breathes by at most 3.5%). F9 switches (`cam_mode`, default `Tuning.CAM_MODE` = 0).
  Owner picks after testing on laptop and phone.

## D167 (2026-12-25): owner's zoom idea (preview, off)
- `Tuning.ZOOM_STEPS` (empty = off): e.g. [[1500, 0.05], [2500, 0.05]] = the view 5% wider at 1,500 m and 5% more at 2,500 m,
  each eased over `ZOOM_STEP_M` (100 m). Preview video of the 4 ways at 2,600 m (~14 m/s): `docs/previews_d167/camera_modes_14ms.mp4`.

## D168 (2026-12-25): the world no longer steps up and down
- Owner: "the back is moving up and down". Measured, 50 s of fast play: the ground line (and walls, Gappi) stepped 1 px up / down
  109 times (41 px in all) against the still background: the speed zoom moved it. Now the ground line is fixed on screen
  (same line as the background's): 0 steps. The zoom still changes the size of things, smoothly, around the ground.

## D169 (2026-12-25): wide-wall hole for Gappi, no grass strip on pillar bases
- Gappi, wide wall: the old way (entry ring, hollow tunnel, exit ring); the two rings now fit the wall's ends, and the tunnel
  has soft violet light on its roof and floor and small sparkles drifting through it (`tunnel_light`).
- Gapster / Gaplord, wide wall: unchanged (the flat snapped-open one from D163).
- New pillars: no grass strip over their own stone base (it showed as a pale box). Walls without a pillar keep it. Planting
  depth (WALL_PLANT_M) unchanged.

## D170 (2026-12-25): Gappi's wide hole, preview (not in the game yet)
- Owner: no true ovals; both ends keep the small walls' own ring; the link must not be a flat box, no line, no black; same glow.
- Preview `docs/previews_d170/` (code: `preview_code.patch`): the rings are as wide as a small wall's ring and clear inside; the glow
  flows between them with a soft waist and melts into the stone. A = streams of blue / pink light, B = glow at the edges, deep
  violet middle. Gapster's wide hole is not touched. Drawing only: hole size and hits are the same.
- D170, round 2 (owner: no flowing glow, connect it like Gapster): `gappi_wide_link_1_to_4.png`. Both ends = the small walls' ring; the
  link = Gapster's look: 1 broken bright edge on top + glow at the bottom, 2 smooth edge, 3 broken edge above and below, 4 one
  opening with the rings standing in it. Code: `draw_cut_link` in `preview_code.patch` (`pv_c` 11..14). Not in the game yet.
- D170, round 3 (owner: two rings + a rectangle do not connect, it looks like a container): ONE hole, the small wall's hole stretched. Its
  left half hugs the wall's left edge (entry), its right half the right edge (exit), one dark inside, no ring edges in the middle.
  `gappi_wide_one_hole_1_to_3.png`: 1 thin soft light between, 2 the middle's edge broken like Gapster, 3 a little narrower in the
  middle. Code: `draw_one_hole` in `preview_code.patch` (`pv_c` 21..23). Not in the game yet.
- **D170 final (owner, in the game):** Gappi's wide wall = two holes, each fitted to its end of the wall, joined by plain black space.
  The violet light / lines from D169 are removed. No glow, no box, no single stretched hole. Gapster unchanged.

## D171 (2026-12-25): Gapster's air holes have a straight bottom
- Owner: he runs inside the wall, so the floor of the hole is straight with the soft glow, in the air too (it was a broken edge).
  Small and wide walls. Top edge, size and Gappi's holes unchanged. Gaplord uses the same look.

## D172 (2026-12-25): sounds, round 4: real recordings (preview, not in the game)
- Owner: the code-made sounds are not premium; search a library; the surprise must be unique; test in real runs.
- Source: recorded CC0 sounds (Kenney "Impact" + "Interface Sounds", Wyzowl SFX Kit), only the used files, with licence notes, in
  `art_source/sounds_cc0/`. Built by `tools/make_sounds_d172.py` (`--game` writes them into the game). The computer voice of Gappi is
  dropped: his reactions are soft bubbly toy sounds (hit 0.20 s, dizzy 0.30, fall 0.28, happy 0.42), glass hole 0.15, glass break 0.62.
- Surprise badge, 3 ideas, all land at 0.44 s when the badge has popped in: 1 galaxy hole (pulled in, silence, POP, glitter),
  2 treasure box (click click click, latch, opens and shines), 3 heartbeat (dum-dum, silence, party popper).
- Tested on one recorded run + one badge card with the exact frame of every sound: `docs/previews_d172/` (old and new on the same
  picture). Covered by other sounds: 0-5%. Found: today's game peaks at 1.22 (over 1.0 = crackle) when Perfect + New Best play
  together; a limiter on the master bus would fix it (ask the owner).

## D173 (2026-12-25): the whole sound set + the DJ song change, TEST on editor key 2 (off for players)
- Owner: natural, clear, sharp, unique sounds for Gappi (hit, gap, dizzy), badges and celebrations; twist the existing ones to premium
  too; a pleasant change between songs (slow down, drop, rise); after a crash the song starts slow, not with quick drums.
- Key 2 = old / new, any time (home, run, card). The old "key 2 = stage 2" is now Shift+2. Only in the editor; the test files
  (`game/sound/test/`) are left out of every export. Players hear no change.
- Sounds: `tools/make_sounds_d173.py`, 50 sounds + 2 for the song change, cut from free CC0 packs, no code-made tones. One family: plucked
  string + glass + steel drum + wood + a snap. All tuned to D (songs 1-3; only D E G A, so minor and major both fit); Madness and Sunny:
  the sounds move to the song's key. Stereo, shorter than the old ones, same loudness as the old one they replace. Hits have more middle:
  on a phone speaker the old bonk, crush, snap and landing were almost gone (6 to 13 dB more now).
- Surprise badge: the game's own move: pulled backwards into a gap, a breath of nothing, SNAP, it opens (0.44 s = the badge has popped in).
- Songs (`dj_update` in main.gd): new land = the old song slows like a record and sinks, the new one starts slow in its own calm
  build-up, a soft rise, its beat drops ~5 s after the border. Crash = slows and sinks (1.5 s), then song 1's calm opening under the card.
  Play again = song 1's build-up from 55% speed to normal in 2 s, the beat ~4.5 s in; it has two build-ups, they take turns.
  Madness = spins up, bursts in. Extra life = the run's song winds up again. From Home: song 1 just goes on.
- With the test on, a limiter on the master keeps the peak at -0.5 dB (no crackle when Perfect + New Best play together).
- Checked: 27 interface checks, music test, key 2 in 12 situations, recorded runs. Claude measures sound but cannot hear it: the owner decides.
- Preview: `docs/previews_d173/` (1 = every sound now / new, 2 = the song changes in a real run). Tool: `-- --soundshow=retry|land2|land3|madness`.
- **Owner's answer (2026-12-25): NO, worse than the old ones. The OLD sounds stay** (and the old song change). Key 2 stays off; nothing for players changed.

## D174 (2026-12-25): key V only: Gappi's fall and dizzy louder (test, players hear no change)
- Owner heard only the hit with key V. Measured: all played, but his fall was 11 dB under the game's fall sound and dizzy was very quiet.
  Now: fall -9 -> -2 dB and the game's fall 6 dB softer; dizzy -13 -> -4 dB. Hit unchanged. Same sound files (try 3). Waiting for the owner.

## D175 (2026-12-25): surprise badge sounds: the old ones, improved (preview only, not in the game)
- Checked: key V's extra "pop" (D163) starts late and is weaker than the old badge sounds. Owner asked for a better version.
- `tools/make_badges_d175.py` -> `docs/sound_previews/v5/`: the same old files and tunes; big chord as the badge has popped in (~0.44 s), soft deep
  body + sparkle on it, stereo width, small room, shorter tail. Rare gets a small climb first, Funny ends on a tiny second "boing". Same loudness.
- Video, old then better: `docs/previews_d175/`. Waiting for the owner.

## D176 (2026-12-25): completely new surprise badge sounds (preview only, not in the game)
- `tools/make_badges_d176.py` -> `docs/sound_previews/v6/`: bells, harp, soft choir, soft deep drum, big hall, in C. A rise while the badge pops in, the
  big chord exactly when it is there (0.44 s), then a small tune of its own. Rare: harp ripple, two bells answer. Epic: fast harp glide, climbing
  bells. Legendary: three hero steps (A flat, B flat, C), bells rain down. Funny: tip-toe, slide up, pop, giggle. Same loudness as the old ones.
- Video, old / better (D175) / new: `docs/previews_d176/`. Waiting for the owner: 1 old, 2 better or 3 new (can differ per badge).

## D177 (2026-12-25): sounds, the owner's final pick (in the game, for players)
- ON: Gappi's own hit, dizzy and fall (the key V ones, D174 volumes; `GAPPI_SOUNDS` in tuning.gd; Gapster / Gaplord use their deeper ones).
- Surprise badges: "2 better" (D175) for Rare, Epic, Legendary, Funny. The old files are kept in `art_source/sound_old/`. Common: unchanged.
- Everything else stays OLD: all other sounds and the song change. Off: happy, the 2 glass sounds (key V), the extra badge pop, all of key 2 (D173), D176.

## D178 (2026-12-25): unused sounds archived
- Owner: put everything that is off in the archive. Moved to `archive/sounds/` (list in its README): the 5 unused game sounds, the key 2 set, all
  sound previews, preview videos (D172-D176) and their tools. Older notes name the old places (`docs/sound_previews/`, `docs/previews_d17x/`).
- The test keys V and 2 are out of the game (code kept as a patch there); key 2 = stage 2 again. What players hear is the same as D177.

## D179 (2026-12-25): Share sends the replay as a real video (the owner's card as the template)
- Before: Share sent only a text + link. Now: the Instant Replay card (owner's frame, unchanged) with the replay in its window, 720 x 1280 (9:16: WhatsApp
  status, Instagram stories / reels), 30 pictures a second, ~10 s, with the sounds and the run's own song (also when the player has the sound off).
  Both Share buttons (replay card + Game Over) do it. "Making your video..." with a bar and Cancel.
- In the video the three button pictures cannot be pressed, so they say CAN YOU / BEAT ME? / PLAY FREE; the bottom line says "SnapGap: Galaxy Bunny Run ·
  Google Play". The dare + the real link go along as the message text, and are copied (some apps, like Instagram, drop the text: paste it).
- `scripts/share_video.gd` draws the card again in its own view, frame by frame (not a screen recording: always the same size and smooth), and mixes the sound.
  Android: `addons/snapgap_video` (our own small add-on; source + `build.sh` in `tools/android_video`): the phone's own encoder makes the mp4, then the
  phone's share menu. No new permission; the file stays in the app's own folder (one file, replaced each time). If a phone cannot: the text as before.
- PC in the Godot editor: Share makes the same video as an .avi and opens its folder (test only). Web builds: still the text (next step).
- Replay window: never shows below the drawn world (a grey strip showed when Gappi fell).
- Test: `-- --videotest=FOLDER [--start-m=1850]`. Example: `docs/previews_d179/`. NOT yet tested on a real phone.

## D180 (2026-12-25): the shared video has its own card (owner's new template + 14 dares)
- The owner's template (`art_source/share_card/`, small grey star removed, window cut open: `tools/make_share_card.py` -> `art/ui/share_card.png`). Only for
  sharing: the Instant Replay card in the game is unchanged. Drawn by `scripts/share_card.gd` at the video's own size, so the text is sharp.
- Ribbon = the heading, under it the dare. 14 pairs in `scripts/lines.gd` (`SHARE`), chosen by the run (new best, almost, long from 1,000 m, short, normal, any),
  never the same twice in a row. Rules: you talk to a friend, at most ~16 letters, nothing the game cannot know about the friend.
- One number only (owner: no personal best line): the run; a weak run (under 35% of the best) shows MY BEST instead. YOUR TURN stamp; gold plate CAN YOU BEAT IT?
- The round frame shows the player's own character and skin from our big pictures, all inside the circle: cheering (new best), running (long), dizzy (almost / short), else
  standing. The video is closer to Gappi (`SHARE_ZOOM`); PERFECT / CLOSE words stay whole inside the window. No play sign (the apps add their own).
- Text style (owner: the round font looked bad): Cinzel in polished gold with a passing shine (heading, number), dark engraved letters on the gold plate,
  Montserrat in ivory for the lines. Both fonts OFL (`fonts/OFL.txt`).
- The message sent along says the same dare, the distance and the Play link. Test: `--videotest=FOLDER [--cards] [--wear=gapster_plum]`. Previews: `docs/previews_d180/`.

## D181 (2026-12-25): owner's picks, clean-up, web check
- Gold ring + sparkle: only at 10 and 30 Perfects in a row (`PERFECT_SPARKLE_AT`) and at a new best (was every 10). The copies of Gappi (`COMBO_TRAIL`) stay off. Tested: a
  streak of 61 showed it at 10 and 30 only. (The once-only gold skin unlock keeps its ring.)
- Camera: even steps for everyone (`CAM_MODE` = 2; F9 still compares in the editor). View width stays (`ZOOM_STEPS` empty).
- A limiter on the master (-0.5 dB): Perfect + New Best together no longer crackle.
- Coin rows: over 400 rows checked, none uneven: the old "7%" note is out of date, nothing changed.
- Clean-up: old studies, previews, backups, the sound lab and the coin lab moved to `archive/cleanup_d181/` (same folder names inside); tool paths follow. Kept: what the game
  and its tools need, the design papers, Gaplord's guide pictures. Older notes name the old places.
- Web check (CrazyGames + Poki builds, Chromium, computer + phone size): both build, start and play. **Sound: silent in the test browser** in Godot's default web sound mode
  ("sample"), the build from before D163 too. With `audio/general/default_playback_type.web=0` ("stream") the sound comes out (also the muffle and the limiter then work on the web).
  Risk of "stream": it can stutter on slow phones. Not changed yet: first the owner says if the live web version has sound.

## D182 (2026-12-25): itch.io version (play only) + web sound
- Owner: the itch version is only for playing. `play_only()` (portal "itch"): no ads and no ad buttons (as before), and now no Special Packs / Crystals tabs, no "+" on the coin and
  crystal chips. Coins, crystals, power-ups, skins and badges are earned by playing as always. On phones the first tap asks for full screen + landscape; on a computer itch has its button.
- Web sound: `audio/general/default_playback_type.web=0` ("stream") for all web builds (itch, CrazyGames, Poki). Measured in Chromium: loudest 0.70, was 0.00.
  To watch: stutter on slow phones.
- Ready file: `itch/SnapGap_itch.zip` (56 MB; how to upload: `itch/README.md`). Played in a frame like itch's, computer + phone size: starts, plays, sound, pause, saves,
  0 outside connections. Checking tool on the PC: `-- --portal=itch`.
- Each new zip adds ~56 MB to git for good: only put a new one in for a real update.

## D183 (2026-12-25): plain camera, no zoom in and out
- Owner: "literally zoom in and out", never seen in his old builds. The "even" camera (D181) breathed all the time: off (`CAM_MODE` 0, as before). The older camera also
  followed Gappi's speed: 18 swings of 2-7% in 90 s (breathers, shield, speed boosts, CLOSE!). Now it follows the distance only: a very slow widening over the first
  ~1 km (about 0.2% a second), never back in, no push-in at CLOSE!. Measured: 0 swings.

## D184 (2026-12-25): the tutorial teaches by touch; no arrows afterwards
- `scripts/touch_tutorial.gd` (`TOUCH_TUTORIAL`; false = the old one). 1st wall / 1st hurdle: the world stops at the right moment, the side to touch glows, a hand taps, TOUCH
  NOW!; it goes on when you touch, anywhere on that side (the other side does nothing). 2nd: the world only slows down, the same sign. 3rd: alone. A missed piece comes again like the 1st.
- Owner: no "wait", never too early. Measured at tutorial speed: a touch passes from 0.55 to 0.10 s before a wall and 0.25 to 0.10 s before a hurdle (shortest tap): the sign
  shows only then, and a touch before that is ignored for the 1st and 2nd piece.
- The bouncing arrows of the first 3 runs and the air-hole arrows are gone (owner: not right after the tutorial). So nothing explains the jump + hold + snap air holes now: watch
  if new players get stuck there.
- Tested: one hand, two buttons, wrong side, missed pieces; about 25 s in all. New itch zip (D183 + D184).
- Open: the 6 small brown dots when Gappi lands look like dirt on the ice: remove? (asked)

## D185 (2026-12-25): tutorial: no light on the sides, jump + hold + snap in the air added
- Owner: no glow / dark on the two halves: removed; the words say "anywhere on the right / left".
- New last part, twice: egg + wall like in the real game. Stop 1 at the take-off: TOUCH + HOLD!; stop 2 in the air: KEEP HOLDING on the left, TOUCH NOW! snap in the air on the
  right. 2nd time only slower. In these two the jump counts as held even if the finger lifts too soon. Measured windows: take-off 0.25 before .. 0.05 s after the spot, snap 0.30 ..
  0.08 s before the wall. The whole tutorial: ~35 s. Tested: all right, every 2nd piece missed, two buttons with the air snap missed. New itch zip.
- Zoom history (owner asked): D86 (2026-12-01, "everything looks small") made things bigger AND added an automatic zoom out with speed, against the owner's own "no camera zoom"
  rule. It is in every build since. D183 took the in and out away; left: a very slow widening (8.0 to ~9.6 m of view over a run). Waiting: lock it completely?

## D186 (2026-12-25): Android version for the closed test
- Code 5 (1.0.3) was uploaded on 2026-12-18, so now code 6, name 1.0.4. Ads stay on "test" for the closed test. The share-video add-on goes in by itself, but has never been
  built into an Android app yet: the owner tries it on the phone before uploading.

## D187 (2026-12-25): a small web version: 56 MB -> 8 MB at the start (test, not uploaded anywhere)
- Owner: try how small it can get for Poki (they want about 8 MB). `poki/` (README there). Start download 7.98 MB gzip / 6.86 MB brotli; the second part 15 MB comes while playing (~1 s after on a
  fast line), songs start at once, the rest at the next pause / card / home. If it never comes, the first part goes on alone.
- From where: a stripped Godot engine (39.5 -> 20.0 MB, 10.1 -> 4.9 zipped), songs 16.6 -> 4.4 MB, no extra-sharp wall set, stronger picture compression, unused pictures out. At Poki's screen size
  (1031 x 580) no difference to see next to the full game.
- Tested: every land, all pages, orbs, a crash with the first part only (0 script errors); Chromium computer + phone size: plays, sound. Not tested: Poki Inspector, real phones.
- Same content as the game. The Poki rules (packs, links, ads) are not in it yet: list in `poki/README.md`; first ask Poki.
