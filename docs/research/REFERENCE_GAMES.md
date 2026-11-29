# Reference games: real numbers from public code and data (2026-11-29)

Everything here was read from public source code or the public SMB1 disassembly, not guessed.
Source files are NOT stored in this repo (they belong to their owners); the tools re-read them.

| Game | Source | What it gave us |
|---|---|---|
| Super Mario Bros. (NES) | SMB1 disassembly, github.com/Xkeeper0/smb1 (`src/prg.asm`, `src/levels/objects.asm`); SMBpedia "Movement" | jump tables, every level's objects (decoded by `tools/smb_levels.py`) |
| Celeste | `Source/Player/Player.cs`, github.com/NoelFB/Celeste (published by the developer) | jump, coyote time, variable jump, apex half-gravity, corner correction |
| Chrome Dino (offline game) | Chromium `components/neterror/resources/dino_game/*.ts` | auto-runner speed, jump, obstacle spacing formula, grouping, night mode |
| Subway Surfers / Temple Run 2 / Cat Runner | owner's own APK study (`ALL_FINDINGS.md`, `RUNNER_GAMES_FINDINGS.md`) | chunk/section scheduling, coin lines and curves, pickup tiers, difficulty table |

Units: everything converted to **body heights** (1 body = our 1 m runner): Mario 16 px, Celeste 11 px hitbox, Dino 47 px.

## 1. Jumps side by side

| Game | Tap | Hold | How "hold higher" works |
|---|---|---|---|
| Mario (walk) | 1.45 bodies, 350 ms | 4.12 bodies, 900 ms | weak gravity while A held and rising; on release or once falling, gravity 3.2–3.6× stronger for the rest of the jump |
| Celeste | 0.64 bodies, 250 ms | 2.59 bodies, 683 ms | upward speed held at full for up to **0.2 s** while held (`VarJumpTime = .2f`); half gravity near the top while held (`|vy| < 40` → ×0.5) |
| Chrome Dino | 1.27 bodies, 450 ms | 1.84 bodies, 567 ms | rises at 10 px/frame; at max height (or on release after a 30 px minimum) the upward speed is cut to 5 px/frame |
| SnapGap now | 0.70 m, 358 ms | 2.20 m, 1,033 ms | hold gravity 16.5, release cut to 2 m/s, apex float ×0.35 |
| SnapGap proposal (session 11) | 0.90 m, 400 ms | 1.60 m, 600 ms | "same n, +0.2 s" — matches Celeste's 0.2 s and Dino's proportions |

**Speed check:** Dino starts at 6 px/frame = **7.7 bodies/s** and caps at 13 px/frame = 16.6 bodies/s. SnapGap starts at 7.5 m/s. Mario's full run = 9.4 bodies/s.

## 2. The "hidden tricks" list, checked against code

| Trick | Verified? | Real number | SnapGap |
|---|---|---|---|
| Late-jump grace (coyote) | ✅ Celeste `JumpGraceTime = 0.1f` | 0.10 s | 0.10 s ✅ |
| Early-tap memory (buffer) | ⚠️ not in Player.cs (Celeste's input buffer lives elsewhere) | — | 0.12 s |
| Hold to jump higher | ✅ Mario tables, Celeste `VarJumpTime`, Dino `endJump` | see table 1 | yes |
| Smaller hitbox | ✅ Celeste hitbox 8×11 px inside a bigger sprite; Dino collision boxes + 1 px inset (`xPos + 1 … width - 2`) | — | 0.44×0.86 inside 0.6×1.0 ✅ |
| Ceiling nudge | ✅ Celeste `UpwardCornerCorrection = 4` px (0.36 body) | 0.36 body | not built yet |
| Teaching without words | ✅ Mario 1-1 decoded: lone ?-block at column 16, first pit not until column 69 | ~53 tiles of safe learning | tutorial ✅ |
| Camera looks ahead | ✅ Dino draws the T-rex at x = 50 of 600 px (8%), so 92% of the screen is ahead | 92% ahead | 72% ahead |
| Day/night flip | ✅ Dino `invertDistance: 700`, `invertFadeDuration: 12000` ms | every 700 points | not built |
| First seconds empty | ✅ Dino `clearTime: 3000` ms | 3 s | ~3 s ✅ |
| Hidden secrets | ✅ Mario has hidden coin / 1-up blocks in the level data | rare | cracked walls (later) |
| Freeze frame, rising pitch, Crash secret help, Meat Boy replay, Geometry Dash beat | ❌ no public code found; design knowledge only | — | — |

## 3. Placement data

### Mario (20 ground + underground levels, `tools/smb_levels.py`)
- **Pit widths:** 1 tile ×39, 2 ×38, 3 ×17, 4 ×6, 5–8 ×7 → **76% are 1–2 bodies wide**.
- **Floating blocks:** **4th tile up (116) or 8th tile up (97)** — two standard layers (74%). 4th = reachable from the ground with one jump; 8th = reachable by standing on the 4th layer.
- **Coin rows:** short — mostly **1–4 coins**; one 10-coin row in all levels. They sit **on top of a block layer** (5th and 9th tile) or above pits: coins reward getting up there.
- **Pipes:** 2–4 tall (94%).
- **Distance between features:** median **4 tiles**, middle half 2–7 (Mario lets the player stop; a runner needs more room).
- **Power-ups:** one every **116 tiles**; star or 1-up every **209 tiles**.

### Chrome Dino (auto-runner, jump only)
- `minGap = width × speed + typeMinGap × 0.6`, `maxGap = 1.5 × minGap` → gap grows with speed (and with obstacle width).
- Small cactus groups allowed only above speed 4, large above 7; flying obstacle only above speed 8.5, at 3 heights (low = jump, middle = duck or jump, high = run under).
- No more than **2 of the same obstacle in a row** (`maxObstacleDuplication: 2`).

### Subway / Temple Run / Cat Runner (owner's study)
- Coins: **lines of 2–10**; **7-coin air curves** that follow the jump arc and scale with speed; jetpack coins 6 units up, 30 apart.
- Pickups at tiered spawn points (Easy / Medium / Special); Cat Runner: one pickup slot per piece, randomizer picks one.
- Temple Run 2: coin-run spacing 60 → 40 as distance grows; max back-to-back obstacles 1 → 2 only after 10,000.
- Subway: same section can't repeat within 1,900 units; pools of sections change by distance.

## 4. SnapGap placement rulebook v1 (proposal, from the data above)

1. **Coins are short and purposeful** (Mario, Subway): groups of **3–5**; **7** only for a full jump arc (Subway's 7-coin curve); never long chains. A coin group says one thing: "jump here", "be this high", or "risk for reward".
2. **Coins sit where the player should be** (Mario coins on top of block layers, Subway curves on the jump arc): on the real jump path, centred on its top.
3. **Two floating layers** (Mario 4th / 8th tile): **low layer = reachable with a tap**, **high layer = reachable with hold or from the low layer**. Coins on top of them.
4. **Short gaps most of the time** (Mario 76% ≤ 2 bodies): ~75% tap-able gaps, ~25% hold-only gaps.
5. **Space after a piece grows with speed** (Dino `width × speed`): already our physics rule (recharge / landing + reaction × speed); random extra up to **1.5×** the minimum (Dino).
6. **Never more than 2 of the same piece in a row** (Dino, Temple Run back-to-back 1).
7. **Groups unlock with speed** (Dino multiples): doubles from ~8 m/s, triples from ~9 m/s.
8. **Power-ups:** about one every **120–200 m** (Mario 116 tiles; GDD 250 m), on the harder path (high layer or after a gap), never two on screen.
9. **First 3 s empty** (Dino `clearTime`).
10. **Night flip / theme change** at fixed distances as a free progress signal (Dino 700).
