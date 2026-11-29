# File index

Every file in the repo, what it covers, in 3–4 lines. Add a row when you add a file.

| Path | What it is |
| --- | --- |
| `README.md` | Entry point. Says what SnapGap is and where to start reading. Points to this index and the progress log. |
| `docs/PROGRESS.md` | Session-by-session log: done, analysed, in progress, not done, errors and how they were handled, open questions, next steps. Read this first when coming back. |
| `docs/DECISIONS.md` | Every design/tech choice with the options not taken and why (D01, D02…). Includes the two touch-control modes. Never delete entries; mark them replaced. |
| `docs/TIMING_CHAIN.md` | How speed drives hole time, crossing time, recharge, spacing, windows. Tables of computed values and the problems they reveal. Regenerate from `tools/chain_check.py`. |
| `docs/PACING.md` | Draft v1 run plan in phases A–D: basics, risk layer (coin bricks, up/down, jump holes), full mix, path-end sections. Breathers are speed dips. Includes skill tiers and jump-hole math. |
| `docs/TUTORIAL.md` | First-run-only tutorial: 3 hole walls, 3 hurdles, ~8 s rewind on each fail, then "YOU'RE READY!". Later runs start on a random seed. |
| `docs/FILE_INDEX.md` | This file. |
| `docs/design/v1.0_Base.md` | The original game design doc (12 parts, v1 base). Reference values only; we change them freely. Owner's patch notes table lives inside. |
| `docs/research/ALL_FINDINGS.md` | Study of Subway Surfers, Temple Run 2 and Cat Runner: speed models, difficulty tables, chunk scheduling, power-ups. For learning patterns only, not copying. |
| `docs/analysis/sample_review.md` | Review of the 2D HTML sample: ideas to keep, parts that break the GDD (drones, hearts, charges), and bugs found (two-finger release, frame-based judging, dt clamp). |
| `reference/hole-runner-sample/index.html` | Owner's earlier 2D canvas prototype "Hole Runner". Single file: platform layer, seeded runs, hole mechanic, shop. Kept as reference, not shipped. |
| `tools/chain_check.py` | Python calculator for all speed-linked numbers. Edit constants at the top, run `python3 tools/chain_check.py`, read the safety checks. Models the real shrink crush, prints each wall's survive window and tier, and when a jump hole can be passed. Will mirror the Godot config. |
| `.gitignore` | Keeps Godot's generated `.godot/` cache, `.import` files, exports and Python caches out of git. |
| `game/project.godot` | Godot 4.7 project settings: 1280×720 landscape, Compatibility renderer, 120 physics ticks, agile input flushing, mouse-as-touch for desktop testing, no Godot splash. |
| `game/scenes/main.tscn` | The only scene: one Node2D running `main.gd`. |
| `game/scripts/tuning.gd` | Every number the game plays by: speed curve, jump, hole, walls, breathers, stage table. Mirrors `tools/chain_check.py`; change numbers here. |
| `game/scripts/main.gd` | The whole prototype: input (two control modes, per-finger jump), runner physics, hole / jump hole / crush, collisions, stages, tutorial rewind, pause and layout editor, drawing and HUD. |
| `game/README.md` | How to open and run the project, controls, what is in this build, and what to test and report back. |
| `tools/sim.py` | Playtest bot. Reads `tuning.gd`, replays the game's exact 120 Hz rules for each piece (wall, hurdle, gap, air hole, bridge), tries every take-off and throw tick, and prints the windows in ms and coins collected. Run before shipping any tuning change. |
| `tools/air_matrix.py` | Air-hole physics matrix: for every flight phase at the wall (rising / top / falling) × throw timing (Early / Good / Perfect) × hole rule (A at click, B after the 0.12 s ripple, C fixed 0.12 s before contact) it shows pass / fail. Exact game physics. |
| `docs/analysis/air_hole_physics.md` | Saved output of `air_matrix.py` at 9 m/s (room 0.8 m and 0.45 m), for deciding when the air hole should open and take its height. |
| `tools/jump_table.py` | Jump chain in time AND metres: rise / top / fall for tap vs hold at 7.5–13 m/s, for the TIME model (current, like Subway) and a DISTANCE model (like Cat Runner), plus where to take off before an air wall (in metres) for hole rules A and B. |
| `docs/analysis/jump_chain.md` | Saved output of `jump_table.py`. |
| `tools/mario_jump.py` | Super Mario Bros. (NES) jump simulated frame by frame from the game's own data tables (SMBpedia, from the SMB1 disassembly), converted to SnapGap units (16 px = 1 m runner): height, rise, fall, float time, tap vs hold, per run-speed tier. |
| `docs/analysis/mario_jump.md` | Mario's jump vs SnapGap's jump vs a "Mario-shape" SnapGap jump, side by side, with the air-hole effect. |
| `tools/jump_design.py` | Jump design by result: set each jump's air time and height (tap, hold, double), get distance at each speed, time left between pieces 20/22/25 m apart, hurdle clearance, widest gap and air-hole take-off spots. Mario's measured jumps for comparison. |
| `docs/analysis/jump_design.md` | Saved output of `jump_design.py`. |
| `docs/research/REFERENCE_GAMES.md` | Real numbers from public code: Mario (disassembly + every level decoded), Celeste (player code), Chrome Dino (game code). Jumps side by side, the hidden-tricks list checked against code, placement data, and SnapGap placement rulebook v1. |
| `docs/research/HOW_DEVS_SEE_IT.md` | Owner's notes: how a Unity IL2CPP game is studied in layers (names, structure, data, machine code), with Cat Runner speed formula and Temple Run 2 / Subway constants. |
| `docs/research/RUNNER_GAMES_FINDINGS.md` | Owner's earlier detailed findings for Subway Surfers, Temple Run 2 and Cat Runner (passes 1–4). |
| `tools/smb_levels.py` | Decodes Super Mario Bros. level object data (from the public disassembly's `objects.asm`, not stored here) and prints pit widths, block heights, coin rows, pipe heights and spacing. Validated on World 1-1. |
| `docs/PROPOSALS.md` | Every improvement I recommend (jump, hole, placement rules, new pieces, pacing, feel, retention, tools), with how it works, how it looks, why, its source, and a suggested build order. Owner picks. |
