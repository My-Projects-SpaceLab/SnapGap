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
    def __init__(self, name, stage, weight, notes, difficulty="medium", intro=False, zone="land"):
        self.name, self.stage, self.weight, self.notes = name, stage, weight, notes
        self.difficulty, self.intro, self.zone = difficulty, intro, zone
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

    def take(self, x, hold=True, y0=0.0, coins=0):
        """a take-off that fit() moves to the best spot (then adds coins on its path)"""
        self.items.append(dict(kind="takeoff", x=x, y=round(y0, 3), tap=not hold, fit=True, coins=coins))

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
                  f"stage_from = {self.stage}", f'difficulty = "{self.difficulty}"', f"weight = {self.weight}", f"design_speed = {V}",
                  f'notes = "{notes}"']
        if self.intro:
            lines.append("intro = true")
        if getattr(self, "stage_to", 10) < 10:
            lines.append(f"stage_to = {self.stage_to}")
        if self.zone != "land":
            lines.append(f'zone = "{self.zone}"')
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


WALL_KINDS = ("wall", "glass", "wood", "red", "dropwall")
C_WALLS = {k: sim.WALLS[k] for k in ("wood", "red")}   # tuning.gd WALLS


def wall_width(it):
    k = it["kind"]
    if k in C_WALLS:
        return C_WALLS[k]["thick"]
    return max(it.get("width_m", 0.0), 0.3 if k == "glass" else 0.5)


def check(sec, v, info=None, skill=None, rnd=None):
    # skill (tuning.gd SKILLS entry) + rnd: a human-like player instead of the perfect bot:
    # every jump is late by skill.late +- skill.sigma; every throw aims at skill.aim - late +- sigma
    # before contact; the hole's grade (room, late grace) follows the stage's timing windows.
    """MACHINE bot plays the section at speed v: jumps at each take-off marker (hold or tap),
    throws at each wall 0.21 s before contact. Same rules as the game (hole rule B, blocks one-way,
    steps solid, gaps, glass holes never close). Returns (passed, coins_taken, coins_total)."""
    st = sim.STAGES[min(getattr(sec, "stage", 0), len(sim.STAGES) - 1)]
    sc = v / V
    brick_t = sim.BRICK_LOW[1] - sim.BRICK_LOW[0]
    walls, hurdles, pits, blocks, coins, takes, springs = [], [], [], [], [], [], []
    x0 = 6.0
    spans = [(i["x"], i["x"] + wall_width(i)) for i in sec.items if i["kind"] in WALL_KINDS]
    for it in sorted(sec.items, key=lambda i: i["x"]):
        x = x0 + it["x"] * sc
        k = it["kind"]
        if k in ("coin", "power"):          # coins inside a wall keep their place in it (walls don't stretch)
            for a, b in spans:
                if a <= it["x"] <= b:
                    x = x0 + a * sc + (it["x"] - a)
        if k == "takeoff":
            if skill is not None:
                x += v * (skill["late"] + rnd.gauss(0.0, skill["sigma"]))
            takes.append((x, not it.get("tap", False)))
        elif k in WALL_KINDS:
            ww = wall_width(it)
            om = -1.0 if k == "glass" else (C_WALLS[k]["open_m"] if k in ("wood", "red") else sim.wide_open_m(st["brick_open_m"], ww))
            walls.append(dict(x=x, w=ww, hole=None, base=it["y"], open_m=om, mat=k))
        elif k == "spring":
            springs.append(dict(x=x, w=C["SPRING_W"], y=it["y"]))
        elif k == "crumble":
            blocks.append(dict(x=x, w=it["width_m"] * sc, y0=it["y"] - brick_t, y1=it["y"], solid=False, crumble=True))
        elif k == "hurdle":
            hurdles.append(dict(x=x, w=C["HURDLE_W"], base=it["y"]))
        elif k == "gap":
            pits.append(dict(x=x, w=it["width_m"] * sc, water=getattr(sec, "zone", "land") != "land"))
        elif k == "brick":
            blocks.append(dict(x=x, w=it["width_m"] * sc, y0=it["y"] - brick_t, y1=it["y"], solid=False))
        elif k == "step":
            blocks.append(dict(x=x, w=it["width_m"] * sc, y0=0.0, y1=it["height_m"], solid=True))
        elif k in ("coin", "power"):
            coins.append([x, it["y"], False])
    end = x0 + max(i["x"] + i.get("width_m", 0.0) for i in sec.items) * sc + 6.0   # past gaps / bricks too
    if getattr(sec, "zone", "land") == "water":
        # in the game the next sea section follows straight on: more sea and a sea-level platform
        L = x0 + max(i["x"] + i.get("width_m", 0.0) for i in sec.items) * sc
        pits.append(dict(x=L, w=12.0, water=True))
        blocks.append(dict(x=L, w=12.0, y0=C["SEA_TOP"] - brick_t, y1=C["SEA_TOP"], solid=False))
    px, ry, vy, on_ground, held, released, jbuf, coyote = 0.0, 0.0, 0.0, True, False, False, 0.0, 0.0
    spring_air = False
    ti = 0

    def fail(why):
        if info is not None:
            info.update(why=why, x=round((px - x0) / sc, 2), y=round(ry, 2))
        return False, sum(c[2] for c in coins), len(coins)

    while px < end:
        # inputs
        if ti < len(takes) and px >= takes[ti][0]:
            jbuf, held = C["JUMP_BUFFER"], takes[ti][1]
            ti += 1
        front = px + HB_W
        for w in walls:                     # one hole at a time: only the nearest wall not yet passed
            if w["x"] + w["w"] > px and w["base"] <= ry + HB_H:
                if skill is not None and "aim" not in w:
                    w["aim"] = skill["aim"] - skill["late"] - rnd.gauss(0.0, skill["sigma"])
                if w["hole"] is None and (w["x"] - front) / v <= w.get("aim", 0.21):
                    ttc = max(w["x"] - front, 0.0) / v
                    # the hole's room and floor protection are the stage's (D77: also for the perfect bot)
                    g_ = sim.grade_of(ttc, st["perfect"], st["good"])
                    rm, mg, fs = sim.ready_m_for(ttc, v, st.get("late_grace")), st["air_margin"] * sim.AIR_GRADE_ROOM[g_], st["floor_snap"]
                    w["hole"] = dict(ran=0.0, ready_m=rm, shrink_m=C["SNAP_SHRINK_S"] * v,
                                     open_m=w["open_m"], locked=False, margin=mg, floor_snap=fs,
                                     air=False, floor=True, core_b=0.0, core_t=C["HOLE_H"], base=w["base"])
                break
        # spring pads fire before a jump
        if on_ground:
            for sp in springs:
                if abs(ry - sp["y"]) < 0.02 and px + HB_W > sp["x"] + 0.1 and px < sp["x"] + sp["w"] - 0.1:
                    vy, on_ground, coyote, jbuf, released, spring_air = C["SPRING_V"], False, 0.0, 0.0, False, True
                    break
        # physics
        jbuf -= DT
        coyote = C["COYOTE"] if on_ground else coyote - DT
        if jbuf > 0 and coyote > 0:
            vy, on_ground, jbuf, coyote, released, spring_air = C["JUMP_V"], False, 0.0, 0.0, False, False
        prev = ry
        if not on_ground:
            gk = 1.0 - st.get("air_assist", C["AIR_ASSIST"]) if sim.near_holed(walls, px) else 1.0
            if vy > 0:
                released = (released or not held) and not spring_air
                vy -= (C["G_RELEASE"] if released else C["G_HOLD"]) * gk * DT
            else:
                vy -= C["G_FALL"] * gk * DT
            vy = max(vy, -C["MAX_FALL"])
            ry += vy * DT
        live = [b for b in blocks if not b.get("gone")]
        ry, vy, on_ground, landed, dead = sim.ground_step(px, ry, vy, prev, on_ground, live, pits)
        if landed:
            held, spring_air = False, False
        if dead:
            return fail('fell / hit the edge')
        # crumbling bricks: start when stood on, gone CRUMBLE_S later
        for b in live:
            if b.get("crumble"):
                if "t" not in b and on_ground and sim.over_block(b, px) and abs(ry - b["y1"]) < 0.01:
                    b["t"] = C["CRUMBLE_S"]
                elif "t" in b:
                    b["t"] -= DT
                    if b["t"] <= 0:
                        b["gone"] = True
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
                    return fail('wall: no hole yet')
                if h["open_m"] >= 0:
                    b = sim.hole_band(h)
                else:   # glass: never closes
                    hh = dict(h, open_m=1e9, ran=0.0)
                    b = sim.hole_band(hh)
                if not (y0b >= b[0] - 0.001 and y1b <= b[1] + 0.001):
                    return fail('wall: outside the hole %.2f-%.2f' % (b[0], b[1]))
        for hd in hurdles:
            if x1b > hd["x"] and x0b < hd["x"] + hd["w"] and y0b < hd["base"] + C["HURDLE_H"] and y1b > hd["base"]:
                return fail('hurdle')
        for bk in blocks:
            if bk["solid"] and x1b > bk["x"] and x0b < bk["x"] + bk["w"] and y0b < bk["y1"] - 0.05 and y1b > bk["y0"]:
                return fail('step side')
        r = C["COIN_R"]
        for cn in coins:
            if not cn[2] and x0b - r < cn[0] < x1b + r and y0b - r < cn[1] < y1b + r:
                cn[2] = True
    return True, sum(c[2] for c in coins), len(coins)


def fit(sec, speeds=(14.0, 8.0, 11.0)):
    """Move every take-off added with fit=True (in order) to the middle of the range where the bot
    gets furthest (passes at all speeds if it can). Then puts its coins on the real path.
    Coarse scan (0.12 m) then a fine one (0.04 m) around the best spots."""
    for it in [i for i in sec.items if i.get("fit")]:
        x0 = it["x"]

        def score(x):
            it["x"] = round(x, 3)
            worst = 1e9
            for v in speeds:
                inf = {}
                ok, _, _ = check(sec, v, inf)
                if not ok:
                    worst = min(worst, inf["x"])
                    break
            return worst

        coarse = [(score(x0 + k * 0.12), x0 + k * 0.12) for k in range(-20, 21)]
        top = max(sc for sc, _ in coarse)
        near = sorted({round(x + d * 0.04, 3) for sc, x in coarse if sc == top for d in range(-3, 4)})
        scores = [(score(x), x) for x in near]
        if top == 1e9:                       # keep the whole passing range from the coarse scan too
            scores += [(sc, round(x, 3)) for sc, x in coarse if sc == top]
            scores = sorted(set(scores), key=lambda t: t[1])
        best = max(sc for sc, _ in scores)
        xs = [x for sc, x in scores if sc == best]
        it["x"] = xs[len(xs) // 2]
        it["fit"] = False
        if all(sc == 1e9 for sc, _ in coarse):   # the bot passes wherever it is: not a real take-off spot
            sec.items.remove(it)
            continue
        if it.get("coins"):
            p = path(not it["tap"], it["y"])
            k0 = peak(p)
            step = max(int(round(C["COIN_SPACING"] / (V * DT))), 1)
            n = it["coins"]
            for i in range(n):
                k = min(max(k0 + (i - n // 2) * step, 0), len(p) - 1)
                sec.add("coin", at(it["x"], k) + HB_W / 2, p[k] + HB_H / 2)
        it["window"] = (xs[0], xs[-1])
    return sec


# ---------- medium / hard sections in the owner's style (from their s12-s16) ----------
# Take-offs are placed by fit(): the middle of the range where the bot passes at 8, 10 and 13 m/s.
def s30():
    s = Section("s30_leaps_and_stairs", 1, 1.0, "From your s13. Hop, hop, leap, leap under a brick, then stairs up over a long gap.")
    s.take(1.6, hold=False, coins=3); s.add("hurdle", 3.3)
    s.take(7.5, hold=False, coins=3); s.add("hurdle", 9.1)
    s.take(13.3, coins=3); s.add("gap", 14.0, width_m=2.5)
    s.take(19.2, coins=3); s.add("gap", 19.8, width_m=3.5); s.add("brick", 20.6, 1.5, width_m=2.0)
    s.take(26.0); s.add("gap", 27.0, width_m=9.0); s.add("brick", 27.4, 1.25, width_m=2.6)
    s.take(29.2, y0=1.25); s.add("brick", 30.2, 2.5, width_m=4.5)
    s.coins_line(31.0, 5, 2.5)
    s.take(34.0, y0=2.5)
    return s

def s31():
    s = Section("s31_leaps_and_stairs_hard", 4, 1.0, "Hard s13: tighter hops, a wide wall between leaps, stairs to a brick with a wall on it.")
    s.take(1.6, hold=False, coins=3); s.add("hurdle", 3.3)
    s.take(5.6, hold=False, coins=3); s.add("hurdle", 7.2)
    s.add("wall", 11.0, width_m=3.0); s.coins_line(11.6, 4, 0.0)
    s.take(16.0, coins=3); s.add("gap", 16.7, width_m=2.8)
    s.take(21.5); s.add("gap", 22.5, width_m=11.0); s.add("brick", 22.9, 1.25, width_m=2.4)
    s.take(24.6, y0=1.25); s.add("brick", 25.6, 2.5, width_m=7.0)
    s.add("wall", 29.0, 2.5); s.coins_line(29.8, 3, 2.5)
    s.take(31.6, y0=2.5)
    return s

def s32():
    s = Section("s32_wall_widths", 2, 1.0, "From your s14. Thin, wide, big walls: the wider the wall, the longer the hole stays open.")
    s.take(1.6, hold=False, coins=3); s.add("hurdle", 3.3)
    s.add("wall", 7.2); s.coins_line(8.4, 3, 0.0)
    s.take(10.0, hold=False, coins=3); s.add("hurdle", 11.6)
    s.add("wall", 15.2, width_m=3.0); s.coins_line(15.8, 4, 0.0)
    s.add("wall", 22.0, width_m=4.0); s.coins_line(22.6, 5, 0.0)
    s.take(28.5, coins=3); s.add("hurdle", 30.1)
    s.add("glass", 34.0)
    return s

def s33():
    s = Section("s33_wall_widths_hard", 5, 1.0, "Hard s14: big wall, hop straight out of it, wide wall, glass right after.")
    s.add("wall", 3.0, width_m=4.5); s.coins_line(3.6, 6, 0.0)
    s.take(8.6, hold=False, coins=3); s.add("hurdle", 10.2)
    s.add("wall", 13.6, width_m=3.0); s.coins_line(14.2, 4, 0.0)
    s.add("glass", 18.6)
    s.take(21.0, coins=3); s.add("hurdle", 22.6)
    s.add("wall", 26.2, width_m=4.0); s.coins_line(26.8, 5, 0.0)
    return s

def s34():
    s = Section("s34_sky_bridge", 3, 1.0, "From your s15. Low bricks over a long gap, walls and hurdles on them, up and down.")
    lo, mid, hi = 0.4, 1.25, 2.1
    s.take(-0.6, hold=False)
    s.add("gap", 0.0, width_m=36.0)
    s.add("brick", 0.2, lo, width_m=10.0)
    s.add("wall", 3.9, lo); s.coins_line(5.1, 3, lo)
    s.take(7.4, y0=lo, coins=3); s.add("hurdle", 9.0, lo)
    s.add("brick", 12.2, lo, width_m=6.0)
    s.add("wall", 14.2, lo, width_m=3.0); s.coins_line(14.8, 4, lo)
    s.take(17.6, y0=lo); s.add("brick", 19.6, hi, width_m=6.0)
    s.take(21.0, y0=hi, hold=False, coins=3); s.add("hurdle", 22.6, hi)
    s.take(25.0, y0=hi); s.add("brick", 27.0, mid, width_m=9.0)
    s.add("wall", 30.0, mid); s.coins_line(31.2, 3, mid)
    s.take(35.0, y0=mid, hold=False)
    return s

def s35():
    s = Section("s35_sky_bridge_hard", 5, 0.8, "Hard s15: shorter bricks, a wall right after landing, an under-ground drop at the end.")
    lo, hi = 0.4, 2.1
    s.take(-0.6, hold=False)
    s.add("gap", 0.0, width_m=30.0)
    s.add("brick", 0.2, lo, width_m=7.0)
    s.add("wall", 3.0, lo, width_m=3.0); s.coins_line(3.6, 3, lo)
    s.take(6.4, y0=lo); s.add("brick", 8.6, hi, width_m=4.5)
    s.add("wall", 10.6, hi); s.coins_line(11.4, 2, hi)
    s.take(12.6, y0=hi, hold=False); s.add("brick", 14.8, sim.BRICK_UNDER[1], width_m=15.0)
    s.take(17.0, y0=sim.BRICK_UNDER[1], hold=False, coins=3); s.add("hurdle", 18.6, sim.BRICK_UNDER[1])
    s.take(26.5, y0=sim.BRICK_UNDER[1], coins=3)
    s.add("wall", 34.0); s.coins_line(35.2, 3, 0.0)
    return s

def s36():
    s = Section("s36_glass_tower", 3, 1.0, "From your s16. Bricks over a gap with glass on them, up for the power-up, down, hop, cut.")
    s.take(-0.6)
    s.add("gap", 0.0, width_m=22.0)
    s.add("brick", 1.25, 1.25, width_m=8.0)
    s.add("glass", 5.5, 1.25)
    s.take(8.2, y0=1.25); s.add("brick", 10.4, 2.6, width_m=3.6)
    s.add("power", 12.9, 2.6 + HB_H / 2)
    s.add("brick", 14.6, 1.25, width_m=5.0)
    s.take(18.6, y0=1.25)
    s.take(26.0, coins=3); s.add("hurdle", 27.6)
    s.add("glass", 31.0)
    s.take(34.4, hold=False, coins=3); s.add("hurdle", 36.0)
    return s

def s37():
    s = Section("s37_glass_tower_hard", 5, 0.8, "Hard s16: glass on a narrow brick, a high hop, an under-ground run with a hurdle.")
    u = sim.BRICK_UNDER[1]
    s.take(-0.6)
    s.add("gap", 0.0, width_m=24.0)
    s.add("brick", 1.25, 1.25, width_m=5.0)
    s.add("glass", 3.5, 1.25)
    s.take(5.2, y0=1.25); s.add("brick", 7.4, 2.6, width_m=2.6)
    s.take(8.8, y0=2.6, hold=False); s.add("brick", 10.6, u, width_m=12.9)
    s.take(13.8, y0=u, hold=False, coins=3); s.add("hurdle", 15.4, u)
    s.take(20.4, y0=u, coins=3)
    s.add("glass", 27.0)
    s.add("wall", 30.0, width_m=3.0); s.coins_line(30.6, 4, 0.0)
    return s

def s38():
    s = Section("s38_wide_leap_hard", 4, 1.0, "Hard version of your s12: big wall, triple hurdle, wide wall, air wall.")
    s.add("wall", 3.0, width_m=4.5); s.coins_line(3.6, 6, 0.0)
    s.take(10.4, coins=5); s.add("hurdle", 12.7); s.add("hurdle", 13.05); s.add("hurdle", 13.4)
    s.add("wall", 17.6, width_m=3.0); s.coins_line(18.2, 4, 0.0)
    s.add("wall", 24.4); s.coins_line(25.6, 3, 0.0)
    return s


OWNER_STYLE = (s30, s31, s32, s33, s34, s35, s36, s37, s38)

# name: (stage_from, difficulty, intro). Introduce order (owner): glass, gap, lower gap, spring, wood, drop, red
TAGS = {
    "s01_first_steps": (0, "easy", True), "s02_hop_hop_hole": (0, "easy", False), "s03_glass_rhythm": (0, "easy", True),
    "s04_step_hole": (1, "easy", False), "s05_under_or_over": (1, "medium", False), "s06_step_up": (1, "easy", False),
    "s07_brick_bridge": (1, "easy", False), "s08_air_intro": (3, "easy", True), "s09_triple_cut": (2, "medium", False),
    "s10_gap_then_glass": (1, "easy", True), "s11_stairs_high": (2, "medium", False), "s20_high_road": (2, "medium", False),
    "s21_underground": (2, "easy", True), "s22_deep_down": (4, "hard", False),
    "s30_leaps_and_stairs": (1, "medium", False), "s31_leaps_and_stairs_hard": (4, "hard", False),
    "s32_wall_widths": (2, "easy", True), "s33_wall_widths_hard": (5, "hard", False),
    "s34_sky_bridge": (3, "medium", False), "s35_sky_bridge_hard": (5, "hard", False),
    "s36_glass_tower": (3, "medium", False), "s37_glass_tower_hard": (5, "hard", False), "s38_wide_leap_hard": (4, "hard", False),
    "s40_spring_shot": (3, "easy", True), "s41_crumble_hops": (4, "medium", True), "s42_drop_rain": (5, "medium", True),
    "s43_wood_and_glass": (4, "easy", True), "s44_spring_to_roof": (3, "medium", False), "s45_pit_spring": (4, "medium", False),
    "s46_red_alert": (6, "medium", True), "s47_crumble_to_spring": (5, "hard", False), "s48_gauntlet": (6, "hard", False),
}


# ---------- new pieces (D68): spring pads, crumbling bricks, drop / wood / red walls ----------
U_TOP = sim.BRICK_UNDER[1]

def spring_path(y0=0.0):
    y, vy, out = y0, C["SPRING_V"], []
    while True:
        vy -= (C["G_HOLD"] if vy > 0 else C["G_FALL"]) * DT
        vy = max(vy, -C["MAX_FALL"]); y += vy * DT
        if vy < 0 and y <= max(0.0, y0) and len(out) > 5: break
        out.append(y)
    return out

def spring_wall_x(sx, after_peak=0.05):
    p = spring_path(); k = max(range(len(p)), key=lambda i: p[i]) + int(round(after_peak / DT))
    return sx + 0.1 - HB_W + HB_W + V * DT * (k + 1)

def spring_coins(s, sx, n=4, y0=0.0):
    p = spring_path(y0); k0 = max(range(len(p)), key=lambda i: p[i])
    stp = max(int(round(C["COIN_SPACING"] / (V * DT))), 1)
    for i in range(n):
        k = max(k0 - (n - 1) * stp + i * stp, 0)
        s.add("coin", sx + 0.1 - HB_W + V * DT * (k + 1) + HB_W / 2, p[k] + HB_H / 2)

def c40():
    s = Section("s40_spring_shot", 2, 1.2, "Spring pad throws you high: hole the wall at the top of the flight. Then a hop.")
    s.add("spring", 3.0); spring_coins(s, 3.0)
    s.add("wall", spring_wall_x(3.0), air=True)
    s.take(15.0, coins=3); s.add("hurdle", 16.6)
    s.add("wall", 21.0); s.coins_line(22.2, 3, 0.0)
    return s

def c41():
    s = Section("s41_crumble_hops", 3, 1.0, "Bricks over a gap fall 0.4 s after you land: hop, hop, hop, off.")
    s.take(-0.6, hold=False)
    s.add("gap", 0.0, width_m=20.0)
    xs = [0.6, 5.2, 9.8, 14.4]
    for i, bx in enumerate(xs):
        s.add("crumble", bx, 1.0, width_m=2.2)
        s.coins_line(bx + 0.5, 2, 1.0)
        s.take(bx + 1.0, y0=1.0, hold=(i == len(xs) - 1))
    return s

def c42():
    s = Section("s42_drop_rain", 5, 1.0, "Walls fall from the sky right in front of you: hole each one after it lands.")
    s.add("dropwall", 4.0); s.coins_line(5.2, 3, 0.0)
    s.take(9.2, hold=False, coins=3); s.add("hurdle", 10.8)
    s.add("dropwall", 15.0, width_m=3.0); s.coins_line(15.6, 4, 0.0)
    s.add("dropwall", 23.0); s.coins_line(24.2, 3, 0.0)
    return s

def c43():
    s = Section("s43_wood_and_glass", 3, 1.0, "Thick wood (its hole closes sooner), glass, wood again, a hop in between.")
    s.add("wood", 3.0); s.coins_line(3.3, 2, 0.0)
    s.add("glass", 9.5)
    s.take(13.0, hold=False, coins=3); s.add("hurdle", 14.6)
    s.add("wood", 18.5); s.coins_line(18.8, 2, 0.0)
    return s

def c44():
    s = Section("s44_spring_to_roof", 3, 1.0, "Spring up onto a high brick roof, hole the wall standing on it, drop down.")
    s.add("spring", 3.0); spring_coins(s, 3.0, 3)
    s.add("brick", 7.5, 2.5, width_m=9.0)
    s.add("wall", 11.8, 2.5); s.coins_line(13.0, 3, 2.5)
    s.add("wall", 22.0); s.coins_line(23.2, 3, 0.0)
    return s

def c45():
    s = Section("s45_pit_spring", 4, 1.0, "Drop into the gap, a spring down there shoots you out over the edge, straight into a falling wall.")
    s.add("gap", 3.0, width_m=10.0)
    s.add("brick", 3.3, U_TOP, width_m=7.5)
    s.coins_line(5.0, 3, U_TOP)
    s.add("spring", 9.4, U_TOP)
    s.add("dropwall", 21.0); s.coins_line(22.2, 3, 0.0)
    return s

def c46():
    s = Section("s46_red_alert", 6, 1.0, "Red walls snap shut fast: throw late. Tap between them, a glass to breathe.")
    s.add("red", 4.0); s.coins_line(5.2, 3, 0.0)
    s.take(9.0, hold=False, coins=3); s.add("hurdle", 10.6)
    s.add("red", 14.5); s.coins_line(15.7, 3, 0.0)
    s.add("glass", 20.0)
    s.add("red", 25.0); s.coins_line(26.2, 3, 0.0)
    return s

def c47():
    s = Section("s47_crumble_to_spring", 5, 1.0, "Crumbling bricks over a gap, land on a spring, air-hole at the top.")
    s.take(-0.6, hold=False)
    s.add("gap", 0.0, width_m=10.0)
    s.add("crumble", 0.6, 1.0, width_m=2.2); s.coins_line(1.0, 2, 1.0); s.take(1.6, y0=1.0, hold=False)
    s.add("crumble", 5.2, 1.0, width_m=2.2); s.coins_line(5.6, 2, 1.0); s.take(6.2, y0=1.0)
    sx = 12.0
    s.add("spring", sx); spring_coins(s, sx, 3)
    s.add("wall", spring_wall_x(sx), air=True)
    return s

def c48():
    s = Section("s48_gauntlet", 6, 0.7, "Everything: drop wall, spring, air hole, crumbling landing, wood wall.")
    s.add("dropwall", 3.0); s.coins_line(4.2, 2, 0.0)
    sx = 8.5
    s.add("spring", sx); spring_coins(s, sx, 3)
    s.add("wall", spring_wall_x(sx), air=True)
    s.take(17.0)
    s.add("gap", 18.0, width_m=6.5)
    s.add("crumble", 18.8, 1.0, width_m=2.6); s.coins_line(19.4, 2, 1.0); s.take(20.4, y0=1.0)
    s.add("wood", 31.0); s.coins_line(31.3, 2, 0.0)
    return s


CREATIVE = (c40, c41, c42, c43, c44, c45, c46, c47, c48)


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

    for f in OWNER_STYLE:
        S.append(fit(f()))
    for f in CREATIVE:
        S.append(fit(f()))
    # D73: combo and sea sections (s50+) are kept as files: they were pruned for copies and hardened.
    # To make new ones: combos.build_all() with a new seed, then check them and add the good ones.

    # D69: stage, difficulty and intro for every section (intro = comes first when its stage starts)
    for sec in S:
        if sec.name in TAGS:
            sec.stage, sec.difficulty, sec.intro = TAGS[sec.name]

    for sec in S:
        sec.write()
    import fix_late_walls                 # D85: walls that fail in later stages are moved (see that file)
    for sec in S:
        f = os.path.join(OUT, sec.name + ".tscn")
        if fix_late_walls.first_fail(fix_late_walls.load(f)) is not None:
            print("  late-stage fix:", sec.name, fix_late_walls.fix(f))
    print("\nbot check (perfect timing, positions stretched by speed like the game):")
    for sec in S:
        row = []
        for v in (8.0, 11.0, 14.0):
            ok, got, tot = check(sec, v)
            row.append(f"{v:4.1f} m/s {'pass' if ok else 'FAIL'} coins {got}/{tot}")
        print(f"  {sec.name:22} " + " | ".join(row))
    print(f"wrote {len(S)} sections to {os.path.normpath(OUT)} (design speed {V} m/s; held jump top {apex_h:.2f} m, length {land_h:.2f} m)")


if __name__ == "__main__":
    main()
