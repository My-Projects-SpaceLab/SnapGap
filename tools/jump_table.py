#!/usr/bin/env python3
"""Jump chain table: time AND distance for every phase, tap vs hold, at every speed,
for two jump models, and the air-hole pass map by TAKE-OFF DISTANCE.

  TIME model     (current game, like Subway Surfers): the jump always lasts the same time,
                 so it covers more metres the faster you run.
  DISTANCE model (like Cat Runner "height / length"): the jump always has the same shape in
                 metres; gravity and jump speed scale with running speed (g ~ v^2, jump v ~ v).
                 At 7.5 m/s both models are identical.

Phases of a jump: RISE (vertical speed > APEX_VY), TOP (|vy| <= APEX_VY), FALL (vy < -APEX_VY).

Run: python3 tools/jump_table.py
"""
import math

import sim

C, DT = sim.C, sim.DT
HB_W, HB_H = sim.HB_W, sim.HB_H
V_REF = C["SPEED_START"]
SPEEDS = (7.5, 9.0, 11.0, 13.0)


def jump_path(v, hold, model):
    """list of (y, vy) per 120 Hz tick from take-off to landing"""
    s = (v / V_REF) if model == "distance" else 1.0
    jv, gh, gr, gf = C["JUMP_V"] * s, C["G_HOLD"] * s * s, C["G_RELEASE"] * s * s, C["G_FALL"] * s * s
    apex, cut, min_rise, max_fall = C["APEX_VY"] * s, C["JUMP_CUT_V"] * s, C["MIN_RISE"] / s, C["MAX_FALL"] * s
    y, vy, rt, out = 0.0, jv, 0.0, []
    for _ in range(3000):
        if vy > 0:
            rt += DT
            if not hold and rt >= min_rise and vy > cut:
                vy = cut
            g = gh if hold else gr
            if hold and vy < apex:
                g *= C["APEX_GRAV_MUL"]
        else:
            g = gf
            if hold and vy > -apex:
                g *= C["APEX_GRAV_MUL"]
        vy = max(vy - g * DT, -max_fall)
        y += vy * DT
        if y <= 0:
            break
        out.append((y, vy, apex))
    return out


def phases(path):
    r = t = f = 0
    for y, vy, apex in path:
        if vy > apex:
            r += 1
        elif vy < -apex:
            f += 1
        else:
            t += 1
    return r, t, f


def table():
    lines = []
    for model in ("time", "distance"):
        lines.append(f"\n## {model.upper()} model")
        lines.append("```")
        lines.append("speed  jump | height | rise ms / m   | top ms / m    | fall ms / m   | TOTAL ms / m")
        for v in SPEEDS:
            for hold in (False, True):
                p = jump_path(v, hold, model)
                r, t, f = phases(p)
                h = max(y for y, _, _ in p)
                tot = len(p) + 1

                def cell(n):
                    return f"{n * DT * 1000:5.0f} / {n * DT * v:4.1f}"
                lines.append(f"{v:4.1f}  {'HOLD' if hold else 'tap '} | {h:4.2f} m | {cell(r)} | {cell(t)} | {cell(f)} | {cell(tot)}")
        lines.append("```")
    return "\n".join(lines)


ROOM = sim.AIR_GRADE_ROOM


def grade(ttc, perfect=0.30, good=0.55):
    if ttc < C["HOLE_OPEN_S"]:
        return "late"
    return "perfect" if ttc <= perfect else ("good" if ttc <= good else "early")


def air_pass(path, v, take_d, ttc, room, rule):
    """take_d = metres from the runner's FRONT at take-off to the wall. Held jump, rule A or B."""
    kc = int(round(take_d / v / DT))                       # contact tick
    kt = kc - int(round(ttc / DT))                         # click tick
    if ttc < C["HOLE_OPEN_S"] or kt < 0 or kc >= len(path):
        return None                                        # not an air contact (still on ground or landed)
    k_h = kt + (int(round(C["HOLE_OPEN_S"] / DT)) if rule == "B" else 0)

    def y(k):
        return path[k][0] if 0 <= k < len(path) else 0.0
    yh = y(k_h)
    m = room * ROOM[grade(ttc)]
    lo, hi = (max(yh - m, 0.0), yh + HB_H + m) if yh > C["AIR_HOLE_MIN_Y"] else (0.0, C["HOLE_H"])
    n = int(math.ceil((0.5 + HB_W) / v / DT))
    return all(y(k) >= lo - 0.001 and y(k) + HB_H <= hi + 0.001 for k in range(kc, kc + n + 1))


def air_by_distance(model, rule, room=0.8):
    lines = [f"\n### Air hole, {model} model, rule {rule}, room {room} m: take-off DISTANCE before the wall (front edge)"]
    lines.append("```")
    lines.append("speed | take-off distance that passes with a PERFECT throw | best spot | share P / G / E")
    for v in SPEEDS:
        p = jump_path(v, True, model)
        ok_d, cnt = [], {"perfect": [0, 0], "good": [0, 0], "early": [0, 0]}
        ds = [round(0.5 + 0.25 * i, 2) for i in range(int(14 / 0.25))]
        for d in ds:
            any_p = False
            for i in range(13):
                ttc = round(0.12 + 0.04 * i, 2)
                r = air_pass(p, v, d, ttc, room, rule)
                if r is None:
                    continue
                g = grade(ttc)
                cnt[g][1] += 1
                cnt[g][0] += bool(r)
                if r and g == "perfect":
                    any_p = True
            if any_p:
                ok_d.append(d)
        span = f"{ok_d[0]:4.1f} - {ok_d[-1]:4.1f} m ({len(ok_d) * 0.25:4.2f} m of it works)" if ok_d else "none"
        best = f"{(ok_d[0] + ok_d[-1]) / 2:4.1f} m" if ok_d else "-"
        share = " / ".join(f"{a}/{b}" for a, b in cnt.values())
        lines.append(f"{v:5.1f} | {span:40} | {best:9} | {share}")
    lines.append("```")
    return "\n".join(lines)


def main():
    print("# Jump chain: time AND distance (tools/jump_table.py)")
    print(table())
    for model in ("time", "distance"):
        for rule in ("A", "B"):
            print(air_by_distance(model, rule))


if __name__ == "__main__":
    main()
