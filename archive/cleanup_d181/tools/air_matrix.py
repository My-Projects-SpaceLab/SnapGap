#!/usr/bin/env python3
"""Air-hole physics matrix: which (flight phase x throw timing x hole rule) combinations pass?

Uses the exact held-jump path from tools/sim.py (same 120 Hz integration as the game).
One brick wall, nothing else. The runner holds jump the whole time.

Rows    = contact time: how long after take-off the runner's front touches the wall
          (this decides the flight phase at the wall: rising / top / falling).
Columns = throw timing: seconds before contact (grade: P = Perfect, G = Good, E = Early).
Cell    = '#' pass, '.' fail, ' ' (blank) = throw would be before take-off (ground hole).

Hole rules compared ("when does the black open and take its height?"):
  A  at the click (current game)
  B  after the opening ripple (click + 0.12 s)
  C  at a fixed moment: 0.12 s before contact, whenever you clicked
Extra room = stage room x grade factor (Perfect 1.0, Good 0.7, Early 0.45).

Run: python3 tools/air_matrix.py [speed] [room]      e.g. python3 tools/air_matrix.py 9 0.8
"""
import math
import sys

import sim

C, DT, PATH = sim.C, sim.DT, sim.PATH
HB_W, HB_H = sim.HB_W, sim.HB_H
ROOM = sim.AIR_GRADE_ROOM
PERFECT, GOOD = 0.30, 0.55


def y_at(k):
    """feet height k ticks after take-off (0 before take-off and after landing)"""
    if k < 0 or k >= len(PATH):
        return 0.0
    return PATH[k]


def phase(k):
    if k < 0 or k >= len(PATH):
        return "ground"
    dy = y_at(k + 1) - y_at(k - 1)
    vy = dy / (2 * DT)
    if vy > C["APEX_VY"]:
        return "rising"
    if vy < -C["APEX_VY"]:
        return "falling"
    return "top"


def grade(ttc):
    if ttc < C["HOLE_OPEN_S"]:
        return "late"
    if ttc <= PERFECT:
        return "perfect"
    if ttc <= GOOD:
        return "good"
    return "early"


def passes(rule, kc, ttc, v, room):
    kt = kc - int(round(ttc / DT))                 # tick of the click
    if rule == "A":
        k_h = kt
    elif rule == "B":
        k_h = kt + int(round(C["HOLE_OPEN_S"] / DT))
    else:
        k_h = kc - int(round(C["HOLE_OPEN_S"] / DT))
    if ttc < C["HOLE_OPEN_S"]:
        return None                                 # too late: smash, same for every rule
    if kt < 0:
        return "ground"
    y_h = y_at(k_h)
    m = room * ROOM[grade(ttc)]
    if y_h > C["AIR_HOLE_MIN_Y"]:
        lo, hi = max(y_h - m, 0.0), y_h + HB_H + m
    else:
        lo, hi = 0.0, C["HOLE_H"]
    n_cross = int(math.ceil((0.5 + HB_W) / v / DT))
    for k in range(kc, kc + n_cross + 1):
        y = y_at(k)
        if y < lo - 0.001 or y + HB_H > hi + 0.001:
            return False
    return True


def matrix(rule, v, room):
    ttcs = [round(0.12 + 0.04 * i, 2) for i in range(13)]          # 0.12 .. 0.60
    rows = [round(0.10 + 0.05 * i, 2) for i in range(19)]          # 0.10 .. 1.00
    out = [f"\n### Rule {rule} at {v} m/s, room {room} m\n", "```"]
    head = "contact after take-off | phase   | " + " ".join(f"{t:4.2f}" for t in ttcs)
    out.append(head)
    out.append("                       |         | " + " ".join(f"{grade(t)[0].upper():>4}" for t in ttcs))
    tot = {"perfect": [0, 0], "good": [0, 0], "early": [0, 0]}
    for tc in rows:
        kc = int(round(tc / DT))
        cells = []
        for t in ttcs:
            r = passes(rule, kc, t, v, room)
            if r == "ground":
                cells.append("    ")
                continue
            g = grade(t)
            tot[g][1] += 1
            tot[g][0] += bool(r)
            cells.append("   #" if r else "   .")
        out.append(f"        {tc:4.2f} s        | {phase(kc):7} | " + " ".join(cells))
    out.append("```")
    out.append("Pass share: " + ", ".join(f"{g} {a}/{b}" for g, (a, b) in tot.items()))
    return "\n".join(out), tot


def main():
    v = float(sys.argv[1]) if len(sys.argv) > 1 else 9.0
    room = float(sys.argv[2]) if len(sys.argv) > 2 else 0.8
    peak_t = (sim.PEAK + 1) * DT
    print(f"Held jump: top {max(PATH):.2f} m at {peak_t*1000:.0f} ms; "
          f"'top' phase (|vy| < {C['APEX_VY']} m/s) from {min(k for k in range(len(PATH)) if phase(k)=='top')*DT*1000:.0f} "
          f"to {max(k for k in range(len(PATH)) if phase(k)=='top')*DT*1000:.0f} ms; landing {len(PATH)*DT*1000:.0f} ms")
    for rule in ("A", "B", "C"):
        txt, _ = matrix(rule, v, room)
        print(txt)


if __name__ == "__main__":
    main()
