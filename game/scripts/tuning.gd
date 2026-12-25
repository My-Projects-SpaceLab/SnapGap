extends RefCounted
## SnapGap: every number the game plays by, in one file. Edit here, nowhere else.
## Units: metres and seconds. The runner is 1.0 m tall. Physics runs at 120 ticks per second.
## After changing gameplay numbers, run:  python3 tools/sim.py  and  python3 tools/sim.py --skills

# ============================ SPEED ============================
# Smooth curve: speed = START + GAIN * (1 - e^(-metres / SCALE)). Never steps.
#   0 m: 8.0  |  300 m: 8.6  |  600 m: 9.2  |  1,000 m: 9.8  |  2,000 m: 11.0  |  cap 13.0 m/s
const SPEED_START := 9.0
# D61: speed by distance, straight lines between these points (m, m/s). Edit freely.
# D72 (owner): training at 8; then 10 m/s by ~30 s, 11 by ~45 s, then +1 every 200 m up to 14 (~95 s).
# 2026-12-09 (studio plan, step 1 "rush"): start fast and never stop rising: 9 m/s at once, 10.5 by 60 m,
# 14 by 1,000 m, then +0.5 m/s about every 800 m up to 16 m/s at 4,500 m (the sections were checked
# at 15 and 16 m/s with tools/human_test.py; only s147 fails at 16, so it is kept out above 15.6).
# D148 owner: start at 7, quickly 8, then up smoothly to the old curve (was [0, 9], [60, 10.5])
const SPEED_KNOTS_OLD := [[0.0, 9.0], [60.0, 10.5], [250.0, 11.5], [450.0, 12.5], [700.0, 13.5], [1000.0, 14.0], [1600.0, 14.5], [2400.0, 15.0], [3400.0, 15.5], [4500.0, 16.0]]
const SPEED_KNOTS_D148 := [[0.0, 7.0], [15.0, 8.0], [90.0, 10.5], [250.0, 11.5], [450.0, 12.5], [700.0, 13.5], [1000.0, 14.0], [1600.0, 14.5], [2400.0, 15.0], [3400.0, 15.5], [4500.0, 16.0]]
# D160 owner: 12 at 450 m, 13 at 800, 14 at 1,500, 15 at 3,000, 16 at 5,000 (the start is the same as D148)
const SPEED_KNOTS := [[0.0, 7.0], [15.0, 8.0], [90.0, 10.5], [250.0, 11.5], [450.0, 12.0], [800.0, 13.0], [1500.0, 14.0], [3000.0, 15.0], [5000.0, 16.0]]
const RUN_START_SPEED := 5.5          # a run starts already moving (was 0: standing), then eases up to the curve
const SPEED_GAIN := 7.0               # top speed = start + gain (16 with start 9); the curve itself is SPEED_KNOTS
const SPEED_SCALE := 2200.0
const TUTORIAL_SPEED := 1.0           # tutorial runs at start speed
const ACCEL := 3.0                    # speed moves toward its target by at most this (m/s per s)
const DECEL := 2.0

# ============================ VIEW ============================
const VIEW_H_M := 12.5                # metres visible vertically (16:9 -> 22 m wide)
const GROUND_FRAC := 0.75             # (old fixed ground line; the view now keeps VIEW_BELOW_M under the ground)
# D86 smart zoom (owner: "things look small"): close up when slow, back out as speed grows so you
# always see far enough ahead: 9.5 m tall at 8 m/s (1.65 s ahead), 12.5 m at 14 m/s (1.24 s ahead).
# D92 owner: "zoom a little": ~10% closer (9.0 / 11.25 m) and the runner a bit further left (18%), so
# you still see nearly as far ahead: 1.64 s at 8 m/s, 1.17 s at 14 m/s.
# Step 2 (owner: "closer, things bigger"): 8.0 m tall at 9 m/s, 10.2 m at 16 m/s, runner at 15%
# (you still see ~1.0 s ahead at 16 m/s and ~1.4 s at 9 m/s)
const ZOOM_NEAR_H := 8.0
const ZOOM_FAR_H := 10.2
const ZOOM_RATE := 0.6                # metres of view per second the zoom may change (smooth)
const VIEW_BELOW_M := 3.0             # always this much visible under the ground (under-ground layers)
const RUNNER_FRAC := 0.15             # step 2: runner at 15% of the width (D92: 18%)

# ============================ RUNNER ============================
const HITBOX_W := 0.44
const HITBOX_H := 0.86
const DRAW_W := 0.6
const DRAW_H := 1.0
# D64: the character evolves with your best distance (forms drawn in main.gd draw_runner)
# D67: evolution by crystal shards (not by distance).
#   every ITEM_STREAK Perfect throws in a row = 1 shard
#   a new best distance (the run must reach ITEM_BEST_MIN_M): +1, or +2 if it beats it by more than ITEM_BEST_BIG_M
#   (the first time you pass ITEM_BEST_MIN_M counts as a big one)
const FORMS := [
	{"name": "GAPPI", "items": 0},
	{"name": "GAPSTER", "items": 50},   # D130 owner: 50 crystals in total
	{"name": "GAPLORD", "items": 80},   # D130 owner: 80 crystals in total (no coin price)
]
const ITEM_STREAK := 5               # owner: 7 was out of reach
const ITEM_BEST_MIN_M := 1000.0
const ITEM_BEST_BIG_M := 300.0
const DT := 1.0 / 120.0               # physics tick (project setting physics_ticks_per_second)

# ============================ JUMP ============================
# Designed by result:
#   tap  (release at once) = 0.86 m high, 400 ms in the air
#   hold (full)            = 1.56 m high, 617 ms in the air
#   in between             = smoothly higher the longer you hold (0.08 s -> 1.13 m, 0.2 s -> 1.43 m)
# Letting go switches to the heavier gravity for the rest of the rise (rounded, not a dead stop).
const JUMP_V := 9.0
const G_HOLD := 25.3                  # rising while held
const G_RELEASE := 45.0               # rising after letting go
const G_FALL := 45.0                  # falling
const MAX_FALL := 18.0
const COYOTE := 0.085                 # late-jump grace after running off an edge (s)
const JUMP_BUFFER := 0.12             # a tap this long before landing still jumps (s)
const APEX_VY := 1.0                  # |vertical speed| below this = "at the top" (coach cue)
# Forgiving landing on bricks and steps ("if it looks like you're on it, you're on it"):
const LAND_GRACE_X := 0.2             # a brick / step counts this much wider on each side for landing
const LAND_SNAP_UP := 0.25            # feet up to this far BELOW the top still pop up onto it...
const LAND_SNAP_VY := 2.0             # ...when rising slower than this (near the top) or falling
const JUMP_HINT_STAGES := 2           # stages 0..2 show a glowing hint on the ground at take-off spots
const AIR_ASSIST := 0.12              # gravity 12% lighter while in the air near a wall you have holed...
const AIR_ASSIST_M := 3.0             # ...from this far before it until you are through

# ============================ MAGIC HOLE ============================
const THROW_RANGE := 10.0              # step 2 (owner's friend): you can throw from a bit further (was 8)
const RECHARGE_M := 2.1               # recharge = this many metres of running...
const RECHARGE_MIN := 0.12            # ...but never less than this (s)
const RECHARGE_MAX_FRAC := 0.45       # ...and never more than 45% of the time to the next wall
const THROW_EARLY_FIRE := 0.10        # a tap in the last 0.10 s of recharge fires when ready
const HOLE_H := 1.4                   # normal floor hole height
const HOLE_OPEN_S := 0.12             # the ripple: contact before it finishes = too late
const LATE_GRACE_S := 0.04            # a throw up to this much too late still opens just in time (no points)
const SNAP_SHRINK_S := 0.25           # the top comes down over this time and crushes
const AIR_HOLE_MIN_Y := 0.30          # feet above this when the hole locks = air hole
# The hole appears at the click; its height locks when the ripple finishes.
# Extra room around the body = stage air_margin x grade factor:
const AIR_GRADE_ROOM := {"perfect": 1.0, "good": 0.7, "early": 0.45, "late": 0.45}
const BULLSEYE_M := 0.12              # pass within this of the air hole's centre = bonus
const BULLSEYE_POINTS := 10

# ============================ PIECES ============================
const WALL_H := 5.0
const NEW_WALLS := true                # D150 owner: the new pillar walls (false = the old tiled walls; dev key P)
# D62: wide walls. The hole is a tunnel: it stays open longer by exactly the run through the
# extra width (+ WIDE_OPEN_EXTRA_M), so the margin in metres is the same and in seconds it shrinks
# as speed grows. Inside when it closes = stuck. In sections, set a wall's width_m (0.5 = normal).
# D68: new pieces, brought in one by one with distance (see STAGES / PATTERNS)
#   wood wall: 1.5 m thick and its hole closes sooner ("STUCK")
#   red wall: thin, but its hole snaps shut fast: throw late (Perfect)
#   drop wall: falls from the sky DROP_LEAD_S before you reach it; it can be holed only once it has landed
#   spring pad: launches you, always the same high arc (light gravity on the way up)
#   crumbling brick: falls CRUMBLE_S after you land on it
const DROP_LEAD_S := 0.95          # owner: the falling wall lands early enough for an early / good throw (was 0.55: often only late)
const DROP_FALL_S := 0.10
const DROP_FROM_Y := 7.0
const SPRING_V := 11.5
const SPRING_W := 1.2
const SPRING_H := 0.18
const CRUMBLE_S := 0.4
const WIDE_WALL_W := 3.0
const BIG_WALL_W := 4.5
const WIDE_OPEN_EXTRA_M := 1.0
# D154 owner: the shortest a hole can ever be, in seconds of early throw (speed + stage + wall type stacked
# too far late in a run). Early in a run the holes are longer than this anyway (no change there).
const HOLE_FLOOR_S := {"brick": 0.25, "red": 0.15, "wood": 0.15}
const WALLS := {
	"brick": {"thick": 0.5, "open_m": 9.6, "death": "CRUSHED"},
	"glass": {"thick": 0.3, "open_m": -1.0, "death": "SMASHED INTO GLASS"},   # hole never closes
	"wood": {"thick": 1.5, "open_m": 7.8, "death": "STUCK"},          # D68: harder than brick, fair (sim)
	"red": {"thick": 0.5, "open_m": 7.0, "death": "CRUSHED"},           # D68: snaps fast: throw late
}
const HURDLE_H := 0.5
const HURDLE_W := 0.3
const FALL_DEATH_Y := -3.0            # below the lowest under-ground bricks
# Air pieces are placed on the real held-jump path:
const AIR_CONTACT_AFTER_PEAK := 0.05  # the wall is touched this long after the top of a held jump
const AIR_HURDLE_AT_S := 0.15         # the hurdle in front is reached this long after take-off
const BRIDGE_PIT_LEAD_S := 0.04       # bridge gap starts this long after take-off
const BRIDGE_PIT_TAIL_S := 0.15       # ...and ends this long after the wall
# Floating bricks (one-way: jump up through them, land on top) [bottom, top]
const BRICK_LOW := [0.95, 1.25]       # run under it; a hold reaches the top
const BRICK_HIGH := [2.2, 2.5]        # reachable from the low row
const BRICK_UNDER := [-1.55, -1.25]   # inside a gap: drop onto it, run, hold-jump back up to the ground
const BRICK_UNDER2 := [-2.8, -2.5]    # deeper: reach the ground via the BRICK_UNDER layer
const BRICK_ROW_LEN := [3.0, 4.5]
const BRICK_ROW_LEN_S := 0.35         # a row is at least this many seconds of running long
const BRICK_TAKE_S := 0.30            # take off this long before reaching a row
const STAIRS_LOW_LEN_S := 0.8         # low row of the stairs: room to land and jump again
const STAIRS_LOW_LEN_ADD := 1.0
const STAIRS_OVERLAP := 1.0           # high row starts this far before the low row ends
const BRICK_GAP_ROW_LEAD := 0.3       # brick row over a wide gap starts a bit before the jump's top
const BRICK_GAP_RUN_S := 0.45         # time running on that row before jumping off
const BRICK_GAP_RUN_MIN := 2.0
const BRICK_GAP_JUMP_OFF_S := 0.05
const BRICK_GAP_AFTER_FRAC := 0.45    # gap after the row = this x a full jump
# Steps (solid blocks on the ground; their side trips you; tap pieces)
const STEP_H := 0.5
const STEP_H2 := 1.0
const STEP_W := 2.5
const STEP_W_S := 0.4                 # a step is at least this many seconds of running long
const STEP_TAKE_S := 0.20            # centre of the step jump window (tools/sim.py)

# ============================ COINS ============================
const COIN_R := 0.25
const COIN_SPACING := 0.8             # along a jump path
const COIN_LINE_GAP := 0.7            # on the ground / on top of blocks
const COINS_AFTER_WALL := 3
const COINS_HURDLE := 3
const COINS_PIT := 5
const COINS_AIR := 5
const COINS_ON_BLOCK := 3

# ============================ POWER-UPS ============================
# One every POWER_EVERY_M metres (random in range), first after POWER_FIRST_M,
# always on the harder path (top of a jump, on bricks). Never two close together.
const POWER_FIRST_M := 250.0
const POWER_EVERY_M := [140.0, 220.0]   # (old rule, kept for the coin lab)
# D75 (owner): the next power-up comes 200, 350 or 400 m after the last one (random), on a coin spot of
# whatever comes next (section or pattern); random type. In the Hard area (from HARD_FROM_M) one every
# HARD_POWER_M, mostly shields. Mercy: die in the same section MERCY_DEATHS (5-7) times and the next
# time it comes, a shield waits in it (once, then the count starts again).
const POWER_SPACING := [280.0, 350.0, 400.0]   # D136 owner (was 350 / 450 / 550): a little more often
const HARD_FROM_M := 2600.0           # step 1: hard area earlier (was 3,500 m)
const HARD_POWER_M := 500.0
const HARD_SHIELD_P := 0.6
const MERCY_DEATHS := [5, 7]
# D76: sections come in difficulty runs, not one by one (each run picked at random; a difficulty the
# stage does not use becomes the nearest one it does)
const DIFF_RHYTHMS := [
	["easy", "easy", "medium"], ["medium", "medium", "hard"], ["hard", "hard", "easy"],
	["medium", "easy", "hard", "medium"], ["easy", "medium", "medium"], ["hard", "medium", "hard", "easy"],
	["medium", "medium", "medium"], ["easy", "hard", "medium"],
]
# D149 owner: MADNESS = the Mystery Orb. From ORB_FIRST_M, one orb every ORB_SPACING metres on a coin spot.
# Touch it and a random effect starts (good or bad; you only find out when you take it). D150: every effect
# counts 3-2-1 first ("?" spins at 3, the effect shows at 2), then starts smoothly. Good ones last 10 s,
# bad ones 15 s (Super Speed 10 s). "in" / "out" = seconds to ease in / back to normal.
# ORB_POOL = what can come out; ORB_SPARE = built and working, kept out of the draw for now (a later design).
const ORB_INTRO_M := 600.0           # D150 owner: the first orb (a taste) at 600 m
const ORB_FIRST_M := 1000.0           # then from 1,000 m one every ORB_SPACING metres
const ORB_SPACING := [290.0, 310.0]   # D150 owner: every ~300 m
const ORB_WARN_S := 3.0               # D150 owner: 3 ("?" spins), 2 (it shows what you got), 1, then GO
const ORB_REVEAL_S := 1.0             # the "?" spins this long before the effect is shown
const ORB_CALM_BEFORE_S := 3.0        # D150 owner: breathing room: no new piece for ~3 s after the orb's piece
const ORB_CALM_AFTER_S := 1.5         # ...and a short calm when the effect ends
const ORB_POWER_GAP_M := 120.0        # a power-up and an orb never come closer than this
const ORB_R := 0.45
const ORB_EFFECTS := {
	"goldrush": {"name": "GOLD RUSH", "sub": "Coins x3  -  every Perfect pays", "time": 10.0, "good": true, "in": 0.3, "out": 0.5, "col": Color(1.0, 0.82, 0.3)},
	"slowmo": {"name": "SLOW-MO", "sub": "Time slows down", "time": 10.0, "good": true, "in": 0.8, "out": 1.5, "col": Color(0.45, 1.0, 0.55)},
	"auto": {"name": "AUTO PERFECT", "sub": "Holes snap by themselves", "time": 10.0, "good": true, "in": 0.3, "out": 0.3, "col": Color(0.75, 0.5, 1.0)},
	"swapped": {"name": "SWAPPED", "sub": "Jump and Snap switch places", "time": 15.0, "good": false, "in": 0.2, "out": 0.2, "col": Color(0.78, 0.45, 1.0)},
	"blackout": {"name": "BLACKOUT", "sub": "Only Gappi's light shows the way", "time": 15.0, "good": false, "in": 1.0, "out": 1.2, "col": Color(0.6, 0.5, 1.0)},
	"upside": {"name": "UPSIDE DOWN", "sub": "The world flips", "time": 15.0, "good": false, "in": 0.7, "out": 0.7, "col": Color(0.4, 0.85, 1.0)},
	"speed": {"name": "SUPER SPEED", "sub": "Everything speeds up", "time": 10.0, "good": false, "in": 1.5, "out": 2.5, "col": Color(1.0, 0.4, 0.3)},
	"mirror": {"name": "MIRROR RUN", "sub": "The world turns around", "time": 12.0, "good": false, "in": 0.7, "out": 0.7, "col": Color(1.0, 0.45, 0.8)},
}
const ORB_POOL := ["goldrush", "slowmo", "auto", "swapped", "blackout", "speed"]
const ORB_SPARE := ["upside", "mirror"]     # D153 owner: both set aside; a better new effect later
const ORB_SLOWMO_SCALE := 0.7         # game time x0.7 (the same jumps, just slower)
const ORB_SPEED_SCALE := 1.3          # game time x1.3 (the same jumps, just faster: fair)
const ORB_GOLD_COIN_MULT := 3
const ORB_GOLD_PERFECT_COINS := 5
const BLACKOUT_LIGHT_M := 5.0         # the light around Gappi (radius, metres), centred a little ahead
const BLACKOUT_DARK := 0.93
# D149 owner: SO CLOSE replay: the last REPLAY_S seconds of the run are kept; a crash just short of the
# record plays them before the card (normal speed, then slow motion for the last REPLAY_SLOW_S).
# The replay button on the game-over card plays them any time. Tap = skip.
const REPLAY_S := 4.5                 # D151 owner: 1-2 s more of good play before the crash (was 3.0)
const REPLAY_SLOW_S := 1.0
const REPLAY_SLOW_SCALE := 0.3
const REPLAY_HOLD_S := 0.5            # the crash moment stays still a little at the end
const REPLAY_AFTER_S := 1.2           # D151 owner: keep recording after the hit (the dizzy Gappi, till the last moment)
const REPLAY_SLOW_AFTER_S := 0.35     # D151: slow motion runs a little past the hit, then normal speed again
const REPLAY_ZOOM_S := 2.0            # D151 owner: the camera pushes in only for the last 2 s of the video
const REPLAY_AUTO := true
const SHARE_ZOOM := 0.72              # D180: the shared video shows this part of the replay window (smaller = closer to Gappi)
const REPLAY_EVERY := 2              # keep one copy every 2nd physics tick (60 a second)
const POWER_ABOVE_COINS := 0.25
const POWER_R := 0.35
const POWERS := {
	"magnet": {"time": 7.0, "color": Color(1.0, 0.4, 0.8)},     # pulls coins in
	"shield": {"time": -1.0, "color": Color(0.4, 1.0, 0.6)},    # protects you until you get hit once
	"auto": {"time": 7.0, "color": Color(0.75, 0.5, 1.0), "from_m": 1000.0, "from_m_later": 1000.0},   # step 6: always from 1,000 m (was 500 after the first game)   # first game: 1,000 m; every game after: 500 m   # Perfect holes by themselves, on the ground or in a jump (you still jump)
	"double": {"time": 7.0, "color": Color(1.0, 0.85, 0.2)},   # score x2 (and coins x2)
}
const POWER_LABELS := {"magnet": "M", "shield": "S", "auto": "A", "double": "x2"}
const POWER_NAMES := {"magnet": "MAGNET", "shield": "SHIELD", "auto": "AUTO HOLE", "double": "DOUBLE SCORE"}
const MAGNET_R := 4.0
const MAGNET_PULL := 14.0             # m/s
const SHIELD_INVULN_S := 0.6
# D74: the shield saves you once from anything: a wall, a hurdle, a step, a gap, the water, a cliff.
# A fall is saved by bouncing you up (again and again for SHIELD_RESCUE_S) until you land on something.
# Then speed drops to SHIELD_SLOW of what it was and eases back over SHIELD_RECOVER_S.
const SHIELD_RESCUE_S := 2.0
const SHIELD_BOUNCE_V := 10.5
const SHIELD_SLOW := 0.75
const SHIELD_RECOVER_S := 15.0        # step 6: the safe slow time after a shield save (was 35 s)

# ============================ STREAK BONUS ============================
# D159 owner: the soft copies of Gappi behind him at combo x3+ are off in real runs (dev mode still shows
# them; decide before the closed test). The Perfect sparkle is short and rare.
const COMBO_TRAIL := false
const PERFECT_SPARKLE_AT := [10, 30]   # D181 owner: special moments only: 10 and 30 Perfects in a row (and a new best)
const PERFECT_SPARKLE_S := 0.3
const PERFECT_ORBIT_S := 1.2        # the gold orbit at 10 Perfects in a row (new best keeps the full 2.5 s)
const FEVER_STREAK := 5               # Perfects in a row
const FEVER_TIME := 6.0
const FEVER_SPEED := 1.06             # small eased speed boost
const FEVER_POINTS := 2

# ============================ FEEL ============================
# Step 2 (2026-12-09): hit-stop on (tiny freezes make hits feel heavy), CLOSE! for everyone, short haptics
# Owner (2026-12-09): the tiny freezes on throw / Perfect / snap felt like lag: off. Only the crash freezes.
const FREEZE_THROW := 0.0
const FREEZE_PERFECT := 0.0
const FREEZE_SNAP := 0.0
const DEATH_FREEZE := 0.08            # the crash: a frozen moment, then slow motion
const DEATH_SLOW_S := 0.33            # ...particles move at 25% until this
const NEAR_MISS_S := 0.12
const NEAR_MISS_SCALE := 0.6           # owner: gentler slow motion (was 0.3: "slow, then super jet")
const NEAR_MISS_TIME := 0.3
const NEAR_MISS_POINTS := 10
const CLOSE_CHAIN := 3                # 3 close calls in a row = MADNESS (the x2 streak bonus)
const NEAR_MISS_ZOOM := 0.03          # the view moves 5% closer during the CLOSE! slow motion
# Haptics in milliseconds (phones only, and only when Vibration is on; never two within HAPTIC_GAP_MS)
# Owner (2026-12-09): light and smooth: felt, never heavy (a small pulse under the action). Tune here.
const HAPTIC_JUMP := 5
const HAPTIC_THROW := 7
const HAPTIC_PERFECT := 10
const HAPTIC_SNAP := 12
const HAPTIC_CLOSE := 15
const HAPTIC_POWER := 12
const HAPTIC_SHIELD := 18
const HAPTIC_BEST := 20
const HAPTIC_DEATH := 30
const HAPTIC_GAP_MS := 70
const HAPTIC_AMP := 0.45              # strength 0..1 (Android): soft
const HAPTIC_AMP_DEATH := 0.7
const SLOWMO_IN_RATE := 6.0
const SLOWMO_OUT_RATE := 1.2          # back to full speed smoothly over ~0.35 s (was 3.0: a jump)
const DEATH_SHAKE := 0.8              # step 2: shake = trauma (offset grows with its square)

# ============================ PLACEMENT ============================
const REACTION_S := 0.5               # time to see the next piece and act
const LAND_FRAC := 0.6                # after a jump piece you may land up to 60% of a full jump later
const GAP_RANDOM := 0.5               # between patterns: need x (1 + random 0..0.5)
const MAX_SAME_IN_ROW := 2            # never 3 of the same piece in a row
const SPAWN_AHEAD_M := 50.0
const FIRST_PIECE_M := 30.0          # D149 owner: the first obstacle comes after ~4 s (was 16 m = ~2 s), so the tip is read first

# ============================ HAND-MADE SECTIONS ============================
# Sections are scenes in res://sections/ built by hand in the editor (see section.gd).
const SECTION_PX_PER_M := 64.0        # editor scale: 1 m = 64 px
# D69: the sea. From WATER_FROM_M to WATER_TO_M there is no land: only water sections (zone = water),
# placed end to end; platforms float at sea level. Falling into the water = "SPLASH!".
const WATER_FROM_M := 5000.0
const WATER_TO_M := 7000.0
const SEA_TOP := 0.0                  # D154 owner: sea platforms at land level, high above the water (was -1.0)
const WATER_Y := -1.35                # water surface (drawn)
const SPLASH_Y := -1.45               # feet below this over water = dead
const HURDLE_MIN_AFTER_WALL_M := 1.4   # editor warning: a hurdle needs this much room after a wall (bot: 0-0.3 m impossible, 1.4 m good players 96%)
const GAP_MIN_AFTER_WALL_M := 1.0      # ... and a gap this much (you take off from the ground, out of the hole)
const JUMP_AFTER_WALL_M := 0.6        # D82: a jump starts at least this far after the end of the last wall
const SECTION_LEAD_S := 0.6          # flat ground (seconds of running) before a section's first piece
const WALL_KINDS := ["wall", "glass", "wood", "red", "dropwall"]   # section piece kinds that are walls
const SECTION_SHARE := 0.6            # chance the next block of track is a hand-made section (else a pattern)

# ============================ TUTORIAL ============================
const REVIVE_SHIELD_S := 4.0         # D148 owner: after an extra life, a shield this long (3-5 s)
const TOUCH_TUTORIAL := true          # D184 owner yes: the tutorial that waits for your touch; no arrows afterwards (false = the old one)
const TUT_RUNUP_S := 2.5             # D148 owner: each tutorial piece comes a bit sooner (was 3.0)
const TUT_REWIND_S := 3.0             # D148 owner: a fail puts you this far before the failed piece (was 7 s = ~45 m)
const TUT_WALL_OPEN_M := 12.0
const REWIND_TIME := 0.5

# ============================ HELP FOR STRUGGLING PLAYERS (step 1b) ============================
# Invisible: while your best is under ASSIST_BEST_M, holes stay open longer and the speed is a bit lower.
# The help fades out as your best grows (full help under ASSIST_FULL_M) and is stronger for a run after
# ASSIST_SHORT_RUNS short runs in a row (each under ASSIST_SHORT_M). Good players never get it.
const ASSIST_BEST_M := 600.0
const ASSIST_FULL_M := 200.0
const ASSIST_OPEN := 0.15             # holes stay open +15% (metres) at full help
const ASSIST_SPEED := 0.06            # speed -6% at full help
const ASSIST_SHORT_RUNS := 3
const ASSIST_SHORT_M := 150.0
const ASSIST_STREAK_BONUS := 0.5      # +50% more help for the next run after a streak of short runs
# ============================ TENSION (step 6) ============================
# GAUNTLET: every ~1,000 m (random +-150 m) a 15 s stretch of hard pieces only, x3 points, a bonus at the end.
const GAUNTLET_EVERY_M := 1000.0
const GAUNTLET_JITTER_M := 150.0
const GAUNTLET_S := 15.0
const GAUNTLET_MULT := 3
const GAUNTLET_BONUS := 100
# Run moods: every run favours one kind of piece in its patterns, so no two runs feel the same.
const MOODS := {
	"walls": {"wall": 1.6, "double": 1.6, "triple": 1.6, "wide": 1.4, "wood": 1.4, "red": 1.4, "big": 1.4},
	"air": {"air_hole": 1.8, "bridge": 1.8, "air_double": 1.8, "spring": 1.5, "hurdle_wall": 1.8},
	"leaps": {"leap": 1.7, "leap_hole": 1.6, "hole_leap": 1.6, "bricks": 1.5, "stairs": 1.5, "brick_gap": 1.5},
	"mixed": {},
}
const MERCY_BEST_M := 600.0
# A9 risk and reward (owner: random, crazy, worth the risk):
# GOLD WALL: some brick walls turn gold; the hole closes sooner, a Perfect pays big
const GOLD_WALL_FROM_M := 300.0
const GOLD_WALL_P := 0.12             # about 1 brick wall in 8
const GOLD_WALL_OPEN := 0.8           # its hole stays open 20% shorter
const GOLD_WALL_COINS := 5
const GOLD_WALL_POINTS := 3           # x3 points for that Perfect
# GREED COINS: on the risky line (high on the jump, over a gap) a whole coin arc can turn into big gold coins
const GREED_COIN_P := 0.25
const GREED_COIN_VALUE := 3           # step 6: the mercy shield is only for players still learning (best under this)

# ============================ INSTANT RETRY (step 1) ============================
const RETRY_TAP_S := 0.25             # after a crash, a tap anywhere (not on a button) starts again after this

# ============================ BREATHERS (speed dip) ============================
const BREATHER_FIRST_M := 450.0
const BREATHER_EVERY_M := 450.0
const BREATHER_DIP := 0.10            # step 6: a breather you can feel (was 5%)
const BREATHER_DOWN_S := 1.0
const BREATHER_HOLD_S := 4.0          # step 6: short and real (was 10 s at 5%)
const BREATHER_UP_S := 3.0

# ============================ TEST TOOLS ============================
const SAVE_PATH := "user://snapgap.cfg"
const BATCH_RUNS := 8
const BATCH_CAP_M := 3000.0
# autopilot skill levels: timing error (s), average lateness (s), aim (s before contact)
const SKILLS := [
	{"name": "BEGINNER", "sigma": 0.070, "late": 0.040, "aim": 0.40},
	{"name": "AVERAGE", "sigma": 0.050, "late": 0.025, "aim": 0.32},
	{"name": "GOOD", "sigma": 0.035, "late": 0.015, "aim": 0.26},
	{"name": "PRO", "sigma": 0.022, "late": 0.008, "aim": 0.21},
	{"name": "ACE", "sigma": 0.012, "late": 0.003, "aim": 0.19},
	{"name": "MACHINE", "sigma": 0.0, "late": 0.0, "aim": 0.20},
]

# ============================ PATTERNS ============================
# Short authored phrases. pieces: [kind, extra seconds after it]. The space after each piece is
# always at least what physics needs (placement.gd need_after), plus the extra.
# wall_only = no jumping (stops long wall-only streaks). min_speed = unlocks at this speed.
const PATTERNS := {
	"wall": {"wall_only": true, "pieces": [["wall", 0.0]]},
	"double": {"min_speed": 8.0, "wall_only": true, "pieces": [["wall", 0.1], ["wall", 0.0]]},
	"triple": {"min_speed": 9.0, "wall_only": true, "pieces": [["wall", 0.3], ["wall", 0.1], ["wall", 0.0]]},
	"glass_run": {"wall_only": true, "pieces": [["glass", 0.0], ["glass", 0.0], ["glass", 0.0]]},
	"hop": {"wall_only": false, "pieces": [["hurdle", 0.0]]},
	"double_hop": {"min_speed": 8.0, "wall_only": false, "pieces": [["hurdle", 0.0], ["hurdle", 0.0]]},
	"hop_hole": {"wall_only": false, "pieces": [["hurdle", 0.15], ["wall", 0.0]]},
	"hole_hop": {"wall_only": false, "pieces": [["wall", 0.1], ["hurdle", 0.0]]},
	"leap": {"wall_only": false, "pieces": [["pit", 0.0]]},
	"leap_hole": {"wall_only": false, "pieces": [["pit", 0.15], ["wall", 0.0]]},
	"hole_leap": {"wall_only": false, "pieces": [["wall", 0.1], ["pit", 0.0]]},
	"slalom": {"min_speed": 8.5, "wall_only": false, "pieces": [["wall", 0.0], ["hurdle", 0.0], ["wall", 0.0], ["hurdle", 0.0]]},
	"air_hole": {"wall_only": false, "pieces": [["hurdle_wall", 0.0]]},
	"bridge": {"wall_only": false, "pieces": [["bridge", 0.0]]},
	"air_double": {"min_speed": 9.0, "wall_only": false, "pieces": [["hurdle_wall", 0.2], ["bridge", 0.0]]},
	"step": {"wall_only": false, "pieces": [["step", 0.0]]},
	"steps": {"wall_only": false, "pieces": [["step_up", 0.0]]},
	"bricks": {"wall_only": false, "pieces": [["brick_row", 0.0]]},
	"stairs": {"wall_only": false, "pieces": [["brick_stairs", 0.0]]},
	"brick_gap": {"wall_only": false, "pieces": [["brick_gap", 0.0]]},
	"step_hole": {"wall_only": false, "pieces": [["step", 0.1], ["wall", 0.0]]},
	"bricks_hole": {"min_speed": 8.5, "wall_only": false, "pieces": [["brick_row", 0.1], ["wall", 0.0]]},
	"wide": {"min_speed": 8.5, "wall_only": true, "pieces": [["wide_wall", 0.0]]},
	"spring": {"wall_only": false, "pieces": [["spring_wall", 0.0]]},
	"wood": {"wall_only": true, "pieces": [["wood_wall", 0.0]]},
	"drop": {"wall_only": true, "pieces": [["drop_wall", 0.0]]},
	"drop_hop": {"wall_only": false, "pieces": [["drop_wall", 0.1], ["hurdle", 0.0]]},
	"red": {"wall_only": true, "pieces": [["red_wall", 0.0]]},
	"big": {"min_speed": 9.5, "wall_only": true, "pieces": [["big_wall", 0.0]]},
}

# ============================ STAGES ============================
# Introduce -> hold -> tighten -> next.
# p = pattern weights; rest_s = extra rest between patterns (alternates short / long);
# perfect / good = upper edge of the timing windows (s); air_margin = air-hole room (m);
# floor_snap = feet at or below this when the hole locks -> the hole reaches the floor (m).
# D85 (late stages, optional): late_grace (s), air_assist (gravity lighter near a holed wall), step_up (m)
# override LATE_GRACE_S / AIR_ASSIST / LAND_SNAP_UP: less forgiving from 1,300 m.
# Step 1 (2026-12-09): stages start earlier, and from Expert on the holes close sooner: brick_open_m goes
# down, and "tight" multiplies the wood and red walls' open_m (Tuning.WALLS).
const STAGES := [
	{"from": 0.0, "name": "Warm-up", "mix": {"easy": 1.0, "medium": 0.0, "hard": 0.0}, "sections": 0.5, "rest_s": [0.9, 1.8], "air_margin": 0.8, "floor_snap": 1.2,
		"p": {"wall": 3.0, "hop": 3.0, "hop_hole": 2.0, "hole_hop": 2.0, "double": 1.0, "glass_run": 0.35, "step": 1.0},
		"brick_open_m": 11.0, "perfect": 0.30, "good": 0.55, "max_combo": 5, "pit": [1.4, 2.0]},
	{"from": 100.0, "name": "Leaps", "mix": {"easy": 1.0, "medium": 0.3, "hard": 0.0}, "sections": 0.5, "rest_s": [0.8, 1.6], "air_margin": 0.8, "floor_snap": 1.2,
		"p": {"wall": 2.0, "hop": 2.0, "hop_hole": 2.0, "hole_hop": 2.0, "double": 1.0, "glass_run": 0.35,
			"leap": 3.0, "leap_hole": 2.0, "hole_leap": 2.0, "double_hop": 1.0, "step": 1.0, "steps": 1.0, "bricks": 2.0},
		"brick_open_m": 11.0, "perfect": 0.30, "good": 0.55, "max_combo": 5, "pit": [1.4, 2.2]},
	{"from": 220.0, "name": "Rhythm", "mix": {"easy": 1.0, "medium": 1.0, "hard": 0.0}, "sections": 0.55, "rest_s": [0.6, 1.4], "air_margin": 0.8, "floor_snap": 1.0,
		"p": {"wall": 1.0, "hop": 1.0, "hop_hole": 2.0, "hole_hop": 2.0, "double": 2.0, "glass_run": 0.35,
			"leap": 2.0, "leap_hole": 2.0, "hole_leap": 2.0, "double_hop": 1.0, "triple": 2.0, "slalom": 2.0,
			"steps": 1.0, "bricks": 1.0, "stairs": 1.0, "brick_gap": 1.0, "step_hole": 1.0, "wide": 2.0},
		"brick_open_m": 10.4, "perfect": 0.28, "good": 0.52, "max_combo": 5, "pit": [1.6, 2.6]},
	{"from": 380.0, "name": "Air holes", "mix": {"easy": 0.8, "medium": 1.0, "hard": 0.2}, "sections": 0.6, "rest_s": [0.6, 1.4], "air_margin": 1.0, "floor_snap": 1.0,
		"p": {"wall": 1.0, "hop_hole": 2.0, "hole_hop": 1.0, "double": 1.0, "glass_run": 0.35,
			"leap": 1.0, "leap_hole": 2.0, "hole_leap": 1.0, "triple": 1.0, "slalom": 1.0, "air_hole": 4.0,
			"stairs": 1.0, "brick_gap": 1.0, "bricks_hole": 1.0, "wide": 1.0, "spring": 2.0},
		"brick_open_m": 10.4, "perfect": 0.28, "good": 0.52, "max_combo": 5, "pit": [1.6, 2.6]},
	{"from": 600.0, "name": "Bridges", "mix": {"easy": 0.6, "medium": 1.0, "hard": 0.4}, "sections": 0.6, "rest_s": [0.6, 1.3], "air_margin": 0.8, "floor_snap": 0.8,
		"p": {"wall": 1.0, "hop_hole": 2.0, "hole_hop": 1.0, "double": 1.0, "glass_run": 0.35,
			"leap_hole": 2.0, "hole_leap": 1.0, "triple": 1.0, "slalom": 2.0, "air_hole": 3.0, "bridge": 3.0, "air_double": 1.0,
			"steps": 1.0, "stairs": 1.0, "brick_gap": 1.0, "bricks_hole": 1.0, "wide": 1.0, "big": 2.0, "spring": 1.0, "wood": 2.0},
		"brick_open_m": 9.6, "perfect": 0.27, "good": 0.50, "max_combo": 5, "pit": [1.8, 2.8]},
	{"from": 900.0, "name": "Faster", "late_grace": 0.03, "air_assist": 0.09, "step_up": 0.2, "mix": {"easy": 0.3, "medium": 1.0, "hard": 0.8}, "sections": 0.65, "rest_s": [0.5, 1.2], "air_margin": 0.65, "floor_snap": 0.7,
		"p": {"wall": 1.0, "hop_hole": 2.0, "hole_hop": 1.0, "double": 1.0, "glass_run": 0.35,
			"leap_hole": 2.0, "hole_leap": 1.0, "triple": 2.0, "slalom": 2.0, "air_hole": 3.0, "bridge": 3.0, "air_double": 2.0,
			"steps": 1.0, "stairs": 1.0, "brick_gap": 1.0, "bricks_hole": 1.0, "wide": 1.0, "big": 1.0, "spring": 1.0, "wood": 1.0, "drop": 2.0, "drop_hop": 1.0},
		"brick_open_m": 9.0, "perfect": 0.24, "good": 0.45, "max_combo": 6, "pit": [2.0, 3.0]},
	{"from": 1300.0, "name": "Expert", "late_grace": 0.02, "air_assist": 0.06, "step_up": 0.15, "mix": {"easy": 0.15, "medium": 1.0, "hard": 1.2}, "sections": 0.7, "rest_s": [0.4, 1.0], "air_margin": 0.5, "floor_snap": 0.5,
		"p": {"wall": 1.0, "hop_hole": 2.0, "hole_hop": 1.0, "double": 1.0, "glass_run": 0.35,
			"leap_hole": 2.0, "hole_leap": 1.0, "triple": 2.0, "slalom": 3.0, "air_hole": 3.0, "bridge": 3.0, "air_double": 3.0,
			"steps": 1.0, "stairs": 1.0, "brick_gap": 2.0, "bricks_hole": 1.0, "wide": 1.0, "big": 1.0, "spring": 1.0, "wood": 1.0, "drop": 1.0, "drop_hop": 1.0, "red": 2.0},
		"brick_open_m": 8.8, "tight": 0.98, "perfect": 0.21, "good": 0.40, "max_combo": 8, "pit": [2.0, 3.2]},
	{"from": 1900.0, "name": "Mixer", "late_grace": 0.02, "air_assist": 0.06, "step_up": 0.15, "mix": {"easy": 0.0, "medium": 0.8, "hard": 1.4}, "sections": 0.8, "rest_s": [0.4, 1.0], "air_margin": 0.5, "floor_snap": 0.5,
		"p": {"wall": 1.0, "hop_hole": 2.0, "hole_hop": 1.0, "double": 1.0, "glass_run": 0.35,
			"leap_hole": 2.0, "hole_leap": 1.0, "triple": 2.0, "slalom": 3.0, "air_hole": 3.0, "bridge": 3.0, "air_double": 3.0,
			"steps": 1.0, "stairs": 1.0, "brick_gap": 2.0, "bricks_hole": 1.0, "wide": 1.0, "big": 1.0, "spring": 1.0, "wood": 1.0, "drop": 1.0, "drop_hop": 1.0, "red": 2.0},
		"brick_open_m": 8.5, "tight": 0.95, "perfect": 0.21, "good": 0.40, "max_combo": 8, "pit": [2.0, 3.2]},
	{"from": 2600.0, "name": "Hard", "late_grace": 0.02, "air_assist": 0.06, "step_up": 0.15, "mix": {"easy": 0.0, "medium": 0.6, "hard": 1.6}, "sections": 0.85, "rest_s": [0.4, 1.0], "air_margin": 0.45, "floor_snap": 0.45,
		"p": {"wall": 1.0, "hop_hole": 2.0, "hole_hop": 1.0, "double": 1.0, "glass_run": 0.35,
			"leap_hole": 2.0, "hole_leap": 1.0, "triple": 2.0, "slalom": 3.0, "air_hole": 3.0, "bridge": 3.0, "air_double": 3.0,
			"steps": 1.0, "stairs": 1.0, "brick_gap": 2.0, "bricks_hole": 1.0, "wide": 1.0, "big": 1.0, "spring": 1.0, "wood": 1.0, "drop": 1.0, "drop_hop": 1.0, "red": 2.0},
		"brick_open_m": 8.2, "tight": 0.93, "perfect": 0.21, "good": 0.40, "max_combo": 8, "pit": [2.0, 3.2]},
	{"from": 5000.0, "name": "Sea", "late_grace": 0.02, "air_assist": 0.06, "step_up": 0.15, "mix": {"easy": 0.0, "medium": 1.0, "hard": 1.0}, "sections": 1.0, "rest_s": [0.4, 1.0], "air_margin": 0.45, "floor_snap": 0.45,
		"p": {"wall": 1.0, "hop_hole": 2.0, "hole_hop": 1.0, "double": 1.0, "glass_run": 0.35,
			"leap_hole": 2.0, "hole_leap": 1.0, "triple": 2.0, "slalom": 3.0, "air_hole": 3.0, "bridge": 3.0, "air_double": 3.0,
			"steps": 1.0, "stairs": 1.0, "brick_gap": 2.0, "bricks_hole": 1.0, "wide": 1.0, "big": 1.0, "spring": 1.0, "wood": 1.0, "drop": 1.0, "drop_hop": 1.0, "red": 2.0},
		"brick_open_m": 8.2, "tight": 0.93, "perfect": 0.21, "good": 0.40, "max_combo": 8, "pit": [2.0, 3.2]},
	{"from": 7000.0, "name": "Master", "late_grace": 0.02, "air_assist": 0.06, "step_up": 0.15, "mix": {"easy": 0.0, "medium": 0.5, "hard": 1.8}, "sections": 0.85, "rest_s": [0.4, 1.0], "air_margin": 0.45, "floor_snap": 0.45,
		"p": {"wall": 1.0, "hop_hole": 2.0, "hole_hop": 1.0, "double": 1.0, "glass_run": 0.35,
			"leap_hole": 2.0, "hole_leap": 1.0, "triple": 2.0, "slalom": 3.0, "air_hole": 3.0, "bridge": 3.0, "air_double": 3.0,
			"steps": 1.0, "stairs": 1.0, "brick_gap": 2.0, "bricks_hole": 1.0, "wide": 1.0, "big": 1.0, "spring": 1.0, "wood": 1.0, "drop": 1.0, "drop_hop": 1.0, "red": 2.0},
		"brick_open_m": 7.9, "tight": 0.92, "perfect": 0.21, "good": 0.40, "max_combo": 8, "pit": [2.0, 3.2]}
]


# ============================ HELPERS ============================
static func speed_at(m: float) -> float:
	var k: Array = SPEED_KNOTS
	if m <= k[0][0]:
		return k[0][1]
	for i in range(1, k.size()):
		if m < k[i][0]:
			var f: float = (m - k[i - 1][0]) / (k[i][0] - k[i - 1][0])
			return lerpf(k[i - 1][1], k[i][1], f)
	return k[-1][1]


static func wide_open_m(base_open_m: float, w: float) -> float:
	## D62: a wider wall's hole stays open for the extra run through it
	if base_open_m < 0.0 or w <= WALLS["brick"]["thick"] + 0.01:
		return base_open_m
	return base_open_m + (w - WALLS["brick"]["thick"]) + WIDE_OPEN_EXTRA_M


# D89 owner: the land style by distance (looks only, same rules): frost, then purple crystal, then
# stone with tiles (also around the sea); after 7 km it starts again with frost
const LANDS := [[0.0, "frost"], [1800.0, "purple"], [3600.0, "tile"]]   # D136 owner (was 2,000 / 4,000)
const LAND_LOOP_M := 7000.0
const GOLD_SKIN_ITEMS := 10          # D130 owner: 10 crystals in total unlock gold Gappi (a surprise)
# D94 menus
const LOADING_S := 1.8               # the loading picture shows at least this long (tap skips)
const SKINS := [                     # D98: look only (D161: + a perk each, SKIN_PERKS). Gold: 5 crystals; the others cost coins
	{"id": "normal", "name": "Gappi", "accent": Color(0.45, 0.85, 0.8)},
	{"id": "gold", "name": "Gold", "unlock": 10, "accent": Color(1.0, 0.78, 0.35)},
	{"id": "pink", "name": "Pink", "coins": 1000, "accent": Color(1.0, 0.6, 0.75)},
	{"id": "lilac", "name": "Lilac", "coins": 1500, "accent": Color(0.75, 0.62, 1.0)},
	{"id": "cream", "name": "Cream", "coins": 2000, "accent": Color(1.0, 0.92, 0.78)},
	{"id": "peach", "name": "Peach", "crystals": 15, "accent": Color(1.0, 0.72, 0.55)},
]
# D105 owner: Gapster and Gaplord have their OWN skins (Gappi's skins are only for Gappi). The first
# one is the form's own look (free); the others cost coins.
const FORM_SKINS := {
	1: [{"id": "gapster", "name": "Gapster", "accent": Color(0.45, 0.85, 0.8)},
		{"id": "gapster_coral", "name": "Coral", "coins": 2500, "accent": Color(1.0, 0.65, 0.55)},
		{"id": "gapster_lime", "name": "Lime", "coins": 3000, "accent": Color(0.78, 0.96, 0.55)},
		{"id": "gapster_berry", "name": "Berry", "coins": 4000, "accent": Color(0.95, 0.45, 0.65)},   # D135 owner: Sky (blue) removed
		{"id": "gapster_plum", "name": "Plum", "crystals": 15, "accent": Color(0.75, 0.45, 0.95)},
		{"id": "gapster_snow", "name": "Snow", "crystals": 20, "accent": Color(0.93, 0.95, 1.0)},
		{"id": "gapster_shadow", "name": "Shadow", "crystals": 25, "accent": Color(0.45, 0.45, 0.55)}],
	2: [{"id": "gaplord", "name": "Gaplord", "accent": Color(0.8, 0.75, 1.0)},
		{"hidden": true, "id": "gaplord_ruby", "name": "Ruby", "crystals": 10, "accent": Color(0.98, 0.5, 0.6)},
		{"hidden": true, "id": "gaplord_emerald", "name": "Emerald", "crystals": 10, "accent": Color(0.47, 0.9, 0.67)},
		{"hidden": true, "id": "gaplord_sapphire", "name": "Sapphire", "crystals": 15, "accent": Color(0.55, 0.7, 1.0)}],
}
# D98 evolution forms: crystals unlock them (FORMS); the king (Gaplord) can also be bought, at a high
# price (hard to earn). Unlocked forms can be switched freely on the Gappi screen.
const FORM_COINS := {}               # D130 owner: forms are earned by crystals only
# D99 store (owner): 12 small cells per power-up, bought in 4 steps of 3 cells, prices that grow.
# Timed power-ups last 7 s and +1 s per cell (19 s full). The player sees cells, never seconds.
# Magnet and Double are open from the start; the others open as you play (STORE_OPEN).
const UPGRADABLE := ["magnet", "double", "auto", "shield", "coins"]
const UPGRADE_CELLS := 12
const UPGRADE_BASE_S := 7.0
const AUTO_MAX_S := 14.0               # D136: Auto Hole full = 14 s (its 12 cells give 7 s more, not 12)
# D136 owner: evolution advantage (Gapster only for now; Gaplord later): extra gold cells on the timed
# power-ups (1 cell = 1 s), shown in the store and as gold at the end of the ring in a run
const FORM_BONUS_CELLS := {1: 2, 2: 2}   # D161 owner: Gaplord +2 too
const FORM_MAGNET_R := {1: 0.6, 2: 0.0}   # extra magnet reach (metres)
# D161 owner: Gaplord's powers
const FORM_HOLE_EXTRA_S := {2: 0.3}       # GAP SENSE: every snapped hole stays open 0.3 s longer
const FORM_ORB_GOOD_P := {2: 0.7}         # ORB LUCK: good orb effects 20% more likely (50% -> 70%)
const FORM_ORB_BAD_CUT := {2: 0.2}        # CROWN AURA: bad orb effects 20% shorter (15 s -> 12 s)
const FORM_SHIELD_SCALE := {2: 1.22}      # ROYAL SHIELD: a wider bubble, ears and back fully inside
const FORM_SHIELD_ALPHA := {2: 1.0}       # ...and brighter (others 0.8)
const FORM_POWER_LINES := {               # what the Gappi screen says (owner D161 words): [heading, line]
	2: [["Royal Shield", "Full-body protection with a bigger shield."],
		["Gap Sense", "Every gap stays open longer. More time to make your move!"],
		["Orb Luck", "Get 20% more good Mystery Orbs!"],
		["Crown Aura", "Bad Mystery Orb effects wear off 20% faster!"]],
}
# D161 owner: skins are not just a look: each one brings its own perk (only the skin you wear counts).
# Coin skins one perk, crystal skins two. Numbers here; the words the player sees in SKIN_PERK_LINES.
const SKIN_PERKS := {
	"pink": {"start_auto_s": 15.0},
	"lilac": {"first_orb_good": true},
	"cream": {"coin_x2_m": 300.0},
	"peach": {"combo_keep": 1, "perfect_coin": 1},
	"gold": {"coin_mult": 1.5, "start_magnet_s": 15.0, "coin_trail": true},   # owner: no lucky big coin (lucky_every / lucky_value still work if wanted)
	"gapster_coral": {"time_mult": {"magnet": 1.10}},
	"gapster_lime": {"time_mult": {"double": 1.10}},
	"gapster_berry": {"power_often": 0.74},   # spacing x0.74 = ~20% more power-ups (some spots get skipped)
	"gapster_plum": {"orb_good_p": 0.67, "no_worst": true, "bad_cut": 0.1},
	"gapster_snow": {"first_shields": 2},
	"gapster_shadow": {"time_mult": {"auto": 1.20}, "start_auto_s": 30.0},
}
const ORB_WORST := "swapped"              # the orb effect Plum never gets
const SKIN_PERK_LINES := {                # owner D161 words: [heading, line]
	"pink": [["Auto Hole Activation", "Every run starts with Auto Hole activated. Get an advantage from the very beginning!"]],
	"lilac": [["Lucky First Pick", "Your first Mystery Orb is always a good one. Start every run with a lucky surprise!"]],
	"cream": [["Coin Rush", "Earn 2x coins for the first 300 m of every run!"]],
	"peach": [["Combo Protector", "One slip won't break your combo. Earn +1 coin for every Perfect!"]],
	"gold": [["Golden Fortune", "Start every run with Magnet activated! Earn 1.5x coins every run!"]],
	"gapster_coral": [["Magnet Boost", "Keep collecting coins for 10% longer with Magnet!"]],
	"gapster_lime": [["Score Surge", "Keep Double Score active for 10% longer!"]],
	"gapster_berry": [["Power-Up Rush", "Get power-ups 20% more often. More boosts, more opportunities!"]],
	"gapster_plum": [["Orb Master", "Each Mystery Orb has a 2 in 3 chance to be good. Bad effects wear off 10% faster!"]],
	"gapster_snow": [["Shield Advantage", "Your first 2 power-ups are guaranteed to be Shields. Start protected!"]],
	"gapster_shadow": [["Auto Hole Overdrive", "Auto Hole lasts 20% longer. Start every run with a long Auto Hole!"]],
}

# D154 owner: a surprise, once: the first run past CLUB_M. A card with one statement as its header, and a
# gift: CLUB_GIFT_CELLS gold cells (1 cell = 1 s) on every timed power-up (Magnet, Double Score, Auto Hole), for good
const CLUB_M := 1500.0
const CLUB_GIFT_CELLS := 2
const CLUB_LINES := [
	"In the top 75%. Not enough.",
	"Top 75% club",
	"Don't stop at average.",
	"Good enough to start.",
	"1,500 m. Now go further.",
	"The real run starts here.",
]
# D136 owner: a short gold tip in the middle of the screen when a run starts (fades after ~3.5 s)
const TIP_S := 2.0                     # D148 owner: 2 s (was 2.5)
const TIPS := [
	"Tap SNAP just before the wall for a PERFECT",
	"Short tap = small jump. Hold = big jump",
	"Perfects in a row grow your combo to x5",
	"Gold walls pay big for a PERFECT",
	"3 CLOSE! in a row = MADNESS x2",
	"Double Score doubles your coins too",
	"Gold coins on risky jumps are worth more",
	"GAUNTLET: survive it for x3 points",
	"A shield saves you one time",
	"Too early? The hole closes before you",
	"Too late? Snap a little sooner",
	"Watch the marks: your best is near",
	"Upgrades make power-ups last longer",
	"Jump into a hole in the air with a long jump",
]
const UPGRADE_STEP_PRICES := {"default": [1000, 2000, 3000, 5000], "auto": [1500, 3000, 5000, 7500]}
const STORE_OPEN := {"auto": {"best_m": 1000}, "shield": {"games": 10, "best_m": 2000}, "coins": {"best_m": 2000}}   # any one is enough
# D103 shield upgrade (owner: not more often): cells 1-6: a gentler save (the speed comes back 8% faster
# per cell, +0.1 s safe time per cell); cells 7-12: +8% per cell that the bubble holds one more hit (48%)
const SHIELD_GENTLE_PER_CELL := 0.08
const SHIELD_SAFE_PER_CELL := 0.1
const SHIELD_HOLD_PER_CELL := 0.08
const SHIELD_MORE_PER_CELL := 0.02     # D104 owner: a little more often: +2% per cell (+24% full)
# D125 owner: one-time packs (Google Play products with these exact IDs). "price" is only shown
# until Google Play sends the real price in the player's own money.
const PACKS := [
	{"id": "snapgap_starter", "name": "Starter Pack", "price": "$0.99", "coins": 1500, "crystals": 5, "lines": ["1,500 coins", "5 crystals"], "tag": "ONE TIME", "art": "pack_starter",
		"sub": "The best way to start", "perks": [["crystal", "5 crystals"], ["coin", "1,500 coins"], ["star", "Upgrade a power-up right away"]]},
	{"id": "snapgap_noads", "name": "No Ads", "price": "$2.99", "coins": 4000, "no_ads": true, "skins": 1, "lines": ["No ads between games", "a new skin", "4,000 coins"], "tag": "FOREVER", "art": "pack_noads",
		"sub": "Pure play, no breaks", "perks": [["noads", "No ads between games, forever"], ["skin", "A new skin"], ["coin", "4,000 coins"]]},
	{"id": "snapgap_evolve", "name": "Evolution Pack", "price": "$4.99", "coins": 8000, "evolve": true, "lines": ["the next evolution", "its first skin", "8,000 coins"], "tag": "BEST VALUE", "art": "pack_evolve",
		"sub": "Evolve now: become Gapster", "perks": [["evolve", "The next evolution, now"], ["gold", "Its power-up bonus: they last longer"], ["skin", "Its first skin"], ["coin", "8,000 coins"]]},
	{"id": "snapgap_bigpack", "name": "Galaxy Pack", "price": "$9.99", "coins": 15000, "crystals": 30, "no_ads": true, "skins": 2, "lines": ["No ads between games", "30 crystals + 2 skins", "15,000 coins"], "tag": "MEGA PACK", "art": "pack_galaxy",
		"sub": "Everything at once", "perks": [["noads", "No ads, forever"], ["crystal", "30 crystals"], ["skin", "2 new skins"], ["coin", "15,000 coins"]]},
]
# D130 owner: crystal-only packs (can be bought again and again: "consumable")
const CRYSTAL_PACKS := [
	{"id": "snapgap_crystals_20", "name": "20 Crystals", "price": "$1.99", "crystals": 20, "consumable": true, "art": "pack_crystals_20",
		"sub": "Get the crystal skins sooner", "perks": [["crystal", "20 crystals"], ["skin", "Enough for Peach or Plum"]]},
	{"id": "snapgap_crystals_50", "name": "50 Crystals", "price": "$3.99", "crystals": 50, "consumable": true, "art": "pack_crystals_50", "tag": "BEST PRICE",
		"sub": "More crystals for each dollar", "perks": [["crystal", "50 crystals"], ["skin", "Enough for 2 or 3 crystal skins"]]},
]
const PACK_IDS := ["snapgap_starter", "snapgap_noads", "snapgap_evolve", "snapgap_bigpack", "snapgap_crystals_20", "snapgap_crystals_50"]
# D131: the game's Google Play page (works once the game is published)
const STORE_URL := "https://play.google.com/store/apps/details?id=com.varala07studios.snapgap"
# D117: test keys (0-9, Z, B, N, M, F3, H J K L, G T) and "Dev numbers" in EXPORTED builds.
# false = hidden for players (CrazyGames / Poki / Android). The Godot editor always has them.
const DEV_TOOLS_IN_EXPORT := false
# D110 owner: Extra Life offers in one run (1st crash: 1 ad, also x2 Coins; 2nd: 2 ads +50 coins;
# 3rd: 2 ads +100 coins, the last). Taking x2 Coins ends the offers for that run.
const EXTRA_LIVES := [{"ads": 1, "bonus": 0}, {"ads": 2, "bonus": 50}, {"ads": 2, "bonus": 100}]
# D110 owner: home screen "+50 coins" for an ad, a few times a day
const HOME_AD_COINS := 50
const HOME_AD_PER_DAY := 5
const LUCKY_PER_LEVEL := 0.04         # Lucky Coins: +4% coins per cell (+48% full)


static func land_at(m: float) -> String:
	var mm := fposmod(maxf(m, 0.0), LAND_LOOP_M)
	var land: String = LANDS[0][1]
	for l in LANDS:
		if mm >= float(l[0]):
			land = l[1]
	return land


static func stage_index(m: float) -> int:
	var idx := 0
	for i in STAGES.size():
		if m >= STAGES[i]["from"]:
			idx = i
	return idx


static func stage_at(m: float) -> Dictionary:
	return STAGES[stage_index(m)]


# The real jump path: feet height for every tick of a fully HELD jump, integrated exactly like
# main.gd runner_physics(). Index k = k-th tick after take-off. During tick k the runner also
# moves forward, so its left edge is at take_x + v * DT * (k + 1).
# Coins, air walls, bricks and jump lengths all come from this one array.
static var _held: PackedFloat32Array = PackedFloat32Array()


static func held_path() -> PackedFloat32Array:
	if _held.size() > 0:
		return _held
	var y := 0.0
	var vy := JUMP_V
	var arr := PackedFloat32Array()
	for i in 2000:
		var g := G_HOLD if vy > 0.0 else G_FALL
		vy = maxf(vy - g * DT, -MAX_FALL)
		y += vy * DT
		if y <= 0.0:
			break
		arr.append(y)
	_held = arr
	return arr


static func spring_path() -> PackedFloat32Array:
	## feet height per tick after a spring pad (light gravity up, normal down), from y = 0
	var y := 0.0
	var vy := SPRING_V
	var arr := PackedFloat32Array()
	for i in 2000:
		var g := G_HOLD if vy > 0.0 else G_FALL
		vy = maxf(vy - g * DT, -MAX_FALL)
		y += vy * DT
		if y <= 0.0:
			break
		arr.append(y)
	return arr


static func peak_tick() -> int:
	var path := held_path()
	var best := 0
	for k in path.size():
		if path[k] > path[best]:
			best = k
	return best


static func full_jump_air() -> float:
	return (held_path().size() + 1) * DT


static func jump_len(v: float) -> float:
	## horizontal length of a full (held) jump at speed v
	return v * full_jump_air()

const SITE_URL := "https://my-projects-spacelab.github.io"   # D141: privacy policy and terms pages

# D142 owner: the daily reward calendar (7 days, then it starts again). A missed day is never lost:
# the next open claims the next day of the calendar.
const DAILY_REWARDS := [{"coins": 100}, {"coins": 150}, {"coins": 200}, {"coins": 250}, {"coins": 300}, {"coins": 400}, {"crystals": 5}]
# D142 owner: an announcement bar on home (empty = hidden). Change the text with an update; the player
# taps it once to close it.
const NEWS := ""

# D144 owner: the music. Cleaned and balanced from the owner's tracks (art_source: the originals): each file
# plays its intro once, then loops from loop_start (the loop point was matched by sound and beat).
# Home and the frost land: Midnight (the main theme); purple land: Glass Bell; tile land: Meridian;
# the sea: Sunny Bounce; MADNESS x2 and the GAUNTLET: Madness (Midnight, faster and brighter).
const MUSIC := {
	"midnight": {"file": "res://sound/music/midnight.ogg", "loop_start": 44.6, "run_start": 13.5},
	"glass_bell": {"file": "res://sound/music/glass_bell.ogg", "loop_start": 68.1, "run_start": 13.5},
	"meridian": {"file": "res://sound/music/meridian.ogg", "loop_start": 33.8, "run_start": 0.2},
	"sunny": {"file": "res://sound/music/sunny.ogg", "loop_start": 62.9, "run_start": 5.35},
	"madness": {"file": "res://sound/music/madness.ogg", "loop_start": 41.3, "run_start": 0.0},
}
const MUSIC_BY_LAND := {"frost": "midnight", "purple": "glass_bell", "tile": "meridian"}
const MUSIC_DB := -4.0          # the music sits under the sound effects (files at -18 LUFS)
const MUSIC_FADE_S := 3.5       # D160 owner: a slow, soft crossfade between two pieces (was 1.4)
const MUSIC_FADE_QUICK_S := 3.5  # D160 owner: Play again / Home: the same slow fade too (D159 was 0.3: too fast)
# D146 owner: every run starts its music fresh from "run_start" (where the full beat comes in),
# like Subway Surfers. false = the music goes on from where it was (dev key I switches, to compare)
const GAPPI_SOUNDS := true       # D177 owner yes: Gappi's own hit, dizzy and fall sounds (Gapster / Gaplord: the deeper ones)
# D166: camera: 0 whole pixels (D151), 1 smooth, 2 even steps. The owner picks after a test on laptop + phone (F9)
const CAM_MODE := 0               # D183 owner: no even steps (its small zoom in and out was visible)
# D167 owner idea (preview, off): [from m, extra view] e.g. [[1500.0, 0.05], [2500.0, 0.05]] = +5% at 1,500 m, +5% more at 2,500 m
const ZOOM_STEPS := []
const ZOOM_STEP_M := 100.0
const MUSIC_FRESH_RUN := false   # D160 owner: song 1 just goes on looping (no restart each Play again)

