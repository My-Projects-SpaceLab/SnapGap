#!/usr/bin/env python3
"""SnapGap playtest bot: proves every piece can be beaten, and measures how hard it is.

It reads the numbers straight from game/scripts/tuning.gd, then replays the game's exact
120 Hz tick order (game/scripts/main.gd: step -> runner_physics -> move -> holes age -> collide)
for one piece at a time, at a fixed speed. It tries every take-off tick and every throw tick and
reports, in milliseconds:

  take-off window  = how long you may jump and still pass (for a held jump)
  throw window     = how long you may throw (at the best take-off)
  coins            = how many coins the "ideal" held jump collects out of the total

Run:  python3 tools/sim.py
If a line says IMPOSSIBLE, the piece's geometry is wrong. Fix tuning/placement before shipping.
Keep this file in step with main.gd (runner_physics, do_throw, hole_band, collide, place_piece).
"""
import math
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
TUNING = os.path.join(HERE, "..", "game", "scripts", "tuning.gd")


def load_consts(path):
    c = {}
    for line in open(path, encoding="utf-8"):
        m = re.match(r"const\s+(\w+)\s*:?=\s*([-0-9.]+(?:\s*/\s*[0-9.]+)?)\s*(#.*)?$", line.strip())
        if m:
            c[m.group(1)] = eval(m.group(2))
    return c


def load_literal(path, name):
    """GDScript dict/array literals are valid Python once true/false are mapped."""
    txt = open(path, encoding="utf-8").read()
    i = txt.index(f"const {name} :=") + len(f"const {name} :=")
    depth, j, started = 0, i, False
    while True:
        ch = txt[j]
        if ch in "[{":
            depth += 1
            started = True
        elif ch in "]}":
            depth -= 1
        j += 1
        if started and depth == 0:
            break
    lit = re.sub(r"#[^\n]*", "", txt[i:j]).replace("true", "True").replace("false", "False")
    return eval(lit)


C = load_consts(TUNING)
STAGES = load_literal(TUNING, "STAGES")
PATTERNS = load_literal(TUNING, "PATTERNS")
SKILLS = load_literal(TUNING, "SKILLS")
AIR_GRADE_ROOM = load_literal(TUNING, "AIR_GRADE_ROOM")
BRICK_LOW = load_literal(TUNING, "BRICK_LOW")
BRICK_HIGH = load_literal(TUNING, "BRICK_HIGH")
BRICK_UNDER = load_literal(TUNING, "BRICK_UNDER")
WALLS = load_literal(TUNING, "WALLS")
BRICK_UNDER2 = load_literal(TUNING, "BRICK_UNDER2")
BRICK_ROW_LEN = load_literal(TUNING, "BRICK_ROW_LEN")


SPEED_KNOTS = load_literal(TUNING, "SPEED_KNOTS")


def speed_at(m):
    """tuning.gd speed_at: straight lines between SPEED_KNOTS (D61)"""
    k = SPEED_KNOTS
    if m <= k[0][0]:
        return k[0][1]
    for i in range(1, len(k)):
        if m < k[i][0]:
            f = (m - k[i - 1][0]) / (k[i][0] - k[i - 1][0])
            return k[i - 1][1] + (k[i][1] - k[i - 1][1]) * f
    return k[-1][1]


def wide_open_m(open_m, w):
    """tuning.gd wide_open_m (D62)"""
    if open_m < 0 or w <= BRICK_T + 0.01:
        return open_m
    return open_m + (w - BRICK_T) + C["WIDE_OPEN_EXTRA_M"]
DT = C["DT"]
HB_W, HB_H = C["HITBOX_W"], C["HITBOX_H"]
BRICK_T = 0.5  # WALLS["brick"]["thick"]


# ---------------- the shared held-jump path (Tuning.held_path) ----------------
def held_path():
    y, vy, arr = 0.0, C["JUMP_V"], []
    for _ in range(2000):
        g = C["G_HOLD"] if vy > 0 else C["G_FALL"]
        vy = max(vy - g * DT, -C["MAX_FALL"])
        y += vy * DT
        if y <= 0:
            break
        arr.append(y)
    return arr


PATH = held_path()
PEAK = max(range(len(PATH)), key=lambda k: PATH[k])
AIR = (len(PATH) + 1) * DT


def jump_len(v):
    return v * AIR


# ---------------- piece geometry (main.gd place_piece) ----------------
def coin_group(take, v, k_center, n):
    """main.gd coin_group: n coins 0.8 m apart on the held path, centred on tick k_center"""
    step = max(int(round(0.8 / (v * DT))), 1)
    out = []
    for i in range(n):
        k = min(max(k_center + (i - n // 2) * step, 0), len(PATH) - 1)
        out.append([take + v * DT * (k + 1) + HB_W * 0.5, PATH[k] + HB_H * 0.5, False])
    return out


def coin_path(take, v):
    coins, last = [], -1e9
    for k, y in enumerate(PATH):
        cx = take + v * DT * (k + 1) + HB_W * 0.5
        if cx - last >= 0.8:
            coins.append([cx, y + HB_H * 0.5, False])
            last = cx
    return coins


def path_x(take, v, k):
    return take + v * DT * (k + 1)


def first_tick_below(y, after):
    for k in range(after, len(PATH)):
        if PATH[k] <= y:
            return k
    return len(PATH) - 1


BLOCKS = []      # filled by build(): dicts x, w, y0, y1, solid
TAKES = []       # filled by build(): list of (take_x, tap)


def build(kind, x, v, open_m=9.6, margin=0.8):
    """Returns (objects, coins, takeoff_x_hint, end_x). Blocks and all take-offs go to BLOCKS / TAKES."""
    walls, hurdles, pits, coins = [], [], [], []
    BLOCKS.clear()
    TAKES.clear()
    take = None
    jl = jump_len(v)
    if kind == "brick_row":
        lo = BRICK_LOW
        L = max(sum(BRICK_ROW_LEN) / 2, C["BRICK_ROW_LEN_S"] * v)
        BLOCKS.append(dict(x=x, w=L, y0=lo[0], y1=lo[1], solid=False))
        take = x - HB_W - v * C["BRICK_TAKE_S"]
        TAKES.append((take, False))
        coins = [[x + L / 2 + (i - 1) * C["COIN_LINE_GAP"], lo[1] + HB_H / 2, False] for i in range(3)]
        return walls, hurdles, pits, coins, take, x + L
    if kind == "brick_stairs":
        lo, hi = BRICK_LOW, BRICK_HIGH
        L1 = C["STAIRS_LOW_LEN_S"] * v + C["STAIRS_LOW_LEN_ADD"]
        BLOCKS.append(dict(x=x, w=L1, y0=lo[0], y1=lo[1], solid=False))
        hx = x + L1 - C["STAIRS_OVERLAP"]
        L2 = BRICK_ROW_LEN[1]
        BLOCKS.append(dict(x=hx, w=L2, y0=hi[0], y1=hi[1], solid=False))
        take = x - HB_W - v * C["BRICK_TAKE_S"]
        TAKES.extend([(take, False), (x + L1 - HB_W - v * C["BRICK_TAKE_S"], False)])
        coins = [[hx + L2 / 2 + (i - 1) * C["COIN_LINE_GAP"], hi[1] + HB_H / 2, False] for i in range(3)]
        return walls, hurdles, pits, coins, take, hx + L2
    if kind in ("step", "step_up"):
        sw = max(C["STEP_W"], C["STEP_W_S"] * v)
        BLOCKS.append(dict(x=x, w=sw, y0=0.0, y1=C["STEP_H"], solid=True))
        take = x - HB_W - v * C["STEP_TAKE_S"]
        TAKES.append((take, True))
        end = x + sw
        if kind == "step_up":
            x2 = x + sw
            BLOCKS.append(dict(x=x2, w=sw, y0=0.0, y1=C["STEP_H2"], solid=True))
            TAKES.append((x2 - HB_W - v * C["STEP_TAKE_S"], True))
            end = x2 + sw
        top = BLOCKS[-1]
        coins = [[top["x"] + sw / 2 + (i - 1) * C["COIN_LINE_GAP"], top["y1"] + HB_H / 2, False] for i in range(3)]
        return walls, hurdles, pits, coins, take, end
    if kind == "brick_gap":
        lo = BRICK_LOW
        take = x - HB_W
        row0 = path_x(take, v, PEAK) - C["BRICK_GAP_ROW_LEAD"]
        kd = first_tick_below(lo[1], PEAK)
        row1 = path_x(take, v, kd) + max(C["BRICK_GAP_RUN_S"] * v, C["BRICK_GAP_RUN_MIN"])
        BLOCKS.append(dict(x=row0, w=row1 - row0, y0=lo[0], y1=lo[1], solid=False))
        pit_end = row1 + C["BRICK_GAP_AFTER_FRAC"] * jl
        pits.append(dict(x=x, w=pit_end - x))
        TAKES.extend([(take, False), (row1 - HB_W - v * C["BRICK_GAP_JUMP_OFF_S"], False)])
        coins = [[(row0 + row1) / 2 + (i - 1) * C["COIN_LINE_GAP"], lo[1] + HB_H / 2, False] for i in range(3)]
        return walls, hurdles, pits, coins, take, pit_end
    if kind == "wall":
        walls.append(dict(x=x, w=BRICK_T, open_m=open_m, hole=None, air=False))
        end = x + BRICK_T
        coins = [[end + 0.8 + i * 0.7, 0.45, False] for i in range(3)]
    elif kind in ("wood_wall", "red_wall", "drop_wall"):
        mat = {"wood_wall": "wood", "red_wall": "red", "drop_wall": "brick"}[kind]
        th = WALLS[mat]["thick"]
        om = open_m if mat == "brick" else WALLS[mat]["open_m"]
        walls.append(dict(x=x, w=th, open_m=om, hole=None, air=False))
        end = x + th
        coins = [[end + 0.8 + i * 0.7, 0.45, False] for i in range(3)]
    elif kind in ("wide_wall", "big_wall"):
        ww = C["WIDE_WALL_W"] if kind == "wide_wall" else C["BIG_WALL_W"]
        walls.append(dict(x=x, w=ww, open_m=wide_open_m(open_m, ww), hole=None, air=False))
        end = x + ww
        coins = [[x + 0.6 + i * C["COIN_LINE_GAP"], 0.45, False] for i in range(int(ww / C["COIN_LINE_GAP"]))]
    elif kind == "hurdle":
        hc = x + C["HURDLE_W"] * 0.5 - HB_W * 0.5
        take = hc - v * DT * (PEAK + 1)
        hurdles.append(dict(x=x, w=C["HURDLE_W"]))
        coins = coin_group(take, v, PEAK, 3)
        end = x + C["HURDLE_W"]
    elif kind == "pit":
        pw = min(2.0, C["LAND_FRAC"] * jump_len(v))
        pits.append(dict(x=x, w=pw))
        take = x - HB_W
        coins = coin_group(take, v, PEAK, 5)
        end = x + pw
    elif kind in ("hurdle_wall", "bridge"):
        take = x
        kc = PEAK + int(round(C["AIR_CONTACT_AFTER_PEAK"] / DT))
        wx = take + HB_W + v * DT * (kc + 1)
        if kind == "hurdle_wall":
            hurdles.append(dict(x=take + HB_W + v * C["AIR_HURDLE_AT_S"], w=C["HURDLE_W"]))
        else:
            p0 = take + HB_W + v * 0.04
            p1 = wx + BRICK_T + v * 0.15
            pits.append(dict(x=p0, w=p1 - p0))
        walls.append(dict(x=wx, w=BRICK_T, open_m=open_m, hole=None, air=True))
        coins = coin_group(take, v, kc, 5)
        end = wx + BRICK_T
    return walls, hurdles, pits, coins, take, end


# ---------------- one run of the game's rules ----------------
def hole_band(h):
    left = h["open_m"] - h["ran"]
    if left <= 0:
        return (0.0, 0.0)
    k = min(max(left / h["shrink_m"], 0.0), 1.0)
    b0 = h.get("base", 0.0)
    if not h["air"]:
        return (b0, b0 + (h["core_t"] - b0) * k)
    if h.get("floor"):
        return (b0, b0 + (h["core_t"] + h["margin"] - b0) * k)
    b = max(h["core_b"] - h["margin"], b0)
    t = h["core_t"] + h["margin"]
    c, half = (b + t) / 2, (t - b) / 2 * k
    return (c - half, c + half)


def over_block(b, px):
    g = C["LAND_GRACE_X"]
    return px + HB_W + g > b["x"] and px - g < b["x"] + b["w"]


def land_ok(b, px, prev_ry, ry, vy):
    """main.gd block_landing: coming down through the top, or feet just below it near the peak"""
    if not over_block(b, px):
        return False
    top = b["y1"]
    crossing = vy <= 0 and prev_ry >= top - 0.02 and ry <= top
    pop = top - C["LAND_SNAP_UP"] <= ry < top
    return crossing or pop


def near_holed(walls, px):
    """main.gd near_holed_wall (D57): a holed wall ahead within AIR_ASSIST_M, or under you"""
    front = px + HB_W
    return any(w["hole"] is not None and w["x"] - front <= C["AIR_ASSIST_M"] and w["x"] + w["w"] > px
               for w in walls)


def ready_m_for(ttc, v, grace=None):
    """main.gd do_throw (D58): a throw up to the late grace too late still opens just in time"""
    g = C["LATE_GRACE_S"] if grace is None else grace
    if C["HOLE_OPEN_S"] - g <= ttc < C["HOLE_OPEN_S"]:
        return max(ttc * v - 0.01, 0.0)
    return C["HOLE_OPEN_S"] * v


def ground_step(px, ry, vy, prev, on_ground, blocks, pits):
    """main.gd runner_physics after the move: blocks (also under the ground), gaps, cliff edges.
    Returns (ry, vy, on_ground, landed, dead)."""
    landed = False
    if on_ground and abs(ry) > 0.001 and not any(over_block(b, px) and abs(ry - b["y1"]) < 0.01 for b in blocks):
        on_ground = False
    if not on_ground and vy <= C["LAND_SNAP_VY"]:
        tops = [b["y1"] for b in blocks if land_ok(b, px, prev, ry, vy)]
        if tops:
            ry, vy, on_ground, landed = max(tops), 0.0, True, True
    over = over_pits(px, pits)
    if on_ground and abs(ry) <= 0.001 and over:
        on_ground = False
    if not on_ground and vy <= 0 and -0.3 < ry <= 0 and prev >= -0.02 and not over:
        ry, vy, on_ground, landed = 0.0, 0.0, True, True
    if not on_ground and ry < -0.001 and not over:
        if ry >= -C["LAND_SNAP_UP"] and vy <= C["LAND_SNAP_VY"]:
            ry, vy, on_ground, landed = 0.0, 0.0, True, True
        else:
            return ry, vy, on_ground, landed, True
    cx = px + HB_W / 2
    if not on_ground and ry < C["SPLASH_Y"] and any(p.get("water") and p["x"] <= cx <= p["x"] + p["w"] for p in pits):
        return ry, vy, on_ground, landed, True
    return ry, vy, on_ground, landed, ry < C["FALL_DEATH_Y"]


def over_pits(px, pits):
    """main.gd over_pit: the whole hitbox is over gaps (gaps that touch count as one)"""
    cover, grew = px, True
    while grew:
        grew = False
        for p in pits:
            if p["x"] <= cover + 0.001 and p["x"] + p["w"] > cover:
                cover, grew = p["x"] + p["w"], True
        if cover >= px + HB_W:
            return True
    return False


def grade_of(ttc, perfect, good):
    if ttc < C["HOLE_OPEN_S"]:
        return "late"
    if ttc <= perfect:
        return "perfect"
    if ttc <= good:
        return "good"
    return "early"


def lock_hole(h, ry, on_ground):
    """main.gd lock_hole (rule B), relative to the wall's base (0 = ground or a brick top)"""
    h["locked"] = True
    base = h.get("base", 0.0)
    rel = ry - base
    if rel <= C["AIR_HOLE_MIN_Y"]:
        h.update(air=False, floor=True, core_b=base,
                 core_t=base + (C["HOLE_H"] if on_ground else max(C["HOLE_H"], rel + HB_H + h["margin"])))
        return
    h.update(air=True, core_b=ry, core_t=ry + HB_H, floor=(not on_ground) and rel <= h["floor_snap"])


def play(kind, v, jump_tick=None, throw_tick=None, hold=True, margin=0.8, open_m=9.6,
         perfect=0.30, good=0.55, info=None, floor_snap=1.2, jumps=None):
    """Bot presses jump at jump_tick (held until landing if hold) and throw at throw_tick.
    Returns (passed, coins_taken, coins_total)."""
    start = 0.0
    piece_x = PIECE_X
    walls, hurdles, pits, coins, take, end = build(kind, piece_x, v, open_m, margin)
    blocks = [dict(b) for b in BLOCKS]
    jump_at = {}
    if jumps is not None:                  # list of (tick, hold)
        for jt, jh in jumps:
            jump_at[jt] = jh
    elif jump_tick is not None:
        jump_at[jump_tick] = hold
    px, ry, vy, on_ground = start, 0.0, 0.0, True
    coyote, jbuf, rise_t, held, released = 0.0, 0.0, 0.0, False, False
    tick = 0
    stop = max([end] + [cn[0] for cn in coins]) + 1.5   # run past the piece AND its last coin
    while px < stop:
        # --- input (processed before physics, like step()) ---
        if tick in jump_at:
            jbuf = C["JUMP_BUFFER"]
            held = jump_at[tick]
        if tick == throw_tick:
            front = px + HB_W
            tgt = None
            for w in walls:
                if w["hole"] is None and w["x"] + w["w"] > px:
                    if w["x"] - front <= C["THROW_RANGE"]:
                        tgt = w
                    break
            if tgt is not None:
                ttc_ = max(tgt["x"] - front, 0.0) / v
                g_ = grade_of(ttc_, perfect, good)
                if info is not None:
                    info["grade"] = g_
                h = dict(ran=0.0, open_m=tgt["open_m"], shrink_m=C["SNAP_SHRINK_S"] * v,
                         ready_m=ready_m_for(ttc_, v), locked=False, air=False, floor=True,
                         core_b=0.0, core_t=C["HOLE_H"], margin=margin * AIR_GRADE_ROOM[g_],
                         floor_snap=floor_snap)
                tgt["hole"] = h
        # --- runner_physics ---
        if jbuf > 0:
            jbuf -= DT
        coyote = C["COYOTE"] if on_ground else coyote - DT
        if jbuf > 0 and coyote > 0:
            vy, on_ground, coyote, jbuf, rise_t, released = C["JUMP_V"], False, 0.0, 0.0, 0.0, False
        prev_ry = ry
        if not on_ground:
            gk = 1.0 - C["AIR_ASSIST"] if near_holed(walls, px) else 1.0
            if vy > 0:
                rise_t += DT
                if not held:
                    released = True
                vy -= (C["G_RELEASE"] if released else C["G_HOLD"]) * gk * DT
            else:
                vy -= C["G_FALL"] * gk * DT
            vy = max(vy, -C["MAX_FALL"])
            ry += vy * DT
        # blocks (one-way, also under the ground), gaps, cliff edges
        ry, vy, on_ground, landed, dead = ground_step(px, ry, vy, prev_ry, on_ground, blocks, pits)
        if landed:
            held = False
        if dead:
            return False, 0, len(coins)
        # --- move + holes age ---
        px += v * DT
        for w in walls:
            if w["hole"] is not None:
                w["hole"]["ran"] += v * DT
                if not w["hole"]["locked"] and w["hole"]["ran"] >= w["hole"]["ready_m"]:
                    lock_hole(w["hole"], ry, on_ground)
        # --- collide ---
        x0, x1, y0, y1 = px, px + HB_W, ry, ry + HB_H
        for w in walls:
            if x1 > w["x"] and x0 < w["x"] + w["w"]:
                h = w["hole"]
                if h is None or h["ran"] < h["ready_m"]:
                    return False, 0, len(coins)
                b = hole_band(h)
                if not (y0 >= b[0] - 0.001 and y1 <= b[1] + 0.001):
                    return False, 0, len(coins)
        for hd in hurdles:
            if x1 > hd["x"] and x0 < hd["x"] + hd["w"] and y0 < C["HURDLE_H"]:
                return False, 0, len(coins)
        for b in blocks:
            if b["solid"] and x1 > b["x"] and x0 < b["x"] + b["w"] and y0 < b["y1"] - 0.05 and y1 > b["y0"]:
                return False, 0, len(coins)
        r = C["COIN_R"]
        for cn in coins:
            if not cn[2] and x0 - r < cn[0] < x1 + r and y0 - r < cn[1] < y1 + r:
                cn[2] = True
        tick += 1
    return True, sum(1 for cn in coins if cn[2]), len(coins)


PIECE_X = 14.0


def tick_of_x(x, v):
    """tick at which the runner's left edge (starting at 0) is at x before moving."""
    return int(round(x / (v * DT)))


def analyse(kind, v, margin, open_m):
    walls, hurdles, pits, coins, take, end = build(kind, PIECE_X, v, open_m, margin)
    needs_jump = kind not in ("wall", "wide_wall", "big_wall", "wood_wall", "red_wall", "drop_wall")
    needs_throw = bool(walls)
    if not needs_jump:
        ok_t = [t for t in range(0, tick_of_x(end, v)) if play(kind, v, None, t, margin=margin, open_m=open_m)[0]]
        return f"throw window {len(ok_t) * DT * 1000:5.0f} ms", None
    t_ideal = tick_of_x(take, v)
    jump_ok, best = {}, (0, None, [])
    for j in range(max(t_ideal - 70, 0), t_ideal + 50):
        if not needs_throw:
            if play(kind, v, j, None, margin=margin, open_m=open_m)[0]:
                jump_ok[j] = []
            continue
        t0 = tick_of_x(walls[0]["x"] - HB_W - C["THROW_RANGE"], v)
        t1 = tick_of_x(walls[0]["x"], v)
        oks = [t for t in range(max(t0, 0), t1 + 1) if play(kind, v, j, t, margin=margin, open_m=open_m)[0]]
        if oks:
            jump_ok[j] = oks
            if len(oks) > best[0]:
                best = (len(oks), j, oks)
    if not jump_ok:
        return "IMPOSSIBLE", None
    jw = len(jump_ok) * DT * 1000
    coin_t = best[2][len(best[2]) // 2] if best[2] else None
    _, got, tot = play(kind, v, t_ideal, coin_t, margin=margin, open_m=open_m)
    msg = f"take-off window {jw:5.0f} ms"
    if needs_throw:
        bj = best[1]
        msg += f" | throw window {best[0] * DT * 1000:4.0f} ms (best take-off {(bj - t_ideal) * DT * 1000:+.0f} ms vs placed)"
        msg += f" | ideal take-off {'works' if t_ideal in jump_ok else 'FAILS'}"
    msg += f" | coins on ideal jump {got}/{tot}"
    return msg, None


def ideal_ticks(kind, v, aim):
    walls, hurdles, pits, coins, take, end = build(kind, PIECE_X, v)
    jt = tick_of_x(take, v) if take is not None else None
    tt = None
    if walls:
        tt = tick_of_x(walls[0]["x"] - HB_W - aim * v, v)   # throw `aim` seconds before contact
    return jt, tt


def human_pass_rate(kind, v, st, skill, n, rnd):
    if kind in BLOCK_KINDS:
        build(kind, PIECE_X, v)
        base = [(tick_of_x(t, v), tap) for t, tap in TAKES]
        ok = 0
        for _ in range(n):
            jl = [(t + int(round((skill["late"] + rnd.gauss(0, skill["sigma"])) / DT)), not tap) for t, tap in base]
            ok += play(kind, v, jumps=jl, floor_snap=st["floor_snap"])[0]
        return ok / n, None
    jt, tt = ideal_ticks(kind, v, skill["aim"])
    ok, perf, thrown = 0, 0, 0
    for _ in range(n):
        j = None if jt is None else jt + int(round((skill["late"] + rnd.gauss(0, skill["sigma"])) / DT))
        t = None if tt is None else tt + int(round((skill["late"] + rnd.gauss(0, skill["sigma"])) / DT))
        info = {}
        passed, _, _ = play(kind, v, j, t, margin=st["air_margin"], open_m=st["brick_open_m"],
                            perfect=st["perfect"], good=st["good"], info=info, floor_snap=st["floor_snap"])
        ok += passed
        if "grade" in info:
            thrown += 1
            perf += info["grade"] == "perfect"
    return ok / n, (perf / thrown if thrown else None)


PIECE_OF = {"wall": "wall", "glass": "wall", "wide_wall": "wide_wall", "big_wall": "big_wall",
            "wood_wall": "wood_wall", "red_wall": "red_wall", "drop_wall": "drop_wall", "spring_wall": None, "hurdle": "hurdle", "pit": "pit",
            "hurdle_wall": "hurdle_wall", "bridge": "bridge", "step": "step", "step_up": "step_up",
            "brick_row": None, "brick_stairs": None, "brick_gap": "brick_gap"}
BLOCK_KINDS = ("step", "step_up", "brick_gap", "brick_row", "brick_stairs")


def stage_mix(st):
    """expected pieces per metre of each kind in a stage (from pattern weights)"""
    v = speed_at(st["from"])
    tot_w = sum(st["p"].values())
    per_pattern, length = {}, 0.0
    for name, w in st["p"].items():
        f = w / tot_w
        L = (st["rest_s"][0] + st["rest_s"][1]) / 2 * v
        for kind, extra in PATTERNS[name]["pieces"]:
            k = PIECE_OF[kind]
            if k:
                per_pattern[k] = per_pattern.get(k, 0) + f
            jump = kind in ("hurdle", "pit", "hurdle_wall", "bridge")
            need = (C["LAND_FRAC"] * jump_len(v) if jump else C["RECHARGE_M"]) + C["REACTION_S"] * v
            L += 1.0 + need + extra * v + (0.7 * v if kind in ("hurdle_wall", "bridge") else 0)
        length += f * L
    return {k: c / length for k, c in per_pattern.items()}


def skills_report(n=300):
    import random
    rnd = random.Random(7)
    kinds = ["wall", "wide_wall", "big_wall", "wood_wall", "red_wall", "drop_wall", "hurdle", "pit", "hurdle_wall", "bridge", "step", "step_up", "brick_gap"]
    ends = [s["from"] for s in STAGES[1:]] + [STAGES[-1]["from"] + 2000.0]
    print("\n== Skill tiers: pass rate per piece (Perfect rate on throws) ==")
    reach = {}
    for skill in SKILLS:
        print(f"-- {skill['name']} (timing error {skill['sigma']*1000:.0f} ms, late {skill['late']*1000:.0f} ms)")
        alive, dist_m, done = 1.0, 0.0, False
        for si, st in enumerate(STAGES):
            v = speed_at((st["from"] + ends[si]) / 2)
            rates, row = {}, []
            for k in kinds:
                if k in ("hurdle_wall", "bridge", "step", "step_up", "brick_gap", "wide_wall", "big_wall",
                         "wood_wall", "red_wall", "drop_wall") and not any(
                        k in [pc[0] for pc in PATTERNS[n_]["pieces"]] for n_ in st["p"]):
                    continue
                r, pr = human_pass_rate(k, v, st, skill, n, rnd)
                rates[k] = r
                row.append(f"{k} {r*100:3.0f}%" + (f" (P {pr*100:2.0f}%)" if pr is not None else ""))
            print(f"   {st['name'][:22]:22} {v:4.1f} m/s  " + " | ".join(row))
            mix = stage_mix(st)
            span = ends[si] - st["from"]
            # survival through this stage: product over pieces met
            log_s = sum(mix.get(k, 0) * math.log(max(rates.get(k, 1.0), 1e-9)) for k in mix)
            if not done:
                # metres until survival halves inside this stage
                if alive * math.exp(log_s * span) <= 0.5:
                    need = math.log(0.5 / alive) / log_s if log_s < 0 else span
                    dist_m = st["from"] + need
                    done = True
                else:
                    alive *= math.exp(log_s * span)
        reach[skill["name"]] = dist_m if done else None
    print("\n== Typical run length (half of runs end before this) ==")
    for name, d in reach.items():
        print(f"   {name:9} " + (f"{d:6.0f} m" if d is not None else f"> {ends[-1]:.0f} m"))


def block_report():
    """New pieces: shift every take-off by the same offset; how wide is the window that passes?"""
    print("\n== block pieces (all take-offs shifted together; tap pieces tapped, others held) ==")
    for kind in ("brick_row", "brick_stairs", "step", "step_up", "brick_gap"):
        for v in (8.0, 10.0, 13.0):
            build(kind, PIECE_X, v)
            base = [(tick_of_x(t, v), tap) for t, tap in TAKES]
            ok = []
            for off in range(-40, 41):
                jl = [(t + off, not tap) for t, tap in base]
                if play(kind, v, jumps=jl)[0]:
                    ok.append(off)
            ideal = play(kind, v, jumps=[(t, not tap) for t, tap in base])
            w = f"{len(ok) * DT * 1000:4.0f} ms" if ok else "IMPOSSIBLE"
            print(f"  {kind:12} {v:4.1f} m/s  window {w}  | planned take-offs {'pass' if ideal[0] else 'FAIL'}, coins {ideal[1]}/{ideal[2]}")


def main():
    import sys
    if "--blocks" in sys.argv:
        block_report()
        return
    if "--skills" in sys.argv:
        skills_report()
        return
    print(f"held jump: peak {max(PATH):.2f} m at {(PEAK + 1) * DT * 1000:.0f} ms, air {AIR * 1000:.0f} ms")
    stages = [(7.5, 0.80, 11.0), (8.7, 0.80, 10.4), (9.2, 0.65, 9.6), (9.7, 0.55, 9.6), (10.5, 0.45, 9.6), (13.0, 0.45, 9.6)]
    for kind in ("wall", "hurdle", "pit", "hurdle_wall", "bridge"):
        print(f"\n== {kind} ==")
        for v, margin, open_m in stages:
            msg, _ = analyse(kind, v, margin, open_m)
            print(f"  {v:4.1f} m/s  room {margin:.2f}  {msg}")


if __name__ == "__main__":
    main()
