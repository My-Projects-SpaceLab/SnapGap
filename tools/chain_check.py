#!/usr/bin/env python3
"""SnapGap timing chain calculator.

One place for every number that depends on speed. Change a constant at the top,
run `python3 tools/chain_check.py`, and every derived time, distance and safety
check is recomputed. Later these same constants move into the Godot project
(one config resource) so the game and this checker never disagree.

Units: metres and seconds. Runner is 1.0 m tall.
"""
import math

# ---------------- base constants (tune here) ----------------
SPEED_START = 7.5          # m/s (owner sample start)
SPEED_GAIN = 5.5           # cap 13 m/s
SPEED_SCALE = 2500.0       # metres; bigger = slower ramp
HITBOX_W = 0.44            # m
THROW_RANGE = 8.0          # m
RECHARGE_M = 2.1           # m of running
RECHARGE_MAX_FRAC = 0.45   # never more than 45% of time to next wall
RECHARGE_MIN = 0.12        # s
REACTION = 0.40            # s, used for min wall spacing
TOO_LATE = 0.12            # s, smash threshold (never changes)
SAFETY_MIN = 0.40          # s, latest safe early throw must be >= this
SNAP_SHRINK = 0.25         # s, hole height shrinks 1.4 m -> 0 over this, bottom stays on floor
HOLE_H = 1.4               # m
HITBOX_H = 0.86            # m
# The shrinking hole crushes for real: contact happens when hole height < hitbox height.
CRUSH_INTO_SHRINK = SNAP_SHRINK * (1 - HITBOX_H / HOLE_H)   # s after shrink starts
CRUSH_EARLY_BY = SNAP_SHRINK - CRUSH_INTO_SHRINK            # s before the final snap
# Survival tiers: width of the window between "too late" and "latest safe" (ms).
TIERS = [(900, "T1 slow"), (600, "T2 good"), (450, "T3 average"), (330, "T4 above avg"), (0, "T5 perfect")]
PHYSICS_HZ = 120

JUMP_V = 8.5
G_HOLD, G_RELEASE, G_FALL = 16.5, 36.0, 34.0
MAX_FALL = 18.0
APEX_VY, APEX_GRAV_MUL = 1.0, 0.35   # D30 apex hang while holding

WALLS = {  # name: (thickness m, open distance m or None = never snaps)
    "brick": (0.5, 9.6),
    "glass": (0.3, None),
    "wood":  (1.5, 6.8),
    "red":   (0.5, 5.8),
    "steel": (0.5, None),   # holes bounce; ready-made gap
}
# metres band start: (perfect_hi, good_hi)  -- perfect_lo is always TOO_LATE
WINDOWS = [(0, 0.30, 0.55), (400, 0.27, 0.50), (1200, 0.24, 0.45), (2400, 0.21, 0.40)]


def speed_at(m):
    return SPEED_START + SPEED_GAIN * (1 - math.exp(-m / SPEED_SCALE))


def time_to(m, step=0.5):
    t, x = 0.0, 0.0
    while x < m:
        t += step / speed_at(x + step / 2)
        x += step
    return t


def windows_at(m):
    cur = WINDOWS[0]
    for w in WINDOWS:
        if m >= w[0]:
            cur = w
    return cur[1], cur[2]


def jump():
    rise_hold = JUMP_V / G_HOLD
    h_hold = JUMP_V ** 2 / (2 * G_HOLD)
    h_tap = JUMP_V ** 2 / (2 * G_RELEASE)
    def fall_time(h):
        t_cap = MAX_FALL / G_FALL
        h_cap = 0.5 * G_FALL * t_cap ** 2
        if h <= h_cap:
            return math.sqrt(2 * h / G_FALL)
        return t_cap + (h - h_cap) / MAX_FALL
    return {
        "high_h": h_hold, "high_air": rise_hold + fall_time(h_hold),
        "hop_h": h_tap, "hop_air": JUMP_V / G_RELEASE + fall_time(h_tap),
    }


def main():
    j = jump()
    print(f"shrink crush: contact {CRUSH_INTO_SHRINK*1000:.0f} ms into shrink, "
          f"{CRUSH_EARLY_BY*1000:.0f} ms before final snap\n")
    print("== Jump ==")
    print(f"high jump {j['high_h']:.3f} m, air {j['high_air']*1000:.0f} ms | "
          f"hop {j['hop_h']:.3f} m, air {j['hop_air']*1000:.0f} ms")
    print(f"physics tick {1000/PHYSICS_HZ:.2f} ms\n")

    print("== Speed and time ==")
    for m in [0, 150, 350, 600, 900, 1300, 2000, 4000]:
        print(f"{m:>5} m  speed {speed_at(m):6.3f} m/s  reached at {time_to(m):6.1f} s  "
              f"tick moves {speed_at(m)/PHYSICS_HZ*100:5.2f} cm")
    print()

    problems = []
    print("== Per-wall chain (times in ms) ==")
    for m in [0, 600, 1300, 2000, 4000, 10**6]:
        v = speed_at(m)
        p_hi, g_hi = windows_at(m)
        rng_t = THROW_RANGE / v
        rech = max(RECHARGE_MIN, RECHARGE_M / v)
        print(f"-- {m} m, {v:.2f} m/s: range {rng_t*1000:.0f}, recharge {rech*1000:.0f}, "
              f"min wall gap {RECHARGE_M + REACTION*v:.2f} m, "
              f"perfect {TOO_LATE*1000:.0f}-{p_hi*1000:.0f}, good -{g_hi*1000:.0f}")
        for name, (thick, open_m) in WALLS.items():
            if open_m is None:
                continue
            open_t = open_m / v
            cross = (thick + HITBOX_W) / v
            safe = open_t - cross - CRUSH_EARLY_BY   # latest early throw that still exits (real crush)
            safe_shrink = safe
            win = (safe - TOO_LATE) * 1000
            tier = next(n for lim, n in TIERS if win >= lim)
            verdict = []
            if safe < SAFETY_MIN:
                verdict.append("FAILS 0.40 rule")
            if safe < g_hi:
                verdict.append(f"GOOD throws > {safe*1000:.0f} ms crush")
            if safe < rng_t:
                verdict.append("early-in-range can crush")
            if safe_shrink < p_hi:
                verdict.append("PERFECT unsafe")
            print(f"   {name:5} open {open_t*1000:5.0f} cross {cross*1000:4.0f} "
                  f"latest-safe {safe*1000:4.0f} survive-window {win:4.0f} {tier:13}  "
                  + ("; ".join(verdict) or "ok"))
            if safe < SAFETY_MIN:
                problems.append((m, name, safe))
    print()
    print("Safety rule failures:", problems or "none")


if __name__ == "__main__":
    main()


# ---------------- jump holes (D14) ----------------
# A hole thrown while airborne is placed at the runner's PREDICTED height at the wall,
# assuming the current input (holding / released) stays the same. While crossing the wall
# the runner keeps moving up/down; the whole hitbox path must fit inside the hole height.

def jump_y(t, hold=True, dt=1/1200):
    """Feet height after t seconds of a jump. hold=True: held the whole rise."""
    y, vy, tt = 0.0, JUMP_V, 0.0
    while tt < t:
        g = (G_HOLD if hold else G_RELEASE) if vy > 0 else G_FALL
        if hold and abs(vy) < APEX_VY:
            g *= APEX_GRAV_MUL
        vy = max(vy - g * dt, -MAX_FALL)
        y += vy * dt
        tt += dt
        if y < 0:
            return None  # landed
    return y


def air_hole_report():
    """D18/D31 model: hole is made at the runner's height AT THE TAP, with `margin` extra room
    above the head and below the feet. Contact comes `ttc` later. Pass if the whole hitbox path
    through the wall stays inside the hole. Reports how long (ms) the tap may happen, for a
    Perfect-ish throw (ttc 0.20 s), with a held jump at speed v."""
    print("\n== Air holes: how long is the tap window? (held jump, throw ttc = 0.20 s) ==")
    ttc = 0.20
    for v in (7.5, 9.0, 11.0, 13.0):
        cross = (WALLS["brick"][0] + HITBOX_W) / v
        row = []
        for margin in (0.8, 0.65, 0.55, 0.45):
            ok, t = 0, 0.02
            while True:
                y_tap = jump_y(t, True)
                if y_tap is None:
                    break
                ys = [jump_y(t + ttc + cross * k / 8, True) for k in range(9)]
                if y_tap > 0.30 and all(y is not None for y in ys):
                    lo, hi = max(y_tap - margin, 0.0), y_tap + HITBOX_H + margin
                    if all(y >= lo and y + HITBOX_H <= hi for y in ys):
                        ok += 1
                t += 0.002
            row.append(f"room {margin:.2f} m: {ok*2:4d} ms")
        print(f"  {v:4.1f} m/s  " + " | ".join(row))


if __name__ == "__main__":
    air_hole_report()
