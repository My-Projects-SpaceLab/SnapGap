# Runner game reverse-engineering: everything found, in one file
Games studied (all installed from the Play Store on your own phone, unmodified):
- Subway Surfers (com.kiloo.subwaysurf, build 3.71.11)
- Temple Run 2 (com.imangi.templerun2)
- Cat Runner (com.solou.catendless.run)

Purpose: learn how endless-runner games are built (movement, obstacle placement, difficulty, power-ups, missions, scoring).
How to read this file: every fact is tagged by where it came from.
- [DATA] read from the game's own shipped data files (real numbers).
- [CODE] read from the compiled code (class and field names, or a decoded formula).
- [PUBLIC] from public web pages (may be out of date).
- (inferred) my interpretation of names or patterns. Treat as likely, not proven.

---------------------------------------------------------------------
## 1. What was NOT done, and why (read this first)
- Encrypted files were not decrypted. Temple Run 2 `GameConfig` and `config` (text assets) and all 45 files in Subway
  `assets/tower/gamedata/` (shop, products, missions, loot tables, spawn chances, run configuration, characters, boards, scheduler,
  and more) are encrypted. They are the studios' protected tuning data, so I did not break them.
  Result: exact store prices, upgrade costs, loot odds, mission reward values and Subway's run-config values are NOT in this file.
- No runtime hooking or debugging of the live games (it would mean running modified code inside the game on your phone).
- Only unmodified copies from your own phone were used. No cracked or modded APKs.

---------------------------------------------------------------------
## 2. How a developer / reverse engineer looks at a Unity game (the method, in layers)
All three games are Unity IL2CPP builds (metadata version 31): the C# was converted to C++ and compiled into `libil2cpp.so`.
| Layer | Tool | What you get | Used |
|---|---|---|---|
| 1. Names | `global-metadata.dat` + strings | class / field / method names | yes |
| 2. Structure map | Il2CppDumper v6.7.46 | `dump.cs`: every class, field type + offset, method + address (RVA) | yes, all 3 games |
| 3. Saved data | UnityPy | values saved in scenes, prefabs, asset bundles | yes |
| 4. Machine code | capstone (ARM64 disassembler); Ghidra is the usual tool | the real logic of a single method | yes, 3 methods |
| 5. Live values | debugger / hook at runtime | values while the game runs | no |

Practical steps used (you can repeat them):
1. Pull the APK files from the phone with adb (`adb shell pm path <package>`, then `adb pull`).
2. An APK is a zip. Take `assets/bin/Data/Managed/Metadata/global-metadata.dat` (base.apk) and `lib/arm64-v8a/libil2cpp.so` (split_config.arm64_v8a.apk).
3. Run Il2CppDumper on those two files to get `dump.cs`. Search it like source code. Each method has `// RVA: 0x...`.
4. Open the Unity data (`data.unity3d`, `.bundle` files) with UnityPy. Records are ScriptableObject / MonoBehaviour data with field names.
5. For one method, disassemble its bytes at the RVA and read the formula.
Tip: an ability value with an `On` flag is only active when On = 1. On = 0 values are unused placeholders.

---------------------------------------------------------------------
## 3. Patterns all three games share (use these as your design checklist)
1. The world is built from reusable pieces (chunks / track pieces), spawned ahead of the player and recycled behind (object pooling).
2. Fairness is enforced by rules, not luck: minimum gaps between events, matching chunk edges, a guaranteed safe path.
3. Jump, roll and lane change are timed curves with fixed durations, plus input forgiveness.
4. Speed rises with distance or time toward a cap.
5. Difficulty is a tier that unlocks harder pieces as distance grows, together with tighter gaps between obstacles.
6. Each power-up is a data config (duration per upgrade level) plus a behaviour, and has a spawn rule.
7. Missions are counters on run events (coins, jumps, rolls, pickups) with rewards; a permanent multiplier rewards finishing them.
8. Most tuned numbers are data (bundles / remote config), not hard-coded, so designers can change them without a code release.

---------------------------------------------------------------------
## 4. TEMPLE RUN 2 (com.imangi.templerun2)

### 4.1 Pacing is driven by distance counters [CODE]
The code keeps counters of distance since the last event: obstacle, junction, mandatory turn, optional turn, zone change,
zipline, totem, ghost, bonus item, coin run, and "obstacle-slide-jump-stumble". Also: DistanceForFirstCoin,
DistanceBetweenBonusItems, DistanceToFastTurnSection, DistanceToChangeDoubleCoins / TripleCoins.
(inferred) the generator enforces minimum gaps per event type so nothing stacks unfairly.

### 4.2 The real difficulty curve [DATA]  (region 104, Pirate Cove, `TRTrackPacing`)
Source file: `assets/Bundles/20_03/Track/1/PirateCove_DOTD/0/piratecove_dotdregion.unity3d`.
"inherit" means the field is -1 in the data; I read this as "keep the previous milestone's value" (inferred).

| Distance | Max piece difficulty | Turn gap (min-max) | Obstacle gap (min-max) | Min gap turn to obstacle | Double-obstacle chance | Max back-to-back | Min gap between coin runs |
|---|---|---|---|---|---|---|---|
| 0 | 1 | 70 - 120 | 30 - 80 | 30 | 0.00 | 1 | 60 |
| 250 | 1 | 50 - 100 | inherit - inherit | inherit | 0.00 | 1 | 80 |
| 750 | 2 | inherit - inherit | inherit - inherit | inherit | 0.10 | 1 | 70 |
| 1500 | 3 | 35 - 90 | 30 - 60 | 20 | 0.10 | 1 | 60 |
| 2500 | 4 | 25 - 80 | 20 - 45 | inherit | 0.15 | 1 | 50 |
| 3750 | 5 | 15 - 70 | inherit - inherit | 15 | 0.20 | 1 | 40 |
| 5000 | 6 | 10 - 60 | 15 - 35 | 15 | 0.25 | 1 | inherit |
| 7500 | 7 | 0 - inherit | 10 - 25 | 12 | 0.25 | 1 | inherit |
| 10000 | 8 | inherit - inherit | 5 - 10 | inherit | 0.30 | 2 | inherit |
| 15000 | 9 | inherit - inherit | 2.5 - inherit | 5 | 0.30 | 2 | inherit |

Reading it:
- Difficulty is a tier from 1 to 9 that unlocks harder track pieces as distance grows. It is not only speed.
- The gap between obstacles shrinks from 30-80 at the start to 5-10 at distance 10000, and 2.5 minimum at 15000.
- Double obstacles climb from 0% to 30%. Back-to-back obstacles go from 1 to 2 at distance 10000.
- Optional turns switch on at 750. Mandatory turn gaps tighten from 70-120 to 10-60 by 5000.
- Coin runs: first run limit is 30 coins; spacing shrinks 60 to 40; the limit is then dropped.
- Fast-turn sections: chance 0.45, gap 5-20, up to 250 coins per run. A base-zone change needs at least 550 units since the last one.

### 4.3 Speed model [DATA]
Speed is a force-add table by percent of max speed (not a flat ramp).
- Normal run: at 50% of max speed add force 30; at 65% of max speed add force 10; at 85% of max speed add force 1.5; at 100% of max speed add force 0.5
- After a resurrect: at 50% add 30; at 65% add 10; at 85% add 10; at 100% add 5
(inferred) strong acceleration at low speed and almost none near max, so you reach about 85% quickly and then creep up.
A revive re-accelerates much harder near the top (5 vs 0.5), so a revive gets you back to speed fast.
The max speed value itself was not found.

### 4.4 Zones, collisions, pickups [DATA]
- Each zone lists its track pieces with a Difficulty and a SelectionChance (many are 0 early). A zone has a MinLength (200 for the first zone).
- Each collider stores a DeathType and ShakeCamera. A track piece can force coins or a specific pickup on it and can set the player's power points to max (used for tutorial pieces).
- Chase threat: DemonMonkey. Special events: ziplines, totems, ghosts, junctions. Tilt control is supported.

### 4.5 Config, missions, power-ups [CODE: defaults compiled into the code]
- MissionsConfigData: max missions 6, keys needed to unlock the chest 3, replace-mission base cost 1, cost modifier 2 (cost grows per replacement).
- ObjectivesManager: 3 objectives active at once, base score multiplier 10. Config file names "Objectives.txt" and "Missions.txt".
- PerfectCoinString: default max streak 20; a flag says whether the magnet counts for a perfect chain.
- RegionSpeedConfigData: speed and max speed are set per region.
- SpeedMonthFeatureConfigData: an event that changes power-up, slow-down and shield duration and enables coin / gem / totem doublers.
- GlobalCoinCurrencyConfigData: default coin drop percentage 100. CoinManager: near-player radius 2.5. CoinCornerRecenter: coins re-centre 20 units after a turn.
- Boost: BoostProbability, BoostDistance, BoostAcceleration. Magnet: MagnetProbability, MagnetDuration (values not found, probably in the encrypted config).

### 4.6 Not found for Temple Run 2
Max speed, power-up durations and probabilities, mission rewards, economy: these are in the encrypted `GameConfig` / `config` or remote config.

---------------------------------------------------------------------
## 5. SUBWAY SURFERS (com.kiloo.subwaysurf, 3.71.11)

### 5.1 Track building blocks [DATA + CODE]
- The track is made of chunks (about 4,700 prefab components in the chunk bundle) laid out as left / middle / right lanes with cell depth 16.
- Obstacle types in the obstacle config (each pre-loaded 2 times in the pool): barrier_jump, barrier_roll, barrier_full, barrier_standard, bush, pillar, powerBox, dumpster, train_platform, lightSignal.
- Train types: static (1, 2, 3, 5 wagons), moving (3 and 5 wagons), falling (1, 2, 3, 5), ramp, plus a pre-portal variant. Moving trains have a speed and wagon-count field.
- Chunk contents by name: Coin_Line, Coin_Single, CoinCurve, pickup spawn points in tiers Easy / Medium / Special, Blocker_Jump / Roll / Standard, Train_Static / Moving / Ramp / Blinker.
- Some elements have an activation probability, a spawn group, and a "preserve when flyover distance" of 600 (switched off during a jetpack flyover and kept off for 600 units).
- Code classes: ChunkPool, ChunkRandomizer (FirstChunk, LastChunk, NextAnchorPosition, CleanupDistance), ChunkBuilder, ChunkAssetPlacer.

### 5.2 Sections: how chunks are grouped and chosen [DATA + CODE]
- 49 sections, each with a list of chunks plus edge constraints. Names show the vocabulary: Start / Mid / End for 1-track and 2-track runs, Intro, Epic, Choice, Bonus_Short / Long, Ramp_1 / 2, Train_Tops (static, moving, combined, multiple), Tunnel, Pogostick, JetpackLanding, HeadstartLanding, PrePortal, Sponsored, Fallback.
- Pick strategies inside a section [CODE]: random one, random rolling (no repeats until all used), deck (shuffled hand with a prelude chunk), sequential, alternating, composite.
- Each chunk has left and right boundary types; chunks only join when the edges match (ConstraintPair, BoundaryConfig).

### 5.3 The endless-run schedule [DATA]  (`default_route_config` -> `DefaultWeightedScheduler`)
Z = distance along the track (unit not confirmed). Max distance "no limit" is stored as 0 (inferred). Priority is 0 and IsUnique is 0 for all entries.
`_minimumRepeatDistance` = 1900. Special sections: intro = Section_Intro, headstart landing = Section_HeadstartLanding, jetpack landing = Section_JetpackLanding, fallback = Section_Fallback.

| Section | Weight | From distance | Until distance |
|---|---|---|---|
| Section_Start | 0 | 0 | 200 |
| Section_B-S-B | 100 | 200 | 4000 |
| Section_Choice | 100 | 200 | 4000 |
| Section_Pogostick | 70 | 200 | 400 |
| Section_S-B-S-B | 100 | 200 | 4000 |
| Section_S-S | 100 | 200 | 4000 |
| Section_S-S-S-S | 100 | 200 | 4000 |
| Section_Train_Tops_1 | 100 | 200 | 4000 |
| Section_Train_Tops_2 | 100 | 200 | 4000 |
| Section_Pogostick | 60 | 400 | 3000 |
| Section_Tunnel_NoTrain | 100 | 400 | 4000 |
| Section_Pogostick | 70 | 3000 | 4000 |
| Section_Tunnel | 300 | 3000 | no limit |
| Section_1_Track | 300 | 4000 | 7500 |
| Section_2_Tracks | 100 | 4000 | 7500 |
| Section_Epic | 200 | 4000 | 7500 |
| Section_Pogostick | 55 | 4000 | 7500 |
| Section_Ramp_1 | 100 | 4000 | 7500 |
| Section_Train_Tops_Moving | 100 | 4000 | 7500 |
| Section_Train_Tops_Moving_Combined | 100 | 4000 | 7500 |
| Section_Train_Tops_Moving_Multiple | 100 | 4000 | 7500 |
| Section_Bonus_Long | 100 | 7500 | no limit |
| Section_Bonus_Short | 100 | 7500 | no limit |
| Section_Pogostick | 60 | 7500 | 8000 |
| Section_4_Units_3_Tracks_B-S-B | 100 | 8000 | no limit |
| Section_4_Units_3_Tracks_Choice | 100 | 8000 | no limit |
| Section_4_Units_3_Tracks_S-B-S-B | 100 | 8000 | no limit |
| Section_4_Units_3_Tracks_S-S | 100 | 8000 | no limit |
| Section_4_Units_3_Tracks_S-S-S-S | 100 | 8000 | no limit |
| Section_Epic_Various | 170 | 8000 | 12000 |
| Section_Pogostick | 80 | 8000 | 12000 |
| Section_Epic_Various | 200 | 12000 | no limit |
| Section_Pogostick | 55 | 12000 | no limit |
| Section_Ramp_2 | 100 | 12000 | no limit |
| Section_Short_1_Track | 100 | 12000 | no limit |
| Section_Short_2_Tracks | 100 | 12000 | no limit |
| Section_Short_Train_Tops_Moving | 100 | 12000 | no limit |
| Section_Short_Train_Tops_Moving_Combined | 100 | 12000 | no limit |
| Section_Short_Train_Tops_Moving_Multiple | 100 | 12000 | no limit |

Chance of each section type at a few distances (weight / total weight, ignoring the repeat rule):

| Distance | Eligible entries | Top 4 chances |
|---|---|---|
| 300 | 8 | B-S-B 13.0%, Choice 13.0%, S-B-S-B 13.0%, S-S 13.0% |
| 3500 | 10 | Tunnel 25.6%, B-S-B 8.5%, Choice 8.5%, S-B-S-B 8.5% |
| 5000 | 9 | Tunnel 22.1%, 1_Track 22.1%, Epic 14.8%, Ramp_1 7.4% |
| 7600 | 4 | Tunnel 53.6%, Bonus_Long 17.9%, Bonus_Short 17.9%, Pogostick 10.7% |
| 9000 | 10 | Tunnel 24.0%, Epic_Various 13.6%, Bonus_Long 8.0%, Bonus_Short 8.0% |
| 13000 | 16 | Tunnel 16.2%, Epic_Various 10.8%, Bonus_Long 5.4%, Bonus_Short 5.4% |

Reading: early on a short list of simple sections; each band swaps in a new pool and older sections drop out. The Tunnel (from 3000) and the Bonus sections (from 7500) never leave. Variety grows from 8 to 16 entries.

### 5.4 Speed [DATA]
Default speed config: start 110, end 220, over 179 seconds, linear curve. So base speed rises in a straight line for about 3 minutes (then holds at 220, inferred from the cap).
Speed abilities are added on top (min add / max add; the fade is inferred): highspeed 25 / 10, superhighspeed 50 / 20, slowdown x0.5, race board speed x1.6.
Lane change: fast lane change 0.18 s, jetpack lane change 0.54 s.

### 5.5 Jump and movement abilities [DATA, only values with On = 1]
double jump limit 2; high jump: air jump height 9.0, jump-height multiplier 2.0, custom jump curve; low gravity: jump-height multiplier 1.6;
glider: 1.5 s glide time, gravity -25; no-gravity: gravity multiplier 0; shrink: collider height x0.5; teleport: ignores lower and corner collisions.
Collision classification [CODE constants]: frontal impact threshold -0.8, floor impact threshold 0.8 (a dot product, inferred).

### 5.6 Power-up durations [DATA]
The records carry no names in the bundle, so which power is which is NOT confirmed. The distinct tables found (-1 = no timer, inferred):

| Level durations (seconds) | Cooldown | Records using this table |
|---|---|---|
| 8, 9, 10.5, 12.5, 15, 19, 25 | 0.0 | 1 |
| 10, 11.5, 13.4, 15.8, 19, 24, 30 | 0.0 | 3 |
| 0, 0, 0 | 0.0 | 1 |
| 4, 6, 8 | 0.0 | 1 |
| 6, 8, 10 | 0.0 | 1 |
| 30, 90 | 0.0 | 1 |
| -1 | 0.0 | 5 |
| 2.8 | 0.0 | 1 |
| 5 | 0.0 | 1 |
| 15 | 0.0 | 5 |
| 30 | 0.0 | 2 |
| 30 | 5.0 | 1 |

(inferred) the four 7-level tables are the four upgradeable pickups; each upgrade adds more time than the last (+1.5, +1.9, +2.4, +3.2, +5, +6 for the 10-to-30 table).

### 5.7 Pickups and coin patterns [DATA]
Pickup type IDs: 1 coin, 2 key, 101 magnet, 102 2x score, 103 super sneakers, 104 jetpack, 105 pogo stick, 106 mystery power, 201 shield,
301 mystery box, 302 super mystery box, 303 / 304 letter tokens, 305 season token, 306 assembly ingredient, 401 time booster,
501-503 chase targets (normal / big / negative), 603 board charge, 604 race power, 701 city tour, 702 in-run collectible.
Coin patterns: lines of 2 to 10 coins, and 7-coin air curves whose shape scales with speed (scaleT 0 to 1) so coins follow the jump arc at any speed.
Jetpack coins: 6 units up, 30 apart, 3 per path node. Pogo: 15 rows of coins starting 58 units ahead.

### 5.8 Crash, stumble, revive [DATA + CODE]
Default stumble: 5 s duration, 0.2 s death delay (race mode: no stumble delay). Death animations catch up in 0.69 s (0.96 s for one type).
Revive screen delays: 1 s with a revive and 2 s without [CODE constants].

### 5.9 Score multiplier [CODE: disassembled]
    TotalMultiplier = EventMultiplier x (2 if the 2x-score power-up is active, else 1)
                      x ( MissionSetMultiplier + UpgradeMultiplier + TemporaryBaseMultipliers
                          + MysteryPowerupMultiplier + ScoreBoosterMultiplier )
- The 2x power-up doubles the whole sum.
- Types in the code: PermanentMissionSetMultiplier, BonusCrewMultiplier, EquippedMultiplier, InRunMultiplier.
- ScoreBoosterMultiplier comes from a tier list (`_boosterTierMultiplier`).
The exact split inside "upgrade" and "temporary base" (crew, collection, equipped item) was not decoded.

### 5.10 Race-mode bots [CODE constants]
Bots use powers by tactics: speed drink (x0.1 speed multiplier, minimum speed 10), jump-ahead (checks 50 to 400 units ahead). Bot skill levels Terrible, Bad, Neutral, Good, Perfect; leagues Bronze, Silver, Gold, Diamond. This is race-mode only, not the endless difficulty.

### 5.11 Economy [PUBLIC; may be out of date; the in-game data is encrypted]
- Revive with keys ("Save Me"): 1 key, then 2, then 4, doubling each time in one run. Official Sybo support: https://sybo.helpshift.com/hc/en/3-sybo-support/faq/148-keys
- Each completed mission set raises the permanent multiplier by 1 (older guides say up to x30; may have changed): https://kiwix.lema.org/wikihow_en_maxi_2023-03/Get-a-High-Score-on-Subway-Surfers
- Score Booster adds 5, 6 or 7 to the multiplier (matches the tier list): https://subwaysurf.fandom.com/wiki/Power-Ups ; older guides priced it at 3,000 coins: https://www.levelwinner.com/?p=3357
- Coin score per community wiki: coins x multiplier x 2: https://subwaysurf.fandom.com/wiki/File:OWTGC2.jpg
- Mystery box 500 coins: https://theriagames.com/?p=127161 . Skins up to about 60 keys: https://www.pocketgamer.com/subway-surfers/characters
- Hoverboard protects about 30 s: https://gamingonphone.com/guides/subway-surfers-beginners-guide-and-tips (fits a 30 s power with a 5 s cooldown in the data; inferred match).
Not known: whether prices are fixed, scaled per player or random. That logic sits in the encrypted data.

### 5.12 Not found for Subway
Which power matches which duration table; the edge-constraint rules and chunk weights inside sections; mission and reward values; store prices; loot odds.

---------------------------------------------------------------------
## 6. CAT RUNNER (com.solou.catendless.run)  [smaller game, Subway-like structure]

### 6.1 Speed [CODE: disassembled]  (`SpeedManager`)
Five speed profiles: normal, race, sprint, high, low. Each has min, max and rampUpDuration.
- GetAcc(info) = (max - min) / rampUpDuration
- SetSpeed(t, info, up): if t >= rampUpDuration return max (up) or min (down); otherwise
  up: min + (max - min) * t / rampUpDuration; down: max + (min - max) * t / rampUpDuration.
So speed ramps linearly between min and max, with separate profiles. A `Speed` state machine switches profiles: ActivateSprintSpeed, ActivateHighSpeedInfo, ActivateLowSpeedInfo, ActivateHalo (halo = invincible dash, inferred).
The min, max and ramp numbers were not found in the data files, so they are set at runtime or by config.

### 6.2 Track and obstacle layout [DATA + CODE]
- The gameplay classes are mostly empty marker components, so the design lives in the prefab layout. data.unity3d holds 72,414 objects: TrackObject 20,136; FlagObject 6,800; RandomizerOne 2,312; SpawnObject 834; OnTriggerObject 236; MissionTrigger objects 1,051; speedup objects 208; collectible stars 7,145.
- About 296 track pieces. Each carries the same set of prop slots (shield, clock, medal, candy, strawberry, duck ...) and RandomizerOne picks one at random (inferred from the name).
- Obstacle kinds by name: JumpBarrier, JumpHighBarrier, RollBarrier / RollUnderBarriers, BumpBarrier, DodgeBarriers, JumpTrain, HitTrain, HitMovingTrain, blocker_roll, collider stumble, trains, buses, cars.
- Coins: coinLine and coinJump (coins along the jump arc). Missions use MissionTrigger objects placed in the track.
- Track code: TrackPiece, TrackPieceController, LayTrackPieceAsync, ActiveTrackPieces, CleanupTrackPieces, GetPieceBySpecialTrackPieceType, SpawnPool.
- Powers: Magnet, Shield (ShieldTouches = hits it absorbs), jetpack mode. Revive and missions exist. "...SingleRun" fields are per-run counters for missions.

### 6.3 Not found for Cat Runner
Actual speed values, jump values, mission rewards, economy.

---------------------------------------------------------------------
## 7. Side-by-side comparison
| Topic | Temple Run 2 | Subway Surfers | Cat Runner |
|---|---|---|---|
| Track building | pieces in zones inside a region | chunks inside sections, weighted schedule | pooled track pieces with random slots |
| Placement control | distance counters + milestone table | weighted sections by distance + edge matching | randomizers inside prefabs |
| Difficulty ramp | tier 1-9 by distance, tighter gaps, more doubles | pool of sections changes by distance, speed ramp | not decoded |
| Speed | force table by % of max speed | linear 110 to 220 over 179 s | linear min to max per profile |
| Jump / slide | velocity + delay, stumble | ability objects with curves, 0.18 s lane change | height / length + coroutines |
| Power-ups | probability + duration (values hidden) | config per power with 7-level upgrade tables | magnet, shield, jetpack mode |
| Missions | 3 active objectives, 6 missions, chest needs 3 keys | mission sets raise permanent multiplier | trigger objects in the track |
| Score | not decoded | event x (2x) x (sum of parts) | not decoded |
| Revive | faster re-acceleration | key cost doubles (1, 2, 4 ...) [PUBLIC] | Revive class exists |
| Economy data | encrypted | encrypted | not decoded |

---------------------------------------------------------------------
## 8. Starter design for your own runner (STUNT TAKE) built from what was found
These are suggestions modelled on the findings, not values from any game.
1. Speed: start at S, end at 2 x S, linear over about 3 minutes, then cap (Subway: 110 to 220 over 179 s).
2. Difficulty: a milestone table by distance with a tier, obstacle gap range, double-obstacle chance and max back-to-back (copy the shape of the Temple Run 2 table).
3. Placement: sections of hand-made chunks with edge types, picked by a weighted schedule with distance windows and a minimum repeat distance (Subway).
4. Fairness rules: minimum distance after a turn before an obstacle, never two hard events at once, one guaranteed safe lane.
5. Power-ups: config with a duration list per upgrade level; give later upgrades bigger gains. Spawn power-ups at tiered spawn points.
6. Coins: lines and air curves that follow the jump arc; scale the curve with speed.
7. Multiplier: permanent part from missions plus in-run part, and let the 2x power-up double the sum.
8. Revive: doubling cost per use in a run; re-accelerate faster after a revive.
9. Missions: counters on run events; 3 active at a time with replacement cost that grows.
10. Make all numbers data (ScriptableObjects / JSON / remote config), not code.

---------------------------------------------------------------------
## 9. Where everything is on your computer (folder RSE)
- ALL_FINDINGS.md (this file)
- RUNNER_GAMES_FINDINGS.md and HOW_DEVS_SEE_IT.md (earlier, partly overlapping write-ups)
- _analysis/<package>/dump.cs (full class / field / method dump of each game; open in VS Code)
- _analysis/<package>/identifiers.txt (every name in the metadata)
- _analysis/extracts/ (disassembly of the Cat Runner speed functions, summaries of decoded bundles)
- <package>/*.apk (the APK files you pulled)

## 10. Ideas to go further
- Decode which Subway power matches which duration table (needs the script table).
- Read the chunk weights and edge constraints in Subway.
- Run Ghidra on `libil2cpp.so` on your laptop for decompiled views (import script: Il2CppDumper `ghidra.py` + `script.json`).
- Watch what each game downloads at startup on your own phone to see remote config values (only on a device and account you own).
