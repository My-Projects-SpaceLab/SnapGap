"""Measure how hard the late game is for each skill level, for a set of stage settings.

Every land section is played as if it came in stage K (any section can come late in a run), and every
sea section in the Sea stage; average, good, pro and ace players, at 8 / 11 / 14 m/s.
Usage: python3 tools/tune_difficulty.py [K] [runs]
"""
import glob
import os
import random
import sys
from multiprocessing import Pool

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import make_sections as M  # noqa: E402
import sim  # noqa: E402
from section_file import load  # noqa: E402

TIERS = [s for s in sim.SKILLS if s["name"] in ("AVERAGE", "GOOD", "PRO", "ACE")]
SPEEDS = (8.0, 11.0, 14.0)


def one(args):
    path, stage, runs = args
    sec = load(path)
    st = stage if sec.zone == "land" else 9
    rnd = random.Random(hash(sec.name) & 0xFFFF)
    out = []
    for sk in TIERS:
        ok = 0
        for v in SPEEDS:
            for _ in range(runs):
                s2 = load(path); s2.stage = st
                ok += M.check(s2, v, skill=sk, rnd=rnd)[0]
        out.append(ok / (runs * len(SPEEDS)))
    return sec.zone, out


def measure(stage=7, runs=20):
    files = sorted(glob.glob(os.path.join(HERE, "..", "game", "sections", "*.tscn")))
    with Pool() as p:
        res = p.map(one, [(f, stage, runs) for f in files])
    groups = {}
    for zone, out in res:
        groups.setdefault("sea" if zone != "land" else "land", []).append(out)
    return {g: [round(100 * sum(o[i] for o in v) / len(v)) for i in range(len(TIERS))] for g, v in groups.items()}


if __name__ == "__main__":
    k = int(sys.argv[1]) if len(sys.argv) > 1 else 7
    r = int(sys.argv[2]) if len(sys.argv) > 2 else 20
    print("stage", sim.STAGES[k]["name"], "average / good / pro / ace:", measure(k, r))


def one_w(args):
    path, k, runs, speeds = args
    sec = load(path)
    rnd = random.Random(hash(sec.name) & 0xFFFF)
    out = []
    for sk in TIERS:
        ok = 0
        for v in speeds:
            for _ in range(runs):
                s2 = load(path); s2.stage = k
                ok += M.check(s2, v, skill=sk, rnd=rnd)[0]
        out.append(ok / (runs * len(speeds)))
    return sec.difficulty, out


def stage_mix_rates(k, runs=12):
    """per-section pass rate a player meets in stage k: sections that can appear there, weighted by the
    stage's easy / medium / hard mix, at that stage's speed"""
    st = sim.STAGES[k]
    v = sim.speed_at(st["from"] + 100)
    speeds = (max(8.0, v - 1.0), v)
    zone = "water" if k == 9 else "land"
    files, ws = [], []
    for f in sorted(glob.glob(os.path.join(HERE, "..", "game", "sections", "*.tscn"))):
        s = load(f)
        if s.zone != zone or s.stage > k or getattr(s, "stage_to", 10) < k:
            continue
        w = s.weight * (1.0 if zone != "land" else float(st.get("mix", {}).get(s.difficulty, 1.0)))
        if w > 0:
            files.append(f); ws.append(w)
    with Pool() as p:
        res = p.map(one_w, [(f, k, runs, speeds) for f in files])
    tot = sum(ws)
    return [round(100 * sum(w * r[1][i] for w, r in zip(ws, res)) / tot) for i in range(len(TIERS))], len(files)
