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
SPEED_START = 6.0          # m/s
SPEED_GAIN = 6.0           # m/s added at infinity (cap = start + gain)
SPEED_SCALE = 3500.0       # metres; bigger = slower ramp (game uses 3500 for ~10k runs; GDD had 1200)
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
G_HOLD, G_RELEASE, G_FALL = 18.0, 36.0, 42.0
MAX_FALL = 18.0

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
    for m in [0, 150, 400, 800, 1200, 1600, 2400, 3600]:
        print(f"{m:>5} m  speed {speed_at(m):6.3f} m/s  reached at {time_to(m):6.1f} s  "
              f"tick moves {speed_at(m)/PHYSICS_HZ*100:5.2f} cm")
    print()

    problems = []
    print("== Per-wall chain (times in ms) ==")
    for m in [0, 400, 800, 1200, 1600, 2400, 3600, 10**6]:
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
        vy = max(vy - g * dt, -MAX_FALL)
        y += vy * dt
        tt += dt
        if y < 0:
            return None  # landed
    return y


def jump_hole_window(v, thick, hold=True, step=0.002):
    """Contact times (ms after takeoff) where the runner fits through an air hole."""
    cross = (thick + HITBOX_W) / v
    ok, t = [], 0.0
    while True:
        ys = [jump_y(t + cross * k / 10, hold) for k in range(11)]
        if ys[0] is None:
            break
        if all(y is not None for y in ys):
            span = max(ys) - min(ys) + HITBOX_H
            if span <= HOLE_H:
                ok.append(t)
        t += step
    if not ok:
        return None
    return ok[0] * 1000, ok[-1] * 1000, cross * 1000


def jump_hole_report():
    print("\n== Jump holes: when can the runner pass an air hole? (ms after takeoff) ==")
    for v in (6.0, 9.0, 12.0):
        for name in ("brick", "wood"):
            thick = WALLS[name][0]
            for hold in (True, False):
                r = jump_hole_window(v, thick, hold)
                kind = "high" if hold else "hop "
                if r:
                    print(f"  {v:4.1f} m/s {name:5} {kind}: contact {r[0]:4.0f}-{r[1]:4.0f} ms "
                          f"(window {r[1]-r[0]:4.0f} ms, crossing {r[2]:3.0f} ms)")
                else:
                    print(f"  {v:4.1f} m/s {name:5} {kind}: impossible")


if __name__ == "__main__":
    jump_hole_report()
