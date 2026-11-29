extends RefCounted
## Every number the game plays by. Mirrors tools/chain_check.py.
## Units: metres and seconds. Runner is 1.0 m tall.
## Change numbers here, then run `python3 tools/chain_check.py` to check the chain.

# ---- speed (smooth curve, never steps) ----
const SPEED_START := 6.0
const SPEED_GAIN := 6.0
const SPEED_SCALE := 3500.0       # stretched for ~10k runs (GDD had 1200)
const TUTORIAL_SPEED := 0.7       # tutorial runs at 70%

# ---- runner ----
const HITBOX_W := 0.44
const HITBOX_H := 0.86
const DRAW_W := 0.6
const DRAW_H := 1.0

# ---- jump (D07: hold = rise, release = start falling) ----
const JUMP_V := 8.5
const G_HOLD := 18.0              # rising while held
const G_RELEASE := 36.0           # rising after release
const G_FALL := 42.0
const MAX_FALL := 18.0
const MIN_RISE := 0.10            # a tap always gives at least this much rise (clears hurdles)
const JUMP_CUT_V := 2.0           # on release, upward speed is cut to this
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
const JUMP_HOLE_MARGIN := 0.45    # extra room above head and below feet (D18)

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

# ---- feel ----
const FREEZE_THROW := 0.05
const FREEZE_PERFECT := 0.08
const NEAR_MISS_S := 0.12
const NEAR_MISS_SCALE := 0.3
const NEAR_MISS_TIME := 0.5

# ---- breathers (D15): speed dip, content stays the same ----
const BREATHER_FIRST_M := 1500.0
const BREATHER_EVERY_M := 700.0
const BREATHER_DIP := 0.05
const BREATHER_DOWN_S := 1.0
const BREATHER_HOLD_S := 10.0
const BREATHER_UP_S := 3.0

# ---- stages: introduce -> hold -> tighten -> next (docs/PACING.md) ----
# w = piece weights, gap_s = time between pieces at current speed,
# perfect/good = upper edge of the window in seconds (lower edge is HOLE_OPEN_S),
# jump_shrink_s = jump-hole margin shrinks to 0 over this time (0 = never).
const STAGES := [
	{"from": 0.0, "name": "Walls", "w": {"wall": 1.0}, "gap_s": [2.6, 3.4],
		"brick_open_m": 12.0, "perfect": 0.30, "good": 0.55, "max_combo": 5, "jump_shrink_s": 0.0, "pit": [1.2, 1.6]},
	{"from": 400.0, "name": "Hurdles", "w": {"wall": 3.0, "hurdle": 2.0}, "gap_s": [2.3, 3.0],
		"brick_open_m": 12.0, "perfect": 0.30, "good": 0.55, "max_combo": 5, "jump_shrink_s": 0.0, "pit": [1.2, 1.6]},
	{"from": 900.0, "name": "Gaps", "w": {"wall": 3.0, "hurdle": 2.0, "pit": 2.0}, "gap_s": [2.0, 2.8],
		"brick_open_m": 11.0, "perfect": 0.30, "good": 0.55, "max_combo": 5, "jump_shrink_s": 0.0, "pit": [1.2, 1.8]},
	{"from": 1500.0, "name": "Mix", "w": {"wall": 4.0, "hurdle": 2.0, "pit": 2.0, "glass": 1.0}, "gap_s": [1.6, 2.4],
		"brick_open_m": 9.6, "perfect": 0.27, "good": 0.50, "max_combo": 5, "jump_shrink_s": 0.0, "pit": [1.4, 2.2]},
	{"from": 2200.0, "name": "Jump holes", "w": {"wall": 4.0, "hurdle": 2.0, "pit": 2.0, "glass": 1.0, "hurdle_wall": 2.0}, "gap_s": [1.4, 2.2],
		"brick_open_m": 9.6, "perfect": 0.27, "good": 0.50, "max_combo": 5, "jump_shrink_s": 2.0, "pit": [1.4, 2.4]},
	{"from": 3500.0, "name": "Jump holes, faster", "w": {"wall": 4.0, "hurdle": 2.0, "pit": 2.0, "glass": 1.0, "hurdle_wall": 3.0}, "gap_s": [1.2, 2.0],
		"brick_open_m": 9.6, "perfect": 0.24, "good": 0.45, "max_combo": 6, "jump_shrink_s": 1.0, "pit": [1.6, 2.6]},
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


static func full_jump_air() -> float:
	# rise while held + fall from peak (matches chain_check.py: ~0.78 s)
	var rise := JUMP_V / G_HOLD
	var h := JUMP_V * JUMP_V / (2.0 * G_HOLD)
	return rise + sqrt(2.0 * h / G_FALL)
