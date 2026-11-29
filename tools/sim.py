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


C = load_consts(TUNING)
DT = C["DT"]
HB_W, HB_H = C["HITBOX_W"], C["HITBOX_H"]
BRICK_T = 0.5  # WALLS["brick"]["thick"]


# ---------------- the shared held-jump path (Tuning.held_path) ----------------
def held_path():
    y, vy, arr = 0.0, C["JUMP_V"], []
    for _ in range(2000):
        g = C["G_HOLD"] if vy > 0 else C["G_FALL"]
        if 0 < vy < C["APEX_VY"] or (vy <= 0 and vy > -C["APEX_VY"]):
            g *= C["APEX_GRAV_MUL"]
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
def coin_path(take, v):
    coins, last = [], -1e9
    for k, y in enumerate(PATH):
        cx = take + v * DT * (k + 1) + HB_W * 0.5
        if cx - last >= 0.8:
            coins.append([cx, y + HB_H * 0.5, False])
            last = cx
    return coins


def build(kind, x, v, open_m=9.6, margin=0.8):
    """Returns (objects, coins, takeoff_x_hint, end_x)."""
    walls, hurdles, pits, coins = [], [], [], []
    take = None
    if kind == "wall":
        walls.append(dict(x=x, w=BRICK_T, open_m=open_m, hole=None, air=False))
        end = x + BRICK_T
        coins = [[end + 0.8 + i * 0.7, 0.45, False] for i in range(3)]
    elif kind == "hurdle":
        hc = x + C["HURDLE_W"] * 0.5 - HB_W * 0.5
        take = hc - v * DT * (PEAK + 1)
        hurdles.append(dict(x=x, w=C["HURDLE_W"]))
        coins = coin_path(take, v)
        end = x + C["HURDLE_W"]
    elif kind == "pit":
        pw = min(2.0, C["LAND_FRAC"] * jump_len(v))
        pits.append(dict(x=x, w=pw))
        take = x - HB_W
        coins = coin_path(take, v)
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
        coins = coin_path(take, v)
        end = wx + BRICK_T
    return walls, hurdles, pits, coins, take, end


# ---------------- one run of the game's rules ----------------
def hole_band(h):
    left = h["open_m"] - h["ran"]
    if left <= 0:
        return (0.0, 0.0)
    k = min(max(left / h["shrink_m"], 0.0), 1.0)
    if not h["air"]:
        return (0.0, C["HOLE_H"] * k)
    b = max(h["core_b"] - h["margin"], 0.0)
    t = h["core_t"] + h["margin"]
    c, half = (b + t) / 2, (t - b) / 2 * k
    return (c - half, c + half)


def play(kind, v, jump_tick=None, throw_tick=None, hold=True, margin=0.8, open_m=9.6):
    """Bot presses jump at jump_tick (held until landing if hold) and throw at throw_tick.
    Returns (passed, coins_taken, coins_total)."""
    start = 0.0
    piece_x = PIECE_X
    walls, hurdles, pits, coins, take, end = build(kind, piece_x, v, open_m, margin)
    px, ry, vy, on_ground = start, 0.0, 0.0, True
    coyote, jbuf, rise_t, held = 0.0, 0.0, 0.0, False
    tick = 0
    stop = max([end] + [cn[0] for cn in coins]) + 1.5   # run past the piece AND its last coin
    while px < stop:
        # --- input (processed before physics, like step()) ---
        if tick == jump_tick:
            jbuf = C["JUMP_BUFFER"]
            held = hold
        if tick == throw_tick:
            front = px + HB_W
            tgt = None
            for w in walls:
                if w["hole"] is None and w["x"] + w["w"] > px:
                    if w["x"] - front <= C["THROW_RANGE"]:
                        tgt = w
                    break
            if tgt is not None:
                h = dict(ran=0.0, open_m=tgt["open_m"], shrink_m=C["SNAP_SHRINK_S"] * v,
                         ready_m=C["HOLE_OPEN_S"] * v, air=False, core_b=0.0, core_t=C["HOLE_H"], margin=0.0)
                if not on_ground and ry > C["AIR_HOLE_MIN_Y"]:
                    h.update(air=True, core_b=ry, core_t=ry + HB_H, margin=margin)
                tgt["hole"] = h
        # --- runner_physics ---
        if jbuf > 0:
            jbuf -= DT
        coyote = C["COYOTE"] if on_ground else coyote - DT
        if jbuf > 0 and coyote > 0:
            vy, on_ground, coyote, jbuf, rise_t = C["JUMP_V"], False, 0.0, 0.0, 0.0
        if not on_ground:
            if vy > 0:
                rise_t += DT
                if not held and rise_t >= C["MIN_RISE"] and vy > C["JUMP_CUT_V"]:
                    vy = C["JUMP_CUT_V"]
                g = C["G_HOLD"] if held else C["G_RELEASE"]
                if held and vy < C["APEX_VY"]:
                    g *= C["APEX_GRAV_MUL"]
                vy -= g * DT
            else:
                g = C["G_FALL"]
                if held and vy > -C["APEX_VY"]:
                    g *= C["APEX_GRAV_MUL"]
                vy -= g * DT
            vy = max(vy, -C["MAX_FALL"])
            ry += vy * DT
        supported = not any(px >= p["x"] and px + HB_W <= p["x"] + p["w"] for p in pits)
        if on_ground and not supported:
            on_ground = False
        if not on_ground and vy <= 0 and -0.3 < ry <= 0 and supported:
            ry, vy, on_ground, held = 0.0, 0.0, True, False
        if ry < C["FALL_DEATH_Y"]:
            return False, 0, len(coins)
        # --- move + holes age ---
        px += v * DT
        for w in walls:
            if w["hole"] is not None:
                w["hole"]["ran"] += v * DT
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
    needs_jump = kind != "wall"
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


def main():
    print(f"held jump: peak {max(PATH):.2f} m at {(PEAK + 1) * DT * 1000:.0f} ms, air {AIR * 1000:.0f} ms")
    stages = [(7.5, 0.80, 11.0), (8.7, 0.80, 10.4), (9.2, 0.65, 9.6), (9.7, 0.55, 9.6), (10.5, 0.45, 9.6), (13.0, 0.45, 9.6)]
    for kind in ("wall", "hurdle", "pit", "hurdle_wall", "bridge"):
        print(f"\n== {kind} ==")
        for v, margin, open_m in stages:
            msg, _ = analyse(kind, v, margin, open_m)
            print(f"  {v:4.1f} m/s  room {margin:.2f}  {msg}")


if __name__ == "__main__":
    main()
