extends RefCounted
## Every number the game plays by. Mirrors tools/chain_check.py.
## Units: metres and seconds. Runner is 1.0 m tall.
## Change numbers here, then run `python3 tools/chain_check.py` to check the chain.

# ---- speed (smooth curve, never steps) ----
const SPEED_START := 7.5          # = owner's 2D sample start (7.5 runner-heights per second)
const SPEED_GAIN := 5.5           # cap 13 m/s (keeps every danger visible >= 1.2 s, see VIEW_* in main.gd)
const SPEED_SCALE := 2500.0
const TUTORIAL_SPEED := 1.0       # tutorial runs at start speed (0.7 felt like slow motion)
# D26: speed NEVER jumps. It moves toward its target by at most these rates.
const ACCEL := 3.0                # m/s per second (standstill -> 7.5 in 2.5 s)
const DECEL := 2.0                # m/s per second

# ---- runner ----
const HITBOX_W := 0.44
const HITBOX_H := 0.86
const DRAW_W := 0.6
const DRAW_H := 1.0

# ---- jump (D07: hold = rise, release = start falling) ----
# D43 jump designed by result (Mario-style, no apex float):
#   tap  (release at once) = 0.86 m high, 400 ms in the air
#   hold (full)            = 1.56 m high, 617 ms in the air  ("same n, +0.2 s")
#   holding longer in between = smoothly higher (0.08 s -> 1.13 m, 0.2 s -> 1.43 m)
# Letting go switches to the heavier gravity for the rest of the rise (rounded, not a dead stop).
const JUMP_V := 9.0
const G_HOLD := 25.3              # rising while held
const G_RELEASE := 45.0           # rising after release (stays until the top, like Mario)
const G_FALL := 45.0              # falling
const MAX_FALL := 18.0
# D30 apex hang: near the top of a HELD jump gravity drops, so you float almost flat for ~0.25 s.
# That flat moment is the window for an air hole.
const APEX_VY := 1.0              # |vertical speed| below this = "at the top" (coach cue only)
const DT := 1.0 / 120.0           # physics tick (project setting physics_ticks_per_second = 120)
# D35: air walls are placed from the real jump path: you touch the wall this long after the top
# of a held jump, and the hurdle in front is reached this long after take-off.
const AIR_CONTACT_AFTER_PEAK := 0.05     # tuned with tools/sim.py: beginner 44% / average 82% / good 98% at introduction (D43)
const AIR_HURDLE_AT_S := 0.15
const COYOTE := 0.10
const JUMP_BUFFER := 0.12

# ---- magic hole ----
const THROW_RANGE := 8.0
const RECHARGE_M := 2.1
const RECHARGE_MIN := 0.12
const RECHARGE_MAX_FRAC := 0.45
const THROW_EARLY_FIRE := 0.10    # tap in last 0.10 s of recharge fires when ready
const HOLE_H := 1.4
const HOLE_OPEN_S := 0.12         # hole takes this long to open = the "too late" line
const SNAP_SHRINK_S := 0.25       # real crush (D09): top comes down over this time
const AIR_HOLE_MIN_Y := 0.30      # above this feet height a throw makes a jump hole
# D31: air-hole extra room (above head AND below feet) comes from the stage: big when introduced,
# smaller later. The room SHRINKING over time is a v2 feature.

# ---- pieces ----
const WALL_H := 5.0
const WALLS := {
	"brick": {"thick": 0.5, "open_m": 9.6, "death": "CRUSHED!"},
	"glass": {"thick": 0.3, "open_m": -1.0, "death": ""},
	"wood": {"thick": 1.5, "open_m": 6.8, "death": "STUCK!"},
	"red": {"thick": 0.5, "open_m": 5.8, "death": "CRUSHED!"},
}
const HURDLE_H := 0.5
const HURDLE_W := 0.3
const FALL_DEATH_Y := -1.5
const COIN_R := 0.25
const BULLSEYE_M := 0.12          # air hole: pass within 12 cm of its centre = BULLSEYE
# D44 rule B: the hole appears at the click, and takes the runner's height when its
# HOLE_OPEN_S ripple finishes. If the feet are at or below the stage's floor_snap then,
# the hole reaches down to the floor (protection), shrinking stage by stage.
# D39: the air hole's extra room depends on how well you timed the throw.
# Perfection is the skill, not a big hole.
const AIR_GRADE_ROOM := {"perfect": 1.0, "good": 0.7, "early": 0.45, "late": 0.45}

# ---- FEVER (D41): a streak of Perfects -> 6 s of double points and a small, eased speed boost ----
const FEVER_STREAK := 5
const FEVER_TIME := 6.0
const FEVER_SPEED := 1.06
const FEVER_POINTS := 2

# ---- autopilot skill tiers (D40): timing error (s, 1 sigma) and average lateness (s) ----
# aim = how long before contact they TRY to throw (beginners play safe, pros go for Perfect)
const SKILLS := [
	{"name": "BEGINNER", "sigma": 0.070, "late": 0.040, "aim": 0.40},
	{"name": "AVERAGE", "sigma": 0.050, "late": 0.025, "aim": 0.32},
	{"name": "GOOD", "sigma": 0.035, "late": 0.015, "aim": 0.26},
	{"name": "PRO", "sigma": 0.022, "late": 0.008, "aim": 0.21},
	{"name": "ACE", "sigma": 0.012, "late": 0.003, "aim": 0.19},
	{"name": "MACHINE", "sigma": 0.0, "late": 0.0, "aim": 0.20},
]

# ---- feel ----
const FREEZE_THROW := 0.0         # D38: freeze frames removed (owner saw a hitch on glass)
const FREEZE_PERFECT := 0.0
const NEAR_MISS_S := 0.12
const NEAR_MISS_SCALE := 0.3
const NEAR_MISS_TIME := 0.5
const SLOWMO_IN_RATE := 8.0       # time scale eases down (per second), never a hard cut
const SLOWMO_OUT_RATE := 3.0

# ---- placement (D28): space after each piece comes from physics, not guesses ----
const REACTION_S := 0.5           # time to see the next piece and act
const LAND_FRAC := 0.6            # after a jump piece you may land up to 60% of a full jump later
const GAP_RANDOM := 0.5           # C6: between patterns, space = need x (1 + random 0..0.5) (Chrome Dino max 1.5x)
const MAX_SAME_IN_ROW := 2        # C7: never 3 of the same piece in a row across patterns

# ---- tutorial (D25) ----
const TUT_RUNUP_S := 3.0          # each tutorial piece has its own 3 s run-up; rewind goes to its start

# ---- breathers (D15): speed dip, content stays the same ----
const BREATHER_FIRST_M := 450.0
const BREATHER_EVERY_M := 450.0
const BREATHER_DIP := 0.05
const BREATHER_DOWN_S := 1.0
const BREATHER_HOLD_S := 10.0
const BREATHER_UP_S := 3.0

# ---- patterns (D32): short authored phrases, like bars of music ----
# pieces: [kind, extra seconds after it]. The space after each piece is ALWAYS at least what
# physics needs (recharge + reaction after a wall, landing + reaction after a jump), plus the extra.
# wall_only = patterns with no jumping, used to stop long wall-only streaks.
# min_speed = groups unlock with speed (C8, like Chrome Dino's cactus groups).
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
}

# ---- stages: introduce -> hold -> tighten -> next (docs/PACING.md) ----
# p = pattern weights, rest_s = extra rest between patterns (alternates short / long),
# perfect/good = upper edge of the window in seconds (lower edge is HOLE_OPEN_S),
# air_margin = extra room above head and below feet for an air hole.
const STAGES := [
	{"from": 0.0, "name": "Warm-up", "rest_s": [0.9, 1.8], "air_margin": 0.8, "floor_snap": 1.2,
		"p": {"wall": 3.0, "hop": 3.0, "hop_hole": 2.0, "hole_hop": 2.0, "double": 1.0, "glass_run": 1.0},
		"brick_open_m": 11.0, "perfect": 0.30, "good": 0.55, "max_combo": 5, "pit": [1.4, 2.0]},
	{"from": 150.0, "name": "Leaps", "rest_s": [0.8, 1.6], "air_margin": 0.8, "floor_snap": 1.2,
		"p": {"wall": 2.0, "hop": 2.0, "hop_hole": 2.0, "hole_hop": 2.0, "double": 1.0, "glass_run": 1.0,
			"leap": 3.0, "leap_hole": 2.0, "hole_leap": 2.0, "double_hop": 1.0},
		"brick_open_m": 11.0, "perfect": 0.30, "good": 0.55, "max_combo": 5, "pit": [1.4, 2.2]},
	{"from": 350.0, "name": "Rhythm", "rest_s": [0.6, 1.4], "air_margin": 0.8, "floor_snap": 1.0,
		"p": {"wall": 1.0, "hop": 1.0, "hop_hole": 2.0, "hole_hop": 2.0, "double": 2.0, "glass_run": 1.0,
			"leap": 2.0, "leap_hole": 2.0, "hole_leap": 2.0, "double_hop": 1.0, "triple": 2.0, "slalom": 2.0},
		"brick_open_m": 10.4, "perfect": 0.28, "good": 0.52, "max_combo": 5, "pit": [1.6, 2.6]},
	{"from": 600.0, "name": "Air holes: hold jump, throw at the top", "rest_s": [0.6, 1.4], "air_margin": 1.0, "floor_snap": 1.0,
		"p": {"wall": 1.0, "hop_hole": 2.0, "hole_hop": 1.0, "double": 1.0, "glass_run": 1.0,
			"leap": 1.0, "leap_hole": 2.0, "hole_leap": 1.0, "triple": 1.0, "slalom": 1.0, "air_hole": 4.0},
		"brick_open_m": 10.4, "perfect": 0.28, "good": 0.52, "max_combo": 5, "pit": [1.6, 2.6]},
	{"from": 900.0, "name": "Bridges: hole in a wall over a gap", "rest_s": [0.6, 1.3], "air_margin": 0.8, "floor_snap": 0.8,
		"p": {"wall": 1.0, "hop_hole": 2.0, "hole_hop": 1.0, "double": 1.0, "glass_run": 1.0,
			"leap_hole": 2.0, "hole_leap": 1.0, "triple": 1.0, "slalom": 2.0, "air_hole": 3.0, "bridge": 3.0, "air_double": 1.0},
		"brick_open_m": 9.6, "perfect": 0.27, "good": 0.50, "max_combo": 5, "pit": [1.8, 2.8]},
	{"from": 1300.0, "name": "Faster", "rest_s": [0.5, 1.2], "air_margin": 0.65, "floor_snap": 0.7,
		"p": {"wall": 1.0, "hop_hole": 2.0, "hole_hop": 1.0, "double": 1.0, "glass_run": 1.0,
			"leap_hole": 2.0, "hole_leap": 1.0, "triple": 2.0, "slalom": 2.0, "air_hole": 3.0, "bridge": 3.0, "air_double": 2.0},
		"brick_open_m": 9.6, "perfect": 0.24, "good": 0.45, "max_combo": 6, "pit": [2.0, 3.0]},
	{"from": 2000.0, "name": "Expert", "rest_s": [0.4, 1.0], "air_margin": 0.5, "floor_snap": 0.5,
		"p": {"wall": 1.0, "hop_hole": 2.0, "hole_hop": 1.0, "double": 1.0, "glass_run": 1.0,
			"leap_hole": 2.0, "hole_leap": 1.0, "triple": 2.0, "slalom": 3.0, "air_hole": 3.0, "bridge": 3.0, "air_double": 3.0},
		"brick_open_m": 9.6, "perfect": 0.21, "good": 0.40, "max_combo": 8, "pit": [2.0, 3.2]},
]


static func speed_at(m: float) -> float:
	return SPEED_START + SPEED_GAIN * (1.0 - exp(-maxf(m, 0.0) / SPEED_SCALE))


static func stage_index(m: float) -> int:
	var idx := 0
	for i in STAGES.size():
		if m >= STAGES[i]["from"]:
			idx = i
	return idx


static func stage_at(m: float) -> Dictionary:
	return STAGES[stage_index(m)]


# ---- the real jump path (D35) ----
# Feet height for every physics tick of a fully HELD jump, integrated EXACTLY like
# main.gd runner_physics(). Index k = k-th tick after take-off (k = 0 is the take-off tick).
# During tick k the runner also moves forward, so its left edge is at take_x + v * DT * (k + 1).
# Coins, air walls, bridges and jump lengths all come from this one array.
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
