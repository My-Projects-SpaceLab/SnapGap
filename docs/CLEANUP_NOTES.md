> **Done on 2026-12-25 (D181):** moved to `archive/cleanup_d181/`. Still in place: the design papers, `before_d163`, `make_gapster_v2.py` (another tool uses it), hidden Gaplord skins.

# Clean-up notes (do it in ONE go, when the whole game is done)

Nothing here has been moved or deleted yet (owner, 2026-12-01). Each line says whether anything else uses the file, checked across the whole repository.
**Archive** = move to an `archive/` folder (kept, not in the game). **Remove** = delete. **Keep** = needed.

## Needed to build or play the game: KEEP

| File | Why |
|---|---|
| `game/` (scripts, scenes, sections, art) | the game itself |
| `tools/sim.py` | the physics copy; used by almost every tool and named in `tuning.gd` / `main.gd` |
| `tools/make_sections.py`, `combos.py`, `fix_late_walls.py`, `section_file.py` | build and check the sections |
| `tools/make_sprites.py`, `make_world.py`, `cutout.py`, `cut_objects.py` | turn the owner's pictures into game pictures |
| `art_source/` (sheets + `hd/`) | the owner's original pictures; the two tools above read them |
| `tools/human_test.py`, `tune_difficulty.py` | difficulty checks (we still use them) |
| `docs/DECISIONS.md`, `PROGRESS.md`, `TODO.md`, `FILE_INDEX.md` | the project's memory |

## R&D and one-time studies: ARCHIVE

| File | Used by | Note |
|---|---|---|
| `tools/air_matrix.py` | only docs | early air-hole study |
| `tools/jump_design.py`, `tools/jump_table.py` | only docs | early jump studies |
| `tools/chain_check.py` | only docs (README, PACING, TIMING_CHAIN) | early timing-chain check; the game has its own now |
| `docs/analysis/*.md` (7 files) | only other docs | study reports (jump chain, air holes, pass rates, persona panel, sample review) |
| `docs/PROPOSALS.md`, `docs/PACING.md`, `docs/TIMING_CHAIN.md`, `docs/TUTORIAL.md`, `docs/design/v1.0_Base.md` | docs only | early design papers: check once whether anything in them is still not done, then archive |
| `reference/hole-runner-sample/index.html` | docs only | the owner's first prototype |
| `game/scenes/coin_lab.tscn` + `game/scripts/coin_lab.gd` | nothing in the game | test lab for coin placement. **Careful:** `placement.gd` is used by `main.gd` too: keep `placement.gd` |

## Preview pictures and their tools: ARCHIVE (or remove)

| File | Made by | Used by the game? |
|---|---|---|
| `docs/scene_mock.png`, `scene_suggest.png`, `scene_compare.png` | `tools/scene_mock.py` | no |
| `docs/land_compare.png`, `wall_skins.png`, `gappi_colors.png` | one-time scripts (not kept) | no |
| `docs/items_mock.png` | `tools/items_mock.py` | no |
| `docs/walls_mock.png` | `tools/walls_mock.py` | no |
| `docs/sprite_lineup.png` | `tools/sprite_lineup.py` | no (only a comment in `make_sprites.py`) |
| `docs/character_preview.png` | `tools/character_preview.py` | no |
| `docs/ingame_mock.png` | nothing (old) | no: **remove** |

## Sound test (owner, 2026-12-01): REMOVE when the sounds are in the game

| File | Note |
|---|---|
| `game/sound_lab/` (test scene, `all_sounds_in_order.mp3`) | test only. Keep `tools/make_sfx.py` (it makes the sounds); the sounds themselves move to `game/sound/` when we add them |
| `docs/ui_*.png` (menu previews), `docs/glass_options.png`, `docs/music_check.png` | previews |
| `docs/clarity_*.png`, `docs/clarity_demo.mp4`, `docs/water_*.{png,gif}`, `docs/issues_preview.png` | previews |

## Pictures nothing uses: REMOVE (after a last look)

| File | Note |
|---|---|
| `art_source/wall_stone_sheet.webp` | no tool reads it (the walls use `wall_stone_column.webp`) |
| old grass land pictures (`art_source/hd/ground_mid_a/b`, `ground_end_*`, and `game/art/world/*_grass.png`) | if the owner keeps frost / purple / tile lands only |

## When we do it

1. Move the ARCHIVE files to `archive/` in one commit (no game change).
2. Fix the links in `FILE_INDEX.md`, `README.md` and `DECISIONS.md`.
3. Open the game in Godot once and check that nothing is missing.

## D161 additions (2026-12-19): not needed for the game; zip or move out of git before release

| What | Size | Note |
|---|---|---|
| `art_source/gapster_v1_backup/`, `gapster_before_white_fix/`, `gapster_small_d161/` | ~21 MB | old Gapster copies (before HD / white fix): zip as one backup |
| `art_source/gapster_hd_v2/` | 8 MB | the dropped HD Gapster test (owner said no; game copy + V key already deleted) |
| `art_source/gappi_before_crown/` | 5 MB | Gappi before the crystal crown |
| `art_source/hd_preview/` | 16 MB | HD previews; the game has its own copies now |
| `art_source/gaplord_256/` | 4 MB | Gaplord before 4K (keep the tool `make_gaplord_frames.py`; it can make it again) |
| `art_source/music_original/` | 17 MB | music masters: keep outside git (zip) |
| `docs/art_refs/` | 58 MB | review pictures for the owner |
| `docs/clarity_demo.mp4`, `docs/*_options*.png`, `docs/clarity_*.png`, `docs/water_*` | ~30 MB | old previews |
| `game/sound_lab/` | 3 MB | sound test. Only the Android export skips it: add `sound_lab/*` to the 3 web exports' exclude filter too (or delete it) |
| `game/scenes/coin_lab.tscn` + `game/scripts/coin_lab.gd` | small | test lab (keep `placement.gd`) |
| `.git` history | 340 MB | fine as is; only if it gets too big: a fresh repo from the release commit |

Keep: `game/art/forms/gaplord_*_ruby / emerald / sapphire` (hidden Gaplord skins, after live).
Dev keys (F3, Z, O, U, P, I, G...) only work in dev mode (`dev_ok()`): players never see them, nothing to remove.
