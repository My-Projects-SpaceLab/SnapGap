#!/usr/bin/env python3
"""Jump design by RESULT (owner, session 11): say how long and how high each jump is,
the curve follows. No gravity numbers to think about.

Each jump is an "n" shape: up in `rise` share of the time, down in the rest (down a bit faster,
like Mario). Shape per phase: y = H * (1 - (1 - t/t_rise)^2) going up, y = H * (1 - (t'/t_fall)^2) going down.

Tables printed (markdown):
  1. the jumps: air time, height, up / down time, distance covered at each speed
  2. Mario (NES, measured by tools/mario_jump.py, 16 px = 1 m) for comparison
  3. piece spacing 20 / 22 / 25 m: seconds between pieces, seconds left after the jump lands
  4. what each jump can do: hurdle clearance, widest gap, air-hole take-off spots (rule B, Perfect)

Edit JUMPS below and run:  python3 tools/jump_design.py
"""
import math

import sim

C, DT = sim.C, sim.DT
HB_W, HB_H = sim.HB_W, sim.HB_H
SPEEDS = (7.5, 9.0, 11.0, 13.0)
SPACINGS = (20.0, 22.0, 25.0)

# name: air time (s), height (m), share of time going up
JUMPS = {
    "TAP (quick n)": dict(T=0.40, H=0.90, rise=0.55),
    "HOLD (same n, +0.2 s)": dict(T=0.60, H=1.60, rise=0.55),
    "DOUBLE (tap again at the top)": dict(T=0.40 + 0.38, H=0.90 + 0.75, rise=None),
}
MARIO = [  # measured by tools/mario_jump.py (walk / full run tiers), 16 px = 1 m
    ("Mario tap (walk)", 0.350, 1.45, 0.167),
    ("Mario hold (walk)", 0.900, 4.12, 0.533),
    ("Mario tap (run)", 0.350, 1.77, 0.167),
    ("Mario hold (run)", 0.950, 5.16, 0.533),
]


def n_path(T, H, rise):
    """feet height per 120 Hz tick for one n-shaped jump"""
    tr, tf = T * rise, T * (1 - rise)
    out, t = [], DT
    while t < T:
        y = H * (1 - (1 - t / tr) ** 2) if t < tr else H * (1 - ((t - tr) / tf) ** 2)
        out.append(max(y, 0.001))
        t += DT
    return out


def double_path():
    """tap, then a second tap right at the top: a second, smaller n starting from the tap's top"""
    a = JUMPS["TAP (quick n)"]
    tr = a["T"] * a["rise"]
    first = [y for y in n_path(a["T"], a["H"], a["rise"])][: int(tr / DT)]
    top = first[-1]
    # second n: up 0.75 m more, then all the way down to the floor
    h2, t_up2 = 0.75, 0.18
    t_dn2 = math.sqrt((top + h2) / (a["H"] / (a["T"] * (1 - a["rise"])) ** 2))  # same fall curve as the tap
    second, t = [], DT
    while t < t_up2 + t_dn2:
        y = top + h2 * (1 - (1 - t / t_up2) ** 2) if t < t_up2 else (top + h2) * (1 - ((t - t_up2) / t_dn2) ** 2)
        second.append(max(y, 0.001))
        t += DT
    return first + second


def paths():
    p = {}
    for name, j in JUMPS.items():
        p[name] = double_path() if j["rise"] is None else n_path(j["T"], j["H"], j["rise"])
    return p


def air_rule_b(path, v, room=0.8):
    """take-off distances (front edge -> wall) that pass an air hole with a Perfect throw, rule B"""
    ok = []
    for i in range(1, 60):
        d = 0.25 * i
        kc = int(round(d / v / DT))
        if kc >= len(path):
            break
        for ttc in (0.12, 0.16, 0.20, 0.24, 0.28):
            kt = kc - int(round(ttc / DT))
            if kt < 0:
                continue
            kh = kt + int(round(C["HOLE_OPEN_S"] / DT))
            yh = path[kh] if kh < len(path) else 0.0
            if yh <= C["AIR_HOLE_MIN_Y"]:
                continue
            lo, hi = max(yh - room, 0.0), yh + HB_H + room
            n = int(math.ceil((0.5 + HB_W) / v / DT))
            ys = [path[k] if k < len(path) else 0.0 for k in range(kc, kc + n + 1)]
            if all(y >= lo - 0.001 and y + HB_H <= hi + 0.001 for y in ys):
                ok.append(d)
                break
    return ok


def main():
    P = paths()
    print("# Jump design by result (`python3 tools/jump_design.py`)\n")
    print("## 1. The jumps\n")
    print("| Jump | Air time | Height | Up / down | Distance at 7.5 / 9 / 11 / 13 m/s |")
    print("|---|---|---|---|---|")
    for name, path in P.items():
        T = (len(path) + 1) * DT
        top = max(path)
        k = path.index(top)
        dist = " / ".join(f"{T * v:.1f} m" for v in SPEEDS)
        print(f"| {name} | {T*1000:.0f} ms | {top:.2f} m | {(k+1)*DT*1000:.0f} / {(len(path)-k)*DT*1000:.0f} ms | {dist} |")
    print("\n## 2. Mario for comparison (NES data, 16 px = 1 m)\n")
    print("| Jump | Air time | Height | Up | Distance at 7.5 / 9 / 11 / 13 m/s |")
    print("|---|---|---|---|---|")
    for name, T, H, up in MARIO:
        print(f"| {name} | {T*1000:.0f} ms | {H:.2f} m | {up*1000:.0f} ms | " + " / ".join(f"{T*v:.1f} m" for v in SPEEDS) + " |")
    print("\n## 3. Pieces 20 / 22 / 25 m apart: time between pieces, and time left after landing\n")
    T_tap = (len(P["TAP (quick n)"]) + 1) * DT
    T_hold = (len(P["HOLD (same n, +0.2 s)"]) + 1) * DT
    print("| Speed | Spacing | Time between pieces | Left after a TAP | Left after a HOLD |")
    print("|---|---|---|---|---|")
    for v in SPEEDS:
        for s in SPACINGS:
            t = s / v
            print(f"| {v} m/s | {s:.0f} m | {t:.2f} s | {t - T_tap:.2f} s | {t - T_hold:.2f} s |")
    print("\n## 4. What each jump can do\n")
    print("| Jump | Hurdle 0.5 m: time above it | Widest gap (whole jump minus 1 m) at 7.5 / 13 m/s | Air hole (rule B, Perfect): take-off spots at 7.5 / 13 m/s |")
    print("|---|---|---|---|")
    for name, path in P.items():
        above = sum(1 for y in path if y >= C["HURDLE_H"]) * DT
        T = (len(path) + 1) * DT
        gaps = f"{T*7.5-1:.1f} m / {T*13-1:.1f} m"
        a1, a2 = air_rule_b(path, 7.5), air_rule_b(path, 13.0)
        fmt = lambda a: (f"{a[0]:.1f}–{a[-1]:.1f} m ({len(a)*0.25:.1f} m)" if a else "none")
        print(f"| {name} | {above*1000:.0f} ms | {gaps} | {fmt(a1)} / {fmt(a2)} |")


if __name__ == "__main__":
    main()
