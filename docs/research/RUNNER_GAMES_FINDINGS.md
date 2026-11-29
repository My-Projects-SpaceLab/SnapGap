# Runner games: static findings (Subway Surfers, Temple Run 2, Cat Runner)

Method: read each APK's `global-metadata.dat` (Unity IL2CPP). It is NOT encrypted in any of the three.
This gives class / field / method NAMES. It does not give method bodies or tuned numbers.
Where a statement below is an inference from names, it is marked (inferred).

Full searchable name lists: `_analysis/<package>/identifiers.txt`

All three: Unity, IL2CPP, arm64. Analytics/remote config libs present (Firebase RemoteConfig in
Subway and Temple Run) => many numbers can be tuned from the server, not only stored in the APK.

---------------------------------------------------------------------
## 1. Subway Surfers (com.kiloo.subwaysurf, build 3.71.11)

### How the track is built
- Chunk based: `ChunkPool`, `ChunkRandomizer`, `ChunkBuilder`, `ChunkAssetPlacer`, `ChunkTrackHandler`.
- `ChunkRandomizer` keeps `_chunkPool`, `_chunks`, `FirstChunk`, `LastChunk`, `NextAnchorPosition`,
  `CleanupDistance` => spawn ahead, anchor the next chunk at the end of the last, clean up behind (object pooling).
- Themed visuals are placed separately from layout: `ChunkThemeAssetRenderer`, `themeAssetsPoolCollection`.
- Layout and obstacle data live in Addressables bundles, not code, e.g.:
  `core_route_config_chunks`, `themes_common_configs_obstacles`, `themes_common_configs_trains`,
  `themes_common_configs_train_blinker`, and per game mode `*_difficulty_config`
  (floor_is_lava, mystery_hurdles, plant_invasion).

### Player movement (ability objects)
- `JumpAbility`, `LaneChangeAbility`, `CollisionAbility` (each with an `...Instance` class).
- Jump fields: `JumpApexTime`, `JumpHeight`, `JumpHeightCurve`, `JumpDistance`, `JumpDiveVelocityY`,
  `JumpLimit`, `JumpHeightMultiplier`, `GravityMultiplier`.
  (inferred) jump is a timed curve (apex time + height curve) with a fast "dive" to cancel it into a roll.
- Lane change fields: `LaneChangeDuration`, `LaneChangeXCurve`, `LaneChangeThreshold`, `LaneChangeSpeedModifier`.
  (inferred) lane switch is a short eased curve, not instant.
- Input forgiveness hints: `JumpOnGroundedLaneChanges`, `JumpOrRoll`, `JumpAhead`.

### Speed / difficulty ramp
- `MinSpeed`, `MaxSpeed`, `MaxSpeedStart`, `MaxSpeedEnd`, `MaxSpeedupDistance`, `Acceleration`, `MaxSpeedAddition`.
  (inferred) the speed cap rises from Start to End over a distance, so speed is distance-driven and capped.
- Note: `DifficultySetups`, `RaceBotSkill` (Terrible..Perfect), league levels (Bronze..Diamond) belong to the RACE mode bots,
  not the endless-run difficulty. Endless difficulty seems to be data configs in the bundles above.

### Collisions / obstacle kinds (names seen)
- `CollisionAbility`, `HighSpeedTrain`, `HighLowCollide`, `HighToLow`, `ClearHitObstacle`, `JumpTrains`.
- Pattern: trains (lane blockers), low barriers (jump), overhead (roll), ramps.

### Powers / pickups
- Jetpack (`JetpackPowerConfig`, `JetpackCoinSpawner`), Magnet (`MagnetPowerConfig`), Super Sneakers,
  Pogo Stick, Double Score / score multiplier, Headstart (`HeadstartTier`, `HeadstartDuration`), Hoverboard
  (`HoverboardPowerType`, `HoverboardCooldown`).
- Each power has a `...PowerConfig` (data) + `...PowerEffect` (behaviour) pair.
- Coins: `CoinSpawner`, `CoinRows`, `CoinsBetweenPathNodes`, `CoinDespawnOffset`.
- Mission / stat counters: `HighestPickUpCoins/Jetpacks/Magnets/SuperSneakers/PogoSticks/DoubleScore`.

---------------------------------------------------------------------
## 2. Temple Run 2 (com.imangi.templerun2)

### How the path is paced (most useful finding)
Spawning is driven by DISTANCE COUNTERS since the last event:
`DistanceSinceLastObstacle`, `DistanceSinceLastJunction`, `DistanceSinceLastMandatoryTurn`,
`DistanceSinceLastOptionalTurn`, `DistanceSinceLastZoneChange`, `DistanceSinceLastZipline`,
`DistanceSinceLastTotem`, `DistanceSinceLastGhost`, `DistanceSinceLastBonusItem`, `DistanceSinceLastCoinRun`,
`DistanceSinceLastObstacleSlideJumpStumble`, `DistanceForFirstCoin`, `DistanceBetweenBonusItems`,
`DistanceToFastTurnSection`, `DistanceToChangeDoubleCoins`, `DistanceToChangeTripleCoins`.
(inferred) the generator enforces minimum gaps between each event type, so nothing stacks unfairly.
- Track is made of pieces/cells: `PieceData`, `PieceInfo`, `CellData`, `PathInfo`, `PathLength`, `PathPostPieces`.
- Zones / regions: `ObjectiveZoneId`, `ObjectiveRegionId`, zone change counter above.
- Chase threat: `DemonMonkey`, `DemonMonkeyPower`. Extras: ziplines, totems, ghosts, junctions (left/right/optional turns).
- Controls include tilt: `DistanceWithTilt`, `AccelerometerNormalized`.

### Speed
- `Acceleration`, `AccelerationCeiling`, `AccelerationLerp`, `DistanceMovementCurve`, `SaveAndRestorePlayerSpeedOnStartEnd`.
  (inferred) acceleration with a ceiling, and speed is saved/restored around events like boosts.

### Jump / boosts / powers
- `JumpVelocity`, `JumpDelayTime`, `JumpPerk`, `JumpsThisRun`, slide + stumble variants.
- Boost: `BoostProbability`, `BoostDistance`, `BoostAcceleration`, `BoostStartSlowDownDistance`.
- Magnet: `MagnetProbability`, `MagnetDuration`. Probabilities => power pickups are random rolls on spawn.

### Missions / objectives
- `ObjectiveType`, `ObjectiveGameplayType`, `ObjectiveTimeType`, `ObjectiveRewards`, `MissionsConfig`,
  `MissionReplaceBaseCost` (pay to replace a mission), `MissionChestUnlock`, `MissionKey`.
- Objectives are filtered by type, time scope and zone.

---------------------------------------------------------------------
## 3. Cat Runner (com.solou.catendless.run)  [smaller game, Subway-like structure]

- Track: `TrackPiece`, `TrackPieceController`, `TrackPieceData`, `LayTrackPieceAsync`, `LayTrackPieces`,
  `ActiveTrackPieces`, `CleanupTrackPieces`, `GetPieceBySpecialTrackPieceType`, pooled via `SpawnPool`.
- Obstacle kinds: `JumpBarrier`, `JumpHighBarrier`, `RollBarrier` / `RollUnderBarriers`, `BumpBarrier`,
  `DodgeBarriers`, `JumpTrain`, `HitTrain`, `HitMovingTrain`, `ObstacleType`, `ObstacleTypeByTag`.
- Speed: `SpeedManager`, `SpeedMode`, `SpeedInfo`, `ActivateHighSpeedInfo` / `ActivateLowSpeedInfo`,
  `SpeedMultiplier`. (inferred) speed has high/low modes that can be switched, e.g. by powers.
- Movement: `JumpHeight`, `JumpLength`, `JumpCoroutine`, `RollCoroutine`, swipe handling (`SwipeDir`, `SwipeInfo`).
- Powers: Magnet, Shield (`ShieldTouches` = hits it can absorb), jetpack mode (a string mentions "jetpack mode" for track chunks).
- Revive: `Revive`, `ReviveNow`. Missions: `MissionType`, `MissionAwardType`.
- `...SingleRun` fields (`JumpSingleRun`, `RollSingleRun`, `MagnetsSingleRun`) = per-run counters feeding missions.

---------------------------------------------------------------------
## Patterns shared by all three (use these in STUNT TAKE)
1. World built from reusable pieces/chunks, spawned ahead, recycled behind (pooling).
2. Fairness enforced by rules/gaps (distance counters in Temple Run, chunk constraints in Subway).
3. Jump/roll/lane change are timed curves with fixed durations, plus input forgiveness.
4. Speed rises with distance toward a cap.
5. Each power = config data + effect behaviour, with a duration and a spawn probability.
6. Missions are counters on run events (coins, jumps, rolls, pickups) with rewards.
7. Most TUNED NUMBERS are data (asset bundles / remote config), not hardcoded in code.

## What this does NOT tell us yet
- Actual numbers (jump time, speed values, spawn probabilities, speed curve).
- Real chunk layouts and obstacle placement lists.
Next step to get them: unpack the Unity asset bundles / `data.unity3d` (e.g. with UnityPy) and read the
config and route/chunk assets. Some numbers may only exist server-side (remote config).


---------------------------------------------------------------------
# PART 2: real numbers from the game data (pass 2)

## Temple Run 2: the actual difficulty curve (region 104, Pirate Cove; from `TRTrackPacing`)
Source: `assets/Bundles/20_03/Track/1/PirateCove_DOTD/0/piratecove_dotdregion.unity3d`.
Distances are in the game's own units. "inherit" means the field is -1 in the data, which I read as
"keep the value from the previous milestone" (inferred from the pattern; the code is not visible).

| Distance | Max piece difficulty | Turn gap (min-max) | Obstacle gap (min-max) | Min gap turn->obstacle | Double-obstacle chance | Max back-to-back | Min gap between coin runs |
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

Reading the table:
- Difficulty is a tier (1 to 9) that unlocks harder track pieces as distance grows. It is NOT only speed.
- Obstacle gap shrinks from 30-80 down to 2.5 by distance 15000 (see the last row in the data), and back-to-back
  obstacles go from 1 to 2 at distance 10000. Double-obstacle chance climbs 0 -> 0.30.
- Turns: optional turns switch on at 750; mandatory turn gaps shrink from 70-120 to 10-60.
- Coin runs: first run limit is 30 coins, spacing shrinks 60 -> 40, then the limit is dropped.
- Fast-turn sections ("FastTurn*"): chance 0.45 (`FastTurnDistanceBetweenPercent`), gap 5-20, up to 250 coins per run.
- A new zone cannot start within 550 units of the last base-zone change (`MinDistanceBetweenBaseZoneChange`).

### Speed model (Temple Run 2)
Speed is not a flat ramp. It is a force-add table by % of max speed:
- Normal run: at 50% of max speed add force 30 ; at 65% of max speed add force 10 ; at 85% of max speed add force 1.5 ; at 100% of max speed add force 0.5
- After a resurrect: at 50% add 30 ; at 65% add 10 ; at 85% add 10 ; at 100% add 5
(inferred) acceleration is strong at low speed and almost zero near max, so you reach ~85% fast, then creep to max.
After a revive the top end re-accelerates much harder (5 vs 0.5 near max), so a revive gets you back up to speed quickly.

### Zone pacing
`ZonePacing` lists, per zone, every track piece with a `Difficulty` and a `SelectionChance`.
Many pieces have chance 0 early (unlocked later or used only as special cases), and a zone has a `MinLength` (200 for the first).

### Collision / death
`TrackPieceCollisionInfo` stores a `DeathType` per collider (12 on the sample pieces) and `ShakeCamera`.
`TrackPiece.EnterPiece` can force coins or a specific pickup onto a piece and can set the player's power points to max
(used for tutorial pieces). So pickups are partly scripted, partly random.

### Not found yet in Temple Run 2
Max speed value itself, power-up durations/probabilities (field names exist in code: `MagnetDuration`, `BoostProbability`),
mission and reward tables. These are likely in the main data files or fetched from remote config.

---------------------------------------------------------------------
## Subway Surfers: what the data shows (pass 2)
Source: `gamemodes-builtin_assets_core_route_config_chunks` and `themes_common_configs_*` bundles.
- Track data = ~4,700 prefab components describing chunks. Chunks are lane grids: left / middle / right lanes per cell,
  cell depth 16 units (`_cellDepth: 16`). 276 chunk lane groups found.
- Obstacle types registered in the common obstacle config (each preloaded 2x in the pool):
  barrier_jump, barrier_roll, barrier_full, barrier_standard, bush, pillar, powerBox, dumpster, train_platform, lightSignal.
- Train types: static (1, 2, 3, 5 wagons), moving (3, 5 wagons), falling (1, 2, 3, 5), ramp, plus a pre-portal variant.
  Moving trains carry `_speed` and `_wagons` fields (sample: speed 1.0, 3 wagons).
- Chunk contents seen by name: Coin_Line_N_over_M, Coin_Single, CoinCurve, Pickup_SpawnPoint in tiers
  Easy / Medium / Special, Blocker_Jump / Blocker_Roll / Blocker_Standard, Train_Static / Moving / Ramp / Blinker.
  (inferred) pickups spawn at tiered spawn points, so power-ups are placed by tier, not anywhere.
- Spawn controls found in chunk data: `_activationProbability` (199 records), `_spawnGroup`, `_preserveWhenFlyoverDistance` = 600
  (an element can be switched off while a jetpack/flyover is active, and is kept for 600 units after).
- `PassTrigger` objects (295) mark where a obstacle counts as passed/cleared (used for stats and near-miss style missions, inferred).
- Not found: speed numbers, power-up durations and upgrade tables, mission/reward tables. They are in other
  configs or remote config; the powerup bundle I opened only held camera smoothing data.

---------------------------------------------------------------------
## Cat Runner: what the data shows (pass 2)
Source: `assets/bin/Data/data.unity3d` (103 MB, 72,414 objects).
- Its gameplay classes are mostly empty marker components, so the design is in prefab layout:
  `TrackObject` x20,136, `FlagObject` x6,800, `RandomizerOne` x2,312, `SpawnObject` x834, `OnTriggerObject` x236, `MissionTrigger` objects x1,051.
- `RandomizerOne` (inferred from the name): picks ONE child out of a group at random. This is how each track piece varies.
- About 296 track pieces. Each carries the same set of prop slots (shield, clock, medal, candy, strawberry, duck...) x296, i.e. one pickup
  slot set per piece, with the randomizer choosing which one appears.
- Obstacles by name: `blocker_roll`, `collider stumble`, trains (`train_sub`, `train_standard`, `train_cargo`), buses, cars, `cat_circus_obstacle`.
- Coins: `coinLine`, `coinJump` (coins arranged along the jump arc, to guide the player), `coin placeholder`.
- `MissionTrigger` objects are placed inside the track, so missions are completed by running through placed triggers.
- 208 `speedup` objects: speed-up zones placed on the track (inferred).
- Collectible `star` objects x7,145.

---------------------------------------------------------------------
## What I could and could not get
Got: the real Temple Run 2 difficulty and speed model; Subway's chunk grid, obstacle and train lists, spawn controls; Cat Runner's piece and pickup layout.
Did not get: Subway/Cat Runner speed numbers, power-up durations, mission and reward values, store prices and economy.
Reasons: those values are server-driven (Firebase Remote Config is bundled) or compiled into IL2CPP native code.
Next possible steps: (a) decode Subway's other config bundles one by one, (b) read native code with Ghidra from the shipped `libil2cpp.so`
using the metadata names, (c) capture what the games download at start-up on your own device with a proxy to see remote config values.

---------------------------------------------------------------------
# PART 3: Subway Surfers real tuning (pass 3, from the `gamemodes` bundles)
Sources: `core_game_config_core_character`, `game_config_powers_main`, `core_game_config_spawners_*`,
`core_game_config_death`, `core_game_config_core_stumble`, `core_route_config_sections` (all inside the APK).
Note: ability values have an `On` flag. Only values with On = 1 are applied; On = 0 values are unused placeholders.

## Speed
`DefaultSpeedConfig` (id "default"): start speed 110, end speed 220, `speedIncreaseTime` 179 s, curve = straight line (0,0)->(1,1).
So base speed rises LINEARLY from 110 to 220 over about 3 minutes, then stays at 220 (the clamp is inferred from the cap in the class).
Speed abilities (added on top; min = addition at start speed, max = addition at end speed, fade inferred):
| Ability | Min add | Max add | Other |
|---|---|---|---|
| highspeed | 25 | 10 | |
| superhighspeed | 50 | 20 | |
| 50percentslowdown | | | speed x 0.5 |
| raceboardspeed | | | speed x 1.6 |
Lane change: fastlanechange = 0.18 s; jetpacklanechanging = 0.54 s (jetpack steering is slower and floatier).

## Jump and movement abilities (only On=1 values)
- doublejump: jump limit 2.
- highjump: air jump height 9.0, jump height multiplier 2.0, custom jump curve.
- LowGravity mutator: jump height multiplier 1.6, custom jump curve.
- glider: glide time 1.5 s, gravity -25 while gliding.
- nogravity: gravity multiplier 0.
- shrink: collider height x 0.5. teleportcollision: ignores lower and corner collisions.
- Collision classification: frontal impact threshold -0.8, floor impact threshold 0.8 (dot product, inferred).

## Power-up durations (seconds; -1 = no timer, inferred)
Records have no names in the bundle, so power names are NOT confirmed. The patterns:
- 7-level upgrade tables (four of them, matching the four upgradeable pickups, inferred):
  three at 10 / 11.5 / 13.4 / 15.8 / 19 / 24 / 30 and one at 8 / 9 / 10.5 / 12.5 / 15 / 19 / 25.
  Each upgrade adds more time than the last (+1.5, +1.9, +2.4, +3.2, +5, +6), so late upgrades are worth more.
- 3-level tables: 4 / 6 / 8 and 6 / 8 / 10. Fixed: 15 (several), 30 (several), 5, 2.8, and a 30 / 90 two-level table.
- One power has a 5 s cooldown with a 30 s duration.

## Pickups and spawners (pickup type IDs)
1 coin, 2 key, 101 magnet, 102 2x score, 103 super sneakers, 104 jetpack, 105 pogo stick, 106 mystery power, 201 shield,
301 mystery box, 302 super mystery box, 303 / 304 letter tokens, 305 season token, 306 assembly ingredient, 401 time booster,
501-503 chase targets (normal / big / negative), 603 board charge, 604 race power, 701 city tour, 702 in-run collectible.
- Coin patterns: lines of 2 to 10 coins, and AIR CURVES of 7 coins whose shape scales with speed (scaleT 0 to 1) so
  coins follow the jump arc at any speed.
- Jetpack coin spawner: coins 6 units up, 30 units apart, 3 coins between path nodes. Pogo: 15 rows of coins starting 58 units ahead.

## Death and stumble
- Default stumble: duration 5 s, death delay 0.2 s. Race mode: no stumble delay.
- Death animations catch up in 0.69 s (0.96 s for the third type).

## Route generator
Sections are the unit: 49 sections, each with a list of chunks plus constraints. Names show the design vocabulary:
Start / Mid / End subsections for 1-track and 2-track runs; Intro, Epic, Choice, Bonus_Short / Bonus_Long, Ramp_1 / Ramp_2,
Train_Tops (static, moving, moving-combined, moving-multiple), Tunnel, Pogostick, JetpackLanding, HeadstartLanding,
PrePortal, Sponsored, Fallback. So the track is a sequence of themed sections, and special moments (landing after a headstart or
jetpack) have their own sections. The constraint values (weights / rules) point to other objects I did not decode.

## Still unknown
Which power is which duration table; section weights and the rules that pick the next section; mission and reward values.

---------------------------------------------------------------------
# PART 4: Subway Surfers route schedule, score formula, economy (pass 4)

## 4a. How the endless route is scheduled (from `default_route_config`, decoded from the APK)
`DefaultRouteConfig` -> `DefaultWeightedScheduler`. Z = distance along the track (unit not confirmed).
Entry fields: Weight, MinimumZ, MaximumZ (0 = no upper limit, inferred), Priority (all 0 here), IsUnique (all 0).
`_minimumRepeatDistance` = 1900 (the same section cannot repeat within 1900 units).
Special sections: intro = Section_Intro, headstart landing = Section_HeadstartLanding,
jetpack landing = Section_JetpackLanding, fallback = Section_Fallback.

Entries (weight, distance window):
- 0-200: Section_Start (weight 0, so it is placed by rule, not rolled).
- 200-4000: B-S-B, Choice, S-B-S-B, S-S, S-S-S-S, Train_Tops_1, Train_Tops_2 (100 each).
- 400-4000: Tunnel_NoTrain (100).
- 3000+: Tunnel (300, never expires).
- 4000-7500: 1_Track (300), Epic (200), Ramp_1 (100), 2_Tracks (100), Train_Tops_Moving / _Combined / _Multiple (100 each).
- 7500+: Bonus_Long (100), Bonus_Short (100).
- 8000+: five "4_Units_3_Tracks" sections (100 each).
- 8000-12000: Epic_Various (170). 12000+: Epic_Various (200).
- 12000+: Ramp_2, Short_1_Track, Short_2_Tracks, Short_Train_Tops_Moving / _Combined / _Multiple (100 each).
- Pogostick appears in many separate windows with weight 55-80 (70 at 200-400, 60 at 400-3000, 70 at 3000-4000,
  55 at 4000-7500, 60 at 7500-8000, 80 at 8000-12000, 55 at 12000+).

Chance of each section (weight / total, ignoring the repeat rule): at Z=300 the 7 basic sections are 13.0% each and Pogostick 9.1%.
At Z=3500 Tunnel is 25.6%. At Z=5000 1_Track and Tunnel are 22.1% each, Epic 14.8%. At Z=7600 only 4 entries remain and
Tunnel is 53.6%. At Z=13000 there are 16 entries; Tunnel 16.2%, Epic_Various 10.8%, most others 5.4%.
Reading: early game = short list of simple sections; each distance band swaps the pool (older ones drop out), and
two things never leave once unlocked: Tunnel (from 3000) and Bonus sections (from 7500). Variety (entries) grows from 8 to 16.
Within a section, chunks are picked by the iterator type (random one / shuffled "deck" / rolling no-repeat / sequential /
alternating / composite) and chunk edges only join when their left/right boundary types match.

## 4b. How the score multiplier is built (disassembled `CoreRunMultiplier.RunMultiplierUpdate`)
    TotalMultiplier = EventMultiplier x (2 if 2x-score power-up active else 1)
                      x ( MissionSetMultiplier + UpgradeMultiplier + TemporaryBaseMultipliers
                          + MysteryPowerupMultiplier + ScoreBoosterMultiplier )
- MissionSetMultiplier = permanent multiplier from completed mission sets (type PermanentMissionSetMultiplier).
- UpgradeMultiplier / TemporaryBase = permanent upgrades plus crew, collection and equipped-item bonuses (names from the code;
  the exact split inside was not decoded).
- ScoreBoosterMultiplier = value from a tier list (`_boosterTierMultiplier`, updated by `UpdateScoreBoosterTier`).
- The 2x power-up DOUBLES the whole sum, it does not add to it.
Multiplier types in the code: None, PermanentMissionSetMultiplier, BonusCrewMultiplier, EquippedMultiplier, InRunMultiplier.

## 4c. Economy: what is NOT readable from the APK
The 45 files in `assets/tower/gamedata/` (shop, products, missions, loottables, spawnchances, runconfiguration, boards,
characters, scheduler ...) are encrypted. I did not decrypt them. So exact store prices, upgrade costs, loot odds and
random-price rules are not in this report.

## 4d. Economy facts from public sources (community pages, may be out of date for version 3.71.11)
- Revive with keys ("Save Me"): 1 key, then 2, then 4, doubling each time in one run (official Sybo support page).
  https://sybo.helpshift.com/hc/en/3-sybo-support/faq/148-keys
- Mission sets: each completed set raises the permanent score multiplier by 1 (older guides say up to x30; the cap may have changed).
  https://kiwix.lema.org/wikihow_en_maxi_2023-03/Get-a-High-Score-on-Subway-Surfers
- Score Booster: community wiki says it adds 5, 6 or 7 to the multiplier (matches the tier list in the code).
  https://subwaysurf.fandom.com/wiki/Power-Ups  Older guides priced it at 3,000 coins: https://www.levelwinner.com/?p=3357
- Coin score per community wiki: coins x multiplier x 2. https://subwaysurf.fandom.com/wiki/File:OWTGC2.jpg
- Mystery box 500 coins (guide): https://theriagames.com/?p=127161
- Premium character skins up to about 60 keys (guide): https://www.pocketgamer.com/subway-surfers/characters
- Hoverboard protects for about 30 seconds (guide): https://gamingonphone.com/guides/subway-surfers-beginners-guide-and-tips
  This fits one of the 30 s power configs with a 5 s cooldown found in the data (inferred match, not confirmed).
