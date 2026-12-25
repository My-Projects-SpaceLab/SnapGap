# File index

Every file in the repo and what it covers. Add a row when you add a file.

## Start here
| Path | What it is |
| --- | --- |
| `README.md` | What SnapGap is and where to start reading. |
| `docs/PROGRESS.md` | Session-by-session log: done, analysed, errors and how they were handled, open questions, next steps. Read this first when coming back. |
| `docs/DECISIONS.md` | Every design / tech choice with the options not taken and why (D01, D02…). Entries are never deleted, only marked replaced. |
| `docs/PROPOSALS.md` | Improvement list: what's built, what's next, how each idea plays and looks. |
| `docs/FILE_INDEX.md` | This file. |

## The game (Godot 4.7, open `game/project.godot`)
| Path | What it is |
| --- | --- |
| `game/project.godot` | Project settings: 1280×720 landscape, Compatibility renderer, 120 physics ticks, agile input flushing, mouse-as-touch, no splash. |
| `game/README.md` | How to run, controls, what's in the build, test keys, what to report back. |
| `game/scripts/tuning.gd` | **Every number the game plays by, in one file**: speed, view, jump, hole, pieces, coins, power-ups, feel, placement, tutorial, breathers, test tools, patterns, stages. Edit numbers here only. |
| `game/scripts/placement.gd` | Where pieces, coins and power-up spots go (walls, glass, hurdles, gaps, air holes, bridges, brick rows, stairs, steps, brick gap). Shared by the game and the coin lab. |
| `game/scripts/main.gd` | The game: input (two control modes), runner physics (jump, bricks, steps), magic hole, collisions, power-ups, stages, tutorial, autopilot, drawing, HUD, dev mode (F3). |
| `game/scenes/main.tscn` | The game scene. |
| `game/scripts/coin_lab.gd` | Coin lab: shows one piece frozen with the exact jump paths drawn through its coins. Arrow keys switch piece / speed. |
| `game/scenes/coin_lab.tscn` | Coin lab scene: open it and press F6. |
| `game/scripts/piece.gd` + `game/scenes/pieces/*.tscn` | Draggable track pieces for hand-made sections (wall, glass, hurdle, gap, brick, step, coin, power, takeoff). They draw themselves in the editor; take-off markers draw the jump path. |
| `game/scripts/section.gd` | A hand-made section's root: grid, height guides, stage / weight / design speed, "Snap coins to jump paths" button. |
| `game/sections/*.tscn` | The hand-made sections the game uses (88: hand-made s01–s48; land combos s50–s78 and s100–s120 (copies removed, easy ones hardened); sea s130–s149; exits s150–s151; add your own here, with a new name). |
| `game/scripts/play_section.gd` + `game/scenes/play_section.tscn` | Test bench: plays one section on a loop. Pick it in the Inspector, press F6. |

## Design and analysis
| Path | What it is |
| --- | --- |
| `docs/design/v1.0_Base.md` | The original game design doc (owner). Reference values; we change them freely. |
| `docs/PACING.md` | Long-term run plan in phases; the live stage table is in `tuning.gd`. |
| `docs/TUTORIAL.md` | First-run tutorial: 3 hole walls, 3 hurdles, rewind to the failed piece's own run-up. |
| `docs/TIMING_CHAIN.md` | How speed drives hole time, crossing time, recharge, spacing and windows (early analysis; numbers since changed). |
| `archive/cleanup_d181/docs/analysis/sample_review.md` | Review of the owner's first 2D HTML prototype. |
| `archive/cleanup_d181/docs/analysis/air_hole_physics.md` | Air-hole pass / fail map: flight phase × throw timing × hole rule. |
| `archive/cleanup_d181/docs/analysis/jump_chain.md` | Jump in time AND metres for two jump models, tap vs hold, at each speed. |
| `archive/cleanup_d181/docs/analysis/jump_design.md` | Jumps designed by result: air time, height, distance, time between pieces, gap and air-hole numbers. |
| `archive/cleanup_d181/reference/hole-runner-sample/index.html` | Owner's first 2D canvas prototype, kept as a reference. |

## Tools (Python 3, run from the repo folder)
| Path | What it is |
| --- | --- |
| `tools/sim.py` | Playtest bot: reads `tuning.gd`, replays the game's exact 120 Hz rules. `python3 tools/sim.py` = every piece's timing windows; `--skills` = skill levels' pass rates and typical run length; `--blocks` = bricks and steps. Run after every tuning change. |
| `archive/cleanup_d181/tools/chain_check.py` | Speed-linked numbers and safety checks (hole time, recharge, spacing, air-hole tap window). |
| `archive/cleanup_d181/tools/air_matrix.py` | Air-hole pass / fail map (writes the table in `archive/cleanup_d181/docs/analysis/air_hole_physics.md`). |
| `archive/cleanup_d181/tools/jump_table.py` | Jump chain in time and metres, two models (writes `archive/cleanup_d181/docs/analysis/jump_chain.md`). |
| `archive/cleanup_d181/tools/jump_design.py` | Jump design by result (writes `archive/cleanup_d181/docs/analysis/jump_design.md`). |
| `tools/make_sections.py` | Writes the 11 starter sections from the real jump physics and bot-checks each at 8 / 10 / 13 m/s. |
| `.gitignore` | Keeps Godot's cache, exports and Python caches out of git. |
| `archive/cleanup_d181/tools/character_preview.py` | Renders `docs/character_preview.png`: the character from `main.gd` draw_runner with the same shapes, in run / jump / fall poses and all 3 forms. Lets us check the look without Godot. |
| `docs/character_preview.png` | That preview picture. |
| `game/scenes/pieces/wood.tscn`, `red.tscn`, `dropwall.tscn`, `spring.tscn`, `crumble.tscn` | The new editor pieces (D68). Drag them into a section like the others: walls snap to the surface under them, the spring shows its launch arc, the crumbling brick shows green / red reachability. |
| `tools/combos.py` | Builds combo sections from small hand-designed moves (land and sea), only with pieces unlocked at each stage; keeps only combos the bot passes at 8 / 10 / 13 m/s with every coin. Called by `make_sections.py`. |
| `tools/human_test.py` | Beginner / average / good / pro players (timing errors from tuning.gd SKILLS) play every section 40 times at each speed 8–14 m/s. Writes `archive/cleanup_d181/docs/analysis/section_pass_rates.md`. Takes about 1 minute. |
| `tools/section_file.py` | Reads a section .tscn file back into a `make_sections.Section` for the checkers; run it to bot-check every section file. |
| `archive/cleanup_d181/docs/analysis/section_pass_rates.md` | The latest human-like pass rates per section, skill level and speed. |
| `docs/TODO.md` | Things to remember and remind the owner about (difficulty review, more air walls, second life with an ad, art / sound / store / ads). |
| `archive/cleanup_d181/docs/analysis/persona_panel.md` | 32 imagined players / viewers / industry people reacting to the build of 2026-12-01 (not real data): patterns and what to test with real people first. |
| `art_source/` | The owner's character picture sheets (run, jump, flying jump, blow, stuck / falling / splash / hit, victory, crush, dazed, shield portal). Not used by the game directly. |
| `tools/cutout.py` | Cuts characters out of a picture sheet: keeps the cool-coloured character, removes warm paper, labels, arrows; fills holes; soft edge. |
| `tools/make_sprites.py` | Builds `game/art/gappi/*.png` and `sprites.json` from `art_source/` at one scale with anchors. Run after adding or changing pictures. |
| `archive/cleanup_d181/tools/sprite_lineup.py` | Draws all sprites side by side on one ground line with a 1 m mark (`docs/sprite_lineup.png`) to check sizes. |
| `game/art/gappi/` | The character pictures used by the game + `sprites.json`. |
| `docs/ingame_mock.png` | A mock game screen with the real sizes (run, blow at a hole, jump, flying jump, falling). |
| `tools/cut_objects.py` | Cuts objects of any colour (walls, lava, rings) off a plain light-grey background (removes only the background connected to the edges). |
| `tools/make_world.py` | Builds `game/art/world/` (wall and hole pictures) from `art_source/`. |
| `archive/cleanup_d181/tools/walls_mock.py` | Mock screen of walls and holes (`docs/walls_mock.png`). |
| `game/art/world/` | Wall pictures (stone, wood, lava, glass, falling rock) and hole pictures (ring, swirl, tunnel). |
| `archive/cleanup_d181/tools/items_mock.py` | Mock screen of hurdles, spring, bricks, crumble and coins at game size (`docs/items_mock.png`). |
| `tools/tune_difficulty.py` | Per-section pass rate each skill level meets in each stage (weighted like the game picks sections, at that stage's speed). Use it after changing sections or stage settings. |
| `tools/fix_late_walls.py` | Finds and moves walls a perfect player cannot pass when a section comes in a later stage. |

- `art_source/hd/` — the owner's HD pictures (hurdles, crumble, power-ups, bricks, coins, land strips and ends, sea, sky, hills and islands, meteors). Built by `tools/make_world.py`.
- `archive/cleanup_d181/tools/scene_mock.py` — draws a full game screen with the world art (same sizes as the game) → `docs/scene_mock.png`.
- `tools/make_skins.py` — Gappi skins: gold copy of every Gappi picture → `game/art/gappi/gold/` (run after `make_sprites.py`).
- `game/art/world/lands.json` — each land style's dark colour under the land (made by `make_world.py`).
- `docs/CLEANUP_NOTES.md` — what can be archived / removed when the game is done (checked across files).
- `tools/make_sfx.py` — makes all sound effects in code → `archive/cleanup_d181/game/sound_lab/sfx/*.wav` (+ `list.json`). Change a sound there and run it again.
- `archive/cleanup_d181/game/sound_lab/` — TEST ONLY: `sound_lab.tscn` (F6: click to hear each sound), `all_sounds_in_order.mp3`. Not used by the game; delete later.
- `docs/AUDIO_PROMPTS.md` — what to type into AI music and sound tools (music, jingles, every sound effect).
- `tools/make_ui.py` — menu pictures from `art_source/ui/` → `game/art/ui/`.
- `game/scripts/menu.gd` — draws loading, home, pause, game over, settings, skins over the game (D94).
- `game/shaders/blur.gdshader` — blurs the game behind the pause / game-over panels.
- `game/fonts/` — Fredoka font (SIL OFL, `OFL.txt`).
