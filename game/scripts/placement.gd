extends RefCounted
## Where pieces, coins and power-up spots go.
## Used by the game (main.gd); the old coin lab is in archive/cleanup_d181/game/. What you tuned in the lab
## is exactly what the game builds. All numbers come from tuning.gd.

const Tuning = preload("res://scripts/tuning.gd")

const JUMP_PIECES := ["hurdle", "pit", "hurdle_wall", "bridge", "brick_row", "brick_stairs", "spring_wall",
	"step", "step_up", "brick_gap"]


# ---------------- objects ----------------
static func make_wall(x: float, mat: String, open_m: float, tut := false, w := -1.0) -> Dictionary:
	## w > thickness = a wide wall (D62): its hole stays open for the extra run through it
	var ww: float = Tuning.WALLS[mat]["thick"] if w <= 0.0 else maxf(w, Tuning.WALLS[mat]["thick"])
	return {"t": "wall", "mat": mat, "x": x, "w": ww, "open_m": Tuning.wide_open_m(open_m, ww),
		"hole": null, "broken": false, "inside": false, "passed": false, "tut": tut}


static func make_hurdle(x: float) -> Dictionary:
	return {"t": "hurdle", "x": x, "w": Tuning.HURDLE_W, "tut": false, "passed": false}


static func make_spring(x: float, y: float) -> Dictionary:
	return {"t": "spring", "x": x, "w": Tuning.SPRING_W, "y": y, "passed": false, "push": 0.0}


static func make_block(x: float, w: float, y0: float, y1: float, solid: bool) -> Dictionary:
	## solid = a step standing on the ground (its side trips you); otherwise a one-way
	## floating brick row (jump up through it, land on top).
	return {"t": "block", "x": x, "w": w, "y0": y0, "y1": y1, "solid": solid, "passed": false}


const WALL_PIECES := ["wall", "glass", "wide_wall", "big_wall", "wood_wall", "red_wall", "drop_wall"]


static func jump_lead(kind: String, v: float) -> float:
	## D82: how far before a piece's x its jump starts (-1 = no jump needed)
	match kind:
		"hurdle":
			return v * Tuning.DT * (Tuning.peak_tick() + 1) + Tuning.HITBOX_W
		"pit", "brick_gap":
			return Tuning.HITBOX_W + 0.3
		"brick_row", "brick_stairs":
			return Tuning.HITBOX_W + v * Tuning.BRICK_TAKE_S
		"step", "step_up":
			return Tuning.HITBOX_W + v * Tuning.STEP_TAKE_S
		"hurdle_wall", "bridge", "spring_wall":
			return 0.3                       # x is where the jump / the pad is
	return -1.0


static func need_after(kind: String, v: float) -> float:
	## Free space physics needs after a piece (metres): recharge or landing, plus reaction time.
	var react := Tuning.REACTION_S * v
	if kind in JUMP_PIECES:
		return Tuning.LAND_FRAC * Tuning.jump_len(v) + react
	return Tuning.RECHARGE_M + react


# ---------------- coins ----------------
static func coin(out: Array, x: float, y: float) -> void:
	out.append({"t": "coin", "x": x, "y": y, "w": 0.0, "taken": false})


static func coin_line(out: Array, x: float, n: int, y: float) -> void:
	for i in n:
		coin(out, x + i * Tuning.COIN_LINE_GAP, y)


static func coin_group(out: Array, take: float, v: float, k_center: int, n: int) -> void:
	## n coins on the exact held-jump path (take-off at x = take), centred on tick k_center.
	## Following that jump collects all of them.
	var path := Tuning.held_path()
	var step := maxi(int(round(Tuning.COIN_SPACING / (v * Tuning.DT))), 1)
	for i in n:
		var k := clampi(k_center + (i - n / 2) * step, 0, path.size() - 1)
		coin(out, path_x(take, v, k) + Tuning.HITBOX_W * 0.5, path[k] + Tuning.HITBOX_H * 0.5)


static func coins_on_top(out: Array, x0: float, x1: float, top: float, n: int) -> void:
	## n coins standing on a block, centred, at body height.
	var mid := (x0 + x1) * 0.5
	for i in n:
		coin(out, mid + (i - (n - 1) * 0.5) * Tuning.COIN_LINE_GAP, top + Tuning.HITBOX_H * 0.5)


static func path_x(take: float, v: float, k: int) -> float:
	## runner's left edge k ticks after a take-off at x = take
	return take + v * Tuning.DT * (k + 1)


static func first_tick_below(y: float, after: int) -> int:
	var path := Tuning.held_path()
	for k in range(after, path.size()):
		if path[k] <= y:
			return k
	return path.size() - 1


# ---------------- pieces ----------------
static func place(out: Array, kind: String, x: float, st: Dictionary, v: float,
		rng: RandomNumberGenerator) -> Dictionary:
	## Places one piece (plus coins) at x. Returns {"end": x where the piece ends,
	## "has_spot": bool, "spot": Vector2 where a power-up may float}.
	var res := {"end": x, "has_spot": false, "spot": Vector2.ZERO}
	var jl := Tuning.jump_len(v)
	var peak := Tuning.peak_tick()
	var path := Tuning.held_path()
	match kind:
		"wall":
			out.append(make_wall(x, "brick", st["brick_open_m"]))
			var e: float = x + Tuning.WALLS["brick"]["thick"]
			coin_line(out, e + Tuning.COIN_SPACING, Tuning.COINS_AFTER_WALL, Tuning.HITBOX_H * 0.5)
			res["end"] = e
		"wide_wall", "big_wall":
			var ww: float = Tuning.WIDE_WALL_W if kind == "wide_wall" else Tuning.BIG_WALL_W
			out.append(make_wall(x, "brick", st["brick_open_m"], false, ww))
			coin_line(out, x + 0.6, int(ww / Tuning.COIN_LINE_GAP), Tuning.HITBOX_H * 0.5)   # coins inside the tunnel
			res["end"] = x + ww
		"wood_wall", "red_wall", "drop_wall":
			# D68: wood = thick, closes sooner; red = snaps fast; drop = falls from the sky just before you
			var mat := "wood" if kind == "wood_wall" else ("red" if kind == "red_wall" else "brick")
			var om: float = st["brick_open_m"] if mat == "brick" else Tuning.WALLS[mat]["open_m"] * float(st.get("tight", 1.0))
			var dw := make_wall(x, mat, om)
			if kind == "drop_wall":
				dw["drop_y"] = Tuning.DROP_FROM_Y
			out.append(dw)
			var e2: float = x + dw["w"]
			coin_line(out, e2 + Tuning.COIN_SPACING, Tuning.COINS_AFTER_WALL, Tuning.HITBOX_H * 0.5)
			res["end"] = e2
		"spring_wall":
			# D68: a spring pad throws you high; a wall waits just after the top of that arc:
			# hole it in the air while you fly (the physics chain: pad -> arc -> air hole -> landing)
			var sp_path := Tuning.spring_path()
			var sk := 0
			for k in sp_path.size():
				if sp_path[k] > sp_path[sk]:
					sk = k
			out.append(make_spring(x, 0.0))
			var l0 := x + 0.1 - Tuning.HITBOX_W            # runner's left edge when the pad fires
			var kc2 := sk + int(round(Tuning.AIR_CONTACT_AFTER_PEAK / Tuning.DT))
			var wx2 := l0 + Tuning.HITBOX_W + v * Tuning.DT * (kc2 + 1)
			var w2 := make_wall(wx2, "brick", st["brick_open_m"])
			w2["air"] = true
			out.append(w2)
			var stp := maxi(int(round(Tuning.COIN_SPACING / (v * Tuning.DT))), 1)
			for i in Tuning.COINS_AIR:
				var k2 := clampi(sk - (Tuning.COINS_AIR - 1) * stp + i * stp, 0, sp_path.size() - 1)
				coin(out, l0 + v * Tuning.DT * (k2 + 1) + Tuning.HITBOX_W * 0.5, sp_path[k2] + Tuning.HITBOX_H * 0.5)
			res["end"] = maxf(wx2 + Tuning.WALLS["brick"]["thick"], l0 + Tuning.HITBOX_W + v * Tuning.DT * sp_path.size())
		"glass":
			out.append(make_wall(x, "glass", -1.0))     # needs a hole; the hole never closes
			res["end"] = x + Tuning.WALLS["glass"]["thick"]
		"hurdle":
			# a held jump whose top is right over the hurdle; coins at the top
			var hc := x + Tuning.HURDLE_W * 0.5 - Tuning.HITBOX_W * 0.5
			var take := hc - v * Tuning.DT * (peak + 1)
			var hd := make_hurdle(x)
			hd["take"] = take
			out.append(hd)
			coin_group(out, take, v, peak, Tuning.COINS_HURDLE)
			res["end"] = x + Tuning.HURDLE_W
			res["has_spot"] = true
			res["spot"] = Vector2(path_x(take, v, peak) + Tuning.HITBOX_W * 0.5, path[peak] + Tuning.HITBOX_H * 0.5 + Tuning.POWER_ABOVE_COINS)
		"pit":
			var pw := minf(rng.randf_range(st["pit"][0], st["pit"][1]), Tuning.LAND_FRAC * jl)
			out.append({"t": "pit", "x": x, "w": pw, "take": x - Tuning.HITBOX_W})
			coin_group(out, x - Tuning.HITBOX_W, v, peak, Tuning.COINS_PIT)
			res["end"] = x + pw
		"hurdle_wall", "bridge":
			# x = take-off spot. Hurdle reached AIR_HURDLE_AT_S after take-off; wall touched
			# AIR_CONTACT_AFTER_PEAK after the top of a held jump.
			var take := x
			var kc := peak + int(round(Tuning.AIR_CONTACT_AFTER_PEAK / Tuning.DT))
			var wx := take + Tuning.HITBOX_W + v * Tuning.DT * (kc + 1)
			var thick: float = Tuning.WALLS["brick"]["thick"]
			if kind == "hurdle_wall":
				var hd2 := make_hurdle(take + Tuning.HITBOX_W + v * Tuning.AIR_HURDLE_AT_S)
				hd2["take"] = take
				hd2["wall_combo"] = true           # D81: drawn as the lava egg (jump + air hole)
				out.append(hd2)
			else:
				var p0 := take + Tuning.HITBOX_W + v * Tuning.BRIDGE_PIT_LEAD_S
				var p1 := wx + thick + v * Tuning.BRIDGE_PIT_TAIL_S
				out.append({"t": "pit", "x": p0, "w": p1 - p0, "take": take})
			var w := make_wall(wx, "brick", st["brick_open_m"])
			w["air"] = true
			w["take"] = take
			w["deep"] = kind == "bridge"
			out.append(w)
			coin_group(out, take, v, kc, Tuning.COINS_AIR)
			res["end"] = wx + thick
		"brick_row":
			# optional floating row: run under it, or hold-jump onto it for coins
			var lo: Array = Tuning.BRICK_LOW
			var L := maxf(rng.randf_range(Tuning.BRICK_ROW_LEN[0], Tuning.BRICK_ROW_LEN[1]), Tuning.BRICK_ROW_LEN_S * v)
			var b := make_block(x, L, lo[0], lo[1], false)
			b["take"] = x - Tuning.HITBOX_W - v * Tuning.BRICK_TAKE_S
			out.append(b)
			coins_on_top(out, x, x + L, lo[1], Tuning.COINS_ON_BLOCK)
			res["end"] = x + L
			res["has_spot"] = true
			res["spot"] = Vector2(x + L * 0.5, lo[1] + Tuning.HITBOX_H * 0.5 + Tuning.POWER_ABOVE_COINS)
		"brick_stairs":
			# low row, then a high row reachable only from the low row
			var lo2: Array = Tuning.BRICK_LOW
			var hi: Array = Tuning.BRICK_HIGH
			# the low row must hold the landing AND the next take-off: length grows with speed
			var L1: float = Tuning.STAIRS_LOW_LEN_S * v + Tuning.STAIRS_LOW_LEN_ADD
			var b1 := make_block(x, L1, lo2[0], lo2[1], false)
			b1["take"] = x - Tuning.HITBOX_W - v * Tuning.BRICK_TAKE_S
			out.append(b1)
			var hx := x + L1 - Tuning.STAIRS_OVERLAP
			var L2: float = Tuning.BRICK_ROW_LEN[1]
			var b2 := make_block(hx, L2, hi[0], hi[1], false)
			b2["take"] = x + L1 - Tuning.HITBOX_W - v * Tuning.BRICK_TAKE_S
			out.append(b2)
			coins_on_top(out, hx, hx + L2, hi[1], Tuning.COINS_ON_BLOCK)
			res["end"] = hx + L2
			res["has_spot"] = true
			res["spot"] = Vector2(hx + L2 * 0.5, hi[1] + Tuning.HITBOX_H * 0.5 + Tuning.POWER_ABOVE_COINS)
		"step", "step_up":
			# steps are TAP pieces: a tap lands you on top; the step's length grows with speed
			# so there is room to land and tap again
			var sw := maxf(Tuning.STEP_W, Tuning.STEP_W_S * v)
			var s1 := make_block(x, sw, 0.0, Tuning.STEP_H, true)
			s1["take"] = x - Tuning.HITBOX_W - v * Tuning.STEP_TAKE_S
			s1["tap"] = true
			out.append(s1)
			res["end"] = x + sw
			if kind == "step":
				coins_on_top(out, x, x + sw, Tuning.STEP_H, Tuning.COINS_ON_BLOCK)
			else:
				var x2 := x + sw
				var s2 := make_block(x2, sw, 0.0, Tuning.STEP_H2, true)
				s2["take"] = x2 - Tuning.HITBOX_W - v * Tuning.STEP_TAKE_S
				s2["tap"] = true
				out.append(s2)
				coins_on_top(out, x2, x2 + sw, Tuning.STEP_H2, Tuning.COINS_ON_BLOCK)
				res["end"] = x2 + sw
		"brick_gap":
			# a gap too wide to jump, with a brick row floating over it: jump on, run, jump off
			var lo3: Array = Tuning.BRICK_LOW
			var take3 := x - Tuning.HITBOX_W
			var row0 := path_x(take3, v, peak) - Tuning.BRICK_GAP_ROW_LEAD
			var kd := first_tick_below(lo3[1], peak)
			var land := path_x(take3, v, kd)
			var row1 := land + maxf(Tuning.BRICK_GAP_RUN_S * v, Tuning.BRICK_GAP_RUN_MIN)
			var row := make_block(row0, row1 - row0, lo3[0], lo3[1], false)
			row["take"] = row1 - Tuning.HITBOX_W - v * Tuning.BRICK_GAP_JUMP_OFF_S
			var pit_end := row1 + Tuning.BRICK_GAP_AFTER_FRAC * jl
			out.append({"t": "pit", "x": x, "w": pit_end - x, "take": take3})
			out.append(row)
			coins_on_top(out, row0, row1, lo3[1], Tuning.COINS_ON_BLOCK)
			res["end"] = pit_end
	return res
