# How a developer / reverse engineer sees a Unity game (worked on your 3 games)

The three games are Unity IL2CPP builds. The C# code was converted to C++ and compiled to `libil2cpp.so`.
You cannot "open the C#". A reverse engineer works in layers, from easy to hard:

| Layer | Tool | What you get | Done here |
|---|---|---|---|
| 1. Names | `global-metadata.dat` | class / field / method names | yes (Part 1) |
| 2. Structure map | Il2CppDumper | `dump.cs`: every class, field type + offset, method + address (RVA) | yes, all 3 games |
| 3. Serialized data | UnityPy | values saved in scenes, prefabs, bundles | yes (Part 2) |
| 4. Machine code | disassembler (Ghidra / capstone) | the real logic of one method | yes, 2 methods (below) |
| 5. Live values | debugger / hook at runtime | values while the game runs | not done |

Files: `_analysis/<package>/dump.cs` (open in VS Code, search for a class). Each method has `// RVA: 0x...`,
which is where its machine code lives in `libil2cpp.so`.

## Worked example: Cat Runner speed (from layers 2 + 4)
`dump.cs` shows a class `SpeedManager` with five SpeedInfo slots and three fields each:

    SpeedManager: normalSpeed, raceSpeed, sprintSpeed, highSpeed, lowSpeed, addSpeed
    SpeedInfo:    float min; float max; float rampUpDuration

Disassembling the ARM64 code (files in `_analysis/extracts/`) gives the real formulas:
- `GetAcc(info)`          = (info.max - info.min) / info.rampUpDuration
- `SetSpeed(t, info, up)`:
    - if t >= rampUpDuration: return up ? max : min  (clamped)
    - else up:   min + (max - min) * t / rampUpDuration   (linear ramp up)
    - else down: max + (min - max) * t / rampUpDuration   (linear ramp down)
So Cat Runner speed is a LINEAR ramp between min and max over a set time, with separate profiles for
normal / sprint / high-speed / low-speed. The `Speed` class (state machine) switches profiles:
`ActivateSprintSpeed`, `ActivateHighSpeedInfo`, `ActivateLowSpeedInfo`, `ActivateHalo` (halo = invincible dash, inferred).
The numbers min/max/rampUpDuration are not in the data files I could read, so they are set at runtime or by config.

## Temple Run 2: how its tuning is organized (layer 2 constants)
The game reads tuning from "config data" classes keyed by short codes (remote/promo config), with defaults compiled in:
- `MissionsConfigData`: MaxMissionCountDefault = 6, KeysRequiredToUnlockChestDefault = 3,
  ReplaceBaseCostDefault = 1, ReplaceCostModifierDefault = 2 (replace-mission cost grows by a modifier).
- `ObjectivesManager`: MaxActive = 3 objectives at a time, BaseScoreMultiplier = 10. Config file names "Objectives.txt" / "Missions.txt".
- `PerfectCoinStringConfigData`: DefaultMaxStreak = 20 (coin chain streak cap) and a flag `MagnetCountsForPerfect`.
- `RegionSpeedConfigData`: speed and max speed are PER REGION (keys REK, SPK, MSPK).
- `SpeedMonthFeatureConfigData`: event that changes power-up duration, slow-down duration, shield duration, coin/gem/totem doublers.
- `GlobalCoinCurrencyConfigData`: default coin drop percentage = 100.
- `CoinManager`: NearPlayerRadius = 2.5; `CoinCornerRecenter`: coins re-centre 20 units after a turn.
The shipped `GameConfig` and `config` text assets are ENCRYPTED. I did not try to break that protection, so the
real tuned values stay unread.

## Subway Surfers: collision and speed (layer 2 constants)
- `CharacterCollision`: `_frontalImpactThreshold = -0.8`, `_floorImpactThreshold = 0.8`.
  (inferred) the hit direction is classified by a dot product: below -0.8 is a head-on crash, above 0.8 is landing on a surface.
- `CharacterSpeedConfigCollection` with a "default" config id: speed is per-character data, not one constant.
- Race-mode bots: `RacerPowerUsageSpeedDrink` (SpeedMultiplier 0.1, MinSpeedForUsage 10), `RacerPowerUsageJumpAhead`
  (checks obstacles 50 to 400 ahead). Useful as a model of "AI uses power-ups by tactics".
- Revive: `ReviveStateTryStart` waits 1 second (revive) or 2 seconds (no revive) before the end screen.
- FTUE: 3 free hoverboards in the tutorial.

## Layer 5 (what a debugger adds), not done
Hooking the running game (Frida, or a debugger on a rooted device) shows live values of min/max/rampUpDuration, spawn rolls, etc.
I did not do this: it means running modified code inside the live game on your phone.
A safer equivalent for study is to read the same fields statically (above) or compare the phone's behaviour with a stopwatch.

## Repeat it yourself on Windows
1. Il2CppDumper (GitHub: Perfare/Il2CppDumper, v6.7.46 works for metadata v31): run it, choose `libil2cpp.so`, then `global-metadata.dat`.
   `libil2cpp.so` is inside `split_config.arm64_v8a.apk` at `lib/arm64-v8a/`.
2. Open `dump.cs` in VS Code.
3. For machine code: Ghidra, import `libil2cpp.so` (ARM64), run `ghidra.py` from the dumper with `script.json`, jump to the RVA.
