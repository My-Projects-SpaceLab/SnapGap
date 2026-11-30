#!/usr/bin/env python3
"""Writes the starter hand-made sections into game/sections/*.tscn.

Positions are computed from the game's real jump physics (numbers read from tuning.gd), so every
coin sits on a jump path and every gap / step / wall is reachable. After this, sections are
edited BY HAND in the Godot editor (drag pieces, press "Snap coins to jump paths").
Re-running this script overwrites the starter files listed below (not your own new ones).

Run:  python3 tools/make_sections.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import sim  # noqa: E402  (reads tuning.gd)

C, DT = sim.C, sim.DT
HB_W, HB_H = C["HITBOX_W"], C["HITBOX_H"]
PX = 64.0
V = 8.0                                  # design speed of the starter sections
OUT = os.path.join(os.path.dirname(__file__), "..", "game", "sections")


def path(hold, y0=0.0):
    """feet height per tick for a jump from height y0 (same physics as the game).
    Ends on the ground, or (from under the ground, if the jump cannot clear it) back at y0."""
    y, vy, out, top = y0, C["JUMP_V"], [], y0
    for _ in range(2000):
        vy -= (C["G_HOLD"] if (hold and vy > 0) else (C["G_RELEASE"] if vy > 0 else C["G_FALL"])) * DT
        vy = max(vy, -C["MAX_FALL"])
        y += vy * DT
        top = max(top, y)
        if vy < 0 and y <= (0.0 if top > 0.0 else y0):
            break
        out.append(y)
    return out


def peak(p):
    return max(range(len(p)), key=lambda k: p[k])


def at(take, k):
    return take + V * DT * (k + 1)


class Section:
    def __init__(self, name, stage, weight, notes):
        self.name, self.stage, self.weight, self.notes = name, stage, weight, notes
        self.items = []

    def add(self, kind, x, y=0.0, **kw):
        self.items.append(dict(kind=kind, x=round(x, 3), y=round(y, 3), **kw))

    def jump(self, take, hold=True, y0=0.0, coins=0, center=None):
        """take-off marker (+ coins on its path, centred on `center` tick or the top)"""
        self.add("takeoff", take, y0, tap=not hold)
        p = path(hold, y0)
        if coins:
            k0 = peak(p) if center is None else center
            step = max(int(round(C["COIN_SPACING"] / (V * DT))), 1)
            for i in range(coins):
                k = min(max(k0 + (i - coins // 2) * step, 0), len(p) - 1)
                self.add("coin", at(take, k) + HB_W / 2, p[k] + HB_H / 2)
        return p

    def coins_line(self, x0, n, y):
        for i in range(n):
            self.add("coin", x0 + i * C["COIN_LINE_GAP"], y + HB_H / 2)

    def write(self):
        exts = sorted({it["kind"] for it in self.items})
        ids = {k: str(i + 2) for i, k in enumerate(exts)}
        lines = [f"[gd_scene load_steps={len(exts) + 2} format=3]", "",
                 '[ext_resource type="Script" path="res://scripts/section.gd" id="1"]']
        for k in exts:
            lines.append(f'[ext_resource type="PackedScene" path="res://scenes/pieces/{k}.tscn" id="{ids[k]}"]')
        notes = self.notes.replace('"', "'")
        lines += ["", f'[node name="{self.name}" type="Node2D"]', 'script = ExtResource("1")',
                  f"stage_from = {self.stage}", f"weight = {self.weight}", f"design_speed = {V}",
                  f'notes = "{notes}"']
        count = {}
        for it in sorted(self.items, key=lambda i: i["x"]):
            k = it["kind"]
            count[k] = count.get(k, 0) + 1
            lines += ["", f'[node name="{k}{count[k]}" parent="." instance=ExtResource("{ids[k]}")]',
                      f"position = Vector2({it['x'] * PX:.1f}, {-it['y'] * PX:.1f})"]
            for key in ("width_m", "height_m"):
                if key in it:
                    lines.append(f"{key} = {it[key]}")
            if it.get("air"):
                lines.append("air = true")
            if it.get("tap"):
                lines.append("tap = true")
        os.makedirs(OUT, exist_ok=True)
        with open(os.path.join(OUT, self.name + ".tscn"), "w") as f:
            f.write("\n".join(lines) + "\n")


def check(sec, v):
    """MACHINE bot plays the section at speed v: jumps at each take-off marker (hold or tap),
    throws at each wall 0.21 s before contact. Same rules as the game (hole rule B, blocks one-way,
    steps solid, gaps, glass holes never close). Returns (passed, coins_taken, coins_total)."""
    sc = v / V
    brick_t = sim.BRICK_LOW[1] - sim.BRICK_LOW[0]
    walls, hurdles, pits, blocks, coins, takes = [], [], [], [], [], []
    x0 = 6.0
    for it in sorted(sec.items, key=lambda i: i["x"]):
        x = x0 + it["x"] * sc
        k = it["kind"]
        if k == "takeoff":
            takes.append((x, not it.get("tap", False)))
        elif k in ("wall", "glass"):
            walls.append(dict(x=x, w=0.5 if k == "wall" else 0.3, hole=None, base=it["y"],
                              open_m=(10.4 if k == "wall" else -1.0)))
        elif k == "hurdle":
            hurdles.append(dict(x=x, w=C["HURDLE_W"], base=it["y"]))
        elif k == "gap":
            pits.append(dict(x=x, w=it["width_m"] * sc))
        elif k == "brick":
            blocks.append(dict(x=x, w=it["width_m"] * sc, y0=it["y"] - brick_t, y1=it["y"], solid=False))
        elif k == "step":
            blocks.append(dict(x=x, w=it["width_m"] * sc, y0=0.0, y1=it["height_m"], solid=True))
        elif k in ("coin", "power"):
            coins.append([x, it["y"], False])
    end = x0 + max(i["x"] + i.get("width_m", 0.0) for i in sec.items) * sc + 6.0   # past gaps / bricks too
    px, ry, vy, on_ground, held, released, jbuf, coyote = 0.0, 0.0, 0.0, True, False, False, 0.0, 0.0
    ti = 0
    while px < end:
        # inputs
        if ti < len(takes) and px >= takes[ti][0]:
            jbuf, held = C["JUMP_BUFFER"], takes[ti][1]
            ti += 1
        front = px + HB_W
        for w in walls:
            if w["hole"] is None and w["x"] + w["w"] > px and w["base"] <= ry + HB_H:
                if (w["x"] - front) / v <= 0.21:
                    w["hole"] = dict(ran=0.0, ready_m=C["HOLE_OPEN_S"] * v, shrink_m=C["SNAP_SHRINK_S"] * v,
                                     open_m=w["open_m"], locked=False, margin=0.8, floor_snap=1.0,
                                     air=False, floor=True, core_b=0.0, core_t=C["HOLE_H"], base=w["base"])
                break
        # physics
        jbuf -= DT
        coyote = C["COYOTE"] if on_ground else coyote - DT
        if jbuf > 0 and coyote > 0:
            vy, on_ground, jbuf, coyote, released = C["JUMP_V"], False, 0.0, 0.0, False
        prev = ry
        if not on_ground:
            gk = 1.0 - C["AIR_ASSIST"] if sim.near_holed(walls, px) else 1.0
            if vy > 0:
                released = released or not held
                vy -= (C["G_RELEASE"] if released else C["G_HOLD"]) * gk * DT
            else:
                vy -= C["G_FALL"] * gk * DT
            vy = max(vy, -C["MAX_FALL"])
            ry += vy * DT
        ry, vy, on_ground, landed, dead = sim.ground_step(px, ry, vy, prev, on_ground, blocks, pits)
        if landed:
            held = False
        if dead:
            return False, sum(c[2] for c in coins), len(coins)
        px += v * DT
        for w in walls:
            h = w["hole"]
            if h:
                h["ran"] += v * DT
                if not h["locked"] and h["ran"] >= h["ready_m"]:
                    sim.lock_hole(h, ry, on_ground)
        x0b, x1b, y0b, y1b = px, px + HB_W, ry, ry + HB_H
        for w in walls:
            if x1b > w["x"] and x0b < w["x"] + w["w"] and y1b > w["base"] and y0b < C["WALL_H"]:
                h = w["hole"]
                if h is None or h["ran"] < h["ready_m"]:
                    return False, sum(c[2] for c in coins), len(coins)
                if h["open_m"] >= 0:
                    b = sim.hole_band(h)
                else:   # glass: never closes
                    hh = dict(h, open_m=1e9, ran=0.0)
                    b = sim.hole_band(hh)
                if not (y0b >= b[0] - 0.001 and y1b <= b[1] + 0.001):
                    return False, sum(c[2] for c in coins), len(coins)
        for hd in hurdles:
            if x1b > hd["x"] and x0b < hd["x"] + hd["w"] and y0b < hd["base"] + C["HURDLE_H"] and y1b > hd["base"]:
                return False, sum(c[2] for c in coins), len(coins)
        for bk in blocks:
            if bk["solid"] and x1b > bk["x"] and x0b < bk["x"] + bk["w"] and y0b < bk["y1"] - 0.05 and y1b > bk["y0"]:
                return False, sum(c[2] for c in coins), len(coins)
        r = C["COIN_R"]
        for cn in coins:
            if not cn[2] and x0b - r < cn[0] < x1b + r and y0b - r < cn[1] < y1b + r:
                cn[2] = True
    return True, sum(c[2] for c in coins), len(coins)


def main():
    held, tap = path(True), path(False)
    kH, kT = peak(held), peak(tap)
    apex_h = (kH + 1) * V * DT          # metres from take-off to the top of a held jump
    apex_t = (kT + 1) * V * DT
    land_h = (len(held) + 1) * V * DT
    S = []

    # 1. Warm-up: one of each, lots of room. Teaches: hole, then jump, then hole.
    s = Section("s01_first_steps", 0, 2.0, "Warm-up. Hole, hop (coins at the top), hole. Lots of room.")
    s.add("wall", 5.0); s.coins_line(6.3, 3, 0.0)
    t = 13.0; s.jump(t, coins=3); s.add("hurdle", t + apex_h + HB_W / 2 - C["HURDLE_W"] / 2)
    s.add("wall", 25.0); s.coins_line(26.3, 3, 0.0)
    S.append(s)

    # 2. Rhythm: tap, tap, hole. Two quick hops teach that a TAP is enough.
    s = Section("s02_hop_hop_hole", 0, 1.5, "Rhythm: tap, tap, hole. Coins at the top of each tap show a tap is enough.")
    for t in (3.0, 9.5):
        s.jump(t, hold=False, coins=3); s.add("hurdle", t + apex_t + HB_W / 2 - C["HURDLE_W"] / 2)
    s.add("wall", 19.0); s.coins_line(20.3, 3, 0.0)
    S.append(s)

    # 3. Breather: three glass panes, cut cut cut. Satisfying, no crush risk.
    s = Section("s03_glass_rhythm", 0, 1.0, "Breather: cut, cut, cut. Glass holes never close.")
    for gx in (4.0, 11.0, 18.0):
        s.add("glass", gx); s.coins_line(gx + 1.4, 3, 0.0)
    S.append(s)

    # 4. Step then hole: tap onto the step, coins on top, drop, hole.
    s = Section("s04_step_hole", 1, 1.5, "Tap onto a step for coins, drop, then a hole.")
    step_x, sw = 5.0, 3.2
    s.jump(step_x - HB_W - C["STEP_TAKE_S"] * V, hold=False)
    s.add("step", step_x, width_m=sw, height_m=C["STEP_H"]); s.coins_line(step_x + 0.9, 3, C["STEP_H"])
    s.add("wall", 15.0); s.coins_line(16.3, 3, 0.0)
    S.append(s)

    # 5. Choice: bricks overhead. Run under (safe) or hold-jump on top (coins, maybe a power-up).
    s = Section("s05_under_or_over", 1, 1.5, "Choice: run under the bricks, or hold-jump on top for coins and a power-up.")
    bx, bw, top = 4.5, 4.5, sim.BRICK_LOW[1]
    s.jump(bx - HB_W - C["BRICK_TAKE_S"] * V)
    s.add("brick", bx, top, width_m=bw)
    s.add("coin", bx + 1.0, top + HB_H / 2); s.add("power", bx + 2.2, top + HB_H / 2 + 0.25); s.add("coin", bx + 3.4, top + HB_H / 2)
    s.add("wall", 14.0); s.coins_line(15.3, 3, 0.0)
    S.append(s)

    # 6. Steps up: tap, tap. A staircase with coins on the top step.
    s = Section("s06_step_up", 1, 1.0, "Staircase: tap up, tap up, coins on the top step.")
    x1, sw = 5.0, 3.2
    s.jump(x1 - HB_W - C["STEP_TAKE_S"] * V, hold=False)
    s.add("step", x1, width_m=sw, height_m=C["STEP_H"])
    x2 = x1 + sw
    s.jump(x2 - HB_W - C["STEP_TAKE_S"] * V, hold=False, y0=C["STEP_H"])
    s.add("step", x2, width_m=sw, height_m=C["STEP_H2"]); s.coins_line(x2 + 0.9, 3, C["STEP_H2"])
    S.append(s)

    # 7. Brick bridge: a gap too wide to jump; land on bricks, run, jump off.
    s = Section("s07_brick_bridge", 2, 1.0, "Gap too wide to jump: land on the bricks, run, jump off the end.")
    gap_x = 3.0
    take = gap_x - HB_W
    s.jump(take)
    row0 = at(take, kH) - 0.3
    kd = next(k for k in range(kH, len(held)) if held[k] <= top)
    row1 = at(take, kd) + max(0.45 * V, 2.0)
    s.add("brick", row0, top, width_m=round(row1 - row0, 2))
    s.coins_line((row0 + row1) / 2 - C["COIN_LINE_GAP"], 3, top)
    t2 = row1 - HB_W - 0.05 * V
    s.jump(t2, y0=top)
    gap_end = row1 + 0.45 * land_h
    s.add("gap", gap_x, width_m=round(gap_end - gap_x, 2))
    S.append(s)

    # 8. Air hole intro: hurdle, then a wall you hit at the top of the jump. Coins show the height.
    s = Section("s08_air_intro", 3, 2.0, "Air hole: jump the hurdle, throw at the top. The coins show the height.")
    take = 3.0
    kc = kH + int(round(C["AIR_CONTACT_AFTER_PEAK"] / DT))
    s.jump(take, coins=5, center=kc)
    s.add("hurdle", take + HB_W + C["AIR_HURDLE_AT_S"] * V)
    s.add("wall", at(take, kc) + HB_W, air=True)
    S.append(s)

    # 9. Triple cut, then a hop: walls on the recharge beat.
    s = Section("s09_triple_cut", 2, 1.0, "Hole, hole, hole on the beat, then a tap.")
    for wx in (4.0, 11.0, 18.0):
        s.add("wall", wx)
    s.coins_line(19.3, 3, 0.0)
    t = 25.0; s.jump(t, hold=False, coins=3); s.add("hurdle", t + apex_t + HB_W / 2 - C["HURDLE_W"] / 2)
    S.append(s)

    # 10. Surprise: glass right after a gap landing. Throw in the air, or throw fast after landing.
    s = Section("s10_gap_then_glass", 3, 1.0, "Surprise: glass right after the landing. Throw in the air, or throw fast.")
    gap_x, gw = 3.0, 2.0
    take = gap_x - HB_W
    s.jump(take, coins=5)
    s.add("gap", gap_x, width_m=gw)
    s.add("glass", take + land_h + 1.5)
    S.append(s)

    # 11. Stairs to the sky: low row, high row, power-up on top.
    s = Section("s11_stairs_high", 2, 1.0, "Low bricks, then high bricks: the power-up waits at the top.")
    lo_x, lo_w = 4.5, 7.0
    s.jump(lo_x - HB_W - C["BRICK_TAKE_S"] * V)
    s.add("brick", lo_x, top, width_m=lo_w)
    hi_top = sim.BRICK_HIGH[1]
    hx = lo_x + lo_w - 1.0
    s.jump(lo_x + lo_w - HB_W - C["BRICK_TAKE_S"] * V, y0=top)
    s.add("brick", hx, hi_top, width_m=4.5)
    s.add("coin", hx + 0.8, hi_top + HB_H / 2); s.add("power", hx + 2.0, hi_top + HB_H / 2 + 0.25); s.add("coin", hx + 3.2, hi_top + HB_H / 2)
    S.append(s)

    # 20. High road: a long brick row with a wall standing on it. Stay low and hole the ground wall,
    #     or go up, hole the wall on the bricks and take the coins behind it.
    s = Section("s20_high_road", 2, 1.0, "Two roads: low (ground wall) or high (wall on the bricks, coins behind it).")
    rx, rw = 4.5, 12.0
    s.jump(rx - HB_W - C["BRICK_TAKE_S"] * V)
    s.add("brick", rx, top, width_m=rw)
    s.add("wall", rx + 7.0, top)                    # stands on the brick
    s.coins_line(rx + 8.3, 3, top)
    s.add("wall", rx + rw + 4.0)                    # the low road's wall, after the bricks
    s.coins_line(rx + rw + 5.3, 3, 0.0)
    S.append(s)

    # 21. Under the ground: drop into a gap onto bricks below, hop the hurdle down there,
    #     then a FULL hold to climb back out (a tap cannot reach the ground: you hit the edge).
    u, d = sim.BRICK_UNDER[1], sim.BRICK_UNDER2[1]
    s = Section("s21_underground", 2, 1.0, "Drop into the gap, hop the hurdle below, full hold to climb out. A tap hits the edge.")
    s.add("wall", 3.0); s.coins_line(4.3, 3, 0.0)
    gx, ge = 9.0, 19.0
    s.add("gap", gx, width_m=ge - gx)
    s.add("brick", gx + 0.3, u, width_m=ge - gx - 0.5)
    s.coins_line(11.6, 3, u)
    tp = path(False, u); hx = 14.5
    s.jump(hx + C["HURDLE_W"] / 2 - HB_W / 2 - (peak(tp) + 1) * V * DT, hold=False, y0=u, coins=3)
    s.add("hurdle", hx, u)
    s.jump(16.5, y0=u, coins=3)                     # bot window 16.0-17.0 m at 8/10/13 m/s
    s.add("wall", ge + 5.0); s.coins_line(ge + 6.3, 3, 0.0)
    S.append(s)

    # 22. Deep down: two layers. Fall to the deep bricks, climb to the upper ones, climb out, hole a wall.
    s = Section("s22_deep_down", 4, 0.8, "Two layers below the ground: fall deep, climb up, climb out, then a hole.")
    gx, ge = 4.0, 20.0
    s.add("gap", gx, width_m=ge - gx)
    s.add("brick", gx + 0.3, d, width_m=7.0)        # deep: 4.3 .. 11.3
    s.add("brick", 10.0, u, width_m=ge - 10.0 - 0.2)  # upper: 10 .. 19.8
    s.coins_line(7.4, 2, d)
    s.jump(9.0, y0=d, coins=3)
    s.jump(16.8, y0=u, coins=3)                     # bot window 15.8-18.0 m
    s.add("wall", ge + 5.0); s.coins_line(ge + 6.3, 3, 0.0)
    S.append(s)

    for sec in S:
        sec.write()
    print("\nbot check (perfect timing, positions stretched by speed like the game):")
    for sec in S:
        row = []
        for v in (8.0, 10.0, 13.0):
            ok, got, tot = check(sec, v)
            row.append(f"{v:4.1f} m/s {'pass' if ok else 'FAIL'} coins {got}/{tot}")
        print(f"  {sec.name:22} " + " | ".join(row))
    print(f"wrote {len(S)} sections to {os.path.normpath(OUT)} (design speed {V} m/s; held jump top {apex_h:.2f} m, length {land_h:.2f} m)")


if __name__ == "__main__":
    main()
