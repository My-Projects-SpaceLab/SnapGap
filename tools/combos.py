"""Combo sections: many different chunks built by chaining small hand-made moves ("motifs").

Each motif is a short phrase designed from the real physics (a hop, a leap, a spring shot, a crumble
chain, a wall on a platform...). A combo chains 2-5 of them with a rest that depends on the tier
(easy / medium / hard). Every take-off is placed by make_sections.fit() and every combo must pass
the bot at 8, 10 and 13 m/s with all its coins, or it is thrown away and tried again.

Land combos use only the pieces unlocked at their stage. Water combos (the sea, 5,000-7,000 m)
start and end on a sea-level platform so they join end to end; one water_exit climbs back to land.

Run through make_sections.py (it writes the files). Same seed = same sections.
"""
import random

import make_sections as M
import sim

C, V, DT, HB_W, HB_H = M.C, M.V, M.DT, M.HB_W, M.HB_H
S_TOP = -1.0          # tuning.gd SEA_TOP: platforms at sea level
HURDLE_W = C["HURDLE_W"]


def land_after(path_len):
    return path_len * V * DT


# ---------------- land motifs: f(s, x) -> x where the runner is free again ----------------
def m_wall(s, x, r):
    s.add("wall", x); s.coins_line(x + 1.2, 3, 0.0)
    return x + 3.4


def m_wide(s, x, r):
    w = r.choice([3.0, 4.5])
    s.add("wall", x, width_m=w); s.coins_line(x + 0.6, int(w / C["COIN_LINE_GAP"]), 0.0)
    return x + w + 2.6


def m_glass(s, x, r):
    s.add("glass", x)
    return x + 2.4


def m_wood(s, x, r):
    s.add("wood", x); s.coins_line(x + 0.3, 2, 0.0)
    return x + 4.0


def m_red(s, x, r):
    s.add("red", x); s.coins_line(x + 1.2, 3, 0.0)
    return x + 3.4


def m_drop(s, x, r):
    s.add("dropwall", x); s.coins_line(x + 1.2, 2, 0.0)
    return x + 3.4


def m_hop(s, x, r):
    s.take(x, hold=False, coins=3); s.add("hurdle", x + 1.6)
    return x + 4.2


def m_leap(s, x, r):
    g = r.choice([2.0, 2.5, 3.0])
    s.take(x, coins=3); s.add("gap", x + 0.8, width_m=g)
    return x + 0.8 + g + 2.4


def m_triple(s, x, r):
    s.take(x, coins=5)
    for i in range(3):
        s.add("hurdle", x + 2.3 + i * 0.35)
    return x + 6.6


def m_spring_air(s, x, r):
    s.add("spring", x); M.spring_coins(s, x, 3)
    s.add("wall", M.spring_wall_x(x), air=True)
    return x + land_after(len(M.spring_path())) + 2.0


def m_spring_roof(s, x, r):
    s.add("spring", x); M.spring_coins(s, x, 3)
    s.add("brick", x + 4.5, 2.5, width_m=6.0)
    if r.random() < 0.6:
        s.add("wall", x + 7.6, 2.5); s.coins_line(x + 8.6, 2, 2.5)
    return x + 13.0


def m_under(s, x, r):
    # three different ways down there: a hurdle, crumbling floor, or a spring out
    u = sim.BRICK_UNDER[1]
    kind = r.choice(["hurdle", "crumble", "spring"])
    if kind == "hurdle":
        s.add("gap", x, width_m=10.0)
        s.add("brick", x + 0.3, u, width_m=9.5)
        s.coins_line(x + 2.4, 3, u)
        s.take(x + 4.0, hold=False, y0=u, coins=3); s.add("hurdle", x + 5.5, u)
        s.take(x + 7.5, y0=u, coins=3)
        return x + 12.4
    if kind == "crumble":
        # the floor down there falls away: keep moving, climb out
        s.add("gap", x, width_m=9.0)
        s.add("brick", x + 0.3, u, width_m=3.4); s.coins_line(x + 1.6, 2, u)
        s.take(x + 2.6, hold=False, y0=u)
        s.add("crumble", x + 4.6, u, width_m=4.2)
        s.take(x + 6.2, y0=u, coins=3)
        return x + 11.4
    s.add("gap", x, width_m=8.0)
    s.add("brick", x + 0.3, u, width_m=5.6); s.coins_line(x + 1.6, 3, u)
    s.add("spring", x + 4.2, u)
    return x + 12.0


def m_crumble(s, x, r):
    n = r.choice([2, 3])
    s.take(x - 0.6, hold=False)
    s.add("gap", x, width_m=4.6 * n + 0.6)
    for i in range(n):
        bx = x + 0.6 + 4.6 * i
        s.add("crumble", bx, 1.0, width_m=2.2); s.coins_line(bx + 0.5, 2, 1.0)
        s.take(bx + 1.6, y0=1.0, hold=(i == n - 1))
    return x + 4.6 * n + 0.6 + 2.6


def m_high_road(s, x, r):
    top = sim.BRICK_LOW[1]
    s.take(x, hold=True)
    s.add("brick", x + 1.6, top, width_m=9.0)
    s.add("wall", x + 5.5, top); s.coins_line(x + 6.7, 3, top)
    return x + 12.8


def m_drop_hop(s, x, r):
    s.add("dropwall", x); s.coins_line(x + 1.2, 2, 0.0)
    s.take(x + 4.6, hold=False, coins=3); s.add("hurdle", x + 6.2)
    return x + 8.8


def m_air(s, x, r):
    # jump a hurdle and hole the wall right after the top of the jump, in the air
    # D77: touch the wall just before the top, so you pass it while the jump is flattest
    p = M.path(True); k = M.peak(p) - int(round(0.06 / DT))
    s.take(x, coins=3)
    s.add("hurdle", x + HB_W + V * C["AIR_HURDLE_AT_S"])
    s.add("wall", x + HB_W + V * DT * (k + 1), air=True)
    return x + 7.6


def m_glass2(s, x, r):
    s.add("glass", x); s.add("glass", x + 2.6); s.coins_line(x + 3.4, 2, 0.0)
    return x + 5.4


# name: (function, first stage, "long" piece?)
LAND = {
    "wall": (m_wall, 0, False), "hop": (m_hop, 0, False), "glass": (m_glass, 0, False),
    "leap": (m_leap, 1, False), "triple": (m_triple, 2, False), "wide": (m_wide, 2, False),
    "under": (m_under, 2, True), "highroad": (m_high_road, 2, True),
    "air": (m_air, 3, False), "glass2": (m_glass2, 1, False),
    "spring": (m_spring_air, 3, True), "roof": (m_spring_roof, 3, True),
    "wood": (m_wood, 4, False), "crumble": (m_crumble, 4, True),
    "drop": (m_drop, 5, False), "drophop": (m_drop_hop, 5, False), "red": (m_red, 6, False),
}
REST = {"easy": 5.0, "medium": 2.6, "hard": 1.2}       # extra metres between motifs at 8 m/s
COUNT = {"easy": (2, 3), "medium": (3, 4), "hard": (4, 5)}


USED = {}          # how often each move was used so far: rarely used moves are picked first


def pick_move(names, r):
    w = [1.0 / (1.0 + USED.get(k, 0)) ** 2 for k in names]
    return r.choices(names, weights=w)[0]


def land_combo(name, stage, tier, r):
    names = [k for k, (f, st, lng) in LAND.items() if st <= stage]
    newest = [k for k in names if LAND[k][1] >= max(stage - 1, 0)]
    for _ in range(12):
        n = r.randint(*COUNT[tier])
        seq = [pick_move(newest, r)] if newest else []
        while len(seq) < n:
            k = pick_move(names, r)
            if k in seq and LAND[k][2]:
                continue                     # a long move at most once per combo
            if seq and k == seq[-1]:
                continue
            if sum(LAND[q][2] for q in seq + [k]) > 2:
                continue
            seq.append(k)
        r.shuffle(seq)
        if len(set(seq)) < min(3, n):
            continue
        for extra in (0.0, 1.0, 2.5):
            s = M.Section(name + "_" + "_".join(seq[:3]), stage, 1.0,
                          f"Combo ({tier}): " + ", ".join(seq) + ".", tier, False, "land")
            x = 2.0
            rr = random.Random(r.random())
            for k in seq:
                x = LAND[k][0](s, x, rr) + REST[tier] + extra
            if ok(s):
                for k in seq:
                    USED[k] = USED.get(k, 0) + 1
                return s
    return None


# ---------------- water motifs: the runner is on a sea-level platform that ends at x ----------------
def plat(s, x, L, coins=0):
    s.add("brick", x, S_TOP, width_m=L)
    if coins:
        s.coins_line(x + (L - (coins - 1) * C["COIN_LINE_GAP"]) / 2, coins, S_TOP)
    return x + L


TIER = {"t": "medium"}     # the water combo being built (wider gaps when hard)


def w_hop(s, x, r):
    # a tap across a wide gap (near the longest a tap can reach)
    g = r.choice([2.6, 2.8, 3.0] if TIER["t"] == "medium" else [3.0, 3.2, 3.4])
    s.take(x - 0.6, hold=False, y0=S_TOP, coins=3)
    return plat(s, x + g, r.choice([3.0, 4.0]))


def w_leap(s, x, r):
    # a full hold across a really wide gap: the edge of what a jump can do
    g = r.choice([4.2, 4.5, 4.7] if TIER["t"] == "medium" else [4.7, 5.0, 5.3])
    s.take(x - 0.6, y0=S_TOP, coins=3)
    return plat(s, x + g, 4.0, 2)


def w_float(s, x, r):
    # up onto a floating brick (maybe a wall on it), run, drop back down to sea level far away
    s.take(x - 0.8, y0=S_TOP)
    f = x + 1.0
    s.add("brick", f, S_TOP + 1.25, width_m=6.0)
    if r.random() < 0.5:
        s.add("wall", f + 2.6, S_TOP + 1.25); s.coins_line(f + 3.8, 2, S_TOP + 1.25)
    else:
        s.coins_line(f + 1.0, 3, S_TOP + 1.25)
    return plat(s, f + 8.4, 4.0)


def w_stairs(s, x, r):
    s.take(x - 0.8, y0=S_TOP)
    a = x + 1.2
    s.add("brick", a, S_TOP + 1.25, width_m=3.6)
    s.take(a + 2.2, y0=S_TOP + 1.25)
    b = a + 5.0
    s.add("brick", b, S_TOP + 2.5, width_m=4.5); s.coins_line(b + 1.0, 3, S_TOP + 2.5)
    return plat(s, b + 7.4, 4.0)


def w_crumble(s, x, r):
    n = r.choice([2, 3])
    s.take(x - 0.6, hold=False, y0=S_TOP)
    bx = x + 1.8
    for i in range(n):
        s.add("crumble", bx, S_TOP, width_m=2.0); s.coins_line(bx + 0.6, 2, S_TOP)
        s.take(bx + 1.2, y0=S_TOP, hold=False)
        bx += 4.2
    return plat(s, bx + 0.4, 4.0)


def w_wall(s, x, r):
    # a wall of any kind standing on a platform
    kind, w = r.choice([("wall", 0.5), ("wall", 3.0), ("wall", 4.5), ("wood", 1.5), ("red", 0.5), ("dropwall", 0.5)])
    e = plat(s, x, 4.0 + w + 2.0)
    s.add(kind, x + 2.5, S_TOP, width_m=w)
    if w > 1.0:
        s.coins_line(x + 2.8, max(int(w / C["COIN_LINE_GAP"]) - 1, 2), S_TOP)
    else:
        s.coins_line(x + 3.8, 2, S_TOP)
    return e


def w_hurdle(s, x, r):
    e = plat(s, x, 6.0)
    s.take(x + 1.4, hold=False, y0=S_TOP, coins=3); s.add("hurdle", x + 3.0, S_TOP)
    return e


def w_wall_hop(s, x, r):
    # throw, then jump right away: two thumbs, one after the other
    e = plat(s, x, 9.0)
    s.add(r.choice(["wall", "red", "dropwall"]), x + 2.0, S_TOP); s.coins_line(x + 3.0, 1, S_TOP)
    s.take(x + 3.8, hold=False, y0=S_TOP, coins=3); s.add("hurdle", x + 5.4, S_TOP)
    return e


def w_hop_wall(s, x, r):
    # jump, and throw the moment you land
    e = plat(s, x, 9.0)
    s.take(x + 1.0, hold=False, y0=S_TOP, coins=3); s.add("hurdle", x + 2.6, S_TOP)
    s.add(r.choice(["wall", "wood", "red"]), x + 6.0, S_TOP)
    return e + 1.0


def w_triple(s, x, r):
    # wall, hurdle, wall on one long platform: what do I press?
    e = plat(s, x, 13.0)
    s.add("wall", x + 2.0, S_TOP); s.coins_line(x + 3.0, 1, S_TOP)
    s.take(x + 4.2, hold=False, y0=S_TOP, coins=3); s.add("hurdle", x + 5.8, S_TOP)
    s.add(r.choice(["wall", "red", "glass"]), x + 9.6, S_TOP); s.coins_line(x + 10.6, 2, S_TOP)
    return e


def w_spring(s, x, r):
    # a spring pad on a platform throws you high; a wall waits at the top of the arc
    sx = x + 0.8
    s.add("spring", sx, S_TOP)
    M.spring_coins(s, sx, 3, S_TOP)
    p = M.spring_path(S_TOP)
    k = max(range(len(p)), key=lambda i: p[i]) + int(round(C["AIR_CONTACT_AFTER_PEAK"] / DT))
    wx = sx + 0.1 - HB_W + HB_W + V * DT * (k + 1)
    land = sx + land_after(len(p))
    plat(s, x, 2.6)
    s.add("brick", wx - 0.6, S_TOP, width_m=land - wx + 4.6)     # the wall stands on the far platform
    s.add("wall", wx, S_TOP, air=True)
    return land + 4.0


def w_short(s, x, r):
    for i in range(3):
        s.take(x - 0.5, hold=False, y0=S_TOP, coins=1 if i == 1 else 0)
        x = plat(s, x + 2.2, 1.6)
    return x


WATER = {"hop": w_hop, "leap": w_leap, "float": w_float, "stairs": w_stairs, "crumble": w_crumble,
         "wall": w_wall, "hurdle": w_hurdle, "spring": w_spring, "short": w_short,
         "wallhop": w_wall_hop, "hopwall": w_hop_wall, "triple": w_triple}
W_REST = {"medium": 0.9, "hard": 0.3}


def water_combo(name, tier, r, exit_=False):
    TIER["t"] = tier
    for _ in range(12):
        n = r.randint(3, 4) if tier == "medium" else r.randint(4, 6)
        seq = []
        while len(seq) < n:
            k = r.choice(list(WATER))
            if not seq or k != seq[-1]:
                seq.append(k)
        zone = "water_exit" if exit_ else "water"
        s = M.Section(name + ("_" + "_".join(seq[:3]) if not exit_ else ""), 9, 1.0,
                      ("Back to land: " if exit_ else f"Sea ({tier}): ") + ", ".join(seq) + ".", tier, False, zone)
        x = plat(s, 0.0, 3.0)
        rr = random.Random(r.random())
        for k in seq:
            x = plat(s, x, W_REST[tier] * 2.0 + 1.0) if W_REST[tier] > 0.5 else x
            x = WATER[k](s, x, rr)
        if exit_:
            # last platform, then a full hold back up onto the land
            x = plat(s, x, 5.0) - 0.2
            s.take(x - 2.6, y0=S_TOP)
            L = x + 0.2
        else:
            x = plat(s, x, 3.0)
            L = x
        s.add("gap", 0.0, width_m=L)
        if ok(s):
            return s
    return None


def ok(s):
    M.fit(s)
    for v in (8.0, 11.0, 14.0):
        passed, got, tot = M.check(s, v)
        if not passed or got < tot:
            return False
    return True


# stage: (medium, hard) land combos
PLAN = {2: (2, 0), 3: (2, 1), 4: (2, 2), 5: (2, 2), 6: (2, 2), 7: (3, 3), 8: (2, 4)}


def build_all(seed=2026, land=True, sea=True):
    r = random.Random(seed)
    out, i = [], 100          # s50-s96 are an earlier build kept as files (owner): never overwrite them
    for stage, (nm, nh) in (PLAN.items() if land else []):
        for tier, n in (("medium", nm), ("hard", nh)):
            for _ in range(n):
                s = land_combo(f"s{i}", stage, tier, r)
                if s is not None:
                    out.append(s)
                    i += 1
    if not sea:
        return out
    i = 130
    for tier, n in (("medium", 8), ("hard", 10)):
        for _ in range(n):
            s = water_combo(f"s{i}_sea", tier, r)
            if s is not None:
                out.append(s)
                i += 1
    for j in range(2):
        s = water_combo(f"s{150 + j}_sea_exit", "medium", r, exit_=True)
        if s is not None:
            out.append(s)
    return out


# ---------------- D85: edge sections for the late game ----------------
# Jumps at the edge of what a jump can do: every take-off window is tightened (gaps widened step by step)
# until it is about EDGE_WIN metres at 8 m/s (~70 ms): that is what separates good / pro / ace players.
EDGE_WIN = 0.36   # ~45 ms at 8 m/s (hold: window ~ 5.9 m - gap; tap: ~ 4.2 m - gap)


def e_leap(s, x, r):
    g = r.choice([5.5, 5.55])
    s.take(x, coins=3)
    s.add("gap", x + 0.8, width_m=g, edge=True)
    return x + 0.8 + g + 2.2


def e_hop(s, x, r):
    g = r.choice([3.8, 3.85])
    s.take(x, hold=False, coins=2)
    s.add("gap", x + 0.6, width_m=g, edge=True)
    return x + 0.6 + g + 1.8


def e_land_wall(s, x, r):
    # leap, and the wall is right where you land: jump AND throw in one breath
    g = r.choice([5.45, 5.5])
    s.take(x, coins=3)
    s.add("gap", x + 0.8, width_m=g, edge=True)
    s.add(r.choice(["wall", "red", "wall"]), x + 0.8 + g + 2.6)
    return x + 0.8 + g + 5.6


def e_double_hop(s, x, r):
    s.take(x, hold=False, coins=2); s.add("gap", x + 0.6, width_m=3.8, edge=True)
    s.take(x + 6.7, hold=False, coins=2); s.add("gap", x + 7.3, width_m=3.8, edge=True)
    return x + 12.6


EDGE = {"leap": e_leap, "hop": e_hop, "landwall": e_land_wall, "doublehop": e_double_hop,
        "crumble": m_crumble, "drophop": m_drop_hop, "air": m_air, "red": m_red}


def windows(s):
    return [(i, i["window"][1] - i["window"][0]) for i in s.items if "window" in i]


def tighten(s, tries=6):
    """widen the edge gaps until every take-off window is about EDGE_WIN (keep it passable)"""
    pre = set(id(i) for i in s.items)                    # everything but the coins fit() will add
    for it in s.items:
        if it["kind"] == "takeoff":
            it["coins0"] = it.get("coins", 0)
    for _ in range(tries):
        s.items = [i for i in s.items if id(i) in pre]   # drop the coins of the last fit
        for it in s.items:
            if it["kind"] == "takeoff":
                it["fit"] = True
                it["coins"] = it["coins0"]
                it.pop("window", None)
        M.fit(s)
        if not ok_quiet(s):
            return False
        wide = [i for i, w in windows(s) if w > EDGE_WIN + 0.05 and
                any(g["kind"] == "gap" and g.get("edge") and 0.0 < g["x"] - i["x"] < 2.0 for g in s.items)]
        if not wide:
            return True
        for i in wide:                                    # widen the first edge gap after this take-off
            gaps = [g for g in s.items if g["kind"] == "gap" and g.get("edge") and g["x"] > i["x"]]
            if gaps:
                g = min(gaps, key=lambda g: g["x"])
                g["width_m"] = round(g["width_m"] + 0.06, 3)
                for o in s.items:                         # push everything after the gap
                    if o["x"] > g["x"] + 0.01 and o is not g:
                        o["x"] = round(o["x"] + 0.06, 3)
    return True


def ok_quiet(s):
    for v in (8.0, 11.0, 14.0):
        if not M.check(s, v)[0]:
            return False
    return True


def edge_section(name, stage, r):
    for _ in range(14):
        n = r.randint(2, 3)
        seq = []
        while len(seq) < n:
            k = r.choice(list(EDGE))
            if not seq or k != seq[-1]:
                seq.append(k)
        if sum(1 for k in seq if k in ("leap", "hop", "landwall", "doublehop")) != 1:
            continue                              # exactly one razor jump per section
        s = M.Section(name + "_" + "_".join(seq[:3]), stage, 4.0, "Edge (hard): " + ", ".join(seq) + ".", "hard", False, "land")
        x = 2.0
        rr = random.Random(r.random())
        for k in seq:
            x = EDGE[k](s, x, rr) + REST["hard"]
        if tighten(s) and ok(s):
            return s
    return None


def build_edge(count=20, seed=85):
    r = random.Random(seed)
    out, i = [], 200
    stages = [5, 6, 6, 7, 7, 7, 8, 8, 8, 10]
    while len(out) < count:
        s = edge_section(f"s{i}_edge", stages[len(out) % len(stages)], r)
        if s is not None:
            out.append(s)
            i += 1
    return out
