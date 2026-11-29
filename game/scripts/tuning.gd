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
const JUMP_V := 8.5
const G_HOLD := 16.5              # rising while held (D27: a bit higher / longer than GDD 18)
const G_RELEASE := 36.0           # rising after release
const G_FALL := 34.0              # D27: a bit more hang time than GDD 42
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
const SLOWMO_IN_RATE := 8.0       # time scale eases down (per second), never a hard cut
const SLOWMO_OUT_RATE := 3.0

# ---- placement (D28): space after each piece comes from physics, not guesses ----
const REACTION_S := 0.5           # time to see the next piece and act
const LAND_FRAC := 0.6            # after a jump piece you may land up to 60% of a full jump later

# ---- tutorial (D25) ----
const TUT_RUNUP_S := 3.0          # each tutorial piece has its own 3 s run-up; rewind goes to its start

# ---- breathers (D15): speed dip, content stays the same ----
const BREATHER_FIRST_M := 450.0
const BREATHER_EVERY_M := 450.0
const BREATHER_DIP := 0.05
const BREATHER_DOWN_S := 1.0
const BREATHER_HOLD_S := 10.0
const BREATHER_UP_S := 3.0

# ---- stages: introduce -> hold -> tighten -> next (docs/PACING.md) ----
# w = piece weights, gap_s = time between pieces at current speed,
# perfect/good = upper edge of the window in seconds (lower edge is HOLE_OPEN_S),
# jump_shrink_s = jump-hole margin shrinks to 0 over this time (0 = never).
const STAGES := [
	{"from": 0.0, "name": "Walls + hurdles", "w": {"wall": 3.0, "hurdle": 2.0}, "gap_s": [1.8, 2.6],
		"brick_open_m": 11.0, "perfect": 0.30, "good": 0.55, "max_combo": 5, "jump_shrink_s": 0.0, "pit": [1.4, 2.0]},
	{"from": 150.0, "name": "Glass + gaps", "w": {"wall": 3.0, "hurdle": 2.0, "glass": 1.0, "pit": 2.0}, "gap_s": [1.6, 2.4],
		"brick_open_m": 11.0, "perfect": 0.30, "good": 0.55, "max_combo": 5, "jump_shrink_s": 0.0, "pit": [1.4, 2.2]},
	{"from": 350.0, "name": "Tighter", "w": {"wall": 3.0, "hurdle": 2.0, "glass": 1.0, "pit": 2.0}, "gap_s": [1.3, 2.0],
		"brick_open_m": 10.4, "perfect": 0.28, "good": 0.52, "max_combo": 5, "jump_shrink_s": 0.0, "pit": [1.6, 2.6]},
	{"from": 600.0, "name": "Jump holes", "w": {"wall": 3.0, "hurdle": 2.0, "glass": 1.0, "pit": 2.0, "hurdle_wall": 2.0}, "gap_s": [1.3, 2.0],
		"brick_open_m": 10.4, "perfect": 0.28, "good": 0.52, "max_combo": 5, "jump_shrink_s": 0.0, "pit": [1.6, 2.6]},
	{"from": 900.0, "name": "Jump holes: room shrinks in 2 s", "w": {"wall": 3.0, "hurdle": 2.0, "glass": 1.0, "pit": 2.0, "hurdle_wall": 3.0}, "gap_s": [1.2, 1.9],
		"brick_open_m": 9.6, "perfect": 0.27, "good": 0.50, "max_combo": 5, "jump_shrink_s": 2.0, "pit": [1.8, 2.8]},
	{"from": 1300.0, "name": "Faster: room shrinks in 1 s", "w": {"wall": 3.0, "hurdle": 2.0, "glass": 1.0, "pit": 2.0, "hurdle_wall": 3.0}, "gap_s": [1.1, 1.8],
		"brick_open_m": 9.6, "perfect": 0.24, "good": 0.45, "max_combo": 6, "jump_shrink_s": 1.0, "pit": [2.0, 3.0]},
	{"from": 2000.0, "name": "Expert", "w": {"wall": 3.0, "hurdle": 2.0, "glass": 1.0, "pit": 2.0, "hurdle_wall": 3.0}, "gap_s": [1.0, 1.6],
		"brick_open_m": 9.6, "perfect": 0.21, "good": 0.40, "max_combo": 8, "jump_shrink_s": 1.0, "pit": [2.0, 3.2]},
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


static func jump_len(v: float) -> float:
	## horizontal length of a full (held) jump at speed v
	return v * full_jump_air()


static func full_jump_air() -> float:
	# rise while held + fall from peak (matches chain_check.py: ~0.87 s)
	var rise := JUMP_V / G_HOLD
	var h := JUMP_V * JUMP_V / (2.0 * G_HOLD)
	return rise + sqrt(2.0 * h / G_FALL)
