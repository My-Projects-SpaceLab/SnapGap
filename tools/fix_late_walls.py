"""Move walls that a perfect player cannot pass in some stage to the best spot for ALL stages.

A section can come in any stage from its stage_from on; later stages have smaller air holes, so a wall
holed in the air can become impossible late. For each failing wall: try shifts of -1.6..+1.2 m, keep
the one that passes the perfect bot in every stage it can appear in (own, 5, 7, 10; sea: 9) at
8 / 11 / 14 m/s, choosing the one where pro players do best. Usage: python3 tools/fix_late_walls.py
"""
import copy
import glob
import os
import random
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import make_sections as M  # noqa: E402
import sim  # noqa: E402
from section_file import load  # noqa: E402

PRO = [s for s in sim.SKILLS if s["name"] == "PRO"][0]
WALLK = ("wall", "red", "wood", "dropwall", "glass")


def stages_of(s):
    if s.zone != "land":
        return [9]
    top = getattr(s, "stage_to", 10)
    return sorted({s.stage} | {k for k in (5, 7, 10) if s.stage <= k <= top})


def first_fail(s):
    for k in stages_of(s):
        for v in (8.0, 11.0, 14.0):
            t = copy.deepcopy(s); t.stage = k
            inf = {}
            if not M.check(t, v, inf)[0]:
                return inf["x"]
    return None


def pro_rate(s, n=8):
    r = random.Random(3); ok = tot = 0
    for k in stages_of(s):
        for v in (8.0, 11.0, 14.0):
            for _ in range(n):
                t = copy.deepcopy(s); t.stage = k
                ok += M.check(t, v, skill=PRO, rnd=r)[0]; tot += 1
    return ok / tot


def fix(path):
    s = load(path); txt = open(path).read()
    s.notes = re.search(r'notes = "([^"]*)"', txt).group(1)
    s.weight = float(re.search(r'weight = ([\d.]+)', txt).group(1))
    s.intro = "intro = true" in txt
    changed = False
    for _ in range(6):
        fx = first_fail(s)
        if fx is None:
            break
        walls = [i for i in s.items if i["kind"] in WALLK and i["x"] <= fx + 0.5]
        if not walls:
            return "no wall found"
        w = max(walls, key=lambda i: i["x"])
        x0 = w["x"]; ww = max(w.get("width_m", 0.5), 0.5)
        inside = [c for c in s.items if c["kind"] == "coin" and x0 <= c["x"] <= x0 + ww]
        best = None
        for k in range(-20, 16):
            d = k * 0.08
            w["x"] = x0 + d
            for c in inside:
                c.setdefault("x0", c["x"]); c["x"] = c["x0"] + d
            if first_fail(s) is None or (first_fail(s) or 0) > fx + 1.0:
                pr = pro_rate(s, 4)
                if best is None or pr > best[0]:
                    best = (pr, d)
        d = best[1] if best else 0.0
        w["x"] = x0 + d
        for c in inside:
            c["x"] = c.pop("x0", c["x"]) + d
        changed = True
        if best is None:
            return "could not fix wall at %.2f" % x0
    if first_fail(s) is None:
        if changed:
            s.write()
        return "ok" + (" (moved)" if changed else "")
    return "still failing"


if __name__ == "__main__":
    for f in sorted(glob.glob(os.path.join(HERE, "..", "game", "sections", "*.tscn"))):
        s = load(f)
        if first_fail(s) is not None:
            print(os.path.basename(f)[:-5], fix(f), flush=True)
